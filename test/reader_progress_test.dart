import 'dart:io';

import 'package:audiobook_library/models/models.dart';
import 'package:audiobook_library/screens/reader_screen.dart';
import 'package:audiobook_library/services/database.dart';
import 'package:audiobook_library/services/settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'fixtures/fake_tts.dart';

void main() {
  testWidgets('progress is saved by scrolling, tapping, and restored', (tester) async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    final tts = FakeTts();
    final db = AppDatabase.instance;
    final settings = AppSettings();

    Future<Book> book() async => (await tester.runAsync(db.books))!.single;
    Future<void> settle() async {
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 400));
      }
    }

    await tester.runAsync(() async {
      final dir = await Directory.systemTemp.createTemp('reader_progress');
      addTearDown(() => dir.delete(recursive: true));
      await databaseFactory.setDatabasesPath(dir.path);
      await settings.load();
      await db.insertBook(
        Book(title: '書', author: '人', chapterCount: 1),
        (id) => [
          Chapter(bookId: id, index: 0, title: '章', sentences: [
            for (var i = 0; i < 100; i++) '第$i句。\n',
          ]),
        ],
      );
    });

    Future<void> open() async {
      await tester.pumpWidget(ChangeNotifierProvider.value(
        value: settings,
        child: MaterialApp(home: ReaderScreen(key: UniqueKey(), book: await book())),
      ));
      await settle();
    }

    await open();
    expect(find.text('第0句。', findRichText: true), findsOneWidget);
    expect((await book()).lastSentence, 0);

    await tester.drag(find.text('第3句。', findRichText: true), const Offset(0, -400));
    await settle();
    final scrolled = (await book()).lastSentence;
    expect(scrolled, greaterThan(3));

    await open();
    expect(find.text('第0句。', findRichText: true), findsNothing);
    expect(find.text('第$scrolled句。', findRichText: true), findsOneWidget);

    await tester.tap(find.text('第${scrolled + 2}句。', findRichText: true));
    await settle();
    expect((await book()).lastSentence, scrolled + 2);
    expect(tts.spoken, isEmpty);
  });
}
