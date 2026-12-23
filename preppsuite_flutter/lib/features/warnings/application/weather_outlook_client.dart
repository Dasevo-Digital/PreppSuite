import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../../core/http_client.dart';
import 'weather_outlook.dart';

/// Reads the outlook from the DWD's open data server: one JSON file per
/// area, no key and no account. The request names the area and nothing
/// else.
class WeatherOutlookClient {
  WeatherOutlookClient({http.Client? httpClient})
    : _httpClient = httpClient ?? TimeoutClient();

  final http.Client _httpClient;

  /// The files are 6 to 8 KB. Eight times that leaves room for a bad week
  /// and none for something that is not an outlook.
  static const maxBytes = 64 * 1024;

  static Uri uriFor(String area) => Uri.https(
    'opendata.dwd.de',
    '/weather/text_forecasts/json/VHDL01_${area}_latest.json',
  );

  /// The newest outlook for [area]. Given the [kept] one, only a changed
  /// file is sent, and [kept] comes back as checked [now] otherwise.
  ///
  /// Throws where there is no answer or none that can be read. Neither is
  /// an outlook without weather in it.
  Future<WeatherOutlook> fetch(
    String area, {
    required DateTime now,
    WeatherOutlook? kept,
  }) async {
    final uri = uriFor(area);
    final request = http.Request('GET', uri);
    final etag = kept?.area == area ? kept?.etag : null;
    if (etag != null) request.headers['If-None-Match'] = etag;

    final response = await _httpClient
        .send(request)
        .timeout(const Duration(seconds: 30));
    if (response.statusCode == 304 && etag != null) {
      await response.stream.drain<void>();
      return kept!.checkedAgain(now);
    }
    if (response.statusCode != 200) {
      throw http.ClientException('Outlook: ${response.statusCode}', uri);
    }

    final bytes = BytesBuilder(copy: false);
    await for (final chunk in response.stream) {
      if (bytes.length + chunk.length > maxBytes) {
        throw const FormatException('longer than an outlook is');
      }
      bytes.add(chunk);
    }
    return WeatherOutlook.parse(
      utf8.decode(bytes.takeBytes(), allowMalformed: true),
      area: area,
      checkedAt: now,
      etag: response.headers['etag'],
    );
  }

  void close() => _httpClient.close();
}

final weatherOutlookClientProvider = Provider<WeatherOutlookClient>((ref) {
  final client = WeatherOutlookClient();
  ref.onDispose(client.close);
  return client;
});
