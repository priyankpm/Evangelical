import 'dart:async';
import 'dart:developer';
import '../styles/utils/common_constants.dart';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/services/SharedPreferencesService.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/dashed_border.dart';

class BackgroundImageProvider extends ChangeNotifier {
  static const _boxName = 'background_images';
  late Box<String> _imageBox;
  static const int maxImages = 4;

  List<String> _imagePaths = [];
  int _currentIndex = 0;
  bool _isInitialized = false;
  bool _isLoadingFromStorage = false;
  final Completer<void> _initCompleter = Completer<void>();

  static const List<String> _defaultImagePaths = [
    livingRoomImage,
    bedRoom,
    kitchenImage,
  ];

  List<String> get imagePaths => List.unmodifiable(_imagePaths);

  /// Returns the current image, or null if it's the upload slot
  String? get currentImage {
    if (_imagePaths.isEmpty) return null;
    if (_currentIndex >= _imagePaths.length) return null;
    return _imagePaths[_currentIndex];
  }

  int get currentIndex => _currentIndex;

  bool get hasImages => _imagePaths.isNotEmpty;

  bool get hasMultipleImages => _imagePaths.length > 1;

  /// True if at the upload slot (after last image)
  bool get isLast => _currentIndex == _imagePaths.length;

  /// True if at the first image
  bool get isFirst => _currentIndex == 0 && _imagePaths.isNotEmpty;

  /// Total number of slots (images + upload slot)
  int get totalSlots => _imagePaths.length >= maxImages
      ? _imagePaths.length
      : _imagePaths.length + 1;

  bool get isNotEmpty => _imagePaths.isNotEmpty;

  bool get isEmpty => _imagePaths.isEmpty;

  bool get isInitialized => _isInitialized;
  bool get isLoadingFromStorage => _isLoadingFromStorage;

  bool get canAddMoreImages => _imagePaths.length < maxImages;

  BackgroundImageProvider() {
    _initHive();
  }

  Future<void> _ensureInitialized() async {
    if (_isInitialized) return;
    return _initCompleter.future;
  }

  Future<void> _reopenBoxIfClosed() async {
    try {
      if (!_imageBox.isOpen) {
        _imageBox = await Hive.openBox<String>(_boxName);
      }
    } catch (e) {
      // Log but don't crash the app — callers should handle failures.
      print('Error reopening Hive box "$_boxName": $e');
    }
  }

  bool _isDefaultAsset(String path) {
    return _defaultImagePaths.contains(path);
  }

  // --- Hive init ---
  Future<void> _initHive() async {
    try {
      _imageBox = await Hive.openBox<String>(_boxName);
      final customImagesFromHive = _imageBox.values.toList();
      _imagePaths = customImagesFromHive;
      _currentIndex = 0;
      _isInitialized = true;
      if (!_initCompleter.isCompleted) {
        _initCompleter.complete();
      }

      // DEBUG: Print what's actually in Hive
      print('=== HIVE INITIALIZATION DEBUG ===');
      print('Raw Hive contents: ${_imageBox.values.toList()}');
      print('Processed imagePaths: $_imagePaths');
      print('=================================');

      notifyListeners();
    } catch (e) {
      print('Error initializing BackgroundImageProvider: $e');
      _isInitialized = true;
      if (!_initCompleter.isCompleted) {
        _initCompleter.complete();
      }
      notifyListeners();
    }
  }

  // --- Add new image ---
  Future<void> addImage(String path) async {
    await _ensureInitialized();

    await _reopenBoxIfClosed();
    if (_imagePaths.length >= maxImages) {
      if (kDebugMode) {
        print('Cannot add image: Maximum limit of $maxImages reached');
      }
      return;
    }
    try {
      await _imageBox.add(path);
      _imagePaths = _imageBox.values.toList();
      _currentIndex = _imagePaths.length - 1; // Move to newly added image
      notifyListeners();

      if (kDebugMode) {
        print('=== IMAGE ADDED ===');
        print('Path: $path');
        print('Total images: ${_imagePaths.length}');
        print('Current index: $_currentIndex');
        print('===================');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error adding image: $e');
      }
      rethrow;
    }
  }

  Future<void> loadBackgroundImagesFromStorage(WidgetRef ref) async {
    await _ensureInitialized();
    if (_isLoadingFromStorage) return;
    _isLoadingFromStorage = true;
    notifyListeners();

    try {
      final Map<int, String> defaultImages = {
        0: livingRoomImage,
        1: bedRoom,
        2:kitchenImage,
      };

      final storedImages = await SharedPreferencesService()
          .getBackgroundImages();
      final List<String> mainRoomPaths = [];

      if (storedImages != null && storedImages.isNotEmpty) {
        for (int i = 0; i < 3; i++) {
          if (i < storedImages.length && storedImages[i] != null) {
            final image = storedImages[i]!;
            final exists = await image.exists();
            if (exists) {
              mainRoomPaths.add(image.path);
            } else {
              mainRoomPaths.add(defaultImages[i]!);
            }
          } else {
            mainRoomPaths.add(defaultImages[i]!);
          }
        }
      } else {
        mainRoomPaths.addAll(defaultImages.values.toList());
      }

      final customBgService = ref.read(customBackgroundServiceProvider);
      await customBgService.init();
      await customBgService.cleanupInvalidReferences();

      final customBackgrounds = await customBgService.getAllCustomBackgrounds();

      final List<String> allBackgrounds = [
        ...mainRoomPaths,
        ...customBackgrounds,
      ];

      await _reopenBoxIfClosed();
      if (_imageBox.isOpen) {
        await _imageBox.clear();
      } else {
        print('Warning: Hive box "$_boxName" not open, skipping clear');
      }

      final customPaths = allBackgrounds
          .where((path) => !_isDefaultAsset(path))
          .toList();

      for (final path in customPaths) {
        await _imageBox.add(path);
      }

      _imagePaths = allBackgrounds;

      if (_currentIndex >= _imagePaths.length) {
        _currentIndex = _imagePaths.isEmpty ? 0 : 0;
      }
    } catch (e) {
      log('Error loading background images: $e');
    } finally {
      _isLoadingFromStorage = false;
      notifyListeners();
    }
  }

