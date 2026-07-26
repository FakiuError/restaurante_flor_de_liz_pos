import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class Sidebar extends StatelessWidget {
  final bool collapsed;
  final String selectedKey;
  final String rol;
  final VoidCallback onToggle;
  final Function(String) onSelect;

  const Sidebar({
    super.key,
    required this.collapsed,
    required this.selectedKey,
    required this.rol,
    required this.onToggle,
    required this.onSelect,
  });

  bool get _isAdmin => rol.trim().toLowerCase() == 'administrador';
  bool get _isCashier => rol.trim().toLowerCase() == 'cajero';

  List<_MenuItem> get _visibleItems {
    if (_isAdmin) return _mainItems;
    if (_isCashier) return _cashierItems;
    return const <_MenuItem>[];
  }

  List<_MenuItem> get _visibleBottomItems {
    if (_isAdmin) return _bottomItems;
    return _bottomItems.where((item) => item.key != 'entradas').toList();
  }

  static const Color _sidebarDark = Color(0xFF111113);
  static const Color _sidebarSoft = Color(0xFF18181B);
  static const Color _activeBg = Color(0xFF351116);
  static const Color _hoverBg = Color(0xFF241015);
  static const Color _brandRed = Color(0xFFE4002B);
  static const Color _brandRedSoft = Color(0xFFFFDCE4);
  static const Color _iconMuted = Color(0xFF77777D);
  static const Color _textMuted = Color(0xFF8E8E94);
  static const Color _divider = Color(0xFF2A2A2E);

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      width: collapsed ? 76 : 268,
      decoration: const BoxDecoration(
        color: _sidebarDark,
        boxShadow: [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 18,
            offset: Offset(4, 0),
          ),
        ],
      ),
      child: Column(
        children: [
          _SidebarHeader(
            collapsed: collapsed,
            onToggle: onToggle,
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              children: _visibleItems
                  .map(
                    (item) => _SidebarItem(
                      collapsed: collapsed,
                      selected: selectedKey == item.key,
                      item: item,
                      onTap: () => onSelect(item.key),
                    ),
                  )
                  .toList(),
            ),
          ),
          Container(
            height: 1,
            margin: const EdgeInsets.symmetric(horizontal: 14),
            color: _divider,
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(10, 12, 10, collapsed ? 14 : 18),
            child: collapsed
                ? Column(
                    children: _visibleBottomItems
                        .map(
                          (item) => _FooterIconButton(
                            item: item,
                            collapsed: true,
                            selected: selectedKey == item.key,
                            onTap: () => onSelect(item.key),
                          ),
                        )
                        .toList(),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: _visibleBottomItems
                        .map(
                          (item) => _FooterIconButton(
                            item: item,
                            collapsed: false,
                            selected: selectedKey == item.key,
                            onTap: () => onSelect(item.key),
                          ),
                        )
                        .toList(),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SidebarHeader extends StatelessWidget {
  final bool collapsed;
  final VoidCallback onToggle;

  const _SidebarHeader({
    required this.collapsed,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      height: 92,
      padding: collapsed
          ? const EdgeInsets.fromLTRB(10, 14, 10, 10)
          : const EdgeInsets.fromLTRB(14, 18, 12, 10),
      color: Sidebar._sidebarSoft,
      child: collapsed
          ? Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    'assets/img/logo.png',
                    width: 36,
                    height: 36,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: 6),
                InkWell(
                  onTap: onToggle,
                  borderRadius: BorderRadius.circular(12),
                  child: const Icon(
                    Icons.keyboard_double_arrow_right_rounded,
                    color: Sidebar._textMuted,
                    size: 20,
                  ),
                ),
              ],
            )
          : Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.asset(
                    'assets/img/icon_logo.png',
                    width: 44,
                    height: 44,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Restaurante',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Sidebar._textMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Flor de Liz',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onToggle,
                  splashRadius: 20,
                  tooltip: 'Contraer menú',
                  icon: const Icon(
                    Icons.keyboard_double_arrow_left_rounded,
                    color: Sidebar._textMuted,
                    size: 22,
                  ),
                ),
              ],
            ),
    );
  }
}

class _SidebarItem extends StatefulWidget {
  final bool collapsed;
  final bool selected;
  final _MenuItem item;
  final VoidCallback onTap;

  const _SidebarItem({
    required this.collapsed,
    required this.selected,
    required this.item,
    required this.onTap,
  });

  @override
  State<_SidebarItem> createState() => _SidebarItemState();
}

class _SidebarItemState extends State<_SidebarItem> {
  bool _hover = false;

  bool get _active => widget.selected || _hover;

