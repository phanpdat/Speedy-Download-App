import 'package:flutter/material.dart';
import '../../domain/models/scheduled_download_models.dart';
// Giả định các file này đã được cung cấp và hoạt động
import 'date_time_picker_dialog.dart';

class ScheduledDownloadDialog extends StatefulWidget {
  final Function(ScheduledDownloadRequest) onConfirm;

  const ScheduledDownloadDialog({
    super.key,
    required this.onConfirm,
  });

  @override
  State<ScheduledDownloadDialog> createState() =>
      _ScheduledDownloadDialogState();
}

class _ScheduledDownloadDialogState extends State<ScheduledDownloadDialog> {
  final _formKey = GlobalKey<FormState>();
  final _urlController = TextEditingController(
      text:
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4');
  final _fileNameController = TextEditingController(text: "gtv-videos-bucket");

  // Logic Threads mới
  int _threads = 1; // Giá trị threads hiện tại (dùng cho Slider hoặc Single)
  bool _enableThreads = false; // Tắt mặc định (Single thread)
  final int _initialThreadsValue = 1; // Giá trị mặc định khi bật

  DateTime _scheduledTime = DateTime.now().add(const Duration(hours: 1));
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Khởi tạo _threads mặc định là 1 khi _enableThreads là false.
    // Nếu bạn muốn mặc định bật, hãy đặt _enableThreads = true và _threads = _initialThreadsValue
  }

