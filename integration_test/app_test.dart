import 'dart:io';

import 'package:audiobook_library/main.dart';
import 'package:audiobook_library/models/models.dart';
import 'package:audiobook_library/services/database.dart';
import 'package:audiobook_library/services/epub_importer.dart';
import 'package:audiobook_library/services/pdf_exporter.dart';
import 'package:audiobook_library/services/settings.dart';
import 'package:audiobook_library/services/tts_player.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/common.dart' show Failure;
import 'package:integration_test/integration_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/fixtures/sample_epub.dart';

/// Runs on a simulator or phone against the real plugins, either with
/// `flutter test integration_test -d <device>` or as the app itself (see
/// tool/ios_simulator_test.sh), which reads the report file written here.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final report = File('${Directory.systemTemp.path}/integration_report.txt');
  void log(String line) =>
      report.writeAsStringSync('$line\n', mode: FileMode.append, flush: true);
  report.writeAsStringSync('');

  // iOS turns on accessibility semantics shortly after launch. If that lands
  // inside a test, the framework reports it as a handle the test leaked.
  setUpAll(() async {
    for (var i = 0; i < 50 && !binding.semanticsEnabled; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
  });

  // Binding results also include errors that do not reach the test body.
  tearDownAll(() {
    binding.results.forEach((name, result) =>
        log(result is Failure ? 'FAIL $name\n${result.details}' : 'PASS $name'));
    log('DONE');
  });

  void check(String name, Future<void> Function(WidgetTester) body) =>
      testWidgets(name, (tester) {
        log('START $name');
        return body(tester).timeout(const Duration(minutes: 3));
      });

  Future<void> waitFor(bool Function() done, String what, {int seconds = 60}) async {
    final end = DateTime.now().add(Duration(seconds: seconds));
    while (!done()) {
      if (DateTime.now().isAfter(end)) fail('Timed out: $what');
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  check('API key round-trips through the platform keystore', (tester) async {
    final settings = AppSettings();
    await settings.load();
    await settings.setApiKey('sk-integration-test');
    final reopened = AppSettings();
    await reopened.load();
    expect(reopened.apiKey, 'sk-integration-test');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('claude_api_key'), isNull);
    await settings.setApiKey('');
  });

  check('imports a book, opens it and saves the tapped sentence', (tester) async {
    final db = AppDatabase.instance;
    final parsed = await EpubImporter.parse(sampleEpub);
    final id = await db.insertBook(
      Book(title: parsed.title, author: parsed.author, chapterCount: parsed.chapters.length),
      (id) => [
        for (final (i, c) in parsed.chapters.indexed)
          Chapter(bookId: id, index: i, title: c.title, sentences: c.sentences),
      ],
    );
    final settings = AppSettings();
    await settings.load();
    await tester.pumpWidget(
        ChangeNotifierProvider.value(value: settings, child: const AudiobookApp()));
    Future<void> show(Finder f) async {
      for (var i = 0; i < 100 && f.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pump(const Duration(milliseconds: 500));
      expect(f, findsWidgets);
    }

    await show(find.text('測試之書'));
    await tester.tap(find.text('測試之書').first);
    final sentence = find.text('我們去公園散步。', findRichText: true);
    await show(sentence);
    await tester.tap(sentence.first);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final book = (await db.books()).firstWhere((b) => b.id == id);
    expect(book.lastSentence, 2);
    await tester.pumpWidget(const SizedBox());
    await db.deleteBook(id);
  });

  check('real speech engine reads on to the next sentence and chapter end',
      (tester) async {
    final player = TtsPlayer();
    await player.configure(language: 'zh-TW', rate: 0.5, pitch: 1);
    final spoken = <int>[];
    var finished = false;
    player
      ..onSentenceChanged = spoken.add
      ..onChapterFinished = (() => finished = true)
      ..load(['今天天氣很好。', '我們去公園散步。', '專注力是可以練習的。']);
    await tester.runAsync(() async {
      player.play();
      await waitFor(() => finished, 'speech stopped after sentences $spoken');
    });
    expect(spoken, [0, 1, 2]);
    player.dispose();
  });

  check('downloads the Chinese fonts and builds a notes-only PDF', (tester) async {
    final pdf = await tester.runAsync(() => PdfExporter.build(
          book: Book(id: 1, title: '測試書', author: '作者', chapterCount: 1),
          chapters: [Chapter(bookId: 1, index: 0, title: '第一章', sentences: ['今天天氣很好。'])],
          insights: {},
          notes: [
            Note(bookId: 1, chapterIndex: 0, sentenceIndex: 0, quote: '今天天氣很好。', text: '想法'),
          ],
        ));
    expect(String.fromCharCodes(pdf!), contains('NotoSansTC-Regular'));
  });
}
