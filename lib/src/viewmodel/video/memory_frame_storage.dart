import 'dart:developer';

import 'package:hive_flutter/hive_flutter.dart';
import 'package:whiskers_flutter_app/src/services/SharedPreferencesService.dart';

import '../../models/memory_frame_model.dart';

class MemoryFrameStorage {
  static String _getMemoryBoxName(String userId) => 'memory_frames_$userId';

  static Future<Box> _getMemoryBox() async {
    final service = SharedPreferencesService();
    final userId = await service.getUserId();
    final boxName = _getMemoryBoxName(userId ?? "");

    if (!Hive.isBoxOpen(boxName)) {
      return await Hive.openBox(boxName);
    }
    return Hive.box(boxName);
  }

  static Future<void> saveFrame(MemoryFrameModel frame) async {
    try {
      final box = await _getMemoryBox();
      final frames = (box.get('frames', defaultValue: []) as List).cast<Map>();
      final index = frames.indexWhere((f) => f['MemoryID'] == frame.id);
      if (index >= 0) {
        frames[index] = frame.toJson();
        log("Updated frame with id: ${frame.id}");
      } else {
        if (frame.imagePath.isEmpty) {
          final hasEmptyFrame = frames.any(
                (f) => (f['ImagePath'] == null || f['ImagePath'] == ''),
          );
          if (hasEmptyFrame) {
            return;
          }
        }
        frames.add(frame.toJson());
        log("Added new frame with id: ${frame.id}");
      }
      await box.put('frames', frames);
    } catch (e) {
      log('Error saving frame: $e');
    }
  }

  static Future<void> updateFrameIdInHive(
      String oldId,
      MemoryFrameModel updatedFrame,
      ) async {
    try {
      final box = await _getMemoryBox();
      final frames = (box.get('frames', defaultValue: []) as List).cast<Map>();
      final index = frames.indexWhere((f) => f['MemoryID'] == oldId);
      if (index >= 0) {
        frames[index] = updatedFrame.toJson();
        log("Updated frame ID from $oldId to ${updatedFrame.id}");
      }
      await box.put('frames', frames);
    } catch (e) {
      log('Error updating frame ID: $e');
    }
  }

  static Future<List<MemoryFrameModel>> getFrames() async {
    try {
      final box = await _getMemoryBox();
      final frames = box.get('frames', defaultValue: []) as List;
      return frames.map((e) => MemoryFrameModel.fromJson(Map<String, dynamic>.from(e))).toList();
    } catch (e) {
      log('Error getting frames: $e');
      return [];
    }
  }

  static Future<MemoryFrameModel?> getFrameById(String frameId) async {
    try {
      final box = await _getMemoryBox();
      final frames = (box.get('frames', defaultValue: []) as List).cast<Map>();
      log("Looking for frameId: $frameId in ${frames.length} frames");
      final frameMap = frames.firstWhere(
            (f) => f['MemoryID'] == frameId,
        orElse: () => {},
      );
      if (frameMap.isEmpty) {
        return null;
      }
      return MemoryFrameModel.fromJson(Map<String, dynamic>.from(frameMap));
    } catch (e) {
      log('Error getting frame by ID: $e');
      return null;
    }
  }

  static Future<void> deleteFrame(String frameId) async {
    try {
      final box = await _getMemoryBox();
      final frames = (box.get('frames', defaultValue: []) as List).cast<Map>();
      frames.removeWhere((f) => f['MemoryID'] == frameId);
      await box.put('frames', frames);
      log("Deleted frame with id: $frameId");
    } catch (e) {
      log('Error deleting frame: $e');
    }
  }


  static Future<void> overwriteFrames(List<MemoryFrameModel> frames) async {
    try {
      final box = await _getMemoryBox();
      await box.put('frames', frames.map((f) => f.toJson()).toList());
      log('Overwritten ${frames.length} frames');
    } catch (e) {
      log('Error overwriting frames: $e');
    }
  }
}