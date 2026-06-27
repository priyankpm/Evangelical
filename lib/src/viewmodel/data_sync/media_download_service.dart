import 'dart:developer';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:http/http.dart' as http;
import 'package:whiskers_flutter_app/src/exceptions/server_error_exception.dart';
import 'package:path_provider/path_provider.dart';

const String _downloaderPortName = 'downloader_send_port';

class MediaDownloadService {
  static ReceivePort? _port;
  static bool _isInitialized = false;

  static Future<void> initialize() async {
    if (_isInitialized) return;

    await FlutterDownloader.initialize(debug: true, ignoreSsl: false);
    FlutterDownloader.registerCallback(mediaDownloadCallback);

    _port = ReceivePort();
    _bindBackgroundIsolate();

    _isInitialized = true;
    log('MediaDownloadService initialized');
  }

  static void _bindBackgroundIsolate() {
    if (_port == null) return;

    final isSuccess = IsolateNameServer.registerPortWithName(
      _port!.sendPort,
      _downloaderPortName,
    );

    if (!isSuccess) {
      _unbindBackgroundIsolate();
      IsolateNameServer.registerPortWithName(_port!.sendPort, _downloaderPortName);
    }

    _port!.asBroadcastStream().listen((dynamic data) {
      final taskId = data[0] as String;
      final status = DownloadTaskStatus.values[data[1] as int];
      final progress = data[2] as int;
      log('Download task: $taskId, status: $status, progress: $progress%');
    });
  }

  static void _unbindBackgroundIsolate() {
    IsolateNameServer.removePortNameMapping(_downloaderPortName);
  }

  Future<String?> downloadMedia({
    required String url,
    required String key,
    required String type,
    Function(int, int)? onProgress,
    int maxRetries = 3,
  }) async {
    await initialize();

    try {
      final response = await http.head(Uri.parse(url));
      if (response.statusCode == 500) {
        log('Server returned 500 error for URL: $url');
        throw ServerErrorException(
          message: 'The server is slow. Please try again after some time.',
          statusCode: 500,
        );
      } else if (response.statusCode >= 400) {
        log('Server returned error ${response.statusCode} for URL: $url');
      }
    } catch (e) {
      if (e is ServerErrorException) {
        rethrow;
      }
      log('Error checking URL status: $e, continuing with download attempt');
    }

    for (int attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        final appDir = await getApplicationDocumentsDirectory();
        final mediaDir = Directory('${appDir.path}/media');

        if (!await mediaDir.exists()) {
          await mediaDir.create(recursive: true);
        }

        final fileName = _sanitizeFileName(key);
        final filePath = '${mediaDir.path}/$fileName';

        final existingFile = File(filePath);
        if (await existingFile.exists()) {
          await existingFile.delete();
          log('Deleted existing partial file: $fileName');
        }

        final taskId = await FlutterDownloader.enqueue(
          url: url,
          savedDir: mediaDir.path,
          fileName: fileName,
          showNotification: false,
          openFileFromNotification: false,
        );

        if (taskId == null) {
          log('Failed to enqueue download task, attempt $attempt');
          if (attempt < maxRetries) {
            await Future.delayed(Duration(seconds: 2 * attempt));
            continue;
          }
          return null;
        }

        String? downloadedFilePath;
        bool isCompleted = false;
        bool hasFailed = false;

        final startTime = DateTime.now();
        const timeout = Duration(minutes: 5);

        while (!isCompleted && !hasFailed) {
          await Future.delayed(const Duration(milliseconds: 500));

          if (DateTime.now().difference(startTime) > timeout) {
            log('Download timeout exceeded, attempt $attempt');
            await FlutterDownloader.cancel(taskId: taskId);
            if (attempt < maxRetries) {
              await Future.delayed(Duration(seconds: 2 * attempt));
              break;
            }
            return null;
          }

          final tasks = await FlutterDownloader.loadTasksWithRawQuery(
            query: "SELECT * FROM task WHERE task_id = '$taskId'",
          );

          if (tasks != null && tasks.isNotEmpty) {
            final task = tasks.first;

            if (task.status == DownloadTaskStatus.complete) {
              isCompleted = true;
              downloadedFilePath = filePath;
              break;
            } else if (task.status == DownloadTaskStatus.failed) {
              hasFailed = true;
              log('Download failed (attempt $attempt), status: ${task.status}');
              break;
            }

            if (onProgress != null && task.progress > 0) {
              onProgress(task.progress, 100);
            }
          }
        }

        if (isCompleted && downloadedFilePath != null) {
          final file = File(downloadedFilePath);
          if (await file.exists()) {
            log('Download completed successfully: $fileName');
            return downloadedFilePath;
          }
        }

        if (hasFailed && attempt < maxRetries) {
          await Future.delayed(Duration(seconds: 2 * attempt));
          continue;
        }

        if (attempt == maxRetries) {
          log('All download attempts failed for: $key');
          return null;
        }
      } catch (e) {
        log('Error downloading media (attempt $attempt): $e');
        if (attempt == maxRetries) {
          return null;
        }
        await Future.delayed(Duration(seconds: 2 * attempt));
      }
    }

    return null;
  }

  String _sanitizeFileName(String fileName) {
    return fileName.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
  }

  static void dispose() {
    _unbindBackgroundIsolate();
    _port?.close();
    _port = null;
    _isInitialized = false;
  }
}

@pragma('vm:entry-point')
void mediaDownloadCallback(String id, int status, int progress) {
  final SendPort? send =
      IsolateNameServer.lookupPortByName(_downloaderPortName);
  send?.send([id, status, progress]);
}
