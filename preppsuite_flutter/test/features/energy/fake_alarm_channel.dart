import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The system behind `OutageAlarms` (#528): what `AlarmBridge.swift` or
/// `MainActivity.kt` answers.
class FakeAlarmChannel {
  FakeAlarmChannel({this.way = 'ours'}) {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_channel, _answer);
    addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));
  }

  static const _channel = MethodChannel('de.dasevo.preppsuite/alarm');

  String way;

  /// What "set" answers; anything but "done" sets nothing.
  var answer = 'done';

  /// Whether the settings of the system let this app ring.
  var allowed = true;

  /// What the system holds, by its own ids.
  final alarms = <String, DateTime>{};

  /// Every call, as the system got it.
  final calls = <MethodCall>[];

  Iterable<MethodCall> named(String method) =>
      calls.where((call) => call.method == method);

  var _next = 0;

  Future<Object?> _answer(MethodCall call) async {
    calls.add(call);
    switch (call.method) {
      case 'way':
        return way;
      case 'allowed':
        return allowed;
      case 'list':
        return {
          for (final MapEntry(:key, :value) in alarms.entries)
            key: value.millisecondsSinceEpoch,
        };
      case 'set':
        if (answer == 'done' && way == 'ours') {
          alarms['alarm-${_next++}'] = DateTime.fromMillisecondsSinceEpoch(
            (call.arguments as Map)['at'] as int,
            isUtc: true,
          );
        }
        return answer;
      case 'cancel':
        for (final id in (call.arguments as Map)['ids'] as List) {
          alarms.remove(id);
        }
    }
    return null;
  }
}
