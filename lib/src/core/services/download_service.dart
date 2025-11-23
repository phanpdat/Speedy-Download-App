import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/download_item.dart';

class DownloadService {
  static const String defaultBaseUrl = 'http://10.0.2.2:8080/api';

  final Dio _dio;

  DownloadService({Dio? dio, String? baseUrl})
      : _dio = dio ?? _createDio(baseUrl ?? defaultBaseUrl) {
    _setupInterceptors();
  }

  static Dio _createDio(String baseUrl) {
    return Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 5),
        receiveTimeout: const Duration(seconds: 10),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );
  }

  void _setupInterceptors() {
    // Auth interceptor
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          try {
            final prefs = await SharedPreferences.getInstance();
            final token = prefs.getString('access_token');
            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
            }
          } catch (e) {
            // Continue without token
          }
          handler.next(options);
        },
      ),
    );

    // Logging interceptor
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          print(' ${options.method} ${options.uri}');
          if (options.queryParameters.isNotEmpty) {
            print('Query: ${options.queryParameters}');
          }
          handler.next(options);
        },
        onResponse: (response, handler) {
          print(' ${response.statusCode} ${response.requestOptions.uri}');
          handler.next(response);
        },
        onError: (error, handler) {
          print('${error.response?.statusCode} ${error.requestOptions.uri}');
          print('Error: ${error.message}');
          handler.next(error);
        },
      ),
    );

    // Simple retry for timeout
    _dio.interceptors.add(
      InterceptorsWrapper(
        onError: (error, handler) async {
          if (_shouldRetry(error)) {
            try {
              final response = await _dio.fetch(error.requestOptions);
              handler.resolve(response);
              return;
            } catch (e) {
              // Retry failed, continue with original error
            }
          }
          handler.next(error);
        },
      ),
    );
  }

  bool _shouldRetry(DioException error) {
    return error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout;
  }

  // ======================
  // Core API Methods
  // ======================

  /// Start download - simplified parsing
  Future<Map<String, String>> startDownload({
    required int userId,
    required String url,
    String? filename,
    int threads = 4,
    String? saveDir,
  }) async {
    try {
      final resp = await _dio.get(
        '/download',
        queryParameters: {
          'userId': userId,
          'url': url,
          if (filename != null) 'filename': filename,
          if (threads != 0) 'threads': threads,
          if (saveDir != null) 'saveDir': saveDir,
        },
        options: Options(
          responseType:
              ResponseType.json, // Changed to JSON to handle object responses
          validateStatus: (s) => s != null && s < 500,
        ),
      );

      // Handle both JSON object and plain string responses
      String? downloadId;
      String filePath = '';

      if (resp.data is Map<String, dynamic>) {
        // Direct JSON object response
        final map = resp.data as Map<String, dynamic>;
        downloadId = map['downloadId']?.toString() ?? map['id']?.toString();
        filePath = map['filePath']?.toString() ?? '';
      } else {
        // Plain string response - try to parse
        String raw = resp.data?.toString() ?? '';
        downloadId = _extractDownloadId(raw);

        // If still null, try JSON decode
        if ((downloadId == null || downloadId.isEmpty) && raw.startsWith('{')) {
          try {
            final map = jsonDecode(raw) as Map<String, dynamic>;
            downloadId = map['downloadId']?.toString() ?? map['id']?.toString();
            filePath = map['filePath']?.toString() ?? '';
          } catch (_) {}
        }
      }

      if (downloadId == null || downloadId.isEmpty) {
        throw Exception('downloadId missing from response');
      }

      return {'downloadId': downloadId, 'filePath': filePath};
    } on DioException catch (e) {
      throw Exception('Failed to start download: ${_formatError(e)}');
    }
  }

  //Extract downloadId from various plain-text shapes: uuid, "uuid", ["uuid"], [uuid]
  String? _extractDownloadId(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return null;
    // Strip wrapping quotes
    String t = s;
    if ((t.startsWith('"') && t.endsWith('"')) ||
        (t.startsWith("'") && t.endsWith("'"))) {
      t = t.substring(1, t.length - 1).trim();
    }
    // Handle array forms like ["uuid"] or [uuid]
    if (t.startsWith('[') && t.endsWith(']')) {
      final inner = t.substring(1, t.length - 1).trim();
      return _extractDownloadId(inner);
    }
    // Basic UUID pattern fallback: if contains hyphens and length ~36, accept
    if (t.contains('-') && t.length >= 8) return t;
    return null;
  }

  /// Get overall progress - use thread progress instead of overall endpoint
  Future<Map<String, dynamic>> getOverallProgress(String downloadId) async {
    try {
      // Use thread progress instead of overall endpoint (which requires auth)
      final threads = await getThreadProgress(downloadId);

      if (threads.isEmpty) {
        return {'percent': 0.0, 'speed': '', 'eta': ''};
      }

      // Calculate overall progress from threads
      double totalPercent = 0.0;
      double totalSpeedBps = 0.0;
      int totalBytes = 0;
      int downloadedBytes = 0;

      threads.forEach((key, value) {
        final percent = (value['percent'] as num?)?.toDouble() ?? 0.0;
        final speedBps = (value['speedBps'] as num?)?.toDouble() ?? 0.0;
        final downloaded = (value['downloaded'] as num?)?.toInt() ?? 0;
        final total = (value['total'] as num?)?.toInt() ?? 0;

        print(
            ' Thread $key: $downloaded/$total bytes ($percent%) - ${speedBps}B/s');

        totalPercent += percent;
        totalSpeedBps += speedBps;
        downloadedBytes += downloaded;
        totalBytes += total;
      });

      final avgPercent =
          threads.isNotEmpty ? totalPercent / threads.length : 0.0;
      final overallPercent =
          totalBytes > 0 ? (downloadedBytes / totalBytes * 100) : avgPercent;

      // Format speed
      String speedText = '';
      if (totalSpeedBps > 0) {
        if (totalSpeedBps >= 1024 * 1024) {
          speedText =
              '${(totalSpeedBps / (1024 * 1024)).toStringAsFixed(1)} MB/s';
        } else if (totalSpeedBps >= 1024) {
          speedText = '${(totalSpeedBps / 1024).toStringAsFixed(1)} KB/s';
        } else {
          speedText = '${totalSpeedBps.toStringAsFixed(0)} B/s';
        }
      }

      return {
        'percent': overallPercent,
        'speed': speedText,
        'eta': '', // ETA calculation can be added later
      };
    } catch (e) {
      throw Exception('Failed to get progress: $e');
    }
  }

  /// Get thread progress - simplified
  Future<Map<int, Map<String, dynamic>>> getThreadProgress(
      String downloadId) async {
    try {
      final resp = await _dio.get('/progress/$downloadId');
      final data = resp.data as Map<String, dynamic>;

      print(' Raw progress response: $data');

      final Map<int, Map<String, dynamic>> result = {};

      data.forEach((key, value) {
        final idx = int.tryParse(key);
        if (idx != null && value is Map<String, dynamic>) {
          result[idx] = Map<String, dynamic>.from(value);
          print(' Parsed thread $idx: $value');
        } else {
          print(' Invalid thread data: key=$key, value=$value');
        }
      });

      print(' Final thread count: ${result.length}');
      return result;
    } on DioException catch (e) {
      throw Exception('Failed to get thread progress: ${_formatError(e)}');
    }
  }

  /// Get download info - enhanced to get actual file size
  Future<Map<String, dynamic>> getDownloadInfo(String downloadId) async {
    try {
      // Try to get file size from thread progress first
      final threads = await getThreadProgress(downloadId);
      int? totalFileSize;

      if (threads.isNotEmpty) {
        // Calculate total file size from threads
        int totalBytes = 0;
        int downloadedBytes = 0;
        threads.forEach((key, value) {
          final total = (value['total'] as num?)?.toInt() ?? 0;
          final downloaded = (value['downloaded'] as num?)?.toInt() ?? 0;
          totalBytes += total;
          downloadedBytes += downloaded;

          print(' Thread $key: total=$total, downloaded=$downloaded');
        });

        print(' Thread analysis:');
        print('   Total bytes from all threads: $totalBytes');
        print('   Downloaded bytes from all threads: $downloadedBytes');
        print('   Thread count: ${threads.length}');

        // Check if threads have similar sizes
        if (threads.isNotEmpty) {
          final sizes = threads.values
              .map((v) => (v['total'] as num?)?.toInt() ?? 0)
              .toList();
          final minSize = sizes.reduce((a, b) => a < b ? a : b);
          final maxSize = sizes.reduce((a, b) => a > b ? a : b);
          final avgSize = sizes.reduce((a, b) => a + b) / sizes.length;

          print('   Min thread size: $minSize');
          print('   Max thread size: $maxSize');
          print('   Avg thread size: ${avgSize.toStringAsFixed(0)}');
          print(
              '   Size variation: ${((maxSize - minSize) / avgSize * 100).toStringAsFixed(1)}%');
        }

        // Backend returns total downloaded bytes, not file size
        // The totalBytes is actually the file size when download is complete
        if (totalBytes > 0) {
          totalFileSize = totalBytes;
          print('   Using total bytes as file size: $totalFileSize');
        }
      }

      return {
        'downloadId': downloadId,
        'filename': null, // Will be handled by filename from URL
        'fileSize': totalFileSize,
        'status': 'IN_PROGRESS',
        'threadCount': threads.length,
      };
    } catch (e) {
      throw Exception('Failed to get download info: $e');
    }
  }

  // Note: removed unsupported content/stream endpoints. Use /download/{id}/file instead.

  /// Download file bytes using the new API endpoint
  Future<Uint8List> downloadFileBytes(String downloadId) async {
    try {
      final resp = await _dio.get(
        '/download/$downloadId/file',
        options: Options(responseType: ResponseType.bytes),
      );

      if (resp.data is List<int>) {
        return Uint8List.fromList(resp.data);
      }
      throw Exception('Invalid response format');
    } on DioException catch (e) {
      throw Exception('Failed to download file bytes: ${_formatError(e)}');
    }
  }

  // /// Download file and auto-convert to base64 using new API
  // Future<String> downloadFileAsBase64(String downloadId) async {
  //   try {
  //     final bytes = await downloadFileBytes(downloadId);
  //     return base64Encode(bytes);
  //   } on DioException catch (e) {
  //     throw Exception('Failed to download file as base64: ${_formatError(e)}');
  //   }
  // }

  // /// Download file bytes and return both base64 and byte length using new API
  // Future<Map<String, dynamic>> downloadFileAsBase64WithSize(
  //     String downloadId) async {
  //   try {
  //     final bytes = await downloadFileBytes(downloadId);
  //     return {
  //       'base64': base64Encode(bytes),
  //       'size': bytes.length,
  //     };
  //   } on DioException catch (e) {
  //     throw Exception('Failed to download file: ${_formatError(e)}');
  //   }
  //}

  /// Download file to local path using new API
  // Future<String> downloadFileToLocal(String downloadId, String savePath) async {
  //   try {
  //     await _dio.download('/download/$downloadId/file', savePath);
  //     return savePath;
  //   } on DioException catch (e) {
  //     throw Exception('Failed to download file to local: ${_formatError(e)}');
  //   }
  // }

  /// Download file with progress callback using new API
  Future<String> downloadFileToLocalWithProgress(
    String downloadId,
    String savePath, {
    ProgressCallback? onProgress,
    CancelToken? cancelToken,
  }) async {
    try {
      await _dio.download(
        '/download/$downloadId/file',
        savePath,
        onReceiveProgress: onProgress,
        cancelToken: cancelToken,
        options: Options(
          receiveTimeout: const Duration(
              minutes: 5), // Allow longer timeout for large files
        ),
      );
      return savePath;
    } on DioException catch (e) {
      throw Exception('Failed to download file to local: ${_formatError(e)}');
    }
  }

  // ======================
  // Control Methods
  // ======================

  Future<bool> cancelDownload(String downloadId) async {
    try {
      final resp = await _dio.delete(
        '/download/$downloadId',
        options: Options(
          responseType: ResponseType.plain, // Expect plain text response
          validateStatus: (status) => status != null && status < 500,
        ),
      );
      return resp.statusCode == 200;
    } catch (e) {
      print(' Cancel failed: $e');
      return false;
    }
  }

  /// Pause a download
  Future<bool> pauseDownload(String downloadId, {String? jwt}) async {
    try {
      print('⏸Pausing download: $downloadId');
      final response = await _dio.post(
        '/download/$downloadId/pause',
        options: Options(headers: {
          if (jwt != null) 'Authorization': 'Bearer $jwt',
        }),
      );

      print('📡 Response status: ${response.statusCode}');
      print('📡 Response data: ${response.data}');

      return response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300;
    } on DioException catch (e) {
      print(' DioException pause: ${e.type} - ${e.message}');
      if (e.response != null) {
        print(
            'Response status: ${e.response?.statusCode}, data: ${e.response?.data}');
      } else {
        print('No response -> network/connectivity issue');
      }
      return false;
    } catch (e) {
      print(' Unknown error pause: $e');
      return false;
    }
  }

  /// Resume a download
  Future<bool> resumeDownload(String downloadId, {String? jwt}) async {
    try {
      print('▶️ Resuming download: $downloadId');
      final response = await _dio.post(
        '/download/$downloadId/resume',
        options: Options(headers: {
          if (jwt != null) 'Authorization': 'Bearer $jwt',
        }),
      );

      print('📡 Response status: ${response.statusCode}');
      print('📡 Response data: ${response.data}');

      return response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300;
    } on DioException catch (e) {
      print(' DioException resume: ${e.type} - ${e.message}');
      if (e.response != null) {
        print(
            ' Response status: ${e.response?.statusCode}, data: ${e.response?.data}');
      } else {
        print(' No response -> network/connectivity issue');
      }
      return false;
    } catch (e) {
      print(' Unknown error resume: $e');
      return false;
    }
  }

  // ======================
  // Watch Progress Stream - Simplified & Robust
  // ======================

  Stream<Map<String, dynamic>> watchProgress(
    String downloadId, {
    Duration interval = const Duration(seconds: 1),
  }) {
    final controller = StreamController<Map<String, dynamic>>();
    Timer? timer;
    int calls = 0;

    Future<void> tick() async {
      try {
        calls++;
        final overall = await getOverallProgress(downloadId);
        final threads = await getThreadProgress(downloadId);
        final percent = overall['percent'] as double;

        controller.add({
          'overall': overall,
          'threads': threads,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
        });

        // Check server status every 5 calls or when near completion
        if (percent >= 99.0 || calls % 5 == 0) {
          try {
            final info = await getDownloadInfo(downloadId);
            final status = info['status']?.toString().toUpperCase() ?? '';

            // Terminal statuses from backend
            if (['SUCCESS', 'FAILED', 'CANCELED', 'COMPLETED', 'COMPLETED']
                .contains(status)) {
              controller.add({
                'overall': overall,
                'threads': threads,
                'status': status,
                'info': info,
              });
              await controller.close();
              timer?.cancel();
              return;
            }
          } catch (e) {
            // Ignore status check errors, continue polling
          }
        }

        // Fallback stop condition
        if (percent >= 100.0) {
          controller.add({
            'overall': overall,
            'threads': threads,
            'status': 'COMPLETED',
          });
          await controller.close();
          timer?.cancel();
        }
      } catch (e, st) {
        if (!controller.isClosed) {
          controller.addError(e, st);
        }
      }
    }

    // Start immediately, then periodic
    tick();
    timer = Timer.periodic(interval, (_) => tick());

    controller.onCancel = () => timer?.cancel();
    return controller.stream;
  }

  // ======================
  // Helper Methods
  // ======================

  String _formatError(DioException e) {
    if (e.response != null) {
      final status = e.response?.statusCode;
      final body = e.response?.data;
      return 'HTTP $status: ${body is String ? body : jsonEncode(body)}';
    }
    return e.message ?? e.toString();
  }

  /// Get download history from backend using DownloadItem model
  Future<List<DownloadItem>> getDownloadHistory({int userId = 1}) async {
    try {
      // Call /history with userId parameter as suggested by backend
      final response = await _dio.get('/history', queryParameters: {
        'userId': userId,
      });

      if (response.statusCode == 200) {
        final List<dynamic> data = response.data;
        print('Backend returned ${data.length} items for userId=$userId');

        // Convert to DownloadItem objects
        final List<DownloadItem> downloadItems = data
            .map((item) => DownloadItem.fromJson(item as Map<String, dynamic>))
            .toList();

        return downloadItems;
      } else {
        throw Exception(
            'Failed to get download history: ${response.statusCode}');
      }
    } on DioException catch (e) {
      throw Exception('Failed to get download history: ${_formatError(e)}');
    }
  }

  Future<List<DownloadItem>> getDownloadHistoryUsingSavedUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedId = prefs.getInt('user_id');
      final uid = savedId ?? 1;
      return await getDownloadHistory(userId: uid);
    } on DioException catch (e) {
      throw Exception('Failed to get download history: ${_formatError(e)}');
    }
  }

  void dispose() {
    _dio.close();
  }

  /// Delete a history item by uuid; optionally pass userId (dev mode)
  Future<bool> deleteHistoryItem({required String uuid, int? userId}) async {
    try {
      final response = await _dio.delete(
        '/history/$uuid',
        queryParameters: {
          if (userId != null) 'userId': userId,
        },
        options: Options(validateStatus: (s) => s != null && s < 500),
      );

      if (response.statusCode == 200) {
        // Response may be {success: true, message: 'Deleted'}
        if (response.data is Map<String, dynamic>) {
          final map = response.data as Map<String, dynamic>;
          final success = map['success'] == true;
          return success;
        }
        return true;
      }
      return false;
    } on DioException catch (e) {
      print(' Failed to delete history: ${_formatError(e)}');
      return false;
    }
  }
}
