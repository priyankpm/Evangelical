// services/action_tracking_service.dart
import 'dart:convert';
import 'dart:io';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import 'http_service.dart';

class ActionTrackingService {
  ActionTrackingService(this.ref);

  final Ref ref;

  Future<Map<String, dynamic>> trackPetAction({
    required String petId,
    required String action,
    required DateTime actionTime,
    Map<String, dynamic>? additionalData,
  }) async {
    try {
      final httpService = ref.read(httpServiceProvider);

      // Prepare request body
      final requestBody = {
        'PetID': petId,
        'Action': action,
        'ActionTime': actionTime.toUtc().toIso8601String(),
        if (additionalData != null) ...additionalData,
      };

      final response = await httpService.post(
        '/actions',
        body: requestBody,
      );

      return _handleResponse(response.body);
    } catch (e) {
      // Handle specific error types
      if (e is SocketException) {
        throw Exception('Connection failed: Unable to reach the server');
      } else if (e is FormatException) {
        throw Exception('Invalid response format from server');
      } else {
        rethrow;
      }
    }
  }

  Map<String, dynamic> _handleResponse(String responseBody) {
    final responseData = json.decode(responseBody);
    return responseData;
  }
}

// Provider for ActionTrackingService
final actionTrackingServiceProvider = Provider<ActionTrackingService>((ref) {
  return ActionTrackingService(ref);
});