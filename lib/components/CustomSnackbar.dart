import 'package:flutter/material.dart';

enum SnackbarType { success, error, warning, info }

class CustomSnackbar {
  static void show(
    BuildContext context, {
    required String message,
    SnackbarType type = SnackbarType.success,
    Duration duration = const Duration(seconds: 3),
  }) {
    final _style = _SnackStyle._of(type);

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          duration: duration,
          backgroundColor: Colors.transparent,
          elevation: 0,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          content: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: _style.bg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _style.border, width: 1),
              boxShadow: [
                BoxShadow(
                  color: _style.color.withOpacity(0.2),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                // İkon
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: _style.color.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(_style.icon, color: _style.color, size: 18),
                ),
                const SizedBox(width: 12),

                // Mətn
                Expanded(
                  child: Text(
                    message,
                    style: const TextStyle(
                      color: Colors.black87,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
  }
}

// ─────────────────────────────────────────────
// Style helper
// ─────────────────────────────────────────────

class _SnackStyle {
  final Color color;
  final Color bg;
  final Color border;
  final IconData icon;

  const _SnackStyle({
    required this.color,
    required this.bg,
    required this.border,
    required this.icon,
  });

  factory _SnackStyle._of(SnackbarType type) {
    switch (type) {
      case SnackbarType.success:
        return const _SnackStyle(
          color: Color(0xFF22C55E),
          bg: Color(0xFFF0FDF4),
          border: Color(0xFFBBF7D0),
          icon: Icons.check_circle_rounded,
        );
      case SnackbarType.error:
        return const _SnackStyle(
          color: Color(0xFFEF4444),
          bg: Color(0xFFFFF1F2),
          border: Color(0xFFFFCDD2),
          icon: Icons.error_rounded,
        );
      case SnackbarType.warning:
        return const _SnackStyle(
          color: Color(0xFFF59E0B),
          bg: Color(0xFFFFFBEB),
          border: Color(0xFFFDE68A),
          icon: Icons.warning_rounded,
        );
      case SnackbarType.info:
        return const _SnackStyle(
          color: Color(0xFF3B82F6),
          bg: Color(0xFFEFF6FF),
          border: Color(0xFFBFDBFE),
          icon: Icons.info_rounded,
        );
    }
  }
}
