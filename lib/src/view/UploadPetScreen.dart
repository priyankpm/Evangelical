import 'dart:developer';
import 'dart:io';

// import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';

import '../common_utility/analytics_provider.dart';
import '../common_utility/common_utility.dart';
import '../provider.dart';
import '../services/ValidationService.dart';
import '../widgets/common_widgets/New/ImageUploadGridBox.dart';
import '../widgets/common_widgets/New/continue_button.dart';
import '../widgets/common_widgets/back_button.dart';

class UploadPetScreen extends ConsumerStatefulWidget {
  const UploadPetScreen({super.key, required this.isBackButtonVisible});
  final bool isBackButtonVisible;

  @override
  ConsumerState<UploadPetScreen> createState() => _UploadPetScreenState();
}

class _UploadPetScreenState extends ConsumerState<UploadPetScreen> {
  final List<File?> _uploadedImages = [null, null, null];
  bool _isUploading = false;
  bool _isDisposed = false;
  bool _isSkipping = false;
  String? _errorMessage;
  String _statusMessage = '';

  // Default pet images
  final Map<int, String> _defaultImages = {
    0: 'assets/samples/pet1.jpg',
    1: 'assets/samples/pet2.jpg',
    2: 'assets/samples/pet2.jpg',
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      _checkAndSkipIfPreset();
      final prefsService = ref.read(sharedPreferencesServiceProvider);
      WidgetsBinding.instance.addPostFrameCallback(
        (timeStamp) async => await prefsService.clearBackgroundImages(),
      );
    });
  }

  Future<void> _checkAndSkipIfPreset() async {
    try {
      final prefsService = ref.read(sharedPreferencesServiceProvider);
      final isPreset = await prefsService.getIsPresetPetType();

      if (isPreset) {
        if (!_isDisposed) {
          setState(() {
            _isSkipping = true;
          });
        }
        ref.read(loggerProvider).i('⏭️ Preset type detected - auto-skipping pet image upload');
        await Future.delayed(const Duration(milliseconds: 800));
        if (!_isDisposed) {
          await prefsService.setOnboardingState('on-5');
          ref
              .read(navigationServiceProvider)
              .pushReplacementNamed(RoutePaths.uploadHouseImagesScreen);
        }
      }
    } catch (e) {
      ref.read(loggerProvider).e('Error checking preset status: $e');
      if (!_isDisposed) {
        setState(() {
          _isSkipping = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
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
      _statusMessage = 'Validating and uploading pet images...';
    });

    try {
      final logger = ref.read(loggerProvider);
      logger.i('=== STARTING PET IMAGE UPLOAD PROCESS ===');
      final prefsService = ref.read(sharedPreferencesServiceProvider);
      await prefsService.setPetImageGenId('');
      final uploadedCustomImages = _uploadedImages.whereType<File>().toList();
      final hasCustomImages = uploadedCustomImages.isNotEmpty;

      String? petPortraitUrl;
      String? petPortraitKey;
      String? petImageId;

      // Only call API if user uploaded custom images
      if (hasCustomImages) {
        logger.i(
          '🐾 User uploaded ${uploadedCustomImages.length} custom pet images, calling validation API with images',
        );

        try {
          // Step 1: Call validation API for pet images
          final validationService = ref.read(validationServiceProvider);
          final validationResult = await validationService.validateImages(
            uploadedCustomImages,
            context,
          );

          logger.i('✅ API validation successful: $validationResult');

          // Extract the pet portrait URL from the response
          if (validationResult['data'] != null) {
            final data = validationResult['data'];

            // Check if data is a List or Map
            if (data is Map<String, dynamic>) {
              // Handle Map structure
              log('data::::::::::$data');
              await prefsService.setPetImageGenId(data['gen-id']);
              petPortraitUrl = data['url']?.toString();
              petPortraitKey = data['key']?.toString();
              petImageId = data['imageId']?.toString();
            } else if (data is List) {
              // Handle List structure (empty array case)
              logger.i(
                '📝 API returned empty array for data, no pet portrait generated',
              );
            } else {
              logger.i('📝 Unknown data structure: ${data.runtimeType}');
            }

            if (petPortraitUrl != null) {
              logger.i('📸 Extracted pet portrait URL: $petPortraitUrl');
              logger.i('🔑 Extracted pet portrait key: $petPortraitKey');
              logger.i('🆔 Extracted image ID: $petImageId');
            } else {
              logger.i('📝 No pet portrait URL in response');
            }
          } else {
            logger.i('📝 No data in validation response');
          }
        } catch (apiError) {
          // API call failed, navigate to upload house screen
          logger.w(
            '⚠️ API validation failed, navigating to upload house screen: $apiError',
          );
          if (!_isDisposed) {
            setState(() {
              _isUploading = false;
              _statusMessage = '';
              _errorMessage = _getUserFriendlyError(apiError);
            });
          }
          return;
        }
      } else {
        logger.i('📸 User is using default pet images, skipping API call');
        setState(() {
          _statusMessage = 'Processing default images...';
        });
      }

      // Step 2: Prepare images for storage (mix of custom and default)
      final List<File?> imagesToStore = [];
      final List<String> imageReferences = [];

      for (int i = 0; i < 3; i++) {
        if (_uploadedImages[i] != null) {
          // User uploaded custom image for this position
          imagesToStore.add(_uploadedImages[i]!);
          imageReferences.add(_uploadedImages[i]!.path);
        } else {
          // Use default image for this position
          imagesToStore.add(null);
          imageReferences.add(_defaultImages[i]!);
        }
      }

      // Step 3: Store in SharedPreferences
      await prefsService.storePetImages(
        imagesToStore.whereType<File>().toList(),
      );

      // Store pet portrait URL if available (only from successful API call)
      if (petPortraitUrl != null && petPortraitUrl.isNotEmpty) {
        await prefsService.storePetPortraitUrl(petPortraitUrl);
        logger.i('💾 Stored pet portrait URL in preferences: $petPortraitUrl');
      }

      if (petPortraitKey != null && petPortraitKey.isNotEmpty) {
        await prefsService.storePetPortraitKey(petPortraitKey);
        logger.i('💾 Stored pet portrait key in preferences: $petPortraitKey');
      }

      if (petImageId != null && petImageId.isNotEmpty) {
        await prefsService.storePetImageId(petImageId);
        logger.i('💾 Stored pet image ID in preferences: $petImageId');
      }

      // Verify storage
      final storedImages = await prefsService.getPetImages();
      if (storedImages == null || storedImages.isEmpty) {
        throw Exception('Failed to store pet images in SharedPreferences');
      }

      logger.i(
        '✅ All pet images processed successfully, navigating to upload house screen',
      );
      logger.i('📁 Pet image references: $imageReferences');

      // Step 4: Navigate to upload house screen
      if (!_isDisposed) {
        _navigateToUploadHouseScreen();
      }
    } catch (e) {
      if (!_isDisposed) {
        setState(() {
          _isUploading = false;
          _statusMessage = '';
          _errorMessage = _getUserFriendlyError(e);
        });
      }

      ref.read(loggerProvider).e('💥 Pet upload error: $e');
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

  Future<void> _navigateToUploadHouseScreen() async {
    try {
      ref
          .read(navigationServiceProvider)
          .pushNamed(RoutePaths.uploadHouseImagesScreen);
      ref
          .read(loggerProvider)
          .i('➡️ Navigation to upload house screen triggered');
      final prefsService = ref.read(sharedPreferencesServiceProvider);
      prefsService.setOnboardingState('on-5');
      AnalyticsProvider.trackTutorialStage(5, stageName: 'upload_pet');
    } catch (e) {
      ref.read(loggerProvider).e('Navigation error: $e');
      // Fallback navigation using ViewModel
      final uploadPetViewModel = ref.read(uploadPetViewModelProvider);
      uploadPetViewModel.navigateBack(); // This should go to house screen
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
      return 'One or more pet images could not be found. Please upload them again.';
    } else if (errorString.contains('Expected 3 images')) {
      return 'Please upload up to 3 pet images.';
    } else if (errorString.contains('Network error') ||
        errorString.contains('Connection failed')) {
      return 'Network connection failed. Please check your internet and try again.';
    } else if (errorString.contains('Session expired')) {
      return 'Your session has expired. Please login again.';
    } else if (errorString.contains('Server error') ||
        errorString.contains('500')) {
      return 'Oops, there is some error with the server. Please try again in some time';
    } else if (errorString.contains('Images are too large')) {
      return 'Pet images are too large. Please use smaller images (under 5MB).';
    } else if (errorString.contains('Unsupported image format')) {
      return 'Please use JPG or PNG images only.';
    } else if (errorString.contains('Too many requests')) {
      return 'Too many attempts. Please wait a moment and try again.';
    } else if (errorString.contains('timeout') ||
        errorString.contains('timed out')) {
      return 'Request timed out. Please try again.';
    } else if (errorString.contains('type.*String.*subtype.*int')) {
      return 'Data processing error. Please try again.';
    } else {
      return 'Failed to upload pet images: ${(errorString.replaceFirst('Exception: ', '').trim().isEmpty ? "Please try again!" : errorString.replaceFirst('Exception: ', ''))} ';
    }
  }

  // Check if we have any custom images uploaded
  bool get _hasCustomImages {
    return _uploadedImages.any((image) => image != null);
  }

  // Show sample images dialog

  @override
  Widget build(BuildContext context) {
    final _ = ref.read(uploadPetViewModelProvider);
    final res = ref.read(resourceProvider);
    if (_isSkipping) {
      return Scaffold(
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
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      res.themes.darkOrange,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      'Loading...',
                      style: TextStyle(
                        fontSize: 16,
                        color: res.themes.black120,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }


    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (widget.isBackButtonVisible) {
          ref
              .read(navigationServiceProvider)
              .navigateToPreviousOnboardingScreen('on-4');
        } else {
          Navigator.of(context).pop();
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
                          onPressed: () {
                            ref
                                .read(navigationServiceProvider)
                                .navigateToPreviousOnboardingScreen('on-4');
                          },
                        )
                      : SizedBox(),
                  centerTitle: true,
                  title: AppTextStyle().appbarText("Upload Pet Image", context),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: MediaQuery.of(context).size.height * 0.05),
                    Text(
                      "Upload up to 3 photos of your pet so we can meet them!",
                      textAlign: TextAlign.center,
                      style: AppTextStyle().commonTextStyle(
                        fontSize: 16,
                        appFontStyle: AppFontStyle.bold,
                        textColor: res.themes.blackPure,
                      ),
                    ),

                    SizedBox(
                      height: MediaQuery.of(context).size.height * 0.02,
                    ),
                    Text(
                      "• Make sure we can see your pet’s face and chest clearly\n• Only your pet should be in the picture (no people or other pets)\n• Try to use a clean, simple background\n• Make sure the photo is bright and not blurry",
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
                          child: ImageUploadGridBox(
                            isFreeCrop: true,
                            onImageSelected: (file) =>
                                _onImageSelected(0, file),
                            onError: _onImageError,
                            selectedImage: _uploadedImages[0],
                            defaultImagePath: _defaultImages[0]!,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ImageUploadGridBox(
                            isFreeCrop: true,
                            onImageSelected: (file) =>
                                _onImageSelected(1, file),
                            selectedImage: _uploadedImages[1],
                            onError: _onImageError,
                            defaultImagePath: _defaultImages[1]!,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ImageUploadGridBox(
                            isFreeCrop: true,
                            onImageSelected: (file) =>
                                _onImageSelected(2, file),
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
                enabled: _hasCustomImages,
                label: _isUploading
                    ? (_hasCustomImages ? "Validating..." : "Processing...")
                    : "Upload Image",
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
