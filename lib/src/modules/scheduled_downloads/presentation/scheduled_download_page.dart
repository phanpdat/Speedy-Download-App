import 'package:auto_route/auto_route.dart' show RoutePage;
import 'package:flutter/material.dart';
import '../../../common/widgets/simple_snackbar.dart';
import '../domain/models/scheduled_download_models.dart';
import '../domain/repository/scheduled_download_repository.dart'
    show ScheduledDownloadRepository;
import '../data/services/scheduled_download_service.dart';
import 'components/scheduled_download_dialog.dart';
import 'components/scheduled_task_item.dart';

@RoutePage()
class ScheduledDownloadPage extends StatefulWidget {
  const ScheduledDownloadPage({super.key});

  @override
  State<ScheduledDownloadPage> createState() => _ScheduledDownloadPageState();
}

class _ScheduledDownloadPageState extends State<ScheduledDownloadPage>
    with TickerProviderStateMixin {
  final ScheduledDownloadRepository _repository =
      ScheduledDownloadRepository.instance;
  final ScheduledDownloadService _service = ScheduledDownloadService.instance;

  List<ScheduledDownloadTask> _tasks = [];
  bool _isLoading = false;
  late TabController _tabController;
  late AnimationController _animationController;
  int _checkCounter = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _animationController = AnimationController(
      duration: const Duration(seconds: 1),
      vsync: this,
    )..repeat();

    _loadScheduledDownloads(showLoading: true);
    _startPeriodicCheck();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  void _startPeriodicCheck() {
    // Update UI every 1 second, but check for ready downloads every 5 seconds
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) {
        _checkCounter++;

        // Check for ready downloads every 5 iterations (5 seconds)
        if (_checkCounter % 5 == 0) {
          _checkAndStartReadyDownloads();
        }

        // Refresh UI to show progress updates every second
        _loadScheduledDownloads();
        _startPeriodicCheck();
      }
    });
  }

  Future<void> _loadScheduledDownloads({bool showLoading = false}) async {
    if (showLoading) {
      setState(() => _isLoading = true);
    }

    try {
      final tasks = _repository.getAllScheduledDownloads();
      print('📱 UI: Loaded ${tasks.length} scheduled downloads');

      // Debug: print all tasks
      for (var task in tasks) {
        print(
            '   📦 ${task.fileName}: status=${task.status.name}, progress=${task.progress.toStringAsFixed(1)}%');
      }

      // Debug: print running tasks progress
      final runningTasks = tasks.where((t) => t.isRunning).toList();
      if (runningTasks.isNotEmpty) {
        print('   🏃 Running tasks: ${runningTasks.length}');
        for (var task in runningTasks) {
          print(
              '      🔄 ${task.fileName} - Progress: ${task.progress.toStringAsFixed(1)}%, Speed: ${task.speed}, ETA: ${task.eta}');
        }
      }

      if (mounted) {
        setState(() {
          _tasks = tasks;
          if (showLoading) _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        context.showErrorSnackBar(message: 'Lỗi tải danh sách: $e');
        if (showLoading) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  Future<void> _checkAndStartReadyDownloads() async {
    try {
      final startedTasks = await _repository.checkAndStartReadyDownloads();
      if (startedTasks.isNotEmpty) {
        await _loadScheduledDownloads();
        context.showSuccessSnackBar(
          message: 'Đã bắt đầu ${startedTasks.length} tải xuống theo lịch',
        );
      }
    } catch (e) {
      print('❌ Error checking ready downloads: $e');
    }
  }

  void _showAddDialog() {
    showDialog(
      context: context,
      builder: (context) => ScheduledDownloadDialog(
        onConfirm: _addScheduledDownload,
      ),
    );
  }

  Future<void> _addScheduledDownload(ScheduledDownloadRequest request) async {
    try {
      final success = await _repository.addScheduledDownload(request);
      if (success) {
        await _loadScheduledDownloads(showLoading: true);
        context.showSuccessSnackBar(message: 'Đã thêm tải xuống theo lịch');
      } else {
        context.showErrorSnackBar(message: 'Lỗi thêm tải xuống theo lịch');
      }
    } catch (e) {
      context.showErrorSnackBar(message: 'Lỗi: $e');
    }
  }

  Future<void> _startNow(ScheduledDownloadTask task) async {
    try {
      final success = await _repository.startScheduledDownload(task);
      if (success) {
        await _loadScheduledDownloads(showLoading: true);
        context.showSuccessSnackBar(message: 'Đã bắt đầu tải xuống');
      } else {
        context.showErrorSnackBar(message: 'Lỗi bắt đầu tải xuống');
      }
    } catch (e) {
      context.showErrorSnackBar(message: 'Lỗi: $e');
    }
  }

  Future<void> _cancelTask(ScheduledDownloadTask task) async {
    final confirmed = await _showConfirmDialog(
      'Hủy tải xuống',
      'Bạn có chắc muốn hủy tải xuống "${task.fileName}"?',
    );

    if (confirmed == true) {
      try {
        final success = await _repository.cancelScheduledDownload(task.id);
        if (success) {
          await _loadScheduledDownloads(showLoading: true);
          context.showSuccessSnackBar(message: 'Đã hủy tải xuống');
        } else {
          context.showErrorSnackBar(message: 'Lỗi hủy tải xuống');
        }
      } catch (e) {
        context.showErrorSnackBar(message: 'Lỗi: $e');
      }
    }
  }

  Future<void> _deleteTask(ScheduledDownloadTask task) async {
    final confirmed = await _showConfirmDialog(
      'Xóa tải xuống',
      'Bạn có chắc muốn xóa tải xuống "${task.fileName}"?',
    );

    if (confirmed == true) {
      try {
        final success = await _repository.deleteScheduledDownload(task.id);
        if (success) {
          await _loadScheduledDownloads(showLoading: true);
          context.showSuccessSnackBar(message: 'Đã xóa tải xuống');
        } else {
          context.showErrorSnackBar(message: 'Lỗi xóa tải xuống');
        }
      } catch (e) {
        context.showErrorSnackBar(message: 'Lỗi: $e');
      }
    }
  }

  Future<bool?> _showConfirmDialog(String title, String message) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: DefaultTabController(
        length: 3,
        child: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) {
            return [
              // Custom App Bar với gradient đẹp
              SliverAppBar(
                expandedHeight: 100.0,
                floating: false,
                pinned: true,
                backgroundColor: Colors.white,
                elevation: 0,
                flexibleSpace: FlexibleSpaceBar(
                  background: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF667eea),
                          Color(0xFF764ba2),
                          Color(0xFF6B73FF),
                          Color(0xFF9B59B6),
                        ],
                        stops: [0.0, 0.3, 0.7, 1.0],
                      ),
                    ),
                    child: SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Scheduled Downloads',
                                      style: TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                        shadows: [
                                          Shadow(
                                            color: Colors.black
                                                .withValues(alpha: 0.1),
                                            blurRadius: 4,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Hẹn giờ tải xuống thông minh',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color:
                                            Colors.white.withValues(alpha: 0.8),
                                        fontWeight: FontWeight.w300,
                                      ),
                                    ),
                                  ],
                                ),
                                _buildActionButton(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  onTap: _showAddDialog,
                                  icon: Icons.add,
                                )
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // Custom Tab Bar
              SliverPersistentHeader(
                pinned: true,
                delegate: _SliverAppBarDelegate(
                  TabBar(
                    controller: _tabController,
                    labelColor: const Color(0xFF667eea),
                    unselectedLabelColor: Colors.grey[600],
                    indicatorColor: const Color(0xFF667eea),
                    indicatorWeight: 3,
                    indicatorSize: TabBarIndicatorSize.label,
                    labelStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                    unselectedLabelStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                    tabs: const [
                      Tab(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.list_rounded, size: 15),
                            SizedBox(width: 8),
                            Text('Tất cả'),
                          ],
                        ),
                      ),
                      Tab(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.schedule_rounded, size: 15),
                            SizedBox(width: 8),
                            Text('Chờ hẹn'),
                          ],
                        ),
                      ),
                      Tab(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.download_rounded, size: 15),
                            SizedBox(width: 8),
                            Text('Đang tải'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ];
          },
          body: TabBarView(
            controller: _tabController,
            children: [
              _buildTaskList(_tasks),
              _buildTaskList(_tasks.where((t) => t.isPending).toList()),
              _buildTaskList(_tasks.where((t) => t.isRunning).toList()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTaskList(List<ScheduledDownloadTask> tasks) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (tasks.isEmpty) {
      return _buildEmptyState();
    }

    return RefreshIndicator(
      onRefresh: _loadScheduledDownloads,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: tasks.length,
        itemBuilder: (context, index) {
          final task = tasks[index];
          return ScheduledTaskItem(
            task: task,
            onStartNow: task.isPending ? () => _startNow(task) : null,
            onCancel: task.isPending ? () => _cancelTask(task) : null,
            onEdit: () => _deleteTask(task),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFFF8F9FA),
            const Color(0xFFE8EAF6).withOpacity(0.5),
            const Color(0xFFF3E5F5).withOpacity(0.3),
          ],
          stops: const [0.0, 0.5, 1.0],
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(top: 20, left: 30, right: 30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 15),

            // Service info
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.blue.withOpacity(0.1),
                    Colors.blue.withOpacity(0.05),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.blue.withOpacity(0.3),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blue.withOpacity(0.2),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _service.isRunning
                            ? Icons.play_circle_rounded
                            : Icons.pause_circle_rounded,
                        color: _service.isRunning ? Colors.green : Colors.red,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Service: ${_service.isRunning ? 'Running' : 'Stopped'}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _service.getNextScheduledCountdown(),
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 15),

            // Subtitle
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                'Nhấn nút + để thêm tải xuống mới',
                style: TextStyle(
                  fontSize: 15,
                  color: Colors.grey[600],
                  height: 1.6,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 15),
            // Action Button
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF667eea),
                    Color(0xFF764ba2),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF667eea).withOpacity(0.4),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _showAddDialog,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 60,
                      vertical: 18,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.add_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          'Thêm tải xuống',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 15),

            // Decorative dots
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                3,
                (index) => Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFF667eea).withOpacity(0.3 - (index * 0.1)),
                        Color(0xFF764ba2).withOpacity(0.3 - (index * 0.1)),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Optional: Feature highlights
            _buildFeatureRow(
              Icons.access_time_rounded,
              'Hẹn giờ thông minh',
              'Tự động tải xuống theo lịch',
              0, // Index cho màu vàng/cam
            ),
            const SizedBox(height: 20),
            _buildFeatureRow(
              Icons.notifications_active_rounded,
              'Thông báo',
              'Nhận thông báo khi hoàn thành',
              1, // Index cho màu xanh dương
            ),
            const SizedBox(height: 20),
            _buildFeatureRow(
              Icons.settings_backup_restore_rounded,
              'Quản lý lịch',
              'Dễ dàng quản lý và chỉnh sửa',
              2, // Index cho màu xanh lá
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required VoidCallback onTap,
    required Color color,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Icon(
          icon,
          color: Colors.white,
          size: 20,
        ),
      ),
    );
  }

  Widget _buildFeatureRow(
      IconData icon, String title, String description, int colorIndex) {
    final colorScheme = _getColorScheme(colorIndex);

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colorScheme['backgroundStart']!,
            colorScheme['backgroundEnd']!,
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme['border']!,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: colorScheme['shadow']!,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: (colorScheme['iconGradient'] as List<Color>),
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: colorScheme['iconShadow']!,
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(
              icon,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A1A2E),
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[700],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Map<String, dynamic> _getColorScheme(int index) {
    switch (index) {
      case 0: // Vàng/Cam - Hẹn giờ
        return {
          'backgroundStart': const Color(0xFFFFF9E6),
          'backgroundEnd': const Color(0xFFFFF4D6),
          'border': const Color(0xFFFFB74D).withOpacity(0.3),
          'shadow': const Color(0xFFFFB74D).withOpacity(0.2),
          'iconGradient': [
            const Color(0xFFFFB74D),
            const Color(0xFFFF9800),
          ],
          'iconShadow': const Color(0xFFFFB74D).withOpacity(0.5),
        };
      case 1: // Xanh dương - Thông báo
        return {
          'backgroundStart': const Color(0xFFE3F2FD),
          'backgroundEnd': const Color(0xFFBBDEFB),
          'border': const Color(0xFF42A5F5).withOpacity(0.3),
          'shadow': const Color(0xFF42A5F5).withOpacity(0.2),
          'iconGradient': [
            const Color(0xFF42A5F5),
            const Color(0xFF1E88E5),
          ],
          'iconShadow': const Color(0xFF42A5F5).withOpacity(0.5),
        };
      case 2: // Xanh lá - Quản lý
        return {
          'backgroundStart': const Color(0xFFE8F5E9),
          'backgroundEnd': const Color(0xFFC8E6C9),
          'border': const Color(0xFF66BB6A).withOpacity(0.3),
          'shadow': const Color(0xFF66BB6A).withOpacity(0.2),
          'iconGradient': [
            const Color(0xFF66BB6A),
            const Color(0xFF43A047),
          ],
          'iconShadow': const Color(0xFF66BB6A).withOpacity(0.5),
        };
      default:
        return {
          'backgroundStart': Colors.white,
          'backgroundEnd': const Color(0xFF667eea).withOpacity(0.05),
          'border': const Color(0xFF667eea).withOpacity(0.1),
          'shadow': const Color(0xFF667eea).withOpacity(0.15),
          'iconGradient': [
            const Color(0xFF667eea),
            const Color(0xFF764ba2),
          ],
          'iconShadow': const Color(0xFF667eea).withOpacity(0.4),
        };
    }
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar _tabBar;

  _SliverAppBarDelegate(this._tabBar);

  @override
  double get minExtent => _tabBar.preferredSize.height;

  @override
  double get maxExtent => _tabBar.preferredSize.height;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Colors.white,
      child: _tabBar,
    );
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return false;
  }
}
