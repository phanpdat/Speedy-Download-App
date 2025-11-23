import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../../core/data/local/hive/models/file_model.dart';

class FileIconHelper {
  static IconData getIconForFile(FileModel file) {
    final ext = file.extension.toLowerCase();

    if (['jpg', 'jpeg', 'png', 'gif', 'bmp', 'webp'].contains(ext)) {
      return Icons.image;
    } else if (['mp3', 'wav', 'aac', 'ogg', 'flac'].contains(ext)) {
      return Icons.music_note;
    } else if (['mp4', 'mov', 'avi', 'mkv', 'wmv', 'flv'].contains(ext)) {
      return Icons.video_file;
    } else if (['pdf'].contains(ext)) {
      return Icons.picture_as_pdf;
    } else if (['doc', 'docx', 'odt', 'rtf'].contains(ext)) {
      return Icons.description;
    } else if (['xls', 'xlsx', 'csv'].contains(ext)) {
      return Icons.table_chart;
    } else if (['ppt', 'pptx'].contains(ext)) {
      return Icons.slideshow;
    } else if (['zip', 'rar', '7z', 'tar', 'gz'].contains(ext)) {
      return Icons.folder_zip;
    } else if (['txt', 'md'].contains(ext)) {
      return Icons.text_snippet;
    } else if (['html', 'css', 'js', 'json', 'xml'].contains(ext)) {
      return Icons.code;
    }

    return Icons.insert_drive_file;
  }

  static Color getColorForFile(FileModel file) {
    final ext = file.extension.toLowerCase();

    if (['jpg', 'jpeg', 'png', 'gif', 'bmp', 'webp'].contains(ext)) {
      return Colors.green;
    } else if (['mp3', 'wav', 'aac', 'ogg', 'flac'].contains(ext)) {
      return Colors.purple;
    } else if (['mp4', 'mov', 'avi', 'mkv', 'wmv', 'flv'].contains(ext)) {
      return Colors.red;
    } else if (['pdf'].contains(ext)) {
      return Colors.red.shade700;
    } else if (['doc', 'docx', 'odt', 'rtf'].contains(ext)) {
      return Colors.blue.shade700;
    } else if (['xls', 'xlsx', 'csv'].contains(ext)) {
      return Colors.green.shade700;
    } else if (['ppt', 'pptx'].contains(ext)) {
      return Colors.orange;
    } else if (['zip', 'rar', '7z', 'tar', 'gz'].contains(ext)) {
      return Colors.amber.shade700;
    } else if (['txt', 'md'].contains(ext)) {
      return Colors.grey.shade700;
    } else if (['html', 'css', 'js', 'json', 'xml'].contains(ext)) {
      return Colors.indigo;
    }

    return Colors.blue;
  }

  static String formatFileSize(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    } else if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    } else if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    } else {
      return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
    }
  }

  static String formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inSeconds < 60) {
      return '${difference.inSeconds} seconds ago';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} minutes ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} hours ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else if (difference.inDays < 30) {
      return '${(difference.inDays / 7).floor()} weeks ago';
    } else if (difference.inDays < 365) {
      return '${(difference.inDays / 30).floor()} months ago';
    } else {
      return DateFormat('dd/MM/yyyy').format(date);
    }
  }

  static FileType getFileTypeFromExtension(String extension) {
    final ext = extension.toLowerCase();

    if (['mp4', 'avi', 'mov', 'mkv', 'wmv', 'flv', 'webm'].contains(ext)) {
      return FileType.video;
    } else if (['mp3', 'wav', 'aac', 'ogg', 'flac', 'm4a'].contains(ext)) {
      return FileType.audio;
    } else if (['jpg', 'jpeg', 'png', 'gif', 'bmp', 'webp'].contains(ext)) {
      return FileType.image;
    } else if (['pdf', 'doc', 'docx', 'odt', 'rtf', 'txt', 'md']
        .contains(ext)) {
      return FileType.document;
    } else if (['zip', 'rar', '7z', 'tar', 'gz'].contains(ext)) {
      return FileType.archive;
    } else {
      return FileType.other;
    }
  }
}
