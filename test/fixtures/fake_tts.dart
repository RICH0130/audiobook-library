import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Stands in for the native speech engine. Like iOS, a stopped utterance never
/// completes its `speak` call.
class FakeTts {
  final calls = <MethodCall>[];
  Completer<Object?>? _speaking;

  FakeTts() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_tts'), (call) async {
      calls.add(call);
      if (call.method == 'speak') {
        _speaking = Completer<Object?>();
        return _speaking!.future;
      }
      if (call.method == 'stop') _speaking = null;
      return 1;
    });
  }

  List<Object?> args(String method) =>
      [for (final c in calls) if (c.method == method) c.arguments];

  /// Android wraps the text in a map; iOS sends the string.
  List<String> get spoken => [
        for (final a in args('speak')) a is Map ? a['text'] as String : a as String,
      ];

  Future<void> finishSentence() async {
    _speaking!.complete(1);
    await pumpEventQueue();
  }
}