  @override
  void dispose() {
    _urlController.dispose();
    _fileNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        const Color(0xFF667eea).withOpacity(0.8),
                        const Color(0xFF764ba2).withOpacity(0.8),
                        const Color(0xFF6B73FF).withOpacity(0.8),
                      ],
                      stops: const [0.0, 0.5, 1.0],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF667eea).withOpacity(0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      // Decorative snowflakes/stars
                      Positioned(
                        top: 10,
                        right: 20,
                        child: Icon(
                          Icons.ac_unit_rounded,
                          color: Colors.white.withOpacity(0.15),
                          size: 18,
                        ),
                      ),
                      Positioned(
                        bottom: 10,
                        left: 20,
                        child: Icon(
                          Icons.star_rounded,
                          color: Colors.white.withOpacity(0.12),
                          size: 16,
                        ),
                      ),
                      Positioned(
                        top: 15,
                        left: 50,
                        child: Icon(
                          Icons.ac_unit_rounded,
                          color: Colors.white.withOpacity(0.1),
                          size: 14,
                        ),
                      ),
                      Positioned(
                        bottom: 15,
                        right: 50,
                        child: Icon(
                          Icons.star_rounded,
                          color: Colors.white.withOpacity(0.13),
                          size: 17,
                        ),
                      ),
                      // Content
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.25),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.3),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.schedule_rounded,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 16),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Schedule download',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Set time for downloading',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // URL Input
                _buildUrlField(),
                const SizedBox(height: 20),

                // File Name Input (Optional - auto-detected from URL)
                _buildFileNameField(),
                const SizedBox(height: 20),

                // Threads Input (Đã cập nhật)
                _buildThreadsField(),
                const SizedBox(height: 20),

                // Scheduled Time Input
                _buildScheduledTimeButton(),
                const SizedBox(height: 24),

                _buildActionButtons(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Giữ nguyên _buildUrlField()
  Widget _buildUrlField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Download URL',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Color(0xFF374151),
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _urlController,
          keyboardType: TextInputType.url,
          maxLines: 2,
          style: const TextStyle(fontSize: 14),
          decoration: InputDecoration(
            hintText: 'https://example.com/file.zip',
            hintStyle: const TextStyle(
              color: Color(0xFF9CA3AF),
              fontSize: 14,
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(
                color: Color(0xFFE5E7EB),
                width: 1.5,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(
                color: Color(0xFFE5E7EB),
                width: 1.5,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(
                color: Color(0xFF7C3AED),
                width: 2,
              ),
            ),
          ),
          textInputAction: TextInputAction.next,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Vui lòng nhập URL';
            }
            final uri = Uri.tryParse(value);
            if (uri == null || !uri.hasAbsolutePath) {
              return 'URL không hợp lệ';
            }
            return null;
          },
        ),
      ],
    );
  }

  // Giữ nguyên _buildFileNameField()
  Widget _buildFileNameField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'File Name (Optional)',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Color(0xFF374151),
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _fileNameController,
          keyboardType: TextInputType.text,
          style: const TextStyle(fontSize: 14),
          decoration: InputDecoration(
            hintText: 'e.g., my_video ',
            hintStyle: const TextStyle(
              color: Color(0xFF9CA3AF),
              fontSize: 14,
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(
                color: Color(0xFFE5E7EB),
                width: 1.5,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(
                color: Color(0xFFE5E7EB),
                width: 1.5,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(
                color: Color(0xFF7C3AED),
                width: 2,
              ),
            ),
          ),
          textInputAction: TextInputAction.next,
        ),
      ],
    );
  }

  // ĐÃ CẬP NHẬT Threads Field
  // ... (các hàm và biến khác không đổi)

  Widget _buildThreadsField() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        border: Border.all(
          color: const Color(0xFFE5E7EB),
          width: 1.5,
        ),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Stack(
        children: [
          // Decorative elements
          Positioned(
            top: 8,
            right: 12,
            child: Icon(
              Icons.speed_rounded,
              color: const Color(0xFF7C3AED).withOpacity(0.15),
              size: 20,
            ),
          ),
          Positioned(
            bottom: 8,
            left: 12,
            child: Icon(
              Icons.layers_rounded,
              color: const Color(0xFF7C3AED).withOpacity(0.12),
              size: 18,
            ),
          ),
          // Content
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF7C3AED).withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.speed_rounded,
                          color: Color(0xFF7C3AED),
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Threads',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF374151),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _enableThreads
                              ? const Color(0xFF7C3AED).withOpacity(0.15)
                              : Colors.grey.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _enableThreads ? 'Multiple' : 'Single',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: _enableThreads
                                ? const Color(0xFF7C3AED)
                                : Colors.grey[700],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Switch.adaptive(
                        value: _enableThreads,
                        activeColor: const Color(0xFF7C3AED),
                        onChanged: (v) {
                          setState(() {
                            _enableThreads = v;
                            if (!_enableThreads) {
                              _threads = 1; // Chế độ Single thread (1)
                            } else {
                              // Chế độ Multiple thread (Sử dụng giá trị mặc định khi bật)
                              _threads = _initialThreadsValue;
                            }
                          });
                        },
                      ),
                    ],
                  ),
                ],
              ),
              if (_enableThreads) ...[
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Slider(
                      value: _threads.toDouble(),
                      min: 1,
                      max: 16,
                      divisions: 15,
                      activeColor: const Color(0xFF7C3AED),
                      inactiveColor: const Color(0xFFE5E7EB),
                      label: _threads.toString(),
                      onChanged: (value) {
                        setState(() {
                          _threads = value.round();
                        });
                      },
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 50,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF7C3AED),
                            Color(0xFF9C27B0),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF7C3AED).withOpacity(0.3),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Text(
                        _threads.toString(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

// ... (các hàm và biến khác không đổi)

  // Giữ nguyên _buildScheduledTimeButton()
  Widget _buildScheduledTimeButton() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Scheduled Time',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Color(0xFF374151),
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: _isLoading ? null : _selectScheduledTime,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              border: Border.all(
                color: const Color(0xFFE5E7EB),
                width: 1.5,
              ),
              borderRadius: BorderRadius.circular(8),
              color: Colors.white,
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.access_time,
                  color: Color(0xFF7C3AED),
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _formatDateTime(_scheduledTime),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF1F2937),
                    ),
                  ),
                ),
                const Icon(
                  Icons.calendar_today,
                  color: Color(0xFF9CA3AF),
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // Giữ nguyên _buildActionButtons()
  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(25),
              border: Border.all(
                color: Colors.grey[300]!,
                width: 2,
              ),
            ),
            child: OutlinedButton(
              onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
                side: BorderSide.none,
              ),
              child: const Text(
                'Hủy',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF667eea),
                  Color(0xFF764ba2),
                ],
              ),
              borderRadius: BorderRadius.circular(25),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF667eea).withOpacity(0.3),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: ElevatedButton(
              onPressed: _isLoading ? null : _confirmSchedule,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Text(
                      'Hẹn giờ',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }

  // Giữ nguyên _selectScheduledTime()
  Future<void> _selectScheduledTime() async {
    // Step 1: Select Date
    final selectedDate = await showDialog<DateTime>(
      context: context,
      builder: (context) => ScheduledDatePickerDialog(
        initialDate: _scheduledTime,
      ),
    );

    if (selectedDate == null) return;

    // Step 2: Select Time
    final selectedDateTime = await showDialog<DateTime>(
      context: context,
      builder: (context) => ScheduledTimePickerDialog(
        selectedDate: selectedDate,
        initialHour: _scheduledTime.hour,
        initialMinute: _scheduledTime.minute,
      ),
    );

    if (selectedDateTime != null) {
      setState(() {
        _scheduledTime = selectedDateTime;
      });
    }
  }

  // Giữ nguyên _formatDateTime()
  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final scheduledDate = DateTime(dateTime.year, dateTime.month, dateTime.day);

    String dateStr;
    if (scheduledDate == today) {
      dateStr = 'Hôm nay';
    } else if (scheduledDate == tomorrow) {
      dateStr = 'Ngày mai';
    } else {
      dateStr = '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    }

    final timeStr =
        '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    return '$dateStr lúc $timeStr';
  }

  // ĐÃ CẬP NHẬT _confirmSchedule() để lấy giá trị threads chính xác
  void _confirmSchedule() {
    if (!_formKey.currentState!.validate()) return;

    if (_scheduledTime.isBefore(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Thời gian hẹn phải sau thời điểm hiện tại'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    String finalFileName = _fileNameController.text.trim();
    final url = _urlController.text.trim();

    // Lấy số luồng cuối cùng
    final int finalThreads = _enableThreads ? _threads : 1;

    String extension = '';
    final uri = Uri.tryParse(url);
    if (uri != null && uri.pathSegments.isNotEmpty) {
      final lastSegment = uri.pathSegments.last;
      final dotIndex = lastSegment.lastIndexOf('.');
      if (dotIndex > 0 && dotIndex < lastSegment.length - 1) {
        extension = lastSegment.substring(dotIndex + 1).toLowerCase();
      }
    }

    // Auto-detect filename logic
    if (finalFileName.isEmpty) {
      if (uri != null && uri.pathSegments.isNotEmpty) {
        finalFileName = uri.pathSegments.last;
        final dotIndex = finalFileName.lastIndexOf('.');
        if (dotIndex > 0) {
          finalFileName = finalFileName.substring(0, dotIndex);
        }
      } else {
        finalFileName = 'download_${DateTime.now().millisecondsSinceEpoch}';
      }
    }

    // Add extension to filename if it doesn't have one
    if (extension.isNotEmpty) {
      if (!finalFileName.toLowerCase().endsWith('.$extension')) {
        finalFileName = '$finalFileName.$extension';
      }
    }

    final request = ScheduledDownloadRequest(
      url: url,
      fileName: finalFileName,
      threads: finalThreads, // Sử dụng giá trị cuối cùng
      scheduledTime: _scheduledTime,
    );

    widget.onConfirm(request);
    // Về cơ bản, bạn nên đặt _isLoading = false sau khi widget.onConfirm()
    // hoàn thành, nhưng vì bạn gọi Navigator.pop() ngay sau đó,
    // setState() sau pop sẽ không cần thiết.
    Navigator.of(context).pop();
  }
}
