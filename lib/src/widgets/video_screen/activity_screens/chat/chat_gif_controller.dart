import 'dart:async';
import 'dart:math' as math;
import 'dart:developer';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/viewmodel/data_sync/media_storage.dart';
import 'package:whiskers_flutter_app/src/viewmodel/video/gif_controller.dart';

class ChatGifState {
  final String currentState;
  final String currentGifPath;
  final Map<String, String> dynamicMediaPaths;

  const ChatGifState({
    required this.currentState,
    required this.currentGifPath,
    this.dynamicMediaPaths = const {},
  });

  ChatGifState copyWith({
    String? currentState,
    String? currentGifPath,
    Map<String, String>? dynamicMediaPaths,
  }) {
    return ChatGifState(
      currentState: currentState ?? this.currentState,
      currentGifPath: currentGifPath ?? this.currentGifPath,
      dynamicMediaPaths: dynamicMediaPaths ?? this.dynamicMediaPaths,
    );
  }
}

class ChatGifController extends StateNotifier<ChatGifState> {
  Timer? _neutralRotationTimer;

  ChatGifController()
      : super(
    ChatGifState(
      currentState: stateIdle,
      currentGifPath: "",
      dynamicMediaPaths: const {},
    ),
  ) {
    _initializeController();
  }

  @override
  void dispose() {
    _neutralRotationTimer?.cancel();
    super.dispose();
  }

  Future<void> _initializeController() async {
    await _loadDynamicMedia();
    _startNeutralRotation();
    _updateGifForState(state.currentState);
  }

  void _startNeutralRotation() {
    _neutralRotationTimer?.cancel();
    _neutralRotationTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (state.currentState == stateIdle) {
        _updateGifForState(stateIdle);
      }
    });
  }

  Future<void> _loadDynamicMedia() async {
    try {
      final mediaMap = await MediaStorage.getMediaByActions();
      final pathMap = <String, String>{};

      for (var entry in mediaMap.entries) {
        if (entry.value.isDownloaded &&
            entry.value.downloadedAssetPath.isNotEmpty) {
          pathMap[entry.key] = entry.value.downloadedAssetPath;
        }
      }

      state = state.copyWith(dynamicMediaPaths: pathMap);
      log('Loaded ${pathMap.length} dynamic media files');
    } catch (e) {
      log('Error loading dynamic media: $e');
    }
  }

  void setEmotion(String newState) {
    state = state.copyWith(
      currentState: newState,
      currentGifPath: _getGifPathForState(newState),
    );
  }

  void _updateGifForState(String petState) {
    state = state.copyWith(currentGifPath: _getGifPathForState(petState));
  }

  String _getGifPathForState(String petState) {
    // If it's a neutral state, use random selection from all variations
    if (petState == stateIdle || petState == 'idle') {
      return naturalImage();
    }

    final directPath = state.dynamicMediaPaths[petState];
    if (directPath != null && directPath.isNotEmpty) {
      return directPath;
    }

    switch (petState) {
      case stateIdle:
      case 'idle':
        return naturalImage();
      case stateHappy || 'happy':
        return happyImage();
      case 'eating':
        return eatingImage();
      case stateSleeping || 'sleeping':
        return sleepingImage();
      case statePetting || 'petting':
        return pettingImage();
      case stateSad || 'sad':
        return sadImage();
      case stateTired || 'tired':
        return tiredImage();
      default:
        final fuzzyKey = state.dynamicMediaPaths.keys.firstWhere(
              (k) => k.contains(petState),
          orElse: () => stateIdle,
        );
        final fuzzyPath = state.dynamicMediaPaths[fuzzyKey];
        if (fuzzyPath != null && fuzzyPath.isNotEmpty) {
          return fuzzyPath;
        }
        return naturalImage();
    }
  }

  String sadImage() {
    final sadPath = state.dynamicMediaPaths[stateSad];
    if (sadPath != null && sadPath.isNotEmpty) {
      return sadPath;
    }
    return naturalImage();
  }

  String naturalImage() {
    final dynamicPaths = state.dynamicMediaPaths;
    final filteredKeys = dynamicPaths.keys
        .where((key) => key.contains(stateIdle))
        .toList();

    if (filteredKeys.isEmpty) return "";

    final random = math.Random();
    final randomKey = filteredKeys[random.nextInt(filteredKeys.length)];
    final path = dynamicPaths[randomKey] ?? "";

    log('Chat random natural image selected: $randomKey');
    return path.isNotEmpty ? path : "";
  }

  String happyImage() {
    final happyPath = state.dynamicMediaPaths[stateHappy];
    if (happyPath != null && happyPath.isNotEmpty) {
      return happyPath;
    }
    return naturalImage();
  }

  String eatingImage() {
    final chewingPath = state.dynamicMediaPaths[stateIdle];
    if (chewingPath != null && chewingPath.isNotEmpty) {
      return chewingPath;
    }
    return naturalImage();
  }

  String sleepingImage() {
    final sleepingPath = state.dynamicMediaPaths[stateSleeping];
    if (sleepingPath != null && sleepingPath.isNotEmpty) {
      return sleepingPath;
    }
    return naturalImage();
  }

  String pettingImage() {
    final pettingPath = state.dynamicMediaPaths[statePetting];
    if (pettingPath != null && pettingPath.isNotEmpty) {
      return pettingPath;
    }
    return naturalImage();
  }

  String tiredImage() {
    final tiredPath = state.dynamicMediaPaths[stateTired];
    if (tiredPath != null && tiredPath.isNotEmpty) {
      return tiredPath;
    }
    return naturalImage();
  }

  String get currentState => state.currentState;
  String get currentGifPath => state.currentGifPath;
}

