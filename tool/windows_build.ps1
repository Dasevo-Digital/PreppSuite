# Runs on the Windows build machine (#125). Called by tool/release.sh after
# the source archive was unpacked into $Work and the translator DLL from
# the Linux machine was put into native\translate\build.
#
# Builds the app and packs the release folder into one zip. Unsigned: the
# signed distribution road is tool/windows_release.ps1, which needs an
# Authenticode certificate this project does not have yet.
param(
  [Parameter(Mandatory = $true)] [string] $Work,
  [Parameter(Mandatory = $true)] [string] $Version,
  [Parameter(Mandatory = $true)] [string] $BuildNumber,
  [string] $ToolPath = 'C:\src\tools;C:\src\flutter\bin'
)

$ErrorActionPreference = 'Stop'
$env:PATH = "$ToolPath;" + $env:PATH
Set-Location (Join-Path $Work 'src\preppsuite_flutter')
if (-not (Test-Path native\translate\build\preppsuite_translate.dll)) { throw 'preppsuite_translate.dll fehlt' }
flutter pub get
if ($LASTEXITCODE -ne 0) { throw 'pub get fehlgeschlagen' }
# The sqlite3 build hook downloads its library from GitHub, which drops
# connections from this network now and then (#227), and so does the CMake
# step that fetches printing's PDFium (native/printing_pdfium.cmake).
# Three tries, a minute apart.
#
# Each on a fresh build folder. When the PDFium download failed, CMake
# stopped before Flutter's CMakeLists moved the install prefix from
# CMake's default (C:\Program Files\preppsuite_flutter) to the release
# folder, and the cache kept the default: 2.9.1's second try "built"
# PreppSuite.exe and installed nothing next to it (#285).
foreach ($attempt in 1..3) {
  flutter build windows --release --build-name $Version --build-number $BuildNumber
  if ($LASTEXITCODE -eq 0) { break }
  if ($attempt -eq 3) { throw 'build fehlgeschlagen' }
  Write-Output "== Build-Versuch $attempt fehlgeschlagen, neuer Versuch in 60 s =="
  if (Test-Path build\windows) { Remove-Item -Recurse -Force build\windows }
  Start-Sleep -Seconds 60
}

$release = 'build\windows\x64\runner\Release'
Write-Output "== Dateien: $((Get-ChildItem $release -Recurse -File).Count) =="
if (-not (Test-Path (Join-Path $release 'preppsuite_translate.dll'))) { throw 'preppsuite_translate.dll nicht im Paket' }
# Printing goes through a PDFium of its own, the same build as the app's
# (#513). Without the file the app would start and never print.
if (-not (Test-Path (Join-Path $release 'pdfium_printing.dll'))) { throw 'pdfium_printing.dll nicht im Paket' }
if ((Get-FileHash (Join-Path $release 'pdfium_printing.dll')).Hash -ne (Get-FileHash (Join-Path $release 'pdfium.dll')).Hash) { throw 'pdfium_printing.dll ist nicht das PDFium der App' }

# The start test (#142): the package's native libraries, loaded for real
# in a running app. Works over ssh without a signed-in desktop.
flutter test integration_test/app_start_test.dart -d windows
if ($LASTEXITCODE -ne 0) { throw 'Starttest fehlgeschlagen' }
Write-Output '== STARTTEST: BESTANDEN =='

$zip = Join-Path $Work "PreppSuite-$Version-windows-x64-unsigned-test.zip"
if (Test-Path $zip) { Remove-Item $zip -Force }
Compress-Archive -Path (Join-Path $release '*') -DestinationPath $zip -Force
Write-Output "== Version: $((Get-Item (Join-Path $release 'PreppSuite.exe')).VersionInfo.ProductVersion) =="
Write-Output '== FERTIG =='