  @override
  Widget build(BuildContext context) {
    final Color background = widget.selected
        ? Sidebar._activeBg
        : _hover
            ? Sidebar._hoverBg
            : Colors.transparent;

    final item = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          height: 48,
          margin: const EdgeInsets.symmetric(vertical: 3),
          padding: EdgeInsets.symmetric(
            horizontal: widget.collapsed ? 0 : 12,
          ),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Stack(
            children: [
              Row(
                mainAxisAlignment: widget.collapsed
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.start,
                children: [
                  _TwoToneSvgIcon(
                    svg: widget.item.svg,
                    active: _active,
                    size: 24,
                  ),
                  if (!widget.collapsed) ...[
                    const SizedBox(width: 14),
                    Expanded(
                      child: AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOut,
                        style: TextStyle(
                          color: widget.selected
                              ? Colors.white
                              : _hover
                                  ? Sidebar._brandRedSoft
                                  : Sidebar._textMuted,
                          fontSize: 14,
                          fontWeight: widget.selected
                              ? FontWeight.w800
                              : FontWeight.w600,
                          letterSpacing: 0.1,
                        ),
                        child: Text(
                          widget.item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );

    return widget.collapsed
        ? Tooltip(
            message: widget.item.label,
            waitDuration: const Duration(milliseconds: 350),
            child: item,
          )
        : item;
  }
}

class _FooterIconButton extends StatefulWidget {
  final _MenuItem item;
  final bool collapsed;
  final bool selected;
  final VoidCallback onTap;

  const _FooterIconButton({
    required this.item,
    required this.collapsed,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_FooterIconButton> createState() => _FooterIconButtonState();
}

class _FooterIconButtonState extends State<_FooterIconButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final button = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          width: 48,
          height: 42,
          margin: widget.collapsed ? const EdgeInsets.only(bottom: 8) : EdgeInsets.zero,
          decoration: BoxDecoration(
            color: widget.selected
                ? Sidebar._activeBg
                : _hover
                    ? Sidebar._hoverBg
                    : Colors.transparent,
            borderRadius: BorderRadius.circular(13),
          ),
          alignment: Alignment.center,
          child: _TwoToneSvgIcon(
            svg: widget.item.svg,
            active: widget.selected || _hover,
            size: 22,
          ),
        ),
      ),
    );

    return Tooltip(
      message: widget.item.label,
      waitDuration: const Duration(milliseconds: 350),
      child: button,
    );
  }
}

class _TwoToneSvgIcon extends StatelessWidget {
  final String svg;
  final bool active;
  final double size;

  const _TwoToneSvgIcon({
    required this.svg,
    required this.active,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    Widget picture(Color color) {
      return SvgPicture.string(
        svg,
        width: size,
        height: size,
        fit: BoxFit.contain,
        colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: picture(Sidebar._iconMuted),
          ),
          Positioned.fill(
            child: AnimatedOpacity(
              opacity: active ? 1 : 0,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              child: picture(Sidebar._brandRed),
            ),
          ),
        ],
      ),
    );
  }
}

class _IconAccentClipper extends CustomClipper<Rect> {
  final double fraction;

  const _IconAccentClipper(this.fraction);

  @override
  Rect getClip(Size size) {
    final safeFraction = fraction.clamp(0.0, 1.0);
    return Rect.fromLTWH(0, 0, size.width * safeFraction, size.height);
  }

  @override
  bool shouldReclip(_IconAccentClipper oldClipper) {
    return oldClipper.fraction != fraction;
  }
}

class _MenuItem {
  final String key;
  final String label;
  final String svg;

  const _MenuItem({
    required this.key,
    required this.label,
    required this.svg,
  });
}

const List<_MenuItem> _mainItems = [
  _MenuItem(key: 'dashboard', label: 'Dashboard', svg: _dashboardSvg),
  _MenuItem(key: 'salon', label: 'Salón', svg: _salonSvg),
  _MenuItem(key: 'venta_rapida', label: 'Venta rápida', svg: _ventaRapidaSvg),
  _MenuItem(key: 'productos', label: 'Productos', svg: _productosSvg),
  _MenuItem(key: 'proveedores', label: 'Proveedores', svg: _proveedoresSvg),
  _MenuItem(key: 'clientes', label: 'Clientes', svg: _clientesSvg),
  _MenuItem(key: 'usuarios', label: 'Usuarios', svg: _usuariosSvg),
  _MenuItem(key: 'cajas', label: 'Cajas', svg: _cajasSvg),
];

const List<_MenuItem> _cashierItems = [
  _MenuItem(key: 'salon', label: 'Salón', svg: _salonSvg),
  _MenuItem(key: 'venta_rapida', label: 'Venta rápida', svg: _ventaRapidaSvg),
  _MenuItem(key: 'cajas', label: 'Cajas', svg: _cajasSvg),
];

const List<_MenuItem> _bottomItems = [
  _MenuItem(key: 'entradas', label: 'Entradas', svg: _entriesSvg),
  _MenuItem(key: 'alertas', label: 'Alertas', svg: _bellSvg),
  _MenuItem(key: 'ajustes', label: 'Ajustes', svg: _settingsSvg),
  _MenuItem(key: 'salir', label: 'Salir', svg: _logoutSvg),
];

const String _cajasSvg = r'''<svg fill="#000000" version="1.1" id="Capa_1" xmlns="http://www.w3.org/2000/svg" width="256px" height="256px" viewBox="0 0 35.167 35.167"><g><path d="M0,20.807v9.543h35.167v-9.543H0z M24.387,24.077H10.78v-1.502h13.607V24.077z M29.751,14.977h-5.565v-1.595h5.565V4.817 h-17.09v8.565h5.566v1.595H5.415l-5.302,3.531h34.94L29.751,14.977z M20.979,11.869c-1.482,0-2.687-1.203-2.687-2.688 c0-1.483,1.203-2.688,2.687-2.688c1.484,0,2.688,1.202,2.688,2.688C23.666,10.667,22.462,11.869,20.979,11.869z M21.251,9.031 l-0.108-0.006v-0.73h0.078c0.271,0,0.405,0.107,0.405,0.325l0.002,0.053h0.478V8.608c0-0.287-0.066-0.485-0.203-0.59 s-0.389-0.158-0.76-0.158V7.575h-0.332V7.86c-0.39,0-0.652,0.055-0.795,0.164C19.87,8.135,19.8,8.34,19.8,8.639 c0,0.309,0.07,0.52,0.214,0.633c0.143,0.112,0.407,0.168,0.797,0.168v0.793l-0.074-0.002c-0.197,0-0.326-0.025-0.385-0.08 c-0.058-0.051-0.086-0.168-0.086-0.348v-0.05h-0.492l-0.002,0.099c0,0.297,0.069,0.504,0.211,0.623 c0.143,0.118,0.387,0.178,0.735,0.178l0.093,0.002v0.328h0.334v-0.328l0.102-0.002c0.352,0,0.596-0.062,0.734-0.187 c0.141-0.125,0.209-0.341,0.209-0.651c0-0.285-0.062-0.484-0.191-0.592S21.618,9.051,21.251,9.031z M20.734,9.007 c-0.291,0-0.438-0.122-0.438-0.364c0-0.23,0.146-0.348,0.438-0.349l0.072-0.001v0.719C20.764,9.008,20.738,9.007,20.734,9.007z M21.212,10.23h-0.069V9.458c0.225-0.001,0.371,0.022,0.44,0.069c0.069,0.05,0.104,0.146,0.104,0.296 C21.688,10.096,21.529,10.23,21.212,10.23z"></path></g></svg>''';

const String _mesasSvg = r'''<svg fill="#000000" version="1.1" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" width="256px" height="256px"><g><circle cx="25.3" cy="45.2" r="8.2"></circle><path d="M36.9,86.7H23.2V76.5l-7.1-12.1c-0.3-0.5-0.1-1.1,0.3-1.4c0.5-0.3,1.1-0.1,1.4,0.3l8.2,14c0.6,1,1.7,1.8,3,1.8h14 c2,0,3.6-1.7,3.6-3.6c0-2-1.7-3.6-3.6-3.6l-11.8,0.1L22,56.4c-0.7-1.2-2.1-1.9-3.7-1.9c-0.2,0-0.8,0.1-1,0.1s-0.6,0.1-0.8,0.2 C9.7,57.1,4.3,67.9,4.3,79.1c-0.1,3.4,0,6.2,0.2,8.9c-0.3,3.2,1.7,6.4,4.8,7.6c0.8,0.3,1.7,0.5,2.5,0.5h20.5v19.2 c0,2.6,2.1,4.6,4.6,4.6c2.6,0,4.6-2.1,4.6-4.6V91.4c0-1.2-0.5-2.4-1.4-3.3C39.2,87.2,38,86.7,36.9,86.7z"></path><path d="M78.5,78.2h0.2v-2.6h-0.2h-2.7c-1.7-5.5-5.9-9.6-11.1-10.2c0.2-0.3,0.4-0.6,0.4-1c0-0.8-0.7-1.5-1.5-1.5c0,0,0,0,0,0 c0,0,0,0,0,0c-0.8,0-1.5,0.7-1.5,1.5c0,0.4,0.1,0.7,0.4,1c-5.2,0.6-9.4,4.7-11.1,10.2h-2.7h-0.2v2.6h0.2H78.5z"></path><rect x="28.7" y="80.9" width="69.4" height="3.7"></rect><circle cx="101.5" cy="46" r="8.2"></circle><path d="M122.6,79.1c0-11.2-5.4-22.1-12.2-24.3c-0.2-0.1-0.6-0.1-0.8-0.2c-0.2-0.1-0.8-0.1-1-0.1c-1.7,0-3,0.7-3.7,1.9l-9.3,15.8 L83.8,72c-1.9,0-3.6,1.6-3.6,3.6c0,1.9,1.6,3.6,3.6,3.6h14c1.3,0,2.4-0.8,3-1.8l8.2-14c0.3-0.4,0.9-0.6,1.4-0.3 c0.4,0.3,0.6,0.9,0.3,1.4l-7.1,12.1v10.2H90c-1.1,0-2.3,0.5-3.3,1.5c-0.9,0.8-1.4,2.1-1.4,3.3v23.9c0,2.6,2,4.6,4.6,4.6 c2.6,0,4.6-2,4.6-4.6V96.1h20.5c0.8,0,1.7-0.2,2.5-0.5c3.2-1.2,5.1-4.4,4.8-7.6C122.6,85.3,122.7,82.5,122.6,79.1z"></path></g></svg>''';

const String _usuariosSvg = r'''<svg fill="#000000" version="1.1" xmlns="http://www.w3.org/2000/svg" width="256px" height="256px" viewBox="924 578 200 200"><g><g><path d="M984.585,638.942c0,13.999-9.609,25.348-21.462,25.348c-11.852,0-21.459-11.349-21.459-25.348 c0-13.998,9.607-25.346,21.459-25.346C974.976,613.596,984.585,624.944,984.585,638.942z"></path><path d="M987.585,683.641c1.55-0.945,3.265-1.561,5.041-1.855c-3.606-5.088-6.161-10.546-7.637-17.078 c-0.404-2.387-3.672-2.667-6.102-0.687c-4.546,3.706-9.849,6.186-15.765,6.186c-6.03,0-11.577-2.399-16.024-6.414 c-1.419-1.282-3.51-1.476-5.143-0.479c-8.443,5.158-14.834,13.344-17.622,23.067c-0.749,2.605-0.223,5.42,1.411,7.588 c1.636,2.166,4.192,3.443,6.906,3.443h38.668C975.947,692.072,981.41,687.41,987.585,683.641z"></path></g><g><path d="M1063.416,638.942c0,13.999,9.608,25.348,21.461,25.348c11.854,0,21.46-11.349,21.46-25.348 c0-13.998-9.606-25.346-21.46-25.346C1073.024,613.596,1063.416,624.944,1063.416,638.942z"></path><path d="M1060.415,683.641c-1.55-0.945-3.266-1.561-5.041-1.855c3.606-5.088,6.161-10.546,7.637-17.078 c0.405-2.387,3.673-2.667,6.103-0.687c4.546,3.706,9.848,6.186,15.764,6.186c6.029,0,11.577-2.399,16.025-6.414 c1.419-1.282,3.509-1.476,5.142-0.479c8.444,5.158,14.836,13.344,17.622,23.067c0.748,2.605,0.223,5.42-1.41,7.588 c-1.637,2.166-4.192,3.443-6.905,3.443h-38.67C1072.053,692.072,1066.591,687.41,1060.415,683.641z"></path></g><g><path d="M1082.475,725.451c-4.198-14.654-13.72-27.045-26.326-34.992c-2.487-1.566-5.715-1.313-7.921,0.631 c-6.766,5.959-15.138,9.506-24.228,9.506c-9.269,0-17.791-3.686-24.626-9.855c-2.182-1.971-5.393-2.268-7.902-0.734 c-12.977,7.924-22.799,20.504-27.082,35.445c-1.151,4.008-0.344,8.328,2.166,11.662c2.516,3.33,6.443,5.291,10.615,5.291h92.523 c4.173,0,8.103-1.955,10.618-5.291C1082.823,733.779,1083.626,729.463,1082.475,725.451z"></path><path d="M1056.981,652.547c0,21.513-14.766,38.955-32.981,38.955c-18.214,0-32.979-17.442-32.979-38.955 c0-21.515,14.765-38.951,32.979-38.951C1042.216,613.596,1056.981,631.033,1056.981,652.547z"></path></g></g></svg>''';

const String _clientesSvg = r'''<svg fill="#000000" version="1.1" xmlns="http://www.w3.org/2000/svg" width="256px" height="256px" viewBox="0 0 228 260"><path d="M214,2H26v36h18c3.314,0,6,2.686,6,6s-2.686,6-6,6H26H8c-3.314,0-6,2.686-6,6s2.686,6,6,6h18v29h18c3.314,0,6,2.686,6,6 s-2.686,6-6,6H26H8c-3.314,0-6,2.686-6,6s2.686,6,6,6h18v30h18c3.314,0,6,2.686,6,6c0,3.314-2.686,6-6,6H26H8c-3.314,0-6,2.686-6,6 c0,3.314,2.686,6,6,6h18v29h18c3.314,0,6,2.686,6,6c0,3.314-2.686,6-6,6H26H8c-3.314,0-6,2.686-6,6c0,3.314,2.686,6,6,6h18v36h188 c6.627,0,12-5.373,12-12V14C226,7.373,220.627,2,214,2z M129,77.022c12.715,0,23.023,10.308,23.023,23.022 c0,12.715-10.308,23.023-23.023,23.023s-23.023-10.307-23.023-23.022C105.977,87.33,116.285,77.022,129,77.022z M169,178H88v-27.386 C88,138.726,97.726,129,109.614,129h37.772c11.888,0,21.614,9.726,21.614,21.614V178z"></path></svg>''';

const String _proveedoresSvg = r'''<svg fill="#000000" height="256px" width="256px" version="1.1" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512"><g><g><g><path d="M102.4,392.533c-9.421,0-17.067,7.646-17.067,17.067c0,9.421,7.646,17.067,17.067,17.067 c9.421,0,17.067-7.646,17.067-17.067C119.467,400.179,111.821,392.533,102.4,392.533z"></path><path d="M409.6,392.533c-9.421,0-17.067,7.646-17.067,17.067c0,9.421,7.646,17.067,17.067,17.067 c9.421,0,17.067-7.646,17.067-17.067C426.667,400.179,419.021,392.533,409.6,392.533z"></path><path d="M175.4,86.767l12.331,8.218V51.2h-34.133v43.785l12.339-8.218C168.804,84.855,172.533,84.855,175.4,86.767z"></path><path d="M503.902,315.733H386.304c-15.386,0-27.904-12.518-27.904-27.904v-40.363c0-4.71,3.823-8.533,8.533-8.533 s8.533,3.823,8.533,8.533v40.363c0,5.973,4.864,10.837,10.837,10.837h81.161l-20.753-83.012 c-2.85-11.409-13.065-19.388-24.841-19.388h-80.538v-59.733c0-4.71-3.823-8.533-8.533-8.533c-4.71,0-8.533,3.823-8.533,8.533 V204.8v8.559c0,22.664-9.933,42.999-25.6,57.071V179.2c0-4.71-3.823-8.533-8.533-8.533H256h-17.067V59.733 c0-4.71-3.823-8.533-8.533-8.533h-25.6v59.733c0,3.149-1.732,6.042-4.506,7.526c-1.263,0.674-2.645,1.007-4.028,1.007 c-1.655,0-3.302-0.478-4.736-1.434l-20.864-13.909l-20.864,13.909c-2.628,1.741-5.999,1.903-8.764,0.427 c-2.773-1.485-4.506-4.378-4.506-7.526V51.2h-25.6c-4.71,0-8.533,3.823-8.533,8.533v110.933H85.333H51.2 c-4.71,0-8.533,3.823-8.533,8.533v110.933H8.533c-4.71,0-8.533,3.823-8.533,8.533v102.4c0,9.412,7.654,17.067,17.067,17.067 h34.901C56.055,442.308,77.082,460.8,102.4,460.8c25.318,0,46.345-18.492,50.432-42.667h206.336 c4.087,24.175,25.114,42.667,50.432,42.667c25.318,0,46.345-18.492,50.432-42.667h34.901c9.412,0,17.067-7.654,17.067-17.067 v-71.023C512,324.062,508.834,318.814,503.902,315.733z M93.867,187.733h17.067H128v26.718l-12.331-8.218 c-1.434-0.956-3.089-1.434-4.736-1.434c-1.647,0-3.302,0.478-4.736,1.434l-12.331,8.218V187.733z M102.4,443.733 c-18.825,0-34.133-15.309-34.133-34.133c0-18.825,15.309-34.133,34.133-34.133c18.825,0,34.133,15.309,34.133,34.133 C136.533,428.425,121.225,443.733,102.4,443.733z M162.133,290.133h-102.4v-102.4H76.8V230.4c0,3.149,1.732,6.042,4.506,7.526 c2.765,1.476,6.135,1.314,8.764-0.427l20.864-13.909l20.864,13.909c1.434,0.956,3.081,1.434,4.736,1.434 c1.382,0,2.765-0.333,4.028-1.007c2.773-1.485,4.506-4.378,4.506-7.526v-42.667h17.067V290.133z M213.333,187.733H230.4h17.067 v26.718l-12.331-8.218c-1.434-0.956-3.089-1.434-4.736-1.434c-1.647,0-3.302,0.478-4.736,1.434l-12.331,8.218V187.733z M281.6,282.035c-0.222,0.111-0.452,0.222-0.674,0.324c-2.202,1.075-4.454,2.039-6.741,2.893 c-0.461,0.171-0.922,0.341-1.382,0.503c-2.227,0.785-4.48,1.442-6.758,2.014c-0.529,0.137-1.041,0.29-1.57,0.41 c-2.261,0.521-4.557,0.896-6.852,1.203c-0.555,0.077-1.084,0.196-1.638,0.256c-2.816,0.316-5.649,0.495-8.491,0.495H179.2v-102.4 h17.067V230.4c0,3.149,1.732,6.042,4.506,7.526c2.765,1.476,6.135,1.314,8.764-0.427L230.4,223.59l20.864,13.909 c1.434,0.956,3.081,1.434,4.736,1.434c1.382,0,2.765-0.333,4.028-1.007c2.773-1.485,4.506-4.378,4.506-7.526v-42.667H281.6 V282.035z M366.933,349.867c-4.71,0-8.533-3.823-8.533-8.533s3.823-8.533,8.533-8.533H384c4.71,0,8.533,3.823,8.533,8.533 s-3.823,8.533-8.533,8.533H366.933z M409.6,443.733c-18.825,0-34.133-15.309-34.133-34.133c0-18.825,15.309-34.133,34.133-34.133 c18.825,0,34.133,15.309,34.133,34.133C443.733,428.425,428.425,443.733,409.6,443.733z"></path></g></g></g></svg>''';

const String _categoriasSvg = r'''<svg width="256px" height="256px" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M2 6.47762C2 5.1008 2 4.4124 2.22168 3.86821C2.52645 3.12007 3.12007 2.52645 3.86821 2.22168C4.4124 2 5.1008 2 6.47762 2C7.85443 2 8.54284 2 9.08702 2.22168C9.83517 2.52645 10.4288 3.12007 10.7336 3.86821C10.9552 4.4124 10.9552 5.1008 10.9552 6.47762C10.9552 7.85443 10.9552 8.54284 10.7336 9.08702C10.4288 9.83517 9.83517 10.4288 9.08702 10.7336C8.54284 10.9552 7.85443 10.9552 6.47762 10.9552C5.1008 10.9552 4.4124 10.9552 3.86821 10.7336C3.12007 10.4288 2.52645 9.83517 2.22168 9.08702C2 8.54284 2 7.85443 2 6.47762Z" fill="#000000"></path><path d="M2 17.5224C2 16.1456 2 15.4572 2.22168 14.913C2.52645 14.1649 3.12007 13.5712 3.86821 13.2665C4.4124 13.0448 5.1008 13.0448 6.47762 13.0448C7.85443 13.0448 8.54284 13.0448 9.08702 13.2665C9.83517 13.5712 10.4288 14.1649 10.7336 14.913C10.9552 15.4572 10.9552 16.1456 10.9552 17.5224C10.9552 18.8992 10.9552 19.5876 10.7336 20.1318C10.4288 20.88 9.83517 21.4736 9.08702 21.7783C8.54284 22 7.85443 22 6.47762 22C5.1008 22 4.4124 22 3.86821 21.7783C3.12007 21.4736 2.52645 20.88 2.22168 20.1318C2 19.5876 2 18.8992 2 17.5224Z" fill="#000000"></path><path d="M13.0449 17.5224C13.0449 16.1456 13.0449 15.4572 13.2666 14.913C13.5714 14.1649 14.165 13.5712 14.9131 13.2665C15.4573 13.0448 16.1457 13.0448 17.5225 13.0448C18.8994 13.0448 19.5878 13.0448 20.1319 13.2665C20.8801 13.5712 21.4737 14.1649 21.7785 14.913C22.0002 15.4572 22.0002 16.1456 22.0002 17.5224C22.0002 18.8992 22.0002 19.5876 21.7785 20.1318C21.4737 20.88 20.8801 21.4736 20.1319 21.7783C19.5878 22 18.8994 22 17.5225 22C16.1457 22 15.4573 22 14.9131 21.7783C14.165 21.4736 13.5714 20.88 13.2666 20.1318C13.0449 19.5876 13.0449 18.8992 13.0449 17.5224Z" fill="#000000"></path><path d="M16.7725 9.47766C16.7725 9.89187 17.1082 10.2277 17.5225 10.2277C17.9367 10.2277 18.2725 9.89187 18.2725 9.47766V7.22766H20.5225C20.9367 7.22766 21.2725 6.89187 21.2725 6.47766C21.2725 6.06345 20.9367 5.72766 20.5225 5.72766H18.2725V3.47766C18.2725 3.06345 17.9367 2.72766 17.5225 2.72766C17.1082 2.72766 16.7725 3.06345 16.7725 3.47766L16.7725 5.72766H14.5225C14.1082 5.72766 13.7725 6.06345 13.7725 6.47766C13.7725 6.89187 14.1082 7.22766 14.5225 7.22766H16.7725L16.7725 9.47766Z" fill="#000000"></path></svg>''';

const String _salonSvg = r'''<svg fill="#000000" width="256px" height="256px" viewBox="0 -3.84 122.88 122.88" version="1.1" xmlns="http://www.w3.org/2000/svg"><g><path d="M29.03,100.46l20.79-25.21l9.51,12.13L41,110.69C33.98,119.61,20.99,110.21,29.03,100.46L29.03,100.46z M53.31,43.05 c1.98-6.46,1.07-11.98-6.37-20.18L28.76,1c-2.58-3.03-8.66,1.42-6.12,5.09L37.18,24c2.75,3.34-2.36,7.76-5.2,4.32L16.94,9.8 c-2.8-3.21-8.59,1.03-5.66,4.7c4.24,5.1,10.8,13.43,15.04,18.53c2.94,2.99-1.53,7.42-4.43,3.69L6.96,18.32 c-2.19-2.38-5.77-0.9-6.72,1.88c-1.02,2.97,1.49,5.14,3.2,7.34L20.1,49.06c5.17,5.99,10.95,9.54,17.67,7.53 c1.03-0.31,2.29-0.94,3.64-1.77l44.76,57.78c2.41,3.11,7.06,3.44,10.08,0.93l0.69-0.57c3.4-2.83,3.95-8,1.04-11.34L50.58,47.16 C51.96,45.62,52.97,44.16,53.31,43.05L53.31,43.05z M65.98,55.65l7.37-8.94C63.87,23.21,99-8.11,116.03,6.29 C136.72,23.8,105.97,66,84.36,55.57l-8.73,11.09L65.98,55.65L65.98,55.65z"></path></g></svg>''';

const String _productosSvg = r'''<svg fill="#000000" width="256px" height="256px" viewBox="0 0 50 50" xmlns="http://www.w3.org/2000/svg"><path d="M48,11v4a2.00229,2.00229,0,0,1-2,2H31.1687a14.41249,14.41249,0,0,0-7.11694-3.53516,27.919,27.919,0,0,0-5.05127-.46386c-.333,0-.66675.011-1.00049.02313V11a2.00229,2.00229,0,0,1,2-2H46A2.00229,2.00229,0,0,1,48,11Zm-2,8H32.97949a14.84069,14.84069,0,0,1,2.86475,6.90234A4.98455,4.98455,0,0,1,38,30v4a4.9497,4.9497,0,0,1-.50879,2.19727A5.463,5.463,0,0,1,36,42.72461V45a4.95129,4.95129,0,0,1-1.02557,3H42.125a3.006,3.006,0,0,0,2.99365-2.80664l1.69544-26.27759A3.9983,3.9983,0,0,1,46,19ZM44,3a.99974.99974,0,0,0-1-1H39a.97242.97242,0,0,0-.24268.03027l-16,4A.99972.99972,0,0,0,22,7H44ZM29.90576,36.57617A1,1,0,0,0,29,36H19a1.00013,1.00013,0,0,0-.76807,1.64062l5,6a1.00045,1.00045,0,0,0,1.53614,0l5-6A1.00046,1.00046,0,0,0,29.90576,36.57617ZM33.5,36H31.82141a3.00863,3.00863,0,0,1-.51575,2.91992L29.5722,41H33.5a2.5,2.5,0,0,0,0-5ZM16.69531,38.9209A3.00915,3.00915,0,0,1,16.17871,36H4.5a2.5,2.5,0,0,0,0,5H18.4281ZM27.90552,43l-1.60083,1.9209a3,3,0,0,1-4.60791.001L20.095,43H4v2a3,3,0,0,0,3,3H31a3,3,0,0,0,3-3V43ZM35,30H3a1,1,0,0,0-1,1v2a1,1,0,0,0,1,1H35a1,1,0,0,0,1-1V31A1,1,0,0,0,35,30Zm-1-2H4A13,13,0,0,1,17,15h4A13,13,0,0,1,34,28ZM13,23.5A1.5,1.5,0,1,0,11.5,25,1.50164,1.50164,0,0,0,13,23.5Zm4-3A1.5,1.5,0,1,0,15.5,22,1.50164,1.50164,0,0,0,17,20.5Zm3.5,3A1.5,1.5,0,1,0,19,25,1.50164,1.50164,0,0,0,20.5,23.5Zm3.5-3A1.5,1.5,0,1,0,22.5,22,1.50164,1.50164,0,0,0,24,20.5Zm4,3A1.5,1.5,0,1,0,26.5,25,1.50164,1.50164,0,0,0,28,23.5Z"></path></svg>''';

const String _ventaRapidaSvg = r'''<svg height="256px" width="256px" version="1.1" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512"><g><path d="M421.955,304.1c-49.73,0-90.045,40.315-90.045,90.045c0,49.73,40.315,90.045,90.045,90.045 c49.739,0,90.045-40.315,90.045-90.045C512,344.414,471.694,304.1,421.955,304.1z M473.415,409.154h-36.452v36.443h-30.009v-36.443 h-36.452v-30.018h36.452v-36.451h30.009v36.451h36.452V409.154z"></path><polygon points="257.195,382.917 258.455,318.647 222.49,318.647 223.742,382.917"></polygon><polygon points="388.436,291.76 393.321,236.082 353.031,236.082 349.884,291.76"></polygon><polygon points="285.936,291.76 322.914,291.76 326.061,236.082 287.04,236.082"></polygon><polygon points="321.398,318.647 285.417,318.647 284.157,382.917 317.765,382.917"></polygon><polygon points="260.078,236.082 220.866,236.082 221.954,291.76 258.982,291.76"></polygon><polygon points="196.78,382.917 195.519,318.647 159.529,318.647 163.179,382.917"></polygon><polygon points="154.867,236.082 158.022,291.76 194.992,291.76 193.905,236.082"></polygon><path d="M107.51,382.917H136.2l-3.624-64.27H94.873l5.033,57.301C100.244,379.894,103.555,382.917,107.51,382.917z"></path><polygon points="87.616,236.082 92.508,291.76 131.052,291.76 127.906,236.082"></polygon><path d="M98.093,410.694c-6.87,0-13.122-2.57-17.916-6.862c-4.786-4.3-8.015-10.231-8.764-17.069l-0.017-0.123 l-0.016-0.19L48.248,215.842h384.44l-9.68,71.437c8.287,0.082,16.319,1.177,24.062,3.048l10.47-77.236h2.241 c13.666,0,24.754-11.088,24.754-24.754v-11.616c0-13.674-11.088-24.753-24.754-24.753h-50.076h-39.977h-43.692l74.113-54.566 l-0.008-0.016c4.835-3.41,8.616-7.859,11.153-12.818c2.587-5.058,3.922-10.643,3.929-16.294c0-6.985-2.084-14.119-6.351-20.281 l0.009,0.008l-3.345-4.836l-0.016-0.008c-3.427-4.967-7.975-8.838-13.04-11.425c-5.059-2.587-10.635-3.922-16.286-3.922 c-6.994-0.008-14.128,2.076-20.273,6.351l-0.14,0.083l-147.214,108.39l0.017,0.008c-3.666,2.586-6.722,5.766-9.094,9.325h-84.683 H74.823H24.754C11.08,151.968,0,163.047,0,176.721v11.616c0,13.204,10.355,23.971,23.395,24.68l23.946,176.688h0.008 c1.474,12.8,7.636,24.128,16.632,32.184c9.061,8.138,21.097,13.056,34.112,13.056H323.17c-3.18-7.668-5.396-15.816-6.714-24.251 H98.093z M219.005,166.516c0.84-1.607,2.027-3.016,3.658-4.152l0.166-0.107L369.762,54.072c2.01-1.376,4.201-2.01,6.434-2.01 c1.82,0,3.633,0.428,5.239,1.26c1.614,0.824,3.032,2.019,4.168,3.649l-0.016-0.008l3.352,4.835v0.008 c1.392,2.018,2.027,4.209,2.034,6.466c0,1.812-0.428,3.625-1.26,5.239c-0.84,1.615-2.026,3.032-3.658,4.16l-0.132,0.091 l-146.959,108.2c-2.01,1.376-4.201,2.01-6.442,2.018c-1.813,0-3.624-0.437-5.239-1.268c-1.614-0.824-3.015-2.026-4.152-3.649 l-3.353-4.836v0.008c-1.392-2.018-2.018-4.218-2.026-6.475C217.753,169.95,218.182,168.13,219.005,166.516z"></path></g></svg>''';

const String _dashboardSvg = r'''<svg width="256px" height="256px" viewBox="0 0 16 16" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M7 0.0618896V9H15.9381C15.446 12.9463 12.0796 16 8 16C3.58172 16 0 12.4183 0 8C0 3.92038 3.05369 0.553988 7 0.0618896Z" fill="#000000"></path><path d="M9 0.0618897V7H15.9381C15.4869 3.38128 12.6187 0.513137 9 0.0618897Z" fill="#000000"></path></svg>''';

const String _entriesSvg = r'''<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg"><path d="M20 8h-3V4H3v16h14v-4h3l3-4-3-4zM5 6h10v12H5V6zm4 2h4v2H9V8zm-2 4h6v2H7v-2zm11-2h1l2 2-2 2h-1v-4z"></path></svg>''';
const String _supportSvg = r'''<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg"><path d="M12 3C7.03 3 3 7.03 3 12v5c0 1.1.9 2 2 2h2v-8H5.1c.49-3.39 3.4-6 6.9-6s6.41 2.61 6.9 6H17v8h2c1.1 0 2-.9 2-2v-5c0-4.97-4.03-9-9-9zm-1 16h2v2h-2v-2zm-4-6h2v4H7v-4zm8 0h2v4h-2v-4z"></path></svg>''';
const String _bellSvg = r'''<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg"><path d="M12 22a2.6 2.6 0 0 0 2.45-1.75h-4.9A2.6 2.6 0 0 0 12 22zm7-6v-5.2c0-3.16-1.7-5.8-4.7-6.5V3.6a2.3 2.3 0 0 0-4.6 0v.7C6.7 5 5 7.64 5 10.8V16l-2 2v1h18v-1l-2-2z"></path></svg>''';
const String _settingsSvg = r'''<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg"><path d="M19.43 12.98c.04-.32.07-.65.07-.98s-.02-.66-.07-.98l2.11-1.65c.19-.15.24-.42.12-.64l-2-3.46a.5.5 0 0 0-.61-.22l-2.49 1a7.3 7.3 0 0 0-1.69-.98L14.5 2.42A.5.5 0 0 0 14 2h-4a.5.5 0 0 0-.5.42L9.13 5.07c-.6.23-1.17.56-1.69.98l-2.49-1a.5.5 0 0 0-.61.22l-2 3.46a.5.5 0 0 0 .12.64l2.11 1.65c-.05.32-.07.65-.07.98s.02.66.07.98l-2.11 1.65a.5.5 0 0 0-.12.64l2 3.46c.13.22.39.31.61.22l2.49-1c.52.41 1.09.74 1.69.98l.37 2.65c.04.24.25.42.5.42h4c.25 0 .46-.18.5-.42l.37-2.65c.6-.24 1.17-.57 1.69-.98l2.49 1c.22.09.48 0 .61-.22l2-3.46a.5.5 0 0 0-.12-.64l-2.11-1.65zM12 15.5A3.5 3.5 0 1 1 12 8a3.5 3.5 0 0 1 0 7.5z"></path></svg>''';
const String _logoutSvg = r'''<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg"><path d="M10 17v-3H3v-4h7V7l5 5-5 5zm2-13h7c1.1 0 2 .9 2 2v12c0 1.1-.9 2-2 2h-7v-2h7V6h-7V4z"></path></svg>''';
