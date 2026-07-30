import 'package:flutter/material.dart';
import 'package:restaurante_flor_de_liz_pos/core/responsive.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:restaurante_flor_de_liz_pos/services/productos_service.dart';
import 'package:restaurante_flor_de_liz_pos/utils/currency_utils.dart';
import 'package:restaurante_flor_de_liz_pos/utils/image_selection_utils.dart';
import 'package:restaurante_flor_de_liz_pos/utils/image_url_utils.dart';
import 'package:restaurante_flor_de_liz_pos/widgets/presentation_image_picker_card.dart';

class PresentacionesProductoDialog extends StatefulWidget {
  final Map<String, dynamic> producto;
  final List<Map<String, dynamic>> productos;
  final List categorias;

  const PresentacionesProductoDialog({
    super.key,
    required this.producto,
    required this.productos,
    required this.categorias,
  });

  @override
  State<PresentacionesProductoDialog> createState() => _PresentacionesProductoDialogState();
}

class _PresentacionesProductoDialogState extends State<PresentacionesProductoDialog> {
  static const Color _brand = Color(0xFFdd0330);
  static const Color _wine = Color(0xFF351116);

  final ProductosService _service = ProductosService();
  bool _cargando = true;
  List<Map<String, dynamic>> _presentaciones = [];

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  int get _idProducto => int.tryParse(widget.producto['id'].toString()) ?? 0;

  Future<void> _cargar() async {
    setState(() => _cargando = true);
    final res = await _service.obtenerPresentacionesProducto(_idProducto);
    if (!mounted) return;
    setState(() {
      _presentaciones = List<Map<String, dynamic>>.from(res['data'] ?? []);
      _cargando = false;
    });

    if (res['success'] != true && mounted) {
      _mensaje(res['error'] ?? 'No se pudieron cargar las presentaciones');
    }
  }

  Future<void> _abrirFormulario([Map<String, dynamic>? presentacion]) async {
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PresentacionFormDialog(
        productoBase: widget.producto,
        presentacion: presentacion,
        productos: widget.productos,
        categorias: widget.categorias,
      ),
    );

