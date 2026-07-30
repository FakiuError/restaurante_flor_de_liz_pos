import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:restaurante_flor_de_liz_pos/services/productos_service.dart';
import 'package:restaurante_flor_de_liz_pos/core/usuario_activo.dart';
import 'package:restaurante_flor_de_liz_pos/core/caja_activa.dart';
import 'package:restaurante_flor_de_liz_pos/core/responsive.dart';
import 'package:restaurante_flor_de_liz_pos/screens/platillos_screen.dart';
import 'package:restaurante_flor_de_liz_pos/screens/dialog/crear_producto_dialog.dart';
import 'package:restaurante_flor_de_liz_pos/screens/dialog/presentaciones_producto_dialog.dart';
import 'package:restaurante_flor_de_liz_pos/utils/currency_utils.dart';

class ProductosScreen extends StatefulWidget {
  final VoidCallback? onOpenPlatillos;
  final VoidCallback? onOpenCategorias;

  const ProductosScreen({
    super.key,
    this.onOpenPlatillos,
    this.onOpenCategorias,
  });

  @override
  State<ProductosScreen> createState() => _ProductosScreenState();
}

class _ProductosScreenState extends State<ProductosScreen> {
  final ProductosService _service = ProductosService();
  final TextEditingController _buscarCtrl = TextEditingController();

  List<Map<String, dynamic>> _productos = [];
  List<Map<String, dynamic>> _productosInventario = [];
  List<Map<String, dynamic>> _proveedores = [];
  List<Map<String, dynamic>> _categorias = [];

  String _buscar = '';
  String _estado = '1';
  String _proveedorId = '';
  String _categoriaId = '';
  String _estadoInventario = '';
  String _orden = 'id';
  String _direccion = 'DESC';

  int _paginaActual = 1;
  int _totalPaginas = 1;
  int _totalRegistros = 0;

  @override
  void initState() {
    super.initState();
    _cargarFiltros();
    _cargarProductos();
  }

  Future<void> _cargarFiltros() async {
    _proveedores = await _service.obtenerProveedores();
    _categorias = await _service.obtenerCategorias();

    final productosRes = await _service.obtenerProductos(
      estado: '1',
      orden: 'nombre',
      direccion: 'ASC',
      page: 1,
      limit: 500,
    );

    _productosInventario = List<Map<String, dynamic>>.from(productosRes['data'] ?? []);

    setState(() {});
  }

  Future<void> _cargarProductos() async {
    final res = await _service.obtenerProductos(
      buscar: _buscar,
      estado: _estado,
      proveedorId: _proveedorId,
      categoriaId: _categoriaId,
      estadoInventario: _estadoInventario,
      orden: _orden,
      direccion: _direccion,
      page: _paginaActual,
    );

    setState(() {
      _productos = List<Map<String, dynamic>>.from(res['data']);
      _totalRegistros = res['total'];
      _totalPaginas = res['totalPages'];
    });
  }

