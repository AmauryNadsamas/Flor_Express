import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

class ApiService {
  static const String baseUrl = "https://violet-bat-572358.hostingersite.com/flor_express";

  // ----------------------------
  // LOGIN TRADICIONAL
  // ----------------------------
  static Future<Map<String, dynamic>> loginTradicional(String identificacion, String contrasena) async {
    try {
      final url = Uri.parse('$baseUrl/movil/login_tradicional.php');
      final response = await http.post(
          url,
          body: {
            'identificacion': identificacion.trim(),
            'contrasena': contrasena.trim(),
          }
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        return {
          'success': false,
          'message': 'Error de conexión con el servidor. Código: ${response.statusCode}'
        };
      }

      final responseBody = response.body.trim();
      if (responseBody.startsWith('<!DOCTYPE') || responseBody.startsWith('<html>')) {
        return {
          'success': false,
          'message': 'Error del servidor: Respuesta en formato HTML inesperada'
        };
      }

      return jsonDecode(responseBody);
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: No se pudo establecer comunicación con el servidor'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'message': 'Error de red: Verifica tu conexión a internet e intenta nuevamente'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'message': 'Tiempo de espera agotado: El servidor no respondió a tiempo'
      };
    } on FormatException catch (e) {
      return {
        'success': false,
        'message': 'Error en el formato de respuesta del servidor'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  // ----------------------------
  // LOGIN CON GOOGLE
  // ----------------------------
  static Future<Map<String, dynamic>> loginConGoogle({
    required String uid,
    required String name,
    required String email,
    required String photoURL,
    String provider = 'google',
  }) async {
    try {
      final url = Uri.parse("$baseUrl/movil/google_login.php");
      final response = await http.post(
          url,
          body: {
            'uid': uid,
            'name': name,
            'email': email,
            'photoURL': photoURL,
            'provider': provider,
          }
      ).timeout(const Duration(seconds: 10));

      final responseBody = response.body.trim();
      if (responseBody.startsWith('<!DOCTYPE') || responseBody.startsWith('<html>')) {
        return {
          'success': false,
          'message': 'Error del servidor: Respuesta en formato HTML inesperada'
        };
      }

      return jsonDecode(responseBody);
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: No se pudo establecer comunicación con el servidor'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'message': 'Error de red: Verifica tu conexión a internet e intenta nuevamente'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'message': 'Tiempo de espera agotado: El servidor no respondió a tiempo'
      };
    } on FormatException catch (e) {
      return {
        'success': false,
        'message': 'Error en el formato de respuesta del servidor'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado durante el inicio de sesión: ${e.toString()}'
      };
    }
  }

  // ----------------------------
  // RECUPERACIÓN DE CONTRASEÑA
  // ----------------------------
  static Future<Map<String, dynamic>> enviarCodigoVerificacion(String identificacion) async {
    try {
      final url = Uri.parse('$baseUrl/movil/enviar_codigo.php');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'identificacion': identificacion.trim()}),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {
          "success": false,
          "message": "Error del servidor: Código ${response.statusCode}"
        };
      }
    } on http.ClientException catch (e) {
      return {
        "success": false,
        "message": "Error de conexión: No se pudo enviar el código de verificación"
      };
    } on SocketException catch (e) {
      return {
        "success": false,
        "message": "Error de red: Verifica tu conexión a internet"
      };
    } on TimeoutException catch (e) {
      return {
        "success": false,
        "message": "Tiempo de espera agotado: Intenta nuevamente"
      };
    } catch (e) {
      return {
        "success": false,
        "message": "Error inesperado: ${e.toString()}"
      };
    }
  }

  static Future<Map<String, dynamic>> verificarCodigo(String identificacion, String codigo) async {
    try {
      final url = Uri.parse('$baseUrl/movil/verificar_codigo.php');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'identificacion': identificacion.trim(),
          'codigo': codigo.trim(),
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {
          "success": false,
          "message": "Error del servidor: Código ${response.statusCode}"
        };
      }
    } on http.ClientException catch (e) {
      return {
        "success": false,
        "message": "Error de conexión: No se pudo verificar el código"
      };
    } on SocketException catch (e) {
      return {
        "success": false,
        "message": "Error de red: Verifica tu conexión a internet"
      };
    } on TimeoutException catch (e) {
      return {
        "success": false,
        "message": "Tiempo de espera agotado: Intenta nuevamente"
      };
    } catch (e) {
      return {
        "success": false,
        "message": "Error inesperado: ${e.toString()}"
      };
    }
  }

  static Future<Map<String, dynamic>> actualizarContrasena({
    required String identificacion,
    required String codigo,
    required String nuevaContrasena,
  }) async {
    try {
      final url = Uri.parse('$baseUrl/movil/actualizar_contrasena.php');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'identificacion': identificacion.trim(),
          'codigo': codigo.trim(),
          'nueva_contrasena': nuevaContrasena.trim(),
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {
          "success": false,
          "message": "Error del servidor: Código ${response.statusCode}"
        };
      }
    } on http.ClientException catch (e) {
      return {
        "success": false,
        "message": "Error de conexión: No se pudo actualizar la contraseña"
      };
    } on SocketException catch (e) {
      return {
        "success": false,
        "message": "Error de red: Verifica tu conexión a internet"
      };
    } on TimeoutException catch (e) {
      return {
        "success": false,
        "message": "Tiempo de espera agotado: Intenta nuevamente"
      };
    } catch (e) {
      return {
        "success": false,
        "message": "Error inesperado: ${e.toString()}"
      };
    }
  }

  // ----------------------------
  // REGISTRO
  // ----------------------------
  static Future<Map<String, dynamic>> registrarUsuario({
    required String rol,
    required Map<String, String> campos,
    File? fotoPerfil,
    File? fotoFloreria,
  }) async {
    try {
      final url = Uri.parse('$baseUrl/movil/registro.php');
      var request = http.MultipartRequest('POST', url);

      request.fields['rol'] = rol;
      campos.forEach((key, value) {
        request.fields[key] = value;
      });

      if (fotoPerfil != null && fotoPerfil.existsSync()) {
        request.files.add(await http.MultipartFile.fromPath(
            'foto_perfil',
            fotoPerfil.path,
            filename: 'perfil_${DateTime.now().millisecondsSinceEpoch}.jpg'
        ));
      }

      if (rol == 'floreria' && fotoFloreria != null && fotoFloreria.existsSync()) {
        request.files.add(await http.MultipartFile.fromPath(
            'foto_floreria',
            fotoFloreria.path,
            filename: 'floreria_${DateTime.now().millisecondsSinceEpoch}.jpg'
        ));
      }

      final streamed = await request.send();
      final respStr = await streamed.stream.bytesToString();

      if (streamed.statusCode == 200) {
        final data = jsonDecode(respStr);
        return data;
      } else {
        return {
          "status": "error",
          "mensaje": "Error del servidor: Código ${streamed.statusCode}"
        };
      }
    } on http.ClientException catch (e) {
      return {
        "status": "error",
        "mensaje": "Error de conexión: No se pudo completar el registro"
      };
    } on SocketException catch (e) {
      return {
        "status": "error",
        "mensaje": "Error de red: Verifica tu conexión a internet"
      };
    } on TimeoutException catch (e) {
      return {
        "status": "error",
        "mensaje": "Tiempo de espera agotado: Intenta nuevamente"
      };
    } catch (e) {
      return {
        "status": "error",
        "mensaje": "Error inesperado durante el registro: ${e.toString()}"
      };
    }
  }

  // ----------------------------
  // PERFIL DE CLIENTE
  // ----------------------------
  static Future<Map<String, dynamic>> obtenerPerfilCliente(String idCliente) async {
    try {
      final url = Uri.parse('$baseUrl/movil/obtener_perfil_cliente.php');
      final response = await http.post(
        url,
        body: {'id_cliente': idCliente},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final responseBody = response.body.trim();
        if (responseBody.startsWith('<!DOCTYPE') || responseBody.startsWith('<html>')) {
          return {
            'status': 'error',
            'mensaje': 'Error del servidor: Respuesta en formato HTML inesperada'
          };
        }
        return jsonDecode(responseBody);
      } else {
        return {
          'status': 'error',
          'mensaje': 'Error del servidor: Código ${response.statusCode}'
        };
      }
    } on http.ClientException catch (e) {
      return {
        'status': 'error',
        'mensaje': 'Error de conexión: No se pudo obtener el perfil'
      };
    } on SocketException catch (e) {
      return {
        'status': 'error',
        'mensaje': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'status': 'error',
        'mensaje': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'status': 'error',
        'mensaje': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static Future<Map<String, dynamic>> actualizarPerfilCliente({
    required String idCliente,
    required Map<String, String> campos,
    File? fotoPerfil,
  }) async {
    try {
      final url = Uri.parse('$baseUrl/actualizar_perfil_cliente.php');
      var request = http.MultipartRequest('POST', url);

      request.fields['id_cliente'] = idCliente;
      campos.forEach((k, v) {
        request.fields[k] = v.trim();
      });

      if (fotoPerfil != null && fotoPerfil.existsSync()) {
        request.files.add(await http.MultipartFile.fromPath('foto_perfil', fotoPerfil.path));
      }

      final streamed = await request.send();
      final respStr = await streamed.stream.bytesToString();

      if (streamed.statusCode != 200) {
        return {
          "status": "error",
          "mensaje": "Error del servidor: Código ${streamed.statusCode}"
        };
      }

      final data = jsonDecode(respStr);
      return data is Map<String, dynamic>
          ? data
          : {
        "status": "error",
        "mensaje": "Respuesta inválida del servidor"
      };
    } on http.ClientException catch (e) {
      return {
        "status": "error",
        "mensaje": "Error de conexión: No se pudo actualizar el perfil"
      };
    } on SocketException catch (e) {
      return {
        "status": "error",
        "mensaje": "Error de red: Verifica tu conexión a internet"
      };
    } on TimeoutException catch (e) {
      return {
        "status": "error",
        "mensaje": "Tiempo de espera agotado: Intenta nuevamente"
      };
    } catch (e) {
      return {
        "status": "error",
        "mensaje": "Error inesperado: ${e.toString()}"
      };
    }
  }

  // ----------------------------
  // PRODUCTOS Y CATALOGO
  // ----------------------------
  static Future<List<Map<String, dynamic>>> obtenerArreglosDestacados({int idCliente = 0}) async {
    try {
      final url = Uri.parse('$baseUrl/movil/obtener_arreglos_destacados.php?id_cliente=$idCliente');
      final response = await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final responseBody = response.body.trim();
        if (responseBody.isEmpty || responseBody.startsWith('<!DOCTYPE')) {
          return [];
        }

        final decodedData = jsonDecode(responseBody);
        if (decodedData is List) {
          List<Map<String, dynamic>> resultado = [];
          for (var item in decodedData) {
            if (item is Map<String, dynamic>) {
              String imagen = item['imagen'] ?? item['imagen_principal'] ?? 'assets/images/florr1.png';
              if (!imagen.startsWith('http') && !imagen.startsWith('assets/')) {
                imagen = '$baseUrl/${imagen.startsWith('/') ? imagen.substring(1) : imagen}';
              }

              resultado.add({
                'id_articulo': item['id_articulo'] ?? 0,
                'nombre_articulo': item['nombre_articulo'] ?? 'Producto',
                'descripcion': item['descripcion'] ?? 'Descripción del producto',
                'precio': (item['precio'] is String)
                    ? double.tryParse(item['precio']) ?? 0.0
                    : (item['precio'] ?? 0.0),
                'precio_formateado': item['precio_formateado'] ?? '\$${item['precio'] ?? 0} MXN',
                'imagen': imagen,
                'es_favorito': item['es_favorito'] ?? false,
              });
            }
          }
          return resultado;
        } else {
          return [];
        }
      } else {
        return [];
      }
    } catch (e) {
      return [];
    }
  }

  static List<Map<String, dynamic>> _getDatosPrueba() {
    return [
      {
        'id_articulo': 1,
        'nombre_articulo': 'Ramos de Rosas Rojas',
        'descripcion': 'Hermoso ramo de rosas rojas frescas para ocasiones especiales',
        'precio': 350.0,
        'precio_formateado': '\$350 MXN',
        'imagen': 'assets/images/florr1.png',
        'es_favorito': false,
      },
    ];
  }

  static Future<List<Map<String, dynamic>>> buscarProductos(String query) async {
    try {
      final url = Uri.parse('$baseUrl/movil/buscar_productos.php?query=${Uri.encodeComponent(query)}');
      final response = await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        List<Map<String, dynamic>> resultado = [];
        for (var item in data) {
          if (item is Map<String, dynamic>) {
            final imagen = item['imagen_principal'] ?? item['imagen'] ?? 'assets/images/florr1.png';
            resultado.add({
              'id_articulo': item['id_articulo'] ?? 0,
              'nombre_articulo': item['nombre_articulo'] ?? 'Sin nombre',
              'descripcion': item['descripcion'] ?? 'Sin descripción',
              'precio': item['precio'] ?? 0.0,
              'precio_formateado': item['precio_formateado'] ?? '\$${item['precio'] ?? 0} MXN',
              'imagen': imagen,
              'es_favorito': item['es_favorito'] ?? false,
            });
          }
        }
        return resultado;
      }
      return _getDatosPrueba();
    } catch (e) {
      return _getDatosPrueba();
    }
  }

  // ----------------------------
  // CARRITO Y FAVORITOS
  // ----------------------------
  static Future<Map<String, dynamic>> agregarAlCarrito({
    required int idCliente,
    required int idArticulo,
    required int cantidad,
  }) async {
    try {
      final url = Uri.parse('$baseUrl/movil/agregar_carrito.php');
      final response = await http.post(url, body: {
        'id_cliente': idCliente.toString(),
        'id_articulo': idArticulo.toString(),
        'cantidad': cantidad.toString(),
      }).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        return result;
      }
      return {
        'success': false,
        'message': 'Error del servidor: Código ${response.statusCode}'
      };
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: No se pudo agregar al carrito'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'message': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'message': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static Future<Map<String, dynamic>> toggleFavorito({
    required int idCliente,
    required int idArticulo,
  }) async {
    try {
      final url = Uri.parse('$baseUrl/movil/toggle_favorito.php');
      final response = await http.post(url, body: {
        'id_cliente': idCliente.toString(),
        'id_articulo': idArticulo.toString(),
      }).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return {
        'success': false,
        'message': 'Error del servidor: Código ${response.statusCode}'
      };
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: No se pudo actualizar favoritos'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'message': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'message': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static Future<List<Map<String, dynamic>>> obtenerFavoritos(int idCliente) async {
    try {
      final url = Uri.parse('$baseUrl/movil/obtener_favoritos.php?id_cliente=$idCliente');
      final response = await http.get(url).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.cast<Map<String, dynamic>>();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<Map<String, dynamic>> actualizarCantidadCarrito({
    required int idCliente,
    required int idArticulo,
    required int cantidad,
  }) async {
    try {
      final url = Uri.parse('$baseUrl/movil/actualizar_carrito.php');
      final response = await http.post(url, body: {
        'id_cliente': idCliente.toString(),
        'id_articulo': idArticulo.toString(),
        'cantidad': cantidad.toString(),
      }).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return {
        'success': false,
        'message': 'Error del servidor: Código ${response.statusCode}'
      };
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: No se pudo actualizar el carrito'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'message': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'message': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static Future<Map<String, dynamic>> eliminarDelCarrito({
    required int idCliente,
    required int idArticulo,
  }) async {
    try {
      final url = Uri.parse('$baseUrl/movil/eliminar_carrito.php');
      final response = await http.post(url, body: {
        'id_cliente': idCliente.toString(),
        'id_articulo': idArticulo.toString(),
      }).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return {
        'success': false,
        'message': 'Error del servidor: Código ${response.statusCode}'
      };
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: No se pudo eliminar del carrito'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'message': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'message': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static Future<Map<String, dynamic>> verificarCarrito(int idCliente) async {
    try {
      final url = Uri.parse('$baseUrl/movil/verificar_carrito.php?id_cliente=$idCliente');
      final response = await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return {
        'error': 'Error del servidor: Código ${response.statusCode}'
      };
    } on http.ClientException catch (e) {
      return {
        'error': 'Error de conexión: No se pudo verificar el carrito'
      };
    } on SocketException catch (e) {
      return {
        'error': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'error': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'error': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static Future<Map<String, dynamic>> diagnosticoCarrito(int idCliente) async {
    try {
      final url = Uri.parse('$baseUrl/movil/diagnostico_carrito.php?id_cliente=$idCliente');
      final response = await http.get(url).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return {
        'error': 'Error del servidor: Código ${response.statusCode}'
      };
    } on http.ClientException catch (e) {
      return {
        'error': 'Error de conexión: No se pudo diagnosticar el carrito'
      };
    } on SocketException catch (e) {
      return {
        'error': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'error': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'error': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static Future<List<Map<String, dynamic>>> obtenerCarrito(int idCliente) async {
    try {
      final url = Uri.parse('$baseUrl/movil/obtener_carrito.php?id_cliente=$idCliente');
      final response = await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final responseBody = response.body.trim();
        if (responseBody.isEmpty) {
          return [];
        }

        if (responseBody.startsWith('<!DOCTYPE') || responseBody.startsWith('<html>')) {
          return [];
        }

        try {
          final dynamic decodedData = jsonDecode(responseBody);
          if (decodedData is List) {
            return decodedData.map((p) {
              return {
                'id_articulo': p['id_articulo'] ?? 0,
                'seleccionado': p['seleccionado'] == 1 || p['seleccionado'] == true, // Asegurar boolean
                'cantidad': p['cantidad'] is int ? p['cantidad'] : 1,
                'precio': (p['precio'] is num)
                    ? (p['precio'] as num).toDouble()
                    : double.tryParse(p['precio']?.toString() ?? '0') ?? 0.0,
                'nombre_articulo': p['nombre_articulo'] ?? 'Producto',
                'imagen': p['imagen'] ?? 'assets/images/florr1.png',
                'descripcion': p['descripcion'] ?? 'Descripción no disponible',
              };
            }).toList();
          } else if (decodedData is Map && decodedData.containsKey('error')) {
            return [];
          } else {
            return [];
          }
        } catch (e) {
          return [];
        }
      } else {
        return [];
      }
    } catch (e) {
      return [];
    }
  }
  // En ApiService - agregar este método
  static Future<Map<String, dynamic>> actualizarSeleccionCarrito({
    required int idCliente,
    required int idArticulo,
    required bool seleccionado,
  }) async {
    try {
      final url = Uri.parse('$baseUrl/movil/actualizar_seleccion_carrito.php');
      final response = await http.post(url, body: {
        'id_cliente': idCliente.toString(),
        'id_articulo': idArticulo.toString(),
        'seleccionado': seleccionado ? '1' : '0',
      }).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return {
        'success': false,
        'message': 'Error del servidor: Código ${response.statusCode}'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static Future<Map<String, dynamic>> obtenerDetallesProducto(int idArticulo) async {
    try {
      final url = Uri.parse('$baseUrl/movil/obtener_detalles_producto.php?id_articulo=$idArticulo');
      final response = await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        return result;
      }
      return {
        'success': false,
        'message': 'Error del servidor: Código ${response.statusCode}'
      };
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: No se pudieron obtener los detalles'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'message': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'message': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static Future<Map<String, dynamic>> verificarFavorito({
    required int idCliente,
    required int idArticulo,
  }) async {
    try {
      final url = Uri.parse('$baseUrl/movil/verificar_favorito.php');
      final response = await http.post(url, body: {
        'id_cliente': idCliente.toString(),
        'id_articulo': idArticulo.toString(),
      }).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return {
        'success': false,
        'es_favorito': false,
        'message': 'Error del servidor: Código ${response.statusCode}'
      };
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'es_favorito': false,
        'message': 'Error de conexión: No se pudo verificar favorito'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'es_favorito': false,
        'message': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'es_favorito': false,
        'message': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'success': false,
        'es_favorito': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static String formatearUrlImagen(String? imageUrl) {
    if (imageUrl == null || imageUrl.isEmpty || imageUrl == 'assets/images/florr1.png') {
      return 'assets/images/florr1.png';
    }

    String fullImageUrl;

    if (imageUrl.startsWith('uploads/') || imageUrl.startsWith('/uploads/')) {
      fullImageUrl = '$baseUrl/${imageUrl.startsWith('/') ? imageUrl.substring(1) : imageUrl}';
    } else if (imageUrl.startsWith('http')) {
      fullImageUrl = imageUrl;
    } else {
      fullImageUrl = imageUrl;
    }

    return fullImageUrl;
  }

  // ----------------------------
  // PRODUCTOS POR CATEGORÍA
  // ----------------------------
  static Future<List<Map<String, dynamic>>> obtenerProductosPorCategoria(String categoria, {int idCliente = 0}) async {
    try {
      final url = Uri.parse('$baseUrl/movil/obtener_productos_por_categoria.php?categoria=${Uri.encodeComponent(categoria)}&id_cliente=$idCliente');
      final response = await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final responseBody = response.body.trim();
        if (responseBody.isEmpty || responseBody.startsWith('<!DOCTYPE')) {
          return _getDatosPruebaRegalos();
        }

        try {
          final decodedData = jsonDecode(responseBody);
          if (decodedData is List) {
            List<Map<String, dynamic>> resultado = [];
            for (var item in decodedData) {
              if (item is Map<String, dynamic>) {
                String imagen = item['imagen_principal'] ?? item['imagen'] ?? 'assets/images/florr1.png';
                if (!imagen.startsWith('http') && !imagen.startsWith('assets/')) {
                  imagen = '$baseUrl/${imagen.startsWith('/') ? imagen.substring(1) : imagen}';
                }

                dynamic esFavoritoValue = item['es_favorito'];
                bool esFavorito = false;

                if (esFavoritoValue is int) {
                  esFavorito = esFavoritoValue == 1;
                } else if (esFavoritoValue is bool) {
                  esFavorito = esFavoritoValue;
                } else if (esFavoritoValue is String) {
                  esFavorito = esFavoritoValue == '1' || esFavoritoValue.toLowerCase() == 'true';
                }

                resultado.add({
                  'id_articulo': item['id_articulo'] ?? 0,
                  'nombre_articulo': item['nombre_articulo'] ?? 'Producto',
                  'descripcion': item['descripcion'] ?? 'Descripción del producto',
                  'precio': (item['precio'] is String)
                      ? double.tryParse(item['precio']) ?? 0.0
                      : (item['precio'] ?? 0.0),
                  'precio_formateado': item['precio_formateado'] ?? '\$${item['precio'] ?? 0} MXN',
                  'imagen': imagen,
                  'es_favorito': esFavorito,
                  'palabras_clave': item['palabras_clave'] ?? '',
                });
              }
            }
            return resultado;
          } else {
            return _getDatosPruebaRegalos();
          }
        } catch (e) {
          return _getDatosPruebaRegalos();
        }
      } else {
        return _getDatosPruebaRegalos();
      }
    } catch (e) {
      return _getDatosPruebaRegalos();
    }
  }

  static List<Map<String, dynamic>> _getDatosPruebaRegalos() {
    return [
      {
        'id_articulo': 12,
        'nombre_articulo': 'Arreglo Aniversario Corazón',
        'descripcion': 'Arreglo floral mixto con globo de corazón "Feliz Aniversario"',
        'precio': 55.00,
        'precio_formateado': '\$55.00 MXN',
        'imagen': 'https://violet-bat-572358.hostingersite.com/flor_express/uploads/catalogo/regalo1.png',
        'es_favorito': false,
        'palabras_clave': 'aniversario,felicitaciones,amor,celebracion,globos',
      },
    ];
  }

  static Future<List<Map<String, dynamic>>> buscarProductosPorCategoria(String query, String categoria, {int idCliente = 0}) async {
    try {
      final url = Uri.parse('$baseUrl/movil/buscar_productos_por_categoria.php?query=${Uri.encodeComponent(query)}&categoria=${Uri.encodeComponent(categoria)}&id_cliente=$idCliente');
      final response = await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        List<Map<String, dynamic>> resultado = [];
        for (var item in data) {
          if (item is Map<String, dynamic>) {
            String imagen = item['imagen_principal'] ?? item['imagen'] ?? 'assets/images/florr1.png';
            if (!imagen.startsWith('http') && !imagen.startsWith('assets/')) {
              imagen = '$baseUrl/${imagen.startsWith('/') ? imagen.substring(1) : imagen}';
            }

            resultado.add({
              'id_articulo': item['id_articulo'] ?? 0,
              'nombre_articulo': item['nombre_articulo'] ?? 'Sin nombre',
              'descripcion': item['descripcion'] ?? 'Sin descripción',
              'precio': (item['precio'] is String)
                  ? double.tryParse(item['precio']) ?? 0.0
                  : (item['precio'] ?? 0.0),
              'precio_formateado': item['precio_formateado'] ?? '\$${item['precio'] ?? 0} MXN',
              'imagen': imagen,
              'es_favorito': _convertirABool(item['es_favorito']),
            });
          }
        }
        return resultado;
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static bool _convertirABool(dynamic value) {
    if (value is bool) return value;
    if (value is int) return value == 1;
    if (value is String) {
      return value == '1' || value.toLowerCase() == 'true';
    }
    return false;
  }

  // ----------------------------
  // PERFIL DE USUARIO
  // ----------------------------
  static Future<Map<String, dynamic>> obtenerPerfilUsuario(int userId) async {
    try {
      final url = Uri.parse('$baseUrl/movil/obtener_perfil_usuario.php');
      final response = await http.post(
        url,
        body: {'user_id': userId.toString()},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final responseBody = response.body.trim();
        if (responseBody.startsWith('<!DOCTYPE') || responseBody.startsWith('<html>')) {
          return {
            'success': false,
            'message': 'Error del servidor: Respuesta en formato HTML inesperada'
          };
        }
        return jsonDecode(responseBody);
      } else {
        return {
          'success': false,
          'message': 'Error del servidor: Código ${response.statusCode}'
        };
      }
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: No se pudo obtener el perfil'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'message': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'message': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static Future<Map<String, dynamic>> actualizarPerfilUsuario({
    required String idCliente,
    required Map<String, String> campos,
    File? fotoPerfil,
  }) async {
    try {
      final url = Uri.parse('$baseUrl/movil/actualizar_perfil_cliente.php');
      var request = http.MultipartRequest('POST', url);

      request.fields['id_cliente'] = idCliente;
      campos.forEach((key, value) {
        request.fields[key] = value;
      });

      if (fotoPerfil != null) {
        bool fileExists = await fotoPerfil.exists();
        if (fileExists) {
          request.files.add(await http.MultipartFile.fromPath(
            'foto_perfil',
            fotoPerfil.path,
          ));
        }
      }

      final streamed = await request.send();
      final respStr = await streamed.stream.bytesToString();

      if (streamed.statusCode == 200) {
        return jsonDecode(respStr);
      } else {
        return {
          "success": false,
          "message": "Error del servidor: Código ${streamed.statusCode}"
        };
      }
    } on http.ClientException catch (e) {
      return {
        "success": false,
        "message": "Error de conexión: No se pudo actualizar el perfil"
      };
    } on SocketException catch (e) {
      return {
        "success": false,
        "message": "Error de red: Verifica tu conexión a internet"
      };
    } on TimeoutException catch (e) {
      return {
        "success": false,
        "message": "Tiempo de espera agotado: Intenta nuevamente"
      };
    } catch (e) {
      return {
        "success": false,
        "message": "Error inesperado: ${e.toString()}"
      };
    }
  }

  // ----------------------------
  // DIRECCIONES
  // ----------------------------
  static Future<List<Map<String, dynamic>>> obtenerDireccionesCliente(int idCliente) async {
    try {
      final url = Uri.parse('$baseUrl/movil/obtener_direcciones.php?id_cliente=$idCliente');
      final response = await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.cast<Map<String, dynamic>>();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<Map<String, dynamic>> guardarDireccion(Map<String, dynamic> direccion) async {
    try {
      final url = Uri.parse('$baseUrl/movil/guardar_direccion.php');
      final response = await http.post(
        url,
        body: direccion,
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return {
        'success': false,
        'message': 'Error del servidor: Código ${response.statusCode}'
      };
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: No se pudo guardar la dirección'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'message': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'message': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  // ----------------------------
  // PEDIDOS
  // ----------------------------
  static Future<Map<String, dynamic>> crearPedido({
    required int idCliente,
    required int idDireccion,
    required double total,
    required String metodoPago,
    String mensajeTarjeta = '',
  }) async {
    try {
      final url = Uri.parse('$baseUrl/movil/crear_pedido.php');
      final response = await http.post(
          url,
          body: {
            'id_cliente': idCliente.toString(),
            'id_direccion': idDireccion.toString(),
            'total': total.toStringAsFixed(2),
            'metodo_pago': metodoPago,
            'mensaje_tarjeta': mensajeTarjeta,
          }
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        String cleanedResponse = response.body.trim();
        final jsonMatch = RegExp(r'\{.*\}').firstMatch(cleanedResponse);
        if (jsonMatch != null) {
          cleanedResponse = jsonMatch.group(0)!;
        }

        try {
          final result = jsonDecode(cleanedResponse);

          if (result['success'] == true) {
            if (result['id_pedido'] != null) {
              final idPedido = result['id_pedido'];
              if (idPedido is String) {
                result['id_pedido'] = int.tryParse(idPedido) ?? 0;
              } else if (idPedido is double) {
                result['id_pedido'] = idPedido.toInt();
              }
            }
          }

          return result;
        } catch (e) {
          return {
            'success': false,
            'message': 'Error procesando respuesta del servidor: $e'
          };
        }
      } else {
        return {
          'success': false,
          'message': 'Error del servidor: Código ${response.statusCode}'
        };
      }
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: No se pudo crear el pedido'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'message': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'message': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static Future<Map<String, dynamic>> limpiarCarrito(int idCliente) async {
    try {
      final url = Uri.parse('$baseUrl/movil/limpiar_carrito.php');
      final response = await http.post(
          url,
          body: {'id_cliente': idCliente.toString()}
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        return result;
      }
      return {
        'success': false,
        'message': 'Error del servidor: Código ${response.statusCode}'
      };
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: No se pudo limpiar el carrito'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'message': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'message': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static Future<Map<String, dynamic>> verificarCarritoCategoria({
    required int idCliente,
  }) async {
    try {
      final url = Uri.parse('$baseUrl/movil/verificar_carrito_categoria.php');
      final response = await http.post(url, body: {
        'id_cliente': idCliente.toString(),
      }).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        print('🔍 Verificación categorías: $result');
        return result;
      }
      return {
        'success': false,
        'tiene_categoria_especial': false,
        'message': 'Error del servidor: Código ${response.statusCode}'
      };
    } catch (e) {
      print('❌ Error verificando categorías: $e');
      return {
        'success': false,
        'tiene_categoria_especial': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static Future<List<Map<String, dynamic>>> obtenerFavoritosCorregidos(int idCliente) async {
    try {
      final url = Uri.parse('$baseUrl/movil/obtener_favoritos.php?id_cliente=$idCliente');
      final response = await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        List<Map<String, dynamic>> favoritosCorregidos = data.map<Map<String, dynamic>>((item) {
          if (item is Map<String, dynamic>) {
            Map<String, dynamic> producto = Map<String, dynamic>.from(item);
            if (producto['imagen'] != null && producto['imagen'] is String) {
              String imagen = producto['imagen']!;
              if (imagen.contains('uploads/catalogo/uploads/catalogo')) {
                producto['imagen'] = imagen.replaceAll('uploads/catalogo/uploads/catalogo', 'uploads/catalogo');
              }
            }
            return producto;
          }
          return {};
        }).toList();
        return favoritosCorregidos;
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<Map<String, dynamic>> actualizarDireccion(Map<String, dynamic> direccion) async {
    try {
      final url = Uri.parse('$baseUrl/movil/actualizar_direccion.php');
      final response = await http.post(
        url,
        body: direccion,
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return {
        'success': false,
        'message': 'Error del servidor: Código ${response.statusCode}'
      };
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: No se pudo actualizar la dirección'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'message': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'message': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static Future<Map<String, dynamic>> eliminarDireccion(int idDireccion) async {
    try {
      final url = Uri.parse('$baseUrl/movil/eliminar_direccion.php');
      final response = await http.post(
        url,
        body: {'id_direccion': idDireccion.toString()},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return {
        'success': false,
        'message': 'Error del servidor: Código ${response.statusCode}'
      };
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: No se pudo eliminar la dirección'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'message': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'message': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static Future<Map<String, dynamic>> establecerDireccionPrincipal(int idDireccion, int idCliente) async {
    try {
      final url = Uri.parse('$baseUrl/movil/establecer_direccion_principal.php');
      final response = await http.post(
        url,
        body: {
          'id_direccion': idDireccion.toString(),
          'id_cliente': idCliente.toString(),
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return {
        'success': false,
        'message': 'Error del servidor: Código ${response.statusCode}'
      };
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: No se pudo establecer la dirección principal'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'message': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'message': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static Future<Map<String, dynamic>> obtenerProductosEspecialesCarrito({
    required int idCliente,
  }) async {
    try {
      final url = Uri.parse('$baseUrl/movil/obtener_productos_especiales_carrito.php');
      final response = await http.post(url, body: {
        'id_cliente': idCliente.toString(),
      }).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return {
        'success': false,
        'message': 'Error del servidor: Código ${response.statusCode}'
      };
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: No se pudieron obtener los productos especiales'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'message': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'message': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static Future<List<Map<String, dynamic>>> obtenerPedidosActivos(int idCliente) async {
    try {
      final url = Uri.parse('$baseUrl/movil/obtener_pedidos_activos.php?id_cliente=$idCliente');
      final response = await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        return [];
      }
    } catch (e) {
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> obtenerHistorialPedidos(int idCliente) async {
    try {
      final url = Uri.parse('$baseUrl/movil/obtener_historial_pedidos.php?id_cliente=$idCliente');
      final response = await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final dynamic decodedData = jsonDecode(response.body);
        if (decodedData is List) {
          return decodedData.cast<Map<String, dynamic>>();
        } else if (decodedData is Map) {
          if (decodedData.containsKey('error')) {
            return [];
          } else if (decodedData.containsKey('pedidos')) {
            final pedidos = decodedData['pedidos'];
            if (pedidos is List) {
              return pedidos.cast<Map<String, dynamic>>();
            }
          }
        }
        return [];
      } else {
        return [];
      }
    } catch (e) {
      return [];
    }
  }

  static String _mapearEstadoRastreo(String estadoRastreo) {
    switch (estadoRastreo) {
      case 'recibido':
      case 'asignado':
        return 'confirmado';
      case 'preparando':
        return 'preparando';
      case 'en_ruta':
        return 'en camino';
      case 'entregado':
        return 'entregado';
      case 'cancelado':
        return 'cancelado';
      default:
        return 'confirmado';
    }
  }

  static String _mapearEstado(String estado) {
    switch (estado) {
      case 'pendiente':
        return 'confirmado';
      case 'confirmado':
        return 'confirmado';
      case 'preparando':
        return 'preparando';
      case 'enviado':
        return 'en camino';
      case 'entregado':
        return 'entregado';
      case 'cancelado':
        return 'cancelado';
      case 'reembolsado':
        return 'reembolsado';
      default:
        return 'entregado';
    }
  }

  static Future<Map<String, dynamic>> obtenerDatosCliente(int idCliente) async {
    try {
      final url = Uri.parse('$baseUrl/movil/obtener_datos_cliente.php');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'id_cliente': idCliente}),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final responseBody = response.body.trim();
        if (responseBody.startsWith('<!DOCTYPE') || responseBody.startsWith('<html>')) {
          return {
            'success': false,
            'message': 'Error del servidor: Respuesta en formato HTML inesperada'
          };
        }
        final data = jsonDecode(responseBody);
        return data;
      } else {
        return {
          'success': false,
          'message': 'Error del servidor: Código ${response.statusCode}'
        };
      }
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: No se pudieron obtener los datos del cliente'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'message': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'message': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }
  // ----------------------------
// NOTIFICACIONES
// ----------------------------
  static Future<List<Map<String, dynamic>>> obtenerNotificaciones(int idUsuario) async {
    try {
      final url = Uri.parse('$baseUrl/movil/obtener_notificaciones.php');
      final response = await http.post(
        url,
        body: {'id_usuario': idUsuario.toString()},
      ).timeout(const Duration(seconds: 10));

      print('📡 Response status: ${response.statusCode}');
      print('📡 Response body: ${response.body}');

      if (response.statusCode == 200) {
        final responseBody = response.body.trim();

        // Validar respuesta vacía
        if (responseBody.isEmpty) {
          print('📡 Respuesta vacía del servidor');
          return [];
        }

        // Validar respuesta HTML
        if (responseBody.startsWith('<!DOCTYPE') || responseBody.startsWith('<html>')) {
          print('❌ Respuesta HTML inesperada');
          return [];
        }

        try {
          final dynamic decodedData = jsonDecode(responseBody);

          // CORRECCIÓN: Manejar diferentes tipos de respuesta
          if (decodedData is List) {
            // Filtrar elementos nulos y asegurar que sean Map
            final List<Map<String, dynamic>> notificacionesValidas = [];
            for (var item in decodedData) {
              if (item != null && item is Map<String, dynamic>) {
                notificacionesValidas.add(item);
              }
            }
            return notificacionesValidas;
          } else if (decodedData is Map) {
            if (decodedData.containsKey('success') && decodedData['success'] == false) {
              print('❌ Error del servidor: ${decodedData['message']}');
              return [];
            } else if (decodedData.containsKey('notificaciones') && decodedData['notificaciones'] is List) {
              return (decodedData['notificaciones'] as List).cast<Map<String, dynamic>>();
            } else {
              print('❌ Formato de respuesta inesperado: $decodedData');
              return [];
            }
          } else {
            print('❌ Tipo de respuesta inesperado: ${decodedData.runtimeType}');
            return [];
          }
        } catch (e) {
          print('❌ Error decodificando JSON: $e');
          return [];
        }
      } else {
        print('❌ Error HTTP: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      print('❌ Error en obtenerNotificaciones: $e');
      return [];
    }
  }

  static Future<Map<String, dynamic>> marcarNotificacionLeida(int idNotificacion) async {
    try {
      final url = Uri.parse('$baseUrl/movil/marcar_notificacion_leida.php');
      final response = await http.post(
        url,
        body: {'id_notificacion': idNotificacion.toString()},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return {
        'success': false,
        'message': 'Error del servidor: Código ${response.statusCode}'
      };
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: No se pudo marcar como leída'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'message': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'message': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static Future<Map<String, dynamic>> eliminarNotificacion(int idNotificacion) async {
    try {
      final url = Uri.parse('$baseUrl/movil/eliminar_notificacion.php');
      final response = await http.post(
        url,
        body: {'id_notificacion': idNotificacion.toString()},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return {
        'success': false,
        'message': 'Error del servidor: Código ${response.statusCode}'
      };
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: No se pudo eliminar la notificación'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'message': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'message': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static Future<Map<String, dynamic>> limpiarTodasNotificaciones(int idUsuario) async {
    try {
      final url = Uri.parse('$baseUrl/movil/limpiar_notificaciones.php');
      final response = await http.post(
        url,
        body: {'id_usuario': idUsuario.toString()},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return {
        'success': false,
        'message': 'Error del servidor: Código ${response.statusCode}'
      };
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: No se pudieron limpiar las notificaciones'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'message': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'message': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static Future<Map<String, dynamic>> obtenerContadorNotificaciones(int idCliente) async {
    try {
      // Primero obtener el id_usuario desde el id_cliente
      final idUsuario = await obtenerIdUsuarioDesdeCliente(idCliente);

      if (idUsuario == null) {
        return {
          'success': false,
          'total_notificaciones': 0,
          'no_leidas': 0,
          'message': 'No se pudo obtener el id_usuario'
        };
      }

      final url = Uri.parse('$baseUrl/movil/obtener_contador_notificaciones.php');
      final response = await http.post(
        url,
        body: {'id_usuario': idUsuario.toString()},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final responseBody = response.body.trim();

        if (responseBody.isEmpty || responseBody.startsWith('<!DOCTYPE')) {
          return {
            'success': false,
            'total_notificaciones': 0,
            'no_leidas': 0
          };
        }

        try {
          final data = jsonDecode(responseBody);
          return data;
        } catch (e) {
          return {
            'success': false,
            'total_notificaciones': 0,
            'no_leidas': 0
          };
        }
      } else {
        return {
          'success': false,
          'total_notificaciones': 0,
          'no_leidas': 0
        };
      }
    } catch (e) {
      print('❌ Error en obtenerContadorNotificaciones: $e');
      return {
        'success': false,
        'total_notificaciones': 0,
        'no_leidas': 0
      };
    }
  }

  static Future<int?> obtenerIdUsuarioDesdeCliente(int idCliente) async {
    try {
      final url = Uri.parse('$baseUrl/movil/obtener_id_usuario.php');
      final response = await http.post(
        url,
        body: {'id_cliente': idCliente.toString()},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final responseBody = response.body.trim();
        if (responseBody.isEmpty || responseBody.startsWith('<!DOCTYPE')) {
          return null;
        }

        final data = jsonDecode(responseBody);
        if (data['success'] == true && data['id_usuario'] != null) {
          return int.tryParse(data['id_usuario'].toString());
        }
      }
      return null;
    } catch (e) {
      print('❌ Error obteniendo id_usuario: $e');
      return null;
    }
  }

  // ----------------------------
  // FLORERÍA
  // ----------------------------
  static Future<Map<String, dynamic>> obtenerDatosFloreria(int idFloreria) async {
    try {
      final url = Uri.parse('$baseUrl/movil/obtener_datos_floreria.php');
      final response = await http.post(
        url,
        body: {'id_floreria': idFloreria.toString()},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {
          'success': false,
          'message': 'Error del servidor: Código ${response.statusCode}'
        };
      }
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: No se pudieron obtener los datos de la florería'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'message': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'message': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static Future<Map<String, dynamic>> obtenerPedidosDisponibles(int idFloreria) async {
    try {
      final url = Uri.parse('$baseUrl/movil/obtener_pedidos_disponibles.php');
      final response = await http.post(
        url,
        body: {'id_floreria': idFloreria.toString()},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {
          'success': false,
          'message': 'Error del servidor: Código ${response.statusCode}'
        };
      }
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: No se pudieron obtener los pedidos disponibles'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'message': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'message': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static Future<Map<String, dynamic>> aceptarPedido(int idPedido, int idFloreria) async {
    try {
      final url = Uri.parse('$baseUrl/movil/aceptar_pedido.php');
      final response = await http.post(
        url,
        body: {
          'id_pedido': idPedido.toString(),
          'id_floreria': idFloreria.toString(),
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {
          'success': false,
          'message': 'Error del servidor: Código ${response.statusCode}'
        };
      }
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: No se pudo aceptar el pedido'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'message': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'message': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static Future<Map<String, dynamic>> obtenerDetallesPedido(int idPedido) async {
    try {
      final url = Uri.parse('$baseUrl/movil/obtener_detalles_pedido.php');
      final response = await http.post(
        url,
        body: {'id_pedido': idPedido.toString()},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {
          'success': false,
          'message': 'Error del servidor: Código ${response.statusCode}'
        };
      }
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: No se pudieron obtener los detalles del pedido'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'message': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'message': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static Future<Map<String, dynamic>> actualizarEstadoPedido({
    required int idPedido,
    required String nuevoEstado,
    required String nuevoEstadoRastreo,
  }) async {
    try {
      final url = Uri.parse('$baseUrl/movil/actualizar_estado_pedido.php');
      final response = await http.post(
        url,
        body: {
          'id_pedido': idPedido.toString(),
          'nuevo_estado': nuevoEstado,
          'nuevo_estado_rastreo': nuevoEstadoRastreo,
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {
          'success': false,
          'message': 'Error del servidor: Código ${response.statusCode}'
        };
      }
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: No se pudo actualizar el estado del pedido'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'message': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'message': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static Future<Map<String, dynamic>> obtenerDetallesPedidoCliente(int idPedido) async {
    try {
      final url = Uri.parse('$baseUrl/movil/obtener_detalles_pedido_cliente.php');
      final response = await http.post(
        url,
        body: {'id_pedido': idPedido.toString()},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {
          'success': false,
          'message': 'Error del servidor: Código ${response.statusCode}'
        };
      }
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: No se pudieron obtener los detalles del pedido'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'message': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'message': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static Future<Map<String, dynamic>> obtenerPedidosAceptados(int idFloreria) async {
    try {
      final url = Uri.parse('$baseUrl/movil/obtener_pedidos_aceptados.php');
      final response = await http.post(
        url,
        body: {'id_floreria': idFloreria.toString()},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {
          'success': false,
          'message': 'Error del servidor: Código ${response.statusCode}'
        };
      }
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: No se pudieron obtener los pedidos aceptados'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'message': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'message': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static Future<Map<String, dynamic>> obtenerMisPedidosFloreria(int idFloreria) async {
    try {
      final url = Uri.parse('$baseUrl/movil/obtener_mis_pedidos_floreria.php');
      final response = await http.post(
        url,
        body: {'id_floreria': idFloreria.toString()},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {
          'success': false,
          'message': 'Error del servidor: Código ${response.statusCode}'
        };
      }
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: No se pudieron obtener los pedidos'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'message': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'message': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static Future<Map<String, dynamic>> obtenerPerfilFloreria(int idFloreria) async {
    try {
      final url = Uri.parse('$baseUrl/movil/obtener_perfil_floreria.php');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'id_floreria': idFloreria}),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final responseBody = response.body.trim();
        if (responseBody.startsWith('<!DOCTYPE') || responseBody.startsWith('<html>')) {
          return {
            'success': false,
            'message': 'Error del servidor: Respuesta en formato HTML inesperada'
          };
        }
        return jsonDecode(responseBody);
      } else {
        return {
          'success': false,
          'message': 'Error del servidor: Código ${response.statusCode}'
        };
      }
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: No se pudo obtener el perfil de la florería'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'message': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'message': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static Future<Map<String, dynamic>> obtenerEstadisticasDetalladas(
      int idFloreria, {
        DateTime? fechaInicio,
        DateTime? fechaFin,
        String periodo = 'semanal',
      }) async {
    try {
      final url = Uri.parse('$baseUrl/movil/obtener_estadisticas_filtradas.php');
      final Map<String, dynamic> body = {
        'id_floreria': idFloreria,
        'fecha_inicio': DateFormat('yyyy-MM-dd').format(fechaInicio ?? DateTime.now().subtract(const Duration(days: 30))),
        'fecha_fin': DateFormat('yyyy-MM-dd').format(fechaFin ?? DateTime.now()),
        'periodo': periodo,
      };

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        if (result['success'] == true) {
          if (result['ventas_data'] != null) {
            result['ventas_semanales'] = result['ventas_data'];
          }
        }
        return result;
      } else {
        return {
          'success': false,
          'message': 'Error del servidor: Código ${response.statusCode}'
        };
      }
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: No se pudieron obtener las estadísticas'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'message': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'message': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static Future<Map<String, dynamic>> obtenerEstadisticasFloreria(int idFloreria) async {
    try {
      final url = Uri.parse('$baseUrl/movil/obtener_estadisticas_floreria.php');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'id_floreria': idFloreria}),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        return result;
      } else {
        return {
          'success': false,
          'message': 'Error del servidor: Código ${response.statusCode}'
        };
      }
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: No se pudieron obtener las estadísticas'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'message': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'message': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static Future<Map<String, dynamic>> actualizarPerfilFloreria({
    required String idFloreria,
    required String idUsuario,
    required Map<String, String> campos,
    File? fotoFloreria,
  }) async {
    try {
      final url = Uri.parse('$baseUrl/movil/actualizar_perfil_floreria.php');
      var request = http.MultipartRequest('POST', url);

      request.fields['id_floreria'] = idFloreria;
      request.fields['id_usuario'] = idUsuario;
      campos.forEach((key, value) {
        if (value.isNotEmpty) {
          request.fields[key] = value;
        }
      });

      if (fotoFloreria != null) {
        bool fileExists = await fotoFloreria.exists();
        if (fileExists) {
          request.files.add(await http.MultipartFile.fromPath(
            'foto_floreria',
            fotoFloreria.path,
          ));
        }
      }

      final streamed = await request.send();
      final respStr = await streamed.stream.bytesToString();

      if (streamed.statusCode == 200) {
        return jsonDecode(respStr);
      } else {
        return {
          "success": false,
          "message": "Error del servidor: Código ${streamed.statusCode}"
        };
      }
    } on http.ClientException catch (e) {
      return {
        "success": false,
        "message": "Error de conexión: No se pudo actualizar el perfil"
      };
    } on SocketException catch (e) {
      return {
        "success": false,
        "message": "Error de red: Verifica tu conexión a internet"
      };
    } on TimeoutException catch (e) {
      return {
        "success": false,
        "message": "Tiempo de espera agotado: Intenta nuevamente"
      };
    } catch (e) {
      return {
        "success": false,
        "message": "Error inesperado: ${e.toString()}"
      };
    }
  }

  static Future<Map<String, dynamic>> obtenerCalificacionesFloreria(int idFloreria) async {
    try {
      final url = Uri.parse('$baseUrl/movil/obtener_calificaciones_floreria.php');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'id_floreria': idFloreria}),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        return result;
      } else {
        return {
          'success': false,
          'message': 'Error del servidor: Código ${response.statusCode}'
        };
      }
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: No se pudieron obtener las calificaciones'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'message': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'message': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  // ----------------------------
  // CALIFICACIONES
  // ----------------------------
  static Future<Map<String, dynamic>> calificarPedido({
    required int idPedido,
    required int idCliente,
    required int calificacion,
    String comentario = '',
  }) async {
    try {
      final url = Uri.parse('$baseUrl/movil/resenas.php');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'id_pedido': idPedido,
          'id_cliente': idCliente,
          'calificacion': calificacion,
          'comentario': comentario,
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return {
        'success': false,
        'message': 'Error del servidor: Código ${response.statusCode}'
      };
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: No se pudo calificar el pedido'
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'message': 'Error de red: Verifica tu conexión a internet'
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'message': 'Tiempo de espera agotado: Intenta nuevamente'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  static Future<Map<String, dynamic>> verificarCalificacionPedido(int idPedido) async {
    try {
      final url = Uri.parse('$baseUrl/movil/verificar_calificacion.php?id_pedido=$idPedido');
      final response = await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return {
        'success': false,
        'tiene_calificacion': false
      };
    } on http.ClientException catch (e) {
      return {
        'success': false,
        'tiene_calificacion': false
      };
    } on SocketException catch (e) {
      return {
        'success': false,
        'tiene_calificacion': false
      };
    } on TimeoutException catch (e) {
      return {
        'success': false,
        'tiene_calificacion': false
      };
    } catch (e) {
      return {
        'success': false,
        'tiene_calificacion': false
      };
    }
  }
}