import 'dart:io';
import 'dart:typed_data';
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

  static Future<Uint8List?> readCoverArt(String filePath) async {
    try {
      final result = await _channel.invokeMethod('readCoverArt', {'filePath': filePath});
      if (result == null) return null;
      return result as Uint8List;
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

  static Future<bool> writeCoverArt(String filePath, Uint8List imageBytes) async {
    File? tempFile;
    try {
      // Create temp file for image bytes
      final tempDir = Directory.systemTemp;
      tempFile = File('${tempDir.path}/temp_cover_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await tempFile.writeAsBytes(imageBytes);

      final result = await _channel.invokeMethod('writeCoverArt', {
        'filePath': filePath,
        'coverFilePath': tempFile.path,
      });
      return result == true;
    } catch (e) {
      return false;
    } finally {
      if (tempFile != null && await tempFile.exists()) {
        await tempFile.delete();
      }
    }
  }
}
