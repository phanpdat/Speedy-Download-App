import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:archive/archive.dart';
import '../../../../../common/dialogs/custom_alert_dialog.dart';
import '../../../../../common/services/clipboard_service.dart';
import '../../../../../core/data/local/hive/models/file_model.dart';
import '../../../../../core/data/local/hive/models/folder_model.dart';
import '../../application/file_cubit/file_cubit.dart';
import '../../application/folder_cubit/folder_cubit.dart';
import '../utils/move_multiple_items_dialog.dart';

class EditModeController {
  bool isEditMode = false;
  bool isAllSelected = false;
  final Set<String> selectedFileIds = {};
  final Set<String> selectedFolderIds = {};

  VoidCallback? onExitEditMode;

  void toggleEditMode() {
    isEditMode = !isEditMode;
    if (!isEditMode) {
      selectedFileIds.clear();
      selectedFolderIds.clear();
      isAllSelected = false;
    }
  }

  void exitEditMode() {
    isEditMode = false;
    selectedFileIds.clear();
    selectedFolderIds.clear();
    isAllSelected = false;
    if (onExitEditMode != null) {
      onExitEditMode!();
    }
  }

  void toggleFileSelection(String fileId) {
    if (selectedFileIds.contains(fileId)) {
      selectedFileIds.remove(fileId);
    } else {
      selectedFileIds.add(fileId);
    }
  }

  void toggleFolderSelection(String folderId) {
    if (selectedFolderIds.contains(folderId)) {
      selectedFolderIds.remove(folderId);
    } else {
      selectedFolderIds.add(folderId);
    }
  }

  bool isFileSelected(String fileId) => selectedFileIds.contains(fileId);
  bool isFolderSelected(String folderId) =>
      selectedFolderIds.contains(folderId);

  void toggleSelectAll(List files, List folders) {
    if (!isAllSelected) {
      selectedFileIds.addAll(files.map((file) => file.id));
      selectedFolderIds.addAll(folders.map((folder) => folder.id));
      isAllSelected = true;
    } else {
      selectedFileIds.clear();
      selectedFolderIds.clear();
      isAllSelected = false;
    }
  }

  Future<void> shareSelected(BuildContext context) async {
    if (selectedFileIds.isEmpty) return;
    try {
      final files = context.read<FileCubit>().state.maybeWhen(
            loaded: (files) => files
                .where((file) => selectedFileIds.contains(file.id))
                .toList(),
            orElse: () => <FileModel>[],
          );
      if (files.isEmpty) return;
      final tempDir = await getTemporaryDirectory();
      final List<XFile> xFiles = [];
      for (final file in files) {
        final bytes = base64Decode(file.base64Data);
        final tempFile = File('${tempDir.path}/${file.name}');
        await tempFile.writeAsBytes(bytes);
        xFiles.add(XFile(tempFile.path));
      }
      await SharePlus.instance.share(
        ShareParams(
          files: xFiles,
          subject: 'UnZip App',
          text: files.length == 1
              ? 'Share file ${files.first.name}'
              : 'Sharing ${files.length} files',
        ),
      );
    } catch (e) {
      //
    }
  }

