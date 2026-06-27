import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:whiskers_flutter_app/src/enum/pet_activity_enum.dart';
import 'package:whiskers_flutter_app/src/models/activity_model.dart';
import 'package:whiskers_flutter_app/src/models/chat_message_model.dart';
import 'package:whiskers_flutter_app/src/models/memory_frame_model.dart';
import 'package:whiskers_flutter_app/src/provider.dart';
import 'package:whiskers_flutter_app/src/services/SharedPreferencesService.dart';
import 'package:whiskers_flutter_app/src/styles/resources.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';
import 'package:whiskers_flutter_app/src/viewmodel/video/memory_frame_storage.dart';
import 'package:whiskers_flutter_app/src/widgets/video_screen/activity_screens/memory_wall_screen.dart';

import '../../../../common_utility/route_paths.dart';

class ChatExtraOption extends ConsumerStatefulWidget {
  final ChatMessageModel msg;
  final Resources res;
  final GlobalKey petWithBackgroundKey;
  const ChatExtraOption({
    super.key,
    required this.msg,
    required this.res,
    required this.petWithBackgroundKey,
  });

  @override
  ConsumerState<ChatExtraOption> createState() => _ChatExtraOptionState();
}

class _ChatExtraOptionState extends ConsumerState<ChatExtraOption> {
  bool _isProcessing = false;

