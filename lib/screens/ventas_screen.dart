import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:restaurante_flor_de_liz_pos/services/productos_service.dart';
import 'package:restaurante_flor_de_liz_pos/services/categorias_service.dart';
import 'package:restaurante_flor_de_liz_pos/services/clientes_service.dart';
import 'package:restaurante_flor_de_liz_pos/services/ventas_service.dart';
import 'package:restaurante_flor_de_liz_pos/core/caja_activa.dart';
import 'package:restaurante_flor_de_liz_pos/core/responsive.dart';
import 'package:restaurante_flor_de_liz_pos/core/esc_pos_service.dart';
import 'package:restaurante_flor_de_liz_pos/core/usuario_activo.dart';
import 'package:restaurante_flor_de_liz_pos/widgets/productos_grid_widget.dart';
import 'package:restaurante_flor_de_liz_pos/utils/currency_utils.dart';
import 'package:restaurante_flor_de_liz_pos/utils/image_url_utils.dart';

class VentasScreen extends StatefulWidget {
  final int idUsuario;

  const VentasScreen({
    super.key,
    required this.idUsuario
  });

  @override
  State<VentasScreen> createState() => _VentasScreenState();
}

class _VentasScreenState extends State<VentasScreen> {
  final _productosService = ProductosService();
  final _categoriasService = CategoriasService();

  final List<Map<String, dynamic>> _productos = [];
  final List<Map<String, dynamic>> _categorias = [];
  final List<Map<String, dynamic>> carrito = [];

  String _categoriaSeleccionada = '';
  double descuento = 0;

  bool get hayCajaActiva => CajaActiva().caja != null;

  @override
  void initState() {
    super.initState();
    _cargarCategorias();
    _cargarProductos();
  }

  Future<void> _cargarCategorias() async {
    final res = await _categoriasService.obtenerCategorias();
    if (res['success'] == true) {
      setState(() {
        _categorias
          ..clear()
          ..addAll(List<Map<String, dynamic>>.from(res['data']));
      });
    }
  }

  Future<void> _cargarProductos() async {
    final res = await _productosService.obtenerProductos(
      categoriaId: _categoriaSeleccionada,
    );
    if (res['success'] == true) {
      setState(() {
        _productos
          ..clear()
          ..addAll(List<Map<String, dynamic>>.from(res['data']));
      });
    }
  }

  void _incrementarProducto(Map<String, dynamic> p) {
    setState(() {
      p['cantidad']++;
    });
  }

  void _decrementarProducto(Map<String, dynamic> p) {
    setState(() {
      if (p['cantidad'] > 1) {
        p['cantidad']--;
      } else {
        carrito.remove(p);
      }
    });
  }

  void _eliminarProducto(Map<String, dynamic> p) {
    setState(() {
      carrito.remove(p);
    });
  }

  String _firmaItem(Map<String, dynamic> p) {
    final tipo = p['tipo_item']?.toString() ?? 'presentacion';
    final id = tipo == 'platillo'
        ? (p['id_platillo'] ?? p['id'])
        : (p['id_presentacion'] ?? p['id']);
    final opciones = List<Map<String, dynamic>>.from(p['opciones'] ?? []);
    final firmaOpciones = opciones
        .map((o) => '${o['id_grupo']}-${o['id_opcion']}-${o['id_presentacion']}')
        .join('|');
    return '$tipo:$id:$firmaOpciones';
  }

  void _agregarProducto(Map<String, dynamic> p) {
    final item = Map<String, dynamic>.from(p);
    final tipo = item['tipo_item']?.toString() ?? 'presentacion';
    final firma = _firmaItem(item);
    final i = carrito.indexWhere((e) => e['firma'] == firma);

    final precio = CurrencyUtils.parse(item['precio']);

    setState(() {
      if (i == -1) {
        carrito.add({
          'firma': firma,
          'tipo_item': tipo,
          'id': tipo == 'platillo'
              ? (item['id_platillo'] ?? item['id'])
              : (item['id_presentacion'] ?? item['id']),
          'id_producto': tipo == 'presentacion'
              ? (item['id_producto'] ?? item['id_producto_base'])
              : null,
          'id_presentacion': tipo == 'presentacion'
              ? (item['id_presentacion'] ?? item['id'])
              : null,
          'id_platillo': tipo == 'platillo'
              ? (item['id_platillo'] ?? item['id'])
              : null,
          'opciones': List<Map<String, dynamic>>.from(item['opciones'] ?? []),
          'nombre': item['nombre'],
          'precio': precio,
          'cantidad': 1,
        });
      } else {
        carrito[i]['cantidad']++;
      }
    });
  }

