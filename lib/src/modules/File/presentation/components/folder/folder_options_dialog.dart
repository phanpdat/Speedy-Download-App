import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'dart:io';
import 'dart:convert';
import 'package:archive/archive.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import '../../../../../common/dialogs/custom_alert_dialog.dart';
import '../../../../../common/widgets/button_widget.dart';
import '../../../../../common/services/clipboard_service.dart';
import '../../../../../core/data/local/hive/models/file_model.dart';
import '../../../../../core/data/local/hive/models/folder_model.dart';
import '../../application/folder_cubit/folder_cubit.dart';
import '../../application/file_cubit/file_cubit.dart';
import 'folder_move_dialog.dart';
import 'package:collection/collection.dart';

class FolderOptionsDialog extends StatelessWidget {
  final FolderModel folder;
  final String? parentFolderId;

  const FolderOptionsDialog({
    super.key,
    required this.folder,
    this.parentFolderId,
  });

  @override
  Widget build(BuildContext context) {
    final options = [
      {
        'title': 'Rename',
        'icon': Icons.edit_rounded,
        'color': const Color(0xFF3182CE),
        'onTap': () {
          _showRenameDialog(context, folder);
        }
      },
      {
        'title': 'Move to Folder',
        'icon': Icons.drive_file_move_rounded,
        'color': const Color(0xFF319795),
        'onTap': () {
          _showMoveFolderDialog(context, folder);
        }
      },
      {
        'title': 'Share/Open with...',
        'icon': Icons.share_rounded,
        'color': const Color(0xFF4299E1),
        'onTap': () {
          _shareFolder(context, folder);
        }
      },
      {
        'title': 'Archive (Zip)',
        'icon': Icons.archive_rounded,
        'color': const Color(0xFFED8936),
        'onTap': () {
          _zipFolder(context, folder);
        }
      },
      {
        'title': 'Upload to iCloud Drive',
        'icon': Icons.cloud_upload_rounded,
        'color': const Color(0xFF4A5568),
        'onTap': () {
          _uploadToiCloudDrive(context, folder);
        }
      },
      {
        'title': 'Copy',
        'icon': Icons.content_copy_rounded,
        'color': const Color(0xFF2D3748),
        'onTap': () {
          _copyFolder(context, folder);
        }
      },
      {
        'title': 'Delete',
        'icon': Icons.delete_rounded,
        'color': const Color(0xFFE53E3E),
        'isDestructive': true,
        'onTap': () async {
          await _deleteFolder(context, folder);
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
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
              child: Text(
                folder.name,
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
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () async {
                      Navigator.pop(context);
                      await (option['onTap'] as Function)();
                    },
                    borderRadius: BorderRadius.circular(12),
                    splashColor: color.withValues(alpha: 0.10),
                    highlightColor: color.withValues(alpha: 0.06),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 3),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Icon container
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.13),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Center(
                              child: Icon(
                                icon,
                                color: color,
                                size: 24,
                              ),
                            ),
                          ),
                          const SizedBox(width: 18),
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
                                letterSpacing: 0.2,
                              ),
                              textAlign: TextAlign.left,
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
                      colors: [Colors.deepPurple, Colors.deepPurpleAccent],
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

  void _showRenameDialog(BuildContext context, FolderModel folder) {
    final TextEditingController controller =
        TextEditingController(text: folder.name);
    final formKey = GlobalKey<FormState>();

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
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          'Rename Folder',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color:
                                Theme.of(context).brightness == Brightness.dark
                                    ? Colors.white
                                    : Colors.black87,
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
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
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
                        hintText: 'New folder name...',
                        hintStyle: TextStyle(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.white38
                              : Colors.black38,
                        ),
                        filled: true,
                        fillColor:
                            Theme.of(context).brightness == Brightness.dark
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
                            width: 1,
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
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter a folder name';
                        }
                        if (value.contains('/') || value.contains('\\')) {
                          return 'Folder name cannot contain / or \\';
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
                            color:
                                Theme.of(context).brightness == Brightness.dark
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
                            final newName = controller.text.trim();
                            folder = folder.copyWith(name: newName);
                            try {
                              showDialog(
                                context: context,
                                barrierDismissible: false,
                                builder: (context) => Center(
                                  child: Container(
                                    padding: const EdgeInsets.all(24),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? const Color(0xFF1C1C1E)
                                          : Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              );

                              await context
                                  .read<FolderCubit>()
                                  .updateFolder(folder);

                              if (context.mounted) {
                                Navigator.pop(context);
                                Navigator.pop(context);
                              }
                            } catch (e) {
                              if (context.mounted) {
                                Navigator.pop(context);
                              }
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
                        child: const Text(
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

  void _showMoveFolderDialog(BuildContext context, FolderModel folder) {
    showDialog(
      context: context,
      builder: (context) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: context.read<FolderCubit>()),
        ],
        child: FolderMoveDialog(
          folder: folder,
          currentFolderId: parentFolderId,
        ),
      ),
    );
  }

  void _shareFolder(BuildContext context, FolderModel folder) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: Center(
            child: Text(
              'Share folder',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          content: Text(
              'Please convert the folder into a zip file before sharing',
              textAlign: TextAlign.center),
          actions: <Widget>[
            Center(
              child: ButtonWidget(
                title: "OK",
                onTextButtonPressed: () {
                  Navigator.of(context).pop();
                },
              ),
            ),
          ],
        );
      },
    );
  }

  void _zipFolder(BuildContext context, FolderModel folder) async {
    try {
      EasyLoading.show(status: '');

      final folderCubit = context.read<FolderCubit>();
      final fileCubit = context.read<FileCubit>();

      // Lấy toàn bộ folder và file
      final allFolders = folderCubit.state.maybeWhen(
        loaded: (folders) => folders,
        orElse: () => <FolderModel>[],
      );
      final allFiles = fileCubit.state.maybeWhen(
        loaded: (files) => files,
        orElse: () => <FileModel>[],
      );

      final archive = Archive();

      // Đệ quy thêm folder và nội dung vào archive
      Future<void> addFolderToArchive(
          FolderModel currentFolder, String parentPath) async {
        // Tạo path cho folder hiện tại
        final folderPath = parentPath.isEmpty
            ? currentFolder.name
            : '$parentPath/${currentFolder.name}';

        // Tạo folder rỗng trong archive
        archive.addFile(ArchiveFile('$folderPath/', 0, []));

        // Thêm file trong folder hiện tại
        for (final fileId in currentFolder.fileIds) {
          final file = allFiles.firstWhereOrNull((f) => f.id == fileId);
          if (file != null) {
            final bytes = base64Decode(file.base64Data);
            archive.addFile(
                ArchiveFile('$folderPath/${file.name}', bytes.length, bytes));
          }
        }

        // Đệ quy thêm folder con
        final subFolders = allFolders
            .where((f) => f.parentFolderId == currentFolder.id)
            .toList();
        for (final subFolder in subFolders) {
          await addFolderToArchive(subFolder, folderPath);
        }
      }

      // Nén từ folder gốc (tạo folder cha bao ngoài với tên folder gốc)
      await addFolderToArchive(folder, '');

      final zipEncoder = ZipEncoder();
      final zipData = zipEncoder.encode(archive);

      final tempDir = await getTemporaryDirectory();
      final zipFile = File('${tempDir.path}/${folder.name}.zip');
      await zipFile.writeAsBytes(zipData);

      final zipFileModel = FileModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: '${folder.name}.zip',
        extension: 'zip',
        size: zipData.length,
        base64Data: base64Encode(zipData),
        createdAt: DateTime.now(),
      );

      await fileCubit.saveFileModel(zipFileModel);
      EasyLoading.dismiss();
    } catch (e) {
      EasyLoading.dismiss();
      // Handle error
    }
  }

  void _uploadToiCloudDrive(BuildContext context, FolderModel folder) {
    //
  }

  void _copyFolder(BuildContext context, FolderModel folder) {
    ClipboardService.copyFolder(folder);
  }

  Future<void> _deleteFolder(BuildContext context, FolderModel folder) async {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return CustomAlertDialog(
          titleWidget: Center(
            child: const Text(
              'Delete Folder',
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
              'Are you sure you want to delete this folder?',
              style: TextStyle(fontSize: 17),
            ),
          ),
          hasCloseButton: true,
          hasOKButton: true,
          onOKButtonPressed: () async {
            await context.read<FolderCubit>().deleteFolder(folder.id);
            if (context.mounted) {
              Navigator.of(context).pop();
            }
          },
        );
      },
    );
  }
}