  @override
  Widget build(BuildContext context) {
    final bool isDisabled = widget.msg.isSave == true;
    if (!widget.msg.isUser && widget.msg.actions != null) {
      if (widget.msg.actions!.containsKey("navigate")) {
        final root = widget.msg.actions!["navigate"];
        if (root == null) {
          return SizedBox();
        }

        if (root == "food") {
          return Padding(
            padding: const EdgeInsets.only(top: 8),
            child: GestureDetector(
              onTap: isDisabled
                  ? null
                  : () async {
                      if (_isProcessing) return;
                      _isProcessing = true;
                      ref
                          .read(videoScreenActivityProvider.notifier)
                          .notifyChanges(
                            ActivityModel(
                              petCurrentState: PetActivityEnum.eat,
                              previousPetState: PetActivityEnum.chat,
                            ),
                          );
                      await Future.delayed(Duration(milliseconds: 500));
                      _isProcessing = false;
                    },
              child: Container(
                padding: EdgeInsets.symmetric(vertical: 5, horizontal: 12),
                height: 35,
                decoration: BoxDecoration(
                  gradient: widget.res.themes.buttonGradient,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: IntrinsicWidth(
                  child: Row(
                    children: [
                      Text(
                        "Food",
                        style: AppTextStyle().commonTextStyle(
                          appFontStyle: AppFontStyle.regular,
                          textColor: widget.res.themes.blackPure,
                        ),
                      ),
                      SizedBox(width: 5),
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 14,
                        color: widget.res.themes.blackPure,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }
      }

      if (widget.msg.actions!.containsKey("set_reminder")) {
        final dataMap = widget.msg.actions!["set_reminder"];

        if (dataMap == null) {
          return SizedBox();
        }

        String datetime = dataMap["time"];
        String reminderFor = dataMap["for"];
        DateTime dt = DateTime.parse(datetime);
        int hour = dt.hour;
        int minute = dt.minute;
        bool isAM = hour < 12;
        int hour12 = hour % 12 == 0 ? 12 : hour % 12;

        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: GestureDetector(
            onTap: isDisabled
                ? () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Reminder already set for this message'),
                      ),
                    );
                  }
                : () async {
                    if (_isProcessing) return;
                    _isProcessing = true;
                    final notifier = ref.read(scheduleProvider.notifier);
                    final data = await notifier.addReminder(
                      reminderFor: reminderFor,
                      reminderDate: dt,
                      dataMap["title"],
                      hour12.toString(),
                      minute.toString(),
                      isAM,
                      context,
                    );

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          data
                              ? "Reminder added successfully!"
                              : "Reminder adding failed. Please try again!",
                        ),
                      ),
                    );

                    if (data) {
                      final messages = ref.read(chatViewModelProvider);
                      final msgIndex = messages.indexOf(widget.msg);
                      if (msgIndex != -1) {
                        await ref
                            .read(chatViewModelProvider.notifier)
                            .updateMessageSaveStatus(msgIndex, true);
                      }
                    }

                    await Future.delayed(Duration(seconds: 5));
                    _isProcessing = false;
                  },
            child: Container(
              padding: EdgeInsets.symmetric(vertical: 5, horizontal: 12),
              height: 35,
              decoration: BoxDecoration(
                gradient: isDisabled
                    ? LinearGradient(
                        colors: [Color(0xffD9D9D9), Color(0xffD9D9D9)],
                      )
                    : widget.res.themes.buttonGradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: IntrinsicWidth(
                child: Row(
                  children: [
                    Text(
                      "Set reminder",
                      style: AppTextStyle().commonTextStyle(
                        appFontStyle: AppFontStyle.regular,
                        textColor: widget.res.themes.blackPure,
                      ),
                    ),
                    SizedBox(width: 5),
                    Icon(
                      Icons.calendar_month,
                      size: 16,
                      color: widget.res.themes.blackPure,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }

      if (widget.msg.actions!.containsKey("set_memory")) {
        final caption = widget.msg.actions!["set_memory"];

        if (caption == null) {
          return SizedBox();
        }

        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: GestureDetector(
            onTap: /*isDisabled
                ? () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Memory already created for this message',
                        ),
                      ),
                    );
                  }
                : */() async {
                    if (_isProcessing) return;
                    _isProcessing = true;
                    final success = await _createMemoryFromCurrentView(caption);

                    if (success) {
                      final messages = ref.read(chatViewModelProvider);
                      final msgIndex = messages.indexOf(widget.msg);
                      if (msgIndex != -1) {
                        await ref
                            .read(chatViewModelProvider.notifier)
                            .updateMessageSaveStatus(msgIndex, true);
                      }
                    }

                    await Future.delayed(Duration(seconds: 5));
                    _isProcessing = false;
                  },
            child: Container(
              padding: EdgeInsets.symmetric(vertical: 5, horizontal: 12),
              height: 35,
              decoration: BoxDecoration(
                gradient: isDisabled
                    ? LinearGradient(
                        colors: [Color(0xffD9D9D9), Color(0xffD9D9D9)],
                      )
                    : widget.res.themes.buttonGradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: IntrinsicWidth(
                child: Row(
                  children: [
                    Text(
                      "Create Memory",
                      style: AppTextStyle().commonTextStyle(
                        appFontStyle: AppFontStyle.regular,
                        textColor: widget.res.themes.blackPure,
                      ),
                    ),
                    SizedBox(width: 5),
                    Icon(
                      Icons.photo_camera,
                      size: 16,
                      color: widget.res.themes.blackPure,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }

      if (widget.msg.actions!.containsKey("get_memory")) {
        final memoryId = widget.msg.actions!["get_memory"];

        if (memoryId == null) {
          return SizedBox();
        }

        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: FutureBuilder<MemoryFrameModel?>(
            future: _getMemoryById(memoryId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return SizedBox();
                // return Container(
                //   width: 150,
                //   height: 150,
                //   decoration: BoxDecoration(
                //     color: Colors.grey[200],
                //     borderRadius: BorderRadius.circular(12),
                //   ),
                //   child: const Center(
                //     child: SizedBox(
                //       width: 20,
                //       height: 20,
                //       child: CircularProgressIndicator(
                //         strokeWidth: 2,
                //         color: Color(0XFFB15600),
                //       ),
                //     ),
                //   ),
                // );
              }

              if (!snapshot.hasData || snapshot.data == null) {
                return SizedBox();

                // return Container(
                //   width: 150,
                //   height: 150,
                //   decoration: BoxDecoration(
                //     color: Colors.grey[200],
                //     borderRadius: BorderRadius.circular(12),
                //   ),
                //   child: Center(
                //     child: Column(
                //       mainAxisAlignment: MainAxisAlignment.center,
                //       children: [
                //         Icon(
                //           Icons.image_not_supported,
                //           color: Colors.grey[600],
                //           size: 30,
                //         ),
                //         const SizedBox(height: 4),
                //         Text(
                //           'Memory not found',
                //           style: TextStyle(
                //             color: Colors.grey[600],
                //             fontSize: 10,
                //           ),
                //         ),
                //       ],
                //     ),
                //   ),
                // );
              }

              final memory = snapshot.data!;

              return GestureDetector(
                onTap: () async {
                  await ref
                      .read(navigationServiceProvider)
                      .pushNamed(
                        RoutePaths.memoryEditScreen,
                        arguments: memory,
                      );
                },
                child: _buildMemoryWidgetWithAspectRatio(memory),
              );
            },
          ),
        );
      }

      return SizedBox();
    } else {
      return SizedBox();
    }
  }

  Future<bool> _createMemoryFromCurrentView(String caption) async {
    try {
      if (!mounted) return false;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              ),
              SizedBox(width: 16),
              Text('Creating memory...'),
            ],
          ),
          duration: Duration(seconds: 2),
        ),
      );

      final imageFile = await _captureScreenshot();

      if (imageFile == null) {
        if (!mounted) return false;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to capture screenshot'),
            backgroundColor: Colors.red,
          ),
        );
        return false;
      }

      final bytes = await imageFile.readAsBytes();
      final image = await decodeImageFromList(bytes);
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

      final service = SharedPreferencesService();
      final userId = await service.getUserId();
      final petId = await service.getPetId();
      final frameId = DateTime.now().millisecondsSinceEpoch.toString();

      final memoryFrame = MemoryFrameModel(
        id: frameId,
        title: caption,
        imagePath: imageFile.path,
        framePath: frameConfig.framePath,
        memoryFrameType: frameConfig.frameType.name,
        shares: 0,
        imageId: userId,
        petId: petId,
        IsFromApp: true,
        createdAt: DateTime.now(),
      );

      await ref
          .read(memoryFrameProvider.notifier)
          .addOrUpdateFrame(memoryFrame, context);

      if (!mounted) return false;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Memory created successfully!'),
          backgroundColor: Colors.green,
          action: SnackBarAction(
            label: 'View',
            textColor: Colors.white,
            onPressed: () {
              ref
                  .read(videoScreenActivityProvider.notifier)
                  .notifyChanges(
                    ActivityModel(
                      petCurrentState: PetActivityEnum.memoryWall,
                      previousPetState: PetActivityEnum.chat,
                    ),
                  );
            },
          ),
        ),
      );

      return true;
    } catch (e) {
      print('Error creating memory: $e');
      if (!mounted) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Server Error, Please try again'),
          backgroundColor: Colors.red,
        ),
      );
      return false;
    }
  }

  Future<File?> _captureScreenshot() async {
    try {
      await Future.delayed(const Duration(milliseconds: 100));

      final context = widget.petWithBackgroundKey.currentContext;
      if (context == null) {
        return null;
      }

      final boundary = context.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        return null;
      }

      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);

      if (byteData == null) {
        image.dispose();
        return null;
      }

      final pngBytes = byteData.buffer.asUint8List(
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      );

      final directory = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final filePath = '${directory.path}/memory_$timestamp.png';
      final file = File(filePath);

      await file.writeAsBytes(pngBytes);

      image.dispose();

      return file;
    } catch (e) {
      return null;
    }
  }

