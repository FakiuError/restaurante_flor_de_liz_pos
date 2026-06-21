import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

class CustomTopBar extends StatelessWidget {
  final String sectionTitle;
  final String userName;
  final VoidCallback onMenuTap;

  const CustomTopBar({
    super.key,
    required this.sectionTitle,
    required this.userName,
    required this.onMenuTap,
  });

  static const double height = 64;
  static const Color _brandRed = Color(0xFFE4002B);
  static const Color _dark = Color(0xFF111113);
  static const Color _wine = Color(0xFF351116);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: GestureDetector(
        onPanStart: (_) => windowManager.startDragging(),
        behavior: HitTestBehavior.translucent,
        child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  bottom: BorderSide(color: Color(0xFFEDE3E3)),
                ),
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: onMenuTap,
                    splashRadius: 20,
                    tooltip: 'Menú',
                    icon: const Icon(
                      Icons.menu_rounded,
                      color: _wine,
                    ),
                  ),
                  const SizedBox(width: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: Image.asset(
                      'assets/img/logo_quantum_negro.png',
                      height: 34,
                      width: 34,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Quantum Experience',
                    style: TextStyle(
                      color: _dark,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(width: 24),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEEF2),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: const Color(0xFFFFD1DC)),
                    ),
                    child: Text(
                      sectionTitle,
                      style: const TextStyle(
                        color: _brandRed,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      const Icon(
                        Icons.person_outline,
                        color: Color(0xFF6F6063),
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        userName.isEmpty ? 'Usuario' : userName,
                        style: const TextStyle(
                          color: Color(0xFF6F6063),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 24),
                  _MacButton(
                    color: const Color(0xFFFFBD2E),
                    onTap: () => windowManager.minimize(),
                  ),
                  const SizedBox(width: 10),
                  _MacButton(
                    color: const Color(0xFF28C840),
                    onTap: () async {
                      final isMax = await windowManager.isMaximized();
                      isMax ? windowManager.unmaximize() : windowManager.maximize();
                    },
                  ),
                  const SizedBox(width: 10),
                  _MacButton(
                    color: const Color(0xFFFF5F57),
                    onTap: () => windowManager.close(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MacButton extends StatelessWidget {
  final Color color;
  final VoidCallback onTap;

  const _MacButton({
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.35),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
      ),
    );
  }
}
