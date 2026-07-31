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
  static const double _controlsWidth = 74;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 760;
              final medium = constraints.maxWidth < 1060;
              final horizontalPadding = compact ? 8.0 : 18.0;

              return DecoratedBox(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    bottom: BorderSide(color: Color(0xFFEDE3E3)),
                  ),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Toda la superficie libre sigue funcionando como zona de
                    // arrastre, pero queda detrás de los controles interactivos.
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

                    // Contenido del encabezado. El padding derecho reserva un
                    // espacio fijo para los controles de la ventana.
                    Positioned(
                      left: horizontalPadding,
                      right: horizontalPadding + _controlsWidth + 12,
                      top: 0,
                      bottom: 0,
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: onMenuTap,
                            splashRadius: 20,
                            tooltip: 'Menú',
                            visualDensity: compact
                                ? VisualDensity.compact
                                : VisualDensity.standard,
                            icon: const Icon(
                              Icons.menu_rounded,
                              color: _wine,
                            ),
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
                            const Flexible(
                              child: Text(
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
                                border: Border.all(
                                  color: const Color(0xFFFFD1DC),
                                ),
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
                        ],
                      ),
                    ),

                    // Los controles se posicionan de forma absoluta contra el
                    // borde derecho, por lo que nunca quedan centrados aunque
                    // cambie el tamaño de la ventana o el escalado de Windows.
                    Positioned(
                      right: horizontalPadding,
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
        const SizedBox(width: 10),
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
        const SizedBox(width: 10),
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
                color: widget.color,
                shape: BoxShape.circle,
                boxShadow: _hover
                    ? [
                        BoxShadow(
                          color: widget.color.withOpacity(0.55),
                          blurRadius: 6,
                          offset: const Offset(0, 1),
                        ),
                      ]
                    : [
                        BoxShadow(
                          color: widget.color.withOpacity(0.35),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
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