  Future<Map<String, double>> _getMemoryDimensions(
    MemoryFrameModel memory,
  ) async {
    const maxWidth = 150.0;
    double displayWidth = maxWidth;
    double displayHeight;

    try {
      if (memory.imagePath.isNotEmpty) {
        final file = File(memory.imagePath);
        if (await file.exists()) {
          final bytes = await file.readAsBytes();
          final image = await decodeImageFromList(bytes);

          final imageWidth = image.width.toDouble();
          final imageHeight = image.height.toDouble();
          final aspectRatio = imageWidth / imageHeight;

          image.dispose();

          // Calculate height based on aspect ratio
          displayHeight = displayWidth / aspectRatio;

          // Apply the same constraints as memory wall
          if (aspectRatio > 1) {
            // Landscape
            if (displayHeight < displayWidth * 0.6) {
              displayHeight = displayWidth * 0.6;
            }
          } else {
            // Portrait
            if (displayHeight > displayWidth * 1.6) {
              displayHeight = displayWidth * 1.6;
            }
          }
        } else {
          // File doesn't exist, use frame path to determine aspect ratio
          displayHeight = getDefaultHeightForFrame(
            memory.framePath,
            displayWidth,
          );
        }
      } else {
        displayHeight = getDefaultHeightForFrame(
          memory.framePath,
          displayWidth,
        );
      }
    } catch (e) {
      displayHeight = getDefaultHeightForFrame(memory.framePath, displayWidth);
    }

    return {'width': displayWidth, 'height': displayHeight};
  }

