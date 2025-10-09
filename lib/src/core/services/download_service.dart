import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DownloadService {
  static const String defaultBaseUrl = 'http://10.0.2.2:8080/api';

  final Dio _dio;

  DownloadService({Dio? dio, String? baseUrl})
      : _dio = dio ?? _createDio(baseUrl ?? defaultBaseUrl) {
    _setupInterceptors();
  }

  static Dio _createDio(String baseUrl) {
    return Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 30),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ));
  }

  void _setupInterceptors() {
    // Auth interceptor
    _dio.interceptors.add(InterceptorsWrapper(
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
    ));

    // Logging interceptor
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        print('🚀 ${options.method} ${options.uri}');
        if (options.queryParameters.isNotEmpty) {
          print('📋 Query: ${options.queryParameters}');
        }
        handler.next(options);
      },
      onResponse: (response, handler) {
        print('✅ ${response.statusCode} ${response.requestOptions.uri}');
        handler.next(response);
      },
      onError: (error, handler) {
        print('❌ ${error.response?.statusCode} ${error.requestOptions.uri}');
        print('Error: ${error.message}');
        handler.next(error);
      },
    ));

    // Simple retry for timeout
    _dio.interceptors.add(InterceptorsWrapper(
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
    ));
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
          'threads': threads,
          if (saveDir != null) 'saveDir': saveDir,
        },
        options: Options(
          responseType: ResponseType
              .plain, // backend often returns plain text or simple JSON
          validateStatus: (s) => s != null && s < 500,
        ),
      );

      // Support plain string, JSON string, array, or object
      String raw = resp.data?.toString() ?? '';
      String? downloadId = _extractDownloadId(raw);
      String filePath = '';

      // If server actually returned JSON object but we read as plain, try decode
      if ((downloadId == null || downloadId.isEmpty) && raw.startsWith('{')) {
        try {
          final map = jsonDecode(raw) as Map<String, dynamic>;
          downloadId = map['downloadId']?.toString() ?? map['id']?.toString();
          filePath = map['filePath']?.toString() ?? '';
        } catch (_) {}
      }

      if (downloadId == null || downloadId.isEmpty) {
        throw Exception('downloadId missing from response');
      }

      return {'downloadId': downloadId, 'filePath': filePath};
    } on DioException catch (e) {
      throw Exception('Failed to start download: ${_formatError(e)}');
    }
  }

  // Extract downloadId from various plain-text shapes: uuid, "uuid", ["uuid"], [uuid]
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

  /// Get overall progress - simplified
  Future<Map<String, dynamic>> getOverallProgress(String downloadId) async {
    try {
      final resp = await _dio.get('/progress/overall/$downloadId');
      final data = resp.data as Map<String, dynamic>;

      return {
        'percent': _parseDouble(data['overallPercent']),
        'speed': data['overallSpeed']?.toString() ?? '',
        'eta': data['eta']?.toString() ?? '',
      };
    } on DioException catch (e) {
      // Handle 403 Forbidden - try without auth header
      if (e.response?.statusCode == 403) {
        print('⚠️ 403 Forbidden - trying without auth header');
        return await _getProgressWithoutAuth(downloadId);
      }
      throw Exception('Failed to get progress: ${_formatError(e)}');
    }
  }

  /// Get thread progress - simplified
  Future<Map<int, Map<String, dynamic>>> getThreadProgress(
      String downloadId) async {
    try {
      final resp = await _dio.get('/progress/$downloadId');
      final data = resp.data as Map<String, dynamic>;
      final Map<int, Map<String, dynamic>> result = {};

      data.forEach((key, value) {
        final idx = int.tryParse(key);
        if (idx != null && value is Map<String, dynamic>) {
          result[idx] = Map<String, dynamic>.from(value);
        }
      });

      return result;
    } on DioException catch (e) {
      throw Exception('Failed to get thread progress: ${_formatError(e)}');
    }
  }

  /// Get download info from backend (conforms to /download-info/{id})
  Future<Map<String, dynamic>> getDownloadInfo(String downloadId) async {
    try {
      final resp = await _dio.get('/download-info/$downloadId');
      return resp.data as Map<String, dynamic>;
    } on DioException catch (e) {
      // Handle 403 Forbidden - try without auth header
      if (e.response?.statusCode == 403) {
        print('⚠️ 403 Forbidden on download info - trying without auth header');
        return await _getDownloadInfoWithoutAuth(downloadId);
      }
      throw Exception('Failed to get download info: ${_formatError(e)}');
    }
  }

  // Note: removed unsupported content/stream endpoints. Use /download-file/{filename} instead.

