import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:confetti/confetti.dart';
import 'package:flutter/rendering.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:whiskers_flutter_app/src/models/achievement_model.dart';
import 'package:whiskers_flutter_app/src/styles/resources.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';
import 'package:whiskers_flutter_app/src/view/RewardMemoryScreen.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../models/memory_frame_model.dart';
import '../../../provider.dart';

class MilestoneDialog extends ConsumerStatefulWidget {
  final MemoryFrameModel memoryFrame;
  final AchievementModel achievementModel;
  final int mealCount;
  final VoidCallback onGoToMemoryWall;
  final VoidCallback onClose;
  final VoidCallback onCamera;

  const MilestoneDialog({
    required this.memoryFrame,
    required this.achievementModel,
    required this.mealCount,
    required this.onGoToMemoryWall,
    required this.onClose,
    required this.onCamera,
    super.key,
  });

  @override
  ConsumerState<MilestoneDialog> createState() => _MilestoneDialogState();
}

class _MilestoneDialogState extends ConsumerState<MilestoneDialog> {
  late ConfettiController _confettiController;
  late final Resources _res;
  String supabaseId = '';
  bool isLoadingId = true;

  @override
  void initState() {
    super.initState();
    _res = ref.read(resourceProvider);
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    );
    _confettiController.play();
    addMemory();
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  Future<void> addMemory() async {
    supabaseId =
        await ref
            .read(memoryFrameProvider.notifier)
            .addOrUpdateFrame(
              widget.memoryFrame,
              context,
              isFromReward: true,
            ) ??
        '';
  }

