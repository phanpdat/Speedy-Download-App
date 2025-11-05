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

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _animationController = AnimationController(
      duration: const Duration(seconds: 1),
      vsync: this,
    )..repeat();

    _loadScheduledDownloads();
    _startPeriodicCheck();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  void _startPeriodicCheck() {
    // Check every 5 seconds for ready downloads and refresh UI
    Future.delayed(const Duration(seconds: 5), () {
      if (mounted) {
        _checkAndStartReadyDownloads();
        _loadScheduledDownloads(); // Refresh UI to show progress updates
        _startPeriodicCheck();
      }
    });
  }

  Future<void> _loadScheduledDownloads() async {
    setState(() => _isLoading = true);

    try {
      final tasks = _repository.getAllScheduledDownloads();
      setState(() => _tasks = tasks);
    } catch (e) {
      context.showErrorSnackBar(message: 'Lỗi tải danh sách: $e');
    } finally {
      setState(() => _isLoading = false);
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
        await _loadScheduledDownloads();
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
        await _loadScheduledDownloads();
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
          await _loadScheduledDownloads();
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
          await _loadScheduledDownloads();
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
        length: 4,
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
                      Tab(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.check_circle_rounded, size: 15),
                            SizedBox(width: 8),
                            Text('Hoàn tất'),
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
              _buildTaskList(_tasks.where((t) => t.isCompleted).toList()),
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF667eea),
                    Color(0xFF764ba2),
                  ],
                ),
                borderRadius: BorderRadius.circular(60),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF667eea).withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: const Icon(
                Icons.schedule,
                size: 60,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 32),
            const Text(
              'Chưa có tải xuống theo lịch',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2C3E50),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Nhấn nút + để thêm tải xuống mới',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            // Service info
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue.withOpacity(0.3)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _service.isRunning
                            ? Icons.play_circle
                            : Icons.pause_circle,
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
            const SizedBox(height: 24),
            Container(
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
                    color: const Color(0xFF667eea).withValues(alpha: 0.3),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: _showAddDialog,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.add_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Thêm tải xuống',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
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
