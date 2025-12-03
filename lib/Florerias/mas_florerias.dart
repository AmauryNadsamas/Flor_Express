import 'package:floreriaexpressapp/Florerias/inicio_floreria.dart';
import 'package:floreriaexpressapp/Florerias/mi_perfil_florerias.dart';
import 'package:floreriaexpressapp/Florerias/mis_pedidos_florerias.dart';
import 'package:floreriaexpressapp/Florerias/notificaciones_florerias.dart';
import 'package:floreriaexpressapp/Florerias/pedidos_florerias.dart';
import 'package:flutter/material.dart';
import 'package:floreriaexpressapp/Florerias/menu_inferior_florerias.dart';
import 'package:floreriaexpressapp/Florerias/mis_calificaciones_florerias.dart';
import 'package:floreriaexpressapp/servicios/api_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cherry_toast/cherry_toast.dart';
import 'package:cherry_toast/resources/arrays.dart';

class MasFlorerias extends StatefulWidget {
  final int idFloreria;
  final int idUsuario;
  final String nombreFloreria;
  final String fotoPerfil;

  const MasFlorerias({
    super.key,
    required this.idFloreria,
    required this.idUsuario,
    required this.nombreFloreria,
    required this.fotoPerfil,
  });

  @override
  State<MasFlorerias> createState() => _MasFloreriasState();
}

