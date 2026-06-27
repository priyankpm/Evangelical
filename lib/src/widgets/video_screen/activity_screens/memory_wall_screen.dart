import 'dart:developer';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:showcaseview/showcaseview.dart';
import 'package:whiskers_flutter_app/src/models/memory_frame_model.dart';
import 'package:whiskers_flutter_app/src/provider.dart';
import 'package:whiskers_flutter_app/src/styles/resources.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';
import 'package:whiskers_flutter_app/src/util/app_showcase.dart';
import 'package:whiskers_flutter_app/src/view/RewardMemoryScreen.dart';

import '../../../common_utility/common_utility.dart';
import '../../../common_utility/image_utils.dart';
import '../../../enum/memory_frame_type.dart';
import '../../../services/SharedPreferencesService.dart';

const String squareFrame = 'assets/memory/goldenPhotoFrame.png';
const String squareFrame_1 = 'assets/memory/goldenPhotoFrame_1.png';

const String landscapeFrame = 'assets/memory/landscapeFrame.png';
const String landscapeFrame_1 = 'assets/memory/landscapeFrame_1.png';

const String portraitFrame = 'assets/memory/portraitFrame.png';
const String portraitFrame_1 = 'assets/memory/portraitFrame_1.png';

enum AspectRatioCategory { square, landscape, portrait }

class FrameConfig {
  final String framePath;
  final MemoryFrameType frameType;
  final AspectRatioCategory category;

  FrameConfig(this.framePath, this.frameType, this.category);
}

class FrameSelector {
  static AspectRatioCategory getAspectRatioCategory(double aspectRatio) {
    if (aspectRatio >= 0.95 && aspectRatio <= 1.05) {
      return AspectRatioCategory.square;
    } else if (aspectRatio > 1.05) {
      return AspectRatioCategory.landscape;
    } else {
      return AspectRatioCategory.portrait;
    }
  }

  static FrameConfig selectFrameByCount(
    double aspectRatio,
    int countForThisAspectRatio,
  ) {
    final category = getAspectRatioCategory(aspectRatio);

    final useAlternate = countForThisAspectRatio % 2 == 1;

    if (category == AspectRatioCategory.square) {
      return FrameConfig(
        useAlternate ? squareFrame_1 : squareFrame,
        MemoryFrameType.square,
        category,
      );
    } else if (category == AspectRatioCategory.landscape) {
      return FrameConfig(
        useAlternate ? landscapeFrame_1 : landscapeFrame,
        MemoryFrameType.rectangle,
        category,
      );
    } else {
      return FrameConfig(
        useAlternate ? portraitFrame_1 : portraitFrame,
        MemoryFrameType.rectangle,
        category,
      );
    }
  }

  static int countFramesWithSameAspectRatio(
    List<MemoryFrameModel> allFrames,
    AspectRatioCategory category,
  ) {
    int count = 0;
    for (var frame in allFrames) {
      if (frame.imagePath.isEmpty) continue;

      if (category == AspectRatioCategory.square) {
        if (frame.framePath.contains('goldenPhotoFrame')) {
          count++;
        }
      } else if (category == AspectRatioCategory.landscape) {
        if (frame.framePath.contains('landscapeFrame')) {
          count++;
        }
      } else if (category == AspectRatioCategory.portrait) {
        if (frame.framePath.contains('portraitFrame')) {
          count++;
        }
      }
    }
    return count;
  }
}

class MemoryWallScreen extends ConsumerStatefulWidget {
  const MemoryWallScreen({super.key});

  @override
  MemoryWallScreenState createState() => MemoryWallScreenState();
}

