// services/user_service.dart
import 'dart:convert';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import 'http_service.dart';

class UserService {
  UserService(this.ref);

  final Ref ref;

  Future<Map<String, dynamic>> createUser({
    required String name,
    required String birthday,
  }) async {
    try {
      final httpService = ref.read(httpServiceProvider);
      
      final response = await httpService.patch(
        '/user',
        body: {
          'Name': name,
          'Birthday': birthday,
        },
      );

      final responseData = json.decode(response.body);
      return responseData;
    } catch (e) {
      rethrow;
    }
  }
}

// Provider for UserService
final userServiceProvider = Provider<UserService>((ref) {
  return UserService(ref);
});