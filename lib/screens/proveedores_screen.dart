import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:restaurante_flor_de_liz_pos/services/proveedores_service.dart';
import 'package:restaurante_flor_de_liz_pos/core/caja_activa.dart';
import 'package:restaurante_flor_de_liz_pos/core/responsive.dart';
import 'package:restaurante_flor_de_liz_pos/core/usuario_activo.dart';
import 'package:restaurante_flor_de_liz_pos/screens/dialog/crear_proveedor_dialog.dart';
import 'package:restaurante_flor_de_liz_pos/utils/currency_utils.dart';
import 'package:restaurante_flor_de_liz_pos/utils/image_url_utils.dart';

class ProveedoresScreen extends StatefulWidget {
  const ProveedoresScreen({super.key});

  @override
  State<ProveedoresScreen> createState() => _ProveedoresScreenState();
}

class _ProveedoresScreenState extends State<ProveedoresScreen> {
  final ProveedoresService _service = ProveedoresService();
  final TextEditingController _buscarCtrl = TextEditingController();

  List<Map<String, dynamic>> _proveedores = [];

  String _buscar = '';
  String _estado = '1'; // activos por defecto
  String _orden = 'id';
  String _direccion = 'DESC';

  int _paginaActual = 1;
  int _totalPaginas = 1;
  int _totalRegistros = 0;

  @override
  void initState() {
    super.initState();
    _cargarProveedores();
  }

