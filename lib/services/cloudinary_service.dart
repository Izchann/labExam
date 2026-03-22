import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';

class CloudinaryService {
  // IMPORTANT: Replace these with your actual Cloudinary credentials
  // You can get these from your Cloudinary Dashboard
  static const String cloudName = 'dkupdul2j';
  static const String uploadPreset = 'flutter_app'; // Create this in Cloudinary settings
  static const String apiKey = '868967258112896'; // From Settings → API Keys
  static const String apiSecret = 'Yog0_evYPM7W0X6MjxHV5f5lkN8'; // From Settings → API Keys - KEEP THIS PRIVATE!

  // Max file size: 500 MB for videos, 100 MB for images
  static const int maxVideoSize = 500 * 1024 * 1024;
  static const int maxImageSize = 100 * 1024 * 1024;

  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 120),
      sendTimeout: const Duration(seconds: 120),
    ),
  );

  /// Dio client for video uploads with longer timeouts
  static final Dio _videoDio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 300),
      sendTimeout: const Duration(seconds: 300),
      maxRedirects: 5,
    ),
  );

  /// Upload file to Cloudinary (public upload - no authentication needed)
  /// This is the recommended approach for client-side uploads
  /// Returns the secure_url on success, or null on failure
  static Future<String?> uploadFile({
    required Uint8List fileBytes,
    required String fileName,
    required String folderName,
    String? publicId,
    bool isVideo = false,
    Function(int, int)? onProgress,
  }) async {
    try {
      // Validate file size
      final maxSize = isVideo ? maxVideoSize : maxImageSize;
      if (fileBytes.lengthInBytes > maxSize) {
        debugPrint(
          'File too large: ${fileBytes.lengthInBytes ~/ 1024 ~/ 1024}MB exceeds limit of ${maxSize ~/ 1024 ~/ 1024}MB',
        );
        return null;
      }

      final uploadUrl = 'https://api.cloudinary.com/v1_1/$cloudName/auto/upload';

      final formData = FormData();
      formData.files.add(
        MapEntry(
          'file',
          MultipartFile.fromBytes(
            fileBytes,
            filename: fileName,
          ),
        ),
      );
      formData.fields.add(MapEntry('upload_preset', uploadPreset));
      formData.fields.add(MapEntry('folder', folderName));
      
      // Optimize video uploads on Cloudinary side
      if (isVideo) {
        formData.fields.add(MapEntry('resource_type', 'video'));
      }

      if (publicId != null) {
        formData.fields.add(MapEntry('public_id', publicId));
      }

      // Use longer timeout for videos
      final dioClient = isVideo ? _videoDio : _dio;

      final response = await dioClient.post(
        uploadUrl,
        data: formData,
        onSendProgress: (int sent, int total) {
          onProgress?.call(sent, total);
        },
      );

      if (response.statusCode == 200) {
        // Extract the secure URL from the response
        final secureUrl = response.data['secure_url'] as String?;
        return secureUrl ?? response.data['url'];
      }
      debugPrint('Upload failed with status ${response.statusCode}: ${response.data}');
      return null;
    } on DioException catch (e) {
      debugPrint('Dio error during upload: ${e.type} - ${e.message}');
      if (e.type == DioExceptionType.connectionTimeout) {
        debugPrint('Connection timeout - check your internet connection');
      } else if (e.type == DioExceptionType.sendTimeout) {
        debugPrint('Send timeout - file upload taking too long');
      } else if (e.type == DioExceptionType.receiveTimeout) {
        debugPrint('Receive timeout - waiting for server response');
      } else if (e.type == DioExceptionType.badResponse) {
        debugPrint('Bad response: ${e.response?.statusCode} - ${e.response?.data}');
      }
      return null;
    } catch (e) {
      debugPrint('Unexpected error during upload: $e');
      return null;
    }
  }

  /// Delete file from Cloudinary
  /// Note: This requires authentication (API key and secret)
  static Future<bool> deleteFile(String publicId) async {
    try {
      const deleteUrl = 'https://api.cloudinary.com/v1_1/$cloudName/image/destroy';

      final timestamp = (DateTime.now().millisecondsSinceEpoch / 1000).round();
      
      // In production, you should call this from your backend for security
      // For now, using the public delete (not recommended for production)
      final response = await _dio.post(
        deleteUrl,
        data: {
          'public_id': publicId,
          'api_key': apiKey,
          'timestamp': timestamp,
          // signature generation would go here (use backend for security)
        },
      );

      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Get Cloudinary URL with transformations
  /// Example: getTransformedUrl('image_id', width: 200, height: 200)
  static String getTransformedUrl(
    String publicId, {
    int? width,
    int? height,
    String quality = 'auto',
    String format = 'auto',
  }) {
    String transformations = '';
    
    if (width != null || height != null) {
      transformations = 'w_${width ?? ""},h_${height ?? ""},c_fill';
    }
    
    transformations += ',q_$quality,f_$format';
    
    return 'https://res.cloudinary.com/$cloudName/image/upload/$transformations/v1/$publicId';
  }
}