  Future<void> _abrirDialogoPan() async {
    final respuesta = await _productosService.obtenerPresentacionesProducto(1);
    final presentaciones = List<Map<String, dynamic>>.from(
      respuesta['data'] ?? const [],
    ).where((p) {
      final estado = int.tryParse((p['estado'] ?? 0).toString()) ?? 0;
      final visiblePos = int.tryParse((p['visible_pos'] ?? 0).toString()) ?? 0;
      final productoEstado = int.tryParse(
            (p['producto_estado'] ?? 1).toString(),
          ) ??
          1;
      return estado == 1 && visiblePos == 1 && productoEstado == 1;
    }).toList();

    if (!mounted) return;

    if (respuesta['success'] != true || presentaciones.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'El producto Pan no tiene una presentación activa y visible en el POS.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final indiceDefault = presentaciones.indexWhere(
      (p) => (int.tryParse((p['es_default'] ?? 0).toString()) ?? 0) == 1,
    );
    final presentacion = Map<String, dynamic>.from(
      presentaciones[indiceDefault >= 0 ? indiceDefault : 0],
    );

    presentacion['tipo_item'] = 'presentacion';
    presentacion['id_presentacion'] = presentacion['id'];
    presentacion['id_producto'] = presentacion['id_producto_base'];
    presentacion['stock'] = presentacion['stock_base'] ?? 0;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DialogoPan(
        producto: presentacion,
        onConfirmar: _agregarPanAlCarrito,
      ),
    );
  }

  void _agregarPanAlCarrito({
    required int cantidad,
    required double valorTotal,
    required Map<String, dynamic> producto,
  }) {
    final precioUnitario = CurrencyUtils.parse(producto['precio']);
    final totalReal = precioUnitario * cantidad;
    final descuentoGenerado = totalReal - valorTotal;

    setState(() {
      final idPresentacion =
          producto['id_presentacion'] ?? producto['id'];
      final idProducto =
          producto['id_producto'] ?? producto['id_producto_base'];

      carrito.add({
        'firma': 'presentacion:$idPresentacion:pan',
        'tipo_item': 'presentacion',
        'id': idPresentacion,
        'id_producto': idProducto,
        'id_presentacion': idPresentacion,
        'nombre': producto['nombre'],
        'precio': precioUnitario,
        'cantidad': cantidad,
        'es_pan': true,
      });

      if (descuentoGenerado > 0) {
        descuento += descuentoGenerado;
      }
    });
  }


  double get subtotal =>
      carrito.fold(0, (s, p) => s + p['precio'] * p['cantidad']);

  double get total => subtotal - descuento;

  // ───────────────── LAYOUT ─────────────────

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final shortWindow = constraints.maxHeight < 660;
        final horizontal = constraints.maxWidth >= 900 ||
            (shortWindow && constraints.maxWidth >= 560);
        final summaryWidth = AppResponsive.clampDouble(
          constraints.maxWidth * (shortWindow ? 0.38 : 0.32),
          shortWindow ? 260 : 320,
          420,
        );

        if (horizontal) {
          return Row(
            children: [
              _buildResumen(
                width: summaryWidth,
                compact: summaryWidth < 320,
              ),
              Container(width: 1, color: Colors.grey.shade300),
              Expanded(child: _buildProductos()),
            ],
          );
        }

        final summaryHeight = AppResponsive.clampDouble(
          constraints.maxHeight * 0.45,
          260,
          410,
        );
        return Column(
          children: [
            SizedBox(
              height: summaryHeight,
              child: _buildResumen(width: double.infinity, compact: true),
            ),
            Container(height: 1, color: Colors.grey.shade300),
            Expanded(child: _buildProductos()),
          ],
        );
      },
    );
  }

  // ───────────────── RESUMEN ─────────────────

  Widget _buildResumen({double? width, bool compact = false}) {
    return Container(
      width: width ?? 420,
      padding: EdgeInsets.all(compact ? 12 : 20),
      color: Colors.white,
      child: Column(
        children: [
          Row(
            children: [
              //_actionButton(
                //Icons.bakery_dining,
                //'Pan',
                //outlined: false,
                //onTap: _abrirDialogoPan,
              //),
              const SizedBox(width: 10),
              _actionButton(
                Icons.percent,
                'Descuento',
                outlined: true,
                onTap: _aplicarDescuentoManual,
              ),
            ],
          ),
          SizedBox(height: compact ? 8 : 20),
          const Text(
            'Resumen de venta',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const Divider(height: 30),
          Expanded(
            child: carrito.isEmpty
                ? const Center(child: Text('No hay productos'))
                : ListView.separated(
              physics: const BouncingScrollPhysics(),
              itemCount: carrito.length,
              separatorBuilder: (_, __) => const Divider(height: 10),
              itemBuilder: (_, i) {
                final p = carrito[i];

                return Dismissible(
                  key: ValueKey(p['firma'] ?? p['id']),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    decoration: BoxDecoration(
                      color: Colors.red.shade400,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.delete,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  onDismissed: (_) {
                    setState(() {
                      carrito.removeAt(i);
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    p['nombre'],
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                  if ((p['opciones'] is List) &&
                                      (p['opciones'] as List).isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 3),
                                      child: Text(
                                        (p['opciones'] as List)
                                            .map((o) =>
                                                "${o['nombre_grupo']}: ${o['nombre_opcion']}")
                                            .join(" • "),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.black54,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              CurrencyUtils.formatCop(
                                p['precio'] * p['cantidad'],
                              ),
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(
                                Icons.close,
                                size: 18,
                                color: Colors.red,
                              ),
                              onPressed: () {
                                setState(() => carrito.removeAt(i));
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            _btnCantidad(
                              icon: Icons.remove,
                              onTap: () {
                                setState(() {
                                  if (p['cantidad'] > 1) p['cantidad']--;
                                });
                              },
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 9),
                              child: Text(
                                '${p['cantidad']}',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                            _btnCantidad(
                              icon: Icons.add,
                              onTap: () => setState(() => p['cantidad']++),
                            ),
                            const Spacer(),
                            Text(
                              CurrencyUtils.formatCop(p['precio']),
                              style: const TextStyle(
                                color: Colors.black54,
                                fontSize: 12,
                              ),
                            ),
                            const Text(
                              ' c/u',
                              style: TextStyle(color: Colors.black45, fontSize: 11),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const Divider(height: 30),
          _rowTotal('Subtotal', subtotal),
          if (descuento > 0) _rowTotal('Descuento', -descuento),
          const Divider(),
          _rowTotal('Total', total, bold: true),
          const SizedBox(height: 20),
          if (!hayCajaActiva) ...[
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 18),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'No hay una caja activa',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.orange,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.black,
                    side: const BorderSide(color: Colors.black),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () {
                    setState(() {
                      carrito.clear();
                      descuento = 0;
                    });
                  },
                  child: const Text('Cancelar'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFc0733d),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: (total <= 0 || !hayCajaActiva)
                      ? null
                      : () async {
                    final result = await showDialog<Map<String, dynamic>>(
                      context: context,
                      barrierDismissible: false,
                      builder: (_) => ConfirmarVentaDialog(
                        subtotal: subtotal,
                        descuento: descuento,
                        total: total,
                        items: List<Map<String, dynamic>>.from(carrito),
                      ),
                    );

                    if (result == null) return;

                    final cliente =
                    Map<String, dynamic>.from(result['cliente']);

                    final String metodoPago =
                        result['metodo_pago']?.toString() ?? 'efectivo';
                    final pagos = List<Map<String, dynamic>>.from(
                      result['pagos'] ?? const <Map<String, dynamic>>[],
                    );

                    final double propina =
                        CurrencyUtils.parse(result['propina_valor']);

                    final double totalFinal =
                        CurrencyUtils.parse(result['total_con_propina']) > 0
                            ? CurrencyUtils.parse(result['total_con_propina'])
                            : total;

                    final double pagaCon =
                        CurrencyUtils.parse(result['paga_con'] ?? totalFinal);

                    final double cambioCalculado = CurrencyUtils.parse(
                      result['cambio_total'] ??
                          (metodoPago == 'efectivo'
                              ? (pagaCon - totalFinal)
                              : 0),
                    );

                    // 📅 FECHA Y HORA DE LA FACTURA (SE CONGELA AQUÍ)
                    final DateTime fechaHoraFactura = DateTime.now();

                    final response = await VentasService().registrarVenta(
                      cliente: cliente,
                      carrito: carrito,
                      subtotal: subtotal,
                      descuento: descuento,
                      propina: propina,
                      total: totalFinal,
                      metodoPago: metodoPago,
                      pagaCon: pagaCon,
                      pagos: pagos,
                      idCaja: CajaActiva().idCaja!,
                      idEmpleado: UsuarioActivo().id!,
                    );

                    if (response == null || response['success'] != true) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                              response?['error'] ??
                                  '❌ Error al registrar la venta'),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }

                    // ───── NUMERO DE FACTURA SEGURO ─────
                    int numeroFactura = 0;

                    if (response['venta'] != null &&
                        response['venta'] is Map &&
                        response['venta']['id'] != null) {
                      numeroFactura = response['venta']['id'];
                    } else if (response['id_venta'] != null) {
                      numeroFactura = response['id_venta'];
                    }

                    // 👤 NOMBRE DEL USUARIO QUE ATIENDE
                    // 👉 Ajusta según cómo manejes usuarios
                    final String usuarioAtiende =
                        response['usuario']?['nombre'] ??
                            'Usuario ${UsuarioActivo().id!}';

                    if (response['caja'] != null) {
                      CajaActiva().actualizarDesdeBackend(
                        Map<String, dynamic>.from(response['caja']),
                      );
                    }

                    await showDialog(
                      context: context,
                      barrierDismissible: false,
                      builder: (_) => DialogoVentaFinal(
                        numeroFactura: numeroFactura,
                        cliente:
                        '${cliente['nombre']} ${cliente['apellido']}',
                        identificacion:
                        cliente['identificacion'] ?? 'N/A',
                        usuario: UsuarioActivo().nombre!,          // 👤 NUEVO
                        fechaHora: fechaHoraFactura,      // 📅 NUEVO
                        subtotal: subtotal,
                        descuento: descuento,
                        propina: propina,
                        total: totalFinal,
                        cambio: cambioCalculado,
                        pagos: pagos,
                        items:
                        List<Map<String, dynamic>>.from(carrito),
                      ),
                    );

                    setState(() {
                      carrito.clear();
                      descuento = 0;
                    });
                  },
                  child: const Text(
                    'Cobrar',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _btnCantidad({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: onTap,
      child: Container(
        width: 26,
        height: 26,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade400),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(
          icon,
          size: 16,
          color: Colors.black87,
        ),
      ),
    );
  }


  Widget _rowTotal(String t, double v, {bool bold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(t,
            style:
            TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.w400)),
        Text(CurrencyUtils.formatCop(v),
            style:
            TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.w400)),
      ],
    );
  }

  Widget _actionButton(IconData icon, String label,
      {bool outlined = false, required VoidCallback onTap}) {
    return Expanded(
      child: outlined
          ? OutlinedButton.icon(
        icon: Icon(icon, size: 20),
        label: Text(label),
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.black,
          side: const BorderSide(color: Colors.black),
          padding: const EdgeInsets.symmetric(vertical: 12),
        ),
      )
          : ElevatedButton.icon(
        icon: Icon(icon, size: 20),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFc0733d),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 12),
        ),
        onPressed: onTap,
      ),
    );
  }

  // ───────────────── PRODUCTOS ─────────────────

  Widget _buildProductos() {
    return ProductosGridWidget(
      onProductoSeleccionado: _agregarProducto,
      hintBuscar: 'Buscar presentación o platillo...',
    );
  }

  Widget _productoCard(Map<String, dynamic> p) {
    final imageUrl = ImageUrlUtils.resolve(p['url_imagen']);
    return InkWell(
      onTap: () => _agregarProducto(p),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Column(
          children: [
            Expanded(
              child: imageUrl.isNotEmpty
                  ? Image.network(
                imageUrl,
                fit: BoxFit.cover,
              )
                  : const Icon(Icons.image_not_supported, size: 40),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                p['nombre'],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ───────────────── CATEGORÍAS ─────────────────

  Widget _buildCategorias() {
    return Container(
      height: 90,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Colors.grey.shade300),
        ),
      ),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _categorias.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final c = _categorias[i];
          final selected = _categoriaSeleccionada == c['id'].toString();

          return InkWell(
            borderRadius: BorderRadius.circular(30),
            onTap: () {
              setState(() {
                _categoriaSeleccionada =
                selected ? '' : c['id'].toString();
              });
              _cargarProductos();
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
              decoration: BoxDecoration(
                color: selected
                    ? const Color(0xFFc0733d)
                    : Colors.white,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: selected
                      ? const Color(0xFFc0733d)
                      : Colors.grey.shade300,
                ),
                boxShadow: selected
                    ? [
                  BoxShadow(
                    color:
                    const Color(0xFFc0733d).withOpacity(0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
                    : [],
              ),
              child: Center(
                child: Text(
                  c['nombre'],
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : Colors.black87,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }


  // ───────────────── DESCUENTO ─────────────────

  void _aplicarDescuentoManual() {
    final c = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Aplicar descuento'),
        content: TextField(
          controller: c,
          keyboardType: TextInputType.number,
          inputFormatters: const [ColombianCurrencyInputFormatter()],
          decoration: const InputDecoration(hintText: '\$ 0'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () {
              final valor = CurrencyUtils.parse(c.text);
              final valorAplicado = valor <= 0 ? subtotal : valor;
              setState(() {
                descuento = subtotal - valorAplicado;
                if (descuento < 0) descuento = 0;
              });
              Navigator.pop(context);
            },
            child: const Text('Aplicar'),
          ),
        ],
      ),
    );
  }
}

class _DialogoPan extends StatefulWidget {
  final Map<String, dynamic> producto;
  final void Function({
  required int cantidad,
  required double valorTotal,
  required Map<String, dynamic> producto,
  }) onConfirmar;

  const _DialogoPan({
    required this.producto,
    required this.onConfirmar,
  });

  @override
  State<_DialogoPan> createState() => _DialogoPanState();
}

class _DialogoPanState extends State<_DialogoPan> {
  final TextEditingController _valorCtrl = TextEditingController();
  String _valorDigits = '';

  double precio = 0;
  double stock = 0;
  int cantidad = 0;
  double valor = 0;

  @override
  void initState() {
    super.initState();
    precio = CurrencyUtils.parse(widget.producto['precio']);
    stock = double.tryParse(widget.producto['stock'].toString()) ?? 0;
    _valorCtrl.text = '';
  }

  void _recalcularCantidad() {
    setState(() {
      cantidad = precio > 0 ? (valor / precio).floor() : 0;
    });
  }

  void _actualizarValorDesdeDigits() {
    valor = CurrencyUtils.parse(_valorDigits);
    _valorCtrl.text = _valorDigits.isEmpty
        ? ''
        : CurrencyUtils.formatControllerValue(valor);
    _recalcularCantidad();
  }

  void _agregarNumero(String n) {
    setState(() {
      _valorDigits += n;
      _actualizarValorDesdeDigits();
    });
  }

  void _borrarNumero() {
    setState(() {
      if (_valorDigits.isNotEmpty) {
        _valorDigits = _valorDigits.substring(0, _valorDigits.length - 1);
        _actualizarValorDesdeDigits();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final sinStock = cantidad > stock;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      insetPadding: AppResponsive.dialogInset(context),
      child: ConstrainedBox(
        constraints: AppResponsive.dialogConstraints(context, maxWidth: 620),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 520;
            if (compact) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildPanInfo(sinStock, compact: true),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(height: 1),
                    ),
                    _buildPanKeyboard(),
                  ],
                ),
              );
            }

            return SizedBox(
              height: 420,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Expanded(flex: 3, child: _buildPanInfo(sinStock)),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 14),
                      child: VerticalDivider(thickness: 1),
                    ),
                    Expanded(flex: 2, child: _buildPanKeyboard()),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildPanInfo(bool sinStock, {bool compact = false}) {
    final buttons = Row(
      children: [
        Expanded(
          child: TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFc0733d),
              foregroundColor: Colors.white,
            ),
            onPressed: (cantidad <= 0 || sinStock)
                ? null
                : () {
                    widget.onConfirmar(
                      cantidad: cantidad,
                      valorTotal: valor,
                      producto: widget.producto,
                    );
                    Navigator.pop(context);
                  },
            child: const Text('Aceptar'),
          ),
        ),
      ],
    );

    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
      children: [
        const Icon(
          Icons.bakery_dining,
          size: 46,
          color: Color(0xFFc0733d),
        ),
        const SizedBox(height: 8),
        Text(
          widget.producto['nombre']?.toString() ?? 'Pan',
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _valorCtrl,
          readOnly: true,
          textAlign: TextAlign.center,
          decoration: const InputDecoration(
            labelText: 'Valor a gastar',
            hintText: '\$ 0',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Cantidad de panes',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              icon: const Icon(Icons.remove_circle_outline),
              iconSize: 30,
              onPressed: cantidad > 0 ? () => setState(() => cantidad--) : null,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text(
                '$cantidad',
                style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.add_circle_outline),
              iconSize: 30,
              onPressed: () => setState(() => cantidad++),
            ),
          ],
        ),
        if (sinStock)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Stock insuficiente ($stock disponibles)',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
        if (compact) const SizedBox(height: 14) else const Spacer(),
        buttons,
      ],
    );
  }

  Widget _buildPanKeyboard() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var fila in [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
          ['0', '⌫'],
        ])
          Row(
            children: fila.map((n) {
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(5),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFc0733d),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: n == '⌫' ? _borrarNumero : () => _agregarNumero(n),
                    child: Text(
                      n,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
      ],
    );
  }

}

class ConfirmarVentaDialog extends StatefulWidget {
  final double subtotal;
  final double descuento;
  final double total;
  final List<Map<String, dynamic>> items;

  const ConfirmarVentaDialog({
    super.key,
    required this.subtotal,
    required this.descuento,
    required this.total,
    required this.items,
  });

  @override
  State<ConfirmarVentaDialog> createState() => _ConfirmarVentaDialogState();
}

class _ConfirmarVentaDialogState extends State<ConfirmarVentaDialog> {
  static const Color _brand = Color(0xFFc0733d);
  static const Color _surface = Color(0xFFF8F6F5);

  final ClientesService _clientesService = ClientesService();
  final TextEditingController _buscarClienteCtrl = TextEditingController();
  final TextEditingController _efectivoCtrl = TextEditingController();
  final TextEditingController _propinaPorcentajeCtrl =
      TextEditingController(text: '0');
  final TextEditingController _propinaValorCtrl = TextEditingController();

  List<Map<String, dynamic>> _clientes = [];
  Map<String, dynamic>? _clienteSeleccionado;
  final List<Map<String, dynamic>> _pagos = [];

  String metodoPago = 'efectivo';
  bool pagoDividido = false;
  bool cargandoClientes = true;
  bool _actualizandoPropina = false;

  double pagaCon = 0;
  double propinaPorcentaje = 0;
  double propinaValor = 0;

  bool get hayCajaActiva => CajaActiva().caja != null;
  double get totalConPropina => widget.total + propinaValor;
  double get cambio => pagaCon - totalConPropina;
  int get _idCliente => int.tryParse(
        (_clienteSeleccionado?['id'] ?? 0).toString(),
      ) ?? 0;
  bool get esConsumidorFinal => _idCliente == 1;
  double get totalPagos => _pagos.fold<double>(
        0,
        (s, p) => s + CurrencyUtils.parse(p['valor']),
      );
  double get restantePago => totalConPropina - totalPagos;
  double get cambioTotal => _pagos.fold<double>(
        0,
        (s, p) => s + CurrencyUtils.parse(p['cambio']),
      );

  bool get puedeConfirmar {
    if (!hayCajaActiva || _clienteSeleccionado == null) return false;

    if (pagoDividido) {
      if (_pagos.isEmpty) return false;
      if ((totalPagos - totalConPropina).abs() > 0.5) return false;
      if (esConsumidorFinal &&
          _pagos.any((p) => p['metodo']?.toString() == 'fiado')) {
        return false;
      }
      return true;
    }

    if (esConsumidorFinal && metodoPago == 'fiado') return false;
    if (metodoPago == 'efectivo') {
      return pagaCon == 0 || pagaCon >= totalConPropina;
    }
    if (metodoPago == 'fiado') return !esConsumidorFinal;
    return true;
  }

  @override
  void initState() {
    super.initState();
    _cargarClientes();
  }

  @override
  void dispose() {
    _buscarClienteCtrl.dispose();
    _efectivoCtrl.dispose();
    _propinaPorcentajeCtrl.dispose();
    _propinaValorCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargarClientes() async {
    final res = await _clientesService.obtenerClientes(
      buscar: '',
      orden: 'id',
      direccion: 'ASC',
      limit: 1000,
    );
    if (res['success'] == true && res['data'] is List) {
      final list = List<Map<String, dynamic>>.from(res['data']);
      if (!mounted) return;
      setState(() {
        _clientes = list;
        if (list.isNotEmpty) {
          _clienteSeleccionado = list.firstWhere(
            (c) => int.tryParse(c['id'].toString()) == 1,
            orElse: () => list.first,
          );
        }
        cargandoClientes = false;
      });
    } else if (mounted) {
      setState(() => cargandoClientes = false);
    }
  }

  Future<void> _filtrarClientes(String value) async {
    final res = await _clientesService.obtenerClientes(
      buscar: value,
      orden: 'id',
      direccion: 'ASC',
      limit: 250,
    );
    if (res['success'] == true && mounted) {
      setState(() {
        _clientes = List<Map<String, dynamic>>.from(res['data']);
      });
    }
  }

  void _seleccionarCliente(Map<String, dynamic> cliente) {
    final nuevoId = int.tryParse(cliente['id'].toString()) ?? 0;
    setState(() {
      _clienteSeleccionado = cliente;
      if (nuevoId == 1) {
        if (metodoPago == 'fiado') metodoPago = 'efectivo';
        _pagos.removeWhere((p) => p['metodo'] == 'fiado');
      }
    });
  }

  void _actualizarDesdePorcentaje(String value) {
    if (_actualizandoPropina) return;
    _actualizandoPropina = true;
    final porcentaje = double.tryParse(value.replaceAll(',', '.')) ?? 0.0;
    final nuevoValor = widget.total * (porcentaje / 100);
    setState(() {
      propinaPorcentaje = porcentaje;
      propinaValor = nuevoValor;
      _propinaValorCtrl.text = CurrencyUtils.formatControllerValue(nuevoValor);
    });
    _actualizandoPropina = false;
  }

  void _actualizarDesdeValor(String value) {
    if (_actualizandoPropina) return;
    _actualizandoPropina = true;
    final valor = CurrencyUtils.parse(value);
    final porcentaje = widget.total > 0 ? (valor / widget.total) * 100 : 0.0;
    setState(() {
      propinaValor = valor;
      propinaPorcentaje = porcentaje;
      _propinaPorcentajeCtrl.text = porcentaje.toStringAsFixed(2);
    });
    _actualizandoPropina = false;
  }

  void _sinPropina() {
    setState(() {
      propinaPorcentaje = 0;
      propinaValor = 0;
      _propinaPorcentajeCtrl.text = '0';
      _propinaValorCtrl.text = CurrencyUtils.formatControllerValue(0);
    });
  }

  Future<void> _agregarPago() async {
    final restante = restantePago;
    if (restante <= 0.5) return;

    final pago = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AgregarPagoDialog(
        totalObjetivo: totalConPropina,
        restante: restante,
        subtotalItems: widget.subtotal,
        items: widget.items,
        pagosExistentes: List<Map<String, dynamic>>.from(_pagos),
        permitirFiado: !esConsumidorFinal,
      ),
    );

    if (pago != null && mounted) {
      setState(() => _pagos.add(pago));
    }
  }

  List<Map<String, dynamic>> _pagosResultado() {
    if (pagoDividido) {
      return List<Map<String, dynamic>>.from(_pagos);
    }

    final recibido = metodoPago == 'efectivo'
        ? (pagaCon > 0 ? pagaCon : totalConPropina)
        : totalConPropina;
    return [
      {
        'metodo': metodoPago,
        'valor': totalConPropina,
        'valor_recibido': recibido,
        'cambio': metodoPago == 'efectivo'
            ? (recibido - totalConPropina).clamp(0, double.infinity)
            : 0.0,
        'referencia': '',
        'asignaciones': <Map<String, dynamic>>[],
      }
    ];
  }

  void _confirmar() {
    final pagos = _pagosResultado();
    final metodos = pagos.map((p) => p['metodo'].toString()).toSet();
    final metodoResumen = metodos.length == 1 ? metodos.first : 'mixto';
    final cambioCalculado = pagos.fold<double>(
      0,
      (s, p) => s + CurrencyUtils.parse(p['cambio']),
    );
    final recibidoEfectivo = pagos
        .where((p) => p['metodo'] == 'efectivo')
        .fold<double>(0, (s, p) => s + CurrencyUtils.parse(p['valor_recibido']));

    Navigator.pop(context, {
      'cliente': _clienteSeleccionado,
      'metodo_pago': metodoResumen,
      'paga_con': recibidoEfectivo > 0 ? recibidoEfectivo : totalConPropina,
      'pagos': pagos,
      'pago_dividido': pagos.length > 1,
      'cambio_total': cambioCalculado,
      'propina_porcentaje': propinaPorcentaje,
      'propina_valor': propinaValor,
      'total_con_propina': totalConPropina,
    });
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final compact = media.size.width < 700 || media.size.height < 620;
    final inset = compact ? 8.0 : 24.0;
    final availableWidth = (media.size.width - (inset * 2))
        .clamp(1.0, double.infinity)
        .toDouble();
    final availableHeight = (media.size.height -
            media.viewInsets.vertical -
            media.viewPadding.vertical -
            (inset * 2))
        .clamp(1.0, double.infinity)
        .toDouble();
    final dialogWidth = availableWidth > 1240 ? 1240.0 : availableWidth;
    final dialogHeight = availableHeight > 860 ? 860.0 : availableHeight;

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: EdgeInsets.all(inset),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: SizedBox(
        width: dialogWidth,
        height: dialogHeight,
        child: Column(
          children: [
            _buildHeader(compact),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 980;
                  if (wide) {
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(flex: 27, child: _buildClientesPanel()),
                          const SizedBox(width: 16),
                          Expanded(flex: 39, child: _buildPagoPanel()),
                          const SizedBox(width: 16),
                          Expanded(flex: 34, child: _buildResumenPanel()),
                        ],
                      ),
                    );
                  }

                  final clientHeight = constraints.maxWidth < 560 ? 245.0 : 280.0;
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: Column(
                      children: [
                        SizedBox(height: clientHeight, child: _buildClientesPanel()),
                        const SizedBox(height: 14),
                        _buildPagoPanel(unbounded: true),
                        const SizedBox(height: 14),
                        _buildResumenPanel(unbounded: true),
                      ],
                    ),
                  );
                },
              ),
            ),
            _buildFooter(compact),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(bool compact) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 16 : 24,
        vertical: compact ? 14 : 18,
      ),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFE8E1DE))),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _brand.withOpacity(0.12),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(Icons.point_of_sale, color: _brand),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Confirmar venta',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
                ),
                Text(
                  'Selecciona cliente, propina y forma de pago.',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.black54),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Cerrar',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
    );
  }

  Widget _panel({required Widget child, bool fillHeight = true}) {
    return Container(
      width: double.infinity,
      height: fillHeight ? double.infinity : null,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: const Color(0xFFE3DAD7)),
      ),
      child: child,
    );
  }

  Widget _buildClientesPanel() {
    return _panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Cliente', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 9),
          TextField(
            controller: _buscarClienteCtrl,
            onChanged: _filtrarClientes,
            decoration: InputDecoration(
              hintText: 'Buscar cliente...',
              prefixIcon: const Icon(Icons.search),
              isDense: true,
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(color: Color(0xFFE2DAD7)),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2DAD7)),
              ),
              child: cargandoClientes
                  ? const Center(child: CircularProgressIndicator())
                  : _clientes.isEmpty
                      ? const Center(child: Text('No se encontraron clientes'))
                      : ListView.builder(
                          itemCount: _clientes.length,
                          itemBuilder: (_, i) {
                            final c = _clientes[i];
                            final selected = _idCliente ==
                                (int.tryParse(c['id'].toString()) ?? 0);
                            final nombre = [c['nombre'], c['apellido']]
                                .where((e) => e != null && e.toString().trim().isNotEmpty)
                                .join(' ');
                            return ListTile(
                              dense: true,
                              selected: selected,
                              selectedTileColor: _brand.withOpacity(0.11),
                              title: Text(
                                nombre,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                (c['identificacion'] ?? '').toString(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: selected
                                  ? const Icon(Icons.check_circle, color: _brand)
                                  : null,
                              onTap: () => _seleccionarCliente(c),
                            );
                          },
                        ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPagoPanel({bool unbounded = false}) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Forma de pago', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        _buildModeSelector(),
        const SizedBox(height: 14),
        if (esConsumidorFinal)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF5E8),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFFD8A0)),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: Colors.orange, size: 19),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Consumidor Final no puede usar Fiado. Los descuentos sí permanecen disponibles.',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        if (pagoDividido) _buildPagosDivididos() else _buildPagoUnico(),
        if (!hayCajaActiva) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF4E5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFFCC80)),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Debe activar una caja para poder cobrar.',
                    style: TextStyle(color: Colors.orange, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );

    return _panel(
      fillHeight: !unbounded,
      child: unbounded
          ? content
          : SingleChildScrollView(
              child: content,
            ),
    );
  }

  Widget _buildModeSelector() {
    Widget option({required bool active, required IconData icon, required String label, required VoidCallback onTap}) {
      return Expanded(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 170),
            padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
            decoration: BoxDecoration(
              color: active ? _brand : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: active ? _brand : const Color(0xFFDED5D2)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: active ? Colors.white : Colors.black54),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: active ? Colors.white : Colors.black87,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        option(
          active: !pagoDividido,
          icon: Icons.credit_card,
          label: 'Pago único',
          onTap: () => setState(() => pagoDividido = false),
        ),
        const SizedBox(width: 9),
        option(
          active: pagoDividido,
          icon: Icons.call_split_rounded,
          label: 'Dividir cuenta',
          onTap: () => setState(() => pagoDividido = true),
        ),
      ],
    );
  }

  Widget _buildPagoUnico() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildMetodosPago(),
        const SizedBox(height: 14),
        if (metodoPago == 'efectivo') _buildPanelEfectivo(),
        if (metodoPago != 'efectivo') _metodoInfoCard(metodoPago),
      ],
    );
  }

  Widget _buildMetodosPago() {
    final methods = <Map<String, dynamic>>[
      {'value': 'efectivo', 'label': 'Efectivo', 'icon': Icons.payments},
      {'value': 'nequi', 'label': 'Nequi', 'icon': Icons.phone_android},
      {
        'value': 'daviplata',
        'label': 'Daviplata',
        'icon': Icons.account_balance_wallet,
      },
      if (!esConsumidorFinal)
        {'value': 'fiado', 'label': 'Fiado', 'icon': Icons.schedule},
    ];

    return Wrap(
      spacing: 9,
      runSpacing: 9,
      children: methods
          .map(
            (m) => _metodoPagoCard(
              m['value'] as String,
              m['label'] as String,
              m['icon'] as IconData,
            ),
          )
          .toList(),
    );
  }

  Widget _metodoPagoCard(String value, String label, IconData icon) {
    final selected = metodoPago == value;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: () => setState(() => metodoPago = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 96,
          height: 72,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? _brand : Colors.white,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: selected ? _brand : const Color(0xFFDED5D2),
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: _brand.withOpacity(0.22),
                      blurRadius: 9,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : const [],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 22, color: selected ? Colors.white : Colors.black87),
              const SizedBox(height: 5),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.w700,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metodoInfoCard(String metodo) {
    final data = {
      'nequi': [Icons.phone_android, 'Pago por Nequi'],
      'daviplata': [Icons.account_balance_wallet, 'Pago por Daviplata'],
      'fiado': [Icons.schedule, 'Venta fiada'],
    }[metodo]!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFDED5D2)),
      ),
      child: Row(
        children: [
          Icon(data[0] as IconData, color: _brand),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              data[1] as String,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPanelEfectivo() {
    final digitoValor = _efectivoCtrl.text.trim().isNotEmpty;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFDED5D2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Paga con', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          TextField(
            controller: _efectivoCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: const [ColombianCurrencyInputFormatter()],
            decoration: InputDecoration(
              hintText: '\$ 0',
              isDense: true,
              filled: true,
              fillColor: Colors.grey.shade50,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onChanged: (value) => setState(() => pagaCon = CurrencyUtils.parse(value)),
          ),
          const SizedBox(height: 9),
          Text(
            !digitoValor
                ? 'Total: ${CurrencyUtils.formatCop(totalConPropina)}'
                : cambio >= 0
                    ? 'Cambio: ${CurrencyUtils.formatCop(cambio)}'
                    : 'Faltan: ${CurrencyUtils.formatCop(cambio.abs())}',
            style: TextStyle(
              color: !digitoValor
                  ? _brand
                  : cambio >= 0
                      ? Colors.green
                      : Colors.red,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPagosDivididos() {
    final diferencia = restantePago;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFDED5D2)),
          ),
          child: Row(
            children: [
              Expanded(child: _metric('Pagado', totalPagos, Colors.green)),
              Container(width: 1, height: 42, color: const Color(0xFFE4DDDA)),
              Expanded(
                child: _metric(
                  diferencia >= 0 ? 'Restante' : 'Exceso',
                  diferencia.abs(),
                  diferencia.abs() <= 0.5
                      ? Colors.green
                      : diferencia >= 0
                          ? _brand
                          : Colors.red,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (_pagos.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFDED5D2)),
            ),
            child: const Column(
              children: [
                Icon(Icons.groups_2_outlined, size: 34, color: Colors.black38),
                SizedBox(height: 8),
                Text(
                  'Agrega tantos pagos como necesites, por valor o seleccionando productos.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54),
                ),
              ],
            ),
          )
        else
          ..._pagos.asMap().entries.map((entry) {
            final i = entry.key;
            final pago = entry.value;
            final asignaciones = List<Map<String, dynamic>>.from(
              pago['asignaciones'] ?? const [],
            );
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: const Color(0xFFDED5D2)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 35,
                    height: 35,
                    decoration: BoxDecoration(
                      color: _brand.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(_iconMetodo(pago['metodo'].toString()), color: _brand, size: 19),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_labelMetodo(pago['metodo'].toString())} · ${CurrencyUtils.formatCop(CurrencyUtils.parse(pago['valor']))}',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        if ((pago['referencia'] ?? '').toString().trim().isNotEmpty)
                          Text(
                            pago['referencia'].toString(),
                            style: const TextStyle(color: Colors.black54, fontSize: 12),
                          ),
                        if (asignaciones.isNotEmpty)
                          Text(
                            asignaciones
                                .map((a) => '${a['nombre']} x ${_cantidadTexto(CurrencyUtils.parse(a['cantidad']))}')
                                .join(', '),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.black54, fontSize: 12),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Quitar pago',
                    onPressed: () => setState(() => _pagos.removeAt(i)),
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                  ),
                ],
              ),
            );
          }),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: restantePago > 0.5 ? _agregarPago : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: _brand,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
            ),
            icon: const Icon(Icons.add_card),
            label: const Text('Agregar parte del pago'),
          ),
        ),
      ],
    );
  }

  Widget _metric(String label, double value, Color color) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.black54, fontSize: 12)),
        const SizedBox(height: 3),
        Text(
          CurrencyUtils.formatCop(value),
          style: TextStyle(fontWeight: FontWeight.w800, color: color, fontSize: 16),
        ),
      ],
    );
  }

  Widget _buildResumenPanel({bool unbounded = false}) {
    final content = _buildResumenFactura();
    return _panel(
      fillHeight: !unbounded,
      child: unbounded ? content : SingleChildScrollView(child: content),
    );
  }

  Widget _buildResumenFactura() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Resumen a facturar', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Container(
          constraints: const BoxConstraints(maxHeight: 190),
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: widget.items.length,
            separatorBuilder: (_, __) => const Divider(height: 12),
            itemBuilder: (_, i) {
              final item = widget.items[i];
              final nombre = item['nombre']?.toString() ?? '';
              final cantidad = CurrencyUtils.parse(item['cantidad']);
              final precio = CurrencyUtils.parse(item['precio']);
              return Row(
                children: [
                  Expanded(
                    child: Text(
                      '$nombre x ${_cantidadTexto(cantidad)}',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  Text(
                    CurrencyUtils.formatCop(cantidad * precio),
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ],
              );
            },
          ),
        ),
        const Divider(height: 24),
        _rowResumen('Subtotal', widget.subtotal),
        if (widget.descuento > 0) _rowResumen('Descuento', -widget.descuento),
        const SizedBox(height: 12),
        const Text('Propina', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _propinaPorcentajeCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: '%',
                  suffixText: '%',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: _actualizarDesdePorcentaje,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: TextField(
                controller: _propinaValorCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: const [ColombianCurrencyInputFormatter()],
                decoration: const InputDecoration(
                  labelText: 'Valor',
                  hintText: '\$ 0',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: _actualizarDesdeValor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _sinPropina,
            icon: const Icon(Icons.money_off),
            label: const Text('Sin propina'),
          ),
        ),
        const Divider(height: 24),
        _rowResumen('Propina', propinaValor),
        const SizedBox(height: 7),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Total a pagar',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
              ),
            ),
            Text(
              CurrencyUtils.formatCop(totalConPropina),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: _brand),
            ),
          ],
        ),
      ],
    );
  }

  Widget _rowResumen(String label, double value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(
            CurrencyUtils.formatCop(value),
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: value < 0 ? Colors.red : Colors.black,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(bool compact) {
    final cancel = TextButton(
      style: TextButton.styleFrom(
        foregroundColor: Colors.black87,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      ),
      onPressed: () => Navigator.pop(context),
      child: const Text('Cancelar'),
    );
    final confirm = ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: _brand,
        foregroundColor: Colors.white,
        disabledBackgroundColor: Colors.grey.shade300,
        padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      onPressed: puedeConfirmar ? _confirmar : null,
      icon: Icon(pagoDividido ? Icons.call_split : Icons.check_circle_outline),
      label: Text(
        pagoDividido ? 'Confirmar pagos y venta' : 'Confirmar venta',
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    );

    return Container(
      padding: EdgeInsets.fromLTRB(compact ? 12 : 24, 12, compact ? 12 : 24, 16),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFE8E1DE))),
      ),
      child: compact
          ? Row(children: [Expanded(child: cancel), const SizedBox(width: 8), Expanded(flex: 2, child: confirm)])
          : Row(mainAxisAlignment: MainAxisAlignment.end, children: [cancel, const SizedBox(width: 12), confirm]),
    );
  }

  static IconData _iconMetodo(String metodo) {
    switch (metodo) {
      case 'nequi':
        return Icons.phone_android;
      case 'daviplata':
        return Icons.account_balance_wallet;
      case 'fiado':
        return Icons.schedule;
      default:
        return Icons.payments;
    }
  }

  static String _labelMetodo(String metodo) {
    switch (metodo) {
      case 'nequi':
        return 'Nequi';
      case 'daviplata':
        return 'Daviplata';
      case 'fiado':
        return 'Fiado';
      default:
        return 'Efectivo';
    }
  }

  static String _cantidadTexto(double value) {
    return value % 1 == 0 ? value.toStringAsFixed(0) : value.toStringAsFixed(2);
  }
}