  void _confirmarReactivar(Map<String, dynamic> producto) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Reactivar producto'),
        content: Text(
          'En el momento no es posible activar el producto "${producto['nombre']}"',
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Colors.black,
            ),
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _confirmarEliminar(Map<String, dynamic> producto) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Eliminar producto'),
        content: Text(
          '¿Deseas eliminar el producto "${producto['nombre']}"?',
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Colors.black,
            ),
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () {
              Navigator.pop(context);
              _desactivarProducto(producto['id']);
            },
            child: const Text('Desactivar'),
          ),
        ],
      ),
    );
  }

  Future<void> _desactivarProducto(int id) async {
    final ok = await _service.cambiarEstadoProducto(id, 0);

    if (ok) {
      //ScaffoldMessenger.of(context).showSnackBar(
      //const SnackBar(content: Text('Proveedor desactivado')),
      //);
      _cargarProductos();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error al eliminar producto')),
      );
    }
  }

  Future<void> _abrirDialogBajaProducto(Map<String, dynamic> producto) async {
    if (producto['estado'].toString() != '1') {
      _mostrarMensaje('No se puede registrar baja sobre un producto inactivo');
      return;
    }

    if (UsuarioActivo().id == null) {
      _mostrarMensaje('No se encontró el usuario activo');
      return;
    }

    if (!CajaActiva().tieneCajaActiva || CajaActiva().idCaja == null) {
      _mostrarMensaje('Debes activar una caja antes de registrar una baja');
      return;
    }

    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => BajaProductoDialog(
        producto: producto,
        service: _service,
      ),
    );

    if (ok == true) {
      await _cargarProductos();
    }
  }

  void _mostrarMensaje(String mensaje, {Color color = Colors.red}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje), backgroundColor: color),
    );
  }

  Future<void> _abrirPresentacionesProducto(Map<String, dynamic> producto) async {
    if (_productosInventario.isEmpty) {
      final productosRes = await _service.obtenerProductos(
        estado: '1',
        orden: 'nombre',
        direccion: 'ASC',
        page: 1,
        limit: 500,
      );
      _productosInventario = List<Map<String, dynamic>>.from(productosRes['data'] ?? []);
    }

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => PresentacionesProductoDialog(
        producto: producto,
        productos: _productosInventario,
        categorias: _categorias,
      ),
    );

    await _cargarProductos();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final pagePadding = AppResponsive.pagePaddingFor(constraints.maxWidth);
        final innerWidth = (constraints.maxWidth - pagePadding.horizontal)
            .clamp(1.0, double.infinity)
            .toDouble();
        final compactTable = innerWidth < 920;
        return Padding(
          padding: pagePadding,
          child: Column(
            children: [
              _buildTopBar(innerWidth),
              SizedBox(height: AppResponsive.gapFor(constraints.maxWidth)),
              if (!compactTable) ...[
                _buildHeader(),
                const Divider(height: 1),
              ],
              Expanded(
                child: compactTable ? _buildCardList() : _buildLista(),
              ),
              const Divider(height: 1),
              _buildPaginationBar(),
            ],
          ),
        );
      },
    );
  }

  // ───────────────── TOP BAR ─────────────────
  Widget _buildTopBar(double availableWidth) {
    final searchWidth = availableWidth < 1160
        ? availableWidth
        : AppResponsive.clampDouble(availableWidth * 0.28, 280, 430);

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: searchWidth,
          child: TextField(
            controller: _buscarCtrl,
            onChanged: (v) {
              _buscar = v;
              _paginaActual = 1;
              _cargarProductos();
            },
            decoration: InputDecoration(
              hintText: 'Buscar productos base o presentaciones...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        _dropdown(
          value: _estado,
          hint: 'Estado',
          items: const {
            '1': 'Activos',
            '0': 'Eliminados',
          },
          onChanged: (v) {
            _estado = v!;
            _cargarProductos();
          },
        ),
        _dropdown(
          value: _proveedorId,
          hint: 'Proveedor',
          items: {
            '': 'Todos',
            for (var p in _proveedores) '${p['id']}': p['razon'],
          },
          onChanged: (v) {
            _proveedorId = v!;
            _cargarProductos();
          },
        ),
        _dropdown(
          value: _categoriaId,
          hint: 'Categoría',
          items: {
            '': 'Todas',
            for (var c in _categorias) '${c['id']}': c['nombre'],
          },
          onChanged: (v) {
            _categoriaId = v!;
            _cargarProductos();
          },
        ),
        _dropdown(
          value: _estadoInventario,
          hint: 'Inventario',
          items: const {
            '': 'Todos',
            '1': 'Disponible',
            '0': 'Agotado',
          },
          onChanged: (v) {
            _estadoInventario = v!;
            _cargarProductos();
          },
        ),
        IconButton.filledTonal(
          tooltip: 'Cambiar orden',
          icon: Icon(
            _direccion == 'ASC' ? Icons.arrow_upward : Icons.arrow_downward,
            color: _direccion == 'ASC' ? Colors.red : Colors.green,
          ),
          onPressed: () {
            setState(() {
              _direccion = _direccion == 'ASC' ? 'DESC' : 'ASC';
            });
            _cargarProductos();
          },
        ),

        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFFDCE4),
            foregroundColor: Colors.black,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
          icon: const Icon(Icons.category),
          label: const Text('Categorias'),
          onPressed: widget.onOpenCategorias,
        ),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF351116),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
          icon: const Icon(Icons.restaurant_menu_rounded),
          label: const Text('Platillos'),
          onPressed: widget.onOpenPlatillos,
        ),
        /// ➕ NUEVO
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFdd0330),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
          icon: const Icon(Icons.add),
          label: const Text('Nuevo producto'),
          onPressed: () async {
            final creado = await showDialog(
              context: context,
              builder: (_) => CrearProductoDialog(
                proveedores: _proveedores,
                categorias: _categorias,
              ),
            );

            if (creado == true) {
              await _cargarFiltros();
              _cargarProductos();
            }
          },
        ),
      ],
    );
  }

  // ───────────────── HEADER ─────────────────
  Widget _buildHeader() {
    return Row(
      children: const [
        _HeaderCell('Nombre'),
        _HeaderCell('Proveedor'),
        _HeaderCell('Inventario'),
        //_HeaderCell('Presentación base'),
        //_HeaderCell('Precio base POS'),
        _HeaderCell('Presentaciones'),
        _HeaderCell('Flujo'),
        _HeaderCell('Estado'),
        SizedBox(width: 174),
      ],
    );
  }

  // ───────────────── LISTA ─────────────────
  Widget _buildLista() {
    if (_productos.isEmpty) {
      return const Center(child: Text('No hay productos'));
    }

    return ListView.separated(
      itemCount: _productos.length,
      separatorBuilder: (_, __) => const Divider(),
      itemBuilder: (_, i) {
        final p = _productos[i];
        final activo = p['estado'] == 1;

        final proveedorNombre =
        p['proveedor'] != null && p['proveedor']['nombre'] != null
            ? p['proveedor']['nombre'].toString()
            : '—';

        final presentacion = p['presentacion_default'] is Map
            ? Map<String, dynamic>.from(p['presentacion_default'])
            : <String, dynamic>{};
        final presentacionNombre = presentacion['nombre']?.toString() ?? '—';
        final presentacionesCount = p['total_presentaciones']?.toString() ?? '0';

        return Row(
          children: [
            _Cell(p['nombre_base']?.toString() ?? p['nombre']?.toString() ?? '—'),
            _Cell(proveedorNombre),
            _Cell(p['stock']?.toString() ?? '0'),
            //_Cell(presentacionNombre),
            //_Cell(CurrencyUtils.formatCop(presentacion['precio'] ?? 0)),
            _Cell(presentacionesCount),
            _Cell(
              (int.tryParse((p['maneja_estados'] ?? 1).toString()) ?? 1) == 1
                  ? 'Cocina'
                  : 'Venta directa',
              color: (int.tryParse((p['maneja_estados'] ?? 1).toString()) ?? 1) == 1
                  ? const Color(0xFF8A5A00)
                  : const Color(0xFF0B7A53),
            ),
            _Cell(
              activo ? 'Activo' : 'Inactivo',
              color: activo ? Colors.green : Colors.red,
            ),
            SizedBox(
              width: 174,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (activo)
                    IconButton(
                      tooltip: 'Registrar baja de inventario',
                      icon: const Icon(
                        Icons.remove_circle_outline,
                        size: 19,
                        color: Color(0xFFdd0330),
                      ),
                      onPressed: () => _abrirDialogBajaProducto(p),
                    ),
                  if (activo)
                    IconButton(
                      tooltip: 'Presentaciones',
                      icon: const Icon(
                        Icons.layers_outlined,
                        size: 19,
                        color: Color(0xFF351116),
                      ),
                      onPressed: () => _abrirPresentacionesProducto(p),
                    ),
                  IconButton(
                    icon: const Icon(Icons.edit, size: 18, color: Colors.amber),
                    onPressed: () async {
                      final actualizado = await showDialog(
                        context: context,
                        builder: (_) => CrearProductoDialog(
                          producto: p,
                          proveedores: _proveedores,
                          categorias: _categorias,
                        ),
                      );

                      if (actualizado == true) {
                        await _cargarFiltros();
                        _cargarProductos();
                      }
                    },
                  ),
                  IconButton(
                    tooltip: activo
                        ? 'Desactivar producto'
                        : 'Reactivar producto',
                    icon: Icon(
                      activo ? Icons.delete : Icons.restore,
                      size: 18,
                      color: activo ? Colors.red : Colors.green,
                    ),
                    onPressed: () => activo
                        ? _confirmarEliminar(p)
                        : _confirmarReactivar(p),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCardList() {
    if (_productos.isEmpty) {
      return const Center(child: Text('No hay productos'));
    }

    return ListView.separated(
      padding: const EdgeInsets.only(top: 4),
      itemCount: _productos.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final p = _productos[index];
        final activo = p['estado'] == 1;
        final proveedorNombre = p['proveedor'] is Map
            ? (p['proveedor']['nombre']?.toString() ?? '—')
            : '—';
        final presentacionesCount = p['total_presentaciones']?.toString() ?? '0';
        final manejaEstados =
            int.tryParse((p['maneja_estados'] ?? 1).toString()) ?? 1;

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFEDE3E3)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0D000000),
                blurRadius: 12,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      p['nombre_base']?.toString() ??
                          p['nombre']?.toString() ??
                          '—',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  _statusBadge(
                    activo ? 'Activo' : 'Inactivo',
                    activo ? Colors.green : Colors.red,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _infoChip(Icons.local_shipping_outlined, proveedorNombre),
                  _infoChip(Icons.inventory_2_outlined, 'Stock ${p['stock'] ?? 0}'),
                  _infoChip(Icons.layers_outlined, '$presentacionesCount presentaciones'),
                  _infoChip(
                    manejaEstados == 1
                        ? Icons.soup_kitchen_outlined
                        : Icons.flash_on_rounded,
                    manejaEstados == 1 ? 'Cocina' : 'Venta directa',
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  spacing: 4,
                  children: [
                    if (activo)
                      IconButton(
                        tooltip: 'Registrar baja',
                        onPressed: () => _abrirDialogBajaProducto(p),
                        icon: const Icon(
                          Icons.remove_circle_outline,
                          color: Color(0xFFDD0330),
                        ),
                      ),
                    if (activo)
                      IconButton(
                        tooltip: 'Presentaciones',
                        onPressed: () => _abrirPresentacionesProducto(p),
                        icon: const Icon(
                          Icons.layers_outlined,
                          color: Color(0xFF351116),
                        ),
                      ),
                    IconButton(
                      tooltip: 'Editar',
                      onPressed: () async {
                        final actualizado = await showDialog(
                          context: context,
                          builder: (_) => CrearProductoDialog(
                            producto: p,
                            proveedores: _proveedores,
                            categorias: _categorias,
                          ),
                        );
                        if (actualizado == true) {
                          await _cargarFiltros();
                          _cargarProductos();
                        }
                      },
                      icon: const Icon(Icons.edit, color: Colors.amber),
                    ),
                    IconButton(
                      tooltip: activo ? 'Desactivar' : 'Reactivar',
                      onPressed: () => activo
                          ? _confirmarEliminar(p)
                          : _confirmarReactivar(p),
                      icon: Icon(
                        activo ? Icons.delete : Icons.restore,
                        color: activo ? Colors.red : Colors.green,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _infoChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F4F3),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: const Color(0xFF6F6063)),
          const SizedBox(width: 5),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 190),
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w800),
      ),
    );
  }

  // ───────────────── PAGINATION ─────────────────
  Widget _buildPaginationBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Colors.grey.withOpacity(0.2)),
        ),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 6,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            'Mostrando ${_productos.length} de $_totalRegistros registros',
            style: const TextStyle(color: Colors.black54),
          ),

          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: _paginaActual > 1
                    ? () {
                  setState(() => _paginaActual--);
                  _cargarProductos();
                }
                    : null,
              ),

              Text(
                'Página $_paginaActual de $_totalPaginas',
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),

              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: _paginaActual < _totalPaginas
                    ? () {
                  setState(() => _paginaActual++);
                  _cargarProductos();
                }
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }


  Widget _dropdown({
    required String value,
    required String hint,
    required Map<String, String> items,
    required Function(String?) onChanged,
  }) {
    return SizedBox(
      width: 150,
      child: DropdownButtonFormField<String>(
        value: value,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: hint,
          isDense: true,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
        items: items.entries
            .map(
              (e) => DropdownMenuItem(
                value: e.key,
                child: Text(
                  e.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )
            .toList(),
        onChanged: onChanged,
      ),
    );
  }
}


// ───────────────── DIALOG BAJA DE PRODUCTO ─────────────────
class BajaProductoDialog extends StatefulWidget {
  final Map<String, dynamic> producto;
  final ProductosService service;

  const BajaProductoDialog({
    super.key,
    required this.producto,
    required this.service,
  });

  @override
  State<BajaProductoDialog> createState() => _BajaProductoDialogState();
}

class _BajaProductoDialogState extends State<BajaProductoDialog> {
  static const String _baseImagenUrl = 'http://200.7.100.146';

  final TextEditingController _cantidadCtrl = TextEditingController(text: '1');
  final TextEditingController _motivoCtrl = TextEditingController();

  bool _guardando = false;

  double get _stockActual => _parseCantidad(widget.producto['stock']);
  double get _cantidad => _parseCantidad(_cantidadCtrl.text);
  double get _stockDespues => _stockActual - _cantidad;

  @override
  void dispose() {
    _cantidadCtrl.dispose();
    _motivoCtrl.dispose();
    super.dispose();
  }

  Future<void> _guardarBaja() async {
    if (_guardando) return;

    final cantidad = _cantidad;
    final motivo = _motivoCtrl.text.trim();
    final idEmpleado = UsuarioActivo().id;
    final idProducto = int.tryParse(widget.producto['id'].toString()) ?? 0;

    if (idEmpleado == null) {
      _mostrarMensaje('No se encontró el usuario activo');
      return;
    }

    if (idProducto <= 0) {
      _mostrarMensaje('Producto inválido');
      return;
    }

    if (cantidad <= 0) {
      _mostrarMensaje('La cantidad de la baja debe ser mayor a cero');
      return;
    }

    if (motivo.isEmpty) {
      _mostrarMensaje('Debes escribir el motivo de la baja');
      return;
    }

    if (_stockDespues < 0) {
      final continuar = await _confirmarStockNegativo();
      if (continuar != true) return;
    }

    setState(() => _guardando = true);

    try {
      final idCaja = CajaActiva().idCaja;

      if (idCaja == null) {
        _mostrarMensaje('Debes activar una caja antes de registrar una baja');
        return;
      }

      final res = await widget.service.registrarBajaProducto(
        idProducto: idProducto,
        idCaja: idCaja,
        idEmpleado: idEmpleado,
        cantidad: cantidad,
        motivo: motivo,
      );

      if (!mounted) return;

      if (res['success'] == true) {
        _mostrarMensaje('Baja registrada correctamente', ok: true);
        Navigator.pop(context, true);
      } else {
        _mostrarMensaje(res['error'] ?? 'No se pudo registrar la baja');
      }
    } catch (e) {
      if (!mounted) return;
      _mostrarMensaje('Error registrando baja: $e');
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  Future<bool?> _confirmarStockNegativo() {
    return showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Stock quedará negativo'),
        content: Text(
          'La baja dejará el stock de "${widget.producto['nombre']}" en ${_formatCantidad(_stockDespues)}.\n\n'
              '¿Deseas continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFdd0330),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.check_rounded, size: 18),
            label: const Text('Sí, continuar'),
          ),
        ],
      ),
    );
  }

  void _mostrarMensaje(String mensaje, {bool ok = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje),
        backgroundColor: ok ? Colors.green : Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stockDespues = _stockDespues;

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: AppResponsive.dialogInset(context),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: AppResponsive.dialogConstraints(context, maxWidth: 650),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 18),
              _buildProductoResumen(),
              const SizedBox(height: 18),
              LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth < 520) {
                    return Column(
                      children: [
                        _buildCantidadField(),
                        const SizedBox(height: 12),
                        _buildStockProyectado(stockDespues),
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _buildCantidadField()),
                      const SizedBox(width: 14),
                      Expanded(child: _buildStockProyectado(stockDespues)),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _motivoCtrl,
                maxLines: 3,
                maxLength: 200,
                decoration: InputDecoration(
                  labelText: 'Motivo de la baja',
                  hintText: 'Ej: producto vencido, avería, pérdida, consumo interno...',
                  filled: true,
                  fillColor: Colors.grey.shade50,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _buildAcciones(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: const Color(0xFFdd0330).withOpacity(0.12),
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(
            Icons.remove_circle_outline,
            color: Color(0xFFdd0330),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                'Registrar baja de inventario',
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 3),
              Text(
                'Indica la cantidad y el motivo. El inventario se descontará al guardar.',
                style: TextStyle(color: Colors.black54, fontSize: 13),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Cerrar',
          onPressed: _guardando ? null : () => Navigator.pop(context, false),
          icon: const Icon(Icons.close),
        ),
      ],
    );
  }

  Widget _buildProductoResumen() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: const Color(0xFFdd0330).withOpacity(0.08),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.inventory_2_outlined, color: Color(0xFFdd0330), size: 32),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.producto['nombre']?.toString() ?? 'Producto',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 10,
                  runSpacing: 7,
                  children: [
                    _chipDato('Stock universal', _formatCantidad(_stockActual)),
                    _chipDato('Proveedor', widget.producto['proveedor']?['nombre']?.toString() ?? '—'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chipDato(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: RichText(
        text: TextSpan(
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(color: Colors.black54, fontSize: 12),
            ),
            TextSpan(
              text: value,
              style: const TextStyle(
                color: Colors.black87,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCantidadField() {
    return TextField(
      controller: _cantidadCtrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]')),
      ],
      decoration: InputDecoration(
        labelText: 'Cantidad a dar de baja',
        hintText: 'Ej: 1',
        filled: true,
        fillColor: Colors.grey.shade50,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
      onChanged: (_) => setState(() {}),
    );
  }

  Widget _buildStockProyectado(double stockDespues) {
    final negativo = stockDespues < 0;
    final color = negativo ? Colors.red.shade700 : Colors.green.shade700;

    return Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.22)),
      ),
      child: Row(
        children: [
          Icon(
            negativo ? Icons.warning_amber_rounded : Icons.check_circle_outline,
            color: color,
            size: 21,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Stock después de la baja',
                  style: TextStyle(fontSize: 11.5, color: Colors.black54),
                ),
                Text(
                  _formatCantidad(stockDespues),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: color,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAcciones() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: _guardando ? null : () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFdd0330),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: _guardando ? null : _guardarBaja,
            icon: _guardando
                ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            )
                : const Icon(Icons.save_outlined),
            label: Text(_guardando ? 'Guardando...' : 'Guardar baja'),
          ),
        ),
      ],
    );
  }

  String _urlImagen(dynamic value) {
    final raw = value?.toString().trim() ?? '';
    if (raw.isEmpty) return '';
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    return '$_baseImagenUrl$raw';
  }

  static double _parseCantidad(dynamic value) {
    if (value is num) return value.toDouble();
    final text = value
        ?.toString()
        .replaceAll(',', '.')
        .replaceAll(RegExp(r'[^0-9.\-]'), '') ??
        '';
    return double.tryParse(text) ?? 0;
  }

  static String _formatCantidad(dynamic value) {
    final n = _parseCantidad(value);
    if (n == n.roundToDouble()) return n.round().toString();
    return n
        .toStringAsFixed(3)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }
}

// ───────────────── CELDAS ─────────────────
class _HeaderCell extends StatelessWidget {
  final String text;
  const _HeaderCell(this.text);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Text(text, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
    );
  }
}

class _Cell extends StatelessWidget {
  final String text;
  final Color? color;
  const _Cell(this.text, {this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Text(text, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: color)),
    );
  }
}