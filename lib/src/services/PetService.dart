// services/pet_service.dart
import 'dart:convert';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import 'http_service.dart';

class PetService {
  PetService(this.ref);

  final Ref ref;

  Future<Map<String, dynamic>> createPet({
    required String name,
    required String birthday,
    required String gender,
    required String petType,
    required String profilePictureID,
  }) async {
    try {
      final httpService = ref.read(httpServiceProvider);

      final response = await httpService.post(
        '/pet/',
        body: {
          'Name': name,
          'Birthday': birthday,
          'Type': petType,
          'Gender': gender,
          // 'ProfilePictureID': profilePictureID, // Uncomment if needed
        },
      );

      final responseData = json.decode(response.body);
      return responseData;
    } catch (e) {
      rethrow;
    }
  }
  Future<Map<String, dynamic>> editPet({
    required String name,
    required String birthday,
    required String gender,
    required String petId,
      }) async {
    try {
      final httpService = ref.read(httpServiceProvider);

      final response = await httpService.patch(
        '/pet/$petId',
        body: {
          'Name': name,
          'Birthday': birthday,
          'Gender': gender,

        },
      );

      final responseData = json.decode(response.body);
      return responseData;
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>> checkPortraitStatus(String petImageGenId) async {
    try {
      final httpService = ref.read(httpServiceProvider);

      final response = await httpService.get(
        '/onboarding/status-image/$petImageGenId',
      );

      final responseData = json.decode(response.body);
      return responseData;
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getPet(String petId) async {
    try {
      final httpService = ref.read(httpServiceProvider);

      final response = await httpService.get(
        '/pet/$petId',
      );

      final responseData = json.decode(response.body);
      return responseData;
    } catch (e) {
      rethrow;
    }
  }
}

// Provider for PetService
final petServiceProvider = Provider<PetService>((ref) {
  return PetService(ref);
});