    if (ok == true) {
      await _cargar();
    }
  }

  void _mensaje(String texto, {bool ok = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(texto), backgroundColor: ok ? Colors.green : Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: AppResponsive.dialogInset(context),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: AppResponsive.dialogConstraints(context, maxWidth: 980),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _header(),
              const SizedBox(height: 16),
              _productoResumen(),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  const Text(
                    'Presentaciones de venta y consumo',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _brand,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () => _abrirFormulario(),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Nueva presentación'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _cargando
                    ? const Center(child: CircularProgressIndicator())
                    : _presentaciones.isEmpty
                        ? _emptyState()
                        : ListView.separated(
                            itemCount: _presentaciones.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (_, i) => _presentacionCard(_presentaciones[i]),
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: _brand.withOpacity(0.10),
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(Icons.layers_outlined, color: _brand),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Presentaciones del producto', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
              SizedBox(height: 3),
              Text(
                'Define cómo se vende y qué descuenta del inventario cada presentación.',
                style: TextStyle(color: Colors.black54, fontSize: 13),
              ),
            ],
          ),
        ),
        IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
      ],
    );
  }

  Widget _productoResumen() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F8F9),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Wrap(
        runSpacing: 8,
        spacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _chip('Producto base', widget.producto['nombre']?.toString() ?? 'Producto'),
          _chip('Stock universal', _formatCantidad(widget.producto['stock'])),
          _chip('Proveedor', widget.producto['proveedor']?['nombre']?.toString() ?? '—'),
          _chip('Presentaciones', widget.producto['total_presentaciones']?.toString() ?? '0'),
        ],
      ),
    );
  }

  Widget _chip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(fontSize: 12.5, color: Colors.black87),
          children: [
            TextSpan(text: '$label: ', style: const TextStyle(color: Colors.black54)),
            TextSpan(text: value, style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.layers_clear_outlined, size: 48, color: Colors.grey.shade400),
          const SizedBox(height: 10),
          const Text('Este producto aún no tiene presentaciones configuradas'),
          const SizedBox(height: 8),
          const Text(
            'Agrega presentaciones como unidad, media caja, porción o preparación.',
            style: TextStyle(color: Colors.black54, fontSize: 12.5),
          ),
        ],
      ),
    );
  }

  Widget _presentacionCard(Map<String, dynamic> p) {
    final receta = List<Map<String, dynamic>>.from(p['receta'] ?? []);
    final activa = p['estado'].toString() == '1';
    final visible = p['visible_pos'].toString() == '1';
    final esDefault = p['es_default'].toString() == '1';
    final imageUrl = ImageUrlUtils.resolve(p['url_imagen']);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: esDefault ? _brand.withOpacity(0.25) : Colors.grey.shade200),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.035), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              width: 58,
              height: 58,
              child: imageUrl.isEmpty
                  ? Container(
                      color: (activa ? _brand : Colors.grey).withOpacity(0.10),
                      child: Icon(Icons.sell_outlined, color: activa ? _brand : Colors.grey),
                    )
                  : CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(color: Colors.grey.shade200),
                      errorWidget: (_, __, ___) => Container(
                        color: _brand.withOpacity(0.08),
                        child: const Icon(Icons.broken_image_outlined, color: _brand),
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        p['nombre']?.toString() ?? 'Presentación',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold),
                      ),
                    ),
                    if (esDefault) _pill('Base', _wine),
                    const SizedBox(width: 6),
                    _pill(visible ? 'Visible POS' : 'Oculta POS', visible ? Colors.green : Colors.grey),
                    const SizedBox(width: 6),
                    _pill(activa ? 'Activa' : 'Inactiva', activa ? Colors.green : Colors.red),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 7,
                  children: [
                    _smallDato('Código', p['codigo']?.toString() ?? '—'),
                    _smallDato('Categoría', p['categoria']?['nombre']?.toString() ?? '—'),
                    _smallDato('Precio', CurrencyUtils.formatCop(p['precio'] ?? 0)),
                    _smallDato('Costo', CurrencyUtils.formatCop(p['precio_compra'] ?? 0)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  receta.isEmpty
                      ? 'Sin receta de consumo configurada.'
                      : 'Consume: ${receta.map((r) => '${_formatCantidad(r['cantidad_producto'])} × ${r['producto_nombre']}').join(' · ')}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, color: Colors.black54),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Editar presentación',
            onPressed: () => _abrirFormulario(p),
            icon: const Icon(Icons.edit_outlined, color: Colors.amber),
          ),
        ],
      ),
    );
  }

  Widget _pill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.10), borderRadius: BorderRadius.circular(999)),
      child: Text(text, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
    );
  }

  Widget _smallDato(String label, String value) {
    return Text('$label: $value', style: const TextStyle(fontSize: 12.5, color: Colors.black87));
  }

  static double _parseCantidad(dynamic value) {
    if (value is num) return value.toDouble();
    final text = value?.toString().replaceAll(',', '.').replaceAll(RegExp(r'[^0-9.\-]'), '') ?? '';
    return double.tryParse(text) ?? 0;
  }

  static String _formatCantidad(dynamic value) {
    final n = _parseCantidad(value);
    if (n == n.roundToDouble()) return n.round().toString();
    return n.toStringAsFixed(3).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }
}

class _PresentacionFormDialog extends StatefulWidget {
  final Map<String, dynamic> productoBase;
  final Map<String, dynamic>? presentacion;
  final List<Map<String, dynamic>> productos;
  final List categorias;

  const _PresentacionFormDialog({
    required this.productoBase,
    required this.presentacion,
    required this.productos,
    required this.categorias,
  });

  @override
  State<_PresentacionFormDialog> createState() => _PresentacionFormDialogState();
}

class _PresentacionFormDialogState extends State<_PresentacionFormDialog> {
  static const Color _brand = Color(0xFFdd0330);

  final ProductosService _service = ProductosService();
  final _codigoCtrl = TextEditingController();
  final _nombreCtrl = TextEditingController();
  final _precioCtrl = TextEditingController();
  final _precioCompraCtrl = TextEditingController();

  String? _categoriaId;
  bool _visiblePos = true;
  bool _activo = true;
  bool _esDefault = false;
  bool _guardando = false;
  SelectedImage? _imagenSeleccionada;
  List<Map<String, dynamic>> _receta = [];

  bool get _editando => widget.presentacion != null;
  int get _idProductoBase => int.tryParse(widget.productoBase['id'].toString()) ?? 0;