  Future<void> zipSelected(
      BuildContext context, String? currentFolderId) async {
    if (selectedFileIds.isEmpty && selectedFolderIds.isEmpty) return;
    try {
      final fileCubit = context.read<FileCubit>();
      final folderCubit = context.read<FolderCubit>();
      final allFiles = fileCubit.state.maybeWhen(
        loaded: (files) => files,
        orElse: () => <FileModel>[],
      );
      final allFolders = folderCubit.state.maybeWhen(
        loaded: (folders) => folders,
        orElse: () => <FolderModel>[],
      );
      final files =
          allFiles.where((file) => selectedFileIds.contains(file.id)).toList();
      final folders = allFolders
          .where((folder) => selectedFolderIds.contains(folder.id))
          .toList();
      final fileIdsInSelectedFolders = <String>{};
      Future<void> collectFileIdsInFolder(String folderId) async {
        final folder = allFolders.firstWhere((f) => f.id == folderId);
        for (final fileId in folder.fileIds) {
          fileIdsInSelectedFolders.add(fileId);
        }
        final subFolders =
            allFolders.where((f) => f.parentFolderId == folderId);
        for (final sub in subFolders) {
          await collectFileIdsInFolder(sub.id);
        }
      }

      for (final folder in folders) {
        await collectFileIdsInFolder(folder.id);
      }
      final filesToZip = files
          .where((file) => !fileIdsInSelectedFolders.contains(file.id))
          .toList();
      final archive = Archive();
      final archiveFolderName =
          'Archive_${DateTime.now().millisecondsSinceEpoch}';
      Future<void> addFolderToArchive(
          FolderModel currentFolder, String parentPath) async {
        final folderPath = parentPath.isEmpty
            ? currentFolder.name
            : '$parentPath/${currentFolder.name}';
        archive.addFile(ArchiveFile('$folderPath/', 0, []));
        for (final fileId in currentFolder.fileIds) {
          final file = allFiles.firstWhere((f) => f.id == fileId);
          final bytes = base64Decode(file.base64Data);
          archive.addFile(
              ArchiveFile('$folderPath/${file.name}', bytes.length, bytes));
        }
        final subFolders = allFolders
            .where((f) => f.parentFolderId == currentFolder.id)
            .toList();
        for (final subFolder in subFolders) {
          await addFolderToArchive(subFolder, folderPath);
        }
      }

      archive.addFile(ArchiveFile('$archiveFolderName/', 0, []));
      for (final file in filesToZip) {
        final bytes = base64Decode(file.base64Data);
        archive.addFile(ArchiveFile(
            '$archiveFolderName/${file.name}', bytes.length, bytes));
      }
      for (final folder in folders) {
        await addFolderToArchive(folder, archiveFolderName);
      }
      final zipEncoder = ZipEncoder();
      final zipData = zipEncoder.encode(archive);
      final tempDir = await getTemporaryDirectory();
      final zipName = '$archiveFolderName.zip';
      final zipFile = File('${tempDir.path}/$zipName');
      await zipFile.writeAsBytes(zipData);
      final zipFileModel = FileModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: zipName,
        extension: 'zip',
        size: zipData.length,
        base64Data: base64Encode(zipData),
        createdAt: DateTime.now(),
      );
      await fileCubit.saveFileModel(zipFileModel);
      if (currentFolderId != null) {
        await folderCubit.addFileToFolder(currentFolderId, zipFileModel.id);
      }
      exitEditMode();
    } catch (e) {
      //
    }
  }

  Future<void> copySelected(BuildContext context) async {
    if (selectedFileIds.isEmpty && selectedFolderIds.isEmpty) return;
    try {
      final fileCubit = context.read<FileCubit>();
      final folderCubit = context.read<FolderCubit>();
      final allFiles = fileCubit.state.maybeWhen(
        loaded: (files) => files,
        orElse: () => <FileModel>[],
      );
      final allFolders = folderCubit.state.maybeWhen(
        loaded: (folders) => folders,
        orElse: () => <FolderModel>[],
      );
      final selectedFiles =
          allFiles.where((file) => selectedFileIds.contains(file.id)).toList();
      final selectedFolders = allFolders
          .where((folder) => selectedFolderIds.contains(folder.id))
          .toList();
      ClipboardService.clear();
      if (selectedFiles.isNotEmpty && selectedFolders.isNotEmpty) {
        ClipboardService.copyFilesAndFolders(selectedFiles, selectedFolders);
      } else if (selectedFiles.isNotEmpty) {
        ClipboardService.copyFiles(selectedFiles);
      } else if (selectedFolders.isNotEmpty) {
        ClipboardService.copyFolders(selectedFolders);
      }
      if (context.mounted) {
        exitEditMode();
      }
    } catch (e) {
      //
    }
  }

  Future<void> moveSelected(BuildContext context, String? currentFolderId,
      VoidCallback onMoveComplete) async {
    if (selectedFileIds.isEmpty && selectedFolderIds.isEmpty) return;
    showDialog(
      context: context,
      builder: (context) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: context.read<FolderCubit>()),
          BlocProvider.value(value: context.read<FileCubit>()),
        ],
        child: MoveMultipleItemsDialog(
          selectedFileIds: selectedFileIds,
          selectedFolderIds: selectedFolderIds,
          currentFolderId: currentFolderId,
          onMoveComplete: () {
            exitEditMode();
            onMoveComplete();
          },
        ),
      ),
    );
  }

  Future<void> deleteSelected(BuildContext context) async {
    final fileCubit = context.read<FileCubit>();
    final folderCubit = context.read<FolderCubit>();
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return CustomAlertDialog(
          titleWidget: Center(
            child: const Text(
              'Delete file and folder',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black54,
              ),
            ),
          ),
          contentWidget: Padding(
            padding: const EdgeInsets.only(left: 13),
            child: const Text(
              'Are you sure you want to delete this file and folder?',
              style: TextStyle(fontSize: 17),
            ),
          ),
          hasCloseButton: true,
          hasOKButton: true,
          onOKButtonPressed: () async {
            for (final fileId in selectedFileIds) {
              await fileCubit.deleteFile(fileId);
            }
            for (final folderId in selectedFolderIds) {
              await folderCubit.deleteFolder(folderId);
            }
            if (context.mounted) {
              Navigator.of(context).pop();
            }
            exitEditMode();
          },
        );
      },
    );
  }

  Widget buildBottomBarButton(
    IconData icon,
    String label,
    VoidCallback? onTap, {
    bool isDestructive = false,
  }) {
    final isEnabled = onTap != null;

    Color getButtonColor() {
      if (!isEnabled) return const Color(0xFFCBD5E0);
      if (isDestructive) return const Color(0xFFE53E3E);
      return const Color(0xFF3182CE);
    }

    Color getTextColor() {
      if (!isEnabled) return const Color(0xFFA0AEC0);
      if (isDestructive) return const Color(0xFFE53E3E);
      return const Color(0xFF3182CE);
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        splashColor: isEnabled
            ? (isDestructive
                ? const Color(0xFFE53E3E).withValues(alpha: 0.1)
                : const Color(0xFF3182CE).withValues(alpha: 0.1))
            : Colors.transparent,
        highlightColor: isEnabled
            ? (isDestructive
                ? const Color(0xFFE53E3E).withValues(alpha: 0.05)
                : const Color(0xFF3182CE).withValues(alpha: 0.05))
            : Colors.transparent,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: isEnabled
                      ? getButtonColor().withValues(alpha: 0.1)
                      : const Color(0xFFF7FAFC),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  color: getButtonColor(),
                  size: 20,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: getTextColor(),
                  letterSpacing: 0.3,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildEditModeBottomBar({
    required BuildContext context,
    required String? currentFolderId,
    required VoidCallback onMoveComplete,
    required VoidCallback onExitEditMode,
  }) {
    this.onExitEditMode = onExitEditMode;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF000000).withValues(alpha: 0.08),
            offset: const Offset(0, -2),
            blurRadius: 16,
            spreadRadius: 0,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Container(
          height: 80,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Expanded(
                child: buildBottomBarButton(
                  Icons.share_rounded,
                  'Share',
                  selectedFileIds.isNotEmpty
                      ? () => shareSelected(context)
                      : null,
                ),
              ),
              Expanded(
                child: buildBottomBarButton(
                  Icons.content_copy_rounded,
                  'Copy',
                  (selectedFileIds.isNotEmpty || selectedFolderIds.isNotEmpty)
                      ? () => copySelected(context)
                      : null,
                ),
              ),
              Expanded(
                child: buildBottomBarButton(
                  Icons.drive_file_move_rounded,
                  'Move',
                  (selectedFileIds.isNotEmpty || selectedFolderIds.isNotEmpty)
                      ? () =>
                          moveSelected(context, currentFolderId, onMoveComplete)
                      : null,
                ),
              ),
              Expanded(
                child: buildBottomBarButton(
                  Icons.archive_rounded,
                  'Zip',
                  (selectedFileIds.isNotEmpty || selectedFolderIds.isNotEmpty)
                      ? () => zipSelected(context, currentFolderId)
                      : null,
                ),
              ),
              Expanded(
                child: buildBottomBarButton(
                  Icons.delete_rounded,
                  'Delete',
                  (selectedFileIds.isNotEmpty || selectedFolderIds.isNotEmpty)
                      ? () => deleteSelected(context)
                      : null,
                  isDestructive: true,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
