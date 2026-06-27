import 'dart:developer';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_drawing/path_drawing.dart';
import 'package:carousel_slider/carousel_slider.dart';

import '../../common_utility/common_utility.dart';

class CloudWithText extends StatelessWidget {
  final String? text;
  final List<String>? imagePaths;
  final double padding;
  final double minWidth;

  const CloudWithText({
    super.key,
    this.text,
    this.imagePaths,
    this.padding = 24,
    this.minWidth = 150,
  }) : assert(
         text != null || imagePaths != null,
         'Either text or imagePaths must be provided',
       );

  @override
  Widget build(BuildContext context) {
    // Get screen dimensions for responsive scaling
    final screenWidth = MediaQuery.of(context).size.width;

    // Base width for scaling (typical small device like iPhone)
    const double baseWidth = 375.0;

    // Calculate scale factor based on screen width
    // Clamp between 0.8 and 1.5 to prevent extreme sizes
    final double scaleFactor = (screenWidth / baseWidth).clamp(0.8, 1.5);

    // Scale dimensions based on screen size
    final double responsivePadding = padding * scaleFactor;
    final double responsiveMinWidth = minWidth * scaleFactor;
    final double responsiveFontSize = 16 * scaleFactor;
    final double responsiveMinHeight = 56 * scaleFactor;
    final double responsiveExtraHeight = 30 * scaleFactor;
    final double responsiveIconSize = 40 * scaleFactor;

    return LayoutBuilder(
      builder: (context, constraints) {
        Widget contentWidget;
        double contentWidth;
        double contentHeight;

        // Handle image paths based on count
        // If single image: always show it (even if corrupt - errorBuilder handles it)
        // If multiple images: filter out invalid ones and show carousel only if valid ones remain
        List<String> imagePathsToUse = [];
        log('imagePaths:::::::${imagePaths}');
        if (imagePaths != null && imagePaths!.isNotEmpty) {
          if (imagePaths!.length == 1) {
            // Single image - always use it (even if corrupt)
            imagePathsToUse = imagePaths!;
          } else {
            // Multiple images - filter out invalid ones
            for (final item in imagePaths!) {
              if (item.startsWith('assets/')) {
                // For assets, we assume they're valid (can't check at runtime easily)
                imagePathsToUse.add(item);
              } else {
                // For file paths, check if file exists
                try {
                  final file = File(item);
                  if (file.existsSync()) {
                    imagePathsToUse.add(item);
                  } else {
                    log('Image file does not exist: $item');
                  }
                } catch (e) {
                  log('Error checking image file: $item - $e');
                }
              }
            }
          }
        }

        log('imagePaths:::${imagePaths}');
        log('imagePathsToUse:::${imagePathsToUse}');

        if (imagePathsToUse.isNotEmpty) {
          // Image content - handle both asset and file images
          // Scale image width based on screen size (original calculation)
          contentWidth = constraints.maxWidth * 0.7 * scaleFactor;
          contentHeight = contentWidth * (9 / 30);

          if (imagePathsToUse.length == 1) {
            // Single image - show directly without carousel (even if corrupt)
            final imagePath = imagePathsToUse.first;

            // Calculate responsive error container size with 4/3 aspect ratio (same as carousel)
            final baseHeight = 70.0;
            final baseWidth = baseHeight * (4 / 3); // 4/3 aspect ratio
            final screenWidth = MediaQuery.of(context).size.width;
            final responsiveScale = (screenWidth / 375.0).clamp(0.8, 1.5);
            final errorHeight = baseHeight * responsiveScale;
            final errorWidth = baseWidth * responsiveScale;

            Widget imageWidget;
            if (imagePath.startsWith('assets/')) {
              imageWidget = Image.asset(
                imagePath,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  log("Error loading asset image: $imagePath");
                  return Container(
                    height: errorHeight,
                    width: errorWidth,
                    color: Colors.grey[200],
                    child: Icon(
                      Icons.photo,
                      size: responsiveIconSize,
                      color: Colors.grey,
                    ),
                  );
                },
              );
            } else {
              imageWidget = Image.file(
                File(imagePath),
                fit: BoxFit.cover,

                errorBuilder: (context, error, stackTrace) {
                  log("Error loading file image: $imagePath");
                  return Container(
                    height: errorHeight,
                    width: errorWidth,
                    color: Colors.grey[200],
                    child: Icon(
                      Icons.photo,
                      size: responsiveIconSize,
                      color: Colors.grey,
                    ),
                  );
                },
              );
            }

            contentWidget = imageWidget;
          } else {
            // Multiple images - show carousel
            contentWidget = CarouselSlider(
              options: CarouselOptions(
                autoPlay: true,
                aspectRatio: 4 / 3,
                enlargeCenterPage: true,
                viewportFraction: 0.8,
                autoPlayInterval: const Duration(seconds: 3),
                autoPlayAnimationDuration: const Duration(milliseconds: 2000),
                autoPlayCurve: Curves.linear,
                scrollDirection: Axis.horizontal,
                enableInfiniteScroll: true,
              ),
              items: imagePathsToUse.map((item) {
                // Calculate responsive error container size with 4/3 aspect ratio (same as carousel)
                final baseHeight = 100.0;
                final baseWidth = baseHeight * (4 / 3); // 4/3 aspect ratio
                final screenWidth = MediaQuery.of(context).size.width;
                final responsiveScale = (screenWidth / 375.0).clamp(
                  0.8,
                  1.5,
                ); // Base on iPhone width
                final carouselErrorHeight = baseHeight * responsiveScale;
                final carouselErrorWidth = baseWidth * responsiveScale;

                // Check if it's an asset path or file path
                if (item.startsWith('assets/')) {
                  return Image.asset(item, fit: BoxFit.cover);
                } else {
                  // It's a file path from memory
                  return Image.file(
                    File(item),
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      print("Error loading file image: $item");
                      return Container(
                        height: carouselErrorHeight,
                        width: carouselErrorWidth,
                        color: Colors.grey[200],
                        child: Icon(
                          Icons.photo,
                          size: responsiveIconSize,
                          color: Colors.grey,
                        ),
                      );
                    },
                  );
                }
              }).toList(),
            );
          }
        } else if (text != null && text!.isNotEmpty) {
          // Text content with responsive font size
          final textStyle = TextStyle(
            fontSize: responsiveFontSize,
            color: Colors.black,
          );
          final textSpan = TextSpan(text: text, style: textStyle);
          final textPainter = TextPainter(
            text: textSpan,
            maxLines: null,
            textDirection: TextDirection.ltr,
          );

          final maxTextWidth = constraints.maxWidth - (responsivePadding * 2);
          textPainter.layout(maxWidth: maxTextWidth);

          final textSize = textPainter.size;

          contentWidth = textSize.width;
          contentHeight = textSize.height;
          contentWidget = Text(
            text!,
            style: textStyle,
            textAlign: TextAlign.center,
          );
        } else {
          // No valid images and no text - show empty bubble with minimum size
          contentWidth = responsiveMinWidth * 0.5;
          contentHeight = responsiveMinHeight * 0.5;
          contentWidget = SizedBox(width: contentWidth, height: contentHeight);
        }

        final cloudContentWidth = contentWidth + (responsivePadding * 2);
        final cloudContentHeight = contentHeight + (responsivePadding * 2);

        final cloudWidth = cloudContentWidth < responsiveMinWidth
            ? responsiveMinWidth
            : cloudContentWidth;
        final cloudHeight = cloudContentHeight < responsiveMinHeight
            ? responsiveMinHeight
            : cloudContentHeight + responsiveExtraHeight;

        return (text == null && imagePathsToUse.isEmpty)
            ? SizedBox()
            : Center(
                child: GestureDetector(
                  child: SizedBox(
                    width: cloudWidth,
                    height: cloudHeight,
                    child: CustomPaint(
                      painter: CloudPainter(color: const Color(0xFFFFE3B4)),
                      child: Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: responsivePadding,
                            vertical: responsivePadding,
                          ),
                          child: contentWidget,
                        ),
                      ),
                    ),
                  ),
                ),
              );
      },
    );
  }
}

class CloudPainter extends CustomPainter {
  final Color color;

  CloudPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;

    // Original SVG path
    final svgPath = cloudSvgPath;

    final path = parseSvgPathData(svgPath);

    final bounds = path.getBounds();

    // Calculate scale factors to fit the cloud within the given size
    final scaleX = size.width / bounds.width;
    final scaleY = size.height / bounds.height;

    final matrix = Matrix4.identity()
      ..scale(scaleX, scaleY)
      ..translate(-bounds.left.toDouble(), -bounds.top.toDouble());

    // Create scaled path
    final scaledPath = path.transform(matrix.storage);

    // Get new bounds after scaling
    final scaledBounds = scaledPath.getBounds();

    // Calculate offset to center cloud inside canvas
    final dx = (size.width - scaledBounds.width) / 2 - scaledBounds.left;
    final dy = (size.height - scaledBounds.height) / 2 - scaledBounds.top;

    // Apply centering translation
    canvas.translate(dx, dy);

    // Draw final centered path
    canvas.drawPath(scaledPath, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