class _AgregarPagoDialog extends StatefulWidget {
  final double totalObjetivo;
  final double restante;
  final double subtotalItems;
  final List<Map<String, dynamic>> items;
  final List<Map<String, dynamic>> pagosExistentes;
  final bool permitirFiado;

  const _AgregarPagoDialog({
    required this.totalObjetivo,
    required this.restante,
    required this.subtotalItems,
    required this.items,
    required this.pagosExistentes,
    required this.permitirFiado,
  });

  @override
  State<_AgregarPagoDialog> createState() => _AgregarPagoDialogState();
}

class _AgregarPagoDialogState extends State<_AgregarPagoDialog> {
  static const Color _brand = Color(0xFFc0733d);
  final TextEditingController _valorCtrl = TextEditingController();
  final TextEditingController _recibidoCtrl = TextEditingController();
  final TextEditingController _referenciaCtrl = TextEditingController();
  final Map<String, double> _seleccion = {};

  String modo = 'valor';
  String metodo = 'efectivo';

  @override
  void initState() {
    super.initState();
    _valorCtrl.text = CurrencyUtils.formatControllerValue(widget.restante);
    _recibidoCtrl.text = CurrencyUtils.formatControllerValue(widget.restante);
  }

  @override
  void dispose() {
    _valorCtrl.dispose();
    _recibidoCtrl.dispose();
    _referenciaCtrl.dispose();
    super.dispose();
  }

