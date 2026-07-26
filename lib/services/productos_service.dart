import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class ProductosService {
  final String _baseUrl =
      'http://200.7.100.146/api-restaurante_flor_de_liz/pos/productos';

  /// ───────────────── LISTAR PRODUCTOS ─────────────────
  Future<Map<String, dynamic>> obtenerProductos({
    String buscar = '',
    String estado = '1',
    String proveedorId = '',
    String categoriaId = '',
    String estadoInventario = '',
    String orden = 'id',
    String direccion = 'DESC',
    int page = 1,
    int limit = 25,
  }) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/productos_listar.php'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'buscar': buscar,
        'estado': estado,
        'proveedor_id': proveedorId,
        'categoria_id': categoriaId,
        'estado_inventario': estadoInventario,
        'orden': orden,
        'direccion': direccion,
        'page': page,
        'limit': limit,
      }),
    );

    if (res.statusCode != 200 || res.body.isEmpty) {
      return {
        'success': false,
        'data': [],
        'total': 0,
        'page': page,
        'limit': limit,
        'totalPages': 0,
      };
    }

    final data = jsonDecode(res.body);

    return data;
  }

  /// ───────────────── CAMBIAR ESTADO ─────────────────
  Future<bool> cambiarEstadoProducto(int id, int estado) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/productos_cambiar_estado.php'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'id': id, 'estado': estado}),
    );

    return jsonDecode(res.body)['success'] == true;
  }

  /// ───────────────── PROVEEDORES ─────────────────
  Future<List<Map<String, dynamic>>> obtenerProveedores() async {
    final res = await http.get(
      Uri.parse('$_baseUrl/proveedores_listar_simple.php'),
    );

    final data = jsonDecode(res.body);
    return List<Map<String, dynamic>>.from(data['data']);
  }

  /// ───────────────── CATEGORÍAS ─────────────────
  Future<List<Map<String, dynamic>>> obtenerCategorias() async {
    final res = await http.get(
      Uri.parse('$_baseUrl/categorias_listar_simple.php'),
    );

    final data = jsonDecode(res.body);
    return List<Map<String, dynamic>>.from(data['data']);
  }

  Future<Map<String, dynamic>> crearProducto({
    required String nombreBase,
    required String codigo,
    required String nombre,
    required String stock,
    required String precio,
    required String precioCompra,
    required String proveedorId,
    required String categoriaId,
    required bool manejaEstados,
    File? imagen,
  }) async {
    final uri = Uri.parse('$_baseUrl/productos_crear.php');
    final request = http.MultipartRequest('POST', uri);

    request.fields.addAll({
      'nombre_base': nombreBase,
      'codigo': codigo,
      'nombre': nombre,
      'stock': stock,
      'precio': precio,
      'precio_compra': precioCompra,
      'proveedor_id': proveedorId,
      'categoria_id': categoriaId,
      'maneja_estados': manejaEstados ? '1' : '0',
    });

    if (imagen != null) {
      request.files.add(await http.MultipartFile.fromPath('imagen', imagen.path));
    }

    try {
      final response = await request.send();
      final respStr = await response.stream.bytesToString();
      if (respStr.isEmpty) {
        return {
          'success': false,
          'error': 'El servidor no devolvió una respuesta válida al crear el producto.',
        };
      }

      final data = jsonDecode(respStr);
      return data is Map<String, dynamic>
          ? data
          : Map<String, dynamic>.from(data);
    } catch (e) {
      return {
        'success': false,
        'error': 'Error creando producto y presentación: $e',
      };
    }
  }

  Future<bool> actualizarProducto({
    required int id,
    required String nombreBase,
    required String stock,
    required String proveedorId,
    required bool manejaEstados,
  }) async {
    final uri = Uri.parse('$_baseUrl/productos_actualizar.php');
    final request = http.MultipartRequest('POST', uri);

    request.fields.addAll({
      'id': id.toString(),
      'nombre_base': nombreBase,
      'stock': stock,
      'proveedor_id': proveedorId,
      'maneja_estados': manejaEstados ? '1' : '0',
    });

    final response = await request.send();
    final respStr = await response.stream.bytesToString();
    final data = jsonDecode(respStr);
    return data['success'] == true;
  }

  Future<Map<String, dynamic>?> obtenerProductoPorId(int id) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/productos_obtener_por_id.php'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'id': id,
      }),
    );

    final data = jsonDecode(res.body);

    if (data['success'] == true && data['data'] != null) {
      return Map<String, dynamic>.from(data['data']);
    }

    return null;
  }


  /// ───────────────── REGISTRAR BAJA DE PRODUCTO ─────────────────
  Future<Map<String, dynamic>> registrarBajaProducto({
    required int idProducto,
    required int idCaja,
    required int idEmpleado,
    required double cantidad,
    required String motivo,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$_baseUrl/producto_baja_crear.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'id_producto': idProducto,
          'id_caja': idCaja,
          'id_empleado': idEmpleado,
          'cantidad': cantidad,
          'motivo': motivo,
        }),
      );

      if (res.statusCode != 200 || res.body.isEmpty) {
        return {
          'success': false,
          'error': 'No se recibió respuesta válida del servidor',
        };
      }

      final data = jsonDecode(res.body);
      return data is Map<String, dynamic>
          ? data
          : Map<String, dynamic>.from(data);
    } catch (e) {
      return {
        'success': false,
        'error': 'Error registrando baja: $e',
      };
    }
  }

  /// ───────────────── PRESENTACIONES ─────────────────
  Future<Map<String, dynamic>> obtenerPresentacionesProducto(int idProducto) async {
    try {
      final res = await http.post(
        Uri.parse('$_baseUrl/presentaciones_listar_por_producto.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'id_producto': idProducto}),
      );

      if (res.statusCode != 200 || res.body.isEmpty) {
        return {'success': false, 'data': [], 'error': 'Respuesta inválida del servidor'};
      }

      final data = jsonDecode(res.body);
      return data is Map<String, dynamic> ? data : Map<String, dynamic>.from(data);
    } catch (e) {
      return {'success': false, 'data': [], 'error': 'Error consultando presentaciones: $e'};
    }
  }

  Future<List<Map<String, dynamic>>> obtenerTodasPresentaciones({String buscar = ''}) async {
    try {
      final res = await http.post(
        Uri.parse('$_baseUrl/presentaciones_listar.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'buscar': buscar, 'solo_activas': 1}),
      );

      if (res.statusCode != 200 || res.body.isEmpty) return [];
      final data = jsonDecode(res.body);
      return List<Map<String, dynamic>>.from(data['data'] ?? []);
    } catch (_) {
      return [];
    }
  }

  Future<Map<String, dynamic>> guardarPresentacion({
    int? id,
    required int idProductoBase,
    required String codigo,
    required String nombre,
    required String precio,
    required String precioCompra,
    required String categoriaId,
    required bool visiblePos,
    required bool activo,
    required bool esDefault,
    required List<Map<String, dynamic>> receta,
    File? imagen,
  }) async {
    try {
      final uri = Uri.parse('$_baseUrl/presentacion_guardar.php');
      final request = http.MultipartRequest('POST', uri);
      request.fields.addAll({
        if (id != null) 'id': id.toString(),
        'id_producto_base': idProductoBase.toString(),
        'codigo': codigo,
        'nombre': nombre,
        'precio': precio,
        'precio_compra': precioCompra,
        'categoria_id': categoriaId,
        'visible_pos': visiblePos ? '1' : '0',
        'estado': activo ? '1' : '0',
        'es_default': esDefault ? '1' : '0',
        'receta': jsonEncode(receta),
      });

      if (imagen != null) {
        request.files.add(await http.MultipartFile.fromPath('imagen', imagen.path));
      }

      final response = await request.send();
      final respStr = await response.stream.bytesToString();
      if (respStr.isEmpty) {
        return {'success': false, 'error': 'No se recibió respuesta válida del servidor'};
      }
      final data = jsonDecode(respStr);
      return data is Map<String, dynamic> ? data : Map<String, dynamic>.from(data);
    } catch (e) {
      return {'success': false, 'error': 'Error guardando presentación: $e'};
    }
  }

  /// ───────────────── PLATILLOS CONFIGURABLES ─────────────────
  Future<Map<String, dynamic>> guardarPlatillo({
    int? id,
    required String codigo,
    required String nombre,
    required String precio,
    required String categoriaId,
    required String descripcion,
    required bool visiblePos,
    required bool activo,
    required List<Map<String, dynamic>> grupos,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$_baseUrl/platillo_guardar.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'id': id,
          'codigo': codigo,
          'nombre': nombre,
          'precio': precio,
          'categoria_id': categoriaId,
          'descripcion': descripcion,
          'visible_pos': visiblePos ? 1 : 0,
          'estado': activo ? 1 : 0,
          'grupos': grupos,
        }),
      );

      if (res.statusCode != 200 || res.body.isEmpty) {
        return {'success': false, 'error': 'No se recibió respuesta válida del servidor'};
      }

      final data = jsonDecode(res.body);
      return data is Map<String, dynamic> ? data : Map<String, dynamic>.from(data);
    } catch (e) {
      return {'success': false, 'error': 'Error guardando platillo: $e'};
    }
  }


  Future<List<Map<String, dynamic>>> obtenerPlatillos({String buscar = '', String estado = '1'}) async {
    try {
      final res = await http.post(
        Uri.parse('$_baseUrl/platillos_listar.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'buscar': buscar,
          'estado': estado,
        }),
      );
      if (res.statusCode != 200 || res.body.isEmpty) return [];
      final data = jsonDecode(res.body);
      return List<Map<String, dynamic>>.from(data['data'] ?? []);
    } catch (_) {
      return [];
    }
  }

}