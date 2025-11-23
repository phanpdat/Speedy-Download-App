import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:auto_route/auto_route.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import '../../../core/data/local/hive/models/file_model.dart';
import '../../../core/data/local/hive/models/folder_model.dart';
import 'application/file_cubit/file_cubit.dart';
import 'application/folder_cubit/folder_cubit.dart';
import 'components/file/add_file_modal.dart';
import 'components/file/file_list_item.dart';
import 'components/file/file_options_dialog.dart';
import 'components/folder/folder_list_item.dart';
import 'components/folder/folder_options_dialog.dart';
import 'components/search/search_page.dart';
import 'components/utils/edit_mode_controller.dart';

@RoutePage()
class FilePage extends StatefulWidget {
  final Function(bool)? onEditModeChanged;

  const FilePage({super.key, this.onEditModeChanged});

  @override
  State<FilePage> createState() => _FilePageState();
}

class _FilePageState extends State<FilePage> {
  String? _currentFolderId;
  String _currentPath = 'Home';
  final List<FolderModel> _breadcrumbs = [];
  final EditModeController _editModeController = EditModeController();

  @override
  void initState() {
    super.initState();
    _loadFiles();
    _loadFolders();
  }

  void _loadFiles() {
    context.read<FileCubit>().getAllFiles();
  }

  void _loadFolders() {
    context.read<FolderCubit>().getAllFolders();
  }

  void _navigateToFolder(FolderModel folder) {
    _editModeController.exitEditMode();
    setState(() {
      _currentFolderId = folder.id;
      _currentPath = folder.name;
      _breadcrumbs.add(folder);
    });
    _loadFiles();
    _loadFolders();
  }

  void _navigateUp() {
    _editModeController.exitEditMode();
    if (_breadcrumbs.isEmpty) {
      setState(() {
        _currentFolderId = null;
        _currentPath = 'Home';
      });
    } else {
      _breadcrumbs.removeLast();
      final parentFolder = _breadcrumbs.isNotEmpty ? _breadcrumbs.last : null;
      setState(() {
        _currentFolderId = parentFolder?.id;
        _currentPath = parentFolder?.name ?? 'Home';
      });
    }
    _loadFiles();
    _loadFolders();
  }