  Widget _buildMemoryWidgetWithAspectRatio(MemoryFrameModel memory) {
    return FutureBuilder<Map<String, double>>(
      future: _getMemoryDimensions(memory),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Container(
            width: 150,
            height: 150,
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Color(0XFFB15600),
                ),
              ),
            ),
          );
        }

        final dimensions = snapshot.data!;
        final displayWidth = dimensions['width']!;
        final displayHeight = dimensions['height']!;

        return Column(
          children: [
            Container(
              width: displayWidth,
              height: displayHeight,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    offset: const Offset(2, 2),
                    blurRadius: 6,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Stack(
                children: [
                  if (memory.imagePath.isNotEmpty)
                    Positioned.fill(
                      child: Padding(
                        padding: getMemoryFramePadding(
                          memory.framePath,
                          displayWidth,
                          displayWidth / displayHeight,
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(
                            File(memory.imagePath),
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                color: Colors.grey[300],
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.broken_image_outlined,
                                      color: Colors.grey[600],
                                      size: 30,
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
                              );
                            },
                          ),
                        ),
                      ),
                    ),

                  if (memory.framePath.isNotEmpty)
                    Positioned.fill(
                      child: Image.asset(
                        memory.framePath,
                        fit: BoxFit.fill,
                        errorBuilder: (context, error, stackTrace) {
                          return const SizedBox.shrink();
                        },
                      ),
                    ),
                ],
              ),
            ),
            if (memory.title.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                memory.title,
                style: widget.res.themes.appStyle.black60016,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        );
      },
    );
  }

  Future<MemoryFrameModel?> _getMemoryById(String memoryId) async {
    try {
      final memory =
          await MemoryFrameStorage.getFrameById(memoryId) ??
          MemoryFrameModel(
            id: '',
            imagePath: '',
            framePath: '',
            title: '',
            memoryFrameType: '',
            createdAt: DateTime.now(),
          );

      if (memory.id!.isEmpty) return null;

      return memory;
    } catch (e) {
      return null;
    }
  }

  double getDefaultHeightForFrame(String framePath, double width) {
    if (framePath.contains('landscapeFrame')) {
      return width * 0.75;
    } else if (framePath.contains('portraitFrame')) {
      return width * 1.33;
    } else {
      return width;
    }
  }

  EdgeInsets getMemoryFramePadding(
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
}

class MoreReplayButton extends ConsumerStatefulWidget {
  final ChatMessageModel msg;
  final Resources res;
  final GlobalKey petWithBackgroundKey;
  final VoidCallback onTap;
  const MoreReplayButton({
    super.key,
    required this.msg,
    required this.res,
    required this.petWithBackgroundKey,
    required this.onTap,
  });

  @override
  ConsumerState<MoreReplayButton> createState() => _MoreReplayButtonState();
}

class _MoreReplayButtonState extends ConsumerState<MoreReplayButton> {
  bool _isProcessing = false;
  @override
  Widget build(BuildContext context) {
    if (!widget.msg.isUser && widget.msg.actions != null) {
      if (widget.msg.actions!.containsKey("suggest_longer_reply")) {
        final dataMap = widget.msg.actions!["suggest_longer_reply"];

        if (dataMap == null || dataMap != true) {
          return SizedBox();
        }

        return Padding(
          padding: const EdgeInsets.only(top: 3),
          child: GestureDetector(
            onTap: () async {
              if (_isProcessing) return;
              _isProcessing = true;
              widget.onTap();
              await Future.delayed(Duration(milliseconds: 500));
              _isProcessing = false;
            },
            child: Container(
              padding: EdgeInsets.symmetric(vertical: 5, horizontal: 12),
              height: 35,
              decoration: BoxDecoration(
                gradient: widget.res.themes.buttonGradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: IntrinsicWidth(
                child: Center(
                  child: Text(
                    "Wanna know more?",
                    style: AppTextStyle().commonTextStyle(
                      appFontStyle: AppFontStyle.regular,
                      textColor: widget.res.themes.blackPure,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }

      return SizedBox();
    } else {
      return SizedBox();
    }
  }
}
