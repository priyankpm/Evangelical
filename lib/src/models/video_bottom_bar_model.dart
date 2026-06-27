import 'package:flutter/material.dart';

import '../enum/pet_activity_enum.dart';

class VideoBottomBarModel {
  VideoBottomBarModel(
      this.path,
      this.callback,
      this.petActivityEnum, {
        this.showcaseKey, // Add showcase key parameter
      });

  final String path;
  final VoidCallback callback;
  final PetActivityEnum petActivityEnum;
  final GlobalKey? showcaseKey; // Optional showcase key
}