  @override
  void initState() {
    super.initState();
    final p = widget.presentacion;
    if (p != null) {
      _codigoCtrl.text = p['codigo']?.toString() ?? '';
      _nombreCtrl.text = p['nombre']?.toString() ?? '';
      _precioCtrl.text = CurrencyUtils.formatControllerValue(p['precio']);
      _precioCompraCtrl.text = CurrencyUtils.formatControllerValue(p['precio_compra']);
      _categoriaId = (p['idCategoria'] ?? p['categoria']?['id'])?.toString();
      _visiblePos = p['visible_pos'].toString() == '1';
      _activo = p['estado'].toString() == '1';
      _esDefault = p['es_default'].toString() == '1';
      _receta = List<Map<String, dynamic>>.from(p['receta'] ?? []).map((r) => {
            'id_producto': r['id_producto'],
            'cantidad_producto': r['cantidad_producto'],
          }).toList();
    } else {
      final def = widget.productoBase['presentacion_default'] is Map
          ? Map<String, dynamic>.from(widget.productoBase['presentacion_default'])
          : <String, dynamic>{};
      _codigoCtrl.text = def['codigo']?.toString() ?? '';
      _nombreCtrl.text = def['nombre']?.toString() ?? widget.productoBase['nombre']?.toString() ?? '';
      _precioCtrl.text = CurrencyUtils.formatControllerValue(def['precio']);
      _precioCompraCtrl.text = CurrencyUtils.formatControllerValue(def['precio_compra']);
      _categoriaId = def['categoria']?['id']?.toString();
      _receta = [
        {'id_producto': _idProductoBase, 'cantidad_producto': 1.0},
      ];
    }
  }

  @override
  void dispose() {
    _codigoCtrl.dispose();
    _nombreCtrl.dispose();
    _precioCtrl.dispose();
    _precioCompraCtrl.dispose();
    super.dispose();
  }

  Future<void> _seleccionarImagen() async {
    try {
      final imagen = await ImageSelectionUtils.pickSingleImage();
      if (imagen != null && mounted) {
        setState(() => _imagenSeleccionada = imagen);
      }
    } on ImageSelectionException catch (e) {
      _mensaje(e.message);
    } catch (e) {
      _mensaje('No fue posible seleccionar la imagen: $e');
    }
  }

  Future<void> _guardar() async {
    if (_guardando) return;

    if (_nombreCtrl.text.trim().isEmpty || _precioCtrl.text.trim().isEmpty || _categoriaId == null) {
      _mensaje('Completa nombre, precio y categoría');
      return;
    }

    final List<Map<String, dynamic>> receta = _receta.map<Map<String, dynamic>>((r) {
      return {
        'id_producto': int.tryParse(r['id_producto'].toString()) ?? 0,
        'cantidad_producto': _parseCantidad(r['cantidad_producto']),
      };
    }).toList();

    if (receta.any((r) => (r['id_producto'] as int) <= 0 || (r['cantidad_producto'] as double) <= 0)) {
      _mensaje('La receta contiene productos o cantidades inválidas');
      return;
    }

    setState(() => _guardando = true);
    final res = await _service.guardarPresentacion(
      id: widget.presentacion?['id'] is int ? widget.presentacion!['id'] : int.tryParse(widget.presentacion?['id']?.toString() ?? ''),
      idProductoBase: _idProductoBase,
      codigo: _codigoCtrl.text.trim(),
      nombre: _nombreCtrl.text.trim(),
      precio: CurrencyUtils.toDatabaseString(_precioCtrl.text),
      precioCompra: CurrencyUtils.toDatabaseString(_precioCompraCtrl.text),
      categoriaId: _categoriaId!,
      visiblePos: _visiblePos,
      activo: _activo,
      esDefault: _esDefault,
      receta: receta,
      imagen: _imagenSeleccionada?.file,
    );

    if (!mounted) return;
    setState(() => _guardando = false);

    if (res['success'] == true) {
      Navigator.pop(context, true);
    } else {
      _mensaje(res['error'] ?? 'No se pudo guardar la presentación');
    }
  }

