import 'dart:io';

import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';

import '../common_utility/common_utility.dart';

class AppImageHelper {
  static Widget buildImage(
    String imagePath, {
    String? errorImage,
    BoxFit? boxFit,
  }) {
    if (imagePath.startsWith('assets/')) {
      return Image.asset(
        imagePath,
        fit: boxFit ?? BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Image.asset(
            errorImage ?? neutralGif,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                color: Colors.transparent,
              );
            },
          );
        },
      );
    } else {
      final file = File(imagePath);
      if (file.existsSync()) {
        return ExtendedImage.file(
          file,
          fit: boxFit ?? BoxFit.cover,
          enableLoadState: true,
          loadStateChanged: (state) {
            if (state.extendedImageLoadState == LoadState.failed) {
              return Container(color: Colors.transparent);
            }
            return null;
          },
        );
      } else {
        return Container(
          color: Colors.transparent,
        );
      }
    }
  }
}
