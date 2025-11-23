# GIẢI THÍCH CHI TIẾT DOWNLOAD SERVICE

## 📋 Tổng quan

`DownloadService` là class chịu trách nhiệm giao tiếp với backend API để quản lý quá trình tải xuống file. Service này sử dụng **Dio** làm HTTP client và hỗ trợ đa luồng tải xuống.

---

## 🏗️ CẤU TRÚC VÀ KHỞI TẠO

### 1. Khởi tạo Service

```dart
class DownloadService {
  static const String defaultBaseUrl = 'http://10.0.2.2:8080/api';
  final Dio _dio;

  DownloadService({Dio? dio, String? baseUrl})
      : _dio = dio ?? _createDio(baseUrl ?? defaultBaseUrl) {
    _setupInterceptors();
  }
}
```

**Giải thích:**
- `defaultBaseUrl`: URL mặc định của backend API
  - `10.0.2.2` là địa chỉ localhost khi chạy Android Emulator
  - Port `8080` là port của backend server
- `_dio`: Instance của Dio HTTP client
- Constructor cho phép inject Dio instance hoặc tạo mới
- Sau khi khởi tạo, tự động setup interceptors

### 2. Tạo Dio Instance

```dart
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
```

**Giải thích:**
- `baseUrl`: Base URL cho tất cả requests
- `connectTimeout`: Thời gian chờ kết nối (5 giây)
- `receiveTimeout`: Thời gian chờ nhận response (10 giây)
- Headers mặc định: JSON content type

---

## 🔧 INTERCEPTORS (Bộ lọc yêu cầu)

### 1. Auth Interceptor - Tự động thêm token

```dart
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
```

**Cách hoạt động:**
1. Trước mỗi request, interceptor này được gọi
2. Lấy token từ SharedPreferences
3. Nếu có token, thêm vào header `Authorization: Bearer {token}`
4. Nếu không có token, request vẫn được gửi (cho phép public endpoints)

**Ví dụ request sau khi qua interceptor:**
```
GET /api/download?userId=1&url=...
Headers:
  Authorization: Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
  Content-Type: application/json
```

### 2. Logging Interceptor - Ghi log requests/responses

```dart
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
```

**Cách hoạt động:**
- **onRequest**: Log method, URI và query parameters
- **onResponse**: Log status code và URI
- **onError**: Log lỗi với status code và message

**Ví dụ output:**
```
 GET http://10.0.2.2:8080/api/download?userId=1&url=...
Query: {userId: 1, url: https://example.com/file.zip}
 200 http://10.0.2.2:8080/api/download?userId=1&url=...
```

### 3. Retry Interceptor - Tự động retry khi timeout

```dart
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

bool _shouldRetry(DioException error) {
  return error.type == DioExceptionType.connectionTimeout ||
      error.type == DioExceptionType.receiveTimeout ||
      error.type == DioExceptionType.sendTimeout;
}
```

**Cách hoạt động:**
- Khi có lỗi timeout (connection, receive, send)
- Tự động retry request một lần
- Nếu retry thành công, trả về response
- Nếu retry thất bại, trả về lỗi ban đầu

---

## 🚀 CÁC API METHODS CHÍNH

### 1. startDownload() - Bắt đầu tải xuống

```dart
Future<Map<String, String>> startDownload({
  required int userId,
  required String url,
  String? filename,
  int threads = 4,
  String? saveDir,
}) async
```

#### **Cách gọi API:**

```dart
// Request
GET /api/download?userId=1&url=https://example.com/file.zip&filename=myfile.zip&threads=16

// Response (JSON)
{
  "downloadId": "550e8400-e29b-41d4-a716-446655440000",
  "filePath": "/downloads/550e8400-e29b-41d4-a716-446655440000"
}
```

#### **Flow xử lý:**

1. **Gửi request:**
```dart
final resp = await _dio.get(
  '/download',
  queryParameters: {
    'userId': userId,           // Bắt buộc
    'url': url,                 // Bắt buộc
    if (filename != null) 'filename': filename,  // Tùy chọn
    if(threads !=0) 'threads': threads,          // Chỉ gửi nếu != 0
    if (saveDir != null) 'saveDir': saveDir,     // Tùy chọn
  },
  options: Options(
    responseType: ResponseType.json,
    validateStatus: (s) => s != null && s < 500,  // Chấp nhận status < 500
  ),
);
```

**Lưu ý quan trọng:**
- `if(threads !=0) 'threads': threads` - Chỉ gửi `threads` nếu khác 0
- Nếu `threads = 0` hoặc không gửi, backend sẽ dùng giá trị mặc định (single thread)