  @override
  void dispose() {
    _buscarCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargarProveedores() async {
    final res = await _service.obtenerProveedores(
      buscar: _buscar,
      estado: _estado,
      orden: _orden,
      direccion: _direccion,
      page: _paginaActual,
    );

    if (!mounted) return;

    setState(() {
      _proveedores = res['data'] is List
          ? List<Map<String, dynamic>>.from(res['data'])
          : <Map<String, dynamic>>[];
      _totalRegistros = int.tryParse((res['total'] ?? 0).toString()) ?? 0;
      _totalPaginas = int.tryParse((res['totalPages'] ?? 1).toString()) ?? 1;
    });
  }

  void _confirmarReactivar(Map<String, dynamic> proveedor) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Reactivar proveedor'),
        content: Text(
          '¿Deseas reactivar al proveedor "${proveedor['razon']}"?',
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
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(context);
              _reactivarProveedor(proveedor['id']);
            },
            child: const Text('Reactivar'),
          ),
        ],
      ),
    );
  }

  Future<void> _reactivarProveedor(int id) async {
    final ok = await _service.cambiarEstadoProveedor(id, 1);
    if (!mounted) return;

    if (ok) {
      _cargarProveedores();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error al reactivar proveedor')),
      );
    }
  }

  void _confirmarEliminar(Map<String, dynamic> proveedor) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Desactivar proveedor'),
        content: Text(
          '¿Deseas desactivar al proveedor "${proveedor['razon']}"?',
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
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(context);
              _desactivarProveedor(proveedor['id']);
            },
            child: const Text('Desactivar'),
          ),
        ],
      ),
    );
  }

  Future<void> _desactivarProveedor(int id) async {
    final ok = await _service.cambiarEstadoProveedor(id, 0);

    if (!mounted) return;

    if (ok) {
      _cargarProveedores();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error al desactivar proveedor')),
      );
    }
  }

  Future<void> _abrirDialogEntradaProveedor(Map<String, dynamic> proveedor) async {
    if (UsuarioActivo().id == null) {
      _mostrarMensaje('No se encontró el usuario activo');
      return;
    }

    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => EntradaProveedorDialog(
        proveedor: proveedor,
        service: _service,
      ),
    );

    if (ok == true) {
      await _cargarProveedores();
    }
  }

  void _mostrarMensaje(String mensaje, {Color color = Colors.red}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje), backgroundColor: color),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => Padding(
        padding: AppResponsive.pagePaddingFor(constraints.maxWidth),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTopBar(),
            SizedBox(height: AppResponsive.gapFor(constraints.maxWidth)),
            Expanded(
              child: ResponsiveDataArea(
                minWidth: 1120,
                header: _buildTableHeader(),
                body: _buildProveedores(),
                footer: _buildPaginationBar(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ───────────────── TOP BAR ─────────────────
  Widget _buildTopBar() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 720;
        return Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: compact ? constraints.maxWidth : constraints.maxWidth - 410,
              child: TextField(
                controller: _buscarCtrl,
                onChanged: (v) {
                  _buscar = v;
                  _paginaActual = 1;
                  _cargarProveedores();
                },
                decoration: InputDecoration(
                  hintText: 'Buscar proveedor...',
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
            SizedBox(
              width: 130,
              child: DropdownButtonFormField<String>(
                value: _estado,
                isExpanded: true,
                decoration: const InputDecoration(isDense: true, border: UnderlineInputBorder()),
                items: const [
                  DropdownMenuItem(value: '1', child: Text('Activos')),
                  DropdownMenuItem(value: '0', child: Text('Eliminados')),
                ],
                onChanged: (v) {
                  setState(() {
                    _estado = v!;
                    _paginaActual = 1;
                  });
                  _cargarProveedores();
                },
              ),
            ),
            IconButton(
              tooltip: 'Cambiar orden',
              icon: Icon(
                _direccion == 'ASC' ? Icons.arrow_upward : Icons.arrow_downward,
                color: _direccion == 'ASC' ? Colors.red : Colors.green,
              ),
              onPressed: () {
                setState(() => _direccion = _direccion == 'ASC' ? 'DESC' : 'ASC');
                _cargarProveedores();
              },
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFdd0330),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Nuevo proveedor'),
              onPressed: () async {
                final creado = await showDialog(
                  context: context,
                  builder: (_) => const CrearProveedorDialog(),
                );
                if (creado == true) _cargarProveedores();
              },
            ),
          ],
        );
      },
    );
  }

  // ───────────────── TABLE HEADER ─────────────────
  Widget _buildTableHeader() {
    return const Row(
      children: [
        _HeaderCell('Nombre'),
        _HeaderCell('Apellido'),
        _HeaderCell('Razón'),
        _HeaderCell('Teléfono'),
        _HeaderCell('Correo'),
        _HeaderCell('Dirección'),
        _HeaderCell('Estado'),
        SizedBox(width: 132),
      ],
    );
  }

  // ───────────────── LIST ─────────────────
  Widget _buildProveedores() {
    if (_proveedores.isEmpty) {
      return const Center(child: Text('No hay proveedores'));
    }

    return ListView.separated(
      itemCount: _proveedores.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final p = _proveedores[i];
        final activo = p['estado'].toString() == '1';

        String val(dynamic v) {
          final text = v?.toString() ?? '';
          return text.trim().isEmpty ? 'No tiene' : text;
        }

        return Row(
          children: [
            _Cell(val(p['nombre'])),
            _Cell(val(p['apellido'])),
            _Cell(val(p['razon'])),
            _Cell(val(p['telefono'])),
            _Cell(val(p['correo'])),
            _Cell(val(p['direccion'])),
            _Cell(
              activo ? 'Activo' : 'Eliminado',
              color: activo ? Colors.green : Colors.red,
            ),
            SizedBox(
              width: 132,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (activo)
                    IconButton(
                      tooltip: 'Crear entrada a proveedor',
                      icon: const Icon(
                        Icons.inventory_2_outlined,
                        size: 19,
                        color: Color(0xFF536DFE),
                      ),
                      onPressed: () => _abrirDialogEntradaProveedor(p),
                    ),
                  IconButton(
                    tooltip: 'Editar proveedor',
                    icon: const Icon(Icons.edit, size: 18, color: Colors.amber),
                    onPressed: () async {
                      final actualizado = await showDialog(
                        context: context,
                        builder: (_) => CrearProveedorDialog(proveedor: p),
                      );

                      if (actualizado == true) {
                        _cargarProveedores();
                      }
                    },
                  ),
                  IconButton(
                    tooltip: activo
                        ? 'Desactivar proveedor'
                        : 'Reactivar proveedor',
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
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Mostrando ${_proveedores.length} de $_totalRegistros registros',
            style: const TextStyle(color: Colors.black54),
          ),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: _paginaActual > 1
                    ? () {
                  setState(() => _paginaActual--);
                  _cargarProveedores();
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
                  _cargarProveedores();
                }
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ───────────────── DIALOG ENTRADA PROVEEDOR ─────────────────
class EntradaProveedorDialog extends StatefulWidget {
  final Map<String, dynamic> proveedor;
  final ProveedoresService service;

  const EntradaProveedorDialog({
    super.key,
    required this.proveedor,
    required this.service,
  });

  @override
  State<EntradaProveedorDialog> createState() => _EntradaProveedorDialogState();
}

class _EntradaProveedorDialogState extends State<EntradaProveedorDialog> {

  final TextEditingController _buscarCtrl = TextEditingController();
  final TextEditingController _totalEntradaCtrl = TextEditingController(
    text: CurrencyUtils.formatControllerValue(0),
  );
  final List<Map<String, dynamic>> _productos = [];
  final List<_EntradaItem> _items = [];

  Timer? _debounce;
  bool _cargandoProductos = true;
  bool _guardando = false;
  bool _esCaja = true;
  bool _totalEditadoManual = false;
  bool _sincronizandoTotalCtrl = false;
  String _metodo = 'efectivo';
  int _estadoRecepcion = 1; // 1 Recibido, 2 Pendiente
  int _estadoPago = 1; // 1 Pagado, 2 Pendiente

  double get _totalCalculadoItems => _items.fold<double>(
    0,
        (sum, item) => sum + item.total,
  );

  double get _totalEntrada {
    if (_totalEditadoManual) {
      return CurrencyUtils.parse(_totalEntradaCtrl.text);
    }

    return _totalCalculadoItems;
  }

  double get _diferenciaTotalManual => _totalEntrada - _totalCalculadoItems;

  String get _nombreProveedor =>
      (widget.proveedor['razon'] ?? 'Proveedor').toString();

  @override
  void initState() {
    super.initState();
    _cargarProductos();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _buscarCtrl.dispose();
    _totalEntradaCtrl.dispose();
    for (final item in _items) {
      item.dispose();
    }
    super.dispose();
  }

  Future<void> _cargarProductos() async {
    setState(() => _cargandoProductos = true);

    final idProveedor = int.tryParse(widget.proveedor['id'].toString()) ?? 0;
    final res = await widget.service.obtenerProductosProveedor(
      idProveedor: idProveedor,
      buscar: _buscarCtrl.text.trim(),
    );

    if (!mounted) return;

    setState(() {
      _productos
        ..clear()
        ..addAll(
          res['success'] == true && res['data'] is List
              ? List<Map<String, dynamic>>.from(res['data'])
              : <Map<String, dynamic>>[],
        );
      _cargandoProductos = false;
    });

    if (res['success'] != true && mounted) {
      _mostrarMensaje(
        res['error'] ?? 'No se pudieron cargar los productos del proveedor',
      );
    }
  }

  void _buscarProductos(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 280), _cargarProductos);
  }

  void _agregarProducto(Map<String, dynamic> producto) {
    final id = int.tryParse(producto['id'].toString()) ?? 0;
    if (id <= 0) return;

    final index = _items.indexWhere((item) => item.idProducto == id);

    setState(() {
      if (index == -1) {
        _items.add(_EntradaItem.fromProducto(producto));
      } else {
        final item = _items[index];
        item.cantidad += 1;
        item.cantidadCtrl.text = _formatCantidadInput(item.cantidad);
      }
      _sincronizarTotalDesdeItems();
    });
  }

  void _eliminarItem(_EntradaItem item) {
    setState(() {
      item.dispose();
      _items.remove(item);
      _sincronizarTotalDesdeItems();
    });
  }

  void _sincronizarTotalDesdeItems({bool forzar = false}) {
    if (_totalEditadoManual && !forzar) return;

    _sincronizandoTotalCtrl = true;
    _totalEntradaCtrl.text = CurrencyUtils.formatControllerValue(_totalCalculadoItems);
    _sincronizandoTotalCtrl = false;
  }

  void _marcarTotalManual() {
    if (_sincronizandoTotalCtrl) return;
    if (_totalEditadoManual) {
      setState(() {});
      return;
    }
    setState(() => _totalEditadoManual = true);
  }

  void _usarTotalCalculado() {
    setState(() {
      _totalEditadoManual = false;
      _sincronizarTotalDesdeItems(forzar: true);
    });
  }

  Future<void> _guardarEntrada() async {
    if (_guardando) return;

    if (_items.isEmpty) {
      _mostrarMensaje('Agrega al menos un producto a la entrada');
      return;
    }

    final idCaja = CajaActiva().idCaja;
    final idEmpleado = UsuarioActivo().id;

    if (idEmpleado == null) {
      _mostrarMensaje('Debes tener un usuario activo');
      return;
    }

    // El flujo anterior se conserva como predeterminado: Recibido + Pagado.
    // Solo el pago requiere caja activa; una recepción pendiente o un ingreso
    // recibido con pago pendiente puede registrarse sin afectar caja.
    if (_estadoPago == 1 && idCaja == null) {
      _mostrarMensaje('Debes activar una caja para registrar el pago de la entrada');
      return;
    }

    final itemsApi = <Map<String, dynamic>>[];

    for (final item in _items) {
      item.sincronizarDesdeControladores();

      if (item.cantidad <= 0) {
        _mostrarMensaje('La cantidad de ${item.nombre} debe ser mayor a cero');
        return;
      }

      if (item.precioUnitario < 0) {
        _mostrarMensaje('El precio de ${item.nombre} no puede ser negativo');
        return;
      }

      itemsApi.add({
        'id_producto': item.idProducto,
        'nombre': item.nombre,
        'cantidad': item.cantidad,
        'precio_unitario': item.precioUnitario,
      });
    }

    final totalEntrada = _totalEntrada;

    if (totalEntrada <= 0) {
      _mostrarMensaje('El total de la entrada debe ser mayor a cero');
      return;
    }

    setState(() => _guardando = true);

    try {
      final idProveedor = int.tryParse(widget.proveedor['id'].toString()) ?? 0;
      final res = await widget.service.registrarEntradaProveedor(
        idProveedor: idProveedor,
        proveedor: _nombreProveedor,
        idCaja: idCaja ?? 0,
        idEmpleado: idEmpleado,
        esCaja: _esCaja,
        metodo: _metodo,
        totalEntrada: totalEntrada,
        items: itemsApi,
        estadoRecepcion: _estadoRecepcion,
        estadoPago: _estadoPago,
      );

      if (!mounted) return;

      if (res['success'] == true) {
        final total = CurrencyUtils.parse(res['total'] ?? _totalEntrada);
        if (_estadoPago == 1 && _esCaja) {
          _actualizarCajaActivaLocal(total);
        }

        _mostrarMensaje('Entrada registrada correctamente', ok: true);
        Navigator.pop(context, true);
      } else {
        _mostrarMensaje(res['error'] ?? 'No se pudo registrar la entrada');
      }
    } catch (e) {
      if (!mounted) return;
      _mostrarMensaje('Error registrando entrada: $e');
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  void _actualizarCajaActivaLocal(double total) {
    final caja = CajaActiva();

    switch (_metodo) {
      case 'efectivo':
        caja.actualizarSaldos(efectivo: caja.efectivo - total);
        break;
      case 'nequi':
        caja.actualizarSaldos(nequi: caja.nequi - total);
        break;
      case 'daviplata':
        caja.actualizarSaldos(daviplata: caja.daviplata - total);
        break;
    }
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
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: AppResponsive.dialogInset(context),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: AppResponsive.dialogConstraints(
          context,
          maxWidth: 1540,
          maxHeightFactor: 0.96,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 760;
            final medium = constraints.maxWidth < 1120;
            final padding = compact ? 12.0 : 20.0;

            Widget content;
            if (compact) {
              content = DefaultTabController(
                length: 3,
                child: Column(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const TabBar(
                        isScrollable: true,
                        labelColor: Color(0xFF536DFE),
                        unselectedLabelColor: Colors.black54,
                        indicatorColor: Color(0xFF536DFE),
                        tabs: [
                          Tab(icon: Icon(Icons.inventory_2_outlined), text: 'Productos'),
                          Tab(icon: Icon(Icons.receipt_long_rounded), text: 'Resumen'),
                          Tab(icon: Icon(Icons.tune_rounded), text: 'Recepción y pago'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: TabBarView(
                        children: [
                          _buildProductosPanel(),
                          _buildResumenPanel(),
                          _buildConfiguracionPanel(),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            } else if (medium) {
              content = Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 6, child: _buildProductosPanel()),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 5,
                    child: Column(
                      children: [
                        Expanded(flex: 5, child: _buildResumenPanel()),
                        const SizedBox(height: 12),
                        Expanded(flex: 6, child: _buildConfiguracionPanel()),
                      ],
                    ),
                  ),
                ],
              );
            } else {
              content = Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 6, child: _buildProductosPanel()),
                  const SizedBox(width: 14),
                  Expanded(flex: 4, child: _buildResumenPanel()),
                  const SizedBox(width: 14),
                  Expanded(flex: 5, child: _buildConfiguracionPanel()),
                ],
              );
            }

            return Padding(
              padding: EdgeInsets.all(padding),
              child: Column(
                children: [
                  _buildHeader(compact: compact),
                  const SizedBox(height: 14),
                  Expanded(child: content),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader({required bool compact}) {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: const Color(0xFF536DFE).withOpacity(0.12),
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(
            Icons.inventory_2_outlined,
            color: Color(0xFF536DFE),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Entrada a proveedor: $_nombreProveedor',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 3),
              if (!compact)
                const Text(
                  'Selecciona productos, ajusta cantidades y precios; luego define recepción y pago.',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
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

  Widget _buildProductosPanel() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _buscarCtrl,
              onChanged: _buscarProductos,
              decoration: InputDecoration(
                hintText: 'Buscar productos de $_nombreProveedor...',
                prefixIcon: const Icon(Icons.search, size: 21),
                isDense: true,
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 13,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(13),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _cargandoProductos
                ? const Center(child: CircularProgressIndicator())
                : _productos.isEmpty
                    ? _emptyBox(
                        'Este proveedor no tiene productos activos asociados',
                      )
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          final columns = constraints.maxWidth >= 620
                              ? 4
                              : constraints.maxWidth >= 420
                                  ? 3
                                  : 2;

                          return GridView.builder(
                            padding: const EdgeInsets.all(12),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: columns,
                              mainAxisSpacing: 10,
                              crossAxisSpacing: 10,
                              childAspectRatio: columns >= 4 ? 0.92 : 0.86,
                            ),
                            itemCount: _productos.length,
                            itemBuilder: (_, index) =>
                                _buildProductoCard(_productos[index]),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductoCard(Map<String, dynamic> producto) {
    final seleccionado = _items.any(
      (item) => item.idProducto.toString() == producto['id'].toString(),
    );
    final imageUrl = ImageUrlUtils.resolve(producto['url_imagen']);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _agregarProducto(producto),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 170),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: seleccionado
                  ? const Color(0xFF536DFE)
                  : Colors.grey.shade200,
              width: seleccionado ? 1.7 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.035),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(14),
                      ),
                      child: imageUrl.isEmpty
                          ? Container(
                              color: Colors.grey.shade100,
                              child: const Icon(
                                Icons.inventory_2_outlined,
                                color: Colors.grey,
                                size: 32,
                              ),
                            )
                          : CachedNetworkImage(
                              imageUrl: imageUrl,
                              fit: BoxFit.cover,
                              placeholder: (_, __) => Container(
                                color: Colors.grey.shade200,
                              ),
                              errorWidget: (_, __, ___) => Container(
                                color: Colors.grey.shade100,
                                child: const Icon(
                                  Icons.inventory_2_outlined,
                                  color: Colors.grey,
                                  size: 30,
                                ),
                              ),
                            ),
                    ),
                    if (seleccionado)
                      Positioned(
                        top: 7,
                        right: 7,
                        child: Container(
                          width: 25,
                          height: 25,
                          decoration: const BoxDecoration(
                            color: Color(0xFF536DFE),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            size: 17,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(9, 8, 9, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      producto['nombre'].toString(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Compra ${CurrencyUtils.formatCop(producto['precio_compra'])}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.green,
                        fontWeight: FontWeight.w700,
                        fontSize: 11.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Stock: ${_formatCantidad(producto['stock'])}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResumenPanel() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(18),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.receipt_long_outlined,
                  color: Color(0xFFdd0330),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Resumen de entrada',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFdd0330).withOpacity(0.10),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_items.length} productos',
                    style: const TextStyle(
                      color: Color(0xFFdd0330),
                      fontWeight: FontWeight.bold,
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _items.isEmpty
                ? _emptyBox('Agrega productos desde el panel izquierdo')
                : ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: _items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 9),
                    itemBuilder: (_, index) =>
                        _buildItemEntrada(_items[index]),
                  ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const Text(
                  'Calculado',
                  style: TextStyle(
                    color: Colors.black54,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Text(
                  CurrencyUtils.formatCop(_totalCalculadoItems),
                  style: const TextStyle(
                    color: Color(0xFFdd0330),
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConfiguracionPanel() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F4F3),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(18),
              ),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.tune_rounded,
                  color: Color(0xFF351116),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Recepción, pago y total',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF7F4F3),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFEDE3E3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.rule_folder_outlined,
                              size: 20,
                              color: Color(0xFF351116),
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Estado inicial de la entrada',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<int>(
                                value: _estadoRecepcion,
                                isExpanded: true,
                                decoration: InputDecoration(
                                  labelText: 'Recepción',
                                  isDense: true,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 1,
                                    child: Text('Recibido'),
                                  ),
                                  DropdownMenuItem(
                                    value: 2,
                                    child: Text('Pendiente'),
                                  ),
                                ],
                                onChanged: _guardando
                                    ? null
                                    : (value) => setState(
                                          () =>
                                              _estadoRecepcion = value ?? 1,
                                        ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: DropdownButtonFormField<int>(
                                value: _estadoPago,
                                isExpanded: true,
                                decoration: InputDecoration(
                                  labelText: 'Pago',
                                  isDense: true,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 1,
                                    child: Text('Pagado'),
                                  ),
                                  DropdownMenuItem(
                                    value: 2,
                                    child: Text('Pendiente'),
                                  ),
                                ],
                                onChanged: _guardando
                                    ? null
                                    : (value) => setState(
                                          () => _estadoPago = value ?? 1,
                                        ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(
                              _estadoRecepcion == 1
                                  ? Icons.inventory_rounded
                                  : Icons.schedule_rounded,
                              size: 16,
                              color: _estadoRecepcion == 1
                                  ? Colors.green.shade700
                                  : Colors.orange.shade800,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                _estadoRecepcion == 1
                                    ? 'El inventario aumentará al guardar.'
                                    : 'El inventario aumentará cuando confirmes la recepción.',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: _estadoRecepcion == 1
                                      ? Colors.green.shade700
                                      : Colors.orange.shade800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_estadoPago == 1) ...[
                    SwitchListTile.adaptive(
                      value: _esCaja,
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      activeColor: const Color(0xFFdd0330),
                      title: const Text(
                        'El gasto sale de caja diaria',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        _esCaja
                            ? 'Se descontará del saldo del método elegido.'
                            : 'Quedará asociado a la caja, pero no descontará saldo físico.',
                      ),
                      onChanged: _guardando
                          ? null
                          : (value) => setState(() => _esCaja = value),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: _metodo,
                      decoration: InputDecoration(
                        labelText: 'Método del gasto',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'efectivo',
                          child: Text('Efectivo'),
                        ),
                        DropdownMenuItem(
                          value: 'nequi',
                          child: Text('Nequi'),
                        ),
                        DropdownMenuItem(
                          value: 'daviplata',
                          child: Text('Daviplata'),
                        ),
                      ],
                      onChanged: _guardando
                          ? null
                          : (value) => setState(() => _metodo = value!),
                    ),
                  ] else ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.deepPurple.withOpacity(0.07),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.deepPurple.withOpacity(0.18),
                        ),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            color: Colors.deepPurple,
                          ),
                          SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              'El pago queda pendiente: no se genera gasto ni se descuenta dinero de caja.',
                              style: TextStyle(
                                color: Colors.deepPurple,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFdd0330).withOpacity(0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFdd0330).withOpacity(0.18),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Total entrada',
                                style: TextStyle(
                                  color: Color(0xFFdd0330),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            if (_totalEditadoManual)
                              TextButton.icon(
                                style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xFFdd0330),
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                ),
                                onPressed:
                                    _guardando ? null : _usarTotalCalculado,
                                icon: const Icon(
                                  Icons.refresh_rounded,
                                  size: 16,
                                ),
                                label: const Text('Usar calculado'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _totalEntradaCtrl,
                          enabled: !_guardando,
                          textAlign: TextAlign.right,
                          keyboardType: TextInputType.number,
                          inputFormatters: const [
                            ColombianCurrencyInputFormatter(),
                          ],
                          style: const TextStyle(
                            color: Color(0xFFdd0330),
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            filled: true,
                            fillColor: Colors.white,
                            hintText: '\$ 0',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                          ),
                          onChanged: (_) => _marcarTotalManual(),
                        ),
                        if (_totalEditadoManual) ...[
                          const SizedBox(height: 7),
                          Text(
                            'Calculado por productos: ${CurrencyUtils.formatCop(_totalCalculadoItems)}'
                            '  •  Diferencia: ${CurrencyUtils.formatCop(_diferenciaTotalManual)}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.black54,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed:
                        _guardando ? null : () => Navigator.pop(context, false),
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
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _guardando ? null : _guardarEntrada,
                    icon: _guardando
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(
                      _guardando ? 'Guardando...' : 'Guardar entrada',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemEntrada(_EntradaItem item) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.nombre,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                tooltip: 'Eliminar producto',
                visualDensity: VisualDensity.compact,
                onPressed: () => _eliminarItem(item),
                icon: const Icon(Icons.delete_outline, color: Colors.red),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: item.cantidadCtrl,
                  keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]')),
                  ],
                  decoration: InputDecoration(
                    labelText: 'Cantidad',
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onChanged: (_) => setState(() {
                    item.sincronizarDesdeControladores();
                    _sincronizarTotalDesdeItems();
                  }),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: item.precioCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [ColombianCurrencyInputFormatter()],
                  decoration: InputDecoration(
                    labelText: 'Precio compra',
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onChanged: (_) => setState(() {
                    item.sincronizarDesdeControladores();
                    _sincronizarTotalDesdeItems();
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                'Stock actual: ${_formatCantidad(item.stockActual)}',
                style: const TextStyle(color: Colors.black54, fontSize: 12),
              ),
              const Spacer(),
              Text(
                CurrencyUtils.formatCop(item.total),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFdd0330),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _emptyBox(String text) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.black54),
        ),
      ),
    );
  }

  static String _formatCantidad(dynamic value) {
    final n = _parseCantidad(value);
    if (n == n.roundToDouble()) return n.round().toString();
    return n.toStringAsFixed(3).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }

  static String _formatCantidadInput(double value) {
    if (value == value.roundToDouble()) return value.round().toString();
    return value.toStringAsFixed(3).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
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
}

class _EntradaItem {
  _EntradaItem({
    required this.idProducto,
    required this.nombre,
    required this.stockActual,
    required this.cantidad,
    required this.precioUnitario,
  })  : cantidadCtrl = TextEditingController(
    text: _EntradaProveedorDialogState._formatCantidadInput(cantidad),
  ),
        precioCtrl = TextEditingController(
          text: CurrencyUtils.formatControllerValue(precioUnitario),
        );

  factory _EntradaItem.fromProducto(Map<String, dynamic> producto) {
    return _EntradaItem(
      idProducto: int.tryParse(producto['id'].toString()) ?? 0,
      nombre: producto['nombre'].toString(),
      stockActual: _EntradaProveedorDialogState._parseCantidad(producto['stock']),
      cantidad: 1,
      precioUnitario: CurrencyUtils.parse(producto['precio_compra']),
    );
  }

  final int idProducto;
  final String nombre;
  final double stockActual;
  double cantidad;
  double precioUnitario;
  final TextEditingController cantidadCtrl;
  final TextEditingController precioCtrl;

  double get total => cantidad * precioUnitario;

  void sincronizarDesdeControladores() {
    cantidad = _EntradaProveedorDialogState._parseCantidad(cantidadCtrl.text);
    precioUnitario = CurrencyUtils.parse(precioCtrl.text);
  }

  void dispose() {
    cantidadCtrl.dispose();
    precioCtrl.dispose();
  }
}

// ───────────────── CELLS ─────────────────
class _HeaderCell extends StatelessWidget {
  final String text;
  const _HeaderCell(this.text);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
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
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Text(text, style: TextStyle(color: color)),
      ),
    );
  }
}