import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class EntradasService {
  final String _baseUrl =
      'http://200.7.100.146/api-restaurante_flor_de_liz/pos/proveedores';

  Future<Map<String, dynamic>> listarEntradas({
    required int idSolicitante,
    String buscar = '',
    int estadoRecepcion = 0,
    int estadoPago = 0,
    int page = 1,
    int limit = 25,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/entradas_listar.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'id_solicitante': idSolicitante,
          'buscar': buscar,
          'estado_recepcion': estadoRecepcion,
          'estado_pago': estadoPago,
          'page': page,
          'limit': limit,
        }),
      );

      if (response.statusCode != 200 || response.body.trim().isEmpty) {
        return {
          'success': false,
          'data': <Map<String, dynamic>>[],
          'error': 'No se pudieron consultar las entradas',
        };
      }

      final decoded = jsonDecode(response.body);
      return decoded is Map<String, dynamic>
          ? decoded
          : Map<String, dynamic>.from(decoded);
    } catch (error, stack) {
      debugPrint('❌ listarEntradas: $error');
      debugPrint(stack.toString());
      return {
        'success': false,
        'data': <Map<String, dynamic>>[],
        'error': 'Error consultando entradas: $error',
      };
    }
  }

  Future<Map<String, dynamic>> obtenerDetalle({
    required int idEntrada,
    required int idSolicitante,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/entrada_detalle.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'id_entrada': idEntrada,
          'id_solicitante': idSolicitante,
        }),
      );

      if (response.statusCode != 200 || response.body.trim().isEmpty) {
        return {
          'success': false,
          'error': 'No se pudo consultar el detalle de la entrada',
        };
      }

      final decoded = jsonDecode(response.body);
      return decoded is Map<String, dynamic>
          ? decoded
          : Map<String, dynamic>.from(decoded);
    } catch (error, stack) {
      debugPrint('❌ obtenerDetalleEntrada: $error');
      debugPrint(stack.toString());
      return {
        'success': false,
        'error': 'Error consultando el detalle: $error',
      };
    }
  }

  Future<Map<String, dynamic>> actualizarEstado({
    required int idEntrada,
    required int idEmpleado,
    required String tipo,
    required int nuevoEstado,
    String observacion = '',
    int idCaja = 0,
    String metodo = '',
    bool esCaja = true,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/entrada_actualizar_estado.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'id_entrada': idEntrada,
          'id_empleado': idEmpleado,
          'tipo': tipo,
          'nuevo_estado': nuevoEstado,
          'observacion': observacion,
          'id_caja': idCaja,
          'metodo': metodo,
          'esCaja': esCaja ? 1 : 0,
        }),
      );

      if (response.statusCode != 200 || response.body.trim().isEmpty) {
        return {
          'success': false,
          'error': 'No se pudo actualizar la entrada',
        };
      }

      final decoded = jsonDecode(response.body);
      return decoded is Map<String, dynamic>
          ? decoded
          : Map<String, dynamic>.from(decoded);
    } catch (error, stack) {
      debugPrint('❌ actualizarEstadoEntrada: $error');
      debugPrint(stack.toString());
      return {
        'success': false,
        'error': 'Error actualizando la entrada: $error',
      };
    }
  }
}
