import 'dart:io';
import 'package:floreriaexpressapp/pantallas/login_pantalla.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cherry_toast/cherry_toast.dart';
import 'package:cherry_toast/resources/arrays.dart';
import 'package:floreriaexpressapp/pantallas/inicio_pantalla_clientes.dart';
import 'package:floreriaexpressapp/servicios/completar_perfil_service.dart';

class CompletarRegistroPantalla extends StatefulWidget {
  final int userId;
  final Map<String, dynamic> userData;

  const CompletarRegistroPantalla({
    super.key,
    required this.userId,
    required this.userData,
  });

  @override
  State<CompletarRegistroPantalla> createState() => _CompletarRegistroPantallaState();
}

class _CompletarRegistroPantallaState extends State<CompletarRegistroPantalla> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _apellidosController = TextEditingController();
  final _telefonoController = TextEditingController();
  final _fechaController = TextEditingController();
  final _usuarioController = TextEditingController();

  final ImagePicker _picker = ImagePicker();
  File? _fotoPerfil;

  bool _cargando = false;
  bool _verificandoUsuario = false;
  bool _usuarioDisponible = false;
  String _mensajeUsuario = '';

  @override
  void initState() {
    super.initState();
    // Separar nombre completo en nombre y apellidos
    _separarNombreCompleto(widget.userData['name'] ?? '');

    // Generar nombre de usuario sugerido basado en el nombre
    final nombre = _nombreController.text;
    if (nombre.isNotEmpty) {
      final partesNombre = nombre.toLowerCase().split(' ');
      final usuarioSugerido = partesNombre.length > 1
          ? '${partesNombre[0]}_${partesNombre[1]}'
          : partesNombre[0];
      _usuarioController.text = usuarioSugerido;
      // Verificar disponibilidad del usuario sugerido después de un delay
      Future.delayed(const Duration(milliseconds: 500), () {
        _verificarUsuarioDisponibilidad(usuarioSugerido);
      });
    }
  }

  void _separarNombreCompleto(String nombreCompleto) {
    if (nombreCompleto.isEmpty) return;

    final partes = nombreCompleto.trim().split(' ');

    // Limpiar controllers primero
    _nombreController.clear();
    _apellidosController.clear();

    if (partes.length == 1) {
      // Solo hay un nombre
      _nombreController.text = partes[0];
    } else if (partes.length == 2) {
      // Nombre y un apellido
      _nombreController.text = partes[0];
      _apellidosController.text = partes[1];
    } else {
      // Múltiples partes: primera parte es nombre, el resto son apellidos
      _nombreController.text = partes[0];
      _apellidosController.text = partes.sublist(1).join(' ');
    }
  }

  Future<void> _seleccionarFoto() async {
    try {
      final XFile? imagen = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 500,
        maxHeight: 500,
        imageQuality: 80,
      );

      if (imagen != null) {
        setState(() {
          _fotoPerfil = File(imagen.path);
        });
      }
    } catch (e) {
      _mostrarError('Error al seleccionar imagen: $e');
    }
  }

  void _limpiarErrores() {
    // Función para limpiar errores si se implementan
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

  Future<void> _verificarUsuarioDisponibilidad(String usuario) async {
    if (usuario.length < 3) {
      setState(() {
        _mensajeUsuario = 'El usuario debe tener al menos 3 caracteres';
        _usuarioDisponible = false;
      });
      return;
    }

    setState(() {
      _verificandoUsuario = true;
      _mensajeUsuario = '';
    });

    try {
      final response = await CompletarPerfilService.verificarUsuario(usuario);

      setState(() {
        _verificandoUsuario = false;
        if (response['success'] == true && response['disponible'] == true) {
          _mensajeUsuario = 'Usuario disponible';
          _usuarioDisponible = true;
        } else {
          _mensajeUsuario = response['message'] ?? 'Usuario no disponible';
          _usuarioDisponible = false;
        }
      });
    } catch (e) {
      setState(() {
        _verificandoUsuario = false;
        _mensajeUsuario = 'Error al verificar usuario';
        _usuarioDisponible = false;
      });
    }
  }

  Future<void> _completarRegistro() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (!_usuarioDisponible) {
      _mostrarError('Por favor elige un nombre de usuario disponible');
      return;
    }

    setState(() => _cargando = true);

    try {
      // Primero hacer debug del usuario actual
      final debugResponse = await CompletarPerfilService.debugUsuario(widget.userId);
      print('=== DEBUG USUARIO ANTES ===');
      print(debugResponse);
      print('==========================');

      final response = await CompletarPerfilService.completarPerfil(
        userId: widget.userId,
        nombre: _nombreController.text.trim(),
        apellidos: _apellidosController.text.trim(),
        telefono: _telefonoController.text.trim(),
        fechaNacimiento: _fechaController.text.trim(),
        usuario: _usuarioController.text.trim(),
      );

      if (response['success'] == true) {
        // Debug después del registro
        final debugAfter = await CompletarPerfilService.debugUsuario(widget.userId);
        print('=== DEBUG USUARIO DESPUÉS ===');
        print(debugAfter);
        print('============================');

        _mostrarExito('Perfil completado exitosamente');
        await Future.delayed(const Duration(seconds: 2));

        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => InicioPantallaClientes(
                nombreUsuario: _nombreController.text.trim(),
                fotoPerfil: _obtenerFotoPerfilParaNavegacion(),
                idCliente: widget.userId,
              ),
            ),
          );
        }
      } else {
        _mostrarError(response['message'] ?? 'Error al completar registro');
      }
    } catch (e) {
      _mostrarError('Error de conexión: $e');
    } finally {
      if (mounted) {
        setState(() => _cargando = false);
      }
    }
  }

  String _obtenerFotoPerfilParaNavegacion() {
    // Prioridad 1: Foto seleccionada por el usuario
    if (_fotoPerfil != null) {
      return _fotoPerfil!.path; // Ruta local del archivo
    }

    // Prioridad 2: Foto de Google (si existe)
    if (widget.userData['photoUrl'] != null &&
        widget.userData['photoUrl']!.isNotEmpty) {
      return widget.userData['photoUrl']!;
    }

    // Prioridad 3: Foto por defecto
    return 'assets/images/usuario.jpg';
  }

  Future<void> _seleccionarFecha() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(const Duration(days: 365 * 18)),
      firstDate: DateTime(1900),
      lastDate: DateTime.now().subtract(const Duration(days: 365 * 13)),
    );

    if (picked != null) {
      setState(() {
        _fechaController.text = "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
      });
    }
  }

  Widget _campoTexto({
    required String label,
    required TextEditingController controller,
    IconData? icon,
    bool obligatorio = false,
    String? Function(String?)? validator,
    TextInputType tipo = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    VoidCallback? onTap,
    bool enabled = true,
    bool mostrarMensajeUsuario = false,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: mostrarMensajeUsuario ? 8 : 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            controller: controller,
            keyboardType: tipo,
            validator: validator,
            onTap: onTap,
            inputFormatters: inputFormatters,
            enabled: enabled,
            decoration: InputDecoration(
              labelText: '$label${obligatorio ? ' *' : ''}',
              labelStyle: const TextStyle(
                color: Color(0xFF444444),
                fontSize: 16,
              ),
              prefixIcon: icon != null
                  ? Icon(icon, color: const Color(0xFF717273), size: 22)
                  : null,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFA1A1A1), width: 1.5),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFAFC000), width: 2.0),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.red, width: 1.5),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.red, width: 2.0),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
              filled: true,
              fillColor: Colors.white,
            ),
            style: const TextStyle(
              color: Color(0xFF444444),
              fontSize: 16,
            ),
            onChanged: mostrarMensajeUsuario ? (value) {
              if (value.length >= 3) {
                _verificarUsuarioDisponibilidad(value);
              } else if (value.isNotEmpty) {
                setState(() {
                  _mensajeUsuario = 'El usuario debe tener al menos 3 caracteres';
                  _usuarioDisponible = false;
                });
              } else {
                setState(() {
                  _mensajeUsuario = '';
                  _usuarioDisponible = false;
                });
              }
            } : null,
          ),

          // Mensaje de verificación de usuario SOLO para el campo de usuario
          if (mostrarMensajeUsuario) ...[
            const SizedBox(height: 6),
            if (_verificandoUsuario)
              Padding(
                padding: const EdgeInsets.only(left: 8.0),
                child: Row(
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.blue[600]!),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Verificando disponibilidad...',
                      style: TextStyle(
                        color: Colors.blue[600],
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              )
            else if (_mensajeUsuario.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 8.0),
                child: Row(
                  children: [
                    Icon(
                      _usuarioDisponible ? Icons.check_circle : Icons.error,
                      color: _usuarioDisponible ? Colors.green : Colors.red,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _mensajeUsuario,
                      style: TextStyle(
                        color: _usuarioDisponible ? Colors.green : Colors.red,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _botonCompletarRegistro() {
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFAFC000).withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: (_cargando || !_usuarioDisponible) ? null : _completarRegistro,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFAFC000),
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFFA1A1A1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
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
          'COMPLETAR REGISTRO',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: SafeArea(
        child: Column(
          children: [
            // Header con botón de regresar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      _limpiarErrores();
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => LoginPantalla()),
                      );
                    },
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black12.withOpacity(0.1),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.arrow_back_ios_new,
                        color: Color(0xFF444444),
                        size: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Text(
                    'Completar Perfil',
                    style: TextStyle(
                      color: Color(0xFF444444),
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    // Contenedor principal
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black12.withOpacity(0.08),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Foto de perfil con funcionalidad para cambiar
                            GestureDetector(
                              onTap: _seleccionarFoto,
                              child: Stack(
                                children: [
                                  Container(
                                    width: 100,
                                    height: 100,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: const Color(0xFFAFC000),
                                        width: 3,
                                      ),
                                    ),
                                    child: CircleAvatar(
                                      radius: 48,
                                      backgroundColor: const Color(0xFFF8F9FA),
                                      backgroundImage: _fotoPerfil != null
                                          ? FileImage(_fotoPerfil!)
                                          : (widget.userData['photoUrl'] != null &&
                                          widget.userData['photoUrl']!.isNotEmpty
                                          ? NetworkImage(widget.userData['photoUrl']!)
                                          : null),
                                      child: _fotoPerfil == null &&
                                          (widget.userData['photoUrl'] == null ||
                                              widget.userData['photoUrl']!.isEmpty)
                                          ? const Icon(Icons.person, size: 40, color: Color(0xFF717273))
                                          : null,
                                    ),
                                  ),
                                  Positioned(
                                    bottom: 0,
                                    right: 0,
                                    child: Container(
                                      width: 32,
                                      height: 32,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFAFC000),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 3,
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.camera_alt,
                                        color: Colors.white,
                                        size: 14,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 24),

                            // Título
                            const Text(
                              "Completa tu perfil",
                              style: TextStyle(
                                color: Color(0xFF1A1A1A),
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                              ),
                            ),

                            const SizedBox(height: 8),

                            const Text(
                              "Termina de configurar tu cuenta para comenzar",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Color(0xFF717273),
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                              ),
                            ),

                            const SizedBox(height: 24),

                            // Campo Nombre
                            _campoTexto(
                              label: 'Nombre',
                              controller: _nombreController,
                              icon: Icons.person_outline,
                              obligatorio: true,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'El nombre es obligatorio';
                                }
                                if (value.length < 2) {
                                  return 'El nombre debe tener al menos 2 caracteres';
                                }
                                if (!RegExp(r'^[a-zA-ZáéíóúÁÉÍÓÚñÑ\s]+$').hasMatch(value)) {
                                  return 'Solo se permiten letras y espacios';
                                }
                                return null;
                              },
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(RegExp(r'[a-zA-ZáéíóúÁÉÍÓÚñÑ\s]')),
                                LengthLimitingTextInputFormatter(50),
                              ],
                            ),

                            // Campo Apellidos
                            _campoTexto(
                              label: 'Apellidos',
                              controller: _apellidosController,
                              icon: Icons.person_outlined,
                              obligatorio: true,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Los apellidos son obligatorios';
                                }
                                if (value.length < 2) {
                                  return 'Los apellidos deben tener al menos 2 caracteres';
                                }
                                if (!RegExp(r'^[a-zA-ZáéíóúÁÉÍÓÚñÑ\s]+$').hasMatch(value)) {
                                  return 'Solo se permiten letras y espacios';
                                }
                                return null;
                              },
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(RegExp(r'[a-zA-ZáéíóúÁÉÍÓÚñÑ\s]')),
                                LengthLimitingTextInputFormatter(100),
                              ],
                            ),

                            // Campo Usuario con verificación
                            _campoTexto(
                              label: 'Nombre de usuario',
                              controller: _usuarioController,
                              icon: Icons.alternate_email,
                              obligatorio: true,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'El usuario es obligatorio';
                                }
                                if (value.length < 3) {
                                  return 'El usuario debe tener al menos 3 caracteres';
                                }
                                if (!RegExp(r'^[a-zA-Z0-9_.]+$').hasMatch(value)) {
                                  return 'Solo se permiten letras, números, _ y .';
                                }
                                return null;
                              },
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9_.]')),
                                LengthLimitingTextInputFormatter(20),
                              ],
                              mostrarMensajeUsuario: true,
                            ),

                            // Campo Teléfono
                            _campoTexto(
                              label: 'Teléfono',
                              controller: _telefonoController,
                              icon: Icons.phone_iphone,
                              tipo: TextInputType.phone,
                              obligatorio: true,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'El teléfono es obligatorio';
                                }
                                if (value.length < 10) {
                                  return 'El teléfono debe tener al menos 10 dígitos';
                                }
                                if (!RegExp(r'^[0-9]+$').hasMatch(value)) {
                                  return 'Solo se permiten números';
                                }
                                return null;
                              },
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(15),
                              ],
                            ),

                            // Campo Fecha de Nacimiento
                            GestureDetector(
                              onTap: _seleccionarFecha,
                              child: AbsorbPointer(
                                child: _campoTexto(
                                  label: 'Fecha de nacimiento',
                                  controller: _fechaController,
                                  icon: Icons.calendar_today,
                                  obligatorio: true,
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'La fecha de nacimiento es obligatoria';
                                    }
                                    return null;
                                  },
                                  onTap: _seleccionarFecha,
                                ),
                              ),
                            ),

                            const SizedBox(height: 24),

                            // Botón de completar registro
                            _botonCompletarRegistro(),

                            const SizedBox(height: 16),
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
    );
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _apellidosController.dispose();
    _telefonoController.dispose();
    _fechaController.dispose();
    _usuarioController.dispose();
    super.dispose();
  }
}