import 'dart:math' as math;

import 'package:flutter/material.dart';

abstract final class AppResponsive {
  static const double compact = 760;
  static const double medium = 1080;
  static const double large = 1380;
  static const double extraLarge = 1640;

  static bool isCompactWidth(double width) => width < compact;
  static bool isMediumWidth(double width) => width < medium;
  static bool isLargeWidth(double width) => width >= large;

  static EdgeInsets pagePaddingFor(double width) {
    if (width < compact) return const EdgeInsets.all(12);
    if (width < medium) return const EdgeInsets.all(16);
    return const EdgeInsets.all(24);
  }

  static double gapFor(double width) {
    if (width < compact) return 8;
    if (width < medium) return 12;
    return 16;
  }

  static EdgeInsets dialogInset(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final inset = size.width < compact ? 8.0 : 18.0;
    return EdgeInsets.all(inset);
  }

  static BoxConstraints dialogConstraints(
    BuildContext context, {
    double maxWidth = 1040,
    double maxHeightFactor = 0.92,
  }) {
    final size = MediaQuery.sizeOf(context);
    final availableWidth = math.max(1.0, size.width - 16.0);
    final availableHeight = math.max(1.0, size.height - 16.0);
    final preferredHeight = math.max(240.0, size.height * maxHeightFactor);

    return BoxConstraints(
      maxWidth: math.min(maxWidth, availableWidth),
      maxHeight: math.min(availableHeight, preferredHeight),
    );
  }

  static int gridColumns(
    double width, {
    double minItemWidth = 150,
    int minColumns = 1,
    int maxColumns = 6,
    double spacing = 12,
  }) {
    if (!width.isFinite || width <= 0) return minColumns;
    final calculated = ((width + spacing) / (minItemWidth + spacing)).floor();
    return calculated.clamp(minColumns, maxColumns).toInt();
  }

  static double clampDouble(double value, double min, double max) {
    return math.max(min, math.min(max, value));
  }
}

/// Contenedor de página que reduce automáticamente el margen exterior.
class ResponsivePagePadding extends StatelessWidget {
  final Widget child;

  const ResponsivePagePadding({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => Padding(
        padding: AppResponsive.pagePaddingFor(constraints.maxWidth),
        child: child,
      ),
    );
  }
}

/// Barra de acciones que conserva el orden original, pero permite saltos de
/// línea cuando no existe ancho suficiente.
class ResponsiveToolbar extends StatelessWidget {
  final List<Widget> children;
  final double spacing;
  final double runSpacing;
  final WrapAlignment alignment;
  final CrossAxisAlignment crossAxisAlignment;

  const ResponsiveToolbar({
    super.key,
    required this.children,
    this.spacing = 10,
    this.runSpacing = 10,
    this.alignment = WrapAlignment.start,
    this.crossAxisAlignment = CrossAxisAlignment.center,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: spacing,
      runSpacing: runSpacing,
      alignment: alignment,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: children,
    );
  }
}

/// Mantiene alineadas las tablas administrativas. Cuando el ancho disponible
/// es menor al necesario, permite desplazamiento horizontal en lugar de cortar
/// columnas o acciones.
class ResponsiveDataArea extends StatelessWidget {
  final Widget header;
  final Widget body;
  final Widget footer;
  final double minWidth;
  final Widget? divider;

  const ResponsiveDataArea({
    super.key,
    required this.header,
    required this.body,
    required this.footer,
    this.minWidth = 900,
    this.divider,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final contentWidth = math.max(minWidth, constraints.maxWidth);
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: contentWidth,
            height: constraints.maxHeight,
            child: Column(
              children: [
                header,
                divider ?? const Divider(height: 1),
                Expanded(child: body),
                divider ?? const Divider(height: 1),
                footer,
              ],
            ),
          ),
        );
      },
    );
  }
}
