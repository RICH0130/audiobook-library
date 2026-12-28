import 'package:audiobook_library/services/tts_player.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures/fake_tts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeTts tts;
  late TtsPlayer player;

  Future<void> setUpPlayer(TargetPlatform platform) async {
    debugDefaultTargetPlatformOverride = platform;
    tts = FakeTts();
    player = TtsPlayer();
    await player.configure(language: 'zh-TW', rate: 0.5, pitch: 1);
    player.load(['一。', '二。', '三。']);
    await pumpEventQueue();
  }

  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('iOS audio session stays active across sentences and chapters', () async {
    await setUpPlayer(TargetPlatform.iOS);
    expect(tts.args('autoStopSharedSession'), [false]);
    expect(tts.args('setSharedInstance'), isEmpty, reason: 'opening a book is silent');

    player.onChapterFinished = () {
      player.load(['四。']);
      player.play(from: 0);
    };
    player.play();
    await pumpEventQueue();
    for (var i = 0; i < 3; i++) {
      await tts.finishSentence();
    }
    expect(tts.spoken, ['一。', '二。', '三。', '四。']);
    expect(player.isPlaying, isTrue);
    expect(tts.args('setSharedInstance'), isNot(contains(false)));

    await player.pause();
    expect(tts.args('setSharedInstance').last, false);
  });

  test('Android does not receive iOS-only calls', () async {
    await setUpPlayer(TargetPlatform.android);
    player.play();
    await pumpEventQueue();
    expect(tts.args('autoStopSharedSession'), isEmpty);
    expect(tts.args('setSharedInstance'), isEmpty);
    expect(tts.spoken, ['一。']);
  });

  test('jumping while playing speaks only the target sentence', () async {
    await setUpPlayer(TargetPlatform.iOS);
    player.play();
    await pumpEventQueue();
    player.jumpTo(2);
    await pumpEventQueue();
    expect(tts.spoken, ['一。', '三。']);
    expect(player.currentIndex, 2);
  });

  test('selecting a sentence while paused reports progress', () async {
    await setUpPlayer(TargetPlatform.iOS);
    final saved = <int>[];
    player.onSentenceChanged = saved.add;
    await player.jumpTo(2);
    await player.skip(-1);
    expect(saved, [2, 1]);
  });

  test('leaving the reader mid-sentence is safe', () async {
    await setUpPlayer(TargetPlatform.iOS);
    player.play();
    await pumpEventQueue();
    player.dispose();
    await pumpEventQueue();
    expect(tts.args('setSharedInstance').last, false);
  });
}
