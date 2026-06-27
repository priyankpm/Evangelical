import 'dart:developer';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:iconify_flutter/iconify_flutter.dart';
import 'package:iconify_flutter/icons/ic.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:whiskers_flutter_app/src/enum/pet_activity_enum.dart';
import 'package:whiskers_flutter_app/src/models/memory_frame_model.dart';
import 'package:whiskers_flutter_app/src/provider.dart';
import 'package:whiskers_flutter_app/src/styles/resources.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';
import 'package:whiskers_flutter_app/src/util/app_image_helper.dart';
import 'package:whiskers_flutter_app/src/viewmodel/data_sync/media_storage.dart';
import 'package:whiskers_flutter_app/src/viewmodel/video/gif_controller.dart';
import 'package:whiskers_flutter_app/src/widgets/report/feedback_dialog.dart';
import 'package:whiskers_flutter_app/src/widgets/video_screen/activity_screens/memory_wall_screen.dart';

import '../common_utility/route_paths.dart';

class RewardMemoryScreen extends ConsumerStatefulWidget {
  final MemoryFrameModel? memoryFrameModel;
  final String? capturedPath;

  const RewardMemoryScreen({
    this.memoryFrameModel,
    this.capturedPath,
    super.key,
  });

  @override
  ConsumerState<RewardMemoryScreen> createState() => _RewardSelfieScreenState();
}

class _RewardSelfieScreenState extends ConsumerState<RewardMemoryScreen> {
  CameraController? _cameraController;
  late final Resources _res;
  final GlobalKey _screenshotKey = GlobalKey();
  bool _isCameraInitialized = false;
  String? _capturedImagePath;
  Offset _petPosition = const Offset(0.5, 0.5);
  bool _isProcessing = false;
  double _petScale = 1.0;
  double _baseScale = 1.0;
  bool _isSaving = false;

  double? _originalImageWidth;
  double? _originalImageHeight;
  double? displayWidth;
  double? displayHeight;
  String? _petPortraitUrl;
  bool _isEditMode = false;

  // New variables for portrait selection
  List<String> _portraitPaths = [];
  bool _isLoadingPortraits = false;
  bool _isFromCamera = false;
  int _selectedPortraitIndex = 0;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _res = ref.read(resourceProvider);
    _loadPetPortraitUrl();
    _loadPortraitImages();

