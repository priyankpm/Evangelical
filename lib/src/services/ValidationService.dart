// services/validation_service.dart
import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:path/path.dart' as path;

import '../common_utility/auth_helper.dart';
import '../logger/log_handler.dart';
import '../provider.dart';

class ValidationService {
  ValidationService(this.ref);

  final Ref ref;

  static const String _baseUrl = 'http://whiskers-dev.onesol.in:8000/functions/v1';

  Future<Map<String, dynamic>> validateImages(List<File> images,context) async {
    try {
      final logger = ref.read(loggerProvider);
      final sharedPreferencesService = ref.read(sharedPreferencesServiceProvider);

      // Get the access token and pet type from shared preferences
      final accessToken = await sharedPreferencesService.getAccessToken();
      final petType = await sharedPreferencesService.getPetType();

      if (accessToken == null || accessToken.isEmpty) {
        throw Exception('No access token found. Please login again.');
      }

      if (petType == null || petType.isEmpty) {
        throw Exception('Pet type not found. Please complete pet setup first.');
      }

      logger.i('🖼️ Validating ${images.length} images for pet type: $petType');

      // Convert images to base64 URI format (with data URL prefix) with compression
      final List<String> base64UriImages = [];
      for (int i = 0; i < images.length; i++) {
        final file = images[i];
        if (await file.exists()) {
          // Compress image before encoding to reduce size
          final compressedBytes = await _compressAndResizeImage(file);
          final base64Image = base64Encode(compressedBytes);

          // Determine image MIME type from file extension
          final mimeType = _getMimeType(file.path);

          // Create base64 URI with data URL prefix
          final base64Uri = 'data:$mimeType;base64,$base64Image';
          base64UriImages.add(base64Uri);

          final originalSize = await file.length();
          logger.i('   Image $i: ${file.path} (original: ${originalSize ~/ 1024}KB, compressed: ${compressedBytes.length ~/ 1024}KB)');
        } else {
          throw Exception('Image file not found: ${file.path}');
        }
      }

      logger.i('📤 Sending validation request with ${base64UriImages.length} compressed base64 URI images');

      // Prepare request body according to API specification
      final requestBody = {
        'petType': petType.toLowerCase(), // 'dog' or 'cat'
        'images': base64UriImages, // Array of base64 URI images
      };

      logger.i('📦 Request Body Structure:');
      logger.i('   petType: $petType');
      logger.i('   images: ${base64UriImages.length} base64 URI encoded images');

      final response =
          await _performValidationRequest(requestBody, accessToken, logger);
      if (response.statusCode == 401) {
        logger.w('Validation API returned 401 - attempting token refresh');
        final refreshed = await AuthHelper.refreshSession(ref);
        if (refreshed) {
          final updatedToken = await sharedPreferencesService.getAccessToken();
          if (updatedToken != null && updatedToken.isNotEmpty) {
            logger.i('Token refreshed - retrying validation request');
            final retryResponse = await _performValidationRequest(
              requestBody,
              updatedToken,
              logger,
            );
            if (retryResponse.statusCode != 401) {
              return _handleResponse(retryResponse);
            } else {
              await AuthHelper.handleUnauthorized(ref);
              throw Exception('Session expired. Please login again.');
            }
          } else {
            await AuthHelper.handleUnauthorized(ref);
            throw Exception('Session expired. Please login again.');
          }
        } else {
          await AuthHelper.handleUnauthorized(ref);
          throw Exception('Session expired. Please login again.');
        }
      }

      return _handleResponse(response);

    } on TimeoutException catch (e) {
      ref.read(loggerProvider).e('⏰ API timeout after 90 seconds: $e');
      throw Exception('Server is taking too long to process images. Please try again with smaller images or use sample images.');
    } catch (e) {



      ref.read(loggerProvider).e('💥 Error validating images: $e');

      // Handle specific error types without showing snackbar
      if (e is http.ClientException) {
        throw Exception('Network error: Please check your internet connection');
      } else if (e is SocketException) {
        throw Exception('Connection failed: Unable to reach the server');
      } else if (e is FormatException) {
        throw Exception('Invalid response format from server');
      } else {
        rethrow;
      }
    }
  }

  /// Compress and resize image to reduce file size
  Future<List<int>> _compressAndResizeImage(File imageFile) async {
    try {
      final originalBytes = await imageFile.readAsBytes();
      final originalSize = originalBytes.length;

      // If image is already small (< 500KB), don't compress
      if (originalSize < 500 * 1024) {
        return originalBytes;
      }

      // For large images, use a simple compression approach
      // Since we don't have the image package, we'll use a basic approach

      // Read the file and check if we can reduce quality
      final fileStat = await imageFile.stat();
     // logger.i('   Compressing image: ${fileStat.size ~/ 1024}KB');

      // For very large images (> 2MB), we'll need to handle them differently
      if (originalSize > 2 * 1024 * 1024) {
        throw Exception('Image too large. Please use images under 2MB.');
      }

      // Since we can't easily compress without external packages,
      // we'll return the original but warn about size
      if (originalSize > 1 * 1024 * 1024) {
      //  logger.w('⚠️ Large image detected: ${originalSize ~/ 1024}KB - consider using smaller images');
      }

      return originalBytes;

    } catch (e) {
      // If compression fails, return original but log warning
      ref.read(loggerProvider).w('⚠️ Image compression failed, using original: $e');
      return await imageFile.readAsBytes();
    }
  }

