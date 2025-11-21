import 'package:flutter/material.dart';
import '../../../../core/models/download_dialog_result.dart';

class DownloadLinkDialog extends StatefulWidget {
  const DownloadLinkDialog({super.key, this.initialThreads = 16});

  final int initialThreads;

  @override
  State<DownloadLinkDialog> createState() => _DownloadLinkDialogState();
}

class _DownloadLinkDialogState extends State<DownloadLinkDialog> {
  late final TextEditingController _urlController;
  late final TextEditingController _fileNameController;

  int _threads = 1;
  late bool _enableThreads;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(
        text:
            'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/WeAreGoingOnBullrun.mp4');

    _enableThreads = false;
    _threads = 1;

    _fileNameController = TextEditingController(
      text: 'gtv-videos-bucket',
    );
  }

  @override
  void dispose() {
    _urlController.dispose();
    _fileNameController.dispose();
    super.dispose();
  }

  void _submit() {
    final url = _urlController.text.trim();
    final threads = _enableThreads ? _threads : 1;
    final fileName = _fileNameController.text.trim();

    if (url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập URL hợp lệ')),
      );
      return;
    }

    // Auto-detect filename from URL if not provided and add extension
    String finalFileName = fileName;

    // Extract extension from URL
    String extension = '';
    final uri = Uri.tryParse(url);
    if (uri != null && uri.pathSegments.isNotEmpty) {
      final lastSegment = uri.pathSegments.last;
      final dotIndex = lastSegment.lastIndexOf('.');
      if (dotIndex > 0 && dotIndex < lastSegment.length - 1) {
        extension = lastSegment.substring(dotIndex + 1).toLowerCase();
      }
    }

    // If no filename provided, use the whole filename from URL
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

    Navigator.of(context).pop(
      DownloadDialogResult(
        url: url,
        threads: threads,
        fileName: finalFileName,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFF667eea).withOpacity(0.6),
                      const Color(0xFF764ba2).withOpacity(0.8),
                      const Color(0xFF6B73FF).withOpacity(1),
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
                            Icons.download_rounded,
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
                                'Add download',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Enter URL and thread count',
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
              const Text(
                'Download URL',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF374151),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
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
              ),
              const SizedBox(height: 20),
              const Text(
                'File Name (Optional)',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF374151),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _fileNameController,
                keyboardType: TextInputType.text,
                style: const TextStyle(fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'e.g., my_video (extension sẽ thêm từ URL)',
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
              ),
              const SizedBox(height: 20),

              // Threads Input (switch + slider shown only when enabled)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Color(0xFFE5E7EB),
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
                                    color: const Color(0xFF7C3AED)
                                        .withOpacity(0.15),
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
                                        ? const Color(0xFF7C3AED)
                                            .withOpacity(0.15)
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
                                        _threads = 0;
                                      } else {
                                        // Khi bật, nếu initialThreads > 1 thì dùng giá trị đó, ngược lại mặc định 2
                                        _threads = widget.initialThreads > 1
                                            ? widget.initialThreads
                                            : 2;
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
                                      color: const Color(0xFF7C3AED)
                                          .withOpacity(0.3),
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
              ),

              const SizedBox(height: 24),

              // Actions
              Row(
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
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(25),
                          ),
                          side: BorderSide.none,
                        ),
                        child: const Text(
                          'Cancel',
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
                            color:
                                const Color(0xFF667eea).withValues(alpha: 0.3),
                            blurRadius: 15,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(25),
                          ),
                        ),
                        child: const Text(
                          'Save',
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
              ),
            ],
          ),
        ),
      ),
    );
  }
}
