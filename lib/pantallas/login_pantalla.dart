import 'package:floreriaexpressapp/Florerias/inicio_floreria.dart';
import 'package:floreriaexpressapp/pantallas/splas_cargandoflores_pantalla.dart';
import 'package:flutter/material.dart';
import 'package:floreriaexpressapp/pantallas/inicio_pantalla_clientes.dart';
import 'package:floreriaexpressapp/pantallas/registrar_pantalla.dart';
import 'package:floreriaexpressapp/pantallas/recuperar_contrasena_pantalla.dart';
import 'package:floreriaexpressapp/pantallas/completar_registro_pantalla.dart';
import 'package:floreriaexpressapp/servicios/api_service.dart';
import 'package:floreriaexpressapp/servicios/auth_google.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:cherry_toast/cherry_toast.dart';
import 'package:cherry_toast/resources/arrays.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'floreria_spash.dart';

class LoginPantalla extends StatefulWidget {
  const LoginPantalla({super.key});

  @override
  State<LoginPantalla> createState() => _LoginPantallaState();
}

class _LoginPantallaState extends State<LoginPantalla> {
  final _identificacionController = TextEditingController();
  final _passwordController = TextEditingController();

  String? _identificacionError;
  String? _passwordError;
  bool _mostrarContrasena = false;
  bool _cargando = false;

  void _limpiarErrores() {
    setState(() {
      _identificacionError = null;
      _passwordError = null;
    });
  }