class MemoryWallScreenState extends ConsumerState<MemoryWallScreen>
    with SingleTickerProviderStateMixin {
  final ScrollController scrollController = ScrollController();
  late final Resources res;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  final GlobalKey _emptyFrameKey = GlobalKey();
  bool _memoryShowcaseShown = false;
  bool _isDataLoaded = false;

  @override
  void initState() {
    super.initState();
    res = ref.read(resourceProvider);
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    );
    _initializeData();
  }

  Future<void> _initializeData() async {
    await ref.read(memoryFrameProvider.notifier).init();
    if (mounted) {
      setState(() {
        _isDataLoaded = true;
      });
      _fadeController.forward();
      _checkAndShowMemoryShowcase();
    }
  }

  @override
  void dispose() {
    _fadeController.dispose();
    scrollController.dispose();
    super.dispose();
  }

  Future<void> _checkAndShowMemoryShowcase() async {
    final showcaseManager = ref.read(showcaseFlowProvider.notifier);

    if (showcaseManager.shouldShowMemoryScreenShowcase() &&
        !_memoryShowcaseShown) {
      await Future.delayed(const Duration(milliseconds: 700));

      if (mounted) {
        _memoryShowcaseShown = true;
        showcaseManager.setShowcaseRunning(true);

        // Only show showcase for empty frames
        final memoryFrames = ref.read(memoryFrameProvider);
        final hasEmptyFrame = memoryFrames.any((f) => f.imagePath.isEmpty);

        if (hasEmptyFrame) {
          ShowcaseView.get().startShowCase([_emptyFrameKey]);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final memoryFrameModel = ref.watch(memoryFrameProvider);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        image: DecorationImage(
          image: AssetImage(loginBg),
          fit: BoxFit.cover,
        ),
      ),
      child: _isDataLoaded
          ? FadeTransition(
              opacity: _fadeAnimation,
              child: SingleChildScrollView(
                controller: scrollController,
                padding: const EdgeInsets.all(26.0).copyWith(top: 40),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return StaggeredGridView(
                      memoryFrames: memoryFrameModel,
                      maxWidth: constraints.maxWidth,
                      emptyFrameKey: _emptyFrameKey,
                      onFrameTapped: () async {
                        final showcaseState = ref.read(showcaseFlowProvider);
                        if (showcaseState.isShowcaseRunning &&
                            _memoryShowcaseShown) {
                          try {
                            log(
                              "Memory frame tapped during showcase - completing",
                            );
                            ShowcaseView.get().dismiss();
                            await ref
                                .read(showcaseFlowProvider.notifier)
                                .completeMemoryScreenShowcase(context);
                            log(
                              "Memory screen showcase completed, moved to stage-6",
                            );
                            _memoryShowcaseShown = false;
                            await Future.delayed(
                              const Duration(milliseconds: 150),
                            );
                          } catch (e) {
                            log("Error dismissing showcase: $e");
                          }
                        }
                      },
                    );
                  },
                ),
              ),
            )
          : const SizedBox.shrink(), // Empty widget while loading (background still shows)
    );
  }
}

class StaggeredGridView extends StatelessWidget {
  const StaggeredGridView({
    super.key,
    required this.memoryFrames,
    required this.maxWidth,
    required this.emptyFrameKey,
    required this.onFrameTapped,
  });

  final List<MemoryFrameModel> memoryFrames;
  final double maxWidth;
  final GlobalKey emptyFrameKey;
  final VoidCallback onFrameTapped;

