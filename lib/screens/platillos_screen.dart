import 'package:flutter/material.dart';
import 'package:restaurante_flor_de_liz_pos/core/responsive.dart';
import 'package:restaurante_flor_de_liz_pos/screens/dialog/crear_platillo_dialog.dart';
import 'package:restaurante_flor_de_liz_pos/services/productos_service.dart';
import 'package:restaurante_flor_de_liz_pos/utils/currency_utils.dart';

class PlatillosScreen extends StatefulWidget {
  const PlatillosScreen({super.key});

  @override
  State<PlatillosScreen> createState() => _PlatillosScreenState();
}

class _PlatillosScreenState extends State<PlatillosScreen> {
  static const Color _brand = Color(0xFFdd0330);
  static const Color _wine = Color(0xFF351116);

  final ProductosService _service = ProductosService();
  final TextEditingController _buscarCtrl = TextEditingController();

  List<Map<String, dynamic>> _platillos = [];
  List<Map<String, dynamic>> _categorias = [];
  bool _cargando = true;
  String _buscar = '';
  String _estado = '1';

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _buscarCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() => _cargando = true);
    final cats = await _service.obtenerCategorias();
    final platillos = await _service.obtenerPlatillos(buscar: _buscar, estado: _estado);
    if (!mounted) return;
    setState(() {
      _categorias = cats;
      _platillos = platillos;
      _cargando = false;
    });
  }

  Future<void> _abrirFormulario([Map<String, dynamic>? platillo]) async {
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => CrearPlatilloDialog(
        categorias: _categorias,
        platillo: platillo,
      ),
    );

    if (ok == true) {
      await _cargar();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(platillo == null ? 'Platillo creado correctamente' : 'Platillo actualizado correctamente'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => Padding(
        padding: AppResponsive.pagePaddingFor(constraints.maxWidth),
        child: Column(
          children: [
            _topBar(),
            SizedBox(height: AppResponsive.gapFor(constraints.maxWidth)),
            Expanded(
              child: ResponsiveDataArea(
                minWidth: 930,
                header: _header(),
                footer: const SizedBox.shrink(),
                body: _cargando
                    ? const Center(child: CircularProgressIndicator())
                    : _platillos.isEmpty
                        ? _emptyState()
                        : ListView.separated(
                            itemCount: _platillos.length,
                            separatorBuilder: (_, __) => const Divider(height: 1),
                            itemBuilder: (_, i) => _row(_platillos[i]),
                          ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _topBar() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 700;
        return Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: compact ? constraints.maxWidth : constraints.maxWidth - 390,
              child: TextField(
                controller: _buscarCtrl,
                onChanged: (v) {
                  _buscar = v;
                  _cargar();
                },
                decoration: InputDecoration(
                  hintText: 'Buscar platillos...',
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
                  DropdownMenuItem(value: '0', child: Text('Inactivos')),
                  DropdownMenuItem(value: '', child: Text('Todos')),
                ],
                onChanged: (v) {
                  _estado = v ?? '1';
                  _cargar();
                },
              ),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _brand,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => _abrirFormulario(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Nuevo platillo'),
            ),
          ],
        );
      },
    );
  }

  Widget _header() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          _HeaderCell('Código'),
          _HeaderCell('Platillo'),
          _HeaderCell('Categoría POS'),
          _HeaderCell('Precio base'),
          _HeaderCell('Espacios'),
          _HeaderCell('Estado'),
          SizedBox(width: 110),
        ],
      ),
    );
  }

  Widget _row(Map<String, dynamic> p) {
    final activo = p['estado'].toString() == '1';
    final grupos = List<Map<String, dynamic>>.from(p['grupos'] ?? []);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          _Cell(p['codigo']?.toString() ?? '—'),
          _Cell(p['nombre']?.toString() ?? '—'),
          _Cell(p['categoria_nombre']?.toString() ?? '—'),
          _Cell(CurrencyUtils.formatCop(p['precio'] ?? 0)),
          _Cell('${grupos.length}'),
          _Cell(activo ? 'Activo' : 'Inactivo', color: activo ? Colors.green : Colors.red),
          SizedBox(
            width: 110,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'Editar platillo',
                  icon: const Icon(Icons.edit_outlined, color: Colors.amber, size: 19),
                  onPressed: () => _abrirFormulario(p),
                ),
                IconButton(
                  tooltip: 'Ver estructura',
                  icon: const Icon(Icons.account_tree_outlined, color: _wine, size: 19),
                  onPressed: () => _verEstructura(p),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _verEstructura(Map<String, dynamic> p) {
    final grupos = List<Map<String, dynamic>>.from(p['grupos'] ?? []);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        insetPadding: AppResponsive.dialogInset(context),
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(p['nombre']?.toString() ?? 'Platillo'),
        content: ConstrainedBox(
          constraints: AppResponsive.dialogConstraints(context, maxWidth: 520),
          child: grupos.isEmpty
              ? const Text('Este platillo no tiene espacios configurados.')
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: grupos.map((g) {
                    final opciones = List<Map<String, dynamic>>.from(g['opciones'] ?? []);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(g['nombre']?.toString() ?? 'Espacio', style: const TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text(opciones.map((o) => o['presentacion_nombre'] ?? o['nombre_snapshot'] ?? 'Opción').join(' · '), style: const TextStyle(color: Colors.black54)),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cerrar')),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.restaurant_menu_rounded, size: 54, color: Colors.grey.shade400),
          const SizedBox(height: 10),
          const Text('No hay platillos para mostrar', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          const Text('Crea desayunos, almuerzos o combos usando presentaciones.', style: TextStyle(color: Colors.black54)),
        ],
      ),
    );
  }
}

class _HeaderCell extends StatelessWidget {
  final String text;
  const _HeaderCell(this.text);

  @override
  Widget build(BuildContext context) {
    return Expanded(child: Text(text, style: const TextStyle(fontWeight: FontWeight.bold)));
  }
}

class _Cell extends StatelessWidget {
  final String text;
  final Color? color;
  const _Cell(this.text, {this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: color ?? Colors.black87, fontWeight: color != null ? FontWeight.w700 : FontWeight.normal),
      ),
    );
  }
}