  void _iniciarSesion() async {
    _limpiarErrores();

    final identificacion = _identificacionController.text.trim();
    final password = _passwordController.text.trim();

    bool isValid = true;

    if (identificacion.isEmpty) {
      _identificacionError = 'Por favor ingresa tu correo electrónico o usuario.';
      isValid = false;
    }

    if (password.isEmpty) {
      _passwordError = 'Por favor ingresa tu contraseña.';
      isValid = false;
    } else if (password.length < 6) {
      _passwordError = 'La contraseña debe tener al menos 6 caracteres.';
      isValid = false;
    }

    if (!isValid) {
      setState(() {});
      return;
    }

    setState(() => _cargando = true);

    try {
      final response = await ApiService.loginTradicional(identificacion, password);

      setState(() => _cargando = false);

      // ✅ DEBUG EXTENDIDO - ANALIZAR LA RESPUESTA COMPLETA
      print('=== 🎯 DEBUG COMPLETO DEL LOGIN ===');
      print('📦 Respuesta completa: ${jsonEncode(response)}');
      print('================================');

      if (response['success'] == true) {
        final userId = response['user_id'];
        final rol = response['rol'];
        final userData = response['user_data'] ?? {};

        // ✅ CORRECCIÓN: Obtener IDs correctamente
        final int idCliente = response['id_cliente'] ?? userData['id_cliente'] ?? 0;
        final int idFloreria = response['id_floreria'] ?? userData['id_floreria'] ?? 0;

        // ✅ DEBUG DETALLADO DE FOTO
        print('=== 🔍 ANALISIS DE FOTO DE PERFIL ===');
        print('Rol: $rol');
        print('User Data completo: $userData');
        print('Foto cruda de la API: ${userData['foto_perfil']}');
        print('Tipo de dato foto: ${userData['foto_perfil']?.runtimeType}');
        print('¿Está vacía?: ${userData['foto_perfil']?.isEmpty}');
        print('¿Es null?: ${userData['foto_perfil'] == null}');
        print('¿Es "null" string?: ${userData['foto_perfil'] == "null"}');
        print('================================');

        // ✅ CORRECCIÓN MEJORADA: Manejo de foto de perfil
        String nombreUsuario = 'Usuario';
        String fotoPerfil = 'assets/images/usuario.jpg';

        if (rol == 'cliente') {
          nombreUsuario = _obtenerNombreUsuario(userData, identificacion);
          fotoPerfil = await _obtenerFotoPerfilConVerificacion(userData, rol);

          print('✅ Cliente - Nombre: $nombreUsuario, Foto: $fotoPerfil');

          if (idCliente == 0) {
            _mostrarError('Error: No se pudo obtener el ID del cliente');
            return;
          }

          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => SplasCargandoFloresPantalla(
                nombreUsuario: nombreUsuario,
                fotoPerfil: fotoPerfil,
                idCliente: idCliente,
              ),
            ),
          );
        }
        else if (rol == 'floreria') {
          nombreUsuario = userData['nombre_floreria'] ??
              userData['nombre'] ??
              userData['usuario'] ??
              identificacion;

          fotoPerfil = await _obtenerFotoPerfilConVerificacion(userData, rol);

          print('✅ Floreria - Nombre: $nombreUsuario, Foto: $fotoPerfil');

          // ✅ Obtener id_floreria del servidor
          final int idFloreria = response['id_floreria'] ?? userData['id_floreria'] ?? 0;

          // ✅ Asegurarnos de tener el user_id (idUsuario)
          final int idUsuario = userId; // Este ya lo tienes del login

          print('🔑 IDs obtenidos - Floreria: $idFloreria, Usuario: $idUsuario');

          if (idFloreria == 0) {
            _mostrarError('Error: No se pudo obtener el ID de la florería');
            return;
          }

          if (idUsuario == 0) {
            _mostrarError('Error: No se pudo obtener el ID de usuario');
            return;
          }

          // ✅ Navegar al splash de florería con todos los datos
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => SplashCargandoFloreriaPantalla(
                idFloreria: idFloreria,
                idUsuario: idUsuario,
                nombreFloreria: nombreUsuario,
                fotoPerfil: fotoPerfil,
              ),
            ),
          );
        } else {
          _mostrarError('Rol no reconocido: $rol');
        }
      } else {
        _mostrarError(response['message'] ?? 'Error en el inicio de sesión');
      }
    } catch (e) {
      setState(() => _cargando = false);
      _mostrarError('Error de conexión: $e');
    }
  }

  String _obtenerNombreUsuario(Map<String, dynamic> userData, String identificacion) {
    // Prioridad: nombre + apellidos > nombre > usuario > email > identificacion
    final nombre = userData['nombre'] ?? '';
    final apellidos = userData['apellidos'] ?? '';
    final usuario = userData['usuario'] ?? '';
    final email = userData['email'] ?? '';

    if (nombre.isNotEmpty && apellidos.isNotEmpty) {
      return '$nombre $apellidos';
    } else if (nombre.isNotEmpty) {
      return nombre;
    } else if (usuario.isNotEmpty) {
      return usuario;
    } else if (email.isNotEmpty) {
      return email;
    } else {
      return identificacion;
    }
  }

  // ✅ MÉTODO MEJORADO: Manejo robusto de fotos de perfil CON ROL
  String _obtenerFotoPerfil(Map<String, dynamic> userData, String rol) {
    try {
      final foto = userData['foto_perfil']?.toString() ?? '';

      print('🔍 Analizando foto de perfil: "$foto" - Rol: $rol');

      // Verificar si la foto es válida y no está vacía
      if (foto.isNotEmpty && foto != 'null' && foto != 'NULL') {
        // Si ya es una URL completa, usarla directamente
        if (foto.startsWith('http')) {
          print('✅ URL completa encontrada: $foto');
          return foto;
        }
        // Si es solo un nombre de archivo, construir la URL
        else if (foto.contains('.') && !foto.contains('/')) {
          // Determinar carpeta según el rol
          final String baseUrl = 'https://violet-bat-572358.hostingersite.com/flor_express/uploads/';
          final String folder = rol == 'floreria' ? 'florerias' : 'clientes';
          final String urlCompleta = '$baseUrl$folder/$foto';
          print('✅ Construyendo URL para $rol: $urlCompleta');
          return urlCompleta;
        }
      }

      print('❌ Foto no válida o vacía, usando imagen por defecto');
      return 'assets/images/usuario.jpg';
    } catch (e) {
      print('❌ Error procesando foto: $e');
      return 'assets/images/usuario.jpg';
    }
  }