  String _firma(Map<String, dynamic> item) {
    if ((item['firma'] ?? '').toString().isNotEmpty) return item['firma'].toString();
    final tipo = item['tipo_item']?.toString() ?? 'presentacion';
    final id = tipo == 'platillo'
        ? (item['id_platillo'] ?? item['id'])
        : (item['id_presentacion'] ?? item['id_producto'] ?? item['id']);
    final opciones = item['opciones'] is List ? item['opciones'] as List : const [];
    final firmaOpciones = opciones
        .map((o) => o is Map
            ? '${o['id_grupo']}-${o['id_opcion']}-${o['id_presentacion']}'
            : '')
        .join('|');
    return '$tipo:$id:$firmaOpciones';
  }

  double _cantidadAsignada(String firma) {
    double total = 0;
    for (final pago in widget.pagosExistentes) {
      final asignaciones = pago['asignaciones'];
      if (asignaciones is! List) continue;
      for (final a in asignaciones) {
        if (a is Map && a['firma']?.toString() == firma) {
          total += CurrencyUtils.parse(a['cantidad']);
        }
      }
    }
    return total;
  }

  double _disponible(Map<String, dynamic> item) {
    final cantidad = CurrencyUtils.parse(item['cantidad']);
    return (cantidad - _cantidadAsignada(_firma(item))).clamp(0, double.infinity).toDouble();
  }

