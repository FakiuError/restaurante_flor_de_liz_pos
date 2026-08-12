import 'package:flutter/material.dart';

Future<String?> mostrarCrearVitrinaDialog(BuildContext context) {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _CrearVitrinaDialog(),
  );
}

class _CrearVitrinaDialog extends StatefulWidget {
  const _CrearVitrinaDialog();

  @override
  State<_CrearVitrinaDialog> createState() => _CrearVitrinaDialogState();
}

class _CrearVitrinaDialogState extends State<_CrearVitrinaDialog> {
  static const Color _brandRed = Color(0xFFE90032);
  static const Color _brandDark = Color(0xFF351116);
  static const Color _surface = Color(0xFFF8F4F4);

  final TextEditingController _nombreController = TextEditingController();
  final Set<String> _rasgosSeleccionados = <String>{};
  final Set<String> _coloresSeleccionados = <String>{};

  bool _nombreEditadoManualmente = false;
  String _ultimaSugerencia = '';

  static const List<String> _prendas = [
    'Camisa',
    'Camiseta',
    'Blusa',
    'Pantalón',
    'Jean',
    'Falda',
    'Vestido',
    'Chaqueta',
    'Saco',
    'Buzo',
    'Sudadera',
    'Short',
    'Uniforme',
    'Sombrero',
    'Gorra',
  ];

  static const List<String> _accesorios = [
    'Gafas',
    'Bolso',
    'Mochila',
    'Bufanda',
    'Tapabocas',
    'Audífonos',
    'Paraguas',
    'Casco',
    'Coche de bebé',
  ];

  static const List<String> _apariencia = [
    'Cabello largo',
    'Cabello corto',
    'Cabello rizado',
    'Cabello liso',
    'Cabello recogido',
    'Cabello teñido',
    'Barba',
    'Bigote',
    'Calvo',
  ];

  static const List<String> _referenciasAdicionales = [
    'Con bebé',
    'Con niño',
    'Adulto mayor',
    'Con mascota',
    'Silla de ruedas',
    'Muletas',
    'Mesa alta',
    'Cerca de caja',
    'Cerca de entrada',
  ];

  static const Map<String, Color> _colores = {
    'Negro': Color(0xFF222222),
    'Blanco': Color(0xFFF4F4F4),
    'Gris': Color(0xFF8A8A8A),
    'Rojo': Color(0xFFE53935),
    'Vinotinto': Color(0xFF7B1E2B),
    'Rosado': Color(0xFFF48FB1),
    'Naranja': Color(0xFFFB8C00),
    'Amarillo': Color(0xFFFBC02D),
    'Verde': Color(0xFF43A047),
    'Turquesa': Color(0xFF00A6A6),
    'Azul': Color(0xFF1E88E5),
    'Morado': Color(0xFF7E57C2),
    'Café': Color(0xFF795548),
    'Beige': Color(0xFFD8C3A5),
    'Dorado': Color(0xFFD4A017),
    'Plateado': Color(0xFFB0BEC5),
  };

  @override
  void dispose() {
    _nombreController.dispose();
    super.dispose();
  }

  String _construirSugerencia() {
    final rasgos = _rasgosSeleccionados.toList();
    final colores = _coloresSeleccionados.toList();

    if (rasgos.isEmpty && colores.isEmpty) return '';

    final partes = <String>[];

    if (rasgos.isNotEmpty) {
      final primero = rasgos.first;
      if (colores.isNotEmpty) {
        partes.add('$primero ${colores.first.toLowerCase()}');
      } else {
        partes.add(primero);
      }

      if (rasgos.length > 1) {
        partes.addAll(rasgos.skip(1));
      }

      if (colores.length > 1) {
        partes.addAll(colores.skip(1).map((c) => 'Color ${c.toLowerCase()}'));
      }
    } else {
      partes.add(colores.join(' y '));
    }

    return partes.join(' · ');
  }

  void _sincronizarSugerencia() {
    final sugerencia = _construirSugerencia();
    final textoActual = _nombreController.text.trim();

    if (!_nombreEditadoManualmente ||
        textoActual.isEmpty ||
        textoActual == _ultimaSugerencia) {
      _nombreController.value = TextEditingValue(
        text: sugerencia,
        selection: TextSelection.collapsed(offset: sugerencia.length),
      );
      _nombreEditadoManualmente = false;
    }

    _ultimaSugerencia = sugerencia;
  }