// ✅ MÉTODO ACTUALIZADO: Con verificación Y ROL
  Future<String> _obtenerFotoPerfilConVerificacion(Map<String, dynamic> userData, String rol) async {
    try {
      final foto = userData['foto_perfil']?.toString() ?? '';

      print('🔍 Analizando foto de perfil: "$foto" - Rol: $rol');

      if (foto.isNotEmpty && foto != 'null' && foto != 'NULL') {
        String urlFinal = foto;

        // Construir URL si es necesario
        if (!foto.startsWith('http') && foto.contains('.') && !foto.contains('/')) {
          final String baseUrl = 'https://violet-bat-572358.hostingersite.com/flor_express/uploads/';
          final String folder = rol == 'floreria' ? 'florerias' : 'clientes';
          urlFinal = '$baseUrl$folder/$foto';
          print('🔄 URL construida: $urlFinal');
        }

        // Verificar si la imagen existe
        if (urlFinal.startsWith('http')) {
          final existe = await _verificarImagenExiste(urlFinal);
          if (existe) {
            print('✅ Imagen verificada y accesible: $urlFinal');
            return urlFinal;
          } else {
            print('❌ Imagen no accesible: $urlFinal');
            // Intentar con diferentes formatos
            final urlAlternativa = await _intentarFormatosAlternativos(urlFinal);
            if (urlAlternativa != urlFinal) {
              final existeAlt = await _verificarImagenExiste(urlAlternativa);
              if (existeAlt) {
                print('✅ Imagen alternativa encontrada: $urlAlternativa');
                return urlAlternativa;
              }
            }
          }
        }
      }

      print('🎯 Usando imagen por defecto');
      return 'assets/images/usuario.jpg';
    } catch (e) {
      print('❌ Error procesando foto: $e');
      return 'assets/images/usuario.jpg';
    }
  }