2. **Xử lý response:**

```dart
// Response có thể là:
// 1. JSON object: {"downloadId": "...", "filePath": "..."}
// 2. Plain string: "550e8400-e29b-41d4-a716-446655440000"
// 3. JSON string: "{\"downloadId\":\"...\"}"

if (resp.data is Map<String, dynamic>) {
  // Trường hợp 1: JSON object trực tiếp
  final map = resp.data as Map<String, dynamic>;
  downloadId = map['downloadId']?.toString() ?? map['id']?.toString();
  filePath = map['filePath']?.toString() ?? '';
} else {
  // Trường hợp 2 & 3: Plain string hoặc JSON string
  String raw = resp.data?.toString() ?? '';
  downloadId = _extractDownloadId(raw);  // Parse từ string
  
  // Nếu là JSON string, decode
  if ((downloadId == null || downloadId.isEmpty) && raw.startsWith('{')) {
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      downloadId = map['downloadId']?.toString() ?? map['id']?.toString();
      filePath = map['filePath']?.toString() ?? '';
    } catch (_) {}
  }
}
```

3. **Extract Download ID từ string:**

```dart
String? _extractDownloadId(String raw) {
  final s = raw.trim();
  if (s.isEmpty) return null;
  
  String t = s;
  // Loại bỏ quotes: "uuid" -> uuid
  if ((t.startsWith('"') && t.endsWith('"')) ||
      (t.startsWith("'") && t.endsWith("'"))) {
    t = t.substring(1, t.length - 1).trim();
  }
  
  // Xử lý array: ["uuid"] -> uuid
  if (t.startsWith('[') && t.endsWith(']')) {
    final inner = t.substring(1, t.length - 1).trim();
    return _extractDownloadId(inner);  // Đệ quy
  }
  
  // Kiểm tra UUID pattern (có dấu gạch ngang và độ dài ~36)
  if (t.contains('-') && t.length >= 8) return t;
  return null;
}
```

**Ví dụ các format được hỗ trợ:**
- `"550e8400-e29b-41d4-a716-446655440000"` ✅
- `550e8400-e29b-41d4-a716-446655440000` ✅
- `["550e8400-e29b-41d4-a716-446655440000"]` ✅
- `[550e8400-e29b-41d4-a716-446655440000]` ✅

4. **Return kết quả:**

```dart
return {'downloadId': downloadId, 'filePath': filePath};
```

#### **Ví dụ sử dụng:**

```dart
final service = DownloadService();
final result = await service.startDownload(
  userId: 1,
  url: 'https://example.com/video.mp4',
  filename: 'my_video.mp4',
  threads: 16,  // 16 luồng
);

print('Download ID: ${result['downloadId']}');
// Output: Download ID: 550e8400-e29b-41d4-a716-446655440000
```

---

### 2. getThreadProgress() - Lấy tiến trình từng thread

```dart
Future<Map<int, Map<String, dynamic>>> getThreadProgress(String downloadId) async
```

#### **Cách gọi API:**

```dart
// Request
GET /api/progress/{downloadId}

// Response (JSON)
{
  "0": {
    "percent": 45.5,
    "speedBps": 1024000,
    "downloaded": 10485760,
    "total": 23068672
  },
  "1": {
    "percent": 50.2,
    "speedBps": 1100000,
    "downloaded": 11534336,
    "total": 23068672
  },
  ...
}
```

#### **Flow xử lý:**

```dart
final resp = await _dio.get('/progress/$downloadId');
final data = resp.data as Map<String, dynamic>;

final Map<int, Map<String, dynamic>> result = {};

data.forEach((key, value) {
  final idx = int.tryParse(key);  // "0" -> 0, "1" -> 1
  if (idx != null && value is Map<String, dynamic>) {
    result[idx] = Map<String, dynamic>.from(value);
  }
});

return result;  // {0: {...}, 1: {...}, ...}
```

**Kết quả:**
```dart
{
  0: {
    'percent': 45.5,
    'speedBps': 1024000.0,
    'downloaded': 10485760,
    'total': 23068672
  },
  1: {
    'percent': 50.2,
    'speedBps': 1100000.0,
    'downloaded': 11534336,
    'total': 23068672
  }
}
```

---

### 3. getOverallProgress() - Tính tiến trình tổng thể

```dart
Future<Map<String, dynamic>> getOverallProgress(String downloadId) async
```

#### **Cách tính toán:**

1. **Lấy progress từ tất cả threads:**
```dart
final threads = await getThreadProgress(downloadId);
```

