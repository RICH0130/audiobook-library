import 'package:audiobook_library/services/settings.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  const k = 'claude_api_key';

  Future<String?> plain() async => (await SharedPreferences.getInstance()).getString(k);

  test('moves a plain-text key into secure storage', () async {
    SharedPreferences.setMockInitialValues({k: 'sk-old'});
    FlutterSecureStorage.setMockInitialValues({});
    final s = AppSettings();
    await s.load();
    expect(s.apiKey, 'sk-old');
    expect(await const FlutterSecureStorage().read(key: k), 'sk-old');
    expect(await plain(), isNull);
  });

  test('saves only to secure storage and clears an empty key', () async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    final s = AppSettings();
    await s.load();
    await s.setApiKey(' sk-new ');
    expect(await const FlutterSecureStorage().read(key: k), 'sk-new');
    expect(await plain(), isNull);
    final reopened = AppSettings();
    await reopened.load();
    expect(reopened.apiKey, 'sk-new');
    await s.setApiKey('');
    expect(await const FlutterSecureStorage().read(key: k), isNull);
  });

  test('keeps the old key when secure storage fails', () async {
    SharedPreferences.setMockInitialValues({k: 'sk-old'});
    FlutterSecureStoragePlatform.instance = MethodChannelFlutterSecureStorage();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        channel, (_) async => throw PlatformException(code: '-34018'));
    final s = AppSettings();
    await s.load();
    expect(s.apiKey, 'sk-old');
    expect(await plain(), 'sk-old');
  });
}