  void _openSearch() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.9,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: context.read<FileCubit>()),
            BlocProvider.value(value: context.read<FolderCubit>()),
          ],
          child: SearchPage(
            initialQuery: '',
            onFolderTap: _navigateToFolder,
          ),
        ),
      ),
    );
  }

  void _showAddFileModal() {
    showModalBottomSheet(
      useRootNavigator: true,
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: context.read<FileCubit>()),
          BlocProvider.value(value: context.read<FolderCubit>()),
        ],
        child: AddFileModal(
          currentFolderId: _currentFolderId,
        ),
      ),
    );
  }

  void _showFileOptions(FileModel file) {
    _editModeController.toggleFileSelection(file.id);
    showDialog(
      context: context,
      builder: (context) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: context.read<FileCubit>()),
          BlocProvider.value(value: context.read<FolderCubit>()),
        ],
        child: FileOptionsDialog(
          file: file,
          onOpenFile: _openFile,
          currentFolderId: _currentFolderId,
        ),
      ),
    );
  }

  void _showFolderOptions(FolderModel folder) {
    _editModeController.toggleFolderSelection(folder.id);
    showDialog(
      context: context,
      builder: (context) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: context.read<FolderCubit>()),
          BlocProvider.value(value: context.read<FileCubit>()),
        ],
        child: FolderOptionsDialog(
          folder: folder,
          parentFolderId: _currentFolderId,
        ),
      ),
    );
  }

  void _openFile(FileModel file) async {
    _editModeController.toggleFileSelection(file.id);
    try {
      final localPath = file.originalPath ?? '';
      // 1) Prefer opening the real local file if exists
      if (localPath.isNotEmpty && File(localPath).existsSync()) {
        await OpenFilex.open(localPath);
        return;
      }

      // 2) Fallback to base64 if available (small files)
      if (file.base64Data.isNotEmpty) {
        final bytes = base64Decode(file.base64Data);
        final tempDir = await getTemporaryDirectory();
        final ext = file.extension.isNotEmpty ? '.${file.extension}' : '';
        final tempFile = File('${tempDir.path}/${file.name}$ext');
        await tempFile.writeAsBytes(bytes);
        await OpenFilex.open(tempFile.path);
        return;
      }

      // 3) Notify when content is unavailable
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không thể mở file: chưa có nội dung')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Mở file thất bại: $e')),
        );
      }
    }
  }

  void _toggleEditMode() {
    setState(() {
      _editModeController.toggleEditMode();
    });
    widget.onEditModeChanged?.call(_editModeController.isEditMode);
  }

  void _exitEditMode() {
    setState(() {
      _editModeController.exitEditMode();
    });
    widget.onEditModeChanged?.call(_editModeController.isEditMode);
  }

  bool _isFolderSelected(String folderId) {
    return _editModeController.isFolderSelected(folderId);
  }

  void _toggleSelectAll() {
    final files = context.read<FileCubit>().state.maybeWhen(
          loaded: (files) => _getFilteredFiles(files),
          orElse: () => <FileModel>[],
        );
    final folders = context.read<FolderCubit>().state.maybeWhen(
          loaded: (folders) => _getFilteredFolders(folders),
          orElse: () => <FolderModel>[],
        );
    setState(() {
      _editModeController.toggleSelectAll(files, folders);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            // Custom App Bar với gradient đẹp
            SliverAppBar(
              expandedHeight: 100.0,
              floating: false,
              pinned: true,
              backgroundColor: Colors.white,
              elevation: 0,
              automaticallyImplyLeading: false,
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
                          horizontal: 20, vertical: 10),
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
                                    _editModeController.isEditMode
                                        ? '${_editModeController.selectedFileIds.length + _editModeController.selectedFolderIds.length} selected'
                                        : (_currentFolderId == null
                                            ? 'Files'
                                            : _currentPath),
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                      shadows: [
                                        Shadow(
                                          color: Colors.black.withOpacity(0.1),
                                          blurRadius: 4,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _editModeController.isEditMode
                                        ? 'Chọn file và thư mục'
                                        : 'Quản lý file của bạn',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.white.withOpacity(0.8),
                                      fontWeight: FontWeight.w300,
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                children: [
                                  if (_editModeController.isEditMode) ...[
                                    _buildActionButton(
                                      icon: _editModeController.isAllSelected
                                          ? Icons.check_box
                                          : Icons.check_box_outline_blank,
                                      onTap: _toggleSelectAll,
                                      color: Colors.white.withOpacity(0.2),
                                    ),
                                    const SizedBox(width: 8),
                                    _buildActionButton(
                                      icon: Icons.close,
                                      onTap: _exitEditMode,
                                      color: Colors.white.withOpacity(0.2),
                                    ),
                                  ] else ...[
                                    if (_currentFolderId != null)
                                      _buildActionButton(
                                        icon: Icons.arrow_back_ios_new_outlined,
                                        onTap: _navigateUp,
                                        color: Colors.white.withOpacity(0.2),
                                      )
                                    else
                                      _buildActionButton(
                                        icon: Icons.search,
                                        onTap: _openSearch,
                                        color: Colors.white.withOpacity(0.2),
                                      ),
                                    const SizedBox(width: 8),
                                    _buildActionButton(
                                      icon: Icons.add,
                                      onTap: _showAddFileModal,
                                      color: Colors.white.withOpacity(0.2),
                                    ),
                                    const SizedBox(width: 8),
                                    _buildActionButton(
                                      icon: Icons.edit,
                                      onTap: _toggleEditMode,
                                      color: Colors.white.withOpacity(0.2),
                                    ),
                                  ],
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
          ];
        },
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: _buildContent(),
        ),
      ),
      bottomNavigationBar: _editModeController.isEditMode
          ? _editModeController.buildEditModeBottomBar(
              context: context,
              currentFolderId: _currentFolderId,
              onMoveComplete: () {
                setState(() {
                  _loadFiles();
                  _loadFolders();
                });
              },
              onExitEditMode: () {
                setState(() {});
                widget.onEditModeChanged?.call(_editModeController.isEditMode);
              },
            )
          : null,
    );
  }

  Widget _buildContent() {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: BlocBuilder<FolderCubit, FolderState>(
            builder: (context, state) {
              return state.maybeWhen(
                loaded: (folders) {
                  final filteredFolders = _getFilteredFolders(folders);

                  if (filteredFolders.isEmpty) {
                    return const SizedBox.shrink();
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Folders',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF4A4A4A),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  );
                },
                orElse: () => const SizedBox.shrink(),
              );
            },
          ),
        ),

        // Folders list
        BlocBuilder<FolderCubit, FolderState>(
          builder: (context, state) {
            return state.maybeWhen(
              loaded: (allFolders) {
                final filteredFolders = _getFilteredFolders(allFolders);

                if (filteredFolders.isEmpty) {
                  return const SliverToBoxAdapter(child: SizedBox.shrink());
                }

                return SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final folder = filteredFolders[index];
                      final subFolderCount =
                          _countSubFolders(allFolders, folder.id);

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: FolderListItem(
                          folder: folder,
                          onTap: () => _navigateToFolder(folder),
                          onMoreTap: (folder) => _showFolderOptions(folder),
                          subFolderCount: subFolderCount,
                          isEditMode: _editModeController.isEditMode,
                          isSelected: _isFolderSelected(folder.id),
                          onCheckboxTap: () {
                            setState(() {
                              _editModeController
                                  .toggleFolderSelection(folder.id);
                            });
                          },
                        ),
                      );
                    },
                    childCount: filteredFolders.length,
                  ),
                );
              },
              orElse: () => const SliverToBoxAdapter(child: SizedBox.shrink()),
            );
          },
        ),

        SliverToBoxAdapter(
          child: BlocBuilder<FolderCubit, FolderState>(
            builder: (context, state) {
              return state.maybeWhen(
                loaded: (folders) {
                  final filteredFolders = _getFilteredFolders(folders);

                  return filteredFolders.isNotEmpty
                      ? const SizedBox(height: 24)
                      : const SizedBox.shrink();
                },
                orElse: () => const SizedBox.shrink(),
              );
            },
          ),
        ),

        SliverToBoxAdapter(
          child: BlocBuilder<FileCubit, FileState>(
            builder: (context, state) {
              return state.maybeWhen(
                loaded: (files) {
                  List<FileModel> filteredFiles = _getFilteredFiles(files);

                  if (filteredFiles.isEmpty) {
                    return const SizedBox.shrink();
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Files',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF4A4A4A),
                        ),
                      ),
                      SizedBox(height: 12),
                    ],
                  );
                },
                orElse: () => const SizedBox.shrink(),
              );
            },
          ),
        ),

        BlocBuilder<FileCubit, FileState>(
          builder: (context, state) {
            return state.maybeWhen(
              loaded: (files) {
                List<FileModel> filteredFiles = _getFilteredFiles(files);

                if (filteredFiles.isEmpty) {
                  return SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.folder_open,
                            size: 64,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No files yet',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Tap + to add files',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final file = filteredFiles[index];
                      return Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8.0),
                            child: FileListItem(
                              file: file,
                              onTap: (file) => _openFile(file),
                              onMoreTap: (file) => _showFileOptions(file),
                              isEditMode: _editModeController.isEditMode,
                              isSelected:
                                  _editModeController.isFileSelected(file.id),
                              onCheckboxTap: () {
                                setState(() {
                                  _editModeController
                                      .toggleFileSelection(file.id);
                                });
                              },
                            ),
                          ),
                          if (index == filteredFiles.length - 1)
                            const SizedBox(height: 100),
                        ],
                      );
                    },
                    childCount: filteredFiles.length,
                  ),
                );
              },
              loading: () => const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (message) => SliverFillRemaining(
                child: Center(
                  child: Text('Error: $message'),
                ),
              ),
              orElse: () => const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              ),
            );
          },
        ),
      ],
    );
  }

  int _countSubFolders(List<FolderModel> allFolders, String parentId) {
    return allFolders
        .where((folder) => folder.parentFolderId == parentId)
        .length;
  }

  List<FolderModel> _getFilteredFolders(List<FolderModel> folders) {
    return folders
        .where((folder) => folder.parentFolderId == _currentFolderId)
        .toList();
  }

  List<FileModel> _getFilteredFiles(List<FileModel> files) {
    List<FileModel> result = [];

    if (_currentFolderId == null) {
      // Ở thư mục gốc, chỉ hiển thị các file không thuộc thư mục nào
      final allFolders = context.read<FolderCubit>().state.maybeWhen(
            loaded: (folders) => folders,
            orElse: () => <FolderModel>[],
          );

      final allFileIdsInFolders = <String>{};
      for (var folder in allFolders) {
        allFileIdsInFolders.addAll(folder.fileIds);
      }

      result = files
          .where((file) => !allFileIdsInFolders.contains(file.id))
          .toList();
    } else {
      final currentFolder = context.read<FolderCubit>().state.maybeWhen(
            loaded: (folders) {
              return folders.firstWhere(
                (folder) => folder.id == _currentFolderId,
                orElse: () => FolderModel(
                  id: '',
                  name: '',
                  createdAt: DateTime.now(),
                  fileIds: [],
                ),
              );
            },
            orElse: () => null,
          );

      if (currentFolder != null) {
        result = files
            .where((file) => currentFolder.fileIds.contains(file.id))
            .toList();
      }
    }

    return result;
  }

  Widget _buildActionButton({
    required IconData icon,
    required VoidCallback onTap,
    required Color color,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: Colors.white.withOpacity(0.3),
            width: 1,
          ),
        ),
        child: Icon(
          icon,
          color: Colors.white,
          size: 18,
        ),
      ),
    );
  }
}
