import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../modules/File/presentation/application/file_cubit/file_cubit.dart';

/// Widget để xử lý việc chọn và lưu file
class FilePickerWidget {
  /// Chọn và lưu file từ thiết bị
  static Future<void> pickAndSaveFiles(BuildContext context) async {
    try {
      // Chọn file từ thiết bị
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: FileType.any,
      );

      // Xử lý kết quả
      if (result != null && result.files.isNotEmpty && context.mounted) {
        // Lưu từng file đã chọn
        for (var file in result.files) {
          if (file.path != null) {
            try {
              await context.read<FileCubit>().saveFile(File(file.path!));
            } catch (e) {
              // Bỏ qua lỗi
            }
          }
        }
      }
    } catch (e) {
      // Bỏ qua lỗi
    }
  }

  /// Chỉ chọn file từ thiết bị, không lưu
  static Future<List<PlatformFile>?> pickFiles(
      {bool allowMultiple = true}) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: allowMultiple,
        type: FileType.any,
      );

      if (result != null && result.files.isNotEmpty) {
        return result.files;
      }
    } catch (e) {
      // Bỏ qua lỗi
    }
    return null;
  }
}