// ✅ NUEVO MÉTODO: Intentar diferentes formatos de imagen
  Future<String> _intentarFormatosAlternativos(String url) async {
    try {
      final uri = Uri.parse(url);
      final path = uri.path;

      // Intentar diferentes extensiones
      final extensiones = ['.jpg', '.jpeg', '.png', '.webp'];
      final basePath = path.substring(0, path.lastIndexOf('.'));

      for (final ext in extensiones) {
        final urlAlternativa = '${uri.scheme}://${uri.host}${basePath}$ext';
        final existe = await _verificarImagenExiste(urlAlternativa);
        if (existe) {
          print('🔄 Encontrada alternativa: $urlAlternativa');
          return urlAlternativa;
        }
      }

      return url;
    } catch (e) {
      return url;
    }
  }

  // ✅ NUEVO MÉTODO: Verificar si la URL de imagen es accesible
  Future<bool> _verificarImagenExiste(String url) async {
    try {
      if (url.startsWith('assets/')) {
        return true; // Las assets siempre existen
      }

      final response = await http.head(Uri.parse(url));
      return response.statusCode == 200;
    } catch (e) {
      print('❌ Imagen no accesible: $url - Error: $e');
      return false;
    }
  }


  void _navegarARecuperarContrasena() {
    _limpiarErrores();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RecuperarContrasenaPantalla()),
    );
  }

  void _navegarARegistro() {
    _limpiarErrores();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RegistrarPantalla()),
    );
  }

  // MÉTODO DE GOOGLE EXISTENTE - SIN CAMBIOS
  Future<void> _iniciarSesionConGoogle() async {
    try {
      print('Iniciando sesión con Google...');

      final userCredential = await GoogleSignInService.signInWithGoogle();

      if (userCredential != null && userCredential.user != null) {
        final user = userCredential.user!;
        final userEmail = user.email ?? '';

        if (userEmail.isEmpty) {
          _mostrarError('No se pudo obtener el email de Google');
          return;
        }

        print('Usuario de Google obtenido: ${user.displayName} - $userEmail');

        // Mostrar indicador de carga
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const Center(
            child: CircularProgressIndicator(),
          ),
        );

        try {
          final url = Uri.parse("https://violet-bat-572358.hostingersite.com/flor_express/movil/google_signin.php");

          final response = await http.post(
              url,
              body: {
                'uid': user.uid,
                'name': user.displayName ?? '',
                'email': user.email ?? '',
                'photoURL': user.photoURL ?? '',
                'provider': 'google',
              }
          ).timeout(const Duration(seconds: 10));

          // Cerrar el diálogo de carga
          if (mounted) Navigator.of(context).pop();

          print('=== RESPUESTA DEL SERVIDOR GOOGLE ===');
          print('Status: ${response.statusCode}');
          print('Body: ${response.body}');

          final responseBody = response.body.trim();

          // Si es HTML, hay un error
          if (responseBody.startsWith('<!DOCTYPE') || responseBody.startsWith('<html>')) {
            _mostrarError('Error: Archivo PHP no encontrado o con error');
            return;
          }

          final serverResponse = jsonDecode(responseBody);

          // DEBUG: Verificar el tipo de user_id
          print('Tipo de user_id recibido: ${serverResponse['user_id'].runtimeType}');
          print('Valor de user_id recibido: ${serverResponse['user_id']}');

          if (serverResponse['success'] == true) {
            _mostrarExito('Inicio de sesión con Google exitoso');

            // ✅ OBTENER id_cliente DEL SERVIDOR
            final dynamic userIdRaw = serverResponse['user_id'];
            final dynamic idClienteRaw = serverResponse['id_cliente'];
            final userData = serverResponse['user_data'] ?? {};

            final int userId;
            final int idCliente;

            // Convertir user_id
            if (userIdRaw is String) {
              userId = int.tryParse(userIdRaw) ?? 0;
            } else if (userIdRaw is int) {
              userId = userIdRaw;
            } else {
              userId = 0;
            }

            // Convertir id_cliente (prioridad: nivel principal > user_data)
            if (idClienteRaw is String) {
              idCliente = int.tryParse(idClienteRaw) ?? 0;
            } else if (idClienteRaw is int) {
              idCliente = idClienteRaw;
            } else if (userData['id_cliente'] != null) {
              if (userData['id_cliente'] is String) {
                idCliente = int.tryParse(userData['id_cliente']) ?? 0;
              } else {
                idCliente = userData['id_cliente'] ?? 0;
              }
            } else {
              idCliente = 0;
            }

            final needsProfileCompletion = serverResponse['needs_profile_completion'] ?? true;

            print('User ID convertido: $userId');
            print('ID Cliente convertido: $idCliente');
            print('Needs Profile Completion: $needsProfileCompletion');

            if (idCliente == 0) {
              _mostrarError('Error: No se pudo obtener el ID del cliente');
              return;
            }

            await Future.delayed(const Duration(seconds: 2));

            if (needsProfileCompletion) {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (context) => CompletarRegistroPantalla(
                    userId: userId,
                    userData: {
                      'name': user.displayName ?? '',
                      'email': user.email ?? '',
                      'photoUrl': user.photoURL ?? '',
                    },
                  ),
                ),
              );
            } else {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (context) => SplasCargandoFloresPantalla(
                    nombreUsuario: user.displayName ?? '',
                    fotoPerfil: user.photoURL ?? 'assets/images/usuario.jpg',
                    idCliente: idCliente,
                  ),
                ),
              );
            }
          } else {
            _mostrarError(serverResponse['message'] ?? 'Error en el login con Google');
          }
        } catch (e) {
          // Cerrar el diálogo de carga si hay error
          if (mounted) Navigator.of(context).pop();
          _mostrarError('Error: ${e.toString()}');
        }

      } else {
        _mostrarError('No se pudo obtener la información del usuario de Google');
      }
    } catch (e) {
      print('Error completo en Google Sign-In: $e');
      _mostrarError('Error al iniciar sesión con Google: ${e.toString()}');
    }
  }

  // Métodos para notificaciones CherryToast
  void _mostrarExito(String mensaje) {
    CherryToast.success(
      title: const Text('¡Éxito!', style: TextStyle(fontWeight: FontWeight.bold)),
      description: Text(mensaje),
      animationType: AnimationType.fromTop,
      autoDismiss: true,
      displayCloseButton: false,
    ).show(context);
  }

  void _mostrarError(String mensaje) {
    CherryToast.error(
      title: const Text('Error', style: TextStyle(fontWeight: FontWeight.bold)),
      description: Text(mensaje),
      animationType: AnimationType.fromTop,
      autoDismiss: true,
      displayCloseButton: true,
    ).show(context);
  }

  void _mostrarInfo(String mensaje) {
    CherryToast.info(
      title: const Text('Información', style: TextStyle(fontWeight: FontWeight.bold)),
      description: Text(mensaje),
      animationType: AnimationType.fromTop,
      autoDismiss: true,
      displayCloseButton: false,
    ).show(context);
  }

  Widget _campoTexto({
    required String label,
    required TextEditingController controller,
    IconData? icon,
    bool esPassword = false,
    TextInputType tipo = TextInputType.text,
    String? errorText,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      child: TextFormField(
        controller: controller,
        obscureText: esPassword && !_mostrarContrasena,
        keyboardType: tipo,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Color(0xFF444444)),
          prefixIcon: icon != null
              ? Icon(icon, color: const Color(0xFF717273))
              : null,
          suffixIcon: esPassword
              ? IconButton(
            icon: Icon(
              _mostrarContrasena ? Icons.visibility : Icons.visibility_off,
              color: const Color(0xFF717273),
            ),
            onPressed: () {
              setState(() {
                _mostrarContrasena = !_mostrarContrasena;
              });
            },
          )
              : null,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: const BorderSide(color: Color(0xFFA1A1A1), width: 1.5),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: const BorderSide(color: Color(0xFFafc000), width: 1.8),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: const BorderSide(color: Colors.red, width: 1.5),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: const BorderSide(color: Colors.red, width: 1.8),
          ),
          errorText: errorText,
        ),
        style: const TextStyle(color: Color(0xFF444444)),
      ),
    );
  }

  Widget _botonRedSocial({
    required String assetImage,
    required String texto,
    required Color colorFondo,
    Color colorTexto = Colors.white,
    Color? colorIcono,
    required VoidCallback onPressed,
  }) {
    return Expanded(
      child: Container(
        height: 50,
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: colorFondo,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 2,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                assetImage,
                width: 24,
                height: 24,
                color: colorIcono,
              ),
              const SizedBox(width: 8),
              Text(
                texto,
                style: TextStyle(
                  color: colorTexto,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _botonIniciarSesion() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: _cargando ? null : _iniciarSesion,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFafc000),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: _cargando
            ? const SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
          ),
        )
            : const Text(
          "Iniciar sesión",
          style: TextStyle(
            fontSize: 18,
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color rosa = Color(0xFFC33A94);
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    // Detectar si es tablet
    final bool isTablet = screenWidth > 600;
    final bool isLargeTablet = screenWidth > 900;

    return Scaffold(
      backgroundColor: const Color(0xFFEFEDED),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: isLargeTablet ? 80 : isTablet ? 40 : 24,
            vertical: isTablet ? 40 : 20,
          ),
          child: Column(
            children: [
              // Logo y título
              SizedBox(height: isTablet ? 40 : 20),
              CircleAvatar(
                backgroundColor: Colors.white,
                radius: isLargeTablet ? 70 : isTablet ? 60 : 50,
                child: ClipOval(
                  child: Image(
                    image: const AssetImage('assets/images/florExplress.png'),
                    fit: BoxFit.cover,
                    width: isLargeTablet ? 140 : isTablet ? 120 : 100,
                    height: isLargeTablet ? 140 : isTablet ? 120 : 100,
                  ),
                ),
              ),
              SizedBox(height: isTablet ? 25 : 15),
              Text(
                "Iniciar Sesión",
                style: TextStyle(
                  color: const Color(0xffafc000),
                  fontSize: isLargeTablet ? 36 : isTablet ? 32 : 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: isTablet ? 40 : 30),

              // Formulario de login
              Container(
                padding: EdgeInsets.all(isLargeTablet ? 32 : isTablet ? 28 : 24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(isTablet ? 24 : 20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black26.withOpacity(0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    _campoTexto(
                      label: "Correo electrónico o usuario",
                      controller: _identificacionController,
                      icon: Icons.person_outline,
                      tipo: TextInputType.text,
                      errorText: _identificacionError,
                    ),
                    _campoTexto(
                      label: "Contraseña",
                      controller: _passwordController,
                      icon: Icons.lock_outline,
                      esPassword: true,
                      errorText: _passwordError,
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _navegarARecuperarContrasena,
                        child: Text(
                          "Recuperar contraseña",
                          style: TextStyle(
                            color: const Color(0xFFC33A94),
                            fontWeight: FontWeight.bold,
                            fontSize: isTablet ? 16 : 14,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: isTablet ? 25 : 20),
                    _botonIniciarSesion(),
                  ],
                ),
              ),

              SizedBox(height: isTablet ? 40 : 30),

              // Separador
              Row(
                children: [
                  Expanded(
                    child: Divider(
                      color: rosa,
                      thickness: 2,
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: isTablet ? 20 : 15),
                    child: Text(
                      'Iniciar sesión con',
                      style: TextStyle(
                        color: rosa,
                        fontSize: isTablet ? 16 : 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Divider(
                      color: rosa,
                      thickness: 2,
                    ),
                  ),
                ],
              ),

              SizedBox(height: isTablet ? 25 : 20),

              // Botones de redes sociales - Layout responsivo para tablet
              if (isLargeTablet)
                Row(
                  children: [
                    Expanded(
                      flex: 1,
                      child: _botonRedSocial(
                        assetImage: 'assets/images/google.png',
                        texto: 'Iniciar con Google',
                        colorFondo: Colors.white,
                        colorTexto: Colors.black87,
                        onPressed: _iniciarSesionConGoogle,
                      ),
                    ),
                    SizedBox(width: 20),
                    Expanded(
                      flex: 1,
                      child: _botonRedSocial(
                        assetImage: 'assets/images/facebook.png',
                        texto: 'Iniciar con Facebook',
                        colorFondo: const Color(0xFF1877F2),
                        onPressed: () {
                          _mostrarInfo('Inicio de sesión con Facebook no disponible actualmente');
                        },
                      ),
                    ),
                  ],
                )
              else if (isTablet)
                Column(
                  children: [
                    SizedBox(
                      width: screenWidth * 0.6,
                      child: _botonRedSocial(
                        assetImage: 'assets/images/google.png',
                        texto: 'Iniciar sesión con Google',
                        colorFondo: Colors.white,
                        colorTexto: Colors.black87,
                        onPressed: _iniciarSesionConGoogle,
                      ),
                    ),
                    SizedBox(height: 15),
                    SizedBox(
                      width: screenWidth * 0.6,
                      child: _botonRedSocial(
                        assetImage: 'assets/images/facebook.png',
                        texto: 'Iniciar sesión con Facebook',
                        colorFondo: const Color(0xFF1877F2),
                        onPressed: () {
                          _mostrarInfo('Inicio de sesión con Facebook no disponible actualmente');
                        },
                      ),
                    ),
                  ],
                )
              else
                Row(
                  children: [
                    _botonRedSocial(
                      assetImage: 'assets/images/google.png',
                      texto: 'Google',
                      colorFondo: Colors.white,
                      colorTexto: Colors.black87,
                      onPressed: _iniciarSesionConGoogle,
                    ),
                    const SizedBox(width: 15),
                    _botonRedSocial(
                      assetImage: 'assets/images/facebook.png',
                      texto: 'Facebook',
                      colorFondo: const Color(0xFF1877F2),
                      onPressed: () {
                        _mostrarInfo('Inicio de sesión con Facebook no disponible actualmente');
                      },
                    ),
                  ],
                ),

              SizedBox(height: isTablet ? 40 : 30),

              // Enlace para registrarse
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "¿No tienes cuenta? ",
                    style: TextStyle(
                      color: const Color(0xFFafc000),
                      fontSize: isTablet ? 16 : 14,
                    ),
                  ),
                  TextButton(
                    onPressed: _navegarARegistro,
                    child: Text(
                      "Crear cuenta",
                      style: TextStyle(
                        color: const Color(0xFFC33A94),
                        fontWeight: FontWeight.bold,
                        fontSize: isTablet ? 16 : 14,
                      ),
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

  @override
  void dispose() {
    _identificacionController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}