import 'package:flutter/material.dart';
import '../../../../../core/data/local/hive/models/folder_model.dart';
import '../utils/file_icon_helper.dart';
import '../../../../../common/dialogs/custom_alert_dialog.dart';

class FolderListItem extends StatelessWidget {
  final FolderModel folder;
  final VoidCallback onTap;
  final Function(FolderModel)? onMoreTap;
  final int subFolderCount;
  final bool isEditMode;
  final bool isSelected;
  final VoidCallback? onCheckboxTap;
  final VoidCallback? onDelete;
  final VoidCallback? onEdit;

  const FolderListItem({
    super.key,
    required this.folder,
    required this.onTap,
    this.onMoreTap,
    this.subFolderCount = 0,
    this.isEditMode = false,
    this.isSelected = false,
    this.onCheckboxTap,
    this.onDelete,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final formattedDate = FileIconHelper.formatDate(folder.createdAt);
    final fileCount = folder.fileIds.length;
    final totalItems = fileCount + subFolderCount;
    final itemText = totalItems == 1 ? '1 item' : '$totalItems items';

    return Dismissible(
      key: Key(folder.id),
      direction: DismissDirection.endToStart,
      background: Container(),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          onEdit?.call();
          return false;
        } else {
          return await showDialog<bool>(
            context: context,
            builder: (dialogContext) => CustomAlertDialog(
              titleWidget: Center(
                child: const Text(
                  'Delete Folder',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18),
                ),
              ),
              contentWidget: const Text(
                textAlign: TextAlign.center,
                'Are you sure you want to delete this folder? This action cannot be undone.',
                style: TextStyle(fontSize: 16),
              ),
              hasCloseButton: true,
              hasOKButton: true,
              closeButtonText: 'Cancel',
              okButtonText: 'Delete',
              okButtonColor: Colors.red,
              onCloseButtonPressed: () =>
                  Navigator.of(dialogContext).pop(false),
              onOKButtonPressed: () => Navigator.of(dialogContext).pop(true),
            ),
          );
        }
      },
      onDismissed: (direction) {
        if (direction == DismissDirection.endToStart) {
          onDelete?.call();
        }
      },
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        color: Colors.redAccent,
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: isEditMode ? onCheckboxTap : onTap,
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
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.blueAccent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.folder,
                  color: Colors.blueAccent,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      folder.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          itemText,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          formattedDate,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.more_vert,
                  color: Colors.grey,
                ),
                onPressed: () {
                  if (onMoreTap != null) {
                    onMoreTap!(folder);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