  double get _valorSeleccionadoBruto {
    double total = 0;
    for (final item in widget.items) {
      final q = _seleccion[_firma(item)] ?? 0;
      total += q * CurrencyUtils.parse(item['precio']);
    }
    return total;
  }

  bool get _seleccionaTodoDisponible {
    for (final item in widget.items) {
      final disponible = _disponible(item);
      if (disponible <= 0) continue;
      final seleccionado = _seleccion[_firma(item)] ?? 0;
      if ((seleccionado - disponible).abs() > 0.001) return false;
    }
    return true;
  }

  double get valorAplicado {
    if (modo == 'valor') return CurrencyUtils.parse(_valorCtrl.text);
    if (_valorSeleccionadoBruto <= 0) return 0;
    if (_seleccionaTodoDisponible) return widget.restante;
    final base = widget.subtotalItems > 0
        ? widget.subtotalItems
        : widget.items.fold<double>(
            0,
            (s, i) => s +
                CurrencyUtils.parse(i['precio']) * CurrencyUtils.parse(i['cantidad']),
          );
    if (base <= 0) return 0;
    final proporcional = _valorSeleccionadoBruto * (widget.totalObjetivo / base);
    return proporcional.clamp(0, widget.restante).toDouble();
  }

  double get recibido {
    if (metodo != 'efectivo') return valorAplicado;
    return CurrencyUtils.parse(_recibidoCtrl.text);
  }