  void _mensaje(String texto) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto), backgroundColor: Colors.red));
  }

  void _agregarConsumo() {
    setState(() {
      _receta.add({'id_producto': _idProductoBase, 'cantidad_producto': 1.0});
    });
  }

  void _quitarConsumo(int index) {
    if (_receta.length == 1) {
      _mensaje('La presentación debe conservar al menos un consumo');
      return;
    }
    setState(() => _receta.removeAt(index));
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: AppResponsive.dialogInset(context),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: AppResponsive.dialogConstraints(context, maxWidth: 760),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: _brand.withOpacity(0.10), borderRadius: BorderRadius.circular(14)),
                    child: const Icon(Icons.sell_outlined, color: _brand),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _editando ? 'Editar presentación' : 'Nueva presentación',
                      style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(onPressed: _guardando ? null : () => Navigator.pop(context, false), icon: const Icon(Icons.close)),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      _responsiveFields([
                        _input(_codigoCtrl, 'Código'),
                        _input(_nombreCtrl, 'Nombre de la presentación'),
                      ], flexes: const [1, 2]),
                      _responsiveFields([
                        _input(_precioCtrl, 'Precio venta', money: true),
                        _input(_precioCompraCtrl, 'Costo estimado', money: true),
                      ]),
                      _dropdownCategorias(),
                      PresentationImagePickerCard(
                        selectedFile: _imagenSeleccionada?.file,
                        selectedName: _imagenSeleccionada?.name,
                        selectedSize: _imagenSeleccionada?.formattedSize,
                        currentImageUrl: ImageUrlUtils.resolve(widget.presentacion?['url_imagen']),
                        onPick: _guardando ? null : _seleccionarImagen,
                        onClearSelection: _guardando
                            ? null
                            : () => setState(() => _imagenSeleccionada = null),
                        brandColor: _brand,
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Consumo de inventario', style: TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            const Text(
                              'Define qué productos base descuenta esta presentación. Ej: Mustang medio descuenta 10 unidades; huevos pericos descuenta huevo, tomate y cebolla.',
                              style: TextStyle(fontSize: 12.5, color: Colors.black54),
                            ),
                            const SizedBox(height: 12),
                            ...List.generate(_receta.length, _buildRecetaRow),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                onPressed: _agregarConsumo,
                                icon: const Icon(Icons.add_rounded, size: 18),
                                label: const Text('Agregar consumo'),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final tiles = <Widget>[
                            CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              value: _visiblePos,
                              onChanged: (v) => setState(() => _visiblePos = v ?? true),
                              title: const Text('Visible en POS'),
                              controlAffinity: ListTileControlAffinity.leading,
                            ),
                            CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              value: _activo,
                              onChanged: (v) => setState(() => _activo = v ?? true),
                              title: const Text('Activa'),
                              controlAffinity: ListTileControlAffinity.leading,
                            ),
                            CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              value: _esDefault,
                              onChanged: (v) => setState(() => _esDefault = v ?? false),
                              title: const Text('Presentación base'),
                              controlAffinity: ListTileControlAffinity.leading,
                            ),
                          ];
                          if (constraints.maxWidth < 560) {
                            return Column(children: tiles);
                          }
                          return Row(children: tiles.map((e) => Expanded(child: e)).toList());
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) {
                  final cancel = OutlinedButton(
                    onPressed: _guardando ? null : () => Navigator.pop(context, false),
                    child: const Text('Cancelar'),
                  );
                  final save = ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: _brand, foregroundColor: Colors.white),
                    onPressed: _guardando ? null : _guardar,
                    icon: _guardando
                        ? const SizedBox(width: 17, height: 17, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.save_outlined, size: 18),
                    label: Text(_guardando ? 'Guardando...' : 'Guardar presentación'),
                  );
                  return constraints.maxWidth < 430
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [save, const SizedBox(height: 8), cancel],
                        )
                      : Row(
                          children: [
                            Expanded(child: cancel),
                            const SizedBox(width: 10),
                            Expanded(child: save),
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

  Widget _responsiveFields(List<Widget> fields, {List<int>? flexes}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 540) return Column(children: fields);
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < fields.length; i++) ...[
              Expanded(flex: flexes != null ? flexes[i] : 1, child: fields[i]),
              if (i < fields.length - 1) const SizedBox(width: 12),
            ],
          ],
        );
      },
    );
  }

  Widget _input(TextEditingController ctrl, String label, {bool money = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: ctrl,
        keyboardType: money ? TextInputType.number : TextInputType.text,
        inputFormatters: money ? const [ColombianCurrencyInputFormatter()] : null,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.grey.shade50,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)),
        ),
      ),
    );
  }

  Widget _dropdownCategorias() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        value: _categoriaId,
        decoration: InputDecoration(
          labelText: 'Categoría POS',
          filled: true,
          fillColor: Colors.grey.shade50,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)),
        ),
        items: widget.categorias
            .map((c) => DropdownMenuItem<String>(value: '${c['id']}', child: Text(c['nombre']?.toString() ?? 'Categoría')))
            .toList(),
        onChanged: (v) => setState(() => _categoriaId = v),
      ),
    );
  }

  Widget _buildRecetaRow(int index) {
    final item = _receta[index];
    final selectedId = int.tryParse(item['id_producto']?.toString() ?? '');
    final productoSeleccionado = _buscarProductoPorId(selectedId);

    Widget productPicker() => InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () async {
        final seleccionado = await _seleccionarProductoInventario(selectedId);
        if (seleccionado != null) {
          setState(() => item['id_producto'] = seleccionado['id']);
        }
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: 'Producto inventariable',
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          suffixIcon: const Icon(Icons.search_rounded),
        ),
        child: Text(
          productoSeleccionado?['nombre']?.toString() ?? 'Seleccionar producto',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: productoSeleccionado == null ? Colors.black45 : Colors.black87,
            fontWeight: productoSeleccionado == null ? FontWeight.normal : FontWeight.w600,
          ),
        ),
      ),
    );

    Widget quantityField() => TextFormField(
      initialValue: _formatCantidad(item['cantidad_producto']),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]'))],
      decoration: InputDecoration(
        labelText: 'Cantidad',
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onChanged: (v) => item['cantidad_producto'] = v,
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 520) {
            return Column(
              children: [
                productPicker(),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: quantityField()),
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: 'Quitar consumo',
                      onPressed: () => _quitarConsumo(index),
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                    ),
                  ],
                ),
              ],
            );
          }
          return Row(
            children: [
              Expanded(flex: 3, child: productPicker()),
              const SizedBox(width: 10),
              Expanded(child: quantityField()),
              const SizedBox(width: 6),
              IconButton(
                tooltip: 'Quitar consumo',
                onPressed: () => _quitarConsumo(index),
                icon: const Icon(Icons.delete_outline, color: Colors.red),
              ),
            ],
          );
        },
      ),
    );
  }

  Map<String, dynamic>? _buscarProductoPorId(int? id) {
    if (id == null) return null;
    for (final p in widget.productos) {
      if (int.tryParse(p['id'].toString()) == id) return p;
    }
    return null;
  }

  Future<Map<String, dynamic>?> _seleccionarProductoInventario(int? selectedId) {
    return showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _ProductoInventarioPickerDialog(
        productos: widget.productos,
        selectedId: selectedId,
      ),
    );
  }

  static double _parseCantidad(dynamic value) {
    if (value is num) return value.toDouble();
    final text = value?.toString().replaceAll(',', '.').replaceAll(RegExp(r'[^0-9.\-]'), '') ?? '';
    return double.tryParse(text) ?? 0;
  }

  static String _formatCantidad(dynamic value) {
    final n = _parseCantidad(value);
    if (n == n.roundToDouble()) return n.round().toString();
    return n.toStringAsFixed(3).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }
}


