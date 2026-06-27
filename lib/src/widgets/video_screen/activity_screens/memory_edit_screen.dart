import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:whiskers_flutter_app/src/models/memory_frame_model.dart';
import 'package:whiskers_flutter_app/src/provider.dart';
import 'package:whiskers_flutter_app/src/styles/resources.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';
import 'package:whiskers_flutter_app/src/view/RewardMemoryScreen.dart';
import '../../../common_utility/common_utility.dart';
import '../../../viewmodel/video/memory_wall_viewmodel.dart';

class MemoryEditScreen extends ConsumerStatefulWidget {
  const MemoryEditScreen({super.key, required this.memoryFrameModel});

  final MemoryFrameModel memoryFrameModel;

  @override
  MemoryEditScreenState createState() => MemoryEditScreenState();
}

class MemoryEditScreenState extends ConsumerState<MemoryEditScreen>
    with WidgetsBindingObserver {
  late final Resources _res;
  late final TextEditingController nameController;
  final ScrollController scrollController = ScrollController();
  late MemoryFrameModel memoryFrameModel;
  late final MemoryWallViewModel memoryWallViewModel;

  late String originalTitle;
  bool _isTitleChanged = false;
  bool showFrameView = true;

  bool hasError = false;
  bool isLoading = true;
  double? imageWidth;
  double? imageHeight;

  @override
  void initState() {
    super.initState();
    memoryFrameModel = widget.memoryFrameModel;
    memoryWallViewModel = ref.read(memoryFrameProvider.notifier);
    _res = ref.read(resourceProvider);

    originalTitle = memoryFrameModel.title;
    nameController = TextEditingController(text: memoryFrameModel.title);

    nameController.addListener(_checkTitleChange);
    WidgetsBinding.instance.addObserver(this);

    // Load image dimensions on init
    if (memoryFrameModel.imagePath.isNotEmpty) {
      _loadImageDimensions();
    } else {
      isLoading = false;
      hasError = true;
    }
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
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera),
                title: const Text('Camera'),
                onTap: () async {
                  Navigator.pop(context);
                  final status = await Permission.camera.status;

                  if (status.isDenied) {
                    final req = await Permission.camera.request();

                    if (!req.isGranted) {
                      return;
                    }
                  }

                  // 2. If permanently denied → show dialog
                  if (status.isPermanentlyDenied || await Permission.camera.isPermanentlyDenied) {
                    return _showCameraPermissionDialog();
                  }

                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => RewardMemoryScreen(
                        memoryFrameModel: memoryFrameModel,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source);

    print('==picked====${picked?.path}');
    if(picked != null){
      Navigator.pop(context);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => RewardMemoryScreen(
            memoryFrameModel: memoryFrameModel,
            capturedPath: picked?.path,
          ),
        ),
      );
    }
  }

  void _checkTitleChange() {
    setState(() {
      _isTitleChanged = nameController.text.trim() != originalTitle.trim();
    });
  }

  Future<void> _loadImageDimensions() async {
    try {
      if (memoryFrameModel.imagePath.isEmpty) {
        if (mounted) {
          setState(() {
            isLoading = false;
            hasError = true;
          });
        }
        return;
      }

      final file = File(memoryFrameModel.imagePath);
      if (!await file.exists()) {
        if (mounted) {
          setState(() {
            isLoading = false;
            hasError = true;
          });
        }
        return;
      }

      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        if (mounted) {
          setState(() {
            isLoading = false;
            hasError = true;
          });
        }
        return;
      }
      final image = await decodeImageFromList(bytes);

      if (mounted) {
        setState(() {
          imageWidth = image.width.toDouble();
          imageHeight = image.height.toDouble();
          isLoading = false;
          hasError = false;
        });
      }

      image.dispose();
    } catch (e) {
      if (mounted) {
        setState(() {
          imageWidth = 300;
          imageHeight = 300;
          isLoading = false;
          hasError = true;
        });
      }
    }
  }

  @override
  void dispose() {
    nameController.removeListener(_checkTitleChange);
    nameController.dispose();
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        ref.read(navigationServiceProvider).goBack(result: false);
        return false;
      },
      child: MaterialApp(
        theme: ThemeData(primarySwatch: Colors.blue),
        home: Scaffold(
          resizeToAvoidBottomInset: false,
          backgroundColor: Colors.black,
          appBar: _buildAppBar(),
          body: _buildMobileView(),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Share Button
                  IconButton(
                    onPressed: () async {
                      final bytes =
                      await memoryWallViewModel.captureStackImage();
                      if (bytes != null) {
                        await memoryWallViewModel.shareCapturedImage(bytes,originalTitle);
                      }
                    },
                    icon: Container(
                      height: 55,
                      width: 55,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                      child: Center(
                        child: SvgPicture.asset(shareIcon, height: 25),
                      ),
                    ),
                  ),

                  // if(memoryFrameModel.IsFromApp == true)
                  IconButton(
                    onPressed: () async {
                      _showImageSourceBottomSheet();
                    },
                    icon: Container(
                      height: 55,
                      width: 55,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                      child: Center(
                        child: SvgPicture.asset(cameraIcon, height: 25),
                      ),
                    ),
                  ),

                  // Delete Button
                  IconButton(
                    onPressed: _showDeleteConfirmationDialog,
                    icon: Container(
                      height: 55,
                      width: 55,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                      child: Center(
                        child: SvgPicture.asset(deleteIcon, height: 25),
                      ),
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

  AppBar _buildAppBar() {
    return AppBar(
      centerTitle: true,
      backgroundColor: Colors.black,
      title: TextField(
        cursorColor: _res.themes.lightOrange40,
        controller: nameController,
        keyboardType: TextInputType.name,
        style: const TextStyle(color: Colors.white, fontSize: 16),
        textAlign: TextAlign.center,
        onTapOutside: (event) {
          FocusScope.of(context).requestFocus(FocusNode());
        },
        decoration: InputDecoration(
          hintText: originalTitle.isEmpty ? "Add Title" : originalTitle,
          hintStyle: const TextStyle(color: Colors.white),
          enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.grey)),
          focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.grey)),
        ),
      ),
      toolbarHeight: 72,
      leading: GestureDetector(
        onTap: () {
          ref.read(navigationServiceProvider).goBack(result: false);
        },
        child: Padding(
          padding: const EdgeInsets.only(left: 12.0),
          child: Center(
            child: Container(
              width: 35,
              height: 35,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: Center(
                child: SvgPicture.asset(
                  crossIconSvg,
                  fit: BoxFit.contain,
                  width: 12,
                  height: 12,
                ),
              ),
            ),
          ),
        ),
      ),
      actions: [
        if (_isTitleChanged)
          GestureDetector(
            onTap: () async {
              final service = ref.read(sharedPreferencesServiceProvider);
              final petId = await service.getPetId();
              final MemoryFrameModel localMFM = memoryFrameModel.copyWith(
                title: nameController.text.trim(),
                petId: petId,
              );

              print('==localMFM===$localMFM');

              await ref
                  .read(memoryFrameProvider.notifier)
                  .addOrUpdateFrame(localMFM, context);

              setState(() {
                originalTitle = nameController.text.trim();
                _isTitleChanged = false;
                memoryFrameModel = localMFM;
              });

              ref.read(navigationServiceProvider).goBack(result: true);
            },
            child: Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Text(
                "Save",
                style: AppTextStyle().commonTextStyle(
                  textColor: Colors.white,
                  fontSize: 15,
                ),
              ),
            ),
          )
        else
          const SizedBox(width: 35),
      ],
    );
  }

  Widget _buildMobileView() {
    return Stack(
      children: [
        Center(
          child: showFrameView ? _buildFramedImage() : _buildNormalImage(),
        ),
        CustomSwappingButtons(
          showLeftButton: !showFrameView,
          showRightButton: showFrameView,
          leftCallback: () {
            setState(() {
              showFrameView = true;
            });
          },
          rightCallback: () {
            setState(() {
              showFrameView = false;
            });
          },
        ),
        // Loading overlay
        if (isLoading)
          Container(
            color: Colors.black.withValues(alpha: 0.5),
            child: const Center(
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 3,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildFramedImage() {
    if (hasError || imageWidth == null || imageHeight == null) {
      return Container(
        color: Colors.black,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.broken_image_outlined,
                color: Colors.grey[400],
                size: 60,
              ),
              const SizedBox(height: 16),
              Text(
                memoryFrameModel.imagePath.isEmpty
                    ? 'No image available'
                    : 'Unable to load image',
                style: TextStyle(
                  color: Colors.grey[400],
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      );
    }
    final aspectRatio = imageWidth! / imageHeight!;

    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;

        double displayWidth = screenWidth;
        double displayHeight = displayWidth / aspectRatio;

        if (aspectRatio < 1) {
          if (displayHeight > displayWidth * 1.6) {
            displayHeight = displayWidth * 1.6;
          }
        }
        else if (aspectRatio > 1) {
          if (displayHeight < displayWidth * 0.6) {
            displayHeight = displayWidth * 0.6;
          }
        }

        final frameAspectRatio = displayWidth / displayHeight;
        final padding = _getFramePadding(
            memoryFrameModel.framePath ?? '',
            displayWidth,
            frameAspectRatio
        );

        return Stack(
          children: [
            Positioned(
              top: -10000,
              child: Center(
                child: RepaintBoundary(
                  key: memoryWallViewModel.stackKey,
                  child: SizedBox(
                    width: displayWidth,
                    height: displayHeight,
                    child: Stack(
                      children: <Widget>[
                        if (memoryFrameModel.imagePath.isNotEmpty && !hasError)
                          Positioned(
                            left: padding.left,
                            top: padding.top,
                            right: padding.right,
                            bottom: padding.bottom,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(
                                File(memoryFrameModel.imagePath),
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
                          )
                        else if (memoryFrameModel.imagePath.isNotEmpty && hasError)
                          Positioned(
                            left: padding.left,
                            top: padding.top,
                            right: padding.right,
                            bottom: padding.bottom,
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
                        if (memoryFrameModel.framePath.isNotEmpty)
                          Positioned.fill(
                            child: Image.asset(
                              "${memoryFrameModel.framePath.split(".png").first}_vector.png",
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
              ),
            ),
            Center(
              child: SizedBox(
                width: displayWidth,
                height: displayHeight,
                child: Stack(
                  children: <Widget>[
                    if (memoryFrameModel.imagePath.isNotEmpty && !hasError)
                      Positioned(
                        left: padding.left,
                        top: padding.top,
                        right: padding.right,
                        bottom: padding.bottom,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(
                            File(memoryFrameModel.imagePath),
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
                      )
                    else if (memoryFrameModel.imagePath.isNotEmpty && hasError)
                      Positioned(
                        left: padding.left,
                        top: padding.top,
                        right: padding.right,
                        bottom: padding.bottom,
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
                    if (memoryFrameModel.framePath.isNotEmpty)
                      Positioned.fill(
                        child: Image.asset(
                          memoryFrameModel.framePath,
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
          ],
        );
      },
    );
  }

  Widget _buildNormalImage() {
    if (hasError || memoryFrameModel.imagePath.isEmpty) {
      return RepaintBoundary(
        key: memoryWallViewModel.stackKey,
        child: Container(
          color: Colors.black,
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.broken_image_outlined,
                  color: Colors.grey[400],
                  size: 60,
                ),
                const SizedBox(height: 16),
                Text(
                  memoryFrameModel.imagePath.isEmpty ? 'No image available' : 'Unable to load image',
                  style: TextStyle(
                    color: Colors.grey[400],
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return RepaintBoundary(
      key: memoryWallViewModel.stackKey,
      child: Image.file(
        File(memoryFrameModel.imagePath),
        fit: BoxFit.fitWidth,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            color: Colors.black,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.broken_image_outlined,
                    color: Colors.grey[400],
                    size: 60,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No image',
                    style: TextStyle(
                      color: Colors.grey[400],
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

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
          actionsPadding: const EdgeInsets.symmetric(horizontal: 18).copyWith(bottom: 24),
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
                            color: const Color(0xFFD7A86E)
                                .withValues(alpha: 0.3),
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

  Future<void> _showDeleteConfirmationDialog() async {
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _res.themes.paleGrey,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Delete Memory",
              style: AppTextStyle().commonTextStyle(
                fontSize: 18,
                appFontStyle: AppFontStyle.bold,
                textColor: _res.themes.blackPure,
              ),
            ),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.05),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.close,
                  size: 18,
                  color: Color(0xFF666666),
                ),
              ),
            ),
          ],
        ),
        contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
        content: Text(
          "Are you sure you want to delete this memory? This action cannot be undone.",
          style: AppTextStyle().commonTextStyle(
            textColor: _res.themes.black120,
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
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
                        "Cancel",
                        style: AppTextStyle().commonTextStyle(
                          textColor: _res.themes.blackPure,
                          appFontStyle: AppFontStyle.medium,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () async {
                    await ref
                        .read(memoryFrameProvider.notifier)
                        .deleteFrame(memoryFrameModel.id ?? '', context);
                    Navigator.pop(context);
                    Navigator.pop(context);
                  },
                  child: Container(
                    height: 45,
                    decoration: BoxDecoration(
                      gradient: _res.themes.buttonGradient,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFD7A86E).withOpacity(0.3),
                          blurRadius: 6,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        "Delete",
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
      ),
    );
  }
}

class CustomSwappingButtons extends StatelessWidget {
  const CustomSwappingButtons({
    required this.leftCallback,
    required this.rightCallback,
    this.showLeftButton = true,
    this.showRightButton = true,
    super.key,
  });

  final VoidCallback leftCallback;
  final VoidCallback rightCallback;
  final bool showLeftButton;
  final bool showRightButton;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        if (showLeftButton)
          Align(
            alignment: Alignment.centerLeft,
            child: GestureDetector(
              onTap: leftCallback,
              child: Container(
                width: 30,
                height: 63,
                decoration: BoxDecoration(
                  color: Colors.white54,
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(9),
                    bottomRight: Radius.circular(9),
                  ),
                  border: Border.all(color: Colors.black, width: 1.0),
                ),
                child: Center(
                  child: SvgPicture.asset(
                    leftArrowSvg,
                    width: 15,
                    height: 15,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),
        if (showRightButton)
          Align(
            alignment: Alignment.centerRight,
            child: GestureDetector(
              onTap: rightCallback,
              child: Container(
                width: 30,
                height: 63,
                decoration: BoxDecoration(
                  color: Colors.white54,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(9),
                    bottomLeft: Radius.circular(9),
                  ),
                  border: Border.all(color: Colors.black, width: 1.0),
                ),
                child: Center(
                  child: SvgPicture.asset(
                    rightArrowSvg,
                    width: 15,
                    height: 15,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}