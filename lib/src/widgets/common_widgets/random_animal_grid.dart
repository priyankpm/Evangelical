import 'dart:io';
import 'dart:math';

import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/models/count_sheep_model.dart';

import '../../common_utility/common_utility.dart';
import '../../provider.dart';
import '../../util/app_haptic_feedback.dart';
import '../../viewmodel/data_sync/media_storage.dart';

class RandomAnimalGrid extends ConsumerStatefulWidget {
  const RandomAnimalGrid({
    super.key,
    this.onAllSheepCounted,
    this.onSheepSelected,
  });

  final VoidCallback? onAllSheepCounted;
  final Function(int selectedCount, int totalSheep)? onSheepSelected;

  @override
  ConsumerState<RandomAnimalGrid> createState() => RandomAnimalGridState();
}

class RandomAnimalGridState extends ConsumerState<RandomAnimalGrid> {
  late List<bool> animals;
  late List<int?> tappedOrder;
  late List<String> dogPortraitPaths;
  int animalCount = 0;
  int totalSheep = 0;
  bool _allSheepCounted = false;
  bool _isInitialized = false;
  bool _isLoadingPortraits = true;
  List<String> _availablePortraits = [];

  @override
  void initState() {
    super.initState();

    animals = ref
        .read(countSheepProvider.notifier)
        .changeAnimalPositionToRandom();
    tappedOrder = List.filled(animals.length, null);
    totalSheep = animals.where((element) => element == true).length;
    animalCount = ref.read(countSheepProvider).sheepCount ?? 0;

    dogPortraitPaths = List.filled(animals.length, '');
    _loadPortraitsAndInitialize();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      setState(() {
        _isInitialized = true;
      });
      widget.onSheepSelected?.call(animalCount, totalSheep);
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _loadPortraitsAndInitialize() async {
    try {
      final allMedia = await MediaStorage.getAllMedia();
      _availablePortraits = allMedia
          .where(
            (media) =>
                media.action.contains('portrait') &&
                media.isDownloaded &&
                media.downloadedAssetPath.isNotEmpty,
          )
          .map((media) => media.downloadedAssetPath)
          .toList();
      _assignUniquePortraitsToDogs();
    } catch (e) {
      print('❌ Error loading portrait images: $e');
      _availablePortraits = [];
    } finally {
      setState(() {
        _isLoadingPortraits = false;
      });
    }
  }

  void _assignUniquePortraitsToDogs() {
    if (_availablePortraits.isEmpty) {
      return;
    }
    final shuffledPortraits = List<String>.from(_availablePortraits);
    shuffledPortraits.shuffle(Random());
    final dogCount = animals.where((animal) => !animal).length;
    final portraitsToUse = <String>[];
    if (_availablePortraits.length >= dogCount) {
      portraitsToUse.addAll(shuffledPortraits.take(dogCount));
    } else {
      while (portraitsToUse.length < dogCount) {
        portraitsToUse.addAll(shuffledPortraits);
      }
      portraitsToUse.removeRange(dogCount, portraitsToUse.length);
      portraitsToUse.shuffle(Random());
    }

    int dogIndex = 0;
    for (int i = 0; i < animals.length; i++) {
      if (!animals[i]) {
        dogPortraitPaths[i] = portraitsToUse[dogIndex];
        dogIndex++;
      }
    }
  }

  void _handleSheepTap(int index) {
    if (_allSheepCounted) return;

    final currentTapOrder = tappedOrder[index];
    if (currentTapOrder != null) return;

    if (animals[index]) {
      final newSheepCount = animalCount + 1;

      ref
          .read(countSheepProvider.notifier)
          .notifyChanges(
            CountSheepModel(
              showCountSheepScreen: true,
              sheepCount: newSheepCount,
            ),
          );

      Future.microtask(() {
        setState(() {
          tappedOrder[index] = newSheepCount;
          animalCount = newSheepCount;
        });

        widget.onSheepSelected?.call(newSheepCount, totalSheep);
      });
    } else {
      HapticFeedback.hapticFeedback();
      _resetGrid();
    }
  }

  void _resetGrid() {
    Future.microtask(() {
      setState(() {
        animals = ref
            .read(countSheepProvider.notifier)
            .changeAnimalPositionToRandom();
        tappedOrder = List.filled(animals.length, null);
        dogPortraitPaths = List.filled(animals.length, '');
        animalCount = 0;
        _allSheepCounted = false;
        totalSheep = animals.where((element) => element == true).length;

        // Reassign UNIQUE random portraits for the new grid
        _assignUniquePortraitsToDogs();
      });

      ref
          .read(countSheepProvider.notifier)
          .notifyChanges(
            CountSheepModel(showCountSheepScreen: true, sheepCount: 0),
          );

      widget.onSheepSelected?.call(0, totalSheep);
    });
  }

  @override
  Widget build(BuildContext context) {
    final int providerSheepCount = ref.watch(
      countSheepProvider.select((value) => value.sheepCount ?? 0),
    );
    if (providerSheepCount != animalCount && _isInitialized) {
      Future.microtask(() {
        setState(() {
          animalCount = providerSheepCount;
        });
      });
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: List.generate(4, (rowIndex) {
        return getImageRow(
          rowAnimals: animals.sublist(rowIndex * 6, (rowIndex + 1) * 6),
          startIndex: rowIndex * 6,
          rowIndex: rowIndex,
        );
      }),
    );
  }

  Widget getImageRow({
    required List<bool> rowAnimals,
    required int startIndex,
    required int rowIndex,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: rowIndex == 3 ? 0 : 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: List.generate(rowAnimals.length, (i) {
          final index = startIndex + i;
          return getImageAsset(rowAnimals[i], index);
        }),
      ),
    );
  }

