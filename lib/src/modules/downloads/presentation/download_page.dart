import 'dart:async';
import 'package:flutter/material.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import '../../../common/dialogs/custom_alert_dialog.dart';
import 'components/download_link_dialog.dart';
import 'components/history_item_widget.dart';
import 'components/down_task_item.dart';
import '../../../core/data/local/hive/models/file_model.dart';
import '../../../core/models/models.dart';
import '../domain/repository/download_repository.dart';
import '../../../common/widgets/simple_snackbar.dart';

@RoutePage()
class DownloadPage extends StatefulWidget {
  const DownloadPage({super.key});

  @override
  State<DownloadPage> createState() => _DownloadPageState();
}

class _DownloadPageState extends State<DownloadPage> {
  final DownloadRepository _downloadRepository = DownloadRepository();
  final List<DownloadTask> _tasks = [];
  final List<FileModel> _history = [];
  int _threads = 16;

  @override
  void initState() {
    super.initState();
    _loadDownloadHistory();
  }

  @override
  void dispose() {
    for (final task in _tasks) {
      task.subscription?.cancel();
      //task.animTimer?.cancel();
    }
    //_downloadRepository.dispose();
    super.dispose();
  }

  Future<void> _loadDownloadHistory() async {
    try {
      final history = await _downloadRepository.loadDownloadHistory();
      if (mounted) {
        setState(() {
          _history.clear();
          _history.addAll(history);
        });
      }
    } catch (e) {
      //print('❌ Error loading download history: $e');
      if (mounted) {
        setState(() {
          _history.clear();
        });
      }
    }
  }

  Future<void> _showAddDownloadDialog() async {
    final result = await showDialog<DownloadDialogResult>(
      context: context,
      builder: (_) => DownloadLinkDialog(initialThreads: _threads),
    );

    if (result == null) return;

    if (mounted) {
      setState(() {
        _threads = result.threads;
      });
    }

    await _startDownload(
      url: result.url,
      threads: result.threads,
      fileName: result.fileName,
    );
  }