  bool get puedeGuardar {
    if (valorAplicado <= 0 || valorAplicado > widget.restante + 0.5) return false;
    if (modo == 'productos' && _seleccion.values.every((q) => q <= 0)) return false;
    if (metodo == 'fiado' && !widget.permitirFiado) return false;
    if (metodo == 'efectivo' && recibido < valorAplicado) return false;
    return true;
  }

  void _seleccionarMetodo(String value) {
    setState(() {
      metodo = value;
      if (value == 'efectivo' && recibido < valorAplicado) {
        _recibidoCtrl.text = CurrencyUtils.formatControllerValue(valorAplicado);
      }
    });
  }

  void _guardar() {
    final asignaciones = <Map<String, dynamic>>[];
    if (modo == 'productos') {
      for (final item in widget.items) {
        final firma = _firma(item);
        final q = _seleccion[firma] ?? 0;
        if (q <= 0) continue;
        asignaciones.add({
          'firma': firma,
          'nombre': (item['nombre'] ?? 'Producto').toString(),
          'cantidad': q,
          'precio_unitario': CurrencyUtils.parse(item['precio']),
          'valor_bruto': q * CurrencyUtils.parse(item['precio']),
        });
      }
    }

    Navigator.pop(context, {
      'metodo': metodo,
      'valor': valorAplicado,
      'valor_recibido': recibido,
      'cambio': metodo == 'efectivo'
          ? (recibido - valorAplicado).clamp(0, double.infinity)
          : 0.0,
      'referencia': _referenciaCtrl.text.trim(),
      'modo': modo,
      'asignaciones': asignaciones,
    });
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final compact = media.size.width < 650 || media.size.height < 600;
    final inset = compact ? 8.0 : 24.0;
    final availableWidth = (media.size.width - (inset * 2))
        .clamp(1.0, double.infinity)
        .toDouble();
    final availableHeight = (media.size.height -
            media.viewInsets.vertical -
            media.viewPadding.vertical -
            (inset * 2))
        .clamp(1.0, double.infinity)
        .toDouble();
    final dialogWidth = availableWidth > 820 ? 820.0 : availableWidth;
    final dialogHeight = availableHeight > 760 ? 760.0 : availableHeight;

    return Dialog(
      insetPadding: EdgeInsets.all(inset),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: SizedBox(
        width: dialogWidth,
        height: dialogHeight,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 17, 12, 14),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: _brand.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.add_card, color: _brand),
                  ),
                  const SizedBox(width: 11),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Agregar parte del pago', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                        Text('Por valor o seleccionando productos.', style: TextStyle(color: Colors.black54)),
                      ],
                    ),
                  ),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8F6F5),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Expanded(child: _summary('Total venta', widget.totalObjetivo)),
                          Expanded(child: _summary('Pendiente', widget.restante, color: _brand)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(child: _modeButton('valor', 'Por valor', Icons.attach_money)),
                        const SizedBox(width: 9),
                        Expanded(child: _modeButton('productos', 'Por productos', Icons.shopping_basket_outlined)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (modo == 'valor') _buildValor() else _buildProductos(),
                    const SizedBox(height: 16),
                    const Text('Método', style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 9),
                    Wrap(
                      spacing: 9,
                      runSpacing: 9,
                      children: [
                        _method('efectivo', 'Efectivo', Icons.payments),
                        _method('nequi', 'Nequi', Icons.phone_android),
                        _method('daviplata', 'Daviplata', Icons.account_balance_wallet),
                        if (widget.permitirFiado) _method('fiado', 'Fiado', Icons.schedule),
                      ],
                    ),
                    if (metodo == 'efectivo') ...[
                      const SizedBox(height: 14),
                      TextField(
                        controller: _recibidoCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: const [ColombianCurrencyInputFormatter()],
                        decoration: const InputDecoration(
                          labelText: 'Efectivo recibido',
                          prefixIcon: Icon(Icons.payments_outlined),
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        recibido >= valorAplicado
                            ? 'Cambio de esta parte: ${CurrencyUtils.formatCop(recibido - valorAplicado)}'
                            : 'Faltan: ${CurrencyUtils.formatCop(valorAplicado - recibido)}',
                        style: TextStyle(
                          color: recibido >= valorAplicado ? Colors.green : Colors.red,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    TextField(
                      controller: _referenciaCtrl,
                      maxLength: 80,
                      decoration: const InputDecoration(
                        labelText: 'Persona o referencia (opcional)',
                        prefixIcon: Icon(Icons.person_outline),
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0xFFE8E1DE)))),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: puedeGuardar ? _guardar : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _brand,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      icon: const Icon(Icons.check),
                      label: Text('Agregar ${CurrencyUtils.formatCop(valorAplicado)}'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summary(String label, double value, {Color color = Colors.black87}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.black54, fontSize: 12)),
        Text(CurrencyUtils.formatCop(value), style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 17)),
      ],
    );
  }

  Widget _modeButton(String value, String label, IconData icon) {
    final active = modo == value;
    return InkWell(
      onTap: () => setState(() {
        modo = value;
        if (value == 'valor') {
          _valorCtrl.text = CurrencyUtils.formatControllerValue(widget.restante);
        }
      }),
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: active ? _brand : const Color(0xFFF8F6F5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: active ? _brand : const Color(0xFFDED5D2)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: active ? Colors.white : Colors.black54),
            const SizedBox(width: 7),
            Text(label, style: TextStyle(color: active ? Colors.white : Colors.black87, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  Widget _buildValor() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _valorCtrl,
          keyboardType: TextInputType.number,
          inputFormatters: const [ColombianCurrencyInputFormatter()],
          decoration: const InputDecoration(
            labelText: 'Valor que pagará esta persona',
            prefixIcon: Icon(Icons.attach_money),
            border: OutlineInputBorder(),
          ),
          onChanged: (_) {
            setState(() {
              if (metodo == 'efectivo' && recibido < valorAplicado) {
                _recibidoCtrl.text = CurrencyUtils.formatControllerValue(valorAplicado);
              }
            });
          },
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () => setState(() {
              _valorCtrl.text = CurrencyUtils.formatControllerValue(widget.restante);
              if (metodo == 'efectivo') {
                _recibidoCtrl.text = CurrencyUtils.formatControllerValue(widget.restante);
              }
            }),
            icon: const Icon(Icons.done_all),
            label: const Text('Usar todo el pendiente'),
          ),
        ),
      ],
    );
  }

  Widget _buildProductos() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF5E8),
            borderRadius: BorderRadius.circular(11),
          ),
          child: const Text(
            'El valor incluye proporcionalmente el descuento y la propina de la venta.',
            style: TextStyle(fontSize: 12.5, color: Colors.black87),
          ),
        ),
        const SizedBox(height: 9),
        ...widget.items.map((item) {
          final firma = _firma(item);
          final disponible = _disponible(item);
          final seleccionado = _seleccion[firma] ?? 0;
          final nombre = (item['nombre'] ?? 'Producto').toString();
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: seleccionado > 0 ? _brand.withOpacity(0.08) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: seleccionado > 0 ? _brand : const Color(0xFFDED5D2)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(nombre, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(
                        'Disponible: ${_ConfirmarVentaDialogState._cantidadTexto(disponible)} · ${CurrencyUtils.formatCop(CurrencyUtils.parse(item['precio']))} c/u',
                        style: const TextStyle(color: Colors.black54, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: seleccionado > 0
                      ? () => setState(() {
                            final nuevo = (seleccionado - 1).clamp(0, disponible).toDouble();
                            _seleccion[firma] = nuevo;
                          })
                      : null,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                SizedBox(
                  width: 42,
                  child: Text(
                    _ConfirmarVentaDialogState._cantidadTexto(seleccionado),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  onPressed: seleccionado < disponible
                      ? () => setState(() {
                            final paso = disponible < 1 ? disponible : 1.0;
                            _seleccion[firma] = (seleccionado + paso).clamp(0, disponible).toDouble();
                            if (metodo == 'efectivo') {
                              _recibidoCtrl.text = CurrencyUtils.formatControllerValue(valorAplicado);
                            }
                          })
                      : null,
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
          );
        }),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF8F6F5),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Expanded(child: Text('Valor de los productos seleccionados', style: TextStyle(fontWeight: FontWeight.w700))),
              Text(CurrencyUtils.formatCop(valorAplicado), style: const TextStyle(fontWeight: FontWeight.w800, color: _brand)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _method(String value, String label, IconData icon) {
    final active = metodo == value;
    return InkWell(
      onTap: () => _seleccionarMetodo(value),
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 112,
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 7),
        decoration: BoxDecoration(
          color: active ? _brand : const Color(0xFFF8F6F5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: active ? _brand : const Color(0xFFDED5D2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: active ? Colors.white : Colors.black54),
            const SizedBox(height: 5),
            Text(label, style: TextStyle(color: active ? Colors.white : Colors.black87, fontWeight: FontWeight.w700, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}


class DialogoVentaFinal extends StatefulWidget {
  final int numeroFactura;
  final String cliente;
  final String identificacion;

  final double subtotal;
  final double descuento;
  final double propina;
  final double total;
  final double cambio;

  final String usuario;
  final DateTime fechaHora;
  final List<Map<String, dynamic>> items;
  final List<Map<String, dynamic>> pagos;

  const DialogoVentaFinal({
    super.key,
    required this.numeroFactura,
    required this.cliente,
    required this.identificacion,
    required this.subtotal,
    required this.descuento,
    required this.propina,
    required this.total,
    required this.cambio,
    required this.items,
    required this.usuario,
    required this.fechaHora,
    this.pagos = const [],
  });

  @override
  State<DialogoVentaFinal> createState() => _DialogoVentaFinalState();
}

class _DialogoVentaFinalState extends State<DialogoVentaFinal> {
  @override
  void initState() {
    super.initState();

    /// 🔓 ABRIR CAJÓN AUTOMÁTICAMENTE AL MOSTRAR LA VENTANA
    WidgetsBinding.instance.addPostFrameCallback((_) {
      EscPosService.abrirCajon();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: AppResponsive.dialogInset(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: ConstrainedBox(
        constraints: AppResponsive.dialogConstraints(context, maxWidth: 520),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [

              /// 🧾 ICONO
              const Icon(
                Icons.receipt_long,
                size: 64,
                color: Color(0xFFc0733d),
              ),

              const SizedBox(height: 16),

              /// 💰 TOTAL
              Text(
                'TOTAL',
                style: TextStyle(
                  fontSize: 20,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                CurrencyUtils.formatCop(widget.total),
                style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 20),

              /// 🔄 CAMBIO
              if (widget.cambio > 0) ...[
                Text(
                  'CAMBIO',
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  CurrencyUtils.formatCop(widget.cambio),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                const SizedBox(height: 20),
              ],

              if (widget.pagos.length > 1) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8F6F5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Pago dividido',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      ...widget.pagos.map((p) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _ConfirmarVentaDialogState._labelMetodo(
                                      p['metodo']?.toString() ?? 'efectivo',
                                    ),
                                  ),
                                ),
                                Text(
                                  CurrencyUtils.formatCop(
                                    CurrencyUtils.parse(p['valor']),
                                  ),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          )),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],

              const Divider(height: 30),

              /// ❓ PREGUNTA
              const Text(
                '¿Desea imprimir la factura?',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 26),

              /// 🔘 BOTONES
              LayoutBuilder(
                builder: (context, constraints) {
                  final noPrint = OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: const BorderSide(color: Colors.black54),
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: const Text('No', style: TextStyle(fontSize: 16)),
                  );
                  final print = ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFc0733d),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    onPressed: () async {
                      try {
                        await EscPosService.imprimirTicket(
                          numeroFactura: widget.numeroFactura,
                          cliente: widget.cliente,
                          identificacion: widget.identificacion,
                          usuario: widget.usuario,
                          fechaHora: DateTime.now(),
                          subtotal: widget.subtotal,
                          descuento: widget.descuento,
                          propina: widget.propina,
                          total: widget.total,
                          cambio: widget.cambio,
                          items: widget.items,
                          pagos: widget.pagos,
                        );
                        if (mounted) Navigator.pop(context);
                      } catch (e) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('❌ ${e.toString()}'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    },
                    child: const Text(
                      'Sí',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  );
                  if (constraints.maxWidth < 380) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [print, const SizedBox(height: 8), noPrint],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: noPrint),
                      const SizedBox(width: 16),
                      Expanded(child: print),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}