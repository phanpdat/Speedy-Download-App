import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

enum SnackBarType {
  success,
  error,
  warning,
  info,
}

class SimpleSnackBar {
  static void show(
    BuildContext context, {
    required String message,
    SnackBarType type = SnackBarType.info,
    Duration duration = const Duration(seconds: 3),
    VoidCallback? onActionPressed,
    String? actionText,
  }) {
    final overlay = Overlay.of(context);
    late OverlayEntry overlayEntry;

    overlayEntry = OverlayEntry(
      builder: (context) => _SimpleSnackBarWidget(
        message: message,
        type: type,
        duration: duration,
        onActionPressed: onActionPressed,
        actionText: actionText,
        onDismiss: () => overlayEntry.remove(),
      ),
    );

    overlay.insert(overlayEntry);

    // Auto dismiss after duration
    Future.delayed(duration, () {
      if (overlayEntry.mounted) {
        overlayEntry.remove();
      }
    });
  }

  // Convenience methods
  static void success(
    BuildContext context, {
    required String message,
    Duration duration = const Duration(seconds: 3),
    VoidCallback? onActionPressed,
    String? actionText,
  }) {
    show(
      context,
      message: message,
      type: SnackBarType.success,
      duration: duration,
      onActionPressed: onActionPressed,
      actionText: actionText,
    );
  }

  static void error(
    BuildContext context, {
    required String message,
    Duration duration = const Duration(seconds: 4),
    VoidCallback? onActionPressed,
    String? actionText,
  }) {
    show(
      context,
      message: message,
      type: SnackBarType.error,
      duration: duration,
      onActionPressed: onActionPressed,
      actionText: actionText,
    );
  }

  static void warning(
    BuildContext context, {
    required String message,
    Duration duration = const Duration(seconds: 3),
    VoidCallback? onActionPressed,
    String? actionText,
  }) {
    show(
      context,
      message: message,
      type: SnackBarType.warning,
      duration: duration,
      onActionPressed: onActionPressed,
      actionText: actionText,
    );
  }

  static void info(
    BuildContext context, {
    required String message,
    Duration duration = const Duration(seconds: 3),
    VoidCallback? onActionPressed,
    String? actionText,
  }) {
    show(
      context,
      message: message,
      type: SnackBarType.info,
      duration: duration,
      onActionPressed: onActionPressed,
      actionText: actionText,
    );
  }
}

class _SimpleSnackBarWidget extends StatefulWidget {
  const _SimpleSnackBarWidget({
    required this.message,
    required this.type,
    required this.duration,
    this.onActionPressed,
    this.actionText,
    required this.onDismiss,
  });

  final String message;
  final SnackBarType type;
  final Duration duration;
  final VoidCallback? onActionPressed;
  final String? actionText;
  final VoidCallback onDismiss;

  @override
  State<_SimpleSnackBarWidget> createState() => _SimpleSnackBarWidgetState();
}

class _SimpleSnackBarWidgetState extends State<_SimpleSnackBarWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutBack,
    ));

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    ));

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Color _getBackgroundColor() {
    switch (widget.type) {
      case SnackBarType.success:
        return const Color(0xFF4CAF50);
      case SnackBarType.error:
        return const Color(0xFFF44336);
      case SnackBarType.warning:
        return const Color(0xFFFF9800);
      case SnackBarType.info:
        return const Color(0xFF2196F3);
    }
  }

  IconData _getIcon() {
    switch (widget.type) {
      case SnackBarType.success:
        return Icons.check_circle_rounded;
      case SnackBarType.error:
        return Icons.error_rounded;
      case SnackBarType.warning:
        return Icons.warning_rounded;
      case SnackBarType.info:
        return Icons.info_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: MediaQuery.of(context).padding.bottom + 20.h,
      left: 16.w,
      right: 16.w,
      child: SlideTransition(
        position: _slideAnimation,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Material(
            color: Colors.transparent,
            child: Container(
              decoration: BoxDecoration(
                color: _getBackgroundColor(),
                borderRadius: BorderRadius.circular(12.r),
                boxShadow: [
                  BoxShadow(
                    color: _getBackgroundColor().withOpacity(0.3),
                    blurRadius: 15.r,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Padding(
                padding: EdgeInsets.all(16.w),
                child: Row(
                  children: [
                    // Icon
                    Container(
                      width: 32.w,
                      height: 32.w,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(16.r),
                      ),
                      child: Icon(
                        _getIcon(),
                        color: Colors.white,
                        size: 18.sp,
                      ),
                    ),

                    SizedBox(width: 12.w),

                    // Message
                    Expanded(
                      child: Text(
                        widget.message,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w500,
                          height: 1.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),

                    // Action button
                    if (widget.onActionPressed != null &&
                        widget.actionText != null) ...[
                      SizedBox(width: 8.w),
                      GestureDetector(
                        onTap: () {
                          widget.onActionPressed?.call();
                          _dismiss();
                        },
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          child: Text(
                            widget.actionText!,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],

                    SizedBox(width: 8.w),

                    // Close button
                    GestureDetector(
                      onTap: _dismiss,
                      child: Container(
                        width: 20.w,
                        height: 20.w,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: Icon(
                          Icons.close_rounded,
                          color: Colors.white,
                          size: 14.sp,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _dismiss() async {
    await _animationController.reverse();
    widget.onDismiss();
  }
}

// Extension for easy usage
extension SimpleSnackBarExtension on BuildContext {
  void showSuccessSnackBar({
    required String message,
    Duration duration = const Duration(seconds: 3),
    VoidCallback? onActionPressed,
    String? actionText,
  }) {
    SimpleSnackBar.success(
      this,
      message: message,
      duration: duration,
      onActionPressed: onActionPressed,
      actionText: actionText,
    );
  }

  void showErrorSnackBar({
    required String message,
    Duration duration = const Duration(seconds: 4),
    VoidCallback? onActionPressed,
    String? actionText,
  }) {
    SimpleSnackBar.error(
      this,
      message: message,
      duration: duration,
      onActionPressed: onActionPressed,
      actionText: actionText,
    );
  }

  void showWarningSnackBar({
    required String message,
    Duration duration = const Duration(seconds: 3),
    VoidCallback? onActionPressed,
    String? actionText,
  }) {
    SimpleSnackBar.warning(
      this,
      message: message,
      duration: duration,
      onActionPressed: onActionPressed,
      actionText: actionText,
    );
  }

  void showInfoSnackBar({
    required String message,
    Duration duration = const Duration(seconds: 3),
    VoidCallback? onActionPressed,
    String? actionText,
  }) {
    SimpleSnackBar.info(
      this,
      message: message,
      duration: duration,
      onActionPressed: onActionPressed,
      actionText: actionText,
    );
  }
}