class _ProductoInventarioPickerDialog extends StatefulWidget {
  final List<Map<String, dynamic>> productos;
  final int? selectedId;

  const _ProductoInventarioPickerDialog({required this.productos, required this.selectedId});

  @override
  State<_ProductoInventarioPickerDialog> createState() => _ProductoInventarioPickerDialogState();
}

class _ProductoInventarioPickerDialogState extends State<_ProductoInventarioPickerDialog> {
  final TextEditingController _buscarCtrl = TextEditingController();
  String _buscar = '';

  @override
  void dispose() {
    _buscarCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtrados = widget.productos.where((p) {
      final q = _buscar.toLowerCase().trim();
      if (q.isEmpty) return true;
      return (p['nombre']?.toString().toLowerCase() ?? '').contains(q);
    }).toList();

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: AppResponsive.dialogInset(context),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: AppResponsive.dialogConstraints(context, maxWidth: 760),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: const Color(0xFFdd0330).withOpacity(0.10), borderRadius: BorderRadius.circular(14)),
                    child: const Icon(Icons.inventory_2_outlined, color: Color(0xFFdd0330)),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Seleccionar producto inventariable', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                        SizedBox(height: 3),
                        Text('Elige el producto base que se descuenta del stock universal.', style: TextStyle(fontSize: 12.5, color: Colors.black54)),
                      ],
                    ),
                  ),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _buscarCtrl,
                onChanged: (v) => setState(() => _buscar = v),
                decoration: InputDecoration(
                  hintText: 'Buscar producto base...',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: filtrados.isEmpty
                    ? const Center(child: Text('No hay productos para mostrar'))
                    : ListView.separated(
                        itemCount: filtrados.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final p = filtrados[i];
                          final id = int.tryParse(p['id'].toString());
                          final selected = id == widget.selectedId;
                          return ListTile(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            tileColor: selected ? const Color(0xFFdd0330).withOpacity(0.08) : Colors.grey.shade50,
                            leading: CircleAvatar(
                              backgroundColor: selected ? const Color(0xFFdd0330) : const Color(0xFF351116),
                              child: const Icon(Icons.inventory_2_outlined, color: Colors.white, size: 18),
                            ),
                            title: Text(p['nombre']?.toString() ?? 'Producto', style: const TextStyle(fontWeight: FontWeight.w700)),
                            subtitle: Text('Stock: ${p['stock'] ?? 0}'),
                            trailing: selected ? const Icon(Icons.check_circle, color: Color(0xFFdd0330)) : const Icon(Icons.chevron_right),
                            onTap: () => Navigator.pop(context, p),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
