import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/ai_provider.dart';

class SecretStore {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  Future<void> save(String key, String value) async {
    if (value.isEmpty) {
      await _storage.delete(key: key);
      return;
    }
    await _storage.write(key: key, value: value);
  }

  Future<String?> read(String key) => _storage.read(key: key);

  Future<void> delete(String key) => _storage.delete(key: key);

  Future<String> readProviderKey(AiProvider provider) async =>
      (await read('key_${provider.name}'))?.trim() ?? '';

  Future<String> readProviderModel(AiProvider provider) async {
    final saved = (await read('model_${provider.name}'))?.trim() ?? '';
    return saved.isEmpty ? provider.defaultModel : saved;
  }

  Future<String> readBaseUrl(AiProvider provider) async {
    final saved = (await read('baseUrl_${provider.name}'))?.trim() ?? '';
    if (saved.isNotEmpty) return saved;
    if (provider == AiProvider.custom) {
      final legacy = (await read('customBaseUrl'))?.trim() ?? '';
      if (legacy.isNotEmpty) return legacy;
    }
    return provider.defaultBaseUrl;
  }
}
