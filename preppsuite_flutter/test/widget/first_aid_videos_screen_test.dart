import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:preppsuite_flutter/features/first_aid/application/first_aid_providers.dart';
import 'package:preppsuite_flutter/features/first_aid/application/first_aid_video_pack.dart';
import 'package:preppsuite_flutter/features/first_aid/presentation/first_aid_videos_screen.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _pack = FirstAidVideoPack(
  name: 'Erste Hilfe kurz gezeigt',
  language: 'de',
  videos: [],
);

/// The pack folder, with an import and a removal that wait until the
/// test lets them through.
class _HeldLibrary extends FirstAidVideoLibrary {
  _HeldLibrary(this.release) : super(Directory('unused'));

  final Completer<void> release;
  String? imported;
  var removed = false;

  @override
  Future<String?> importZip(
    String zipPath, {
    int maxManifestBytes = 0,
    int maxVideoBytes = 0,
    int maxTotalBytes = 0,
  }) async {
    await release.future;
    imported = zipPath;
    return null;
  }

  @override
  Future<void> removeAll() async {
    await release.future;
    removed = true;
  }
}

/// A pack description that arrives when the test says so.
class _HeldDownloads extends FirstAidDownloadController {
  _HeldDownloads(this.release);

  final Completer<void> release;

  @override
  Future<FirstAidVideoPack> fetchManifest(
    Uri url, {
    http.Client? client,
  }) async {
    await release.future;
    return _pack;
  }
}

base class _Zip extends PlatformFile {
  @override
  String get name => 'paket.zip';
  @override
  Uri get uri => Uri.file('/Volumes/STICK/paket.zip');
  @override
  Never get xFile => throw UnimplementedError();
  @override
  int? lengthSync() => 0;
  @override
  Future<int?> length() async => 0;
  @override
  Future<Uint8List> readAsBytes() async => Uint8List(0);
  @override
  Stream<Uint8List> readAsByteStream() => const Stream.empty();
}

class _Picker extends Fake
    with MockPlatformInterfaceMixin
    implements FilePickerPlatform {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #pickFile) {
      return Future<PlatformFile?>.value(_Zip());
    }
    return super.noSuchMethod(invocation);
  }
}

/// Closed while the pack goes on or off the device, the screen leaves
/// the rest of the app with what is there now, not what was (#436).
///
/// The providers it changes are never disposed on their own. Through the
/// closed screen's `ref` the invalidation threw, and skipped, the guides
/// kept offering the old pack until the next start.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  late Completer<void> release;
  late _HeldLibrary library;
  late ProviderContainer container;
  late int installedReads;

  /// The video screen on top of another, with [installed] on the device.
  Future<void> open(
    WidgetTester tester, {
    InstalledFirstAidPack installed = InstalledFirstAidPack.none,
    List overrides = const [],
  }) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    release = Completer<void>();
    library = _HeldLibrary(release);
    installedReads = 0;
    container = ProviderContainer(
      overrides: [
        firstAidLibraryProvider.overrideWith((ref) async => library),
        installedFirstAidPackProvider.overrideWith((ref) async {
          installedReads++;
          return installed;
        }),
        ...overrides.cast(),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          locale: Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: Text('Erste Hilfe')),
        ),
      ),
    );
    unawaited(
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .push(
            MaterialPageRoute<void>(
              builder: (_) => const FirstAidVideosScreen(),
            ),
          ),
    );
    await tester.pumpAndSettle();
    expect(installedReads, 1);
  }

  /// Closes the screen while the work waits, then lets the work end.
  Future<void> closeThenRelease(WidgetTester tester) async {
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    expect(find.byType(FirstAidVideosScreen), findsNothing);
    release.complete();
    await tester.pumpAndSettle();
  }

  testWidgets('a pack imported from a file is the one the guides offer', (
    tester,
  ) async {
    final previous = FilePickerPlatform.instance;
    addTearDown(() => FilePickerPlatform.instance = previous);
    FilePickerPlatform.instance = _Picker();
    await open(tester);

    await tester.tap(find.text('Paketdatei wählen'));
    await tester.pump();
    await closeThenRelease(tester);

    expect(tester.takeException(), isNull);
    expect(library.imported, '/Volumes/STICK/paket.zip');
    container.read(installedFirstAidPackProvider);
    expect(installedReads, 2, reason: 'read again, not kept from before');
  });

  testWidgets('a removed pack is gone for the guides as well', (
    tester,
  ) async {
    await open(
      tester,
      installed: const InstalledFirstAidPack(
        pack: _pack,
        present: {},
        bytesOnDisk: 0,
      ),
    );

    await tester.tap(find.text('Videopaket löschen'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Löschen'));
    await tester.pumpAndSettle();
    await closeThenRelease(tester);

    expect(tester.takeException(), isNull);
    expect(library.removed, isTrue);
    container.read(installedFirstAidPackProvider);
    expect(installedReads, 2, reason: 'read again, not kept from before');
  });

  testWidgets('the address a description came from is kept and read again', (
    tester,
  ) async {
    final fetched = Completer<void>();
    await open(
      tester,
      overrides: [
        firstAidDownloadProvider.overrideWith(() => _HeldDownloads(fetched)),
      ],
    );
    expect(await container.read(firstAidPackUrlProvider.future), '');

    await tester.enterText(
      find.widgetWithText(TextField, 'Adresse der Paketbeschreibung'),
      'https://example.org/paket.json',
    );
    await tester.tap(find.text('Beschreibung abrufen'));
    await tester.pump();
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    fetched.complete();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(
      await container.read(firstAidPackUrlProvider.future),
      'https://example.org/paket.json',
    );
  });
}
