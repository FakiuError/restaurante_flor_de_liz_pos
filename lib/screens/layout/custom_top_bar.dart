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
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 760;
                final medium = constraints.maxWidth < 1060;

                return Container(
                  padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 18),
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
                        visualDensity: compact
                            ? VisualDensity.compact
                            : VisualDensity.standard,
                        icon: const Icon(Icons.menu_rounded, color: _wine),
                      ),
                      if (!compact) ...[
                        const SizedBox(width: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(9),
                          child: Image.asset(
                            'assets/img/logo_quantum_negro.png',
                            height: 32,
                            width: 32,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ],
                      if (!medium) ...[
                        const SizedBox(width: 10),
                        const Text(
                          'Quantum Experience',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: _dark,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                      SizedBox(width: compact ? 6 : 20),
                      Flexible(
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: compact ? 9 : 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFEEF2),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: const Color(0xFFFFD1DC)),
                          ),
                          child: Text(
                            sectionTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _brandRed,
                              fontSize: compact ? 12 : 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (!medium)
                        Flexible(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.person_outline,
                                color: Color(0xFF6F6063),
                                size: 18,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  userName.isEmpty ? 'Usuario' : userName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xFF6F6063),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      SizedBox(width: medium ? 8 : 20),
                      _MacButton(
                        color: const Color(0xFFFFBD2E),
                        onTap: () => windowManager.minimize(),
                      ),
                      const SizedBox(width: 10),
                      _MacButton(
                        color: const Color(0xFF28C840),
                        onTap: () async {
                          final isMax = await windowManager.isMaximized();
                          isMax
                              ? windowManager.unmaximize()
                              : windowManager.maximize();
                        },
                      ),
                      const SizedBox(width: 10),
                      _MacButton(
                        color: const Color(0xFFFF5F57),
                        onTap: () => windowManager.close(),
                      ),
                    ],
                  ),
                );
              },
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
