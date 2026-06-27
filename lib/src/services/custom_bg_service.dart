import 'dart:developer';
import 'dart:io';
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';

class CustomBackgroundStorageService {
  static const String _customBgBoxName = 'custom_backgrounds';
  late Box<String> _customBgBox;
  bool _isInitialized = false;

  Future<void> init() async {
    if (_isInitialized) return;

    try {
      _customBgBox = await Hive.openBox<String>(_customBgBoxName);
      _isInitialized = true;
      log('Custom Background Storage initialized');
    } catch (e) {
      log('Error initializing custom background storage: $e');
      rethrow;
    }
  }

  Future<void> addCustomBackground(String imagePath) async {
    await _ensureInitialized();

    try {
      final file = File(imagePath);
      if (!await file.exists()) {
        throw Exception('Image file does not exist: $imagePath');
      }

      await _customBgBox.add(imagePath);
      log('Custom background added: $imagePath');
    } catch (e) {
      log('Error adding custom background: $e');
      rethrow;
    }
  }

  Future<List<String>> getAllCustomBackgrounds() async {
    await _ensureInitialized();

    try {
      final backgrounds = _customBgBox.values.toList();
      final validBackgrounds = <String>[];
      for (final path in backgrounds) {
        if (await File(path).exists()) {
          validBackgrounds.add(path);
        } else {
          log('Custom background file not found, skipping: $path');
        }
      }

      return validBackgrounds;
    } catch (e) {
      log('Error getting custom backgrounds: $e');
      return [];
    }
  }

  Future<void> removeCustomBackground(int index) async {
    await _ensureInitialized();

    try {
      if (index < 0 || index >= _customBgBox.length) {
        throw Exception('Invalid index: $index');
      }

      final path = _customBgBox.getAt(index);

      log("path :::::::::: $path");

      await _customBgBox.deleteAt(index);

      // Optionally delete the physical file
      // Uncomment if you want to delete the file from storage
      // if (path != null) {
      //   final file = File(path);
      //   if (await file.exists()) {
      //     await file.delete();
      //   }
      // }

      log('Custom background removed at index $index');
    } catch (e) {
      log('Error removing custom background: $e');
      rethrow;
    }
  }

  Future<bool> removeCustomBackgroundByPath(String imagePath) async {
    await _ensureInitialized();

    try {
      final backgrounds = _customBgBox.values.toList();
      final index = backgrounds.indexOf(imagePath);

      if (index != -1) {
        await _customBgBox.deleteAt(index);
        log('Custom background removed: $imagePath');
        return true;
      } else {
        log('Custom background not found: $imagePath');
        return false;
      }
    } catch (e) {
      log('Error removing custom background by path: $e');
      return false;
    }
  }

  Future<int> getCustomBackgroundCount() async {
    await _ensureInitialized();
    return _customBgBox.length;
  }

  Future<bool> hasCustomBackground(String imagePath) async {
    await _ensureInitialized();

    try {
      return _customBgBox.values.contains(imagePath);
    } catch (e) {
      log('Error checking custom background existence: $e');
      return false;
    }
  }

  Future<void> clearAllCustomBackgrounds() async {
    await _ensureInitialized();

    try {
      await _customBgBox.clear();
      log('All custom backgrounds cleared');
    } catch (e) {
      log('Error clearing custom backgrounds: $e');
      rethrow;
    }
  }

  Future<String?> getCustomBackgroundAt(int index) async {
    await _ensureInitialized();

    try {
      if (index < 0 || index >= _customBgBox.length) {
        return null;
      }
      return _customBgBox.getAt(index);
    } catch (e) {
      log('Error getting custom background at index: $e');
      return null;
    }
  }

  Future<void> cleanupInvalidReferences() async {
    await _ensureInitialized();

    try {
      final allPaths = _customBgBox.values.toList();
      final invalidIndices = <int>[];

      for (int i = 0; i < allPaths.length; i++) {
        final file = File(allPaths[i]);
        if (!await file.exists()) {
          invalidIndices.add(i);
        }
      }

      for (int i = invalidIndices.length - 1; i >= 0; i--) {
        await _customBgBox.deleteAt(invalidIndices[i]);
        log('Cleaned up invalid reference at index ${invalidIndices[i]}');
      }

      if (invalidIndices.isNotEmpty) {
        log(
          'Cleanup complete: Removed ${invalidIndices.length} invalid references',
        );
      }
    } catch (e) {
      log('Error during cleanup: $e');
    }
  }

  Future<Directory> getCustomBackgroundsDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    final customBgDir = Directory('${appDir.path}/custom_backgrounds');

    if (!await customBgDir.exists()) {
      await customBgDir.create(recursive: true);
    }

    return customBgDir;
  }

  Future<void> _ensureInitialized() async {
    if (!_isInitialized) {
      await init();
    }
  }

  Future<void> dispose() async {
    if (_isInitialized) {
      await _customBgBox.close();
      _isInitialized = false;
      log('✅ Custom Background Storage disposed');
    }
  }
}