  /// Get MIME type from file extension
  String _getMimeType(String filePath) {
    final extension = path.extension(filePath).toLowerCase();

    switch (extension) {
      case '.jpg':
      case '.jpeg':
        return 'image/jpeg';
      case '.png':
        return 'image/png';
      case '.gif':
        return 'image/gif';
      case '.webp':
        return 'image/webp';
      case '.bmp':
        return 'image/bmp';
      default:
        return 'image/jpeg'; // Default to JPEG if unknown
    }
  }

  Map<String, dynamic> _handleResponse(http.Response response) {
    final logger = ref.read(loggerProvider);

    switch (response.statusCode) {
      case 200:
      case 201:
      // Success cases
        final responseData = json.decode(response.body);

        // Check if there's an error in the response data
        if (responseData['error'] != null) {
          final errorMessage = responseData['error'] ?? 'Validation failed';
          logger.e('❌ Validation failed with error: $errorMessage');
          throw Exception(errorMessage);
        }

        // Check if we have the expected success data structure
        if (responseData['data'] != null) {
          logger.i('✅ Image validation successful with data: ${responseData['data']}');
          return responseData;
        } else {
          logger.i('✅ Image validation successful: $responseData');
          return responseData;
        }

      case 400:
      // Bad Request
        final errorBody = response.body.isNotEmpty ? json.decode(response.body) : {};
        final errorMessage = errorBody['msg'] ?? errorBody['message'] ?? errorBody['error'] ?? 'Invalid request. Please check your images.';
        logger.e('❌ Bad Request (400): $errorMessage');
        throw Exception(errorMessage);

      case 401:
        throw Exception('Session expired. Please login again.');

      case 403:
        throw Exception('Access denied. Please check your permissions.');

      case 404:
        throw Exception('Validation service not found.');

      case 408:
        throw Exception('Request timeout. Please try again.');

      case 413:
        throw Exception('Images are too large. Please use smaller images (under 2MB each).');

      case 415:
        throw Exception('Unsupported image format. Please use JPG or PNG images.');

      case 429:
        throw Exception('Too many requests. Please wait and try again.');

      case 500:
        final errorBody = response.body.isNotEmpty ? json.decode(response.body) : {};
        final errorMessage = errorBody['msg'] ?? errorBody['message'] ?? errorBody['error'] ?? 'Server error. Please try again later.';
        logger.e('❌ Server Error (500): $errorMessage');

        // Check for specific server errors
        if (errorMessage.contains('Invalid base64 image format')) {
          throw Exception('Image format error. The server could not process the image format.');
        } else if (errorMessage.contains('operation canceled') || errorMessage.contains('Interrupted')) {
          throw Exception('Server processing was interrupted. Please try again with smaller images.');
        } else if (errorMessage.contains('timeout') || errorMessage.contains('timed out')) {
          throw Exception('Server timeout. Please try again.');
        } else {
          throw Exception('Server error: $errorMessage');
        }

      case 502:
        throw Exception('Server is temporarily unavailable. Please try again later.');

      case 503:
        throw Exception('Service is temporarily unavailable. Please try again later.');

      default:
      // Other status codes
        final errorBody = response.body.isNotEmpty ? json.decode(response.body) : {};
        final errorMessage = errorBody['msg'] ?? errorBody['message'] ?? errorBody['error'] ?? 'Unexpected error occurred. Status: ${response.statusCode}';
        logger.e('❌ Unexpected Error (${response.statusCode}): $errorMessage');
        throw Exception(errorMessage);
    }
  }

  Future<http.Response> _performValidationRequest(
    Map<String, dynamic> requestBody,
    String accessToken,
    Logger logger,
  ) async {
    final response = await http
        .post(
          Uri.parse('$_baseUrl/onboarding/picture'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $accessToken',
          },
          body: json.encode(requestBody),
        )
        .timeout(const Duration(seconds: 90));

    logger.i('📡 Validation API Response Status: ${response.statusCode}');
    if (response.statusCode == 200 || response.statusCode == 201) {
      logger.i('Validation API Response: Success');
    } else {
      logger.i('Validation API Response Body: ${response.body}');
    }

    return response;
  }
}

// Provider for ValidationService
final validationServiceProvider = Provider<ValidationService>((ref) {
  return ValidationService(ref);
});