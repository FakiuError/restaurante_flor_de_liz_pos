import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

class CustomWindowBar extends StatelessWidget {
  const CustomWindowBar({super.key});

  static const double _height = 48;
  static const double _horizontalPadding = 14;
  static const double _controlsWidth = 76;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _height,
      width: double.infinity,
      child: ClipRRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 430;

              return DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xFF111113).withOpacity(0.68),
                  border: Border(
                    bottom: BorderSide(
                      color: Colors.white.withOpacity(0.08),
                    ),
                  ),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Zona de arrastre. Se mantiene detrás del contenido para
                    // que los botones de ventana siempre reciban el clic.
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onPanStart: (_) => windowManager.startDragging(),
                      onDoubleTap: () async {
                        final isMaximized = await windowManager.isMaximized();
                        if (isMaximized) {
                          await windowManager.unmaximize();
                        } else {
                          await windowManager.maximize();
                        }
                      },
                    ),

                    // Marca alineada a la izquierda. Se reserva el espacio de
                    // los controles para que nunca se superpongan.
                    Positioned(
                      left: _horizontalPadding,
                      right: _horizontalPadding + _controlsWidth + 12,
                      top: 0,
                      bottom: 0,
                      child: Row(
                        children: [
                          Image.asset(
                            'assets/img/logo_quantum_blanco.png',
                            height: 24,
                            width: 24,
                          ),
                          if (!compact) ...[
                            const SizedBox(width: 12),
                            const Flexible(
                              child: Text(
                                'Quantum Experience',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    // Controles anclados físicamente al borde derecho. No
                    // dependen del ancho que ocupen el logo o los textos.
                    Positioned(
                      right: _horizontalPadding,
                      top: 0,
                      bottom: 0,
                      child: const Center(
                        child: _WindowControlButtons(),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _WindowControlButtons extends StatelessWidget {
  const _WindowControlButtons();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _MacButton(
          tooltip: 'Minimizar',
          color: const Color(0xFFFFBD2E),
          onTap: () => windowManager.minimize(),
        ),
        const SizedBox(width: 8),
        _MacButton(
          tooltip: 'Maximizar o restaurar',
          color: const Color(0xFF28C840),
          onTap: () async {
            final isMaximized = await windowManager.isMaximized();
            if (isMaximized) {
              await windowManager.unmaximize();
            } else {
              await windowManager.maximize();
            }
          },
        ),
        const SizedBox(width: 8),
        _MacButton(
          tooltip: 'Cerrar',
          color: const Color(0xFFFF5F57),
          onTap: () => windowManager.close(),
        ),
      ],
    );
  }
}

class _MacButton extends StatefulWidget {
  final String tooltip;
  final Color color;
  final VoidCallback onTap;

  const _MacButton({
    required this.tooltip,
    required this.color,
    required this.onTap,
  });

  @override
  State<_MacButton> createState() => _MacButtonState();
}

class _MacButtonState extends State<_MacButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOut,
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color,
                boxShadow: _hover
                    ? [
                        BoxShadow(
                          color: widget.color.withOpacity(0.6),
                          blurRadius: 6,
                        ),
                      ]
                    : const [],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
