import 'package:flutter/material.dart';
import 'package:restaurante_flor_de_liz_pos/core/responsive.dart';
import 'package:restaurante_flor_de_liz_pos/services/productos_service.dart';
import 'package:restaurante_flor_de_liz_pos/utils/currency_utils.dart';
import 'package:restaurante_flor_de_liz_pos/utils/image_selection_utils.dart';
import 'package:restaurante_flor_de_liz_pos/widgets/presentation_image_picker_card.dart';

class CrearProductoDialog extends StatefulWidget {
  final Map<String, dynamic>? producto;
  final List proveedores;
  final List categorias;

  const CrearProductoDialog({
    super.key,
    this.producto,
    required this.proveedores,
    required this.categorias,
  });

  @override
  State<CrearProductoDialog> createState() => _CrearProductoDialogState();
}

class _CrearProductoDialogState extends State<CrearProductoDialog> {
  static const Color _brand = Color(0xFFdd0330);
  static const Color _wine = Color(0xFF351116);

  final _nombreBaseCtrl = TextEditingController();
  final _codigoPresentacionCtrl = TextEditingController();
  final _nombrePresentacionCtrl = TextEditingController();
  final _precioCtrl = TextEditingController();
  final _precioCompraCtrl = TextEditingController();

  String? _proveedorId;
  String? _categoriaId;
  SelectedImage? _imagenSeleccionada;
  bool _guardando = false;
  bool _manejaEstados = true;

  final _service = ProductosService();

  bool get _esEdicion => widget.producto != null;

  @override
  void initState() {
    super.initState();
    if (_esEdicion) {
      final p = widget.producto!;
      _nombreBaseCtrl.text = (p['nombre_base'] ?? p['nombre'] ?? '').toString();
      _proveedorId = p['proveedor']?['id']?.toString();
      _manejaEstados = (int.tryParse((p['maneja_estados'] ?? 1).toString()) ?? 1) == 1;
    } else {
      _precioCompraCtrl.text = CurrencyUtils.formatControllerValue(0);
    }
  }

  @override
  void dispose() {
    _nombreBaseCtrl.dispose();
    _codigoPresentacionCtrl.dispose();
    _nombrePresentacionCtrl.dispose();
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
    if (_nombreBaseCtrl.text.trim().isEmpty || _proveedorId == null) {
      _mensaje('Completa nombre base y proveedor');
      return;
    }

    if (!_esEdicion) {
      if (_nombrePresentacionCtrl.text.trim().isEmpty || _precioCtrl.text.trim().isEmpty || _categoriaId == null) {
        _mensaje('Completa los datos de la presentación inicial');
        return;
      }
    }

    setState(() => _guardando = true);

    if (_esEdicion) {
      final ok = await _service.actualizarProducto(
        id: widget.producto!['id'],
        nombreBase: _nombreBaseCtrl.text.trim(),
        stock: widget.producto?['stock']?.toString() ?? '0',
        proveedorId: _proveedorId!,
        manejaEstados: _manejaEstados,
      );

      if (!mounted) return;
      setState(() => _guardando = false);

      if (ok) {
        Navigator.pop(context, true);
      } else {
        _mensaje('Error al guardar producto');
      }
      return;
    }

    final res = await _service.crearProducto(
      nombreBase: _nombreBaseCtrl.text.trim(),
      codigo: _codigoPresentacionCtrl.text.trim(),
      nombre: _nombrePresentacionCtrl.text.trim(),
      stock: '0',
      precio: CurrencyUtils.toDatabaseString(_precioCtrl.text),
      precioCompra: CurrencyUtils.toDatabaseString(_precioCompraCtrl.text),
      proveedorId: _proveedorId!,
      categoriaId: _categoriaId!,
      manejaEstados: _manejaEstados,
      imagen: _imagenSeleccionada?.file,
    );

    if (!mounted) return;
    setState(() => _guardando = false);

    if (res['success'] == true) {
      Navigator.pop(context, true);
    } else {
      _mensaje(res['error']?.toString() ?? 'Error al guardar producto');
    }
  }

