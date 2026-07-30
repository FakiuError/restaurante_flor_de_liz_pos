import 'package:flutter/material.dart';
import 'package:restaurante_flor_de_liz_pos/core/responsive.dart';
import 'package:flutter/services.dart';
import 'package:restaurante_flor_de_liz_pos/services/productos_service.dart';
import 'package:restaurante_flor_de_liz_pos/utils/currency_utils.dart';

class CrearPlatilloDialog extends StatefulWidget {
  final List categorias;
  final Map<String, dynamic>? platillo;

  const CrearPlatilloDialog({
    super.key,
    required this.categorias,
    this.platillo,
  });

  @override
  State<CrearPlatilloDialog> createState() => _CrearPlatilloDialogState();
}

class _CrearPlatilloDialogState extends State<CrearPlatilloDialog> {
  static const Color _brand = Color(0xFFdd0330);
  static const Color _wine = Color(0xFF351116);

  final ProductosService _service = ProductosService();
  final _codigoCtrl = TextEditingController();
  final _nombreCtrl = TextEditingController();
  final _precioCtrl = TextEditingController();
  final _descripcionCtrl = TextEditingController();

  String? _categoriaId;
  bool _visiblePos = true;
  bool _activo = true;
  bool _cargandoPresentaciones = true;
  bool _guardando = false;

  List<Map<String, dynamic>> _presentaciones = [];
  final List<_PlatilloGrupoForm> _grupos = [];

  @override
  void initState() {
    super.initState();
    _cargarPresentaciones();
    if (widget.platillo != null) {
      _cargarPlatilloParaEditar(widget.platillo!);
    } else {
      _agregarGrupo(tipo: 'fijo', nombre: 'Componente fijo');
      _agregarGrupo(tipo: 'opciones', nombre: 'Opciones');
    }
  }

  void _cargarPlatilloParaEditar(Map<String, dynamic> p) {
    _codigoCtrl.text = p['codigo']?.toString() ?? '';
    _nombreCtrl.text = p['nombre']?.toString() ?? '';
    _precioCtrl.text = CurrencyUtils.formatControllerValue(p['precio']);
    _descripcionCtrl.text = p['descripcion']?.toString() ?? '';
    _categoriaId = (p['idCategoria'] ?? p['categoria']?['id'])?.toString();
    _visiblePos = p['visible_pos'].toString() == '1';
    _activo = p['estado'].toString() == '1';

    final grupos = List<Map<String, dynamic>>.from(p['grupos'] ?? []);
    for (final g in grupos) {
      final grupo = _PlatilloGrupoForm(
        tipo: g['tipo']?.toString() == 'fijo' ? 'fijo' : 'opciones',
        nombre: g['nombre']?.toString() ?? '',
      );
      grupo.obligatorio = g['obligatorio'].toString() == '1';
      grupo.maxSeleccion = int.tryParse(g['max_seleccion']?.toString() ?? '') ?? 1;
      grupo.opciones.clear();
      final opciones = List<Map<String, dynamic>>.from(g['opciones'] ?? []);
      for (final o in opciones) {
        final op = _PlatilloOpcionForm();
        op.idPresentacion = int.tryParse(o['id_presentacion']?.toString() ?? '');
        op.esDefault = o['es_default'].toString() == '1';
        op.precioExtraCtrl.text = CurrencyUtils.formatControllerValue(o['precio_extra']);
        grupo.opciones.add(op);
      }
      if (grupo.opciones.isEmpty) grupo.opciones.add(_PlatilloOpcionForm());
      _grupos.add(grupo);
    }
    if (_grupos.isEmpty) _agregarGrupo(tipo: 'opciones', nombre: 'Opciones');
  }

  @override
  void dispose() {
    _codigoCtrl.dispose();
    _nombreCtrl.dispose();
    _precioCtrl.dispose();
    _descripcionCtrl.dispose();
    for (final g in _grupos) {
      g.dispose();
    }
    super.dispose();
  }

  Future<void> _cargarPresentaciones() async {
    final data = await _service.obtenerTodasPresentaciones();
    if (!mounted) return;
    setState(() {
      _presentaciones = data;
      _cargandoPresentaciones = false;
    });
  }

  void _agregarGrupo({String tipo = 'opciones', String nombre = ''}) {
    final grupo = _PlatilloGrupoForm(tipo: tipo, nombre: nombre);
    grupo.opciones.add(_PlatilloOpcionForm());
    setState(() => _grupos.add(grupo));
  }