    if (widget.capturedPath == null) {
      _initializeCamera();
    }
    _isEditMode = widget.memoryFrameModel?.imagePath.isNotEmpty ?? false;
    if (widget.capturedPath != null && widget.capturedPath!.isNotEmpty) {
      _isEditMode = true;
      _isFromCamera = false;
      _assignPicture(widget.capturedPath!, isFromCamera: false);
    } else if (widget.memoryFrameModel?.imagePath.isNotEmpty ?? false) {
      _isEditMode = true;
      _isFromCamera = false;
    } else {
      _isEditMode = false;
    }
  }

  Future<void> _loadPetPortraitUrl() async {
    try {
      final portraitPath = ref
          .read(videoControllerProvider.notifier)
          .getPortraitPath();

      if (portraitPath != null && portraitPath.isNotEmpty) {
        final file = File(portraitPath);
        if (file.existsSync()) {
          setState(() {
            _petPortraitUrl = portraitPath;
          });
        }
      } else {
        final prefsService = ref.read(sharedPreferencesServiceProvider);
        final url = await prefsService.getPetPortraitUrl();

        if (url != null && url.isNotEmpty) {
          setState(() {
            _petPortraitUrl = url;
          });
        }
      }
    } catch (e) {
      log("ERROR loading pet portrait: $e");
    }
  }

  Future<void> _loadPortraitImages() async {
    setState(() {
      _isLoadingPortraits = true;
    });
    try {
      final allMedia = await MediaStorage.getAllMedia();
      final allPortraits = allMedia
          .where(
            (media) =>
                media.action.contains('portrait') &&
                media.isDownloaded &&
                media.downloadedAssetPath.isNotEmpty,
          )
          .map((media) => media.downloadedAssetPath)
          .toList();

      allPortraits.sort((a, b) {
        if (a == _petPortraitUrl) return -1;
        if (b == _petPortraitUrl) return 1;
        return a.compareTo(b);
      });

      setState(() {
        _portraitPaths = allPortraits;
        _selectedPortraitIndex = 0;
        _isLoadingPortraits = false;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scrollController.hasClients) {
          _scrollController.jumpTo(0.0);
        }
      });
    } catch (e) {
      log("ERROR loading portrait images: $e");
      setState(() {
        _portraitPaths = [];
        _isLoadingPortraits = false;
      });
    }
  }

  void _scrollToCenter(int index, {bool animate = true}) {
    if (!_scrollController.hasClients) return;
    final itemSize = MediaQuery.of(context).size.height * 0.08;
    final itemSpacing = 20.0;
    final unselectedSize = itemSize * 0.75;
    final totalItemWidth = unselectedSize + itemSpacing;
    final targetScroll = index * totalItemWidth;
    if (animate) {
      _scrollController.animateTo(
        targetScroll.clamp(0.0, _scrollController.position.maxScrollExtent),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.jumpTo(
            targetScroll.clamp(0.0, _scrollController.position.maxScrollExtent),
          );
        }
      });
    }
  }

  void _onPortraitSelected(int index) {
    setState(() {
      _selectedPortraitIndex = index;
      _petPortraitUrl = _portraitPaths[index];
    });

    _scrollToCenter(index);
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      final frontCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      _cameraController = CameraController(
        frontCamera,
        ResolutionPreset.high,
        enableAudio: false,
      );

      await _cameraController!.initialize();
      if (mounted) {
        setState(() {
          _isCameraInitialized = true;
        });
      }
    } catch (e) {
      debugPrint('Error initializing camera: $e');
    }
  }

  Future<void> _assignPicture(
    String pickedImage, {
    required bool isFromCamera,
  }) async {
    setState(() {
      _isProcessing = true;
    });

    try {
      final imageFile = File(pickedImage);
      final imageBytes = await imageFile.readAsBytes();
      final decodedImage = await decodeImageFromList(imageBytes);

      setState(() {
        _capturedImagePath = pickedImage;
        _originalImageWidth = decodedImage.width.toDouble();
        _originalImageHeight = decodedImage.height.toDouble();
        displayWidth = MediaQuery.of(context).size.width;
        displayHeight = MediaQuery.of(context).size.height;
        _isProcessing = false;
        _isFromCamera = isFromCamera;
      });

      decodedImage.dispose();
    } catch (e) {
      debugPrint('Error taking picture: $e');
      setState(() {
        _isProcessing = false;
      });
    }
  }

  Future<void> _takePicture() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      final image = await _cameraController!.takePicture();
      final imageFile = File(image.path);
      final imageBytes = await imageFile.readAsBytes();
      final decodedImage = await decodeImageFromList(imageBytes);

      setState(() {
        _capturedImagePath = image.path;
        _originalImageWidth = decodedImage.width.toDouble();
        _originalImageHeight = decodedImage.height.toDouble();
        displayWidth = MediaQuery.of(context).size.width;
        displayHeight = MediaQuery.of(context).size.height;
        _isProcessing = false;
        _isFromCamera = true;
      });

      decodedImage.dispose();
    } catch (e) {
      debugPrint('Error taking picture: $e');
      setState(() {
        _isProcessing = false;
      });
    }
  }

  void _retakePicture() {
    setState(() {
      _capturedImagePath = null;
      _petPosition = const Offset(0.5, 0.5);
      _petScale = 1.0;
      _baseScale = 1.0;
      _originalImageWidth = null;
      _originalImageHeight = null;
      _isFromCamera = false;
    });
  }

  Future<void> _savePicture() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final screenshotBytes = await _captureScreenshot();

      if (screenshotBytes == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to capture screenshot'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() {
          _isSaving = false;
        });
        return;
      }
      final directory = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final filePath = '${directory.path}/pet_memory_$timestamp.png';
      final imageFile = File(filePath);
      await imageFile.writeAsBytes(screenshotBytes);
      final image = await decodeImageFromList(screenshotBytes);
      final aspectRatio = image.width / image.height;
      image.dispose();
      final category = FrameSelector.getAspectRatioCategory(aspectRatio);
      final allFrames = ref.read(memoryFrameProvider);
      final countForThisAspectRatio =
          FrameSelector.countFramesWithSameAspectRatio(allFrames, category);
      final frameConfig = FrameSelector.selectFrameByCount(
        aspectRatio,
        countForThisAspectRatio,
      );

      if (_isEditMode) {
        final memoryFrame = MemoryFrameModel(
          imagePath: imageFile.path,
          framePath: frameConfig.framePath,
          title: widget.memoryFrameModel?.title ?? '',
          createdAt: widget.memoryFrameModel?.createdAt,
          imageId: widget.memoryFrameModel?.imageId,
          IsFromApp: true,
          memoryFrameType: frameConfig.frameType.name,
          petId: widget.memoryFrameModel?.petId,
          shares: widget.memoryFrameModel?.shares,
          userId: widget.memoryFrameModel?.userId,
          id: widget.memoryFrameModel?.id,
        );

        await ref
            .read(memoryFrameProvider.notifier)
            .addOrUpdateFrame(memoryFrame, context, isFromReward: true);

        await ref.read(memoryFrameProvider.notifier).init();

        if (mounted) {
          Navigator.pop(context, _capturedImagePath);
        }
      } else {
        final tempId = DateTime.now().millisecondsSinceEpoch.toString();
        final memoryFrame = MemoryFrameModel(
          imagePath: imageFile.path,
          framePath: frameConfig.framePath,
          title: '',
          createdAt: DateTime.now(),
          imageId: widget.memoryFrameModel?.imageId,
          IsFromApp: true,
          memoryFrameType: frameConfig.frameType.name,
          petId: widget.memoryFrameModel?.petId,
          shares: 0,
          userId: widget.memoryFrameModel?.userId,
          id: tempId,
          isSelfieFrame: true,
        );
        final actualFrameId = await ref
            .read(memoryFrameProvider.notifier)
            .addOrUpdateFrame(memoryFrame, context, isFromReward: true);
        await ref.read(memoryFrameProvider.notifier).init();

        if (mounted) {
          final updatedFrames = ref.read(memoryFrameProvider);
          final createdFrame = updatedFrames.firstWhere(
            (frame) => frame.id == actualFrameId,
            orElse: () => memoryFrame.copyWith(id: actualFrameId),
          );
          Navigator.pop(context, imageFile.path);
          await ref
              .read(navigationServiceProvider)
              .pushNamed(RoutePaths.memoryEditScreen, arguments: createdFrame);
        }
      }
    } catch (e) {
      debugPrint('Error saving picture: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Server Error, Please try again'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _showImageSourceBottomSheet() {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Gallery'),
                onTap: () async {
                  Navigator.pop(context);
                  final picker = ImagePicker();
                  final picked = await picker.pickImage(
                    source: ImageSource.gallery,
                  );

                  if (picked != null) {
                    _assignPicture(picked.path, isFromCamera: false);
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera),
                title: const Text('Camera'),
                onTap: () async {
                  Navigator.pop(context);
                  _retakePicture();
                  if (_isCameraInitialized == false) {
                    _initializeCamera();
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        leadingWidth: 75,
        leading: _capturedImagePath == null
            ? Container(
                margin: const EdgeInsets.symmetric(horizontal: 15),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Center(
                    child: const Icon(Icons.close, color: Colors.white),
                  ),
                ),
              )
            : const SizedBox(),
        backgroundColor: Colors.transparent,
        actions: [
          GestureDetector(
            onTap: () {
              showDialog(
                context: context,
                builder: (context) => FeedbackDialog(
                  screeName: 'MemorySelfie',
                  asset: 'MemorySelfie',
                  assetPath: '',
                  action: _portraitPaths[_selectedPortraitIndex],
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.only(right: 12.0),
              child: SizedBox(
                width: 30,
                child: Iconify(Ic.baseline_warning_amber, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: _capturedImagePath != null
            ? _buildEditView(screenWidth, screenHeight)
            : _buildCameraView(),
      ),
    );
  }

  Widget screenShotContent(double screenWidth, double screenHeight) {
    if (_originalImageWidth == null || _originalImageHeight == null) {
      return const SizedBox.shrink();
    }
    final containerWidth = _originalImageWidth!;
    final containerHeight = _originalImageHeight!;
    final petSize = (200 * _petScale) * (containerWidth / screenWidth);
    return Positioned(
      top: -10000,
      left: 0,
      child: RepaintBoundary(
        key: _screenshotKey,
        child: Container(
          width: containerWidth,
          height: containerHeight,
          clipBehavior: Clip.hardEdge,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(0)),
          child: Stack(
            children: [
              Positioned.fill(
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.rotationY(_isFromCamera ? 3.14159 : 0.0),
                  child: Image.file(
                    File(_capturedImagePath!),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              Positioned(
                left: _petPosition.dx * containerWidth - (petSize / 2),
                top: _petPosition.dy * containerHeight - (petSize / 2),
                child: SizedBox(
                  width: petSize,
                  height: petSize,
                  child: AppImageHelper.buildImage(
                    _petPortraitUrl ??
                        ref
                            .read(videoControllerProvider.notifier)
                            .portraitImage(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCameraView() {
    if (!_isCameraInitialized || _cameraController == null) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }

    return Stack(
      children: [
        Positioned.fill(
          child: FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: _cameraController!.value.previewSize!.height,
              height: _cameraController!.value.previewSize!.width,
              child: CameraPreview(_cameraController!),
            ),
          ),
        ),

        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 30),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.6),
                  Colors.transparent,
                ],
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GestureDetector(
                  onTap: _isProcessing ? null : _takePicture,
                  child: Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 4),
                      color: _isProcessing
                          ? Colors.grey
                          : Colors.white.withValues(alpha: 0.3),
                    ),
                    child: _isProcessing
                        ? const Center(
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEditView(double screenWidth, double screenHeight) {
    final bottomPadding = MediaQuery.of(context).size.height * 0.115;
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: Padding(
            padding: EdgeInsets.only(bottom: bottomPadding),
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.rotationY(_isFromCamera ? 3.14159 : 0.0),
              child: Image.file(File(_capturedImagePath!), fit: BoxFit.contain),
            ),
          ),
        ),
        Positioned.fill(
          child: Padding(
            padding: EdgeInsets.only(bottom: bottomPadding),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final imageAspectRatio =
                    _originalImageWidth! / _originalImageHeight!;
                final screenAspectRatio =
                    constraints.maxWidth / constraints.maxHeight;
                double displayWidth;
                double displayHeight;
                double offsetX = 0;
                double offsetY = 0;
                if (imageAspectRatio > screenAspectRatio) {
                  displayWidth = constraints.maxWidth;
                  displayHeight = displayWidth / imageAspectRatio;
                  offsetY = (constraints.maxHeight - displayHeight) / 2;
                } else {
                  displayHeight = constraints.maxHeight;
                  displayWidth = displayHeight * imageAspectRatio;
                  offsetX = (constraints.maxWidth - displayWidth) / 2;
                }
                final petSize = 200 * _petScale;
                return Stack(
                  children: [
                    Positioned(
                      left: offsetX,
                      top: offsetY,
                      width: displayWidth,
                      height: displayHeight,
                      child: ClipRect(
                        child: GestureDetector(
                          onScaleStart: (details) => _baseScale = _petScale,
                          onScaleUpdate: (details) {
                            setState(() {
                              _petScale = (_baseScale * details.scale).clamp(
                                0.5,
                                3.0,
                              );

                              final currentPetSize = 200 * _petScale;

                              if (details.focalPointDelta.dx != 0 ||
                                  details.focalPointDelta.dy != 0) {
                                final currentCenterX =
                                    _petPosition.dx * displayWidth;
                                final currentCenterY =
                                    _petPosition.dy * displayHeight;
                                final newCenterX =
                                    currentCenterX + details.focalPointDelta.dx;
                                final newCenterY =
                                    currentCenterY + details.focalPointDelta.dy;

                                final minX = -0.2 * currentPetSize;
                                final maxX =
                                    displayWidth + 0.2 * currentPetSize;
                                final minY = -0.2 * currentPetSize;
                                final maxY =
                                    displayHeight + 0.2 * currentPetSize;

                                _petPosition = Offset(
                                  newCenterX.clamp(minX, maxX) / displayWidth,
                                  newCenterY.clamp(minY, maxY) / displayHeight,
                                );
                              }
                            });
                          },
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Positioned(
                                left:
                                    (_petPosition.dx * displayWidth) -
                                    (petSize / 2),
                                top:
                                    (_petPosition.dy * displayHeight) -
                                    (petSize / 2),
                                child: SizedBox(
                                  width: petSize,
                                  height: petSize,
                                  child: AppImageHelper.buildImage(
                                    _petPortraitUrl ??
                                        ref
                                            .read(
                                              videoControllerProvider.notifier,
                                            )
                                            .portraitImage(),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),

        screenShotContent(screenWidth, screenHeight),

        Positioned(
          bottom: MediaQuery.of(context).size.height * 0.135,
          left: 0,
          right: 0,
          child: _buildPortraitCarousel(),
        ),

        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [Colors.black, Colors.black],
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _showImageSourceBottomSheet(),
                        child: Container(
                          height: 50,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                          child: Center(
                            child: Text(
                              'Retake',
                              style: AppTextStyle().commonTextStyle(
                                fontSize: 16,
                                appFontStyle: AppFontStyle.bold,
                                textColor: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GestureDetector(
                        onTap: _isSaving ? null : _savePicture,
                        child: Container(
                          height: 50,
                          decoration: BoxDecoration(
                            gradient: _isSaving
                                ? LinearGradient(
                                    colors: [
                                      Colors.grey.shade400,
                                      Colors.grey.shade500,
                                    ],
                                  )
                                : _res.themes.buttonGradient,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: _isSaving
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2.5,
                                    ),
                                  )
                                : Text(
                                    'Save Memory',
                                    style: AppTextStyle().commonTextStyle(
                                      fontSize: 16,
                                      appFontStyle: AppFontStyle.bold,
                                      textColor: _res.themes.blackPure,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPortraitCarousel() {
    if (_isLoadingPortraits) {
      return SizedBox(
        height: MediaQuery.of(context).size.height * 0.1,
        child: const Center(
          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
        ),
      );
    }

    if (_portraitPaths.isEmpty) {
      return const SizedBox.shrink();
    }

    final screenWidth = MediaQuery.of(context).size.width;
    final itemSize = MediaQuery.of(context).size.height * 0.08;
    final itemSpacing = 20.0;

    return Container(
      height: MediaQuery.of(context).size.height * 0.1,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Colors.black.withValues(alpha: 0.8),
            Colors.black.withValues(alpha: 0.3),
            Colors.black.withValues(alpha: 0.3),
            Colors.black.withValues(alpha: 0.8),
          ],
          stops: const [0.0, 0.15, 0.85, 1.0],
        ),
      ),
      child: ListView.builder(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(
          horizontal: screenWidth / 2 - itemSize / 2,
        ),
        itemCount: _portraitPaths.length,
        itemBuilder: (context, index) {
          final isSelected = _selectedPortraitIndex == index;
          final size = isSelected ? itemSize : itemSize * 0.75;

          return GestureDetector(
            onTap: () => _onPortraitSelected(index),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              width: size,
              height: size,
              margin: EdgeInsets.symmetric(
                horizontal: itemSpacing / 2,
                vertical: (MediaQuery.of(context).size.height * 0.1 - size) / 2,
              ),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected
                      ? _res.themes.lightOrange
                      : Colors.white.withValues(alpha: 0.5),
                  width: isSelected ? 3 : 2,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: _res.themes.lightOrange.withValues(alpha: 0.5),
                          blurRadius: 5,
                          spreadRadius: 2,
                        ),
                      ]
                    : null,
              ),
              child: ClipOval(
                child: AppImageHelper.buildImage(
                  _portraitPaths[index],
                  boxFit: BoxFit.cover,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<Uint8List?> _captureScreenshot() async {
    try {
      await Future.delayed(const Duration(milliseconds: 100));
      RenderRepaintBoundary boundary =
          _screenshotKey.currentContext!.findRenderObject()
              as RenderRepaintBoundary;
      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      ByteData? byteData = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      image.dispose();
      return byteData?.buffer.asUint8List();
    } catch (e) {
      print('Error capturing screenshot: $e');
      return null;
    }
  }
}
