import 'package:flutter/material.dart';

class BottomInfoWidget extends StatelessWidget {
  final double bottomHeight;

  const BottomInfoWidget({super.key, required this.bottomHeight});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: bottomHeight,
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 20),

            // NFC icon + pulse ring
            Stack(
              alignment: Alignment.center,
              children: [
                // Outer ring
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF3B82F6).withOpacity(0.08),
                  ),
                ),
                // Inner circle
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [Color(0xFF3B82F6), Color(0xFF6366F1)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF3B82F6).withOpacity(0.35),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.nfc_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Başlıq
            const Text(
              'Kartı oxudun',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Colors.black87,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 6),

            // Açıqlama
            Text(
              'Kartınızı cihaza yaxınlaşdırın — şəkil avtomatik çəkilib sistemə göndəriləcək',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade500,
                height: 1.5,
              ),
            ),
            const Spacer(),

            // Alt addımlar — 3 nöqtəli flow
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _StepChip(
                  icon: Icons.credit_card_rounded,
                  label: 'Kart',
                  color: const Color(0xFF3B82F6),
                ),
                _Arrow(),
                _StepChip(
                  icon: Icons.camera_alt_rounded,
                  label: 'Şəkil',
                  color: const Color(0xFF8B5CF6),
                ),
                _Arrow(),
                _StepChip(
                  icon: Icons.cloud_upload_rounded,
                  label: 'Göndər',
                  color: const Color(0xFF22C55E),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Helper widgets
// ─────────────────────────────────────────────

class _StepChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _StepChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _Arrow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14, left: 6, right: 6),
      child: Icon(
        Icons.arrow_forward_rounded,
        size: 14,
        color: Colors.grey.shade300,
      ),
    );
  }
}