//Download file and auto-convert to base64
  Future<String> downloadFileAsBase64(String filename) async {
    try {
      final resp = await _dio.get(
        '/download-file/$filename',
        options: Options(responseType: ResponseType.bytes),
      );

      if (resp.data is List<int>) {
        final bytes = Uint8List.fromList(resp.data);
        return base64Encode(bytes);
      }
      throw Exception('Invalid response format');
    } on DioException catch (e) {
      throw Exception('Failed to download file as base64: ${_formatError(e)}');
    }
  }

  /// Download file bytes and return both base64 and byte length
  Future<Map<String, dynamic>> downloadFileAsBase64WithSize(
      String filename) async {
    try {
      final resp = await _dio.get(
        '/download-file/$filename',
        options: Options(responseType: ResponseType.bytes),
      );

      if (resp.data is List<int>) {
        final bytes = Uint8List.fromList(resp.data);
        return {
          'base64': base64Encode(bytes),
          'size': bytes.length,
        };
      }
      throw Exception('Invalid response format');
    } on DioException catch (e) {
      throw Exception('Failed to download file: ${_formatError(e)}');
    }
  }

  /// Download raw file bytes (for large files saving to disk)
  Future<Uint8List> downloadFileRaw(String filename) async {
    try {
      final resp = await _dio.get(
        '/download-file/$filename',
        options: Options(responseType: ResponseType.bytes),
      );
      if (resp.data is List<int>) {
        return Uint8List.fromList(resp.data);
      }
      throw Exception('Invalid response format');
    } on DioException catch (e) {
      throw Exception('Failed to download raw file: ${_formatError(e)}');
    }
  }

  /// Download file to local path
  Future<String> downloadFileToLocal(String filename, String savePath) async {
    try {
      await _dio.download('/download-file/$filename', savePath);
      return savePath;
    } on DioException catch (e) {
      throw Exception('Failed to download file to local: ${_formatError(e)}');
    }
  }

  /// Single-pass: backend streams content directly from source to client.
  /// - Disables receive timeout for long-running streams
  /// - Forces identity encoding to avoid proxy/gzip buffering
  /// - Exposes onProgress and cancelToken for UI updates and cancellation
  Future<void> streamDownloadToLocal({
    required String url,
    required int threads,
    required String savePath,
    ProgressCallback? onProgress,
    CancelToken? cancelToken,
  }) async {
    try {
      await _dio.download(
        '/stream-download',
        savePath,
        queryParameters: {
          'url': url,
          'threads': threads,
        },
        onReceiveProgress: onProgress,
        options: Options(
          receiveTimeout: Duration.zero, // no timeout while streaming
          followRedirects: true,
          validateStatus: (s) => s != null && s < 500,
          headers: {
            'Accept-Encoding': 'identity', // avoid gzip buffering
          },
        ),
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw Exception('Failed to stream download to local: ${_formatError(e)}');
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
      print('❌ Cancel failed: $e');
      return false;
    }
  }

  Future<bool> pauseDownload(String downloadId) async {
    try {
      final resp = await _dio.post('/download/$downloadId/pause');
      return resp.statusCode == 200;
    } catch (e) {
      print('❌ Pause failed: $e');
      return false;
    }
  }

  Future<bool> resumeDownload(String downloadId) async {
    try {
      final resp = await _dio.post('/download/$downloadId/resume');
      return resp.statusCode == 200;
    } catch (e) {
      print('❌ Resume failed: $e');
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

  /// Get progress without auth header (for 403 fallback)
  Future<Map<String, dynamic>> _getProgressWithoutAuth(
      String downloadId) async {
    try {
      // Create a new Dio instance without auth interceptor
      final dioNoAuth = Dio(BaseOptions(
        baseUrl: _dio.options.baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ));

      final resp = await dioNoAuth.get('/progress/overall/$downloadId');
      final data = resp.data as Map<String, dynamic>;

      return {
        'percent': _parseDouble(data['overallPercent']),
        'speed': data['overallSpeed']?.toString() ?? '',
        'eta': data['eta']?.toString() ?? '',
      };
    } catch (e) {
      // If still fails, try detailed progress without auth
      return await _getDetailedProgressWithoutAuth(downloadId);
    }
  }

  /// Get download info without auth header (for 403 fallback)
  Future<Map<String, dynamic>> _getDownloadInfoWithoutAuth(
      String downloadId) async {
    try {
      // Create a new Dio instance without auth interceptor
      final dioNoAuth = Dio(BaseOptions(
        baseUrl: _dio.options.baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ));

      final resp = await dioNoAuth.get('/download-info/$downloadId');
      return resp.data as Map<String, dynamic>;
    } catch (e) {
      print('❌ Failed to get download info without auth: $e');
      rethrow;
    }
  }

  /// Get detailed progress without auth header
  Future<Map<String, dynamic>> _getDetailedProgressWithoutAuth(
      String downloadId) async {
    try {
      final dioNoAuth = Dio(BaseOptions(
        baseUrl: _dio.options.baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ));

      final resp = await dioNoAuth.get('/progress/$downloadId');
      final data = resp.data as Map<String, dynamic>;

      double minPercent = 100.0;
      bool hasProgress = false;
      int totalBytes = 0;
      int downloadedBytes = 0;

      print('🔍 Parsing progress data: $data');

      data.forEach((key, value) {
        if (value is Map<String, dynamic>) {
          print('📊 Thread $key: $value');

          // Parse JSON format: {downloaded: 8858, total: 8858, percent: 100.0, speedText: "22.88 KB/s"}
          final downloaded = (value['downloaded'] as num?)?.toInt() ?? 0;
          final total = (value['total'] as num?)?.toInt() ?? 0;
          final percent = (value['percent'] as num?)?.toDouble() ?? 0.0;
          final speedText = value['speedText']?.toString() ?? '';

          downloadedBytes += downloaded;
          totalBytes += total;

          if (percent < minPercent) minPercent = percent;
          hasProgress = true;

          print(
              '✅ Thread $key: $downloaded/$total bytes ($percent%) - $speedText');
        }
      });

      final overallPercent =
          totalBytes > 0 ? (downloadedBytes / totalBytes * 100) : minPercent;

      print(
          '🎯 Overall: $downloadedBytes/$totalBytes bytes (${overallPercent.toStringAsFixed(1)}%)');

      return {
        'percent': hasProgress ? overallPercent : 0.0,
        'speed': '',
        'eta': '',
      };
    } catch (e) {
      return {'percent': 0.0, 'speed': '', 'eta': ''};
    }
  }

  double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  String _formatError(DioException e) {
    if (e.response != null) {
      final status = e.response?.statusCode;
      final body = e.response?.data;
      return 'HTTP $status: ${body is String ? body : jsonEncode(body)}';
    }
    return e.message ?? e.toString();
  }

  void dispose() {
    _dio.close();
  }
}
