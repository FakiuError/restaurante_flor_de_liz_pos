import 'package:flutter/material.dart';
//import 'package:panaderia_nicol_pos/screens/salon_screen.dart';
//import 'package:panaderia_nicol_pos/screens/ventas_screen.dart';
import 'custom_top_bar.dart';
import 'sidebar.dart';
import '../usuarios_screen.dart';
import '../clientes_screen.dart';
//import '../mesas_screen.dart';
import '../proveedores_screen.dart';
import '../categorias_screen.dart';
import '../productos_screen.dart';
import '../platillos_screen.dart';
import '../cajas_screen.dart';
//import '../ventas_screen.dart';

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
  bool _sidebarCollapsed = false;
  String _currentSection = '';

  static const Color _pageBg = Color(0xFFF7F4F3);

  @override
  void initState() {
    super.initState();
    _currentSection = widget.rol == 'Administrador' ? 'dashboard' : 'venta_rapida';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _pageBg,
      body: Column(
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
                  collapsed: _sidebarCollapsed,
                  selectedKey: _currentSection,
                  onToggle: () {
                    setState(() => _sidebarCollapsed = !_sidebarCollapsed);
                  },
                  onSelect: (section) {
                    setState(() => _currentSection = section);
                  },
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: _buildContent(),
                  ),
                ),
              ],
            ),
          ),
        ],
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
      default:
        return 'Sección';
    }
  }

  Widget _buildContent() {
    switch (_currentSection) {
      case 'dashboard':
        return _placeholder('Dashboard');
      case 'salon':
        //return const SalonScreen(idUsuario: 1);
        return _placeholder('Salón');
      case 'venta_rapida':
        //return const VentasScreen(idUsuario: 1);
        return _placeholder('Venta rápida');
      case 'productos':
        return ProductosScreen(
          key: const ValueKey('productos'),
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
          key: ValueKey('platillos'),
          color: Colors.transparent,
          child: PlatillosScreen(),
        );
      case 'categorias':
        return const Material(
          key: ValueKey('categorias'),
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
        //return const MesasScreen();
        return _placeholder('Mesas');
      case 'cajas':
        return const CajasScreen();
      default:
        return _placeholder('Sección');
    }
  }

  Widget _placeholder(String title) {
    return Container(
      key: ValueKey(title),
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