  void _mensaje(String texto) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(texto), backgroundColor: Colors.red),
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
          maxWidth: _esEdicion ? 520 : 760,
        ),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _header(),
              const SizedBox(height: 16),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      _section(
                        icon: Icons.inventory_2_outlined,
                        title: 'Producto base / inventario',
                        subtitle: 'Controla inventario, proveedor y si la presentación pasa o no por cocina.',
                        child: Column(
                          children: [
                            _input(_nombreBaseCtrl, 'Nombre base inventariable'),
                            if (_esEdicion) _stockSoloLectura(widget.producto?['stock'] ?? 0) else _avisoStockInicial(),
                            _dropdown(
                              value: _proveedorId,
                              hint: 'Proveedor',
                              items: {for (var p in widget.proveedores) '${p['id']}': p['razon']},
                              onChanged: (v) => setState(() => _proveedorId = v),
                            ),
                            _selectorFlujoVenta(),
                          ],
                        ),
                      ),
                      if (!_esEdicion) ...[
                        const SizedBox(height: 14),
                        _section(
                          icon: Icons.sell_outlined,
                          title: 'Presentación inicial',
                          subtitle: 'Esta presentación sí maneja código, nombre para venta, precio, categoría POS e imagen.',
                          child: Column(
                            children: [
                              _responsiveFields([
                                _input(_codigoPresentacionCtrl, 'Código presentación'),
                                _input(_nombrePresentacionCtrl, 'Nombre presentación'),
                              ], flexes: const [1, 2]),
                              _responsiveFields([
                                _input(_precioCtrl, 'Precio venta', keyboard: TextInputType.number, money: true),
                                _input(_precioCompraCtrl, 'Costo estimado', keyboard: TextInputType.number, money: true),
                              ]),
                              _dropdown(
                                value: _categoriaId,
                                hint: 'Categoría POS',
                                items: {for (var c in widget.categorias) '${c['id']}': c['nombre']},
                                onChanged: (v) => setState(() => _categoriaId = v),
                              ),
                              PresentationImagePickerCard(
                                selectedFile: _imagenSeleccionada?.file,
                                selectedName: _imagenSeleccionada?.name,
                                selectedSize: _imagenSeleccionada?.formattedSize,
                                currentImageUrl: '',
                                onPick: _guardando ? null : _seleccionarImagen,
                                onClearSelection: _guardando
                                    ? null
                                    : () => setState(() => _imagenSeleccionada = null),
                                brandColor: _brand,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 430;
                  final cancel = OutlinedButton(
                    onPressed: _guardando ? null : () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                    child: const Text('Cancelar'),
                  );
                  final save = ElevatedButton.icon(
                    onPressed: _guardando ? null : _guardar,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _brand,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    icon: _guardando
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.save_outlined, size: 18),
                    label: Text(_guardando ? 'Guardando...' : (_esEdicion ? 'Guardar cambios' : 'Crear producto')),
                  );
                  return compact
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
        if (constraints.maxWidth < 540) {
          return Column(children: fields);
        }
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

  Widget _header() {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(color: _brand.withOpacity(0.10), borderRadius: BorderRadius.circular(15)),
          child: Icon(_esEdicion ? Icons.edit_outlined : Icons.add_business_outlined, color: _brand),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_esEdicion ? 'Editar producto base' : 'Crear producto con presentación', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
              const SizedBox(height: 3),
              Text(
                _esEdicion
                    ? 'El código, precio, categoría e imagen se editan desde Presentaciones.'
                    : 'Crea el producto inventariable y su primera presentación en un solo paso.',
                style: const TextStyle(color: Colors.black54, fontSize: 13),
              ),
            ],
          ),
        ),
        IconButton(onPressed: _guardando ? null : () => Navigator.pop(context), icon: const Icon(Icons.close)),
      ],
    );
  }

  Widget _section({required IconData icon, required String title, required String subtitle, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F8F9),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: _wine, size: 20),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            ],
          ),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(fontSize: 12.5, color: Colors.black54)),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _selectorFlujoVenta() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Text(
            'Flujo del producto',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final stacked = constraints.maxWidth < 540;
            final kitchen = _opcionFlujo(
              seleccionado: _manejaEstados,
              icono: Icons.soup_kitchen_outlined,
              titulo: 'Pasa por cocina',
              descripcion: 'Inicia en preparación y cocina lo finaliza.',
              onTap: () => setState(() => _manejaEstados = true),
            );
            final direct = _opcionFlujo(
              seleccionado: !_manejaEstados,
              icono: Icons.flash_on_rounded,
              titulo: 'Venta directa',
              descripcion: 'No pasa por cocina y queda finalizado automáticamente.',
              onTap: () => setState(() => _manejaEstados = false),
            );
            return stacked
                ? Column(children: [kitchen, const SizedBox(height: 10), direct])
                : Row(
                    children: [
                      Expanded(child: kitchen),
                      const SizedBox(width: 10),
                      Expanded(child: direct),
                    ],
                  );
          },
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _opcionFlujo({
    required bool seleccionado,
    required IconData icono,
    required String titulo,
    required String descripcion,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _guardando ? null : onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: seleccionado ? _brand.withOpacity(0.08) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: seleccionado ? _brand : Colors.grey.shade300,
              width: seleccionado ? 1.6 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: seleccionado ? _brand : const Color(0xFFF0ECEC),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  icono,
                  color: seleccionado ? Colors.white : _wine,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            titulo,
                            style: TextStyle(
                              color: seleccionado ? _wine : Colors.black87,
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                        Icon(
                          seleccionado ? Icons.check_circle : Icons.circle_outlined,
                          color: seleccionado ? _brand : Colors.black26,
                          size: 18,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      descripcion,
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 11.5,
                        height: 1.25,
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

  Widget _stockSoloLectura(dynamic stock) {
    final texto = _formatCantidad(stock);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          const Icon(Icons.inventory_2_outlined, size: 20, color: _brand),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Stock universal', style: TextStyle(fontSize: 12, color: Colors.black54)),
                Text(texto, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              ],
            ),
          ),
          const Tooltip(
            message: 'El stock se modifica solo con entradas, bajas o consumo de presentaciones.',
            child: Icon(Icons.lock_outline, size: 18, color: Colors.black45),
          ),
        ],
      ),
    );
  }

  Widget _avisoStockInicial() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _brand.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _brand.withOpacity(0.18)),
      ),
      child: const Row(
        children: [
          Icon(Icons.info_outline, size: 20, color: _brand),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'El stock inicial queda en 0. Para aumentar inventario usa Entradas a proveedor.',
              style: TextStyle(fontSize: 12.5, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  String _formatCantidad(dynamic value) {
    final n = value is num ? value.toDouble() : double.tryParse(value?.toString().replaceAll(',', '.') ?? '') ?? 0;
    if (n == n.roundToDouble()) return n.round().toString();
    return n.toStringAsFixed(3).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }

  Widget _input(TextEditingController c, String label, {TextInputType keyboard = TextInputType.text, bool money = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        keyboardType: money ? TextInputType.number : keyboard,
        inputFormatters: money ? const [ColombianCurrencyInputFormatter()] : null,
        decoration: InputDecoration(
          labelText: label,
          hintText: money ? '\$ 0' : null,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)),
        ),
      ),
    );
  }

  Widget _dropdown({required String? value, required String hint, required Map<String, String> items, required Function(String?) onChanged}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        value: value,
        decoration: InputDecoration(
          labelText: hint,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)),
        ),
        items: items.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
        onChanged: onChanged,
      ),
    );
  }
}
