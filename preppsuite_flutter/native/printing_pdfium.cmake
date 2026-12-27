# Gives the `printing` plugin the PDFium the app itself uses (#513).
#
# printing 5.16 brings a PDFium of its own under another name, so that its
# global state is not shared with the one pdfrx loads: Chromium 5200, from
# 2022, fetched while the app builds -- under Linux without looking at what
# arrives. The plugin takes a folder instead, PRINTING_PDFIUM_DIR, and this
# fills one with the release and the archive that
# tool/pdfium_provenance.txt names. So both are the same build, checked
# against the attestation upstream signs, and raising pdfrx's PDFium raises
# this one with it.
#
# Included by linux/ and windows/CMakeLists.txt before the plugins.
# `platform` is the table's name for it: linux-x64, windows-x64.
set(PREPPSUITE_PDFIUM_TABLE "${CMAKE_CURRENT_LIST_DIR}/../../tool/pdfium_provenance.txt")
function(preppsuite_printing_pdfium platform)
  file(STRINGS "${PREPPSUITE_PDFIUM_TABLE}" release REGEX "^release\t")
  file(STRINGS "${PREPPSUITE_PDFIUM_TABLE}" row REGEX "^lib\t${platform}\t")
  if(NOT release OR NOT row)
    message(FATAL_ERROR "tool/pdfium_provenance.txt kennt kein PDFium für ${platform}")
  endif()
  string(REPLACE "\t" ";" release "${release}")
  string(REPLACE "\t" ";" row "${row}")
  list(GET release 1 release)
  list(GET row 2 archive)
  list(GET row 3 sha256)
  string(REPLACE "/" "%2F" release_in_url "${release}")
  set(url "https://github.com/bblanchon/pdfium-binaries/releases/download/${release_in_url}/${archive}")

  # A folder per checksum: a raised table never meets an older download.
  string(SUBSTRING "${sha256}" 0 16 short)
  set(folder "${CMAKE_BINARY_DIR}/printing-pdfium/${short}")
  if(NOT EXISTS "${folder}/include/fpdfview.h")
    set(download "${CMAKE_BINARY_DIR}/printing-pdfium/${archive}")
    foreach(attempt 1 2 3)
      file(DOWNLOAD "${url}" "${download}" TLS_VERIFY ON INACTIVITY_TIMEOUT 60 STATUS status)
      list(GET status 0 code)
      if(code EQUAL 0)
        break()
      endif()
      message(STATUS "PDFium für printing, Versuch ${attempt}: ${status}")
    endforeach()
    if(NOT code EQUAL 0)
      message(FATAL_ERROR "PDFium für printing nicht geladen: ${url} (${status})")
    endif()
    file(SHA256 "${download}" actual)
    if(NOT actual STREQUAL sha256)
      file(REMOVE "${download}")
      message(FATAL_ERROR
        "PDFium für printing weicht von tool/pdfium_provenance.txt ab: ${actual}")
    endif()
    file(REMOVE_RECURSE "${folder}")
    file(MAKE_DIRECTORY "${folder}")
    execute_process(COMMAND "${CMAKE_COMMAND}" -E tar xzf "${download}"
      WORKING_DIRECTORY "${folder}" RESULT_VARIABLE unpacked)
    if(NOT unpacked EQUAL 0)
      file(REMOVE_RECURSE "${folder}")
      message(FATAL_ERROR "PDFium für printing ließ sich nicht auspacken: ${archive}")
    endif()
  endif()
  # In the cache, where the plugin's own set(... CACHE) leaves it alone.
  set(PRINTING_PDFIUM_DIR "${folder}" CACHE PATH
    "PDFium for the printing plugin, from tool/pdfium_provenance.txt" FORCE)
endfunction()
