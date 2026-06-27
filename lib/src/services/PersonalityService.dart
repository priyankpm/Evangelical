// services/personality_service.dart
import 'dart:convert';
import 'dart:developer';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import 'http_service.dart';

class PersonalityService {
  PersonalityService(this.ref);

  final Ref ref;

  Future<List<dynamic>> getPersonalityQuestions() async {
    try {
      final httpService = ref.read(httpServiceProvider);

      final response = await httpService.get('/onboarding/personality');

      final responseData = json.decode(response.body);
log('responseData:::::::${responseData}');
      if (responseData is List) {
        return responseData;
      } else {
        throw Exception(
          'Invalid response format: Expected array but got ${responseData.runtimeType}',
        );
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>> submitPersonalityAnswers({
    required Map<String, dynamic> answers,
  }) async {
    try {
      final httpService = ref.read(httpServiceProvider);

      final response = await httpService.post(
        '/onboarding/personality',
        body: answers,
      );

      final responseData = json.decode(response.body);
      return responseData;
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> getUserPersonality() async {
    try {
      final httpService = ref.read(httpServiceProvider);

      final response = await httpService.get('/onboarding/personality');

      final responseData = json.decode(response.body);
      return responseData;
    } catch (e) {
      return null;
    }
  }

  Future<Map<String, dynamic>> updatePersonalityAnswers({
    required List<Map<String, dynamic>> payload,
  }) async {
    try {
      final httpService = ref.read(httpServiceProvider);
      log('payload::::::::::${payload}');
      final response = await httpService.post(
        '/onboarding/personality',
        body2: payload,
      );

      log('response::::::::::${response.body}');
      log('response status code: ${response.statusCode}');

      // Handle empty response body
      if ((response.body.isEmpty || response.body.trim().isEmpty) &&response.statusCode==204) {
        log('⚠️ Empty response body, returning success status');
        // Return a success indicator for empty responses
        return {'success': true, 'message': 'Personality updated successfully'};
      }

      // Try to decode JSON response
      try {
        final responseData = json.decode(response.body);
        return responseData is Map<String, dynamic>
            ? responseData
            : {'success': true, 'data': responseData};
      } on FormatException catch (e) {
        log('⚠️ JSON decode error: $e. Response body: ${response.body}');
        // If decode fails but status is 200/201, treat as success
        if (response.statusCode == 200 || response.statusCode == 201) {
          return {
            'success': true,
            'message': 'Personality updated successfully',
          };
        }
        rethrow;
      }
    } catch (e) {
      log('❌ Error updating personality: $e');
      rethrow;
    }
  }
}

// Provider for PersonalityService
final personalityServiceProvider = Provider<PersonalityService>((ref) {
  return PersonalityService(ref);
});