  EdgeInsets _getMemoryFramePadding(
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

  Future<ui.Image> _loadImage(String path) async {
    final file = File(path);
    final bytes = await file.readAsBytes();
    return await decodeImageFromList(bytes);
  }

  final GlobalKey _screenshotKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    return AlertDialog(
      backgroundColor: Colors.transparent,
      actionsPadding: EdgeInsets.all(0),
      insetPadding: EdgeInsets.all(0),
      actions: [
        Container(
          decoration: BoxDecoration(
            color: _res.themes.paleGrey,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              // Confetti
              Align(
                alignment: Alignment.topCenter,
                child: ConfettiWidget(
                  confettiController: _confettiController,
                  blastDirectionality: BlastDirectionality.explosive,
                  particleDrag: 0.05,
                  emissionFrequency: 0.05,
                  numberOfParticles: 30,
                  gravity: 0.3,
                  shouldLoop: false,
                  colors: const [
                    Colors.orange,
                    Colors.amber,
                    Colors.yellowAccent,
                    Colors.yellow,
                  ],
                ),
              ),

              // Main content
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Close button
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          GestureDetector(
                            onTap: widget.onClose,
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.05),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.close,
                                size: 17,
                                color: Colors.black,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 10),
                    Text(
                      "${widget.achievementModel.achievementData?.name}",
                      style: AppTextStyle().commonTextStyle(
                        fontSize: 18,
                        appFontStyle: AppFontStyle.bold,
                        textColor: _res.themes.blackPure,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),

                    // Memory with frame
                    Stack(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 25.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              FutureBuilder<ui.Image>(
                                future: _loadImage(
                                  widget.memoryFrame.imagePath,
                                ),
                                builder: (context, snapshot) {
                                  if (!snapshot.hasData) {
                                    return Container(
                                      width: 180,
                                      height: 180,
                                      decoration: BoxDecoration(
                                        color: Colors.grey[200],
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Center(
                                        child: CircularProgressIndicator(),
                                      ),
                                    );
                                  }

                                  final image = snapshot.data!;
                                  final aspectRatio =
                                      image.width / image.height;
                                  const displayWidth = 200.0;
                                  final displayHeight =
                                      displayWidth / aspectRatio;

                                  return Container(
                                    width: displayWidth,
                                    height: displayHeight,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.2),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Stack(
                                      children: [
                                        // Image
                                        Positioned.fill(
                                          child: Padding(
                                            padding: _getMemoryFramePadding(
                                              widget.memoryFrame.framePath,
                                              displayWidth,
                                              aspectRatio,
                                            ),
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              child: Image.file(
                                                File(
                                                  widget.memoryFrame.imagePath,
                                                ),
                                                fit: BoxFit.cover,
                                              ),
                                            ),
                                          ),
                                        ),
                                        // Frame
                                        if (widget
                                            .memoryFrame
                                            .framePath
                                            .isNotEmpty)
                                          Positioned.fill(
                                            child: Image.asset(
                                              widget.memoryFrame.framePath,
                                              fit: BoxFit.fill,
                                            ),
                                          ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(width: 14),
                              GestureDetector(
                                onTap: () async {
                                  final status = await Permission.camera.status;

                                  if (status.isDenied) {
                                    final req = await Permission.camera
                                        .request();

                                    if (!req.isGranted) {
                                      return;
                                    }
                                  }

                                  // 2. If permanently denied → show dialog
                                  if (status.isPermanentlyDenied ||
                                      await Permission
                                          .camera
                                          .isPermanentlyDenied) {
                                    return _showCameraPermissionDialog();
                                  }

                                  Navigator.pop(context);
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => RewardMemoryScreen(
                                        memoryFrameModel: MemoryFrameModel(
                                          imagePath:
                                              widget.memoryFrame.imagePath,
                                          framePath:
                                              widget.memoryFrame.framePath,
                                          title: widget.memoryFrame.title,
                                          createdAt:
                                              widget.memoryFrame.createdAt,
                                          imageId: widget.memoryFrame.imageId,
                                          IsFromApp: true,
                                          memoryFrameType: widget
                                              .memoryFrame
                                              .memoryFrameType,
                                          petId: widget.memoryFrame.petId,
                                          shares: widget.memoryFrame.shares,
                                          userId: widget.memoryFrame.userId,
                                          id: supabaseId,
                                        ),
                                      ),
                                    ),
                                  ).then((value) {
                                    widget.onCamera();
                                  });
                                },
                                child: Icon(Icons.camera_alt_outlined),
                              ),
                              // const SizedBox(width: 12),
                              // GestureDetector(
                              //   onTap: () async {
                              //     final picker = ImagePicker();
                              //     final picked = await picker.pickImage(
                              //       source: ImageSource.gallery,
                              //     );
                              //
                              //     print('==picked====${picked?.path}');
                              //     if (picked != null) {
                              //       Navigator.pop(context);
                              //       await Navigator.push(
                              //         context,
                              //         MaterialPageRoute(
                              //           builder: (context) =>
                              //               RewardMemoryScreen(
                              //                 capturedPath: picked.path,
                              //                 memoryFrameModel:
                              //                     MemoryFrameModel(
                              //                       imagePath: widget
                              //                           .memoryFrame
                              //                           .imagePath,
                              //                       framePath: widget
                              //                           .memoryFrame
                              //                           .framePath,
                              //                       title: widget
                              //                           .memoryFrame
                              //                           .title,
                              //                       createdAt: widget
                              //                           .memoryFrame
                              //                           .createdAt,
                              //                       imageId: widget
                              //                           .memoryFrame
                              //                           .imageId,
                              //                       IsFromApp: true,
                              //                       memoryFrameType: widget
                              //                           .memoryFrame
                              //                           .memoryFrameType,
                              //                       petId: widget
                              //                           .memoryFrame
                              //                           .petId,
                              //                       shares: widget
                              //                           .memoryFrame
                              //                           .shares,
                              //                       userId: widget
                              //                           .memoryFrame
                              //                           .userId,
                              //                       id: supabaseId,
                              //                     ),
                              //               ),
                              //         ),
                              //       ).then((value) {
                              //         widget.onCamera();
                              //       });
                              //     }
                              //   },
                              //   child: Icon(Icons.photo_outlined),
                              // ),
                            ],
                          ),
                        ),
                        frameContentScreenShot(screenWidth, screenHeight),
                      ],
                    ),
                    // Text(
                    //   '10th Meal',
                    //   style: const TextStyle(
                    //     fontSize: 12,
                    //     fontWeight: FontWeight.w600,
                    //   ),
                    // ),
                    const SizedBox(height: 24),

                    // Bottom buttons
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 24),
                      child: Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: widget.onGoToMemoryWall,
                              child: Container(
                                height: 45,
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
                                    "Go to Memory Wall",
                                    style: AppTextStyle().commonTextStyle(
                                      textColor: _res.themes.blackPure,
                                      appFontStyle: AppFontStyle.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.grey.shade300,
                              shape: BoxShape.circle,
                            ),
                            child: IconButton(
                              onPressed: () async {
                                RenderRepaintBoundary boundary =
                                    _screenshotKey.currentContext!
                                            .findRenderObject()
                                        as RenderRepaintBoundary;

                                ui.Image image = await boundary.toImage(
                                  pixelRatio: 2.0,
                                );
                                ByteData? byteData = await image.toByteData(
                                  format: ui.ImageByteFormat.png,
                                );

                                final screenshotBytes = byteData?.buffer
                                    .asUint8List();

                                if (screenshotBytes == null) {
                                  if (!mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Failed to capture screenshot',
                                      ),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                  return;
                                }

                                final directory = await getTemporaryDirectory();
                                final timestamp =
                                    DateTime.now().millisecondsSinceEpoch;
                                final filePath =
                                    '${directory.path}/pet_memory_$timestamp.png';
                                final imageFile = File(filePath);
                                await imageFile.writeAsBytes(screenshotBytes);

                                final params = ShareParams(
                                  text: 'Check out this memory frame!',
                                  files: [XFile(imageFile.path)],
                                );

                                final result = await SharePlus.instance.share(
                                  params,
                                );
                                if (result.status ==
                                    ShareResultStatus.success) {
                                  print('Shared successfully!');
                                } else {
                                  print('Share was not completed.');
                                }
                              },
                              icon: const Icon(Icons.file_upload_outlined),
                              iconSize: 24,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget frameContentScreenShot(double screenWidth, double screenHeight) {
    return Positioned(
      top: -10000,
      left: (screenWidth - screenHeight * 0.33) / 2,
      child: RepaintBoundary(
        key: _screenshotKey,
        child: FutureBuilder<ui.Image>(
          future: _loadImage(widget.memoryFrame.imagePath),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Center(child: CircularProgressIndicator()),
              );
            }

            final image = snapshot.data!;
            final aspectRatio = image.width / image.height;
            const displayWidth = 200.0;
            final displayHeight = displayWidth / aspectRatio;

            return Container(
              width: displayWidth,
              height: displayHeight,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  // Image
                  Positioned.fill(
                    child: Padding(
                      padding: _getMemoryFramePadding(
                        widget.memoryFrame.framePath,
                        displayWidth,
                        aspectRatio,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(
                          File(widget.memoryFrame.imagePath),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                  // Frame
                  if (widget.memoryFrame.framePath.isNotEmpty)
                    Positioned.fill(
                      child: Image.asset(
                        widget.memoryFrame.framePath,
                        fit: BoxFit.fill,
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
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
