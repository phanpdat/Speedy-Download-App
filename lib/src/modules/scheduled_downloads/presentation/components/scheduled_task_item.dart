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
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          children: [
            // Header Section
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    _getStatusColor().withOpacity(0.15),
                    _getStatusColor().withOpacity(0.08),
                  ],
                ),
              ),
              child: Row(
                children: [
                  // Status Icon
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          _getStatusColor(),
                          _getStatusColor().withOpacity(0.8),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: _getStatusColor().withOpacity(0.5),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Icon(
                      _getStatusIcon(),
                      color: Colors.white,
                      size: 28,
                    ),
                  ),

                  const SizedBox(width: 16),

                  // File Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          task.fileName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                            color: Color(0xFF1A1A1A),
                            letterSpacing: -0.3,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF5F5F7),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.layers_rounded,
                                    size: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${task.threads} threads',
                                    style: TextStyle(
                                      color: Colors.grey.shade700,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _getStatusColor().withOpacity(0.18),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                _getFileExtension().toUpperCase(),
                                style: TextStyle(
                                  color: _getStatusColor(),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 12),

                  // Action Buttons
                  _buildActionButtons(),
                ],
              ),
            ),

            // Content Section
            Container(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Time Info
                  _buildTimeInfo(),

                  // Progress Section (if running)
                  if (task.status == ScheduledStatus.running) ...[
                    const SizedBox(height: 14),
                    _buildProgressSection(),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getFileExtension() {
    final parts = task.fileName.split('.');
    return parts.length > 1 ? parts.last : 'file';
  }

  Widget _buildActionButtons() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (task.isPending) ...[
          _buildActionButton(
            icon: Icons.play_arrow_rounded,
            color: const Color(0xFF388E3C),
            backgroundColor: const Color(0xFFC8E6C9),
            onPressed: onStartNow,
            tooltip: 'Bắt đầu ngay',
          ),
          const SizedBox(width: 8),
          _buildActionButton(
            icon: Icons.close_rounded,
            color: const Color(0xFFC62828),
            backgroundColor: const Color(0xFFFFCDD2),
            onPressed: onCancel,
            tooltip: 'Hủy',
          ),
        ],
        if (task.isCompleted || task.isFailed) ...[
          _buildActionButton(
            icon: Icons.edit_rounded,
            color: const Color(0xFF1976D2),
            backgroundColor: const Color(0xFFBBDEFB),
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
    required Color backgroundColor,
    required VoidCallback? onPressed,
    required String tooltip,
  }) {
    return Tooltip(
      message: tooltip,
      child: Container(
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.25),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Icon(
                icon,
                color: color,
                size: 22,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTimeInfo() {
    return Row(
      children: [
        Icon(
          Icons.schedule_rounded,
          size: 18,
          color: Colors.grey[600],
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hẹn tải: ${_formatDateTime(task.scheduledTime)}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (task.isPending) ...[
                const SizedBox(height: 4),
                Text(
                  'Còn lại: ${task.timeUntilStartFormatted}',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              if (task.isCompleted && task.completedAt != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Hoàn thành: ${_formatDateTime(task.completedAt!)}',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.green[600],
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProgressSection() {
    return Column(
      children: [
        // Progress Info Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Progress Percentage
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    _getStatusColor().withOpacity(0.25),
                    _getStatusColor().withOpacity(0.15),
                  ],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.trending_up_rounded,
                    size: 16,
                    color: _getStatusColor(),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${task.progress.toStringAsFixed(1)}%',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: _getStatusColor(),
                      letterSpacing: -0.3,
                    ),
                  ),
                ],
              ),
            ),

            // Speed & ETA
            if (task.speed.isNotEmpty || task.eta.isNotEmpty)
              Row(
                children: [
                  if (task.speed.isNotEmpty) ...[
                    Icon(
                      Icons.speed_rounded,
                      size: 14,
                      color: Colors.grey.shade500,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      task.speed,
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  if (task.eta.isNotEmpty) ...[
                    const SizedBox(width: 12),
                    Icon(
                      Icons.access_time_rounded,
                      size: 14,
                      color: Colors.grey.shade500,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      task.eta,
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
          ],
        ),

        const SizedBox(height: 14),

        // Progress Bar
        Container(
          height: 8,
          decoration: BoxDecoration(
            color: const Color(0xFFF0F0F2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Stack(
            children: [
              // Background shine effect
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.white.withOpacity(0.3),
                      Colors.transparent,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              // Progress fill
              FractionallySizedBox(
                widthFactor: (task.progress / 100).clamp(0.0, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        _getStatusColor(),
                        _getStatusColor().withOpacity(0.7),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: _getStatusColor().withOpacity(0.6),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Color _getStatusColor() {
    switch (task.status) {
      case ScheduledStatus.pending:
        return const Color(0xFFFF6F00); // Đậm hơn
      case ScheduledStatus.running:
        return const Color(0xFF1976D2); // Đậm hơn
      case ScheduledStatus.completed:
        return const Color(0xFF388E3C); // Đậm hơn
      case ScheduledStatus.failed:
        return const Color(0xFFC62828); // Đậm hơn
      case ScheduledStatus.cancelled:
        return const Color(0xFF616161); // Đậm hơn
    }
  }

  IconData _getStatusIcon() {
    switch (task.status) {
      case ScheduledStatus.pending:
        return Icons.schedule_rounded;
      case ScheduledStatus.running:
        return Icons.download_rounded;
      case ScheduledStatus.completed:
        return Icons.check_circle_rounded;
      case ScheduledStatus.failed:
        return Icons.error_rounded;
      case ScheduledStatus.cancelled:
        return Icons.cancel_rounded;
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