  // --- Set multiple images at once ---
  Future<void> setBackgroundImages(List<String> paths) async {
    await _ensureInitialized();

    try {
      // Clear existing data
      await _reopenBoxIfClosed();
      if (_imageBox.isOpen) {
        await _imageBox.clear();
      } else {
        print('Warning: Hive box "$_boxName" not open, skipping clear');
      }

      final customPaths = paths
          .where((path) => !_isDefaultAsset(path))
          .toList();

      for (final path in customPaths) {
        if (_imageBox.isOpen) {
          await _imageBox.add(path);
        } else {
          print('Warning: Hive box "$_boxName" closed, cannot add $path');
        }
        print('Stored in Hive: $path');
      }

      _imagePaths = paths;
      _currentIndex = _imagePaths.isEmpty ? 0 : 0;

      print('=== BACKGROUND IMAGES SET IN HIVE ===');
      print('Stored ${paths.length} images');
      print('Hive now contains: $_imagePaths');
      print('=====================================');

      notifyListeners();
    } catch (e) {
      print('Error setting background images in Hive: $e');
      rethrow;
    }
  }

  // --- Navigation ---
  void previousImage() {
    if (!_isInitialized || totalSlots <= 1) return;
    _currentIndex = (_currentIndex - 1 + totalSlots) % totalSlots;
    notifyListeners();
  }

  void nextImage() {
    if (!_isInitialized || totalSlots <= 1) return;
    _currentIndex = (_currentIndex + 1) % totalSlots;
    notifyListeners();
  }

  // --- Jump to specific index ---
  void jumpToIndex(int index) {
    if (!_isInitialized) return;

    if (index >= 0 && index < totalSlots) {
      _currentIndex = index;
      notifyListeners();

      if (kDebugMode) {
        print('=== JUMP TO INDEX ===');
        print('New index: $_currentIndex');
        print('Current image: ${currentImage ?? "Upload Slot"}');
        print('=====================');
      }
    }
  }

  // --- Remove image ---
  Future<void> removeImage(int index) async {
    await _ensureInitialized();
    if (index < 0 || index >= _imagePaths.length) return;

    try {
      final pathToRemove = _imagePaths[index];

      _imagePaths.removeAt(index);

      if (!_isDefaultAsset(pathToRemove)) {
        await _reopenBoxIfClosed();
        final hiveContents = _imageBox.isOpen
            ? _imageBox.values.toList()
            : <String>[];
        final hiveIndex = hiveContents.indexOf(pathToRemove);
        if (hiveIndex != -1) {
          if (_imageBox.isOpen) {
            await _imageBox.deleteAt(hiveIndex);
          }
        }
      }

      // Adjust current index safely
      if (_imagePaths.isEmpty) {
        _currentIndex = 0; // Back to upload slot
      } else if (_currentIndex >= _imagePaths.length) {
        _currentIndex = _imagePaths.length - 1; // Move to last image
      } else if (_currentIndex >= index) {
        _currentIndex = _currentIndex - 1; // Adjust for removed item
        if (_currentIndex < 0) _currentIndex = 0;
      }

      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('Error removing image: $e');
      }
      rethrow;
    }
  }

  // --- Check if image exists at index ---
  bool imageExistsAt(int index) {
    return index >= 0 && index < _imagePaths.length;
  }

  // --- Get image at specific index ---
  String? getImageAt(int index) {
    if (index >= 0 && index < _imagePaths.length) {
      return _imagePaths[index];
    }
    return null;
  }

  Future<bool> hasCustomBackground() async {
    await _ensureInitialized();

    final customBackgrounds = _imagePaths
        .where((path) => !_isDefaultAsset(path))
        .toList();
    return customBackgrounds.isNotEmpty;
  }

  Future<String?> getCustomBackgroundPath() async {
    await _ensureInitialized();
    return _imagePaths.firstWhere(
      (path) => !_isDefaultAsset(path) && path.contains('custom_bg_'),
    );
  }

  Future<int> getCustomBackgroundIndex() async {
    await _ensureInitialized();
    for (int i = 0; i < _imagePaths.length; i++) {
      if (!_isDefaultAsset(_imagePaths[i])) {
        return i;
      }
    }
    return -1;
  }

  // --- Dispose ---
  @override
  void dispose() {
    try {
      if (_imageBox.isOpen) {
        _imageBox.close();
      }
    } catch (e) {
      // Swallow Hive close errors — nothing actionable during dispose.
      print('Error closing Hive box "$_boxName": $e');
    }
    super.dispose();
  }
}
