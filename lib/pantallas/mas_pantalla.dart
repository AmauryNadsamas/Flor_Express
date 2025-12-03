import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:floreriaexpressapp/pantallas/notificaciones_pantalla.dart';
import 'package:floreriaexpressapp/pantallas/favoritos_pantalla.dart';
import 'package:floreriaexpressapp/pantallas/mi_perfil_pantalla.dart';
import 'package:floreriaexpressapp/pantallas/mis_resenas_pantalla.dart';
import 'package:floreriaexpressapp/pantallas/mis_direcciones_pantalla.dart';
import 'package:floreriaexpressapp/servicios/api_service.dart';
import 'package:cherry_toast/cherry_toast.dart';
import 'package:cherry_toast/resources/arrays.dart';

class MasPantalla extends StatefulWidget {
  final int idCliente;
  final String nombreUsuario; // NUEVO: Recibir nombre
  final String fotoPerfil;    // NUEVO: Recibir foto

  const MasPantalla({
    super.key,
    required this.idCliente,
    required this.nombreUsuario, // NUEVO: Parámetro requerido
    required this.fotoPerfil,    // NUEVO: Parámetro requerido
  });

  @override
  State<MasPantalla> createState() => _MasPantallaState();
}

class _MasPantallaState extends State<MasPantalla> {
  final Color verdeLima = const Color(0xFFAFC000);
  final Color grisClaro = const Color(0xFFF2F2F2);
  final Color morado = const Color(0xFFC33A94);

  Map<String, dynamic> _userData = {};
  bool _isLoading = true;
  String _errorMessage = '';
  int _contadorNotificaciones = 0;

  @override
  void initState() {
    super.initState();
    _cargarDatosUsuario();
    _cargarContadorNotificaciones();
  }

  Future<void> _cargarContadorNotificaciones() async {
    try {
      final resultado = await ApiService.obtenerContadorNotificaciones(widget.idCliente);

      if (resultado['success'] == true && mounted) {
        setState(() {
          _contadorNotificaciones = resultado['no_leidas'] ?? 0;
        });
        print('✅ Contador de notificaciones: $_contadorNotificaciones');
      } else {
        print('❌ Error cargando contador: ${resultado['message']}');
      }
    } catch (e) {
      print('❌ Error cargando contador de notificaciones: $e');
    }
  }

  Future<void> _recargarContador() async {
    await _cargarContadorNotificaciones();
  }