2. **Tính tổng:**
```dart
double totalPercent = 0.0;
double totalSpeedBps = 0.0;
int totalBytes = 0;
int downloadedBytes = 0;

threads.forEach((key, value) {
  final percent = (value['percent'] as num?)?.toDouble() ?? 0.0;
  final speedBps = (value['speedBps'] as num?)?.toDouble() ?? 0.0;
  final downloaded = (value['downloaded'] as num?)?.toInt() ?? 0;
  final total = (value['total'] as num?)?.toInt() ?? 0;

  totalPercent += percent;
  totalSpeedBps += speedBps;
  downloadedBytes += downloaded;
  totalBytes += total;
});
```

3. **Tính phần trăm tổng thể:**
```dart
// Cách 1: Trung bình phần trăm của các thread
final avgPercent = threads.isNotEmpty ? totalPercent / threads.length : 0.0;

// Cách 2: Dựa trên tổng bytes (chính xác hơn)
final overallPercent = totalBytes > 0 
    ? (downloadedBytes / totalBytes * 100) 
    : avgPercent;
```

4. **Format tốc độ:**
```dart
String speedText = '';
if (totalSpeedBps > 0) {
  if (totalSpeedBps >= 1024 * 1024) {
    speedText = '${(totalSpeedBps / (1024 * 1024)).toStringAsFixed(1)} MB/s';
  } else if (totalSpeedBps >= 1024) {
    speedText = '${(totalSpeedBps / 1024).toStringAsFixed(1)} KB/s';
  } else {
    speedText = '${totalSpeedBps.toStringAsFixed(0)} B/s';
  }
}
```

5. **Return:**
```dart
return {
  'percent': overallPercent,  // 0.0 - 100.0
  'speed': speedText,         // "2.5 MB/s"
  'eta': '',                  // Có thể tính sau
};
```

**Ví dụ:**
- Thread 0: 45.5%, 1 MB/s
- Thread 1: 50.2%, 1.1 MB/s
- **Tổng thể:** 47.85%, 2.1 MB/s

---

### 4. watchProgress() - Theo dõi tiến trình real-time

```dart
Stream<Map<String, dynamic>> watchProgress(
  String downloadId, {
  Duration interval = const Duration(seconds: 1),
})
```

#### **Cách hoạt động:**

1. **Tạo Stream Controller:**
```dart
final controller = StreamController<Map<String, dynamic>>();
Timer? timer;
int calls = 0;
```

2. **Hàm tick() - Lấy progress mỗi giây:**
```dart
Future<void> tick() async {
  try {
    calls++;
    
    // Lấy progress tổng thể và từng thread
    final overall = await getOverallProgress(downloadId);
    final threads = await getThreadProgress(downloadId);
    final percent = overall['percent'] as double;

    // Emit data vào stream
    controller.add({
      'overall': overall,
      'threads': threads,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    });

    // Kiểm tra status mỗi 5 lần hoặc khi gần hoàn thành
    if (percent >= 99.0 || calls % 5 == 0) {
      try {
        final info = await getDownloadInfo(downloadId);
        final status = info['status']?.toString().toUpperCase() ?? '';

        // Nếu đã hoàn thành hoặc thất bại, đóng stream
        if (['SUCCESS', 'FAILED', 'CANCELED', 'COMPLETED'].contains(status)) {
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
        // Bỏ qua lỗi, tiếp tục polling
      }
    }

    // Fallback: Nếu percent >= 100%, đóng stream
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
```

3. **Bắt đầu polling:**
```dart
// Gọi ngay lập tức
tick();

// Sau đó gọi định kỳ mỗi 1 giây
timer = Timer.periodic(interval, (_) => tick());

// Khi stream bị cancel, hủy timer
controller.onCancel = () => timer?.cancel();

return controller.stream;
```

#### **Ví dụ sử dụng:**

```dart
final stream = service.watchProgress('550e8400-...');

stream.listen(
  (data) {
    final overall = data['overall'];
    final percent = overall['percent'];
    final speed = overall['speed'];
    
    print('Progress: $percent%, Speed: $speed');
    
    // Update UI
    setState(() {
      progress = percent;
      speedText = speed;
    });
  },
  onError: (error) {
    print('Error: $error');
  },
  onDone: () {
    print('Download completed!');
  },
);
```

**Output mỗi giây:**
```
Progress: 10.5%, Speed: 1.2 MB/s
Progress: 25.3%, Speed: 2.1 MB/s
Progress: 45.8%, Speed: 2.5 MB/s
...
Progress: 100.0%, Speed: 0.0 MB/s
Download completed!
```

