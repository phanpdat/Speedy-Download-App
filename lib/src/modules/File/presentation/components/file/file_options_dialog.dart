import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:archive/archive.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:uuid/uuid.dart';
import '../../../../../common/dialogs/custom_alert_dialog.dart';
import '../../../../../common/services/clipboard_service.dart';
import '../../../../../core/data/local/hive/models/file_model.dart';
import '../../../../../core/data/local/hive/models/folder_model.dart';
import '../../application/file_cubit/file_cubit.dart';
import '../../application/folder_cubit/folder_cubit.dart';
import 'file_extension_dialog.dart';
import 'file_move_dialog.dart';

class FileOptionsDialog extends StatelessWidget {
  final FileModel file;
  final Function(FileModel) onOpenFile;
  final String? currentFolderId;

  const FileOptionsDialog({
    super.key,
    required this.file,
    required this.onOpenFile,
    this.currentFolderId,
  });

  @override
  Widget build(BuildContext context) {
    final options = [
      if (["zip", "rar", "7z"].contains(file.extension.toLowerCase()))
        {
          'title': 'Extract File',
          'icon': Icons.unarchive_rounded,
          'color': const Color(0xFF38A169),
          'onTap': () async {
            await _extractZipFile(context, file, currentFolderId);
          }
        },
      {
        'title': 'Rename',
        'icon': Icons.edit_rounded,
        'color': const Color(0xFF3182CE),
        'onTap': () {
          _showRenameDialog(context, file);
        }
      },
      {
        'title': 'Change File Extension',
        'icon': Icons.transform_rounded,
        'color': const Color(0xFF9F7AEA),
        'onTap': () {
          _showChangeExtensionDialog(context, file);
        }
      },
      {
        'title': 'Move to Folder',
        'icon': Icons.drive_file_move_rounded,
        'color': const Color(0xFF319795),
        'onTap': () {
          _showMoveFileDialog(context, file, currentFolderId);
        }
      },
      {
        'title': 'Share/Open with...',
        'icon': Icons.share_rounded,
        'color': const Color(0xFF4299E1),
        'onTap': () async {
          await _shareFile(context, file);
        }
      },
      if (!["zip", "rar", "7z"].contains(file.extension.toLowerCase()))
        {
          'title': 'Archive (Zip)',
          'icon': Icons.archive_rounded,
          'color': const Color(0xFFED8936),
          'onTap': () async {
            await _zipFile(context, file, currentFolderId);
          }
        },
      {
        'title': 'Upload to iCloud Drive',
        'icon': Icons.cloud_upload_rounded,
        'color': const Color(0xFF4A5568),
        'onTap': () {},
      },
      {
        'title': 'Copy',
        'icon': Icons.content_copy_rounded,
        'color': const Color(0xFF2D3748),
        'onTap': () {
          _copyFile(context, file);
        }
      },
      {
        'title': 'Delete',
        'icon': Icons.delete_rounded,
        'color': const Color(0xFFE53E3E),
        'isDestructive': true,
        'onTap': () async {
          await _deleteFile(context, file);
        }
      },
    ];

    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
              child: Text(
                file.name,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2D3748),
                  letterSpacing: 0.5,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
            // Divider
            Container(
              height: 1,
              margin: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    const Color(0xFFE2E8F0),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            // Options
            ...options.asMap().entries.map((entry) {
              final option = entry.value;
              final bool isDestructive = option['isDestructive'] == true;
              final IconData icon = option['icon'] as IconData;
              final Color color = option['color'] as Color;
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () async {
                      Navigator.pop(context);
                      await (option['onTap'] as Function)();
                    },
                    borderRadius: BorderRadius.circular(12),
                    splashColor: color.withValues(alpha: 0.1),
                    highlightColor: color.withValues(alpha: 0.05),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 5),
                      child: Row(
                        children: [
                          // Icon container
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              icon,
                              color: color,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 16),
                          // Title
                          Expanded(
                            child: Text(
                              option['title'] as String,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                color: isDestructive
                                    ? const Color(0xFFE53E3E)
                                    : const Color(0xFF2D3748),
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 10),
            // Cancel button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SizedBox(
                width: double.infinity,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.deepPurpleAccent, Colors.purple],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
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
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

void _showRenameDialog(BuildContext context, FileModel file) {
  final TextEditingController controller = TextEditingController();
  final formKey = GlobalKey<FormState>();
  final lastDotIndex = file.name.lastIndexOf('.');
  final nameWithoutExt =
      lastDotIndex != -1 ? file.name.substring(0, lastDotIndex) : file.name;
  final extension = lastDotIndex != -1 ? file.name.substring(lastDotIndex) : '';
  controller.text = nameWithoutExt;

  showDialog(
    context: context,
    barrierDismissible: true,
    builder: (context) => Dialog(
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
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.edit_outlined,
                    color: Colors.blue,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Rename file',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.white
                              : Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Enter new name for your file',
                        style: TextStyle(
                          fontSize: 14,
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.white70
                              : Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'File name',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white70
                          : Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: controller,
                    autofocus: true,
                    style: TextStyle(
                      fontSize: 16,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white
                          : Colors.black87,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Enter file name...',
                      hintStyle: TextStyle(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white38
                            : Colors.black38,
                      ),
                      filled: true,
                      fillColor: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white.withValues(alpha: 0.05)
                          : Colors.grey.withValues(alpha: 0.08),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: Colors.blue,
                          width: 2,
                        ),
                      ),
                      errorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: Colors.red,
                          width: 1,
                        ),
                      ),
                      focusedErrorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: Colors.red,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      suffixText: extension,
                      suffixStyle: TextStyle(
                        fontSize: 16,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.white54
                            : Colors.black54,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter the file name';
                      }
                      if (value.contains('/') || value.contains('\\')) {
                        return 'File name cannot contain / or \\';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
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
                    child: Text(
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
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.deepPurpleAccent, Colors.purple],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ElevatedButton(
                      onPressed: () async {
                        if (formKey.currentState!.validate()) {
                          final newName = '${controller.text}$extension';
                          final updatedFile = file.copyWith(name: newName);
                          try {
                            EasyLoading.show(status: '');

                            await context.read<FileCubit>().deleteFile(file.id);
                            if (context.mounted) {
                              await context
                                  .read<FileCubit>()
                                  .updateFileName(updatedFile);
                            }

                            EasyLoading.dismiss();
                            if (context.mounted) {
                              Navigator.pop(context);
                            }
                          } catch (e) {
                            EasyLoading.dismiss();
                          }
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Save',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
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

void _showChangeExtensionDialog(BuildContext context, FileModel file) {
  showDialog(
    context: context,
    builder: (context) => FileExtensionDialog(file: file),
  );
}

void _showMoveFileDialog(
    BuildContext context, FileModel file, String? currentFolderId) {
  showDialog(
    context: context,
    builder: (context) => FileMoveDialog(
      file: file,
      currentFolderId: currentFolderId,
    ),
  );
}

Future<void> _deleteFile(BuildContext context, FileModel file) async {
  showDialog(
    context: context,
    builder: (BuildContext context) {
      return CustomAlertDialog(
        titleWidget: Center(
          child: const Text(
            'Delete file',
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
            'Are you sure you want to delete this file?',
            style: TextStyle(fontSize: 17),
          ),
        ),
        hasCloseButton: true,
        hasOKButton: true,
        onOKButtonPressed: () async {
          await context.read<FileCubit>().deleteFile(file.id);
          if (context.mounted) {
            Navigator.of(context).pop();
          }
        },
      );
    },
  );
}

Future<void> _shareFile(BuildContext context, FileModel file) async {
  try {
    EasyLoading.show(status: '');

    final bytes = base64Decode(file.base64Data);
    final tempDir = await getTemporaryDirectory();
    final tempFile = File('${tempDir.path}/${file.name}');
    await tempFile.writeAsBytes(bytes);

    EasyLoading.dismiss();

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(tempFile.path)],
        subject: 'UnZip App',
        text: 'Share file ${file.name}',
      ),
    );
  } catch (e) {
    EasyLoading.dismiss();
  }
}

Future<void> _zipFile(
    BuildContext context, FileModel file, String? currentFolderId) async {
  try {
    EasyLoading.show(status: '');

    final bytes = base64Decode(file.base64Data);

    final archive = Archive();
    final lastDot = file.name.lastIndexOf('.');
    final folderName =
        lastDot != -1 ? file.name.substring(0, lastDot) : file.name;
    archive.addFile(ArchiveFile('$folderName/', 0, []));
    archive.addFile(
      ArchiveFile('$folderName/${file.name}', bytes.length, bytes),
    );

    final zipData = ZipEncoder().encode(archive);

    final zipName = '${file.name}.zip';

    if (context.mounted) {
      final tempDir = await getTemporaryDirectory();
      final tempFile = File('${tempDir.path}/$zipName');
      await tempFile.writeAsBytes(zipData);

      final zipFile = await context.read<FileCubit>().saveFile(tempFile);

      if (currentFolderId != null && context.mounted) {
        await context.read<FolderCubit>().addFileToFolder(
              currentFolderId,
              zipFile.id,
            );
      }
    }
    EasyLoading.dismiss();
  } catch (e) {
    EasyLoading.dismiss();
  }
}

Future<void> _extractZipFile(
    BuildContext context, FileModel file, String? currentFolderId) async {
  try {
    EasyLoading.show(status: '');
    final fileCubit = context.read<FileCubit>();
    final folderCubit = context.read<FolderCubit>();

    final bytes = base64Decode(file.base64Data);
    final archive = ZipDecoder().decodeBytes(bytes);

    final uuid = const Uuid();
    final folderMap = <String, String>{}; // path -> folderId

    // Không tạo folder gốc, extract trực tiếp vào currentFolderId
    folderMap[''] = currentFolderId ?? '';

    for (final archiveFile in archive) {
      final path = archiveFile.name;
      final parts = path.split('/').where((part) => part.isNotEmpty).toList();

      if (archiveFile.isFile && parts.isNotEmpty) {
        // Tạo các folder cha nếu chưa có
        String currentPath = '';
        for (int i = 0; i < parts.length - 1; i++) {
          final folderName = parts[i];
          final newPath =
              currentPath.isEmpty ? folderName : '$currentPath/$folderName';

          if (!folderMap.containsKey(newPath)) {
            final parentId = folderMap[currentPath];
            final folderId = uuid.v4();

            await folderCubit.createFolderModel(FolderModel(
              id: folderId,
              name: folderName,
              createdAt: DateTime.now(),
              fileIds: [],
              parentFolderId: parentId?.isEmpty == true ? null : parentId,
            ));

            folderMap[newPath] = folderId;
          }
          currentPath = newPath;
        }

        // Tạo file và gán vào folder cuối
        final fileName = parts.last;
        final parentPath = parts.length > 1
            ? parts.sublist(0, parts.length - 1).join('/')
            : '';
        final parentId = folderMap[parentPath];

        final fileBytes = archiveFile.content as List<int>;
        final newFileModel = FileModel(
          id: '${DateTime.now().millisecondsSinceEpoch}_${uuid.v4()}',
          name: fileName,
          extension: fileName.contains('.') ? fileName.split('.').last : '',
          size: fileBytes.length,
          base64Data: base64Encode(fileBytes),
          createdAt: DateTime.now(),
        );

        await fileCubit.saveFileModel(newFileModel);

        if (parentId != null && parentId.isNotEmpty) {
          await folderCubit.addFileToFolder(parentId, newFileModel.id);
        }
      } else if (!archiveFile.isFile) {
        // Xử lý folder rỗng
        String folderPath =
            path.endsWith('/') ? path.substring(0, path.length - 1) : path;

        if (folderPath.isNotEmpty && !folderMap.containsKey(folderPath)) {
          final folderParts =
              folderPath.split('/').where((part) => part.isNotEmpty).toList();

          String currentPath = '';
          for (int i = 0; i < folderParts.length; i++) {
            final folderName = folderParts[i];
            final newPath =
                currentPath.isEmpty ? folderName : '$currentPath/$folderName';

            if (!folderMap.containsKey(newPath)) {
              final parentId = folderMap[currentPath];
              final folderId = uuid.v4();

              await folderCubit.createFolderModel(FolderModel(
                id: folderId,
                name: folderName,
                createdAt: DateTime.now(),
                fileIds: [],
                parentFolderId: parentId?.isEmpty == true ? null : parentId,
              ));

              folderMap[newPath] = folderId;
            }
            currentPath = newPath;
          }
        }
      }
    }

    EasyLoading.dismiss();
  } catch (e) {
    EasyLoading.dismiss();
    // Handle error
  }
}

void _copyFile(BuildContext context, FileModel file) {
  ClipboardService.copyFile(file);
}