  Future<void> _startDownload({
    required String url,
    required int threads,
    String? fileName,
  }) async {
    try {
      // Start download via repository
      final task = await _downloadRepository.startDownload(
        url: url,
        threads: threads,
        suggestedFilename: fileName,
      );

      if (mounted) {
        setState(() => _tasks.insert(0, task));
      }

      // Start watching progress
      task.subscription =
          _downloadRepository.watchDownloadProgress(task).listen(
        (updatedTask) {
          if (!mounted) return;

          // Combine both progress: backend (0-40%) + local save (40-100%)
          // Backend progress scales to 0-40% of total progress
          if (mounted) {
            setState(() {
              task.speed = updatedTask.speed;
              task.eta = updatedTask.eta;

              // Backend progress: 0-100% → map to UI progress 0-40% (chậm 2.5 lần)
              // Backend progress 100% = UI progress 40% (KHÔNG BAO GIỜ vượt quá 40%)
              final backendProgress =
                  updatedTask.targetProgress.clamp(0.0, 100.0);
              // Map backend 0-100% to UI 0-40% (chậm 2.5 lần)
              final uiProgress =
                  (backendProgress * 0.4).clamp(0.0, 40.0); // 0-40%

              // STRICT: Only update if local save hasn't started yet (targetProgress < 40%)
              // Backend progress NEVER exceeds 40% on UI
              if (task.targetProgress < 40.0) {
                task.targetProgress = uiProgress;
                // Also ensure current progress doesn't exceed 40%
                if (task.progress > 40.0) {
                  task.progress = 40.0;
                }
              }
            });
          }

          // Start/continue animation timer for smooth progress bar
          const tick = Duration(milliseconds: 80);
          task.animTimer ??= Timer.periodic(tick, (_) {
            if (!mounted) return;
            if (task.status != DownloadStatus.downloading) return;
            final delta = task.targetProgress - task.progress;
            if (delta.abs() < 0.1) {
              if (mounted) {
                setState(() => task.progress = task.targetProgress);
              }
              return;
            }
            final step = (delta.abs() * 0.25).clamp(0.2, 3.0);
            final next = task.progress + (delta.isNegative ? -step : step);
            if (mounted) {
              // STRICT LIMIT: If backend phase (targetProgress <= 40%), progress NEVER exceeds 40%
              // If local save phase (targetProgress > 40%), allow up to 100%
              final isBackendPhase = task.targetProgress <= 40.0;
              final maxProgress = isBackendPhase ? 40.0 : 100.0;
              final minProgress = isBackendPhase ? 0.0 : 40.0;

              // Clamp progress to ensure it never exceeds limits
              final clampedProgress = next.clamp(minProgress, maxProgress);
              setState(() => task.progress = clampedProgress);
            }
          });

          // If backend completes, download file and finalize
          // Progress bar will continue from current position to 100% as file is saved to local
          if (updatedTask.progress >= 100.0) {
            task.subscription?.cancel();

            // Backend is done (100%), UI progress should be at 40% (chậm 2.5 lần)
            // Don't reset - just ensure targetProgress is 40% for local save to continue
            if (mounted) {
              // Set targetProgress to 40% (local save will start from here)
              // Don't change current progress - let animation timer handle it smoothly
              task.targetProgress = 40.0;
              // If current progress exceeded 40%, cap it (shouldn't happen but safety check)
              if (task.progress > 40.0) {
                task.progress = 40.0;
              }
            }

            // Start timer to update UI while saving file to local
            Timer? progressUpdateTimer;
            progressUpdateTimer =
                Timer.periodic(const Duration(milliseconds: 100), (_) {
              if (!mounted || task.status != DownloadStatus.downloading) {
                progressUpdateTimer?.cancel();
                return;
              }
              // Force UI update to show progress changes from local save (50-100%)
              setState(() {});
            });

            // Start downloading file to local (can be cancelled when paused)
            _downloadRepository.downloadAndFinalize(task).then((_) {
              progressUpdateTimer?.cancel();
              if (mounted) {
                // Progress is already 100% from downloadAndFinalize
                setState(() {});
                _loadDownloadHistory();
                // Removed SnackBar - no notification when file saved successfully
              }
            }).catchError((error) {
              progressUpdateTimer?.cancel();
              if (mounted) {
                context.showErrorSnackBar(message: 'Lỗi tải file: $error');
              }
            });
            return;
          }
        },
        onError: (error) {
          if (!mounted) return;
          if (mounted) {
            setState(() {
              task.updateStatus(DownloadStatus.failed);
              task.error = error.toString();
            });
          }
          context.showErrorSnackBar(message: 'Lỗi download: $error');
        },
        onDone: () {
          if (!mounted) return;
          // Stream ended, download file and finalize
          // Progress bar will update as file is saved to local

          // Start timer to update UI while saving file to local
          Timer? progressUpdateTimer;
          progressUpdateTimer =
              Timer.periodic(const Duration(milliseconds: 100), (_) {
            if (!mounted || task.status != DownloadStatus.downloading) {
              progressUpdateTimer?.cancel();
              return;
            }
            // Force UI update to show progress changes from local save
            setState(() {});
          });

          // Start downloading file to local (can be cancelled when paused)
          _downloadRepository.downloadAndFinalize(task).then((_) {
            progressUpdateTimer?.cancel();
            if (mounted) {
              // Progress is already 100% from downloadAndFinalize
              setState(() {});
              _loadDownloadHistory();
              // Removed SnackBar - no notification when file saved successfully
            }
          }).catchError((error) {
            progressUpdateTimer?.cancel();
            if (mounted) {
              context.showErrorSnackBar(message: 'Lỗi tải file: $error');
            }
          });
        },
      );
    } catch (e) {
      if (!mounted) return;
      context.showErrorSnackBar(message: 'Lỗi bắt đầu tải: $e');
    }
  }

  Future<void> _pauseDownload(DownloadTask task) async {
    try {
      final success = await _downloadRepository.pauseDownload(task);

      if (success) {
        // Cancel progress monitoring when paused
        task.subscription?.cancel();
        task.subscription = null;

        // Cancel local save if it's running
        if (task.localSaveCancelToken != null &&
            !task.localSaveCancelToken!.isCancelled) {
          // Cancel the download stream - this will stop saving file to local
          task.localSaveCancelToken!.cancel('Download paused by user');
          task.localSaveCancelToken = null;
        }

        if (mounted) {
          setState(() {});
        }
        context.showSuccessSnackBar(message: 'Tạm dừng tải xuống');
      } else {
        context.showErrorSnackBar(
            message: 'Không thể tạm dừng - kiểm tra kết nối backend');
      }
    } catch (e) {
      context.showErrorSnackBar(message: 'Lỗi tạm dừng: $e');
    }
  }

