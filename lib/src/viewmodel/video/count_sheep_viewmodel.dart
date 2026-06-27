import 'dart:math';
import 'dart:developer';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/viewmodel/base_viewmodel.dart';
import 'package:whiskers_flutter_app/src/viewmodel/data_sync/media_storage.dart';

import '../../models/count_sheep_model.dart';

class CountSheepViewModel extends BaseViewModel<CountSheepModel> {
  CountSheepViewModel(this.ref)
      : super(CountSheepModel(showCountSheepScreen: false, sheepCount: 0));

  final Ref ref;
  List<bool> animals = <bool>[];
  List<String> _portraitPaths = [];

  @override
  Future<void> init({String docId = ''}) {
    throw UnimplementedError();
  }

  @override
  void notifyChanges(CountSheepModel model) {
    state = state.copyWith(
      showCountSheepScreen: model.showCountSheepScreen,
      sheepCount: model.sheepCount,
    );
  }

  bool showCountSheepScreen() {
    return state.showCountSheepScreen ?? false;
  }

  Future<void> loadPortraitImages() async {
    try {
      final allMedia = await MediaStorage.getAllMedia();
      _portraitPaths = allMedia.where((media) =>
        media.action.contains('portrait') && media.isDownloaded && media.downloadedAssetPath.isNotEmpty,)
          .map((media) => media.key)
          .toList();
    } catch (e) {
      _portraitPaths = [];
    }
  }

  String getRandomPortraitPath() {
    if (_portraitPaths.isEmpty) {
      return '';
    }

    final random = Random();
    return _portraitPaths[random.nextInt(_portraitPaths.length)];
  }

  List<String> getUniquePortraitPaths(int count) {
    if (_portraitPaths.isEmpty) {
      return List.filled(count, '');
    }
    final shuffledPortraits = List<String>.from(_portraitPaths);
    shuffledPortraits.shuffle(Random());

    final portraitsToUse = <String>[];

    if (_portraitPaths.length >= count) {
      portraitsToUse.addAll(shuffledPortraits.take(count));
      print('🎨 Using $count unique portraits (no duplicates)');
    } else {
      while (portraitsToUse.length < count) {
        portraitsToUse.addAll(shuffledPortraits);
      }
      portraitsToUse.removeRange(count, portraitsToUse.length);
      portraitsToUse.shuffle(Random());
      print('🎨 Using ${_portraitPaths.length} portraits repeated to fill $count positions');
    }

    return portraitsToUse;
  }

  List<String> getShuffledPortraitPaths(int count) {
    if (_portraitPaths.isEmpty) {
      return List.filled(count, '');
    }

    final random = Random();
    final List<String> shuffledPaths = [];

    for (int i = 0; i < count; i++) {
      shuffledPaths.add(_portraitPaths[random.nextInt(_portraitPaths.length)]);
    }

    return shuffledPaths;
  }


  List<bool> changeAnimalPositionToRandom() {
    final random = Random();
    const int totalPositions = 24;
    const int sheepCount = 10;
    final List<int> positions = List.generate(totalPositions, (index) => index);
    positions.shuffle(random);
    final List<bool> animals = List.filled(totalPositions, false);
    for (int i = 0; i < sheepCount; i++) {
      animals[positions[i]] = true;
    }
    return animals;
  }
  List<String> get portraitPaths => _portraitPaths;
  bool get hasPortraits => _portraitPaths.isNotEmpty;

  int get portraitCount => _portraitPaths.length;
}