  Widget getImageAsset(bool showSheep, int index) {
    final currentTapOrder = tappedOrder[index];
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;

    final double sizeFactor = screenWidth <= 360
        ? 0.75
        : (screenWidth < 400 ? 0.85 : 1.0);

    final double containerWidth = 60 * sizeFactor;
    final double containerHeight = 65 * sizeFactor;
    final double badgeSize = 14 * sizeFactor;
    final double badgeOffset = -2 * sizeFactor;
    final double badgeFontSize = 8 * sizeFactor;

    return GestureDetector(
      onTap: () => _handleSheepTap(index),
      child: SizedBox(
        width: containerWidth,
        height: containerHeight,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            if (showSheep)
              Image.asset(sheepAnimalPng, fit: BoxFit.contain)
            else
              _buildDogPortraitImage(index, sizeFactor),

            if (showSheep && currentTapOrder != null)
              Image.asset(sheepAnimalBorderPng, fit: BoxFit.contain),
            if (showSheep && currentTapOrder != null)
              Positioned(
                right: badgeOffset,
                top: badgeOffset,
                child: Container(
                  height: badgeSize,
                  width: badgeSize,
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      currentTapOrder.toString(),
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: badgeFontSize,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDogPortraitImage(int index, [double sizeFactor = 1.0]) {
    final double imageSize = 48 * sizeFactor;

    if (_isLoadingPortraits) {
      return Container(
        width: imageSize,
        height: imageSize,
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(8 * sizeFactor),
        ),
        child: Center(
          child: SizedBox(
            width: 19 * sizeFactor,
            height: 19 * sizeFactor,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Color(0xFFB15600),
            ),
          ),
        ),
      );
    }

    final portraitPath = dogPortraitPaths[index];

    if (portraitPath.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8 * sizeFactor),
        child: ExtendedImage.file(
          File(portraitPath),
          width: imageSize,
          height: imageSize,
          fit: BoxFit.cover,
        ),
      );
    }

    return _buildFallbackDogImage(imageSize, sizeFactor);
  }

  Widget _buildFallbackDogImage(double imageSize, double sizeFactor) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8 * sizeFactor),
      child: Image.asset(
        catSImage,
        width: imageSize,
        height: imageSize,
        fit: BoxFit.cover,
      ),
    );
  }
}
