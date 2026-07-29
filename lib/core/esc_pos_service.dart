import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:restaurante_flor_de_liz_pos/utils/currency_utils.dart';

class EscPosService {
  static const _channel = MethodChannel('escpos_usb');

  /// 🔓 ABRIR CAJÓN
  static Future<void> abrirCajon() async {
    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm80, profile);

    final bytes = <int>[];
    bytes.addAll(generator.drawer());

    await _print(bytes);
  }

  /// 🧾 IMPRIMIR FACTURA
  static Future<void> imprimirTicket({
    required int numeroFactura,
    required String cliente,
    required String identificacion,
    required String usuario,
    required DateTime fechaHora,
    required double subtotal,
    required double descuento,
    required double propina,
    required double total,
    required double cambio,
    required List<Map<String, dynamic>> items,
    List<Map<String, dynamic>> pagos = const [],
  }) async {
    final profile = await CapabilityProfile.load();

    // 🔥 CAMBIO CLAVE
    final gen = Generator(PaperSize.mm58, profile);

    final bytes = <int>[];

    final ByteData data =
    await rootBundle.load('assets/bin/logo_escpos.bin');
    final Uint8List logoBytes = data.buffer.asUint8List();

    bytes.addAll(logoBytes);

    // ───────── ENCABEZADO ─────────
    bytes.addAll(gen.text(
      ' ',
      styles: const PosStyles(align: PosAlign.center),
    ));

    bytes.addAll(gen.text(
      'FLOR DE LIZ',
      styles: const PosStyles(
        bold: true,
        align: PosAlign.center,
        height: PosTextSize.size2,
      ),
    ));

    bytes.addAll(gen.text(
      'NIT 20.928.145',
      styles: const PosStyles(align: PosAlign.center),
    ));

    bytes.addAll(gen.text(
      'Regimen simplificado',
      styles: const PosStyles(align: PosAlign.center),
    ));

    bytes.addAll(gen.text(
      'FACTURA No. $numeroFactura',
      styles: const PosStyles(bold: true, align: PosAlign.center),
    ));

    bytes.addAll(gen.text(
      'Fecha: ${_formatFecha(fechaHora)}',
      styles: const PosStyles(align: PosAlign.center),
    ));

    bytes.addAll(gen.text(
      'Atiende: $usuario',
      styles: const PosStyles(align: PosAlign.center),
    ));

    bytes.addAll(gen.hr());

    // ───────── CLIENTE ─────────
    bytes.addAll(gen.text('Cliente: $cliente'));
    bytes.addAll(gen.text('CC/NIT: $identificacion'));

    bytes.addAll(gen.hr());

    // ───────── CABECERA AJUSTADA 58mm ─────────
    bytes.addAll(gen.row([
      PosColumn(
        text: 'PRODUCTO',
        width: 6,
        styles: const PosStyles(bold: true),
      ),
      PosColumn(
        text: 'CANT',
        width: 2,
        styles: const PosStyles(
          bold: true,
          align: PosAlign.center,
        ),
      ),
      PosColumn(
        text: 'TOTAL',
        width: 4,
        styles: const PosStyles(
          bold: true,
          align: PosAlign.right,
        ),
      ),
    ]));

    bytes.addAll(gen.hr());

    // ───────── ITEMS NORMALIZADOS ─────────
    final Map<String, Map<String, dynamic>> itemsNormalizados = {};

    for (final p in items) {
      final id = (p['id_producto'] ?? p['id'] ?? p['nombre']).toString();
      final nombre = (p['nombre'] ?? '').toString();
      final precio = double.tryParse(p['precio'].toString()) ?? 0;
      final cantidad = double.tryParse(p['cantidad'].toString()) ?? 0;
      final opciones = _normalizarOpciones(p['opciones']);
      final firmaOpciones = opciones
          .map((o) => '${o['nombre_grupo']}|${o['nombre_opcion']}')
          .join('||');

      // Las combinaciones diferentes de un mismo platillo no deben unificarse.
      final key = '$id|$precio|$firmaOpciones';

      if (!itemsNormalizados.containsKey(key)) {
        itemsNormalizados[key] = {
          'id': id,
          'nombre': nombre,
          'precio': precio,
          'cantidad': 0.0,
          'opciones': opciones,
        };
      }

      itemsNormalizados[key]!['cantidad'] =
          (itemsNormalizados[key]!['cantidad'] as double) + cantidad;
    }

    // ───────── ITEMS ─────────
    for (final p in itemsNormalizados.values) {
      final nombre = (p['nombre'] ?? '').toString();
      final cantidad = (p['cantidad'] as num).toDouble();
      final precio = (p['precio'] as num).toDouble();
      final totalItem = precio * cantidad;

      final esPesa = p['es_pesa'] == true;

      final lineasNombre = _splitText(nombre, 16);

      final cantTexto = esPesa
          ? '${cantidad.toStringAsFixed(3)}kg'
          : cantidad.toString();

      bytes.addAll(gen.row([
        PosColumn(text: lineasNombre[0], width: 6),
        PosColumn(
          text: cantTexto,
          width: 2,
          styles: const PosStyles(align: PosAlign.center),
        ),
        PosColumn(
          text: '\$${totalItem.toStringAsFixed(0)}',
          width: 4,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]));

      for (int i = 1; i < lineasNombre.length; i++) {
        bytes.addAll(gen.row([
          PosColumn(text: lineasNombre[i], width: 6),
          PosColumn(text: '', width: 2),
          PosColumn(text: '', width: 4),
        ]));
      }

      final opciones = _normalizarOpciones(p['opciones']);
      for (final opcion in opciones) {
        final descripcion = '- ${_descripcionOpcion(opcion)}';
        final lineasOpcion = _splitText(descripcion, 28);
        for (final linea in lineasOpcion) {
          bytes.addAll(gen.text(
            '  $linea',
            styles: const PosStyles(fontType: PosFontType.fontB),
          ));
        }
      }
    }

    bytes.addAll(gen.hr());

    // ───────── TOTALES ─────────
    bytes.addAll(gen.text('Subtotal: \$${subtotal.toStringAsFixed(0)}'));

    if (descuento > 0) {
      bytes.addAll(gen.text('Descuento: -\$${descuento.toStringAsFixed(0)}'));
    }

    if (propina > 0) {
      bytes.addAll(gen.text('Propina: \$${propina.toStringAsFixed(0)}'));
    }

    bytes.addAll(gen.hr());

    bytes.addAll(gen.text(
      'TOTAL: \$${total.toStringAsFixed(0)}',
      styles: const PosStyles(
        bold: true,
        height: PosTextSize.size2,
        align: PosAlign.right,
      ),
    ));

    if (pagos.length > 1) {
      bytes.addAll(gen.text(
        'PAGOS',
        styles: const PosStyles(bold: true),
      ));
      for (final pago in pagos) {
        final metodo = _labelMetodo((pago['metodo'] ?? '').toString());
        final valor = CurrencyUtils.parse(pago['valor']);
        bytes.addAll(gen.row([
          PosColumn(text: metodo, width: 7),
          PosColumn(
            text: '\$${valor.toStringAsFixed(0)}',
            width: 5,
            styles: const PosStyles(align: PosAlign.right),
          ),
        ]));
      }
    }

    if (cambio > 0) {
      bytes.addAll(gen.text(
        'Cambio: \$${cambio.toStringAsFixed(0)}',
        styles: const PosStyles(
          bold: true,
          align: PosAlign.right,
        ),
      ));
    }

    bytes.addAll(gen.hr());

    // ───────── MENSAJE FINAL ─────────
    bytes.addAll(gen.text(
      'Gracias por tu compra!!',
      styles: const PosStyles(align: PosAlign.center, bold: true),
    ));

    bytes.addAll(gen.feed(2));
    bytes.addAll(gen.cut());

    await _print(bytes);
  }

  static String _labelMetodo(String metodo) {
    switch (metodo.toLowerCase().trim()) {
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

  /// 🖨️ ENVÍO A WINDOWS
  static Future<void> _print(List<int> bytes) async {
    await _channel.invokeMethod(
      'printEscPos',
      Uint8List.fromList(bytes),
    );
  }

  static List<Map<String, dynamic>> _normalizarOpciones(dynamic value) {
    if (value is! List) return <Map<String, dynamic>>[];
    return value
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .where((e) => (e['nombre_opcion'] ?? '').toString().trim().isNotEmpty)
        .toList();
  }

  static String _descripcionOpcion(Map<String, dynamic> opcion) {
    final grupo = (opcion['nombre_grupo'] ?? '').toString().trim();
    final nombre = (opcion['nombre_opcion'] ?? '').toString().trim();
    if (grupo.isEmpty || grupo.toLowerCase() == 'componente') return nombre;
    return '$grupo: $nombre';
  }

  static List<String> _splitText(String text, int maxLength) {
    final words = text.split(' ');
    final lines = <String>[];

    String currentLine = '';

    for (final word in words) {
      if ((currentLine + word).length <= maxLength) {
        currentLine += (currentLine.isEmpty ? '' : ' ') + word;
      } else {
        lines.add(currentLine);
        currentLine = word;
      }
    }

    if (currentLine.isNotEmpty) {
      lines.add(currentLine);
    }

    return lines;
  }

  static String _formatFecha(DateTime f) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(f.day)}/${two(f.month)}/${f.year} '
        '${two(f.hour)}:${two(f.minute)}';
  }
}