  void _quitarGrupo(int index) {
    if (_grupos.length == 1) {
      _mensaje('El platillo debe tener al menos un componente');
      return;
    }
    setState(() {
      _grupos[index].dispose();
      _grupos.removeAt(index);
    });
  }

  Future<void> _guardar() async {
    if (_guardando) return;

    if (_nombreCtrl.text.trim().isEmpty || _precioCtrl.text.trim().isEmpty || _categoriaId == null) {
      _mensaje('Completa nombre, precio base y categoría');
      return;
    }

    if (_grupos.isEmpty) {
      _mensaje('Agrega al menos un espacio del platillo');
      return;
    }

    final grupos = <Map<String, dynamic>>[];

    for (var i = 0; i < _grupos.length; i++) {
      final g = _grupos[i];
      final nombreGrupo = g.nombreCtrl.text.trim();
      if (nombreGrupo.isEmpty) {
        _mensaje('Todos los espacios deben tener nombre');
        return;
      }

      final opcionesValidas = g.opciones.where((o) => o.idPresentacion != null).toList();
      if (opcionesValidas.isEmpty) {
        _mensaje('El espacio "$nombreGrupo" debe tener al menos una presentación seleccionada');
        return;
      }

      final tipo = g.tipo;
      final obligatorio = tipo == 'fijo' ? true : g.obligatorio;
      final minSeleccion = tipo == 'fijo' ? 1 : (obligatorio ? 1 : 0);
      final maxSeleccion = tipo == 'fijo' ? 1 : g.maxSeleccion;

      grupos.add({
        'nombre': nombreGrupo,
        'tipo': tipo,
        'obligatorio': obligatorio ? 1 : 0,
        'min_seleccion': minSeleccion,
        'max_seleccion': maxSeleccion,
        'orden': i,
        'opciones': opcionesValidas.asMap().entries.map((entry) {
          final o = entry.value;
          return {
            'id_presentacion': o.idPresentacion,
            'precio_extra': CurrencyUtils.toDatabaseString(o.precioExtraCtrl.text),
            'es_default': tipo == 'fijo' || o.esDefault ? 1 : 0,
            'orden': entry.key,
          };
        }).toList(),
      });
    }

    setState(() => _guardando = true);

    final res = await _service.guardarPlatillo(
      id: widget.platillo?['id'] is int ? widget.platillo!['id'] : int.tryParse(widget.platillo?['id']?.toString() ?? ''),
      codigo: _codigoCtrl.text.trim(),
      nombre: _nombreCtrl.text.trim(),
      precio: CurrencyUtils.toDatabaseString(_precioCtrl.text),
      categoriaId: _categoriaId!,
      descripcion: _descripcionCtrl.text.trim(),
      visiblePos: _visiblePos,
      activo: _activo,
      grupos: grupos,
    );

    if (!mounted) return;
    setState(() => _guardando = false);

    if (res['success'] == true) {
      Navigator.pop(context, true);
    } else {
      _mensaje(res['error'] ?? 'No se pudo guardar el platillo');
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
        constraints: AppResponsive.dialogConstraints(context, maxWidth: 1040),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _header(),
              const SizedBox(height: 16),
              Expanded(
                child: _cargandoPresentaciones
                    ? const Center(child: CircularProgressIndicator())
                    : SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _datosPrincipales(),
                            const SizedBox(height: 16),
                            _explicacion(),
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 12,
                              runSpacing: 10,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              alignment: WrapAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Espacios y opciones del platillo',
                                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                                ),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    OutlinedButton.icon(
                                      onPressed: () => _agregarGrupo(tipo: 'fijo', nombre: 'Componente fijo'),
                                      icon: const Icon(Icons.lock_outline, size: 18),
                                      label: const Text('Agregar fijo'),
                                    ),
                                    ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(backgroundColor: _brand, foregroundColor: Colors.white),
                                      onPressed: () => _agregarGrupo(tipo: 'opciones', nombre: 'Opciones'),
                                      icon: const Icon(Icons.tune_rounded, size: 18),
                                      label: const Text('Agregar opciones'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            ...List.generate(_grupos.length, _buildGrupoCard),
                          ],
                        ),
                      ),
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) {
                  final cancel = OutlinedButton(
                    onPressed: _guardando ? null : () => Navigator.pop(context, false),
                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                    child: const Text('Cancelar'),
                  );
                  final save = ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _brand,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: _guardando ? null : _guardar,
                    icon: _guardando
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.save_outlined),
                    label: Text(_guardando ? 'Guardando...' : (widget.platillo == null ? 'Guardar platillo' : 'Guardar cambios')),
                  );
                  return constraints.maxWidth < 440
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

  Widget _header() {
    return Row(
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
              Text(widget.platillo == null ? 'Crear platillo configurable' : 'Editar platillo configurable', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
              const SizedBox(height: 3),
              const Text(
                'Construye desayunos, almuerzos o combos usando presentaciones existentes, sin depender de categorías internas.',
                style: TextStyle(color: Colors.black54, fontSize: 13),
              ),
            ],
          ),
        ),
        IconButton(onPressed: _guardando ? null : () => Navigator.pop(context, false), icon: const Icon(Icons.close)),
      ],
    );
  }

  Widget _datosPrincipales() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F8F9),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          _responsiveFields([
            _input(_codigoCtrl, 'Código'),
            _input(_nombreCtrl, 'Nombre del platillo'),
            _input(_precioCtrl, 'Precio base', money: true),
          ], flexes: const [1, 2, 1]),
          _responsiveFields([
            _dropdownCategoria(),
            _switchCard('Visible en POS', _visiblePos, (v) => setState(() => _visiblePos = v)),
            _switchCard('Activo', _activo, (v) => setState(() => _activo = v)),
          ], flexes: const [2, 1, 1]),
          TextField(
            controller: _descripcionCtrl,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: 'Descripción interna opcional',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _responsiveFields(List<Widget> fields, {List<int>? flexes}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 650) return Column(children: fields);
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

  Widget _explicacion() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: _wine.withOpacity(0.06),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _wine.withOpacity(0.10)),
      ),
      child: Row(
        children: const [
          Icon(Icons.info_outline, color: Color(0xFF351116), size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Usa “fijo” para componentes que siempre van en el platillo. Usa “opciones” para espacios donde el cliente elige, por ejemplo: Pollo guisado, Res asado o Verdura guisada.',
              style: TextStyle(fontSize: 12.8, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGrupoCard(int index) {
    final grupo = _grupos[index];
    final fijo = grupo.tipo == 'fijo';

    Widget nameField() => TextField(
      controller: grupo.nombreCtrl,
      decoration: InputDecoration(
        labelText: fijo ? 'Nombre del componente fijo' : 'Nombre del espacio de opciones',
        hintText: fijo ? 'Ej: Arroz incluido' : 'Ej: Proteína, bebida, acompañamiento',
        filled: true,
        fillColor: Colors.grey.shade50,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    Widget typeField() => DropdownButtonFormField<String>(
      value: grupo.tipo,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Tipo',
        filled: true,
        fillColor: Colors.grey.shade50,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      items: const [
        DropdownMenuItem(value: 'fijo', child: Text('Fijo')),
        DropdownMenuItem(value: 'opciones', child: Text('Opciones')),
      ],
      onChanged: (v) => setState(() {
        grupo.tipo = v ?? 'opciones';
        if (grupo.tipo == 'fijo' && grupo.opciones.length > 1) {
          grupo.opciones.removeRange(1, grupo.opciones.length);
        }
      }),
    );

    Widget maxField() => TextFormField(
      initialValue: grupo.maxSeleccion.toString(),
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(
        labelText: 'Máx.',
        filled: true,
        fillColor: Colors.grey.shade50,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onChanged: (v) => grupo.maxSeleccion = int.tryParse(v) ?? 1,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: fijo ? _brand.withOpacity(0.22) : Colors.grey.shade200),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 720;
              final icon = Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: (fijo ? _brand : _wine).withOpacity(0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(fijo ? Icons.lock_outline : Icons.tune_rounded, size: 18, color: fijo ? _brand : _wine),
              );
              final remove = IconButton(
                tooltip: 'Quitar espacio',
                onPressed: () => _quitarGrupo(index),
                icon: const Icon(Icons.delete_outline, color: Colors.red),
              );
              if (compact) {
                return Column(
                  children: [
                    Row(children: [icon, const SizedBox(width: 10), Expanded(child: nameField()), remove]),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: typeField()),
                        if (!fijo) ...[
                          const SizedBox(width: 10),
                          SizedBox(width: 100, child: maxField()),
                        ],
                      ],
                    ),
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  icon,
                  const SizedBox(width: 10),
                  Expanded(flex: 3, child: nameField()),
                  const SizedBox(width: 10),
                  SizedBox(width: 150, child: typeField()),
                  if (!fijo) ...[
                    const SizedBox(width: 10),
                    SizedBox(width: 112, child: maxField()),
                  ],
                  const SizedBox(width: 6),
                  remove,
                ],
              );
            },
          ),
          if (!fijo)
            Align(
              alignment: Alignment.centerLeft,
              child: CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                value: grupo.obligatorio,
                controlAffinity: ListTileControlAffinity.leading,
                onChanged: (v) => setState(() => grupo.obligatorio = v ?? true),
                title: const Text('Este espacio es obligatorio'),
              ),
            ),
          const SizedBox(height: 8),
          ...List.generate(grupo.opciones.length, (opcionIndex) => _buildOpcionRow(grupo, opcionIndex)),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: fijo && grupo.opciones.isNotEmpty
                  ? null
                  : () => setState(() => grupo.opciones.add(_PlatilloOpcionForm())),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(fijo ? 'El componente fijo usa una sola presentación' : 'Agregar opción'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOpcionRow(_PlatilloGrupoForm grupo, int opcionIndex) {
    final opcion = grupo.opciones[opcionIndex];
    final fijo = grupo.tipo == 'fijo';
    final presentacion = _buscarPresentacionPorId(opcion.idPresentacion);

    Widget presentationPicker() => InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () async {
        final seleccionada = await _seleccionarPresentacion(opcion.idPresentacion);
        if (seleccionada != null) {
          setState(() => opcion.idPresentacion = int.tryParse(seleccionada['id'].toString()));
        }
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: fijo ? 'Presentación fija' : 'Presentación disponible',
          filled: true,
          fillColor: Colors.grey.shade50,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          suffixIcon: const Icon(Icons.search_rounded),
        ),
        child: Text(
          presentacion == null
              ? 'Seleccionar presentación'
              : '${presentacion['nombre']}  ·  ${CurrencyUtils.formatCop(presentacion['precio'] ?? 0)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: presentacion == null ? Colors.black45 : Colors.black87,
            fontWeight: presentacion == null ? FontWeight.normal : FontWeight.w600,
          ),
        ),
      ),
    );

    Widget extraField() => TextField(
      controller: opcion.precioExtraCtrl,
      keyboardType: TextInputType.number,
      inputFormatters: const [ColombianCurrencyInputFormatter()],
      decoration: InputDecoration(
        labelText: 'Extra',
        hintText: '\$ 0',
        filled: true,
        fillColor: Colors.grey.shade50,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    Widget actions() => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!fijo)
          Tooltip(
            message: 'Opción sugerida por defecto',
            child: Checkbox(
              value: opcion.esDefault,
              onChanged: (v) => setState(() => opcion.esDefault = v ?? false),
            ),
          ),
        IconButton(
          tooltip: 'Quitar opción',
          onPressed: grupo.opciones.length == 1
              ? null
              : () => setState(() {
                    grupo.opciones[opcionIndex].dispose();
                    grupo.opciones.removeAt(opcionIndex);
                  }),
          icon: const Icon(Icons.close_rounded, color: Colors.red),
        ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 590) {
            return Column(
              children: [
                presentationPicker(),
                const SizedBox(height: 8),
                Row(children: [Expanded(child: extraField()), const SizedBox(width: 6), actions()]),
              ],
            );
          }
          return Row(
            children: [
              Expanded(flex: 4, child: presentationPicker()),
              const SizedBox(width: 10),
              Expanded(child: extraField()),
              const SizedBox(width: 8),
              actions(),
            ],
          );
        },
      ),
    );
  }

  Map<String, dynamic>? _buscarPresentacionPorId(int? id) {
    if (id == null) return null;
    for (final p in _presentaciones) {
      if (int.tryParse(p['id'].toString()) == id) return p;
    }
    return null;
  }

  Future<Map<String, dynamic>?> _seleccionarPresentacion(int? selectedId) {
    return showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _PresentacionPickerDialog(
        presentaciones: _presentaciones,
        selectedId: selectedId,
      ),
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
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)),
        ),
      ),
    );
  }

  Widget _dropdownCategoria() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        value: _categoriaId,
        decoration: InputDecoration(
          labelText: 'Categoría POS',
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)),
        ),
        items: widget.categorias
            .map((c) => DropdownMenuItem<String>(value: '${c['id']}', child: Text(c['nombre']?.toString() ?? 'Categoría')))
            .toList(),
        onChanged: (v) => setState(() => _categoriaId = v),
      ),
    );
  }

  Widget _switchCard(String title, bool value, ValueChanged<bool> onChanged) {
    return Container(
      height: 58,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600))),
          Switch(value: value, activeColor: _brand, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _PlatilloGrupoForm {
  final TextEditingController nombreCtrl;
  String tipo;
  bool obligatorio;
  int maxSeleccion;
  final List<_PlatilloOpcionForm> opciones = [];

  _PlatilloGrupoForm({required this.tipo, String nombre = ''})
      : nombreCtrl = TextEditingController(text: nombre),
        obligatorio = true,
        maxSeleccion = 1;

  void dispose() {
    nombreCtrl.dispose();
    for (final o in opciones) {
      o.dispose();
    }
  }
}

class _PlatilloOpcionForm {
  int? idPresentacion;
  bool esDefault = false;
  final TextEditingController precioExtraCtrl = TextEditingController();

  _PlatilloOpcionForm();

  void dispose() {
    precioExtraCtrl.dispose();
  }
}


class _PresentacionPickerDialog extends StatefulWidget {
  final List<Map<String, dynamic>> presentaciones;
  final int? selectedId;

  const _PresentacionPickerDialog({required this.presentaciones, required this.selectedId});

  @override
  State<_PresentacionPickerDialog> createState() => _PresentacionPickerDialogState();
}

class _PresentacionPickerDialogState extends State<_PresentacionPickerDialog> {
  final TextEditingController _buscarCtrl = TextEditingController();
  String _buscar = '';

  @override
  void dispose() {
    _buscarCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtradas = widget.presentaciones.where((p) {
      final q = _buscar.toLowerCase().trim();
      if (q.isEmpty) return true;
      return (p['nombre']?.toString().toLowerCase() ?? '').contains(q) ||
          (p['codigo']?.toString().toLowerCase() ?? '').contains(q) ||
          (p['producto_base_nombre']?.toString().toLowerCase() ?? '').contains(q);
    }).toList();

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: AppResponsive.dialogInset(context),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: AppResponsive.dialogConstraints(context, maxWidth: 820),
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
                    child: const Icon(Icons.sell_outlined, color: Color(0xFFdd0330)),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Seleccionar presentación', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                        SizedBox(height: 3),
                        Text('Elige la presentación que hará parte del platillo.', style: TextStyle(fontSize: 12.5, color: Colors.black54)),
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
                  hintText: 'Buscar presentación...',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: filtradas.isEmpty
                    ? const Center(child: Text('No hay presentaciones para mostrar'))
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          final columns = AppResponsive.gridColumns(
                            constraints.maxWidth,
                            minItemWidth: 220,
                            maxColumns: 3,
                            spacing: 10,
                          );
                          return GridView.builder(
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: columns,
                              mainAxisSpacing: 10,
                              crossAxisSpacing: 10,
                              childAspectRatio: columns == 1 ? 4.6 : 2.9,
                            ),
                        itemCount: filtradas.length,
                        itemBuilder: (_, i) {
                          final p = filtradas[i];
                          final id = int.tryParse(p['id'].toString());
                          final selected = id == widget.selectedId;
                          return InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => Navigator.pop(context, p),
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: selected ? const Color(0xFFdd0330).withOpacity(0.08) : Colors.grey.shade50,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: selected ? const Color(0xFFdd0330) : Colors.grey.shade200),
                              ),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 18,
                                    backgroundColor: selected ? const Color(0xFFdd0330) : const Color(0xFF351116),
                                    child: const Icon(Icons.sell_outlined, color: Colors.white, size: 17),
                                  ),
                                  const SizedBox(width: 9),
                                  Expanded(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(p['nombre']?.toString() ?? 'Presentación', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                                        Text(CurrencyUtils.formatCop(p['precio'] ?? 0), style: const TextStyle(fontSize: 11.5, color: Colors.black54)),
                                      ],
                                    ),
                                  ),
                                  if (selected) const Icon(Icons.check_circle, color: Color(0xFFdd0330), size: 18),
                                ],
                              ),
                            ),
                          );
                            },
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