class _MasFloreriasState extends State<MasFlorerias> {
  Map<String, dynamic>? _perfilFloreria;
  int _notificacionesPendientes = 0;
  bool _isLoading = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _cargarPerfilFloreria();
  }

  Future<void> _cargarPerfilFloreria() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = '';
      });

      print('🔄 Iniciando carga de perfil para florería ID: ${widget.idFloreria}');

      final response = await ApiService.obtenerPerfilFloreria(widget.idFloreria);

      print('📡 Respuesta recibida:');
      print('   Success: ${response['success']}');
      print('   Message: ${response['message']}');

      if (response['success'] == true && mounted) {
        setState(() {
          _perfilFloreria = response['floreria'];
          _notificacionesPendientes = response['notificaciones_pendientes'] ?? 0;
          _isLoading = false;
        });

        print('✅ Perfil cargado exitosamente:');
        print('   Usuario: ${_perfilFloreria?['usuario']}');
        print('   Email: ${_perfilFloreria?['email']}');
        print('   Foto: ${_perfilFloreria?['foto_perfil']}');
        print('   Notificaciones: $_notificacionesPendientes');
      } else {
        print('❌ Error en la respuesta: ${response['message']}');
        if (mounted) {
          setState(() {
            _isLoading = false;
            _errorMessage = response['message'] ?? 'Error al cargar perfil';
          });
        }
      }
    } catch (e) {
      print('❌ Error cargando perfil florería: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Error de conexión: ${e.toString()}';
        });
      }
      _mostrarError('Error al cargar el perfil: $e');
    }
  }

  // Métodos CherryToast - COMPATIBLES CON v1.13.0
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

  String _obtenerUrlImagen(String? imagen) {
    if (imagen == null || imagen.isEmpty) {
      return 'https://via.placeholder.com/150/CCCCCC/FFFFFF?text=Sin+Imagen';
    }

    if (imagen.startsWith('http')) {
      return imagen;
    } else if (imagen.startsWith('assets/')) {
      return imagen;
    } else {
      String baseUrl = "https://violet-bat-572358.hostingersite.com/flor_express";
      if (imagen.startsWith('/')) {
        return '$baseUrl${imagen}';
      } else {
        return '$baseUrl/$imagen';
      }
    }
  }

  Widget _buildImagenPerfil() {
    final imagenUrl = _perfilFloreria?['foto_perfil'];

    if (imagenUrl == null || imagenUrl.toString().isEmpty) {
      return Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          color: Colors.grey[300],
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.store, color: Colors.grey, size: 40),
      );
    }

    if (imagenUrl.startsWith('assets/')) {
      return CircleAvatar(
        radius: 40,
        backgroundImage: AssetImage(imagenUrl),
      );
    } else {
      return ClipOval(
        child: CachedNetworkImage(
          imageUrl: _obtenerUrlImagen(imagenUrl),
          width: 80,
          height: 80,
          fit: BoxFit.cover,
          placeholder: (context, url) => Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.store, color: Colors.grey),
          ),
          errorWidget: (context, url, error) => Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.store, color: Colors.grey),
          ),
        ),
      );
    }
  }

  // MÉTODO CERRAR SESIÓN MEJORADO
  Future<void> _cerrarSesion() async {
    try {
      bool confirmar = await _mostrarDialogoConfirmacion();

      if (!confirmar) return;

      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      _mostrarInfo('Sesión cerrada correctamente');

      // Navegar al login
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
          backgroundColor: Colors.white,
          title: const Text('Cerrar sesión'),
          content: const Text('¿Estás seguro de que quieres cerrar sesión?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
            ),
            Container(
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Cerrar sesión', style: TextStyle(color: Colors.red, fontSize: 13)),
              ),
            ),
          ],
        );
      },
    ) ?? false;
  }

  Widget _iconoCircular(IconData icono, {VoidCallback? onTap}) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFC33A94),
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
    const Color verdeLima = Color(0xFFAFC000);
    const Color morado = Color(0xFFC33A94);

    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F2),
      body: SafeArea(
        child: Column(
          children: [
            // ENCABEZADO MODIFICADO CON FLECHA DE REGRESO
            Container(
              margin: const EdgeInsets.all(10),
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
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
                  // FLECHA DE REGRESO - SOLO SE MUESTRA SI HAY PANTALLA ANTERIOR
                  if (Navigator.canPop(context)) ...[
                    IconButton(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      iconSize: 24,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 40,
                        minHeight: 40,
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  const Text(
                    'Mi Florería',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 24,
                    ),
                  ),
                  const Spacer(),
                  // Icono de actualizar en la misma ubicación que las otras pantallas
                  _iconoCircular(Icons.refresh, onTap: _cargarPerfilFloreria),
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

                    // 🔸 Tarjeta de florería - MEJORADA Y CENTRADA
                    if (!_isLoading && _errorMessage.isEmpty) _buildFloreriaCard(),

                    const SizedBox(height: 20),

                    // 🔸 Lista de opciones del perfil
                    if (!_isLoading) _buildOptionsList(),

                    const SizedBox(height: 25),

                    // 🔸 Botón "Cerrar sesión"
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
            onPressed: _cargarPerfilFloreria,
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFAFC000)),
            child: const Text('Reintentar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildFloreriaCard() {
    final usuario = _perfilFloreria?['usuario'] ?? _perfilFloreria?['nombre_floreria'] ?? 'floreria';
    final email = _perfilFloreria?['correo_contacto'] ?? _perfilFloreria?['email'] ?? 'email@ejemplo.com';
    final nombreFloreria = _perfilFloreria?['nombre_floreria'] ?? 'Mi Florería';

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
              _buildImagenPerfil(),
              // Icono de edición superpuesto en mejor posición
              Positioned(
                bottom: 0,
                right: 0,
                child: GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => MiPerfilFlorerias(
                          idFloreria: widget.idFloreria,
                          idUsuario: widget.idUsuario,
                        ),
                      ),
                    );
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFAFC000),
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

          // Información de la florería COMPLETAMENTE CENTRADA
          Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                '@$usuario',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                email,
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                nombreFloreria,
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
            Icons.shopping_cart_outlined,
            "Mis Pedidos",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => MisPedidosFlorerias(
                  idFloreria: widget.idFloreria,
                  idUsuario: widget.idUsuario,
                  nombreFloreria: _perfilFloreria?['nombre_floreria'] ?? 'Mi Florería',
                  fotoPerfil: _perfilFloreria?['foto_perfil'] ?? '',
                ),
              ),
            ),
          ),
          _buildOptionItem(
            Icons.notifications_none,
            "Notificaciones",
            badge: "3",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => NotificacionesFlorerias(
                  // idFloreria: widget.idFloreria,
                ),
              ),
            ),
          ),
          _buildOptionItem(
            Icons.star_border_outlined,
            "Mis calificaciones",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => MisCalificacionesFlorerias(
                  idFloreria: widget.idFloreria,
                ),
              ),
            ),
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
          backgroundColor: const Color(0xFFAFC000),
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
            // PARA "MIS PEDIDOS" USAR IMAGEN, PARA LOS DEMÁS USAR ICONO
            if (texto == "Mis Pedidos")
              Image.asset(
                'assets/iconos/caja.png', // Ruta de tu imagen
                width: 24,
                height: 24,
                color: Colors.black54,
                errorBuilder: (context, error, stackTrace) {
                  // Si la imagen no se encuentra, mostrar icono por defecto
                  return Icon(icono, color: Colors.black54);
                },
              )
            else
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
            if (badge != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFC33A94),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  badge,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
          ],
        ),
      ),
    );
  }
}