  @override
  Widget build(BuildContext context) {
    const int columnCount = 2;
    const double spacing = 20.0;
    final double columnWidth =
        (maxWidth - (spacing * (columnCount - 1))) / columnCount;

    List<List<MapEntry<int, MemoryFrameModel>>> columns = List.generate(
      columnCount,
      (_) => [],
    );
    List<double> columnHeights = List.filled(columnCount, 0.0);

    // Find index for empty frame showcase only
    int? firstEmptyIndex;

    for (var i = 0; i < memoryFrames.length; i++) {
      var frame = memoryFrames[i];

      if (firstEmptyIndex == null && frame.imagePath.isEmpty) {
        firstEmptyIndex = i;
      }

      int shortestColumnIndex = 0;
      double minHeight = columnHeights[0];

      for (int j = 1; j < columnCount; j++) {
        if (columnHeights[j] < minHeight) {
          minHeight = columnHeights[j];
          shortestColumnIndex = j;
        }
      }

      columns[shortestColumnIndex].add(MapEntry(i, frame));

      columnHeights[shortestColumnIndex] +=
          columnWidth * 1.2 + 8 + 40 + spacing;
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(columnCount, (columnIndex) {
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              left: columnIndex > 0 ? spacing / 2 : 0,
              right: columnIndex < columnCount - 1 ? spacing / 2 : 0,
            ),
            child: Column(
              children: columns[columnIndex].asMap().entries.map((entry) {
                final itemIndex = entry.key;
                final mapEntry = entry.value;

                // Only assign showcase key to empty frames
                GlobalKey? showcaseKey;
                if (mapEntry.key == firstEmptyIndex &&
                    mapEntry.value.imagePath.isEmpty) {
                  showcaseKey = emptyFrameKey;
                }

                return TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: Duration(milliseconds: 300 + (itemIndex * 100)),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, child) {
                    return Transform.translate(
                      offset: Offset(0, 20 * (1 - value)),
                      child: Opacity(opacity: value, child: child),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 20.0),
                    child: FrameScreenWidget(
                      memoryFrameModel: mapEntry.value,
                      frameIndex: mapEntry.key,
                      maxWidth: columnWidth,
                      showcaseKey: showcaseKey,
                      onFrameTapped: onFrameTapped,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        );
      }),
    );
  }
}

class FrameScreenWidget extends ConsumerStatefulWidget {
  const FrameScreenWidget({
    required this.memoryFrameModel,
    required this.frameIndex,
    required this.maxWidth,
    this.showcaseKey,
    required this.onFrameTapped,
    super.key,
  });

  final MemoryFrameModel memoryFrameModel;
  final int frameIndex;
  final double maxWidth;
  final GlobalKey? showcaseKey;
  final VoidCallback onFrameTapped;

  @override
  ConsumerState<FrameScreenWidget> createState() => _FrameScreenWidgetState();
}

class _FrameScreenWidgetState extends ConsumerState<FrameScreenWidget>
    with SingleTickerProviderStateMixin {
  double? imageWidth;
  double? imageHeight;
  bool isLoading = true;
  bool hasError = false;
  bool imageLoaded = false;
  late final Resources _res;
  late AnimationController _imageLoadController;
  late Animation<double> _imageLoadAnimation;

  @override
  void initState() {
    super.initState();
    _res = ref.read(resourceProvider);

    _imageLoadController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _imageLoadAnimation = CurvedAnimation(
      parent: _imageLoadController,
      curve: Curves.easeIn,
    );

    if (widget.memoryFrameModel.imagePath.isNotEmpty) {
      _loadImageDimensions();
    } else {
      isLoading = false;
      imageLoaded = true;
      _imageLoadController.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(FrameScreenWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.memoryFrameModel.imagePath !=
        widget.memoryFrameModel.imagePath) {
      if (widget.memoryFrameModel.imagePath.isNotEmpty) {
        setState(() {
          isLoading = true;
          hasError = false;
          imageLoaded = false;
        });
        _imageLoadController.reset();
        _loadImageDimensions();
      } else {
        setState(() {
          imageWidth = null;
          imageHeight = null;
          isLoading = false;
          hasError = false;
          imageLoaded = true;
        });
        _imageLoadController.value = 1.0;
      }
    }
  }

  @override
  void dispose() {
    _imageLoadController.dispose();
    super.dispose();
  }

  Future<void> _loadImageDimensions() async {
    try {
      final file = File(widget.memoryFrameModel.imagePath);
      if (!await file.exists()) {
        setState(() {
          isLoading = false;
          hasError = true;
          imageLoaded = true;
        });
        _imageLoadController.forward();
        return;
      }

      final bytes = await file.readAsBytes();
      final image = await decodeImageFromList(bytes);

      if (mounted) {
        setState(() {
          imageWidth = image.width.toDouble();
          imageHeight = image.height.toDouble();
          isLoading = false;
          hasError = false;
        });
        await Future.delayed(const Duration(milliseconds: 100));
        if (mounted) {
          setState(() {
            imageLoaded = true;
          });
          _imageLoadController.forward();
        }
      }

      image.dispose();
    } catch (e) {
      log('Error loading image dimensions: $e');
      if (mounted) {
        setState(() {
          imageWidth = 300;
          imageHeight = 300;
          isLoading = false;
          hasError = true;
          imageLoaded = true;
        });
        _imageLoadController.forward();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final Resources res = ref.read(resourceProvider);
    double displayWidth = widget.maxWidth;
    double displayHeight;
    String framePath = widget.memoryFrameModel.framePath;

    if (hasError &&
        widget.memoryFrameModel.imagePath.isNotEmpty &&
        framePath.isNotEmpty) {
      if (framePath.contains('landscapeFrame')) {
        displayHeight = displayWidth * 0.75;
      } else if (framePath.contains('portraitFrame')) {
        displayHeight = displayWidth * 1.33;
      } else {
        displayHeight = displayWidth;
      }
    } else if (imageWidth != null && imageHeight != null && !hasError) {
      final aspectRatio = imageWidth! / imageHeight!;

      displayHeight = displayWidth / aspectRatio;

      if (aspectRatio > 1) {
        if (displayHeight < displayWidth * 0.6) {
          displayHeight = displayWidth * 0.6;
        }
      } else {
        if (displayHeight > displayWidth * 1.6) {
          displayHeight = displayWidth * 1.6;
        }
      }
    } else {
      displayHeight = displayWidth;
      if (framePath.isEmpty) {
        framePath = widget.frameIndex % 2 == 1 ? squareFrame_1 : squareFrame;
      }
    }

    Widget frameWidget = SingleFrameWidget(
      res: res,
      frameImagePath: framePath,
      frameTitle: widget.memoryFrameModel.title,
      callback: () async {
        final showcaseState = ref.read(showcaseFlowProvider);
        if (showcaseState.isShowcaseRunning) {
          widget.onFrameTapped();
          return;
        }

        widget.onFrameTapped();

        if (widget.memoryFrameModel.imagePath.isNotEmpty) {
          await ref
              .read(navigationServiceProvider)
              .pushNamed(
                RoutePaths.memoryEditScreen,
                arguments: widget.memoryFrameModel,
              );
        } else {
          final isSelfieFrame = widget.memoryFrameModel.isSelfieFrame ?? false;

          if (isSelfieFrame) {
            final status = await Permission.camera.status;

            if (status.isDenied) {
              final req = await Permission.camera.request();

              if (!req.isGranted) {
                return;
              }
            }

            if (status.isPermanentlyDenied ||
                await Permission.camera.isPermanentlyDenied) {
              return _showCameraPermissionDialog();
            }

            final result = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => RewardMemoryScreen(
                  memoryFrameModel: widget.memoryFrameModel,
                ),
              ),
            );

            if (result != null && mounted) {
              await ref.read(memoryFrameProvider.notifier).init();
            }
          } else {
            final file = await ImageUtils.picImage(
              context,
              frameType: widget.memoryFrameModel.memoryFrameType ?? '',
            );

            if (file != null) {
              final bytes = await file.readAsBytes();
              final image = await decodeImageFromList(bytes);
              final aspectRatio = image.width / image.height;
              image.dispose();

              final category = FrameSelector.getAspectRatioCategory(
                aspectRatio,
              );

              final allFrames = ref.read(memoryFrameProvider);

              final countForThisAspectRatio =
                  FrameSelector.countFramesWithSameAspectRatio(
                    allFrames,
                    category,
                  );

              final frameConfig = FrameSelector.selectFrameByCount(
                aspectRatio,
                countForThisAspectRatio,
              );

              final service = SharedPreferencesService();
              final userId = await service.getUserId();
              final petId = await service.getPetId();
              final frameId = DateTime.now().millisecondsSinceEpoch.toString();

              final MemoryFrameModel updatedFrame = widget.memoryFrameModel
                  .copyWith(
                    title: '',
                    id: frameId,
                    imagePath: file.path,
                    framePath: frameConfig.framePath,
                    memoryFrameType: frameConfig.frameType.name,
                    shares: 0,
                    imageId: userId,
                    petId: petId,
                    IsFromApp: false,
                    createdAt: DateTime.now(),
                  );

              final actualFrameId = await ref
                  .read(memoryFrameProvider.notifier)
                  .addOrUpdateFrame(updatedFrame, context);

              if (!mounted) return;

              await ref.read(memoryFrameProvider.notifier).init();

              final updatedFrames = ref.read(memoryFrameProvider);
              final createdFrame = updatedFrames.firstWhere(
                (frame) => frame.id == actualFrameId,
                orElse: () => updatedFrame.copyWith(id: actualFrameId),
              );

              if (mounted) {
                await ref
                    .read(navigationServiceProvider)
                    .pushNamed(
                      RoutePaths.memoryEditScreen,
                      arguments: createdFrame,
                    );
              }
              await _loadImageDimensions();
            }
          }
        }
      },

      photoPath: widget.memoryFrameModel.imagePath,
      width: displayWidth,
      height: displayHeight,
      showDescriptionText: widget.memoryFrameModel.title.isNotEmpty,
      hasError: hasError,
      isLoading: isLoading,
      imageLoaded: imageLoaded,
      imageLoadAnimation: _imageLoadAnimation,
      isSelfieFrame: widget.memoryFrameModel.isSelfieFrame ?? false,
    );

    if (widget.showcaseKey != null &&
        widget.memoryFrameModel.imagePath.isEmpty) {
      return AppShowcase.commonShowcase(
        context: context,
        ref: ref,
        showcaseKey: widget.showcaseKey!,
        title: 'Add Memory',
        description:
            'Tap this empty frame to add a new memory! You can upload photos of special moments with your pet.',
        child: frameWidget,
        targetBorderRadius: BorderRadius.circular(20),
        targetShapeBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        disableBarrierInteraction: true,
      );
    }

    return frameWidget;
  }

  Future<void> _showCameraPermissionDialog() async {
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: _res.themes.paleGrey,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Center(
            child: Text(
              'Camera Permission',
              style: AppTextStyle().commonTextStyle(
                fontSize: 18,
                appFontStyle: AppFontStyle.bold,
                textColor: _res.themes.blackPure,
              ),
            ),
          ),
          contentPadding: const EdgeInsets.all(24),
          content: Text(
            'Camera permission was denied. Please open settings and grant permission to continue.',
            style: AppTextStyle().commonTextStyle(
              textColor: _res.themes.black120,
            ),
          ),
          actionsPadding: const EdgeInsets.symmetric(
            horizontal: 18,
          ).copyWith(bottom: 24),
          actions: [
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      height: 45,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: const Color(0xFFE5E5E5),
                          width: 1.5,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          'Cancel',
                          style: AppTextStyle().commonTextStyle(
                            textColor: _res.themes.blackPure,
                            appFontStyle: AppFontStyle.medium,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: () async {
                      Navigator.pop(context);
                      await openAppSettings();
                    },
                    child: Container(
                      height: 45,
                      padding: EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        gradient: _res.themes.buttonGradient,
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(
                              0xFFD7A86E,
                            ).withValues(alpha: 0.3),
                            blurRadius: 6,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          'Open Settings',
                          style: AppTextStyle().commonTextStyle(
                            textColor: _res.themes.blackPure,
                            appFontStyle: AppFontStyle.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class SingleFrameWidget extends StatelessWidget {
  const SingleFrameWidget({
    super.key,
    required this.res,
    required this.frameImagePath,
    required this.photoPath,
    required this.frameTitle,
    required this.callback,
    required this.width,
    required this.height,
    this.showDescriptionText = true,
    this.hasError = false,
    this.isLoading = false,
    required this.imageLoaded,
    required this.imageLoadAnimation,
    this.isSelfieFrame = false,
  });

  final Resources res;
  final String frameImagePath;
  final String photoPath;
  final String frameTitle;
  final VoidCallback callback;
  final double width;
  final double height;
  final bool showDescriptionText;
  final bool hasError;
  final bool isLoading;
  final bool imageLoaded;
  final Animation<double> imageLoadAnimation;
  final bool isSelfieFrame;

  EdgeInsets _getFramePadding(
    String framePath,
    double width,
    double aspectRatio,
  ) {
    if (framePath.contains('goldenPhotoFrame_1')) {
      final horizontal = width * 0.085;
      final vertical = horizontal / aspectRatio;
      return EdgeInsets.symmetric(horizontal: horizontal, vertical: vertical);
    } else if (framePath.contains('goldenPhotoFrame')) {
      final horizontal = width * 0.08;
      final vertical = horizontal / aspectRatio;
      return EdgeInsets.symmetric(horizontal: horizontal, vertical: vertical);
    } else if (framePath.contains('landscapeFrame_1')) {
      final horizontal = width * 0.075;
      final vertical = horizontal / aspectRatio;
      return EdgeInsets.symmetric(horizontal: horizontal, vertical: vertical);
    } else if (framePath.contains('landscapeFrame')) {
      final horizontal = width * 0.095;
      final vertical = horizontal / aspectRatio;
      return EdgeInsets.symmetric(horizontal: horizontal, vertical: vertical);
    } else if (framePath.contains('portraitFrame_1')) {
      final horizontal = width * 0.08;
      final vertical = horizontal / aspectRatio;
      return EdgeInsets.symmetric(horizontal: horizontal, vertical: vertical);
    } else if (framePath.contains('portraitFrame')) {
      final horizontal = width * 0.07;
      final vertical = horizontal / aspectRatio;
      return EdgeInsets.symmetric(horizontal: horizontal, vertical: vertical);
    }
    final horizontal = width * 0.08;
    final vertical = horizontal / aspectRatio;
    return EdgeInsets.symmetric(horizontal: horizontal, vertical: vertical);
  }

  @override
  Widget build(BuildContext context) {
    final aspectRatio = width / height;
    final framePadding = _getFramePadding(frameImagePath, width, aspectRatio);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: callback,
          child: Container(
            width: width,
            height: height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),

              boxShadow: photoPath.isNotEmpty && hasError
                  ? null
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        offset: const Offset(6, 6),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ],
            ),
            child: Stack(
              children: [
                // Shimmer placeholder while loading
                if (photoPath.isNotEmpty && isLoading && !imageLoaded)
                  Positioned.fill(
                    child: Padding(
                      padding: framePadding,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: _ShimmerEffect(width: width, height: height),
                      ),
                    ),
                  ),

                // Actual image with fade animation
                if (photoPath.isNotEmpty && !hasError && imageLoaded)
                  Positioned.fill(
                    child: Padding(
                      padding: framePadding,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: FadeTransition(
                          opacity: imageLoadAnimation,
                          child: Image.file(
                            File(photoPath),
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                decoration: BoxDecoration(
                                  color: Colors.grey[300],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.broken_image_outlined,
                                      color: Colors.grey[600],
                                      size: 35,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Unable to load image',
                                      style: TextStyle(
                                        color: Colors.grey[600],
                                        fontSize: 12,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  )
                else if (photoPath.isNotEmpty && hasError)
                  Positioned.fill(
                    child: Padding(
                      padding: framePadding,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.broken_image_outlined,
                                color: Colors.grey[600],
                                size: 35,
                              ),
                              const SizedBox(height: 6),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Text(
                                  'Image not found',
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 12,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  )
                else if (photoPath.isEmpty)
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Center(
                      child: Icon(
                        isSelfieFrame ? Icons.camera_alt : Icons.add,
                        color: Colors.black,
                        size: 40,
                      ),
                    ),
                  ),

                if (frameImagePath.isNotEmpty)
                  Positioned.fill(
                    child: Image.asset(
                      frameImagePath,
                      fit: BoxFit.fill,
                      errorBuilder: (context, error, stackTrace) {
                        return const SizedBox.shrink();
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          photoPath.isEmpty
              ? (isSelfieFrame ? "Add Selfie" : "Add Memory")
              : hasError && frameTitle.isEmpty
              ? ""
              : frameTitle,
          style: res.themes.appStyle.black60016,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _ShimmerEffect extends StatefulWidget {
  final double width;
  final double height;

  const _ShimmerEffect({required this.width, required this.height});

  @override
  State<_ShimmerEffect> createState() => _ShimmerEffectState();
}

class _ShimmerEffectState extends State<_ShimmerEffect>
    with SingleTickerProviderStateMixin {
  late AnimationController _shimmerController;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _shimmerController,
      builder: (context, child) {
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.grey[300]!, Colors.grey[200]!, Colors.grey[300]!],
              stops: [
                _shimmerController.value - 0.3,
                _shimmerController.value,
                _shimmerController.value + 0.3,
              ].map((e) => e.clamp(0.0, 1.0)).toList(),
            ),
          ),
        );
      },
    );
  }
}
