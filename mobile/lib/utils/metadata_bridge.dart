import 'package:flutter/services.dart';

/// Platform channel bridge to native Kotlin ID3 tag handler.
class MetadataBridge {
  static const _channel = MethodChannel('com.wavvy.music/metadata');

  static Future<bool> get isAvailable async {
    try {
      await _channel.invokeMethod('ping');
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<Map<String, String>?> readTags(String filePath) async {
    try {
      final result = await _channel.invokeMethod('readId3Tags', {'filePath': filePath});
      if (result == null) return null;
      return Map<String, String>.from(result as Map);
    } catch (e) {
      return null;
    }
  }

  static Future<bool> writeTags(String filePath, Map<String, String> tags) async {
    try {
      final result = await _channel.invokeMethod('writeId3Tags', {
        'filePath': filePath,
        'tags': tags,
      });
      return result == true;
    } catch (e) {
      return false;
    }
  }
}
