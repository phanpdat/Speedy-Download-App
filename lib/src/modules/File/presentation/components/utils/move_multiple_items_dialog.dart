import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../application/folder_cubit/folder_cubit.dart';
import '../../../../../core/data/local/hive/models/folder_model.dart';

class MoveMultipleItemsDialog extends StatefulWidget {
  final Set<String> selectedFileIds;
  final Set<String> selectedFolderIds;
  final String? currentFolderId;
  final VoidCallback onMoveComplete;

  const MoveMultipleItemsDialog({
    super.key,
    required this.selectedFileIds,
    required this.selectedFolderIds,
    this.currentFolderId,
    required this.onMoveComplete,
  });

  @override
  State<MoveMultipleItemsDialog> createState() =>
      _MoveMultipleItemsDialogState();
}

class _MoveMultipleItemsDialogState extends State<MoveMultipleItemsDialog> {
  String? _selectedFolderId;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedFolderId = null;
    context.read<FolderCubit>().getAllFolders();
  }

  @override
  Widget build(BuildContext context) {
    final totalItems =
        widget.selectedFileIds.length + widget.selectedFolderIds.length;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      elevation: 0,
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFF1C1C1E)
              : Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Move Items',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Moving $totalItems items',
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white70
                    : Colors.black54,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Select destination folder:',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Colors.black87,
              ),
            ),
            const SizedBox(height: 16),
            _buildFolderOption(
              context,
              null,
              'Root (Home)',
              Icons.home,
              Colors.blue,
            ),
            const SizedBox(height: 8),
            BlocBuilder<FolderCubit, FolderState>(
              builder: (context, state) {
                return state.maybeWhen(
                  loaded: (folders) {
                    final availableFolders = folders
                        .where((f) =>
                            !widget.selectedFolderIds.contains(f.id) &&
                            f.id != widget.currentFolderId)
                        .toList();

                    if (availableFolders.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Text('No other folders available'),
                      );
                    }

                    return SizedBox(
                      height: 200,
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: availableFolders.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final folder = availableFolders[index];
                          return _buildFolderOption(
                            context,
                            folder.id,
                            folder.name,
                            Icons.folder,
                            Colors.blueAccent,
                          );
                        },
                      ),
                    );
                  },
                  loading: () => const Center(
                    child: CircularProgressIndicator(),
                  ),
                  error: (message) => Center(
                    child: Text('Error: $message'),
                  ),
                  orElse: () => const SizedBox.shrink(),
                );
              },
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: _isLoading ? null : () => Navigator.pop(context),
                    style: TextButton.styleFrom(
                      foregroundColor:
                          Theme.of(context).brightness == Brightness.dark
                              ? Colors.white60
                              : Colors.black54,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.white12
                              : Colors.black12,
                        ),
                      ),
                    ),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _selectedFolderId == null || _isLoading
                        ? null
                        : () => _moveItems(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Text(
                            'Move',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFolderOption(
    BuildContext context,
    String? folderId,
    String folderName,
    IconData icon,
    Color iconColor,
  ) {
    final isSelected = _selectedFolderId == folderId;

    return Material(
      color:
          isSelected ? Colors.blue.withValues(alpha: 0.1) : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          setState(() {
            _selectedFolderId = folderId;
          });
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Icon(
                icon,
                color: iconColor,
                size: 24,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  folderName,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white
                        : Colors.black87,
                  ),
                ),
              ),
              if (isSelected)
                const Icon(
                  Icons.check_circle,
                  color: Colors.blue,
                  size: 20,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _moveItems(BuildContext context) async {
    try {
      setState(() {
        _isLoading = true;
      });
      int movedCount = 0;
      final folderCubit = context.read<FolderCubit>();

      for (final fileId in widget.selectedFileIds) {
        try {
          final allFolders = folderCubit.state.maybeWhen(
            loaded: (folders) => folders,
            orElse: () => <FolderModel>[],
          );

          String? currentFolderId;
          for (final folder in allFolders) {
            if (folder.fileIds.contains(fileId)) {
              currentFolderId = folder.id;
              break;
            }
          }

          if (currentFolderId != null) {
            await folderCubit.removeFileFromFolder(currentFolderId, fileId);
          }

          if (_selectedFolderId != null) {
            await folderCubit.addFileToFolder(_selectedFolderId!, fileId);
          }

          movedCount++;
        } catch (e) {
          //
        }
      }

      for (final folderId in widget.selectedFolderIds) {
        try {
          await folderCubit.moveFolder(folderId, _selectedFolderId);
          movedCount++;
        } catch (e) {
          //
        }
      }

      if (context.mounted) {
        Navigator.pop(context);
        widget.onMoveComplete();
      }
    } catch (e) {
      //
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}
