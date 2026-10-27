import 'package:flutter/material.dart';
import 'package:restaurante_flor_de_liz_pos/core/caja_activa.dart';
import 'package:restaurante_flor_de_liz_pos/core/responsive.dart';
import 'package:restaurante_flor_de_liz_pos/core/usuario_activo.dart';
import 'package:restaurante_flor_de_liz_pos/services/cajas_services.dart';

import 'custom_top_bar.dart';
import 'sidebar.dart';
import '../usuarios_screen.dart';
import '../clientes_screen.dart';
import '../mesas_screen.dart';
import '../proveedores_screen.dart';
import '../categorias_screen.dart';
import '../productos_screen.dart';
import '../platillos_screen.dart';
import '../cajas_screen.dart';
import '../ventas_screen.dart';
import '../salon_screen.dart';
import '../entradas_screen.dart';

class MainLayout extends StatefulWidget {
  final String rol;
  final String nombreUsuario;

  const MainLayout({
    super.key,
    required this.rol,
    required this.nombreUsuario,
  });

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  static const Color _pageBg = Color(0xFFF7F4F3);

  final CajasService _cajasService = CajasService();

  bool _sidebarCollapsed = false;
  bool _loadingCashContext = false;
  String _currentSection = '';

  String get _normalizedRole => widget.rol.trim().toLowerCase();
  bool get _isAdmin => _normalizedRole == 'administrador';
  bool get _isCashier => _normalizedRole == 'cajero';
  int get _activeUserId => UsuarioActivo().id ?? 0;

  Set<String> get _allowedSections {
    if (_isAdmin) {
      return const {
        'dashboard',
        'salon',
        'venta_rapida',
        'productos',
        'platillos',
        'categorias',
        'proveedores',
        'clientes',
        'usuarios',
        'mesas',
        'cajas',
        'entradas',
      };
    }

    if (_isCashier) {
      return const {
        'salon',
        'venta_rapida',
        'cajas',
        'proveedores',
        'entradas',
      };
    }

    return const {};
  }

  @override
  void initState() {
    super.initState();
    _currentSection = _isAdmin ? 'dashboard' : 'venta_rapida';

    if (_isCashier) {
      _loadingCashContext = true;
      _loadAssignedCash();
    }
  }

  Future<void> _loadAssignedCash() async {
    final userId = _activeUserId;

    if (userId <= 0) {
      if (mounted) setState(() => _loadingCashContext = false);
      return;
    }

    try {
      final currentCash = CajaActiva().caja;
      final currentEmployeeId =
          int.tryParse(currentCash?['id_empleado']?.toString() ?? '');

      if (currentCash != null && currentEmployeeId == userId) {
        if (mounted) setState(() => _loadingCashContext = false);
        return;
      }

      CajaActiva().limpiar();

      final result = await _cajasService.obtenerCajasAbiertas(
        idEmpleado: userId,
        idSolicitante: userId,
      );
      final rows = result['data'] is List
          ? (result['data'] as List)
              .whereType<Map>()
              .map((row) => Map<String, dynamic>.from(row))
              .toList()
          : <Map<String, dynamic>>[];

      Map<String, dynamic>? assignedCash;
      for (final row in rows) {
        final employeeId =
            int.tryParse(row['id_empleado']?.toString() ?? '');
        if (employeeId == userId) {
          assignedCash = row;
          break;
        }
      }

      if (assignedCash != null) {
        CajaActiva().activarCaja(assignedCash);
      }
    } catch (error) {
      debugPrint('No se pudo cargar la caja asignada al cajero: $error');
    } finally {
      if (mounted) setState(() => _loadingCashContext = false);
    }
  }

