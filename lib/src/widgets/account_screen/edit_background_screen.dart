import 'dart:io';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/provider.dart';
import 'package:whiskers_flutter_app/src/provider/providers.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/New/ImageUploadGridBox.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/New/continue_button.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/back_button.dart';

import '../../common_utility/common_utility.dart';

class EditBackgroundScreen extends ConsumerStatefulWidget {
  const EditBackgroundScreen({super.key});

  @override
  ConsumerState<EditBackgroundScreen> createState() =>
      _EditBackgroundScreenState();
}

class _EditBackgroundScreenState extends ConsumerState<EditBackgroundScreen> {
  final List<File?> _uploadedImages = [null, null, null];
  bool _isUploading = false;
  bool _isDisposed = false;
  String? _errorMessage;
  String _statusMessage = '';

  // Default images
  final Map<int, String> _defaultImages = {
    0: livingRoomImage,
    1: bedRoom,
    2: kitchenImage,
  };

  @override
  void initState() {
    super.initState();
    // Load existing images after the first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadExistingImages();
    });
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  Future<void> _loadExistingImages() async {
    try {
      final prefsService = ref.read(sharedPreferencesServiceProvider);
      final existingImages = await prefsService.getBackgroundImages();

      if (existingImages != null && existingImages.isNotEmpty) {
        // Check if files exist before setting them
        final List<File?> loadedImages = [];
        for (int i = 0; i < 3; i++) {
          if (i < existingImages.length && existingImages[i] != null) {
            final file = existingImages[i]!;
            // Verify file exists before adding
            if (await file.exists()) {
              loadedImages.add(file);
            } else {
              loadedImages.add(null);
            }
          } else {
            loadedImages.add(null);
          }
        }

        if (mounted && !_isDisposed) {
          setState(() {
            _uploadedImages[0] = loadedImages[0];
            _uploadedImages[1] = loadedImages[1];
            _uploadedImages[2] = loadedImages[2];
          });
        }
      } else {
        if (mounted && !_isDisposed) {
          setState(() {});
        }
      }
    } catch (e) {
      final logger = ref.read(loggerProvider);
      logger.e('Error loading existing images: $e');
      if (mounted && !_isDisposed) {
        setState(() {});
      }
    }
  }

  void _onImageSelected(int index, File? file) {
    if (_isDisposed) return;
    setState(() {
      _uploadedImages[index] = file;
      _errorMessage = null;
    });
  }

  void _onImageError(String error) {
    if (_isDisposed) return;
    setState(() {
      _errorMessage = error;
    });
  }

  Future<void> _uploadImages() async {
    if (_isUploading || _isDisposed) return;

    setState(() {
      _isUploading = true;
      _errorMessage = null;
      _statusMessage = 'Updating background images...';
    });

    try {
      final logger = ref.read(loggerProvider);
      logger.i('=== STARTING BACKGROUND IMAGE UPDATE ===');

      final uploadedCustomImages = _uploadedImages.whereType<File>().toList();
      final hasCustomImages = uploadedCustomImages.isNotEmpty;

      if (hasCustomImages) {
        logger.i(
          '🏠 User updated ${uploadedCustomImages.length} custom background images',
        );
      } else {
        logger.i('🏠 User is using default background images');
        setState(() {
          _statusMessage = 'Processing default images...';
        });
      }

      final prefsService = ref.read(sharedPreferencesServiceProvider);

      // Always store the current state of images (including nulls for defaults)
      await prefsService.storeBackgroundImages(_uploadedImages);

      final List<String> imageReferences = [];

      for (int i = 0; i < 3; i++) {
        if (_uploadedImages[i] != null) {
          imageReferences.add(_uploadedImages[i]!.path);
        } else {
          imageReferences.add(_defaultImages[i]!);
        }
      }

      final backgroundNotifier = ref.read(useBackgroundImageProvider.notifier);
      await backgroundNotifier.setBackgroundImages(imageReferences);
      await backgroundNotifier.loadBackgroundImagesFromStorage(ref);

      logger.i('✅ Background images updated successfully');
      if (mounted && !_isDisposed) {
        ref.read(navigationServiceProvider).goBack();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Background images updated successfully'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (!_isDisposed) {
        setState(() {
          _isUploading = false;
          _statusMessage = '';
          _errorMessage = _getUserFriendlyError(e);
        });
      }

      ref.read(loggerProvider).e('💥 Background update error: $e');
      ref.read(loggerProvider).e('💥 Error type: ${e.runtimeType}');
    } finally {
      if (!_isDisposed && _errorMessage == null) {
        setState(() {
          _isUploading = false;
          _statusMessage = '';
        });
      }
    }
  }

  String _getUserFriendlyError(dynamic e) {
    final errorString = e.toString();

    if (errorString.contains('Invalid base64 image format')) {
      return 'Image format error. Please try uploading different images.';
    } else if (errorString.contains('InvalidWorkerResponse')) {
      return 'Server is experiencing technical issues. Please try again later.';
    } else if (errorString.contains('No access token')) {
      return 'Session expired. Please login again.';
    } else if (errorString.contains('Image file not found')) {
      return 'One or more background images could not be found. Please upload them again.';
    } else if (errorString.contains('Expected 3 images')) {
      return 'Please upload up to 3 background images.';
    } else if (errorString.contains('Network error') ||
        errorString.contains('Connection failed')) {
      return 'Network connection failed. Please check your internet and try again.';
    } else if (errorString.contains('Session expired')) {
      return 'Your session has expired. Please login again.';
    } else if (errorString.contains('Server error') ||
        errorString.contains('500')) {
      return 'Server is temporarily unavailable. Please try again later.';
    } else if (errorString.contains('Images are too large')) {
      return 'Background images are too large. Please use smaller images (under 5MB).';
    } else if (errorString.contains('Unsupported image format')) {
      return 'Please use JPG or PNG images only.';
    } else if (errorString.contains('Too many requests')) {
      return 'Too many attempts. Please wait a moment and try again.';
    } else if (errorString.contains('timeout') ||
        errorString.contains('timed out')) {
      return 'Request timed out. Please try again.';
    } else if (errorString.contains('Box has already been closed') ||
        errorString.contains('HiveError')) {
      return 'Local storage error. Please restart the app and try again.';
    } else if (errorString.contains('type.*String.*subtype.*int')) {
      return 'Data processing error. Please try again.';
    } else {
      return 'Failed to update background images: ${(errorString.replaceFirst('Exception: ', '').trim().isEmpty ? "Please try again!" : errorString.replaceFirst('Exception: ', ''))} ';
    }
  }

  @override
  Widget build(BuildContext context) {
    final res = ref.read(resourceProvider);
    final logger = ref.read(loggerProvider);

    logger.i('UploadHouseScreen: build called');

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(72),
        child: Container(
          decoration: BoxDecoration(
            image: DecorationImage(
              image: AssetImage(appbarBg),
              fit: BoxFit.fill,
            ),
          ),
          child: AppBar(
            toolbarHeight: 72,
            surfaceTintColor: Colors.transparent,
            backgroundColor: Colors.transparent,
            elevation: 0,
            systemOverlayStyle: systemUiOverlayStyle,
            scrolledUnderElevation: 0,
            centerTitle: true,
            leading: commonBackButton(context),
            title: AppTextStyle().appbarText('Edit background',context),
          ),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage(loginBg),
            fit: BoxFit.cover,
          ),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 22),
                  Text(
                    "• The lighting is optimal",
                    style: AppTextStyle().commonTextStyle(
                      fontSize: 15,
                      appFontStyle: AppFontStyle.medium,
                      textColor: res.themes.blackPure,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    "• There is no subject visible",
                    style: AppTextStyle().commonTextStyle(
                      fontSize: 15,
                      appFontStyle: AppFontStyle.medium,
                      textColor: res.themes.blackPure,
                    ),
                  ),
                  const SizedBox(height: 35),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: ImageUploadGridBox(
                          isFreeCrop: false,
                          label: "Living Room",
                          onImageSelected: (file) => _onImageSelected(0, file),
                          onError: _onImageError,
                          selectedImage: _uploadedImages[0],
                          defaultImagePath: _defaultImages[0]!,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ImageUploadGridBox(
                          isFreeCrop: false,
                          label: "Bedroom",
                          onImageSelected: (file) => _onImageSelected(1, file),
                          onError: _onImageError,
                          selectedImage: _uploadedImages[1],
                          defaultImagePath: _defaultImages[1]!,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ImageUploadGridBox(
                          isFreeCrop: false,
                          label: "Kitchen",
                          onImageSelected: (file) => _onImageSelected(2, file),
                          onError: _onImageError,
                          selectedImage: _uploadedImages[2],
                          defaultImagePath: _defaultImages[2]!,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 30),
              child: Column(
                children: [
                  if (_isUploading) ...[
                    CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        res.themes.darkOrange,
                      ),
                    ),
                    SizedBox(
                      height: MediaQuery.of(context).size.height * 0.015,
                    ),
                    Text(
                      _statusMessage,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: res.themes.blackPure,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(
                      height: MediaQuery.of(context).size.height * 0.015,
                    ),
                  ],
                  if (_errorMessage != null && !_isUploading) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.red.shade300,
                          width: 1,
                        ),
                      ),
                      child: IntrinsicWidth(
                        child: Row(
                          children: [
                            Icon(
                              Icons.error_outline,
                              color: Colors.red.shade700,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _errorMessage!.trim(),
                                style: TextStyle(
                                  color: Colors.red.shade900,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(
                      height: MediaQuery.of(context).size.height * 0.015,
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 30),
              child: SafeArea(
                top: false,
                child: ContinueButton(
                  height: 55,
                  label: _isUploading ? "Saving..." : "Save",
                  onTap: _isUploading ? null : _uploadImages,
                  loading: _isUploading,
                  enabled: !_isUploading,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
