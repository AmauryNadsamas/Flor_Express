import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:floreriaexpressapp/servicios/api_service.dart';
import 'package:cherry_toast/cherry_toast.dart';
import 'package:cherry_toast/resources/arrays.dart';

class MiPerfilPantalla extends StatefulWidget {
  final Map<String, dynamic>? userData;
  final int? userId;
  final VoidCallback? onProfileUpdated;

  const MiPerfilPantalla({
    super.key,
    this.userData,
    this.userId,
    this.onProfileUpdated,
  });

  @override
  State<MiPerfilPantalla> createState() => _PerfilPantallaState();
}

class _PerfilPantallaState extends State<MiPerfilPantalla> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _usuarioController = TextEditingController();
  final _correoController = TextEditingController();
  final _telefonoController = TextEditingController();
  final _contrasenaController = TextEditingController();
  final _confirmarController = TextEditingController();

  File? _fotoPerfil;
  bool _verContrasena = false;
  bool _verConfirmar = false;
  bool _isLoading = false;
  int? _userId;
  String? _fotoPerfilUrl;

  @override
  void initState() {
    super.initState();
    _cargarDatosUsuario();
  }

  Future<void> _cargarDatosUsuario() async {
    try {
      _userId = widget.userId;

      if (_userId == null) {
        final prefs = await SharedPreferences.getInstance();
        _userId = prefs.getInt('user_id');
      }

      print('🔍 MiPerfilPantalla - User ID: $_userId');

      if (widget.userData != null) {
        _cargarDatosDesdeUserData(widget.userData!);
      } else if (_userId != null) {
        await _cargarDatosDesdeAPI();
      } else {
        print('❌ No se encontró user_id');
      }
    } catch (e) {
      print('❌ Error cargando datos en MiPerfilPantalla: $e');
    }
  }

  void _cargarDatosDesdeUserData(Map<String, dynamic> userData) {
    setState(() {
      _nombreController.text = '${userData['nombre'] ?? ''} ${userData['apellidos'] ?? ''}'.trim();
      _usuarioController.text = userData['usuario'] ?? '';
      _correoController.text = userData['email'] ?? '';
      _telefonoController.text = userData['telefono'] ?? '';
      _fotoPerfilUrl = userData['foto_perfil'] ?? '';
    });

    print('✅ Datos cargados desde userData');
    print('🖼 Foto de perfil URL: $_fotoPerfilUrl');
  }

  Future<void> _cargarDatosDesdeAPI() async {
    try {
      print('📡 Cargando datos desde API para user_id: $_userId');
      final response = await ApiService.obtenerPerfilUsuario(_userId!);

      print('📡 Respuesta de la API en MiPerfilPantalla:');
      print(response);

      if (response['success'] == true && response['user_data'] != null) {
        _cargarDatosDesdeUserData(response['user_data']);
        print('✅ Datos cargados desde API exitosamente');
      } else {
        print('❌ Error cargando desde API: ${response['message']}');
        _mostrarError('Error: ${response['message']}');
      }
    } catch (e) {
      print('❌ Error cargando desde API: $e');
      _mostrarError('Error de conexión: $e');
    }
  }

  Future<void> _seleccionarImagen() async {
    try {
      final picker = ImagePicker();
      final imagen = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 800,
      );

      if (imagen != null) {
        setState(() {
          _fotoPerfil = File(imagen.path);
          _fotoPerfilUrl = null;
        });
      }
    } catch (e) {
      print('❌ Error seleccionando imagen: $e');
      _mostrarError('Error al seleccionar imagen');
    }
  }

  Future<void> _actualizarPerfil() async {
    if (!_formKey.currentState!.validate()) {
      _mostrarError('Por favor corrige los errores en el formulario');
      return;
    }

    if (_contrasenaController.text.isNotEmpty || _confirmarController.text.isNotEmpty) {
      if (_contrasenaController.text != _confirmarController.text) {
        _mostrarError('Las contraseñas no coinciden');
        return;
      }
      if (_contrasenaController.text.length < 6) {
        _mostrarError('La contraseña debe tener al menos 6 caracteres');
        return;
      }
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final nombreCompleto = _nombreController.text.trim();
      final partesNombre = nombreCompleto.split(' ');
      final nombre = partesNombre.isNotEmpty ? partesNombre[0] : '';
      final apellidos = partesNombre.length > 1 ? partesNombre.sublist(1).join(' ') : '';

      final campos = {
        'nombre': nombre,
        'apellidos': apellidos,
        'usuario': _usuarioController.text.trim(),
        'telefono': _telefonoController.text.trim(),
      };

      print('📝 Actualizando perfil para user_id: $_userId');

      final response = await ApiService.actualizarPerfilUsuario(
        idCliente: _userId.toString(),
        campos: campos,
        fotoPerfil: _fotoPerfil,
      );

      setState(() {
        _isLoading = false;
      });

      if (response['success'] == true || response['status'] == 'success') {
        _mostrarExito('Perfil actualizado correctamente');

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_name', nombreCompleto);
        await prefs.setString('user_usuario', _usuarioController.text.trim());
        await prefs.setString('user_email', _correoController.text.trim());

        print('💾 Datos actualizados en SharedPreferences');

        widget.onProfileUpdated?.call();

        Future.delayed(const Duration(seconds: 1), () {
          if (mounted) {
            Navigator.pop(context);
          }
        });
      } else {
        final mensaje = response['message'] ?? response['mensaje'] ?? 'Error al actualizar perfil';
        _mostrarError(mensaje);
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _mostrarError('Error de conexión: $e');
    }
  }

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
    const Color grisClaro = Color(0xFFF2F2F2);
    const Color morado = Color(0xFFC33A94);

    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F2),
      body: SafeArea(
        child: Column(
          children: [
            // ENCABEZADO - IDÉNTICO AL DE LAS OTRAS PANTALLAS CON FLECHA DE REGRESO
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
                  // Flecha de regreso
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    iconSize: 24,
                  ),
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
                  // Icono de actualizar
               //   _iconoCircular(Icons.refresh, onTap: _cargarDatosUsuario),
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
                    // 🔹 Contenedor principal del perfil
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.3),
                            blurRadius: 6,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            // 🔸 Imagen de perfil editable con cámara
                            Stack(
                              children: [
                                GestureDetector(
                                  onTap: _seleccionarImagen,
                                  child: CircleAvatar(
                                    radius: 45,
                                    backgroundColor: Colors.grey[200],
                                    backgroundImage: _fotoPerfil != null
                                        ? FileImage(_fotoPerfil!)
                                        : (_fotoPerfilUrl != null && _fotoPerfilUrl!.isNotEmpty
                                        ? NetworkImage(_fotoPerfilUrl!)
                                        : const AssetImage('assets/images/usuario.jpg')
                                    ) as ImageProvider?,
                                    child: _fotoPerfil == null && (_fotoPerfilUrl == null || _fotoPerfilUrl!.isEmpty)
                                        ? const Icon(Icons.person, color: Colors.grey, size: 60)
                                        : null,
                                  ),
                                ),
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      color: verdeLima,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white, width: 2),
                                    ),
                                    child: const Icon(
                                      Icons.camera_alt,
                                      color: Colors.white,
                                      size: 16,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),

                            // 🔸 Campos de texto
                            _campoTexto("Nombre completo", Icons.person_outline, _nombreController, esObligatorio: true),
                            const SizedBox(height: 15),
                            _campoTexto("Usuario", Icons.account_circle_outlined, _usuarioController, esObligatorio: true),
                            const SizedBox(height: 15),
                            _campoTexto("Correo", Icons.email_outlined, _correoController,
                                tipo: TextInputType.emailAddress, esObligatorio: true),
                            const SizedBox(height: 15),
                            _campoTexto("Teléfono", Icons.phone, _telefonoController,
                                tipo: TextInputType.phone, esObligatorio: false),
                            const SizedBox(height: 15),
                            _campoContrasena("Contraseña (dejar vacío para no cambiar)", _contrasenaController, true),
                            const SizedBox(height: 15),
                            _campoContrasena("Confirmar contraseña", _confirmarController, false),
                            const SizedBox(height: 25),

                            // 🔸 Botón Actualizar
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: _isLoading ? null : _actualizarPerfil,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: verdeLima,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  disabledBackgroundColor: Colors.grey,
                                ),
                                child: _isLoading
                                    ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                                    : const Text(
                                  "Actualizar",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      // 👇 MENÚ INFERIOR REMOVIDO
    );
  }

  // Campo de texto genérico
  Widget _campoTexto(String label, IconData icon, TextEditingController controller,
      {TextInputType tipo = TextInputType.text, bool esObligatorio = true}) {
    return TextFormField(
      controller: controller,
      keyboardType: tipo,
      enabled: !_isLoading,
      validator: esObligatorio ? (v) => v == null || v.isEmpty ? 'Por favor ingresa $label' : null : null,
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: Colors.grey),
        labelText: label,
        labelStyle: const TextStyle(color: Colors.black54, fontSize: 14),
        contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: Colors.grey.shade400, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: Colors.grey.shade400, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: Color(0xFFAFC000), width: 2.0),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: Colors.red, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: Colors.red, width: 2.0),
        ),
      ),
    );
  }

  // Campo de contraseña con ícono de visibilidad
  Widget _campoContrasena(String label, TextEditingController controller, bool esPrincipal) {
    return TextFormField(
      controller: controller,
      obscureText: esPrincipal ? !_verContrasena : !_verConfirmar,
      enabled: !_isLoading,
      decoration: InputDecoration(
        prefixIcon: const Icon(Icons.lock_outline, color: Colors.grey),
        labelText: label,
        labelStyle: const TextStyle(color: Colors.black54, fontSize: 14),
        suffixIcon: IconButton(
          icon: Icon(
            esPrincipal
                ? (_verContrasena ? Icons.visibility : Icons.visibility_off)
                : (_verConfirmar ? Icons.visibility : Icons.visibility_off),
            color: Colors.grey,
          ),
          onPressed: _isLoading ? null : () {
            setState(() {
              if (esPrincipal) {
                _verContrasena = !_verContrasena;
              } else {
                _verConfirmar = !_verConfirmar;
              }
            });
          },
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: Colors.grey.shade400, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: Colors.grey.shade400, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: Color(0xFFAFC000), width: 2.0),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: Colors.red, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: Colors.red, width: 2.0),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _usuarioController.dispose();
    _correoController.dispose();
    _telefonoController.dispose();
    _contrasenaController.dispose();
    _confirmarController.dispose();
    super.dispose();
  }
}