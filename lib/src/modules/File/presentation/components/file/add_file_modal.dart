import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import '../../../../../common/services/clipboard_service.dart';
import '../../../../../common/widgets/file_picker_widget.dart';
import '../../application/file_cubit/file_cubit.dart';
import '../../application/folder_cubit/folder_cubit.dart';
import '../../../../../core/data/local/hive/models/file_model.dart';
import '../../../../../core/data/local/hive/models/folder_model.dart';
import '../folder/create_folder_dialog.dart';

class AddFileModal extends StatelessWidget {
  final String? currentFolderId;

  const AddFileModal({
    super.key,
    this.currentFolderId,
  });

  @override
  Widget build(BuildContext context) {
    final options = [
      {
        'title': 'Create New Folder',
        'icon': Icons.folder_rounded,
        'color': const Color(0xFF3182CE),
        'onTap': () {
          _showCreateFolderDialog(context);
        },
        'isAsync': false,
      },
      {
        'title': 'Create Text File',
        'icon': Icons.description_rounded,
        'color': const Color(0xFF38A169),
        'onTap': () {
          _showCreateTextFileDialog(context);
        },
        'isAsync': false,
      },
      {
        'title': 'Import Image',
        'icon': Icons.image_rounded,
        'color': const Color(0xFF9F7AEA),
        'onTap': () {
          //
        },
        'isAsync': false,
      },
      {
        'title': 'Pick from Device',
        'icon': Icons.upload_file_rounded,
        'color': const Color(0xFFED8936),
        'onTap': () async {
          await _pickAndSaveFilesToCurrentFolder(context);
        },
        'isAsync': true,
      },
      {
        'title': 'Transfer File',
        'icon': Icons.swap_horiz_rounded,
        'color': const Color(0xFF319795),
        'onTap': () {
          //
        },
        'isAsync': false,
      },
      {
        'title': 'Paste',
        'icon': Icons.content_paste_rounded,
        'color': const Color(0xFF4299E1),
        'enabled': ClipboardService.hasFile() ||
            ClipboardService.hasFolder() ||
            ClipboardService.hasFiles() ||
            ClipboardService.hasFolders(),
        'onTap': () async {
          await _paste(context);
        },
        'isAsync': true,
      },
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF000000).withValues(alpha: 0.15),
            offset: const Offset(0, -4),
            blurRadius: 24,
            spreadRadius: 0,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFCBD5E0),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
            child: const Text(
              'Add New',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Color(0xFF2D3748),
                letterSpacing: 0.5,
              ),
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
            final index = entry.key;
            final option = entry.value;
            return _buildOptionItem(
                context, option, index == options.length - 1);
          }),

          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildOptionItem(
    BuildContext context,
    Map<String, dynamic> option,
    bool isLast,
  ) {
    final bool enabled = option['enabled'] ?? true;
    final bool isAsync = option['isAsync'] ?? false;
    final IconData icon = option['icon'] as IconData;
    final Color iconColor =
        enabled ? (option['color'] as Color) : const Color(0xFFA0AEC0);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled
              ? () async {
                  if (isAsync) {
                    await (option['onTap'] as Function)();
                    if (context.mounted) {
                      Navigator.pop(context);
                    }
                  } else {
                    Navigator.pop(context);
                    (option['onTap'] as Function)();
                  }
                }
              : null,
          borderRadius: BorderRadius.circular(12),
          splashColor:
              enabled ? iconColor.withValues(alpha: 0.1) : Colors.transparent,
          highlightColor:
              enabled ? iconColor.withValues(alpha: 0.05) : Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                // Icon container
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: enabled
                        ? iconColor.withValues(alpha: 0.1)
                        : const Color(0xFFF7FAFC),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    color: iconColor,
                    size: 22,
                  ),
                ),

                const SizedBox(width: 16),

                // Title
                Expanded(
                  child: Text(
                    option['title'] as String,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: enabled
                          ? const Color(0xFF2D3748)
                          : const Color(0xFFA0AEC0),
                      letterSpacing: 0.3,
                    ),
                  ),
                ),

                // Arrow icon for enabled items
                if (enabled)
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: const Color(0xFFA0AEC0),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showCreateFolderDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => CreateFolderDialog(
        parentFolderId: currentFolderId,
      ),
    );
  }

  void _showCreateTextFileDialog(BuildContext context) {
    final nameController = TextEditingController();
    final contentController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        elevation: 8,
        child: Container(
          width: MediaQuery.of(context).size.width * 0.9,
          constraints: const BoxConstraints(maxWidth: 420),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: Colors.white,
          ),
          padding: const EdgeInsets.all(24),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Center(
                  child: Text(
                    'Create Text File',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2D3748),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Create a new text file with custom content.',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  height: 1,
                  margin: const EdgeInsets.symmetric(vertical: 2),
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
                const SizedBox(height: 18),

                Text(
                  'File Name',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: Color(0xFF2D3748),
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: nameController,
                  decoration: InputDecoration(
                    hintText: 'Enter file name',
                    prefixIcon: const Icon(Icons.text_snippet_outlined),
                    suffixText: '.txt',
                    suffixStyle: TextStyle(
                      color: Colors.grey[600],
                      fontWeight: FontWeight.w500,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          const BorderSide(color: Color(0xFF3182CE), width: 2),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.red),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.red, width: 2),
                    ),
                    filled: true,
                    fillColor: Colors.grey[50],
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter file name';
                    }
                    if (value.contains('/') || value.contains('\\')) {
                      return 'File name cannot contain / or \\';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),

                Text(
                  'Content',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: Color(0xFF2D3748),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: TextFormField(
                    controller: contentController,
                    decoration: InputDecoration(
                      hintText: 'Enter file content here...',
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.all(16),
                      filled: true,
                      fillColor: Colors.grey[50],
                    ),
                    maxLines: 8,
                    minLines: 6,
                  ),
                ),
                const SizedBox(height: 28),

                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.grey[700],
                          side: BorderSide(color: Colors.grey[300]!),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Colors.deepPurpleAccent, Colors.purple],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            if (formKey.currentState!.validate()) {
                              String fileName = nameController.text.trim();
                              if (!fileName.endsWith('.txt')) {
                                fileName += '.txt';
                              }
                              final content = contentController.text;
                              final base64Data =
                                  base64Encode(utf8.encode(content));
                              final fileModel = FileModel(
                                id: DateTime.now()
                                    .millisecondsSinceEpoch
                                    .toString(),
                                name: fileName,
                                extension: 'txt',
                                size: utf8.encode(content).length,
                                base64Data: base64Data,
                                createdAt: DateTime.now(),
                              );
                              await context
                                  .read<FileCubit>()
                                  .saveFileModel(fileModel);

                              if (currentFolderId != null && context.mounted) {
                                await context
                                    .read<FolderCubit>()
                                    .addFileToFolder(
                                      currentFolderId!,
                                      fileModel.id,
                                    );
                              }
                              if (context.mounted) Navigator.pop(context);
                            }
                          },
                          icon: const Icon(Icons.save_outlined),
                          label: const Text(
                            'Create File',
                            style: TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 15),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            elevation: 0,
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
      ),
    );
  }

  Future<void> _pickAndSaveFilesToCurrentFolder(BuildContext context) async {
    try {
      final files = await FilePickerWidget.pickFiles();
      if (files != null && files.isNotEmpty && context.mounted) {
        for (var file in files) {
          try {
            if (file.path != null) {
              final fileModel =
                  await context.read<FileCubit>().saveFile(File(file.path!));

              if (currentFolderId != null && context.mounted) {
                await context.read<FolderCubit>().addFileToFolder(
                      currentFolderId!,
                      fileModel.id,
                    );
              }
            }
          } catch (e) {
            //
          }
        }
      }
    } catch (e) {
      //
    }
  }

  Future<void> _paste(BuildContext context) async {
    final clipboardType = ClipboardService.getItemType();

    switch (clipboardType) {
      case ClipboardItemType.file:
        final copiedFile = ClipboardService.getFile();
        if (copiedFile != null) {
          await _pasteFile(context, copiedFile);
        }
        break;

      case ClipboardItemType.folder:
        final copiedFolder = ClipboardService.getFolder();
        if (copiedFolder != null) {
          await _pasteFolder(context, copiedFolder);
        }
        break;

      case ClipboardItemType.multipleFiles:
        final copiedFiles = ClipboardService.getFiles();
        if (copiedFiles.isNotEmpty) {
          await _pasteMultipleFiles(context, copiedFiles);
        }
        break;

      case ClipboardItemType.multipleFolders:
        final copiedFolders = ClipboardService.getFolders();
        if (copiedFolders.isNotEmpty) {
          await _pasteMultipleFolders(context, copiedFolders);
        }
        break;

      case ClipboardItemType.multipleFilesAndFolders:
        final copiedFiles = ClipboardService.getFiles();
        final copiedFolders = ClipboardService.getFolders();
        if (copiedFiles.isNotEmpty) {
          await _pasteMultipleFiles(context, copiedFiles);
        }
        if (copiedFolders.isNotEmpty && context.mounted) {
          await _pasteMultipleFolders(context, copiedFolders);
        }
        break;

      case ClipboardItemType.none:
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              backgroundColor: const Color(0xFFE53E3E),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              content: const Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Nothing to paste',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              duration: const Duration(seconds: 2),
            ),
          );
        }
        break;
    }
  }

  Future<void> _pasteFile(BuildContext context, FileModel copiedFile) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final bytes = base64Decode(copiedFile.base64Data);
      final tempFile = File('${tempDir.path}/${copiedFile.name}');
      await tempFile.writeAsBytes(bytes);

      if (context.mounted) {
        final fileModel = await context.read<FileCubit>().saveFile(tempFile);

        if (currentFolderId != null && context.mounted) {
          await context.read<FolderCubit>().addFileToFolder(
                currentFolderId!,
                fileModel.id,
              );
        }
      }
    } catch (e) {
      //
    }
  }

  Future<void> _pasteMultipleFiles(
      BuildContext context, List<FileModel> copiedFiles) async {
    try {
      int pastedCount = 0;

      for (final copiedFile in copiedFiles) {
        try {
          final tempDir = await getTemporaryDirectory();
          final bytes = base64Decode(copiedFile.base64Data);
          final tempFile = File('${tempDir.path}/${copiedFile.name}');
          await tempFile.writeAsBytes(bytes);

          if (context.mounted) {
            final fileModel =
                await context.read<FileCubit>().saveFile(tempFile);

            if (currentFolderId != null && context.mounted) {
              await context.read<FolderCubit>().addFileToFolder(
                    currentFolderId!,
                    fileModel.id,
                  );
            }
            pastedCount++;
          }
        } catch (e) {
          //
        }
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xFF4CAF50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Pasted $pastedCount files',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xFFE53E3E),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Error pasting file: ${e.toString()}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _pasteMultipleFolders(
      BuildContext context, List<FolderModel> copiedFolders) async {
    try {
      int pastedCount = 0;

      for (final copiedFolder in copiedFolders) {
        try {
          final uuid = const Uuid();
          final newFolderId = uuid.v4();
          final newFolder = FolderModel(
            id: newFolderId,
            name: copiedFolder.name,
            createdAt: DateTime.now(),
            fileIds: [...copiedFolder.fileIds],
            parentFolderId: currentFolderId,
          );

          if (context.mounted) {
            await context.read<FolderCubit>().createFolderModel(newFolder);
            pastedCount++;
          }
        } catch (e) {
          //
        }
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xFF4CAF50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Pasted $pastedCount folders',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xFFE53E3E),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Error pasting folder: ${e.toString()}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _pasteFolder(
      BuildContext context, FolderModel copiedFolder) async {
    try {
      final uuid = const Uuid();
      final newFolderId = uuid.v4();
      final newFolder = FolderModel(
        id: newFolderId,
        name: copiedFolder.name,
        createdAt: DateTime.now(),
        fileIds: [...copiedFolder.fileIds],
        parentFolderId: currentFolderId,
      );

      if (context.mounted) {
        await context.read<FolderCubit>().createFolderModel(newFolder);
      }
    } catch (e) {
      //
    }
  }
}