---

### 5. downloadFileToLocalWithProgress() - Tải file về thiết bị

```dart
Future<String> downloadFileToLocalWithProgress(
  String downloadId,
  String savePath, {
  ProgressCallback? onProgress,
  CancelToken? cancelToken,
}) async
```

#### **Cách gọi API:**

```dart
// Request
GET /api/download/{downloadId}/file

// Response
Binary file data (bytes)
```

#### **Flow xử lý:**

```dart
await _dio.download(
  '/download/$downloadId/file',  // Endpoint
  savePath,                        // Đường dẫn lưu file
  onReceiveProgress: onProgress,   // Callback khi có progress
  cancelToken: cancelToken,        // Token để hủy
  options: Options(
    receiveTimeout: const Duration(minutes: 5),  // Timeout 5 phút
  ),
);

return savePath;
```

#### **Ví dụ sử dụng:**

```dart
final service = DownloadService();
final downloadId = '550e8400-...';
final savePath = '/storage/emulated/0/Download/myfile.zip';

await service.downloadFileToLocalWithProgress(
  downloadId,
  savePath,
  onProgress: (received, total) {
    if (total != -1) {
      final percent = (received / total * 100);
      print('Downloading: ${percent.toStringAsFixed(1)}%');
      print('${(received / 1024 / 1024).toStringAsFixed(2)} MB / ${(total / 1024 / 1024).toStringAsFixed(2)} MB');
    }
  },
);

print('File saved to: $savePath');
```

**Output:**
```
Downloading: 0.0%
0.00 MB / 50.00 MB
Downloading: 10.5%
5.25 MB / 50.00 MB
Downloading: 50.0%
25.00 MB / 50.00 MB
...
Downloading: 100.0%
50.00 MB / 50.00 MB
File saved to: /storage/emulated/0/Download/myfile.zip
```

---

## 🎮 CONTROL METHODS (Điều khiển tải xuống)

### 1. pauseDownload() - Tạm dừng

```dart
Future<bool> pauseDownload(String downloadId, {String? jwt}) async {
  final response = await _dio.post(
    '/download/$downloadId/pause',
    options: Options(headers: {
      if (jwt != null) 'Authorization': 'Bearer $jwt',
    }),
  );
  
  return response.statusCode != null &&
      response.statusCode! >= 200 &&
      response.statusCode! < 300;
}
```

**API Call:**
```
POST /api/download/{downloadId}/pause
Headers:
  Authorization: Bearer {token}  (nếu có)
```

**Response:**
- Status 200-299: Thành công
- Status khác: Thất bại

---

### 2. resumeDownload() - Tiếp tục

```dart
Future<bool> resumeDownload(String downloadId, {String? jwt}) async {
  final response = await _dio.post(
    '/download/$downloadId/resume',
    options: Options(headers: {
      if (jwt != null) 'Authorization': 'Bearer $jwt',
    }),
  );
  
  return response.statusCode != null &&
      response.statusCode! >= 200 &&
      response.statusCode! < 300;
}
```

**API Call:**
```
POST /api/download/{downloadId}/resume
```

---

### 3. cancelDownload() - Hủy

```dart
Future<bool> cancelDownload(String downloadId) async {
  final resp = await _dio.delete(
    '/download/$downloadId',
    options: Options(
      responseType: ResponseType.plain,
      validateStatus: (status) => status != null && status < 500,
    ),
  );
  return resp.statusCode == 200;
}
```

**API Call:**
```
DELETE /api/download/{downloadId}
```

---

## 📊 QUY TRÌNH TẢI XUỐNG HOÀN CHỈNH

### **Flow tổng thể:**

```
1. User nhập URL và chọn số threads
   ↓
2. Gọi startDownload()
   GET /api/download?userId=1&url=...&threads=16
   ↓
3. Nhận downloadId từ response
   ↓
4. Bắt đầu watchProgress() - Polling mỗi giây
   GET /api/progress/{downloadId} (mỗi 1 giây)
   ↓
5. Hiển thị progress real-time trên UI
   - Percent: 45.5%
   - Speed: 2.5 MB/s
   - ETA: 00:02:30
   ↓
6. Khi progress >= 100% hoặc status = COMPLETED
   ↓
7. Gọi downloadFileToLocalWithProgress()
   GET /api/download/{downloadId}/file
   ↓
8. Lưu file về thiết bị
   ↓
9. Hoàn thành!
```

### **Ví dụ code đầy đủ:**