final chatGifControllerProvider =
StateNotifierProvider<ChatGifController, ChatGifState>(
      (ref) => ChatGifController(),
);



// import 'dart:developer';
// import 'package:hooks_riverpod/hooks_riverpod.dart';
// import 'package:whiskers_flutter_app/src/viewmodel/data_sync/media_storage.dart';
// import 'package:whiskers_flutter_app/src/viewmodel/video/gif_controller.dart';
//
// class ChatGifState {
//   final String currentState;
//   final String currentGifPath;
//   final Map<String, String> dynamicMediaPaths;
//
//   const ChatGifState({
//     required this.currentState,
//     required this.currentGifPath,
//     this.dynamicMediaPaths = const {},
//   });
//
//   ChatGifState copyWith({
//     String? currentState,
//     String? currentGifPath,
//     Map<String, String>? dynamicMediaPaths,
//   }) {
//     return ChatGifState(
//       currentState: currentState ?? this.currentState,
//       currentGifPath: currentGifPath ?? this.currentGifPath,
//       dynamicMediaPaths: dynamicMediaPaths ?? this.dynamicMediaPaths,
//     );
//   }
// }
//
// class ChatGifController extends StateNotifier<ChatGifState> {
//   ChatGifController()
//     : super(
//         ChatGifState(
//           currentState: stateIdle,
//           currentGifPath: "",
//           dynamicMediaPaths: const {},
//         ),
//       ) {
//     _initializeController();
//   }
//
//   Future<void> _initializeController() async {
//     await _loadDynamicMedia();
//     _updateGifForState(state.currentState);
//   }
//
//   Future<void> _loadDynamicMedia() async {
//     try {
//       final mediaMap = await MediaStorage.getMediaByActions();
//       final pathMap = <String, String>{};
//
//       for (var entry in mediaMap.entries) {
//         if (entry.value.isDownloaded &&
//             entry.value.downloadedAssetPath.isNotEmpty) {
//           pathMap[entry.key] = entry.value.downloadedAssetPath;
//         }
//       }
//
//       state = state.copyWith(dynamicMediaPaths: pathMap);
//       log('Loaded ${pathMap.length} dynamic media files');
//     } catch (e) {
//       log('Error loading dynamic media: $e');
//     }
//   }
//
//   void setEmotion(String newState) {
//     state = state.copyWith(
//       currentState: newState,
//       currentGifPath: _getGifPathForState(newState),
//     );
//   }
//
//   void _updateGifForState(String petState) {
//     state = state.copyWith(currentGifPath: _getGifPathForState(petState));
//   }
//
//   String _getGifPathForState(String petState) {
//     final directPath = state.dynamicMediaPaths[petState];
//     if (directPath != null && directPath.isNotEmpty) {
//       return directPath;
//     }
//
//     switch (petState) {
//       case stateIdle:
//       case 'idle':
//         return naturalImage();
//       case stateHappy || 'happy':
//         return happyImage();
//       case 'eating':
//         return eatingImage();
//       case stateSleeping || 'sleeping':
//         return sleepingImage();
//       case statePetting || 'petting':
//         return pettingImage();
//       case stateSad || 'sad':
//         return sadImage();
//       case stateTired || 'tired':
//         return tiredImage();
//       default:
//         final fuzzyKey = state.dynamicMediaPaths.keys.firstWhere(
//           (k) => k.contains(petState),
//           orElse: () => stateIdle,
//         );
//         final fuzzyPath = state.dynamicMediaPaths[fuzzyKey];
//         if (fuzzyPath != null && fuzzyPath.isNotEmpty) {
//           return fuzzyPath;
//         }
//         return naturalImage();
//     }
//   }
//
//   String sadImage() {
//     final sadPath = state.dynamicMediaPaths[stateSad];
//     if (sadPath != null && sadPath.isNotEmpty) {
//       return sadPath;
//     }
//     return naturalImage();
//   }
//
//   String naturalImage() {
//     final naturalPath = state.dynamicMediaPaths[stateIdle];
//     if (naturalPath != null && naturalPath.isNotEmpty) {
//       return naturalPath;
//     }
//     return "";
//   }
//
//   String happyImage() {
//     final happyPath = state.dynamicMediaPaths[stateHappy];
//     if (happyPath != null && happyPath.isNotEmpty) {
//       return happyPath;
//     }
//     return naturalImage();
//   }
//
//   String eatingImage() {
//     final chewingPath = state.dynamicMediaPaths[stateIdle];
//     if (chewingPath != null && chewingPath.isNotEmpty) {
//       return chewingPath;
//     }
//     return naturalImage();
//   }
//
//   String sleepingImage() {
//     final sleepingPath = state.dynamicMediaPaths[stateSleeping];
//     if (sleepingPath != null && sleepingPath.isNotEmpty) {
//       return sleepingPath;
//     }
//     return naturalImage();
//   }
//
//   String pettingImage() {
//     final pettingPath = state.dynamicMediaPaths[statePetting];
//     if (pettingPath != null && pettingPath.isNotEmpty) {
//       return pettingPath;
//     }
//     return naturalImage();
//   }
//
//   String tiredImage() {
//     final tiredPath = state.dynamicMediaPaths[stateTired];
//     if (tiredPath != null && tiredPath.isNotEmpty) {
//       return tiredPath;
//     }
//     return naturalImage();
//   }
//
//   String get currentState => state.currentState;
//   String get currentGifPath => state.currentGifPath;
// }
//
// final chatGifControllerProvider =
//     StateNotifierProvider<ChatGifController, ChatGifState>(
//       (ref) => ChatGifController(),
//     );
