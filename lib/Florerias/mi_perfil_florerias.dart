import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:floreriaexpressapp/servicios/api_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cherry_toast/cherry_toast.dart';
import 'package:cherry_toast/resources/arrays.dart';

class MiPerfilFlorerias extends StatefulWidget {
  final int idFloreria;
  final int idUsuario;

  const MiPerfilFlorerias({
    super.key,
    required this.idFloreria,
    required this.idUsuario,
  });

  @override
  State<MiPerfilFlorerias> createState() => _MiPerfilFloreriasState();
}

class _MiPerfilFloreriasState extends State<MiPerfilFlorerias> {
  final _formKey = GlobalKey<FormState>();
  final _descripcionController = TextEditingController();
  final _correoController = TextEditingController();
  final _telefonoController = TextEditingController();
  final _direccionController = TextEditingController();
  final _contrasenaController = TextEditingController();
  final _confirmarContrasenaController = TextEditingController();

  File? _fotoFloreria;
  Map<String, dynamic>? _perfilFloreria;
  bool _isLoading = true;
  bool _guardando = false;
  bool _verContrasena = false;
  bool _verConfirmar = false;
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

      final response = await ApiService.obtenerPerfilFloreria(widget.idFloreria);

      if (response['success'] == true && mounted) {
        setState(() {
          _perfilFloreria = response['floreria'];
          _isLoading = false;
        });

        // Llenar los controladores con los datos actuales
        _descripcionController.text = _perfilFloreria?['descripcion'] ?? '';
        _correoController.text = _perfilFloreria?['correo_contacto'] ?? '';
        _telefonoController.text = _perfilFloreria?['telefono'] ?? '';
        _direccionController.text = _perfilFloreria?['direccion'] ?? '';
      } else {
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
          _fotoFloreria = File(imagen.path);
        });
      }
    } catch (e) {
      _mostrarError('Error al seleccionar imagen: $e');
    }
  }

  Future<void> _actualizarPerfil() async {
    if (!_formKey.currentState!.validate()) {
      _mostrarError('Por favor corrige los errores en el formulario');
      return;
    }

    // Validar que las contraseñas coincidan si se están cambiando
    if (_contrasenaController.text.isNotEmpty &&
        _contrasenaController.text != _confirmarContrasenaController.text) {
      _mostrarError('Las contraseñas no coinciden');
      return;
    }

    if (_contrasenaController.text.isNotEmpty && _contrasenaController.text.length < 6) {
      _mostrarError('La contraseña debe tener al menos 6 caracteres');
      return;
    }

    setState(() {
      _guardando = true;
    });

    try {
      // Preparar datos para enviar
      Map<String, String> campos = {
        'descripcion': _descripcionController.text.trim(),
        'correo_contacto': _correoController.text.trim(),
        'telefono': _telefonoController.text.trim(),
        'direccion_floreria': _direccionController.text.trim(),
      };

      // Agregar contraseña solo si se está cambiando
      if (_contrasenaController.text.isNotEmpty) {
        campos['contrasena'] = _contrasenaController.text.trim();
      }

      // Llamar al API para actualizar
      final response = await ApiService.actualizarPerfilFloreria(
        idFloreria: widget.idFloreria.toString(),
        idUsuario: widget.idUsuario.toString(),
        campos: campos,
        fotoFloreria: _fotoFloreria,
      );

      setState(() {
        _guardando = false;
      });

      if (response['success'] == true && mounted) {
        _mostrarExito(response['message'] ?? "Perfil actualizado correctamente");

        // Limpiar campos de contraseña
        _contrasenaController.clear();
        _confirmarContrasenaController.clear();

        // Recargar los datos
        await _cargarPerfilFloreria();
      } else {
        _mostrarError(response['message'] ?? "Error al actualizar el perfil");
      }
    } catch (e) {
      setState(() {
        _guardando = false;
      });
      _mostrarError("Error: $e");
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

  Widget _buildImagenFloreria() {
    if (_fotoFloreria != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Image.file(
          _fotoFloreria!,
          fit: BoxFit.cover,
          width: double.infinity,
          height: 160,
        ),
      );
    }

    final imagenUrl = _perfilFloreria?['foto_floreria'];

    if (imagenUrl == null || imagenUrl.toString().isEmpty) {
      return Container(
        height: 160,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.grey.shade400),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.storefront_outlined, size: 40, color: Colors.grey),
            SizedBox(height: 8),
            Text(
              "Agregar foto de la florería",
              style: TextStyle(
                color: Colors.grey,
                fontSize: 15,
              ),
            ),
          ],
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: CachedNetworkImage(
        imageUrl: _obtenerUrlImagen(imagenUrl),
        width: double.infinity,
        height: 160,
        fit: BoxFit.cover,
        placeholder: (context, url) => Container(
          height: 160,
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Center(child: CircularProgressIndicator()),
        ),
        errorWidget: (context, url, error) => Container(
          height: 160,
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.storefront_outlined, size: 40, color: Colors.grey),
              SizedBox(height: 8),
              Text(
                "Error al cargar imagen",
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color verdeLima = Color(0xFFAFC000);
    const Color grisClaro = Color(0xFFF2F2F2);

    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F2),
      body: SafeArea(
        child: Column(
          children: [
            // ENCABEZADO - IDÉNTICO AL DE MiPerfilPantalla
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
                    'Mi Florería',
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
              child: _isLoading
                  ? _buildLoadingIndicator()
                  : SingleChildScrollView(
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
                            // 🔸 Imagen de la florería editable
                            GestureDetector(
                              onTap: _seleccionarImagen,
                              child: Stack(
                                children: [
                                  _buildImagenFloreria(),
                                  Positioned(
                                    bottom: 10,
                                    right: 10,
                                    child: Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: verdeLima,
                                        shape: BoxShape.circle,
                                        border: Border.all(color: Colors.white, width: 2),
                                      ),
                                      child: const Icon(
                                        Icons.camera_alt,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 25),

                            // 🔸 Información NO editable (solo lectura)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.grey[50],
                                borderRadius: BorderRadius.circular(15),
                                border: Border.all(color: Colors.grey[300]!),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    "Información de la Florería",
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  _infoSoloLectura("Nombre de la florería", _perfilFloreria?['nombre_floreria'] ?? ''),
                                  const SizedBox(height: 8),
                                  _infoSoloLectura("Nombre del responsable", _perfilFloreria?['nombre_responsable'] ?? ''),
                                  const SizedBox(height: 8),
                                  _infoSoloLectura("RFC", _perfilFloreria?['rfc'] ?? ''),
                                  const SizedBox(height: 8),
                                  _infoSoloLectura("Estado", _perfilFloreria?['estado'] ?? ''),
                                  const SizedBox(height: 8),
                                  _infoSoloLectura("Municipio", _perfilFloreria?['municipio'] ?? ''),
                                ],
                              ),
                            ),
                            const SizedBox(height: 25),

                            // 🔸 Campos EDITABLES
                            _campoTexto("Descripción", Icons.description_outlined, _descripcionController,
                                maxLines: 3, esObligatorio: false),
                            const SizedBox(height: 15),
                            _campoTexto("Correo de contacto", Icons.email_outlined, _correoController,
                                tipo: TextInputType.emailAddress, esObligatorio: true),
                            const SizedBox(height: 15),
                            _campoTexto("Teléfono", Icons.phone, _telefonoController,
                                tipo: TextInputType.phone, esObligatorio: false),
                            const SizedBox(height: 15),
                            _campoTexto("Dirección", Icons.location_on_outlined, _direccionController,
                                esObligatorio: false),
                            const SizedBox(height: 20),

                            // 🔐 Sección de Cambio de Contraseña
                            const Divider(),
                            const SizedBox(height: 10),
                            const Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                "Cambiar Contraseña",
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            const Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                "Deja en blanco si no deseas cambiar la contraseña",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                            ),
                            const SizedBox(height: 15),
                            _campoContrasena("Nueva Contraseña", _contrasenaController, true),
                            const SizedBox(height: 15),
                            _campoContrasena("Confirmar Contraseña", _confirmarContrasenaController, false),
                            const SizedBox(height: 30),

                            // 🔸 Botón Actualizar
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: _guardando ? null : _actualizarPerfil,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: verdeLima,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  disabledBackgroundColor: Colors.grey,
                                ),
                                child: _guardando
                                    ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                                    : const Text(
                                  "Actualizar perfil",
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
    );
  }

  Widget _buildLoadingIndicator() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: Color(0xFFAFC000)),
          SizedBox(height: 16),
          Text('Cargando perfil...'),
        ],
      ),
    );
  }

  // 🔹 Campo de texto EDITABLE (mismo diseño que MiPerfilPantalla)
  Widget _campoTexto(String label, IconData icon, TextEditingController controller,
      {TextInputType tipo = TextInputType.text, int maxLines = 1, bool esObligatorio = true}) {
    return TextFormField(
      controller: controller,
      keyboardType: tipo,
      maxLines: maxLines,
      enabled: !_guardando,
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

  // 🔹 Campo de contraseña (mismo diseño que MiPerfilPantalla)
  Widget _campoContrasena(String label, TextEditingController controller, bool esPrincipal) {
    return TextFormField(
      controller: controller,
      obscureText: esPrincipal ? !_verContrasena : !_verConfirmar,
      enabled: !_guardando,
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
          onPressed: _guardando ? null : () {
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

  // 🔹 Información SOLO LECTURA (NO editable)
  Widget _infoSoloLectura(String label, String valor) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.grey,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            valor.isNotEmpty ? valor : 'No especificado',
            style: const TextStyle(
              fontSize: 16,
              color: Colors.black87,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}