  Future<void> _resumeDownload(DownloadTask task) async {
    try {
      final success = await _downloadRepository.resumeDownload(task);

      if (success) {
        // Cancel any existing subscription before starting new one
        task.subscription?.cancel();

        // Restart progress monitoring
        task.subscription =
            _downloadRepository.watchDownloadProgress(task).listen(
          (updatedTask) {
            if (!mounted) return;

            // Start/continue animation timer
            const tick = Duration(milliseconds: 80);
            task.animTimer ??= Timer.periodic(tick, (_) {
              if (!mounted) return;
              if (task.status != DownloadStatus.downloading) return;
              final delta = task.targetProgress - task.progress;
              if (delta.abs() < 0.1) {
                if (mounted) {
                  setState(() => task.progress = task.targetProgress);
                }
                return;
              }
              final step = (delta.abs() * 0.25).clamp(0.2, 3.0);
              final next = task.progress + (delta.isNegative ? -step : step);
              if (mounted) {
                setState(() => task.progress = next.clamp(0.0, 100.0));
              }
            });

            if (updatedTask.progress >= 100.0) {
              task.subscription?.cancel();
              _downloadRepository.downloadAndFinalize(task).then((_) {
                if (mounted) {
                  _loadDownloadHistory();
                }
              });
              return;
            }

            if (mounted) {
              setState(() {});
            }
          },
          onError: (error) {
            if (!mounted) return;
            if (mounted) {
              setState(() {
                task.updateStatus(DownloadStatus.failed);
                task.error = error.toString();
              });
            }
          },
          onDone: () {
            if (!mounted) return;
            _downloadRepository.downloadAndFinalize(task).then((_) {
              if (mounted) {
                _loadDownloadHistory();
              }
            });
          },
        );

        if (mounted) {
          setState(() {});
        }

        context.showSuccessSnackBar(message: 'Tiếp tục tải xuống');
      } else {
        context.showErrorSnackBar(
            message: 'Không thể tiếp tục - kiểm tra kết nối backend');
      }
    } catch (e) {
      context.showErrorSnackBar(message: 'Lỗi tiếp tục: $e');
    }
  }