  void _selectSection(String section) {
    if (!_allowedSections.contains(section)) return;

    setState(() {
      _currentSection = section;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _pageBg,
      body: LayoutBuilder(
        builder: (context, constraints) {
          // El escalado de Windows reduce el ancho lógico disponible incluso
          // en monitores grandes. Contraer automáticamente el menú evita que
          // el contenido central pierda botones o columnas.
          final autoCollapsed = constraints.maxWidth < AppResponsive.large;
          final effectiveCollapsed = _sidebarCollapsed || autoCollapsed;

          return Column(
            children: [
              CustomTopBar(
                sectionTitle: _mapSectionTitle(_currentSection),
                userName: widget.nombreUsuario,
                onMenuTap: () {
                  setState(() => _sidebarCollapsed = !_sidebarCollapsed);
                },
              ),
              Expanded(
                child: Row(
                  children: [
                    Sidebar(
                      collapsed: effectiveCollapsed,
                      selectedKey: _currentSection,
                      rol: widget.rol,
                      onToggle: () {
                        setState(() => _sidebarCollapsed = !_sidebarCollapsed);
                      },
                      onSelect: _selectSection,
                    ),
                    Expanded(
                      child: ClipRect(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          child: KeyedSubtree(
                            key: ValueKey(
                              _loadingCashContext
                                  ? 'cash_context_loading'
                                  : _currentSection,
                            ),
                            child: _buildContent(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String _mapSectionTitle(String section) {
    switch (section) {
      case 'dashboard':
        return 'Dashboard';
      case 'salon':
        return 'Salón';
      case 'venta_rapida':
        return 'Venta rápida';
      case 'productos':
        return 'Productos';
      case 'platillos':
        return 'Platillos';
      case 'categorias':
        return 'Categorías';
      case 'proveedores':
        return 'Proveedores';
      case 'clientes':
        return 'Clientes';
      case 'usuarios':
        return 'Usuarios';
      case 'mesas':
        return 'Mesas';
      case 'cajas':
        return 'Cajas';
      case 'entradas':
        return 'Entradas';
      default:
        return 'Sección';
    }
  }

  Widget _buildContent() {
    if (!_isAdmin && !_isCashier) {
      return _accessDenied();
    }

    if (!_allowedSections.contains(_currentSection)) {
      return _accessDenied();
    }

    if (_isCashier && _loadingCashContext) {
      return _loadingCashCard();
    }

    switch (_currentSection) {
      case 'dashboard':
        return _placeholder('Dashboard');
      case 'salon':
        return SalonScreen(
          idUsuario: _activeUserId,
          onOpenMesas: _isAdmin
              ? () {
                  setState(() {
                    _currentSection = 'mesas';
                  });
                }
              : null,
        );
      case 'venta_rapida':
        return VentasScreen(idUsuario: _activeUserId);
      case 'productos':
        return ProductosScreen(
          onOpenPlatillos: () {
            setState(() {
              _currentSection = 'platillos';
            });
          },
          onOpenCategorias: () {
            setState(() {
              _currentSection = 'categorias';
            });
          },
        );
      case 'platillos':
        return const Material(
          color: Colors.transparent,
          child: PlatillosScreen(),
        );
      case 'categorias':
        return const Material(
          color: Colors.transparent,
          child: CategoriasScreen(),
        );
      case 'proveedores':
        return const ProveedoresScreen();
      case 'usuarios':
        return const UsuariosScreen();
      case 'clientes':
        return const ClientesScreen();
      case 'mesas':
        return const MesasScreen();
      case 'cajas':
        return CajasScreen(
          rol: widget.rol,
          idUsuario: _activeUserId,
        );
      case 'entradas':
        return EntradasScreen(
          onOpenProveedores: () {
            setState(() {
              _currentSection = 'proveedores';
            });
          },
        );
      default:
        return _placeholder('Sección');
    }
  }

  Widget _loadingCashCard() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.all(28),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(
              color: Color(0xFFE4002B),
            ),
            SizedBox(height: 16),
            Text(
              'Cargando caja asignada...',
              style: TextStyle(
                color: Color(0xFF351116),
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _accessDenied() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.all(28),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFEDE3E3)),
        ),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.lock_person_rounded,
                size: 54,
                color: Color(0xFFE4002B),
              ),
              SizedBox(height: 14),
              Text(
                'Este rol no tiene acceso al sistema',
                style: TextStyle(
                  color: Color(0xFF241015),
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _placeholder(String title) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.all(28),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFEDE3E3)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x12000000),
              blurRadius: 22,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: Center(
          child: Text(
            title,
            style: const TextStyle(
              color: Color(0xFF241015),
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}
