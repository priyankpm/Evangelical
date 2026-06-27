import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/back_button.dart';

import '../common_utility/route_paths.dart';
import '../logger/log_handler.dart';
import '../models/media_state_model.dart';
import '../provider.dart';
import '../provider/providers.dart';
import '../services/PetService.dart';
import '../styles/resources.dart';
import '../styles/utils/common_constants.dart';
import '../util/app_image_helper.dart';
import '../viewmodel/data_sync/media_download_service.dart';
import '../viewmodel/data_sync/media_storage.dart';
import '../viewmodel/potrait_confirm_screen/potrait_confirm_viewmodel.dart';
import '../viewmodel/video/gif_controller.dart';

class PortraitConfirmScreen extends ConsumerStatefulWidget {
  const PortraitConfirmScreen({super.key, required this.isBackButtonVisible});
  final bool isBackButtonVisible;

  @override
  PortraitConfirmScreenState createState() => PortraitConfirmScreenState();
}

class PortraitConfirmScreenState extends ConsumerState<PortraitConfirmScreen>
    with WidgetsBindingObserver {
  late final Resources _res;
  late Logger _logger;
  String? _petPortraitUrl;
  bool _isLoading = true;
  bool _isGenerating = true;
  bool _isSkipping = false;
  Timer? _pollingTimer;
  final MediaDownloadService _downloadService = MediaDownloadService();
  bool _wasLoadingBeforeBackground = false;
  String? _pendingPetImageGenId;
  bool _isDownloading = false;

  final Map<int, String> _defaultImages = {
    0: livingRoomImage,
    1: bedRoom,
    2:kitchenImage,
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _logger = ref.read(loggerProvider);
    _res = ref.read(resourceProvider);
    _checkAndSkipIfPreset();
  }

  Future<void> _checkAndSkipIfPreset() async {
    try {
      final prefsService = ref.read(sharedPreferencesServiceProvider);
      final isPreset = await prefsService.getIsPresetPetType();

      if (isPreset) {
        if (mounted) {
          setState(() {
            _isSkipping = true;
          });
        }
        _logger.i('⏭️ Preset type detected - auto-skipping portrait confirm');
        await Future.delayed(const Duration(milliseconds: 800));
        if (mounted) {
          await prefsService.setOnboardingState('on-7');
          ref.read(navigationServiceProvider).pushReplacementNamed(RoutePaths.describeYourSelfScreen);
        }
      } else {
        _checkPortraitStatus();
      }
    } catch (e) {
      _logger.e('Error checking preset status: $e');
      if (mounted) {
        setState(() {
          _isSkipping = false;
        });
      }
      _checkPortraitStatus();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollingTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
        _wasLoadingBeforeBackground = _isLoading || _isGenerating;
        _logger.i(
          '📱 App going to background, loading state: $_wasLoadingBeforeBackground',
        );
        if (_pollingTimer != null && _pollingTimer!.isActive) {
          _logger.i('⏸️ Pausing portrait polling while app is in background');
          _pollingTimer?.cancel();
        }
        break;

      case AppLifecycleState.resumed:
        _logger.i(
          '📱 App resumed from background, was loading: $_wasLoadingBeforeBackground',
        );
        if (_wasLoadingBeforeBackground && _pendingPetImageGenId != null) {
          _logger.i(
            '▶️ Resuming portrait polling for ID: $_pendingPetImageGenId',
          );
          if (mounted) {
            setState(() {
              _isLoading = true;
              if (_petPortraitUrl == null || _petPortraitUrl!.isEmpty) {
                _isGenerating = true;
              }
            });
          }
          _pollPortraitStatus(_pendingPetImageGenId!);
        } else if (_wasLoadingBeforeBackground) {
          _logger.i('🔄 Re-checking portrait status after resume');
          _checkPortraitStatus();
        }
        _wasLoadingBeforeBackground = false;
        break;

      default:
        break;
    }
  }

  Future<void> _checkPortraitStatus() async {
    try {
      final prefsService = ref.read(sharedPreferencesServiceProvider);
      final petImageGenId = await prefsService.getPetImageGenId();

      if (petImageGenId == null || petImageGenId.isEmpty) {
        _logger.w('⚠️ No petImageGenId found, loading existing portrait URL');
        _pendingPetImageGenId = null;
        await _loadPetPortraitUrl();
        return;
      }

      _logger.i('🔄 Checking portrait status for ID: $petImageGenId');
      _pendingPetImageGenId = petImageGenId;
      await _pollPortraitStatus(petImageGenId);
    } catch (e) {
      _logger.e('❌ Error checking portrait status: $e');
      await _loadPetPortraitUrl();
    }
  }

  Future<void> _pollPortraitStatus(String petImageGenId) async {
    try {
      if (!mounted) return;

      final petService = ref.read(petServiceProvider);
      final response = await petService.checkPortraitStatus(petImageGenId);

      if (!mounted) return;

      final data = response['data'] ?? response;
      final status = data['status'] as String?;
      final url = data['url'] as String?;

      _logger.i(
        '📊 Portrait status: $status, URL: ${url?.isNotEmpty ?? false ? "Available" : "Not available"}',
      );

      if (status == 'Pending' || (url == null || url.isEmpty)) {
        if (!mounted) return;

        if (!_isGenerating) {
          setState(() {
            _isGenerating = true;
            _isLoading = true;
          });
        }

        _pollingTimer?.cancel();
        _pollingTimer = Timer(const Duration(seconds: 5), () {
          if (mounted) {
            _pollPortraitStatus(petImageGenId);
          }
        });
      } else if (status != null && url.isNotEmpty) {
        _logger.i('✅ Portrait URL available, starting download process: $url');
        _pollingTimer?.cancel();
        if (!mounted) return;
        setState(() {
          _isGenerating = false;
          _isDownloading = true;
        });

        _pendingPetImageGenId = null;
        await _downloadAndStorePortrait(url);
      } else {
        _pendingPetImageGenId = null;
        if (!mounted) return;
        setState(() {
          _isGenerating = false;
          _isLoading = false;
        });
        await _loadPetPortraitUrl();
      }
    } catch (e) {
      _logger.e('❌ Error polling portrait status: $e');
      _pendingPetImageGenId = null;
      if (!mounted) return;
      setState(() {
        _isGenerating = false;
        _isLoading = false;
      });
      await _loadPetPortraitUrl();
    }
  }

  Future<void> _downloadAndStorePortrait(String url) async {
    try {
      if (!mounted) return;
      _logger.i('📥 Starting portrait download from: $url');
      _logger.i('🗑️ Cleaning up old portraits before download');
      final existingPortraits = await MediaStorage.getMediaByType('portrait');

      if (existingPortraits.isNotEmpty) {
        _petPortraitUrl = existingPortraits.first.downloadedAssetPath;
        _isLoading = false;
        _isGenerating = false;
        _isDownloading = false;
        return;
      }

      // final existingPortraits = await MediaStorage.getMediaByType('portrait');
      // for (var portrait in existingPortraits) {
      //   await MediaStorage.deleteMedia(portrait.key);
      // }
      if (!mounted) return;
      final portraitKey = 'portrait';
      final localPath = await _downloadService.downloadMedia(
        url: url,
        key: portraitKey,
        type: 'portrait',
      );
      if (!mounted) return;
      if (localPath != null && await File(localPath).exists()) {
        _logger.i('✅ Portrait downloaded successfully to: $localPath');
        final portraitMedia = MediaStateModel(
          key: portraitKey,
          type: 'portrait',
          action: 'portrait',
          downloadedAssetPath: localPath,
          downloadedAt: DateTime.now(),
          isDownloaded: true,
        );
        print("portraitMedia.key${portraitMedia.key}");
        print("portraitMedia.key${portraitMedia.downloadedAssetPath}");
        await MediaStorage.saveMedia(portraitMedia);
        _logger.i('💾 Portrait stored in MediaStorage');
        if (!mounted) return;
        _logger.i(
          '✅ Portrait saved - VideoController will load it on next initialization',
        );
        setState(() {
          _petPortraitUrl = localPath;
          _isLoading = false;
          _isGenerating = false;
          _isDownloading = false;
        });
      } else {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _isGenerating = false;
          _isDownloading = false;
        });
        await _loadPetPortraitUrl();
      }
    } catch (e) {
      _logger.e('❌ Error downloading portrait: $e');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _isGenerating = false;
        _isDownloading = false;
      });
      await _loadPetPortraitUrl();
    }
  }

  Future<void> _loadPetPortraitUrl() async {
    try {
      if (!mounted) return;
      String? portraitPath;
      try {
        portraitPath = ref
            .read(videoControllerProvider.notifier)
            .getPortraitPath();
      } catch (e) {
        _logger.w('⚠️ Could not access gif_controller (may be disposed): $e');
        portraitPath = null;
      }

      if (portraitPath != null && portraitPath.isNotEmpty) {
        if (await File(portraitPath).exists()) {
          _logger.i('✅ Loaded portrait from gif_controller: $portraitPath');
          if (!mounted) return;
          setState(() {
            _petPortraitUrl = portraitPath;
            _isLoading = false;
            _isGenerating = false;
            _isDownloading = false;
          });
          return;
        }
      }
      _logger.i('🖼️ No portrait in gif_controller, trying SharedPreferences');
      final prefsService = ref.read(sharedPreferencesServiceProvider);
      final url = await prefsService.getPetPortraitUrl();
      if (!mounted) return;
      if (url != null && url.isNotEmpty) {
        _logger.i('✅ Loaded pet portrait URL from SharedPreferences: $url');
        setState(() {
          _petPortraitUrl = url;
        });
      } else {
        _logger.w('⚠️ No pet portrait URL found');
        if (_pendingPetImageGenId == null) {
          _logger.w('⚠️ Using default image');
        } else {
          _logger.i('🔄 Still waiting for generation, keeping loading state');
        }
      }
    } catch (e) {
      _logger.e('💥 Error loading pet portrait URL: $e');
    } finally {
      if (!mounted) return;
      if (_pendingPetImageGenId == null && !_isDownloading) {
        setState(() {
          _isLoading = false;
          _isGenerating = false;
        });
      } else {
        _logger.i('🔄 Keeping loading state, generation in progress');
      }
    }
  }

  String _getLivingRoomImage() {
    final backgroundState = ref.read(useBackgroundImageProvider);
    if (backgroundState.isNotEmpty && backgroundState.imageExistsAt(0)) {
      final livingRoomPath = backgroundState.getImageAt(0)!;
      if (!livingRoomPath.startsWith('assets/')) {
        final file = File(livingRoomPath);
        if (file.existsSync()) {
          return livingRoomPath;
        }
      } else {
        return livingRoomPath;
      }
    }
    return _defaultImages[0]!;
  }

  @override
  Widget build(BuildContext context) {
    final _ = ref.watch(portraitConfirmProvider);
    final portraitConfirmViewModel = ref.read(portraitConfirmProvider.notifier);

    if (_isGenerating || _isDownloading || _isSkipping) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          _logger.i('🚫 Back navigation blocked during generation/download');
        },
        child: Scaffold(
          backgroundColor: _res.themes.appbarColor,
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
                        _res.themes.darkOrange,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Text(
                        _isSkipping ? '' : 'We are generating your pet image',
                        style: TextStyle(
                          fontSize: 16,
                          color: _res.themes.black120,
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
        ),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        ref
            .read(navigationServiceProvider)
            .handleOnboardingSystemBack(context, 'on-6');
      },
      child: Scaffold(
        backgroundColor: _res.themes.appbarColor,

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
                            if (Navigator.of(context).canPop()) {
                              Navigator.of(context).pop();
                            } else {
                              // Navigate to previous onboarding screen (on-6 -> uploadHouseImagesScreen)
                              ref
                                  .read(navigationServiceProvider)
                                  .navigateToPreviousOnboardingScreen('on-6');
                            }
                          },
                        )
                      : SizedBox(),
                  centerTitle: true,
                  title: AppTextStyle().appbarText(
                    "Does this look like your pet?",
                    context,
                  ),
                ),
                SizedBox(height: MediaQuery.of(context).size.height * 0.07),
                _buildPetImageWithBackgroundFrame(),
                Spacer(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _customButton(
                      "No",
                      Colors.white,
                      _res.themes.black120,
                      onPressed: () =>
                          _confirmPortrait(false, portraitConfirmViewModel),
                    ),
                    const SizedBox(width: 20),

                    _customButtonWithGradient(
                      "Yes",
                      _res.themes.black120,
                      onPressed: () =>
                          _confirmPortrait(true, portraitConfirmViewModel),
                    ),
                  ],
                ),
                SizedBox(height: MediaQuery.of(context).size.height * 0.06),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPetImageWithBackgroundFrame() {
    return Center(
      child: Container(
        width: 300, // Fixed width for frame
        height: 300, // Increased by 100px (from 250 to 350)
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: [],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(
            10,
          ), // Slightly smaller than frame
          child: Stack(
            children: [
              // Background Image ONLY inside the frame
              Positioned.fill(
                child: AppImageHelper.buildImage(
                  _getLivingRoomImage(),
                  boxFit: BoxFit.cover,
                ),
                // Image.asset(
                //   _getLivingRoomImage(),
                //   fit: BoxFit.cover,
                //   errorBuilder: (context, error, stackTrace) {
                //     return Container(color: const Color(0xFFF5E1C0));
                //   },
                // ),
              ),

              // Pet Image on top of the background
              Center(child: _buildPetImageContent()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPetImageContent() {
    if (_petPortraitUrl != null && _petPortraitUrl!.isNotEmpty) {
      return Container(
        width: 250,
        height: 300,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: _petPortraitUrl!.startsWith('http')
              ? Image.network(
            _petPortraitUrl!,
            width: 250,
            height: 300,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              _logger.e('❌ Error loading network image: $error');
              return _buildDefaultImageContent();
            },
          )
              : Image.file(
                  File(_petPortraitUrl!),
                  width: 250,
                  height: 300,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    _logger.e('❌ Error loading local image: $error');
                    return _buildDefaultImageContent();
                  },
                ),
        ),
      );
    }

    // Fallback to default image if no URL is available
    return _buildDefaultImageContent();
  }

  Widget _buildDefaultImageContent() {
    return Container(
      width: 250, // Smaller than frame
      height: 300, // Adjusted for new frame height
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: Colors.white.withValues(alpha: 0.9),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 8,
            spreadRadius: 1,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.asset(
          catSImage, // Default image
          width: 250,
          height: 300,
          fit: BoxFit.cover,
        ),
      ),
    );
  }

  void _confirmPortrait(bool isConfirmed, PortraitConfirmViewModel viewModel) {
    if (mounted) {
      _logger.i('👤 User confirmed portrait: $isConfirmed');
      viewModel.confirmPortrait(
        isConfirmed,
        context,
        path: _petPortraitUrl,
        iFromOnStage: widget.isBackButtonVisible,
      );
    }
  }

  Widget _customButton(
    String text,
    Color bgColor,
    Color txtColor, {
    VoidCallback? onPressed,
  }) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        height: 55,
        width: 130,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Color(0x80B15600), width: 1.5),
        ),
        child: Center(
          child: Text(
            text,
            style: AppTextStyle().commonTextStyle(
              fontSize: 16,
              appFontStyle: AppFontStyle.medium,
              textColor: Colors.black,
            ),
          ),
        ),
      ),
    );
  }

  Widget _customButtonWithGradient(
    String text,
    Color txtColor, {
    VoidCallback? onPressed,
  }) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        height: 55,
        width: 130,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0x80FFD288), Color(0x80B15600)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Center(
          child: Text(
            text,
            style: AppTextStyle().commonTextStyle(
              fontSize: 16,
              appFontStyle: AppFontStyle.medium,
              textColor: Colors.black,
            ),
          ),
        ),
      ),
    );
  }
}
