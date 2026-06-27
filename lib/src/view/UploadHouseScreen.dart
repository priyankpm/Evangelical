import 'dart:io';

import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/provider/providers.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';

import '../common_utility/analytics_provider.dart';
import '../common_utility/common_utility.dart';
import '../common_utility/image_compress.dart';
import '../provider.dart';
import '../widgets/common_widgets/New/ImageUploadGridBox.dart';
import '../widgets/common_widgets/New/continue_button.dart';
import '../widgets/common_widgets/back_button.dart';

class UploadHouseScreen extends ConsumerStatefulWidget {
  const UploadHouseScreen({super.key, required this.isBackButtonVisible});
  final bool isBackButtonVisible;

  @override
  ConsumerState<UploadHouseScreen> createState() => _UploadHouseScreenState();
}

class _UploadHouseScreenState extends ConsumerState<UploadHouseScreen> {
  List<File?> _uploadedImages = [null, null, null];
  bool _isUploading = false;
  bool _isDisposed = false;
  String? _errorMessage;
  String _statusMessage = '';
  int? _compressingIndex;

  // Default images
  final Map<int, String> _defaultImages = {
    0: livingRoomImage,
    1: bedRoom,
    2: kitchenImage,
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadStoredImages();
    });
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  Future<void> _loadStoredImages() async {
    try {
      final prefsService = ref.read(sharedPreferencesServiceProvider);
      final storedImagePaths = await prefsService.getBackgroundImages();

      if (_uploadedImages.length < 3) {
        _uploadedImages = List<File?>.filled(3, null);
      }

      final List<File?> newUploaded = List<File?>.filled(3, null);

      for (int i = 0; i < 3; i++) {
        try {
          final File? maybeFile =
              (storedImagePaths != null && i < storedImagePaths.length)
              ? storedImagePaths[i]
              : null;

          if (maybeFile == null) {
            newUploaded[i] = null;
            continue;
          }

          final path = maybeFile.path;
          if (path.isEmpty || path.startsWith('assets/')) {
            newUploaded[i] = null;
            continue;
          }

          bool exists = false;
          try {
            exists = await maybeFile.exists();
          } catch (e) {
            exists = false;
          }

          if (exists) {
            newUploaded[i] = maybeFile;
          } else {
            newUploaded[i] = null;
          }
        } catch (fileError) {
          newUploaded[i] = null;
        }
      }

      if (!mounted) return;
      setState(() {
        for (int i = 0; i < 3; i++) {
          _uploadedImages[i] = newUploaded[i];
        }
      });
    } catch (e) {
      // top-level error: mark loading false
      // debug: print('loadStoredImages top-level error: $e\n$st');
      if (!mounted) return;
      setState(() {});
    }
  }

  void _onImageSelected(int index, File? file) {
    if (_isDisposed) return;
    _compressAndSetImage(index, file);
  }

  Future<void> _compressAndSetImage(int index, File? file) async {
    if (file == null) {
      setState(() {
        _uploadedImages[index] = null;
        _errorMessage = null;
      });
      return;
    }

    setState(() {
      _compressingIndex = index;
      _errorMessage = null;
    });

    try {
      final compressed = await resizeAndCompressImageFile(file);

      if (!_isDisposed) {
        setState(() {
          _uploadedImages[index] = compressed;
          _errorMessage = null;
          _compressingIndex = null;
        });
      }
    } catch (e) {
      if (!_isDisposed) {
        setState(() {
          _compressingIndex = null;
          _errorMessage = 'Failed to process image: ${e.toString()}';
        });
      }
    }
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
      _statusMessage = 'Processing house images...';
    });

    try {
      final logger = ref.read(loggerProvider);
      logger.i('=== STARTING HOUSE IMAGE PROCESSING ===');

      final uploadedCustomImages = _uploadedImages.whereType<File>().toList();
      final hasCustomImages = uploadedCustomImages.isNotEmpty;

      if (hasCustomImages) {
        logger.i(
          '🏠 User uploaded ${uploadedCustomImages.length} custom house images',
        );
      } else {
        logger.i('🏠 User is using default house images');
        setState(() {
          _statusMessage = 'Processing default images...';
        });
      }

      final prefsService = ref.read(sharedPreferencesServiceProvider);

      if (hasCustomImages) {
        await prefsService.storeBackgroundImages(_uploadedImages);
      } else {
        await prefsService.storeBackgroundImages([]);
      }

      final List<String> imageReferences = [];

      for (int i = 0; i < 3; i++) {
        if (_uploadedImages[i] != null) {
          imageReferences.add(_uploadedImages[i]!.path);
        } else {
          imageReferences.add(_defaultImages[i]!);
        }
      }

      logger.i('📁 House image references: $imageReferences');
      final backgroundNotifier = ref.read(useBackgroundImageProvider.notifier);
      await backgroundNotifier.setBackgroundImages(imageReferences);

      logger.i(
        '✅ All house images processed successfully, navigating to portrait confirm screen',
      );
      if (!_isDisposed) {
        await prefsService.setOnboardingState('on-6');
        ref
            .read(navigationServiceProvider)
            .pushNamed(RoutePaths.portraitConfirmScreen);
        AnalyticsProvider.trackTutorialStage(6, stageName: 'upload_house');
      }
    } catch (e) {
      if (!_isDisposed) {
        setState(() {
          _isUploading = false;
          _statusMessage = '';
          _errorMessage = _getUserFriendlyError(e);
        });
      }

      ref.read(loggerProvider).e('💥 House upload error: $e');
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
      return 'One or more house images could not be found. Please upload them again.';
    } else if (errorString.contains('Expected 3 images')) {
      return 'Please upload up to 3 house images.';
    } else if (errorString.contains('Network error') ||
        errorString.contains('Connection failed')) {
      return 'Network connection failed. Please check your internet and try again.';
    } else if (errorString.contains('Session expired')) {
      return 'Your session has expired. Please login again.';
    } else if (errorString.contains('Server error') ||
        errorString.contains('500')) {
      return 'Server is temporarily unavailable. Please try again later.';
    } else if (errorString.contains('Images are too large')) {
      return 'House images are too large. Please use smaller images (under 5MB).';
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
      return 'Failed to upload house images: ${(errorString.replaceFirst('Exception: ', '').trim().isEmpty ? "Please try again!" : errorString.replaceFirst('Exception: ', ''))} ';
    }
  }

  // Check if we have any custom images uploaded
  bool get _hasCustomImages {
    return _uploadedImages.any((image) => image != null);
  }

  @override
  Widget build(BuildContext context) {
    final _ = ref.read(uploadHouseViewModelProvider);
    final res = ref.read(resourceProvider);
    final logger = ref.read(loggerProvider);

    logger.i('UploadHouseScreen: build called$_uploadedImages');

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final isPreset = await ref.read(sharedPreferencesServiceProvider).getIsPresetPetType();
        if (isPreset) {
          ref.read(navigationServiceProvider).handleOnboardingSystemBack(context, 'on-4');
        } else {
          ref.read(navigationServiceProvider).handleOnboardingSystemBack(context, 'on-5');
        }
      },
      child: Scaffold(
        backgroundColor: res.themes.appbarColor,
        body: SafeArea(
          bottom: false,
        child: Container(
          decoration: BoxDecoration(
            image: DecorationImage(
              image: AssetImage(loginBg),
                fit: BoxFit.cover,
              ),
            ),
            child: Column(
              children: [
                AppBar(
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  leading: widget.isBackButtonVisible
                      ? commonBackButton(
                          context,
                          onPressed: () async {
                            if (Navigator.of(context).canPop()) {
                              Navigator.of(context).pop();
                            } else {
                              final isPreset = await ref.read(sharedPreferencesServiceProvider).getIsPresetPetType();
                              if (isPreset) {
                                ref.read(navigationServiceProvider).navigateToPreviousOnboardingScreen('on-4');
                              } else {
                                ref.read(navigationServiceProvider).navigateToPreviousOnboardingScreen('on-5');
                              }
                            }
                          },
                        )
                      : SizedBox(),
                  centerTitle: true,
                  title: AppTextStyle().appbarText("Upload Image", context),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.05,
                      ),
                      Text(
                        "Upload 3 photos — your living room, bedroom, and kitchen.",
                        style: AppTextStyle().commonTextStyle(
                          fontSize: 16,
                          appFontStyle: AppFontStyle.bold,
                          textColor: res.themes.blackPure,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        "To help us see everything clearly:",
                        style: AppTextStyle().commonTextStyle(
                          fontSize: 15,
                          appFontStyle: AppFontStyle.medium,
                          textColor: res.themes.blackPure,
                        ),
                      ),
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.02,
                      ),
                      Text(
                        "• Turn on the lights or use daylight",
                        style: AppTextStyle().commonTextStyle(
                          fontSize: 15,
                          appFontStyle: AppFontStyle.medium,
                          textColor: res.themes.blackPure,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        "• Make sure no one is in the picture",
                        style: AppTextStyle().commonTextStyle(
                          fontSize: 15,
                          appFontStyle: AppFontStyle.medium,
                          textColor: res.themes.blackPure,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        "• Hold the camera steady so it’s not blurry",
                        style: AppTextStyle().commonTextStyle(
                          fontSize: 15,
                          appFontStyle: AppFontStyle.medium,
                          textColor: res.themes.blackPure,
                        ),
                      ),
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.035,
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                ImageUploadGridBox(
                                  isFreeCrop: false,
                                  label: "Living Room",
                                  onImageSelected: (file) =>
                                      _onImageSelected(0, file),
                                  onError: _onImageError,
                                  selectedImage: _uploadedImages[0],
                                  defaultImagePath: _defaultImages[0]!,
                                ),
                                if (_compressingIndex == 0)
                                  Container(
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.3),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Center(
                                      child: SizedBox(
                                        width: 40,
                                        height: 40,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                Colors.white,
                                              ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                ImageUploadGridBox(
                                  isFreeCrop: false,
                                  label: "Bedroom",
                                  onImageSelected: (file) =>
                                      _onImageSelected(1, file),
                                  onError: _onImageError,
                                  selectedImage: _uploadedImages[1],
                                  defaultImagePath: _defaultImages[1]!,
                                ),
                                if (_compressingIndex == 1)
                                  Container(
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.3),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Center(
                                      child: SizedBox(
                                        width: 40,
                                        height: 40,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                Colors.white,
                                              ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                ImageUploadGridBox(
                                  isFreeCrop: false,
                                  label: "Kitchen",
                                  onImageSelected: (file) =>
                                      _onImageSelected(2, file),
                                  onError: _onImageError,
                                  selectedImage: _uploadedImages[2],
                                  defaultImagePath: _defaultImages[2]!,
                                ),
                                if (_compressingIndex == 2)
                                  Container(
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.3),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Center(
                                      child: SizedBox(
                                        width: 40,
                                        height: 40,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                Colors.white,
                                              ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Spacer(),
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
                CommonButton(
                  label: _isUploading
                      ? (_hasCustomImages ? "Processing..." : "Processing...")
                      : "Continue",
                  onTap: _isUploading ? null : _uploadImages,
                ),
                SizedBox(height: MediaQuery.of(context).size.height * 0.06),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