  void _alternarRasgo(String valor) {
    setState(() {
      if (!_rasgosSeleccionados.add(valor)) {
        _rasgosSeleccionados.remove(valor);
      }
      _sincronizarSugerencia();
    });
  }

  void _alternarColor(String valor) {
    setState(() {
      if (_coloresSeleccionados.contains(valor)) {
        _coloresSeleccionados.remove(valor);
      } else {
        if (_coloresSeleccionados.length >= 2) {
          _coloresSeleccionados.remove(_coloresSeleccionados.first);
        }
        _coloresSeleccionados.add(valor);
      }
      _sincronizarSugerencia();
    });
  }

  void _crear() {
    final nombre = _nombreController.text.trim();

    if (nombre.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Escribe o selecciona una referencia para identificar el pedido.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (nombre.length > 200) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('La identificación no puede superar los 200 caracteres.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    Navigator.of(context).pop(nombre);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final ancho = media.size.width;
    final alto = media.size.height;
    final compacto = ancho < 720;

    return Dialog(
      insetPadding: EdgeInsets.symmetric(
        horizontal: compacto ? 12 : 28,
        vertical: compacto ? 12 : 24,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 860,
          maxHeight: alto * 0.92,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(
                compacto ? 18 : 26,
                compacto ? 16 : 22,
                compacto ? 12 : 18,
                compacto ? 16 : 22,
              ),
              color: _brandDark,
              child: Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: _brandRed,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Icon(
                      Icons.storefront_rounded,
                      color: Colors.white,
                      size: 27,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Nuevo pedido de vitrina',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Identifica rápidamente a la persona para encontrar su pedido.',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Color(0xFFD9C8CB),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cerrar',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: Colors.white70),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(compacto ? 16 : 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SeccionOpciones(
                      titulo: 'Prenda o elemento principal',
                      subtitulo: 'Selecciona uno o varios rasgos visibles.',
                      opciones: _prendas,
                      seleccionados: _rasgosSeleccionados,
                      onTap: _alternarRasgo,
                    ),
                    const SizedBox(height: 18),
                    _SeccionColores(
                      colores: _colores,
                      seleccionados: _coloresSeleccionados,
                      onTap: _alternarColor,
                    ),
                    const SizedBox(height: 18),
                    _SeccionOpciones(
                      titulo: 'Accesorios',
                      subtitulo: 'Detalles fáciles de reconocer desde el salón.',
                      opciones: _accesorios,
                      seleccionados: _rasgosSeleccionados,
                      onTap: _alternarRasgo,
                    ),
                    const SizedBox(height: 18),
                    _SeccionOpciones(
                      titulo: 'Cabello y apariencia visible',
                      subtitulo: 'Usa únicamente características visibles y respetuosas.',
                      opciones: _apariencia,
                      seleccionados: _rasgosSeleccionados,
                      onTap: _alternarRasgo,
                    ),
                    const SizedBox(height: 18),
                    _SeccionOpciones(
                      titulo: 'Referencia adicional',
                      subtitulo: 'Opcional: ubicación o acompañamiento que ayude a encontrarlo.',
                      opciones: _referenciasAdicionales,
                      seleccionados: _rasgosSeleccionados,
                      onTap: _alternarRasgo,
                    ),
                    const SizedBox(height: 22),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFE9DCDD)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.edit_note_rounded, color: _brandRed),
                              SizedBox(width: 8),
                              Text(
                                'Nombre visible de la vitrina',
                                style: TextStyle(
                                  color: _brandDark,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _nombreController,
                            autofocus: false,
                            maxLength: 200,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: InputDecoration(
                              hintText: 'Ej: Camisa roja · Gafas · Cabello largo',
                              filled: true,
                              fillColor: Colors.white,
                              prefixIcon: const Icon(Icons.person_search_rounded),
                              suffixIcon: _ultimaSugerencia.isNotEmpty &&
                                      _nombreController.text.trim() != _ultimaSugerencia
                                  ? IconButton(
                                      tooltip: 'Usar sugerencia',
                                      onPressed: () {
                                        setState(() {
                                          _nombreEditadoManualmente = false;
                                          _nombreController.value = TextEditingValue(
                                            text: _ultimaSugerencia,
                                            selection: TextSelection.collapsed(
                                              offset: _ultimaSugerencia.length,
                                            ),
                                          );
                                        });
                                      },
                                      icon: const Icon(Icons.auto_fix_high_rounded),
                                    )
                                  : null,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            onChanged: (_) {
                              _nombreEditadoManualmente = true;
                              setState(() {});
                            },
                            onSubmitted: (_) => _crear(),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'También puedes escribir cualquier texto sin usar las opciones rápidas.',
                            style: TextStyle(color: Colors.black54, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(
                compacto ? 16 : 24,
                12,
                compacto ? 16 : 24,
                compacto ? 16 : 20,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFE9DCDD))),
              ),
              child: compacto
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ElevatedButton.icon(
                          onPressed: _crear,
                          icon: const Icon(Icons.add_shopping_cart_rounded),
                          label: const Text('Crear vitrina y abrir pedido'),
                          style: _botonPrincipal(),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Cancelar'),
                        ),
                      ],
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Cancelar'),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton.icon(
                          onPressed: _crear,
                          icon: const Icon(Icons.add_shopping_cart_rounded),
                          label: const Text('Crear vitrina y abrir pedido'),
                          style: _botonPrincipal(),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  ButtonStyle _botonPrincipal() {
    return ElevatedButton.styleFrom(
      backgroundColor: _brandRed,
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: const TextStyle(fontWeight: FontWeight.w800),
    );
  }
}

class _SeccionOpciones extends StatelessWidget {
  final String titulo;
  final String subtitulo;
  final List<String> opciones;
  final Set<String> seleccionados;
  final ValueChanged<String> onTap;

  const _SeccionOpciones({
    required this.titulo,
    required this.subtitulo,
    required this.opciones,
    required this.seleccionados,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: const TextStyle(
            color: Color(0xFF351116),
            fontSize: 15,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitulo,
          style: const TextStyle(color: Colors.black54, fontSize: 12),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: opciones.map((opcion) {
            final seleccionado = seleccionados.contains(opcion);
            return FilterChip(
              selected: seleccionado,
              label: Text(opcion),
              avatar: seleccionado
                  ? const Icon(Icons.check_rounded, size: 17)
                  : null,
              onSelected: (_) => onTap(opcion),
              selectedColor: const Color(0xFFFFDCE4),
              checkmarkColor: const Color(0xFFE90032),
              side: BorderSide(
                color: seleccionado
                    ? const Color(0xFFE90032)
                    : const Color(0xFFE0D7D8),
              ),
              labelStyle: TextStyle(
                color: seleccionado
                    ? const Color(0xFF351116)
                    : Colors.black87,
                fontWeight: seleccionado ? FontWeight.w700 : FontWeight.w500,
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _SeccionColores extends StatelessWidget {
  final Map<String, Color> colores;
  final Set<String> seleccionados;
  final ValueChanged<String> onTap;

  const _SeccionColores({
    required this.colores,
    required this.seleccionados,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Colores principales',
          style: TextStyle(
            color: Color(0xFF351116),
            fontSize: 15,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 2),
        const Text(
          'Puedes elegir hasta dos colores representativos.',
          style: TextStyle(color: Colors.black54, fontSize: 12),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: colores.entries.map((entry) {
            final seleccionado = seleccionados.contains(entry.key);
            final esClaro = ThemeData.estimateBrightnessForColor(entry.value) ==
                Brightness.light;

            return FilterChip(
              selected: seleccionado,
              label: Text(entry.key),
              avatar: Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: entry.value,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: esClaro ? Colors.black26 : Colors.transparent,
                  ),
                ),
              ),
              onSelected: (_) => onTap(entry.key),
              selectedColor: const Color(0xFFFFDCE4),
              checkmarkColor: const Color(0xFFE90032),
              side: BorderSide(
                color: seleccionado
                    ? const Color(0xFFE90032)
                    : const Color(0xFFE0D7D8),
              ),
              labelStyle: TextStyle(
                color: seleccionado
                    ? const Color(0xFF351116)
                    : Colors.black87,
                fontWeight: seleccionado ? FontWeight.w700 : FontWeight.w500,
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
