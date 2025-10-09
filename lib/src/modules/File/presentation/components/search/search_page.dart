import 'dart:convert';
import 'dart:io';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import '../../../../../core/data/local/hive/models/file_model.dart';
import '../../../../../core/data/local/hive/models/folder_model.dart';
import '../../application/file_cubit/file_cubit.dart';
import '../../application/folder_cubit/folder_cubit.dart';
import '../file/file_list_item.dart';
import '../file/file_options_dialog.dart';
import '../folder/folder_list_item.dart';
import '../folder/folder_options_dialog.dart';

@RoutePage()
class SearchPage extends StatefulWidget {
  final String initialQuery;
  final Function(FolderModel) onFolderTap;

  const SearchPage({
    super.key,
    required this.initialQuery,
    required this.onFolderTap,
  });

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.initialQuery;
    _searchQuery = widget.initialQuery.toLowerCase();
    _searchController.addListener(_onSearchChanged);
    _loadData();
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {
      _searchQuery = _searchController.text.toLowerCase();
    });
  }

  void _loadData() {
    context.read<FileCubit>().getAllFiles();
    context.read<FolderCubit>().getAllFolders();
  }

  void _showFileOptions(FileModel file) {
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
          currentFolderId: null,
        ),
      ),
    );
  }

  void _showFolderOptions(FolderModel folder) {
    showDialog(
      context: context,
      builder: (context) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: context.read<FolderCubit>()),
          BlocProvider.value(value: context.read<FileCubit>()),
        ],
        child: FolderOptionsDialog(
          folder: folder,
          parentFolderId: folder.parentFolderId,
        ),
      ),
    );
  }

  void _openFile(FileModel file) async {
    try {
      final bytes = base64Decode(file.base64Data);
      final tempDir = await getTemporaryDirectory();
      final tempFile = File('${tempDir.path}/${file.name}');
      await tempFile.writeAsBytes(bytes);

      await OpenFilex.open(tempFile.path);
    } catch (e) {
      //
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.blue),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: TextField(
          controller: _searchController,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Search files or folders...',
            border: InputBorder.none,
          ),
          style: const TextStyle(
            fontSize: 16,
            color: Colors.black,
          ),
        ),
        automaticallyImplyLeading: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        toolbarHeight: 65,
        shape: const Border(
          bottom: BorderSide(
            color: Color(0xFFE0E0E0),
            width: 1,
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          _loadData();
        },
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: _buildContent(),
        ),
      ),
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
        BlocBuilder<FolderCubit, FolderState>(
          builder: (context, state) {
            return state.maybeWhen(
              loaded: (folders) {
                final filteredFolders = _getFilteredFolders(folders);

                if (filteredFolders.isEmpty) {
                  return const SliverToBoxAdapter(child: SizedBox.shrink());
                }

                return SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final folder = filteredFolders[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: FolderListItem(
                          folder: folder,
                          onTap: () {
                            Navigator.of(context).pop();
                            widget.onFolderTap(folder);
                          },
                          onMoreTap: (folder) => _showFolderOptions(folder),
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
                  final filteredFiles = _getFilteredFiles(files);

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
                final filteredFiles = _getFilteredFiles(files);

                if (filteredFiles.isEmpty && _searchQuery.isNotEmpty) {
                  return SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.search_off,
                            size: 64,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No results found',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Try searching with different keywords',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                } else if (filteredFiles.isEmpty) {
                  return const SliverToBoxAdapter(child: SizedBox.shrink());
                }

                return SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final file = filteredFiles[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: FileListItem(
                          file: file,
                          onTap: (file) => _openFile(file),
                          onMoreTap: (file) => _showFileOptions(file),
                        ),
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
        BlocBuilder<FileCubit, FileState>(
          builder: (context, fileState) {
            return BlocBuilder<FolderCubit, FolderState>(
              builder: (context, folderState) {
                final bool noResults = fileState.maybeWhen(
                      loaded: (files) => _getFilteredFiles(files).isEmpty,
                      orElse: () => true,
                    ) &&
                    folderState.maybeWhen(
                      loaded: (folders) => _getFilteredFolders(folders).isEmpty,
                      orElse: () => true,
                    ) &&
                    _searchQuery.isNotEmpty;

                if (noResults) {
                  return SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.search_off,
                            size: 64,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No results found',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Try searching with different keywords',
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
                return const SliverToBoxAdapter(child: SizedBox.shrink());
              },
            );
          },
        ),
      ],
    );
  }

  List<FolderModel> _getFilteredFolders(List<FolderModel> folders) {
    if (_searchQuery.isEmpty) {
      return [];
    }

    return folders
        .where((folder) => folder.name.toLowerCase().contains(_searchQuery))
        .toList();
  }

  List<FileModel> _getFilteredFiles(List<FileModel> files) {
    if (_searchQuery.isEmpty) {
      return [];
    }

    return files
        .where((file) => file.name.toLowerCase().contains(_searchQuery))
        .toList();
  }
}