  Future<void> _cancelDownload(DownloadTask task) async {
    final taskId = task.id;

    try {
      task.subscription?.cancel();
      task.animTimer?.cancel();

      if (mounted) {
        setState(() {
          _tasks.removeWhere((t) => t.id == taskId);
        });
      }

      _downloadRepository.cancelDownload(task).catchError((e) {
        if (mounted) {
          context.showErrorSnackBar(message: 'Lỗi hủy download: $e');
        }
      });

      if (mounted) {
        context.showInfoSnackBar(message: 'Đã hủy tải xuống');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _tasks.removeWhere((t) => t.id == taskId);
        });
        context.showErrorSnackBar(message: 'Lỗi hủy download: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: DefaultTabController(
        length: 2,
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
                                      'Downloads',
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
                                      'Quản lý tải xuống của bạn',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color:
                                            Colors.white.withValues(alpha: 0.8),
                                        fontWeight: FontWeight.w300,
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    _buildActionButton(
                                      icon: Icons.refresh_rounded,
                                      onTap: _loadDownloadHistory,
                                      color:
                                          Colors.white.withValues(alpha: 0.2),
                                    ),
                                    const SizedBox(width: 12),
                                    _buildActionButton(
                                      icon: Icons.add_rounded,
                                      onTap: _showAddDownloadDialog,
                                      color:
                                          Colors.white.withValues(alpha: 0.2),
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
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.download_rounded, size: 18),
                            SizedBox(width: 8),
                            Text('Đang tải'),
                          ],
                        ),
                      ),
                      Tab(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.history_rounded, size: 18),
                            SizedBox(width: 8),
                            Text('Lịch sử'),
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
            children: [
              // Active Downloads Tab
              _tasks.isEmpty
                  ? _buildEmptyState(
                      icon: Icons.download_rounded,
                      title: 'Chưa có tác vụ tải xuống',
                      subtitle: 'Thêm link tải xuống để bắt đầu',
                      buttonText: 'Thêm tải xuống',
                      onButtonTap: _showAddDownloadDialog,
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _tasks.length,
                      itemBuilder: (context, index) {
                        final task = _tasks[index];
                        return DownTaskItem(
                          task: task,
                          onPause: () => _pauseDownload(task),
                          onResume: () => _resumeDownload(task),
                          onCancel: () => _cancelDownload(task),
                        );
                      },
                    ),
              // History Tab
              _history.isEmpty
                  ? _buildEmptyState(
                      icon: Icons.history_rounded,
                      title: 'Chưa có lịch sử tải xuống',
                      subtitle: 'Các file đã tải sẽ hiển thị ở đây',
                      buttonText: 'Làm mới',
                      onButtonTap: _loadDownloadHistory,
                    )
                  : RefreshIndicator(
                      onRefresh: _loadDownloadHistory,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _history.length,
                        itemBuilder: (context, index) {
                          final file = _history[index];
                          return Slidable(
                            key: Key(file.id),
                            endActionPane: ActionPane(
                              motion:
                                  const DrawerMotion(), // hiệu ứng “kéo ngăn kéo”
                              children: [
                                SlidableAction(
                                  onPressed: (actionContext) {
                                    showDialog(
                                      context: this.context,
                                      useRootNavigator: true,
                                      builder: (dialogContext) =>
                                          CustomAlertDialog(
                                        titleWidget: Center(
                                          child: const Text(
                                            'Delete file',
                                            style: TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 18),
                                          ),
                                        ),
                                        contentWidget: const Text(
                                          'Are you sure you want to delete this file?',
                                          style: TextStyle(fontSize: 16),
                                        ),
                                        hasCloseButton: true,
                                        hasOKButton: true,
                                        onOKButtonPressed: () async {
                                          if (!mounted) return;
                                          Navigator.of(dialogContext,
                                                  rootNavigator: true)
                                              .pop();
                                          // Call backend to delete by uuid (downloadId)
                                          final uuid = file.downloadId ?? '';
                                          bool removed = false;
                                          if (uuid.isNotEmpty) {
                                            final ok = await _downloadRepository
                                                .deleteHistoryByUuid(uuid);
                                            removed = ok;
                                          }

                                          setState(() {
                                            _history.removeWhere(
                                                (f) => f.id == file.id);
                                          });

                                          if (removed) {
                                            this.context.showSuccessSnackBar(
                                                message:
                                                    'Đã xóa: ${file.name}');
                                          } else {
                                            this.context.showInfoSnackBar(
                                                message:
                                                    'Đã xóa cục bộ: ${file.name}');
                                          }
                                        },
                                      ),
                                    );
                                  },
                                  backgroundColor: Colors.red,
                                  foregroundColor: Colors.white,
                                  icon: Icons.delete,
                                  label: 'Xóa',
                                ),
                              ],
                            ),
                            child: HistoryItemWidget(
                              file: file,
                              onTap: () => _openFile(file),
                            ),
                          );
                        },
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openFile(FileModel file) async {
    try {
      await _downloadRepository.openFile(file);
      context.showSuccessSnackBar(message: 'Mở file: ${file.name}');
    } catch (e) {
      context.showErrorSnackBar(message: 'Lỗi mở file: $e');
    }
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

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    required String buttonText,
    required VoidCallback onButtonTap,
  }) {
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
            // Decorative circles background
            Stack(
              alignment: Alignment.center,
              children: [
                // Outer circle
                Container(
                  width: 160,
                  height: 160,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        const Color(0xFF667eea).withOpacity(0.1),
                        const Color(0xFF764ba2).withOpacity(0.1),
                      ],
                    ),
                  ),
                ),
                // Middle circle
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        const Color(0xFF667eea).withOpacity(0.15),
                        const Color(0xFF764ba2).withOpacity(0.15),
                      ],
                    ),
                  ),
                ),
                // Inner icon container
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF667eea),
                        Color(0xFF764ba2),
                      ],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF667eea).withOpacity(0.4),
                        blurRadius: 24,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Icon(
                    icon,
                    size: 48,
                    color: Colors.white,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 15),
            // Subtitle
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                subtitle,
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
                  onTap: onButtonTap,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 56,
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
                        Text(
                          buttonText,
                          style: const TextStyle(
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

            const SizedBox(height: 14),

            // Optional: Feature highlights
            _buildFeatureRow(
              Icons.flash_on_rounded,
              'Nhanh chóng',
              'Tải xuống với tốc độ cao',
              0, // Index cho màu vàng/cam
            ),
            const SizedBox(height: 14),
            _buildFeatureRow(
              Icons.cloud_download_rounded,
              'Đa luồng',
              'Hỗ trợ tải đa luồng',
              1, // Index cho màu xanh dương
            ),
            const SizedBox(height: 14),
            _buildFeatureRow(
              Icons.folder_rounded,
              'Quản lý dễ dàng',
              'Tổ chức file hiệu quả',
              2, // Index cho màu xanh lá
            ),
          ],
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
      case 0: // Vàng/Cam - Nhanh chóng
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
      case 1: // Xanh dương - Đa luồng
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