```dart
// 1. Khởi tạo service
final service = DownloadService();

// 2. Bắt đầu tải xuống
final result = await service.startDownload(
  userId: 1,
  url: 'https://example.com/largefile.zip',
  filename: 'largefile.zip',
  threads: 16,  // 16 luồng
);

final downloadId = result['downloadId']!;
print('Download started: $downloadId');

// 3. Theo dõi progress
final progressStream = service.watchProgress(downloadId);

progressStream.listen(
  (data) {
    final overall = data['overall'];
    final percent = overall['percent'] as double;
    final speed = overall['speed'] as String;
    
    print('Progress: ${percent.toStringAsFixed(1)}% - $speed');
    
    // Update UI
    updateProgressBar(percent);
    updateSpeedLabel(speed);
    
    // 4. Khi hoàn thành, tải file về
    if (percent >= 100.0 || data['status'] == 'COMPLETED') {
      _downloadFileToDevice(service, downloadId);
    }
  },
  onError: (error) {
    print('Error: $error');
    showErrorDialog(error);
  },
);

// 5. Hàm tải file về thiết bị
Future<void> _downloadFileToDevice(
  DownloadService service,
  String downloadId,
) async {
  try {
    final dir = await getApplicationDocumentsDirectory();
    final savePath = '${dir.path}/downloads/largefile.zip';
    
    await service.downloadFileToLocalWithProgress(
      downloadId,
      savePath,
      onProgress: (received, total) {
        if (total != -1) {
          final percent = (received / total * 100);
          print('Downloading file: ${percent.toStringAsFixed(1)}%');
        }
      },
    );
    
    print('File saved to: $savePath');
    showSuccessMessage('Download completed!');
  } catch (e) {
    print('Error downloading file: $e');
    showErrorDialog(e);
  }
}
```

---

## 🔍 CÁC API ENDPOINTS TỔNG HỢP

| Method | Endpoint | Mô tả | Parameters |
|--------|----------|-------|------------|
| **GET** | `/download` | Bắt đầu tải xuống | `userId`, `url`, `filename?`, `threads?`, `saveDir?` |
| **GET** | `/progress/{downloadId}` | Lấy tiến trình từng thread | `downloadId` (path) |
| **GET** | `/download/{downloadId}/file` | Tải file về | `downloadId` (path) |
| **POST** | `/download/{downloadId}/pause` | Tạm dừng | `downloadId` (path), `jwt?` (header) |
| **POST** | `/download/{downloadId}/resume` | Tiếp tục | `downloadId` (path), `jwt?` (header) |
| **DELETE** | `/download/{downloadId}` | Hủy tải xuống | `downloadId` (path) |
| **GET** | `/history` | Lấy lịch sử | `userId` (query) |
| **DELETE** | `/history/{uuid}` | Xóa lịch sử | `uuid` (path), `userId?` (query) |

---

## 💡 LƯU Ý QUAN TRỌNG

### 1. Threads Parameter

```dart
if(threads !=0) 'threads': threads,
```

- **Nếu `threads = 0`**: Không gửi parameter này → Backend dùng single thread
- **Nếu `threads > 0`**: Gửi parameter → Backend dùng multi-thread
- **Nếu không gửi threads**: Backend dùng giá trị mặc định (thường là 1 hoặc 4)

### 2. Error Handling

Tất cả methods đều có try-catch và throw Exception với message rõ ràng:

```dart
try {
  // API call
} on DioException catch (e) {
  throw Exception('Failed to start download: ${_formatError(e)}');
}
```

### 3. Timeout

- **Connect timeout**: 5 giây
- **Receive timeout**: 10 giây (thông thường)
- **Download timeout**: 5 phút (cho file lớn)

### 4. Authentication

- Token được tự động thêm vào header qua Auth Interceptor
- Nếu không có token, request vẫn được gửi (cho public endpoints)

---

## 📝 KẾT LUẬN

`DownloadService` là một service hoàn chỉnh để quản lý tải xuống với các tính năng:

✅ **Multi-threading download** - Hỗ trợ đa luồng  
✅ **Real-time progress** - Theo dõi tiến trình real-time  
✅ **Pause/Resume/Cancel** - Điều khiển tải xuống  
✅ **Auto retry** - Tự động retry khi timeout  
✅ **Error handling** - Xử lý lỗi tốt  
✅ **Logging** - Ghi log đầy đủ  
✅ **Authentication** - Tự động thêm token  

Service này được thiết kế để dễ sử dụng và mở rộng, phù hợp với Clean Architecture pattern.





