  Future<void> _cargarDatosUsuario() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = '';
      });

      if (widget.idCliente <= 0) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Error: ID de cliente no válido';
        });
        return;
      }

      await _cargarPerfilPorIdCliente(widget.idCliente);
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Error inesperado: ${e.toString()}';
      });
      _mostrarError('Error al cargar el perfil: $e');
    }
  }

  Future<void> _cargarPerfilPorIdCliente(int idCliente) async {
    try {
      final response = await ApiService.obtenerPerfilCliente(idCliente.toString());

      if (response['status'] == 'success' && response['user_data'] != null) {
        setState(() {
          _userData = response['user_data'];
          _isLoading = false;
          _errorMessage = '';
        });
      } else {
        final mensaje = response['mensaje'] ?? 'Error al cargar perfil';
        setState(() {
          _isLoading = false;
          _errorMessage = mensaje;
        });
        _mostrarError(mensaje);
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Error de conexión: ${e.toString()}';
      });
      _mostrarError('Error de conexión al cargar perfil');
    }
  }

  // Métodos CherryToast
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

  void _navegarAMiPerfil() async {
    try {
      if (_userData.isEmpty) {
        _mostrarError('Información del usuario no disponible.');
        return;
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => MiPerfilPantalla(
            userData: _userData,
            userId: widget.idCliente,
            onProfileUpdated: _cargarDatosUsuario,
          ),
        ),
      );
    } catch (e) {
      _mostrarError('Error al navegar al perfil: $e');
    }
  }

  // MÉTODOS ACTUALIZADOS: Prioridad de datos
  String _obtenerNombreCompleto() {
    // PRIORIDAD 1: Nombre recibido del constructor
    if (widget.nombreUsuario.isNotEmpty && widget.nombreUsuario != 'Usuario') {
      return widget.nombreUsuario;
    }

    // PRIORIDAD 2: Nombre de la base de datos
    final nombre = _userData['nombre'] ?? '';
    final apellidos = _userData['apellidos'] ?? '';

    if (nombre.isEmpty && apellidos.isEmpty) {
      return 'Usuario';
    }

    return '$nombre $apellidos'.trim();
  }

  String _obtenerUsuario() {
    final usuario = _userData['usuario'] ?? '';
    return usuario.isNotEmpty ? '@$usuario' : '@usuario';
  }

  String _obtenerEmail() {
    return _userData['email'] ?? 'correo@ejemplo.com';
  }

  String _obtenerFotoPerfil() {
    // PRIORIDAD 1: Foto recibida del constructor
    if (widget.fotoPerfil.isNotEmpty && widget.fotoPerfil != 'assets/images/usuario.jpg') {
      return widget.fotoPerfil;
    }

    // PRIORIDAD 2: Foto de la base de datos
    final foto = _userData['foto_perfil'] ?? '';

    // PRIORIDAD 3: Imagen por defecto
    return foto.isEmpty ? 'assets/images/usuario.jpg' : foto;
  }

  // MÉTODO CERRAR SESIÓN
  Future<void> _cerrarSesion() async {
    try {
      bool confirmar = await _mostrarDialogoConfirmacion();

      if (!confirmar) return;

      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      _mostrarInfo('Sesión cerrada correctamente');

      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(
            context,
            '/login',
                (route) => false
        );
      }
    } catch (e) {
      _mostrarError('Error al cerrar sesión. Intenta nuevamente.');
    }
  }

  Future<bool> _mostrarDialogoConfirmacion() async {
    return await showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Cerrar sesión'),
          content: const Text('¿Estás seguro de que quieres cerrar sesión?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Cerrar sesión', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    ) ?? false;
  }

  Widget _iconoCircular(IconData icono, {VoidCallback? onTap}) {
    return Container(
      decoration: BoxDecoration(
        color: morado,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: IconButton(
        onPressed: onTap,
        icon: Icon(icono, color: const Color(0xFFF2B9E2)),
        iconSize: 24,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F2),
      body: SafeArea(
        child: Column(
          children: [
            // ENCABEZADO
            Container(
              margin: const EdgeInsets.all(10),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              height: 70,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFAFC000), const Color(0xFFC3D600)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: verdeLima.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const SizedBox(width: 10),
                  const Text(
                    'Mi Perfil',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 24,
                    ),
                  ),
                  const Spacer(),
                ],
              ),
            ),

            const SizedBox(height: 10),

            // CONTENIDO PRINCIPAL
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                child: Column(
                  children: [
                    // Mostrar loading o error
                    if (_isLoading) _buildLoadingIndicator(),
                    if (_errorMessage.isNotEmpty) _buildErrorWidget(),

                    // Tarjeta de usuario - ACTUALIZADA
                    if (!_isLoading && _errorMessage.isEmpty) _buildUserCard(),

                    const SizedBox(height: 20),

                    // Lista de opciones del perfil
                    if (!_isLoading) _buildOptionsList(),

                    const SizedBox(height: 25),

                    // Botón "Cerrar sesión"
                    if (!_isLoading) _buildLogoutButton(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingIndicator() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: const Column(
        children: [
          CircularProgressIndicator(color: Color(0xFFAFC000)),
          SizedBox(height: 16),
          Text('Cargando perfil...'),
        ],
      ),
    );
  }

  Widget _buildErrorWidget() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 40),
          const SizedBox(height: 10),
          Text(
            _errorMessage,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.red),
          ),
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: _cargarDatosUsuario,
            style: ElevatedButton.styleFrom(backgroundColor: verdeLima),
            child: const Text('Reintentar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildUserCard() {
    final fotoPerfil = _obtenerFotoPerfil();
    final nombreCompleto = _obtenerNombreCompleto();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 25, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          // Foto de perfil centrada
          Stack(
            alignment: Alignment.center,
            children: [
              CircleAvatar(
                radius: 40,
                backgroundImage: fotoPerfil.startsWith('http')
                    ? NetworkImage(fotoPerfil) as ImageProvider
                    : (fotoPerfil.startsWith('assets/')
                    ? AssetImage(fotoPerfil)
                    : const AssetImage('assets/images/usuario.jpg')),
                onBackgroundImageError: (exception, stackTrace) {
                  print('❌ Error cargando imagen de perfil: $exception');
                },
              ),
              // Icono de edición
              Positioned(
                bottom: 0,
                right: 0,
                child: GestureDetector(
                  onTap: _navegarAMiPerfil,
                  child: Container(
                    decoration: BoxDecoration(
                      color: verdeLima,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    padding: const EdgeInsets.all(6),
                    child: const Icon(
                      Icons.edit,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),

          // Información del usuario
          Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                _obtenerUsuario(),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                _obtenerEmail(),
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                nombreCompleto,
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.black54,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOptionsList() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildOptionItem(
            Icons.favorite_border,
            "Favoritos",
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) =>  FavoritosPantalla(idCliente: widget.idCliente))),
          ),
          _buildOptionItem(
            Icons.notifications_none,
            "Notificaciones",
            badge: _contadorNotificaciones > 0 ? _contadorNotificaciones.toString() : null,
            onTap: () async {
              await Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => NotificacionesPantalla(idCliente: widget.idCliente)
                  )
              );
              _recargarContador();
            },
          ),
          _buildOptionItem(
            Icons.rate_review_outlined,
            "Mis reseñas",
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) =>  MisResenasPantalla(idCliente: widget.idCliente))),
          ),
          _buildOptionItem(
            Icons.location_on_outlined,
            "Mis direcciones",
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) =>  MisDireccionesPantalla(idCliente: widget.idCliente))),
          ),
        ],
      ),
    );
  }

  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      height: 45,
      child: ElevatedButton(
        onPressed: _cerrarSesion,
        style: ElevatedButton.styleFrom(
          backgroundColor: verdeLima,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          elevation: 3,
        ),
        child: const Text(
          "Cerrar sesión",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
    );
  }

  Widget _buildOptionItem(IconData icono, String texto, {String? badge, VoidCallback? onTap}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: GestureDetector(
        onTap: onTap,
        child: Row(
          children: [
            Icon(icono, color: Colors.black54),
            const SizedBox(width: 15),
            Expanded(
              child: Text(
                texto,
                style: const TextStyle(
                  fontSize: 16,
                  color: Colors.black87,
                ),
              ),
            ),
            if (badge != null && badge.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: morado,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  badge,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}