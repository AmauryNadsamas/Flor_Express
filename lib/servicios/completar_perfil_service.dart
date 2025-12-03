import 'dart:convert';
import 'package:http/http.dart' as http;

class CompletarPerfilService {
  static const String baseUrl = "https://violet-bat-572358.hostingersite.com/flor_express/movil";

  static Future<Map<String, dynamic>> completarPerfil({
    required int userId,
    required String nombre,
    required String apellidos,
    required String telefono,
    required String fechaNacimiento,
    required String usuario,
  }) async {
    try {
      final url = Uri.parse("$baseUrl/completar_perfil.php");
      print('=== DATOS ENVIADOS AL SERVIDOR ===');
      print('user_id: $userId');
      print('nombre: $nombre');
      print('apellidos: $apellidos');
      print('telefono: $telefono');
      print('fecha_nacimiento: $fechaNacimiento');
      print('usuario: $usuario');
      print('================================');

      final response = await http.post(
          url,
          body: {
            'user_id': userId.toString(),
            'nombre': nombre,
            'apellidos': apellidos,
            'telefono': telefono,
            'fecha_nacimiento': fechaNacimiento,
            'usuario': usuario,
          }
      ).timeout(const Duration(seconds: 10));

      print('=== RESPUESTA DEL SERVIDOR ===');
      print('Status: ${response.statusCode}');
      print('Body: ${response.body}');
      print('============================');

      // Validar que la respuesta sea JSON
      final responseBody = response.body.trim();
      if (responseBody.startsWith('<!DOCTYPE') || responseBody.startsWith('<html>')) {
        return {
          'success': false,
          'message': 'Error del servidor: Respuesta en formato HTML inesperado'
        };
      }

      final decodedResponse = jsonDecode(responseBody);

      // Log adicional para debug
      if (decodedResponse['success'] == true && decodedResponse.containsKey('cliente_verificado')) {
        print('=== CLIENTE VERIFICADO EN BD ===');
        print(decodedResponse['cliente_verificado']);
        print('================================');
      }

      return decodedResponse;

    } catch (e) {
      print('=== ERROR COMPLETO ===');
      print('Error: $e');
      print('=====================');
      return {
        'success': false,
        'message': 'Error de conexión: ${e.toString()}'
      };
    }
  }

  static Future<Map<String, dynamic>> verificarUsuario(String usuario) async {
    try {
      final url = Uri.parse("$baseUrl/verificar_disponibilidad_usuario.php");

      print('=== VERIFICANDO USUARIO ===');
      print('URL: $url');
      print('Usuario a verificar: $usuario');

      final response = await http.post(
          url,
          body: {'usuario': usuario}
      ).timeout(const Duration(seconds: 10));

      print('=== RESPUESTA VERIFICACIÓN ===');
      print('Status: ${response.statusCode}');
      print('Body: ${response.body}');
      print('============================');

      final responseBody = response.body.trim();
      if (responseBody.startsWith('<!DOCTYPE') || responseBody.startsWith('<html>')) {
        return {
          'success': false,
          'message': 'Error del servidor al verificar usuario'
        };
      }

      return jsonDecode(responseBody);
    } catch (e) {
      print('=== ERROR VERIFICACIÓN ===');
      print('Error: $e');
      print('========================');
      return {
        'success': false,
        'message': 'Error de conexión: ${e.toString()}'
      };
    }
  }

  // Método para debug
  static Future<Map<String, dynamic>> debugUsuario(int userId) async {
    try {
      final url = Uri.parse("$baseUrl/debug_perfil.php?user_id=$userId");
      final response = await http.get(url).timeout(const Duration(seconds: 10));

      final responseBody = response.body.trim();
      if (responseBody.startsWith('<!DOCTYPE') || responseBody.startsWith('<html>')) {
        return {
          'success': false,
          'message': 'Error del servidor en debug'
        };
      }

      return jsonDecode(responseBody);
    } catch (e) {
      return {
        'success': false,
        'message': 'Error de conexión: ${e.toString()}'
      };
    }
  }
}