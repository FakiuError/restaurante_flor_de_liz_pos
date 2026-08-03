import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:restaurante_flor_de_liz_pos/utils/currency_utils.dart';
import 'package:restaurante_flor_de_liz_pos/core/responsive.dart';
import 'package:restaurante_flor_de_liz_pos/utils/image_url_utils.dart';

class ProductosGridWidget extends StatefulWidget {
  final Function(Map<String, dynamic>) onProductoSeleccionado;
  final bool soloPresentaciones;
  final bool soloPlatillos;
  final String hintBuscar;

  const ProductosGridWidget({
    super.key,
    required this.onProductoSeleccionado,
    this.soloPresentaciones = false,
    this.soloPlatillos = false,
    this.hintBuscar = 'Buscar presentación o platillo...',
  });

  @override
  State<ProductosGridWidget> createState() => _ProductosGridWidgetState();
}

class _ProductosGridWidgetState extends State<ProductosGridWidget>
    with SingleTickerProviderStateMixin {
  static const String apiUrl =
      'http://200.7.100.146/api-restaurante_flor_de_liz/pos/productos/obtener_productos_pos.php';

  static const Color _brand = Color(0xFFE4002B);
  static const Color _wine = Color(0xFF351116);
  static const Color _softBg = Color(0xFFF7F4F3);

  List<Map<String, dynamic>> productos = [];
  List<Map<String, dynamic>> categorias = [];

  String categoriaSeleccionada = '';
  bool loading = true;

  final ScrollController scrollController = ScrollController();
  final TextEditingController buscarController = TextEditingController();

  @override
  void initState() {
    super.initState();
    cargarProductos();
  }

  @override
  void dispose() {
    scrollController.dispose();
    buscarController.dispose();
    super.dispose();
  }

  Future<void> cargarProductos() async {
    if (mounted) {
      setState(() {
        loading = true;
      });
    }

    final uri = Uri.parse(apiUrl).replace(queryParameters: {
      'buscar': buscarController.text,
      'categoria': categoriaSeleccionada,
      if (widget.soloPresentaciones) 'solo_presentaciones': '1',
      if (widget.soloPlatillos) 'solo_platillos': '1',
    });

    try {
      final response = await http.get(uri);

      if (response.statusCode == 200 && response.body.isNotEmpty) {
        final data = jsonDecode(response.body);

        if (data['success'] == true) {
          final items = List<Map<String, dynamic>>.from(data['productos'] ?? []);

          // El catálogo del POS trabaja únicamente con presentaciones y
          // platillos. Se ignora cualquier registro legado de producto base
          // que pudiera llegar desde una versión anterior del endpoint.
          productos = items.where((item) {
            final tipo = item['tipo_item']?.toString();
            return tipo == 'presentacion' || tipo == 'platillo';
          }).toList();

          categorias = List<Map<String, dynamic>>.from(data['categorias'] ?? []);
        }
      }
    } catch (_) {
      productos = [];
    }

    if (mounted) {
      setState(() {
        loading = false;
      });
    }
  }

  int _toInt(dynamic value, {int defaultValue = 0}) {
    if (value == null) return defaultValue;
    if (value is int) return value;
    return int.tryParse(value.toString()) ?? defaultValue;
  }

  double _toDouble(dynamic value, {double defaultValue = 0}) {
    if (value == null) return defaultValue;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    return double.tryParse(value.toString()) ?? defaultValue;
  }

  String _imageUrl(Map<String, dynamic> p) {
    return ImageUrlUtils.resolve(p['url_imagen']);
  }

  bool _esPlatillo(Map<String, dynamic> p) => p['tipo_item'] == 'platillo';

  bool _platilloTieneConfigurables(Map<String, dynamic> platillo) {
    final grupos = List<Map<String, dynamic>>.from(platillo['grupos'] ?? []);
    return grupos.any((g) => (g['tipo'] ?? 'opciones').toString() != 'fijo');
  }

  List<Map<String, dynamic>> _opcionesFijasPlatillo(Map<String, dynamic> platillo) {
    final grupos = List<Map<String, dynamic>>.from(platillo['grupos'] ?? []);
    final seleccionadas = <Map<String, dynamic>>[];

    for (final grupo in grupos) {
      final opciones = List<Map<String, dynamic>>.from(grupo['opciones'] ?? []);
      if (opciones.isEmpty) continue;

      final defaultIndex = opciones.indexWhere((o) => _toInt(o['es_default']) == 1);
      final opcion = opciones[defaultIndex >= 0 ? defaultIndex : 0];

      seleccionadas.add(_opcionSeleccionadaPayload(grupo, opcion));
    }

    return seleccionadas;
  }

  Map<String, dynamic> _opcionSeleccionadaPayload(
    Map<String, dynamic> grupo,
    Map<String, dynamic> opcion,
  ) {
    return {
      'id_grupo': _toInt(grupo['id']),
      'id_opcion': _toInt(opcion['id_opcion'] ?? opcion['id']),
      'id_presentacion': _toInt(opcion['id_presentacion']),
      'nombre_grupo': grupo['nombre']?.toString() ?? '',
      'nombre_opcion': opcion['presentacion_nombre']?.toString().isNotEmpty == true
          ? opcion['presentacion_nombre'].toString()
          : (opcion['nombre'] ?? opcion['nombre_snapshot'] ?? '').toString(),
      'precio_extra': _toDouble(opcion['precio_extra']),
      'cantidad': 1.0,
    };
  }

  Future<void> _seleccionarItem(Map<String, dynamic> item) async {
    if (!_esPlatillo(item)) {
      final presentacion = Map<String, dynamic>.from(item);
      presentacion['tipo_item'] = 'presentacion';
      presentacion['id_presentacion'] = _toInt(item['id_presentacion'] ?? item['id']);
      presentacion['id_producto'] = _toInt(item['id_producto'] ?? item['id_producto_base']);
      widget.onProductoSeleccionado(presentacion);
      return;
    }

    final platillo = Map<String, dynamic>.from(item);
    platillo['tipo_item'] = 'platillo';
    platillo['id_platillo'] = _toInt(item['id_platillo'] ?? item['id']);

    if (!_platilloTieneConfigurables(platillo)) {
      final opciones = _opcionesFijasPlatillo(platillo);
      final extras = opciones.fold<double>(
        0,
        (sum, o) => sum + _toDouble(o['precio_extra']),
      );
      platillo['opciones'] = opciones;
      platillo['precio_base'] = _toDouble(platillo['precio']);
      platillo['precio'] = _toDouble(platillo['precio']) + extras;
      widget.onProductoSeleccionado(platillo);
      return;
    }

    final configurado = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ConfigurarPlatilloDialog(
        platillo: platillo,
      ),
    );

    if (configurado != null) {
      widget.onProductoSeleccionado(configurado);
    }
  }

  Widget skeletonCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Column(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(height: 12, width: 90, color: Colors.grey.shade300),
          const SizedBox(height: 8),
          Container(height: 10, width: 50, color: Colors.grey.shade300),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  Widget productoCard(Map<String, dynamic> p) {
    final imageUrl = _imageUrl(p);
    final esPlatillo = _esPlatillo(p);
    final tieneConfig = esPlatillo && _platilloTieneConfigurables(p);
    final ventaDirecta = !esPlatillo && _toInt(p['maneja_estados'], defaultValue: 1) == 0;

    return _HoverWidget(
      builder: (hovering) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          transform: hovering ? (Matrix4.identity()..scale(1.035)) : Matrix4.identity(),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _seleccionarItem(p),
              child: Card(
                elevation: hovering ? 7 : 2,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: esPlatillo ? _brand.withOpacity(0.22) : Colors.grey.shade200,
                  ),
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: ClipRRect(
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                              child: imageUrl.isEmpty
                                  ? Container(
                                      width: double.infinity,
                                      color: _softBg,
                                      child: Icon(
                                        esPlatillo ? Icons.restaurant_menu_rounded : Icons.fastfood_rounded,
                                        size: 42,
                                        color: esPlatillo ? _brand : Colors.grey,
                                      ),
                                    )
                                  : CachedNetworkImage(
                                      imageUrl: imageUrl,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                      placeholder: (_, __) => Container(color: Colors.grey.shade200),
                                      errorWidget: (_, __, ___) => Icon(
                                        esPlatillo ? Icons.restaurant_menu_rounded : Icons.fastfood_rounded,
                                        size: 42,
                                        color: esPlatillo ? _brand : Colors.grey,
                                      ),
                                    ),
                            ),
                          ),
                          Positioned(
                            top: 8,
                            left: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: esPlatillo ? _wine : Colors.black.withOpacity(0.58),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                esPlatillo ? (tieneConfig ? 'Configurable' : 'Platillo') : 'Presentación',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          if (ventaDirecta)
                            Positioned(
                              top: 8,
                              right: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.green.shade700,
                                  borderRadius: BorderRadius.circular(999),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x26000000),
                                      blurRadius: 6,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.flash_on_rounded, color: Colors.white, size: 11),
                                    SizedBox(width: 3),
                                    Text(
                                      'Directo',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                      child: Text(
                        p['nombre']?.toString() ?? '',
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    Text(
                      CurrencyUtils.formatCop(p['precio']),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: esPlatillo ? _brand : Colors.green.shade700,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: TextField(
              controller: buscarController,
              decoration: InputDecoration(
                hintText: widget.hintBuscar,
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: Colors.grey.shade200),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: Colors.grey.shade200),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _brand),
                ),
              ),
              onChanged: (_) => cargarProductos(),
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final columns = AppResponsive.gridColumns(
                  constraints.maxWidth,
                  minItemWidth: constraints.maxWidth < 700 ? 132 : 148,
                  minColumns: 2,
                  maxColumns: 6,
                  spacing: 10,
                );
                final aspect = columns >= 5
                    ? 0.82
                    : columns == 4
                        ? 0.86
                        : columns == 3
                            ? 0.92
                            : 1.0;
                final delegate = SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: aspect,
                );

                if (loading) {
                  return GridView.builder(
                    padding: const EdgeInsets.all(10),
                    gridDelegate: delegate,
                    itemCount: columns * 2,
                    itemBuilder: (_, __) => skeletonCard(),
                  );
                }

                if (productos.isEmpty) {
                  return const Center(
                    child: Text('No hay presentaciones o platillos disponibles'),
                  );
                }

                return GridView.builder(
                  controller: scrollController,
                  padding: const EdgeInsets.all(10),
                  gridDelegate: delegate,
                  itemCount: productos.length,
                  itemBuilder: (context, index) {
                    final p = productos[index];
                    return AnimatedOpacity(
                      opacity: 1,
                      duration: Duration(milliseconds: 200 + (index * 10)),
                      child: productoCard(p),
                    );
                  },
                );
              },
            ),
          ),
          Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: categorias.length + 1,
              itemBuilder: (context, index) {
                final bool isAll = index == 0;
                final c = isAll ? {'id': '', 'nombre': 'Todos'} : categorias[index - 1];
                final selected = categoriaSeleccionada == c['id'].toString();

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 11),
                  child: ChoiceChip(
                    label: Text(c['nombre'].toString()),
                    selected: selected,
                    selectedColor: _brand.withOpacity(0.16),
                    labelStyle: TextStyle(
                      color: selected ? _wine : Colors.black87,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    ),
                    onSelected: (_) {
                      setState(() {
                        categoriaSeleccionada = c['id'].toString();
                      });
                      cargarProductos();
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfigurarPlatilloDialog extends StatefulWidget {
  final Map<String, dynamic> platillo;
  const _ConfigurarPlatilloDialog({
    required this.platillo,
  });

  @override
  State<_ConfigurarPlatilloDialog> createState() => _ConfigurarPlatilloDialogState();
}

class _ConfigurarPlatilloDialogState extends State<_ConfigurarPlatilloDialog> {
  static const Color _brand = Color(0xFFE4002B);
  static const Color _wine = Color(0xFF351116);
  static const Color _softBg = Color(0xFFF7F4F3);

  final Map<int, List<Map<String, dynamic>>> _selecciones = {};

  @override
  void initState() {
    super.initState();
    _preseleccionarDefaults();
  }

  int _toInt(dynamic value, {int defaultValue = 0}) {
    if (value == null) return defaultValue;
    if (value is int) return value;
    return int.tryParse(value.toString()) ?? defaultValue;
  }

  double _toDouble(dynamic value, {double defaultValue = 0}) {
    if (value == null) return defaultValue;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    return double.tryParse(value.toString()) ?? defaultValue;
  }

  List<Map<String, dynamic>> get _grupos {
    return List<Map<String, dynamic>>.from(widget.platillo['grupos'] ?? []);
  }

  void _preseleccionarDefaults() {
    for (final grupo in _grupos) {
      final idGrupo = _toInt(grupo['id']);
      final tipo = (grupo['tipo'] ?? 'opciones').toString();
      final opciones = List<Map<String, dynamic>>.from(grupo['opciones'] ?? []);
      if (opciones.isEmpty) continue;

      if (tipo == 'fijo') {
        _selecciones[idGrupo] = [opciones.first];
        continue;
      }

      final defaults = opciones.where((o) => _toInt(o['es_default']) == 1).toList();
      if (defaults.isNotEmpty) {
        final max = _toInt(grupo['max_seleccion'], defaultValue: 1);
        _selecciones[idGrupo] = defaults.take(max).toList();
      }
    }
  }

  String _imageUrl(Map<String, dynamic> p) {
    return ImageUrlUtils.resolve(p['url_imagen']);
  }

  bool _isSelected(int idGrupo, Map<String, dynamic> opcion) {
    final idOpcion = _toInt(opcion['id_opcion'] ?? opcion['id']);
    return (_selecciones[idGrupo] ?? []).any((o) => _toInt(o['id_opcion'] ?? o['id']) == idOpcion);
  }

  void _toggleOpcion(Map<String, dynamic> grupo, Map<String, dynamic> opcion) {
    final idGrupo = _toInt(grupo['id']);
    final tipo = (grupo['tipo'] ?? 'opciones').toString();
    if (tipo == 'fijo') return;

    final max = _toInt(grupo['max_seleccion'], defaultValue: 1);
    final actuales = List<Map<String, dynamic>>.from(_selecciones[idGrupo] ?? []);
    final idOpcion = _toInt(opcion['id_opcion'] ?? opcion['id']);
    final index = actuales.indexWhere((o) => _toInt(o['id_opcion'] ?? o['id']) == idOpcion);

    setState(() {
      if (index >= 0) {
        actuales.removeAt(index);
      } else {
        if (max <= 1) {
          actuales
            ..clear()
            ..add(opcion);
        } else if (actuales.length < max) {
          actuales.add(opcion);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Solo puedes seleccionar $max opción(es) en ${grupo['nombre']}'),
              backgroundColor: Colors.orange.shade700,
            ),
          );
        }
      }
      _selecciones[idGrupo] = actuales;
    });
  }

  bool _validar() {
    for (final grupo in _grupos) {
      final idGrupo = _toInt(grupo['id']);
      final obligatorio = _toInt(grupo['obligatorio'], defaultValue: 1) == 1;
      final min = _toInt(grupo['min_seleccion'], defaultValue: obligatorio ? 1 : 0);
      final seleccionadas = _selecciones[idGrupo] ?? [];

      if (obligatorio && seleccionadas.length < min) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Selecciona al menos $min opción(es) en ${grupo['nombre']}'),
            backgroundColor: Colors.red,
          ),
        );
        return false;
      }
    }
    return true;
  }

  Map<String, dynamic> _opcionPayload(Map<String, dynamic> grupo, Map<String, dynamic> opcion) {
    return {
      'id_grupo': _toInt(grupo['id']),
      'id_opcion': _toInt(opcion['id_opcion'] ?? opcion['id']),
      'id_presentacion': _toInt(opcion['id_presentacion']),
      'nombre_grupo': grupo['nombre']?.toString() ?? '',
      'nombre_opcion': opcion['presentacion_nombre']?.toString().isNotEmpty == true
          ? opcion['presentacion_nombre'].toString()
          : (opcion['nombre'] ?? opcion['nombre_snapshot'] ?? '').toString(),
      'precio_extra': _toDouble(opcion['precio_extra']),
      'cantidad': 1.0,
    };
  }

  void _confirmar() {
    if (!_validar()) return;

    final opciones = <Map<String, dynamic>>[];
    double extras = 0;

    for (final grupo in _grupos) {
      final idGrupo = _toInt(grupo['id']);
      for (final opcion in _selecciones[idGrupo] ?? []) {
        final payload = _opcionPayload(grupo, opcion);
        opciones.add(payload);
        extras += _toDouble(payload['precio_extra']);
      }
    }

    final platillo = Map<String, dynamic>.from(widget.platillo);
    platillo['tipo_item'] = 'platillo';
    platillo['id_platillo'] = _toInt(widget.platillo['id_platillo'] ?? widget.platillo['id']);
    platillo['precio'] = _toDouble(widget.platillo['precio']) + extras;
    platillo['precio_base'] = _toDouble(widget.platillo['precio']);
    platillo['opciones'] = opciones;

    Navigator.pop(context, platillo);
  }

  @override
  Widget build(BuildContext context) {
    final nombre = widget.platillo['nombre']?.toString() ?? 'Platillo';
    final precioBase = _toDouble(widget.platillo['precio']);

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: AppResponsive.dialogInset(context),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: AppResponsive.dialogConstraints(context, maxWidth: 1040),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: _brand.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.restaurant_menu_rounded, color: _brand),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nombre,
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Configura las opciones del platillo. Precio base: ${CurrencyUtils.formatCop(precioBase)}',
                          style: const TextStyle(color: Colors.black54, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.separated(
                  itemCount: _grupos.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (_, index) {
                    final grupo = _grupos[index];
                    final opciones = List<Map<String, dynamic>>.from(grupo['opciones'] ?? []);
                    final tipo = (grupo['tipo'] ?? 'opciones').toString();
                    final max = _toInt(grupo['max_seleccion'], defaultValue: 1);

                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _softBg,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  grupo['nombre']?.toString() ?? 'Opciones',
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                                decoration: BoxDecoration(
                                  color: tipo == 'fijo' ? Colors.black87 : _wine,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  tipo == 'fijo' ? 'Fijo' : 'Máx. $max',
                                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final columns = AppResponsive.gridColumns(
                                constraints.maxWidth,
                                minItemWidth: 210,
                                minColumns: 1,
                                maxColumns: 4,
                                spacing: 10,
                              );
                              return GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: columns,
                                  crossAxisSpacing: 10,
                                  mainAxisSpacing: 10,
                                  childAspectRatio: columns == 1 ? 2.9 : 1.28,
                                ),
                                itemCount: opciones.length,
                                itemBuilder: (_, i) {
                              final opcion = opciones[i];
                              final selected = _isSelected(_toInt(grupo['id']), opcion);
                              final imageUrl = _imageUrl(opcion);
                              final extra = _toDouble(opcion['precio_extra']);

                              return InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () => _toggleOpcion(grupo, opcion),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  decoration: BoxDecoration(
                                    color: selected ? _brand.withOpacity(0.10) : Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: selected ? _brand : Colors.grey.shade200,
                                      width: selected ? 1.7 : 1,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      ClipRRect(
                                        borderRadius: const BorderRadius.horizontal(left: Radius.circular(16)),
                                        child: SizedBox(
                                          width: 74,
                                          height: double.infinity,
                                          child: imageUrl.isEmpty
                                              ? Container(
                                                  color: Colors.white,
                                                  child: Icon(Icons.fastfood_rounded, color: selected ? _brand : Colors.grey),
                                                )
                                              : CachedNetworkImage(
                                                  imageUrl: imageUrl,
                                                  fit: BoxFit.cover,
                                                  placeholder: (_, __) => Container(color: Colors.grey.shade200),
                                                  errorWidget: (_, __, ___) => Icon(Icons.fastfood_rounded, color: selected ? _brand : Colors.grey),
                                                ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.all(8),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                opcion['presentacion_nombre']?.toString().isNotEmpty == true
                                                    ? opcion['presentacion_nombre'].toString()
                                                    : (opcion['nombre'] ?? opcion['nombre_snapshot'] ?? '').toString(),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                                              ),
                                              const SizedBox(height: 5),
                                              Text(
                                                extra > 0 ? '+ ${CurrencyUtils.formatCop(extra)}' : 'Sin extra',
                                                style: TextStyle(
                                                  color: extra > 0 ? _brand : Colors.black54,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      if (selected)
                                        const Padding(
                                          padding: EdgeInsets.only(right: 8),
                                          child: Icon(Icons.check_circle, color: _brand, size: 20),
                                        ),
                                    ],
                                  ),
                                ),
                              );
                                },
                              );
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _brand,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: _confirmar,
                      icon: const Icon(Icons.add_shopping_cart_rounded),
                      label: const Text('Agregar platillo'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HoverWidget extends StatefulWidget {
  final Widget Function(bool hovering) builder;

  const _HoverWidget({required this.builder});

  @override
  State<_HoverWidget> createState() => _HoverWidgetState();
}

class _HoverWidgetState extends State<_HoverWidget> {
  bool hovering = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => hovering = true),
      onExit: (_) => setState(() => hovering = false),
      child: widget.builder(hovering),
    );
  }
}
