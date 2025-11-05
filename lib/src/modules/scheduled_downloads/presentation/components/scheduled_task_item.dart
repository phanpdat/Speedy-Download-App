import 'package:flutter/material.dart';
import '../../domain/models/scheduled_download_models.dart';

class ScheduledTaskItem extends StatelessWidget {
  final ScheduledDownloadTask task;
  final VoidCallback? onStartNow;
  final VoidCallback? onCancel;
  final VoidCallback? onEdit;

  const ScheduledTaskItem({
    super.key,
    required this.task,
    this.onStartNow,
    this.onCancel,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with status and actions
            Row(
              children: [
                _buildStatusChip(),
                const Spacer(),
                _buildActionButtons(),
              ],
            ),
            const SizedBox(height: 12),

            // File info
            Row(
              children: [
                Icon(
                  _getFileIcon(),
                  color: _getStatusColor(),
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.fileName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (task.description != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          task.description!,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Time info
            _buildTimeInfo(),
            const SizedBox(height: 8),

            // Progress info
            if (task.status == ScheduledStatus.running) _buildProgressInfo(),

            // Download progress bar
            if (task.status == ScheduledStatus.running)
              _buildDownloadProgress(),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            _getStatusColor().withOpacity(0.1),
            _getStatusColor().withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(
          color: _getStatusColor().withOpacity(0.2),
          width: 1.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _getStatusIcon(),
            size: 18,
            color: _getStatusColor(),
          ),
          const SizedBox(width: 8),
          Text(
            _getStatusText(),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: _getStatusColor(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (task.isPending) ...[
          _buildActionButton(
            icon: Icons.play_arrow,
            color: Colors.green,
            onPressed: onStartNow,
            tooltip: 'Bắt đầu ngay',
          ),
          const SizedBox(width: 8),
          _buildActionButton(
            icon: Icons.cancel,
            color: Colors.red,
            onPressed: onCancel,
            tooltip: 'Hủy',
          ),
        ],
        if (task.isCompleted || task.isFailed) ...[
          _buildActionButton(
            icon: Icons.edit,
            color: Colors.blue,
            onPressed: onEdit,
            tooltip: 'Chỉnh sửa',
          ),
        ],
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required Color color,
    required VoidCallback? onPressed,
    required String tooltip,
  }) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onPressed,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: color.withOpacity(0.3),
              width: 1.5,
            ),
          ),
          child: Icon(
            icon,
            color: color,
            size: 20,
          ),
        ),
      ),
    );
  }

  Widget _buildTimeInfo() {
    return Row(
      children: [
        Icon(
          Icons.schedule,
          size: 16,
          color: Colors.grey[600],
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hẹn tải: ${_formatDateTime(task.scheduledTime)}',
                style: const TextStyle(fontSize: 14),
              ),
              if (task.isPending) ...[
                const SizedBox(height: 2),
                Text(
                  'Còn lại: ${task.timeUntilStartFormatted}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              if (task.isCompleted && task.completedAt != null) ...[
                const SizedBox(height: 2),
                Text(
                  'Hoàn thành: ${_formatDateTime(task.completedAt!)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.green[600],
                  ),
                ),
              ],
            ],
          ),
        ),
        // Threads info
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF667eea),
                Color(0xFF764ba2),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF667eea).withValues(alpha: 0.3),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.speed,
                size: 14,
                color: Colors.white,
              ),
              const SizedBox(width: 4),
              Text(
                '${task.threads} luồng',
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProgressInfo() {
    return Column(
      children: [
        Row(
          children: [
            const Icon(Icons.download, size: 16, color: Colors.blue),
            const SizedBox(width: 8),
            const Text('Đang tải xuống...', style: TextStyle(fontSize: 14)),
            const Spacer(),
            if (task.downloadId != null)
              Text(
                'ID: ${task.downloadId!.substring(0, 8)}...',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontFamily: 'monospace',
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildDownloadProgress() {
    return Column(
      children: [
        const SizedBox(height: 8),
        Row(
          children: [
            const Icon(Icons.speed, size: 16, color: Colors.green),
            const SizedBox(width: 8),
            const Text('Tiến trình:', style: TextStyle(fontSize: 12)),
            const SizedBox(width: 8),
            Expanded(
              child: LinearProgressIndicator(
                value: 0.5, // This would be actual progress from download task
                backgroundColor: Colors.grey[300],
                valueColor: AlwaysStoppedAnimation<Color>(
                  Colors.blue,
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Text('50%',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            const Icon(Icons.speed, size: 14, color: Colors.orange),
            const SizedBox(width: 8),
            const Text('Tốc độ:', style: TextStyle(fontSize: 12)),
            const SizedBox(width: 8),
            const Text('1.2 MB/s',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            const Spacer(),
            const Icon(Icons.timer, size: 14, color: Colors.grey),
            const SizedBox(width: 4),
            const Text('Còn lại: 2m 30s', style: TextStyle(fontSize: 12)),
          ],
        ),
      ],
    );
  }

  Color _getStatusColor() {
    switch (task.status) {
      case ScheduledStatus.pending:
        return Colors.orange;
      case ScheduledStatus.running:
        return Colors.blue;
      case ScheduledStatus.completed:
        return Colors.green;
      case ScheduledStatus.failed:
        return Colors.red;
      case ScheduledStatus.cancelled:
        return Colors.grey;
    }
  }

  IconData _getStatusIcon() {
    switch (task.status) {
      case ScheduledStatus.pending:
        return Icons.schedule;
      case ScheduledStatus.running:
        return Icons.download;
      case ScheduledStatus.completed:
        return Icons.check_circle;
      case ScheduledStatus.failed:
        return Icons.error;
      case ScheduledStatus.cancelled:
        return Icons.cancel;
    }
  }

  String _getStatusText() {
    switch (task.status) {
      case ScheduledStatus.pending:
        return 'Chờ hẹn';
      case ScheduledStatus.running:
        return 'Đang tải';
      case ScheduledStatus.completed:
        return 'Hoàn thành';
      case ScheduledStatus.failed:
        return 'Thất bại';
      case ScheduledStatus.cancelled:
        return 'Đã hủy';
    }
  }

  IconData _getFileIcon() {
    final extension = task.fileName.split('.').last.toLowerCase();
    switch (extension) {
      case 'zip':
      case 'rar':
      case '7z':
        return Icons.archive;
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'doc':
      case 'docx':
        return Icons.description;
      case 'mp4':
      case 'avi':
      case 'mkv':
        return Icons.video_file;
      case 'mp3':
      case 'wav':
        return Icons.audio_file;
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'gif':
        return Icons.image;
      default:
        return Icons.insert_drive_file;
    }
  }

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
    return '$dateStr $timeStr';
  }
}
