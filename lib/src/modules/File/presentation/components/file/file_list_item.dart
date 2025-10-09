import 'dart:convert';
import 'dart:io';
import 'package:open_filex/open_filex.dart';
import 'package:flutter/material.dart';
import '../../../../../core/data/local/hive/models/file_model.dart';
import '../utils/file_icon_helper.dart';
import '../../../../../common/dialogs/custom_alert_dialog.dart';

class FileListItem extends StatelessWidget {
  final FileModel file;
  final Function(FileModel) onTap;
  final Function(FileModel) onMoreTap;
  final bool isEditMode;
  final bool isSelected;
  final VoidCallback? onCheckboxTap;
  final VoidCallback? onDelete;
  final VoidCallback? onEdit;

  const FileListItem({
    super.key,
    required this.file,
    required this.onTap,
    required this.onMoreTap,
    this.isEditMode = false,
    this.isSelected = false,
    this.onCheckboxTap,
    this.onDelete,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final fileIcon = FileIconHelper.getIconForFile(file);
    final fileColor = FileIconHelper.getColorForFile(file);
    final formattedDate = FileIconHelper.formatDate(file.createdAt);
    final formattedSize = FileIconHelper.formatFileSize(file.size);
    final isImage = fileIcon == Icons.image;

    return Dismissible(
      key: Key(file.id),
      direction: DismissDirection.endToStart,
      background: Container(),
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        color: Colors.redAccent,
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (direction) async {
        return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => CustomAlertDialog(
            titleWidget: Center(
              child: const Text(
                'Delete File',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18),
              ),
            ),
            contentWidget: const Text(
              textAlign: TextAlign.center,
              'Are you sure you want to delete this file? This action cannot be undone.',
              style: TextStyle(fontSize: 16),
            ),
            hasCloseButton: true,
            hasOKButton: true,
            closeButtonText: 'Cancel',
            okButtonText: 'Delete',
            okButtonColor: Colors.red,
            onCloseButtonPressed: () => Navigator.of(dialogContext).pop(false),
            onOKButtonPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        );
      },
      onDismissed: (direction) {
        if (direction == DismissDirection.endToStart) {
          onDelete?.call();
        }
      },
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: isEditMode ? onCheckboxTap : () => _openPreview(context),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              if (isEditMode)
                Container(
                  width: 24,
                  height: 24,
                  margin: const EdgeInsets.only(right: 12),
                  decoration: BoxDecoration(
                    color: isSelected ? Colors.blue : Colors.white,
                    border: Border.all(
                      color: isSelected ? Colors.blue : Colors.grey,
                      width: 2,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: isSelected
                      ? const Icon(Icons.check, size: 16, color: Colors.white)
                      : null,
                ),
              _buildFilePreview(isImage, fileIcon, fileColor),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      file.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$formattedSize • $formattedDate',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.more_vert,
                  color: Colors.grey,
                ),
                onPressed: () => onMoreTap(file),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilePreview(bool isImage, IconData fileIcon, Color fileColor) {
    // Prefer local file preview if available
    if (isImage && ((file.originalPath ?? '').isNotEmpty)) {
      final f = File(file.originalPath!);
      if (f.existsSync()) {
        return Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 2,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.file(
              f,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return _buildFileIcon(fileIcon, fileColor);
              },
            ),
          ),
        );
      }
    }

    if (isImage && file.base64Data.isNotEmpty) {
      try {
        final imageBytes = base64Decode(file.base64Data);
        return Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 2,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.memory(
              imageBytes,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return _buildFileIcon(fileIcon, fileColor);
              },
            ),
          ),
        );
      } catch (e) {
        return _buildFileIcon(fileIcon, fileColor);
      }
    } else {
      return _buildFileIcon(fileIcon, fileColor);
    }
  }

  Widget _buildFileIcon(IconData fileIcon, Color fileColor) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: fileColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: fileColor.withValues(alpha: 0.2),
          width: 1.5,
        ),
      ),
      child: Stack(
        children: [
          Center(
            child: Icon(
              fileIcon,
              color: fileColor,
              size: 24,
            ),
          ),
          Positioned(
            right: 0,
            top: 0,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: fileColor.withValues(alpha: 0.2),
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(8),
                  bottomLeft: Radius.circular(4),
                ),
              ),
              child: Text(
                file.extension.toUpperCase(),
                style: TextStyle(
                  color: fileColor,
                  fontSize: 8,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openPreview(BuildContext context) {
    // If it's an image, try to show in-app preview first
    final isImage = FileIconHelper.getIconForFile(file) == Icons.image;
    final path = file.originalPath ?? '';

    if (isImage) {
      final exists = path.isNotEmpty && File(path).existsSync();
      if (exists) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => Scaffold(
              appBar: AppBar(title: Text(file.name)),
              body: Center(
                child: Image.file(
                  File(path),
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
        );
        return;
      }

      if (file.base64Data.isNotEmpty) {
        try {
          final bytes = base64Decode(file.base64Data);
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => Scaffold(
                appBar: AppBar(title: Text(file.name)),
                body: Center(
                  child: Image.memory(
                    bytes,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          );
          return;
        } catch (_) {}
      }
    }

    // Fallback: open with external app if local path exists
    if (path.isNotEmpty && File(path).existsSync()) {
      OpenFilex.open(path);
      return;
    }

    // Last resort: notify
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text(
              'Không thể mở file: chưa có nội dung hoặc đường dẫn không hợp lệ')),
    );
  }
}
