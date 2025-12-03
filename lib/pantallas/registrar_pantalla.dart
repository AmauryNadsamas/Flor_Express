import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cherry_toast/cherry_toast.dart';
import 'package:cherry_toast/resources/arrays.dart';
import '../servicios/api_service.dart';
import 'package:floreriaexpressapp/servicios/completar_perfil_service.dart';

// Formatter para convertir texto a mayúsculas
class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    return TextEditingValue(
      text: newValue.text.toUpperCase(),
      selection: newValue.selection,
    );
  }
}

// Formatter para solo letras y espacios
class SoloLetrasFormatter extends TextInputFormatter {
  final RegExp _regExp = RegExp(r'^[a-zA-ZáéíóúÁÉÍÓÚñÑ\s]*$');

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    if (_regExp.hasMatch(newValue.text)) {
      return newValue;
    }
    return oldValue;
  }
}

class RegistrarPantalla extends StatefulWidget {
  const RegistrarPantalla({super.key});

  @override
  State<RegistrarPantalla> createState() => _RegistrarPantallaState();
}

class _RegistrarPantallaState extends State<RegistrarPantalla> {
  final _formKey = GlobalKey<FormState>();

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

  // NUEVAS VARIABLES PARA VERIFICACIÓN DE USUARIO
  bool _verificandoUsuario = false;
  bool _usuarioDisponible = false;
  String _mensajeUsuario = '';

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

  Future<void> _registrar() async {
    setState(() {
      _enviado = true;
    });

    // Validación de foto de perfil (solo para cliente)
    if (_tipoSeleccionado == 0 && _fotoPerfil == null) {
      _mostrarError('La foto de perfil es obligatoria');
      return;
    }

    // Validación de foto de florería (solo para florería)
    if (_tipoSeleccionado == 1 && _fotoFloreria == null) {
      _mostrarError('La foto de la florería es obligatoria');
      return;
    }

    // Validación del formulario
    if (!_formKey.currentState!.validate()) {
      _mostrarError('Por favor corrige los errores en el formulario');
      return;
    }

    // Validación de municipio para florería
    if (_tipoSeleccionado == 1 && (_municipioSeleccionado == null || _municipioSeleccionado!.isEmpty)) {
      _mostrarError('Por favor selecciona un municipio');
      return;
    }

    // Validación de usuario disponible para cliente
    if (_tipoSeleccionado == 0 && !_usuarioDisponible) {
      _mostrarError('Por favor elige un nombre de usuario disponible');
      return;
    }

    setState(() => _loading = true);

    try {
      final campos = <String, String>{
        "correo": _correoController.text.trim(),
        "contrasena": _contrasenaController.text.trim(),
      };

      if (_tipoSeleccionado == 0) {
        campos.addAll({
          "rol": "cliente",
          "nombre": _nombreController.text.trim(),
          "apellidos": _apellidosController.text.trim(),
          "usuario": _usuarioController.text.trim(),
          "fecha_nacimiento": _fechaController.text.trim(),
          "telefono": _telefonoController.text.trim(),
        });
      } else {
        campos.addAll({
          "rol": "floreria",
          "nombre_floreria": _nombreFloreriaController.text.trim(),
          "nombre_responsable": _nombreResponsableController.text.trim(),
          "descripcion": _descripcionController.text.trim(),
          "correo_contacto": _correoController.text.trim(),
          "telefono": _telefonoFloreriaController.text.trim(),
          "direccion_floreria": _direccionController.text.trim(),
          "estado": _estadoSeleccionado,
          "municipio": _municipioSeleccionado!,
          "rfc": _rfcController.text.trim().toUpperCase(),
          "capacidad_diaria": _capacidadController.text.trim(),
          "longitud": '0',
          "latitud": '0',
        });
      }

      final resp = await ApiService.registrarUsuario(
        rol: _tipoSeleccionado == 0 ? 'cliente' : 'floreria',
        campos: campos,
        fotoPerfil: _fotoPerfil,
        fotoFloreria: _fotoFloreria,
      );

      if (resp['status'] == 'success') {
        _mostrarExito(resp['mensaje'] ?? 'Registro exitoso');
        await Future.delayed(const Duration(seconds: 2));
        if (mounted) {
          Navigator.pop(context);
        }
      } else {
        _mostrarError(resp['mensaje'] ?? 'Error en el registro');
      }
    } catch (e) {
      _mostrarError('Error de conexión: $e');
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  int _tipoSeleccionado = 0; // 0 = Cliente, 1 = Florería

  // Controladores generales
  final _correoController = TextEditingController();
  final _contrasenaController = TextEditingController();
  final _confirmarController = TextEditingController();

  // Controladores para Cliente
  final _nombreController = TextEditingController();
  final _apellidosController = TextEditingController();
  final _usuarioController = TextEditingController();
  final _fechaController = TextEditingController();
  final _telefonoController = TextEditingController();

  // Controladores para Florería
  final _nombreFloreriaController = TextEditingController();
  final _nombreResponsableController = TextEditingController();
  final _descripcionController = TextEditingController();
  final _telefonoFloreriaController = TextEditingController();
  final _direccionController = TextEditingController();
  final _rfcController = TextEditingController();
  final _capacidadController = TextEditingController(text: '20');

  // Estados
  String _estadoSeleccionado = 'Michoacán';
  String? _municipioSeleccionado;
  File? _fotoPerfil;
  File? _fotoFloreria;
  bool _loading = false;
  bool _mostrarContrasena = false;
  bool _mostrarConfirmar = false;
  bool _enviado = false;

  // Expresiones regulares para validaciones
  final RegExp _emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
  final RegExp _soloLetrasRegex = RegExp(r'^[a-zA-ZáéíóúÁÉÍÓÚñÑ\s]+$');
  final RegExp _telefonoRegex = RegExp(r'^[+]?[0-9]{10,15}$');
  final RegExp _soloNumerosRegex = RegExp(r'^[0-9]+$');
  final RegExp _rfcRegex = RegExp(r'^[A-Z&Ñ]{3,4}[0-9]{6}[A-Z0-9]{3}$');
  final RegExp _usuarioRegex = RegExp(r'^[a-zA-Z0-9_]+$');

  // Lista de municipios de Michoacán
  final List<String> _municipiosMichoacan = [
    'Acuitzio', 'Aguililla', 'Álvaro Obregón', 'Angamacutiro',
    'Angangueo', 'Apatzingán', 'Aporo', 'Aquila',
    'Ario', 'Arteaga', 'Briseñas', 'Buenavista',
    'Carácuaro', 'Charapan', 'Charo', 'Chavinda',
    'Cherán', 'Chilchota', 'Chinicuila', 'Chucándiro',
    'Churintzio', 'Churumuco', 'Coahuayana', 'Coalcomán de Vázquez Pallares',
    'Coeneo', 'Cojumatlán de Régules', 'Contepec', 'Copándaro',
    'Cotija', 'Cuitzeo', 'Ecuandureo', 'Epitacio Huerta',
    'Erongarícuaro', 'Gabriel Zamora', 'Hidalgo', 'Huandacareo',
    'Huaniqueo', 'Huetamo', 'Huiramba', 'Indaparapeo',
    'Irimbo', 'Ixtlán', 'Jacona', 'Jiménez',
    'Jiquilpan', 'José Sixto Verduzco', 'Jungapeo', 'Juárez',
    'La Huacana', 'La Piedad', 'Lagunillas', 'Lázaro Cárdenas',
    'Los Reyes', 'Madero', 'Maravatío', 'Marcos Castellanos',
    'Morelia', 'Morelos', 'Múgica', 'Nahuatzen',
    'Nocupétaro', 'Nuevo Parangaricutiro', 'Nuevo Urecho', 'Numarán',
    'Ocampo', 'Pajacuarán', 'Panindícuaro', 'Paracho',
    'Parácuaro', 'Pátzcuaro', 'Penjamillo', 'Peribán',
    'Purépero', 'Puruándiro', 'Queréndaro', 'Quiroga',
    'Sahuayo', 'Salvador Escalante', 'San Lucas', 'Santa Ana Maya',
    'Senguio', 'Susupuato', 'Tacámbaro', 'Tancítaro',
    'Tangamandapio', 'Tangancícuaro', 'Tanhuato', 'Taretan',
    'Tarímbaro', 'Tepalcatepec', 'Tingambato', 'Tingüindín',
    'Tiquicheo de Nicolás Romero', 'Tlalpujahua',
    'Tlazazalca', 'Tocumbo', 'Tumbiscatío', 'Turicato',
    'Tuxpan', 'Tuzantla', 'Tzintzuntzan', 'Tzitzio',
    'Uruapan', 'Venustiano Carranza', 'Villamar', 'Vista Hermosa',
    'Yurécuaro', 'Zacapu', 'Zamora', 'Zináparo',
    'Zinapécuaro', 'Ziracuaretiro', 'Zitácuaro'
  ];

  @override
  void initState() {
    super.initState();
    _usuarioController.text = 'user${DateTime.now().millisecondsSinceEpoch}'.substring(0, 10);
  }

  Future<void> _seleccionarImagen(bool esPerfil) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 800,
      maxHeight: 800,
    );

    if (pickedFile != null) {
      setState(() {
        if (esPerfil) {
          _fotoPerfil = File(pickedFile.path);
        } else {
          _fotoFloreria = File(pickedFile.path);
        }
      });
    }
  }

  Widget _campoTexto({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    bool esPassword = false,
    bool mostrarToggle = false,
    TextInputType tipo = TextInputType.text,
    bool obligatorio = false,
    bool readOnly = false,
    String? Function(String?)? validator,
    List<TextInputFormatter>? inputFormatters,
    int maxLines = 1,
    VoidCallback? onTap,
    bool mostrarMensajeUsuario = false,
  }) {
    return Container(
      margin:  EdgeInsets.only(bottom: mostrarMensajeUsuario ? 8 : 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            controller: controller,
            obscureText: esPassword && !(mostrarToggle ? _mostrarContrasena : _mostrarConfirmar),
            keyboardType: tipo,
            readOnly: readOnly,
            validator: validator,
            inputFormatters: inputFormatters,
            maxLines: maxLines,
            onTap: onTap,
            decoration: InputDecoration(
              labelText: '$label${obligatorio ? ' *' : ''}',
              labelStyle: const TextStyle(color: Color(0xFF444444), fontSize: 14),
              prefixIcon: Icon(icon, color: const Color(0xFF717273), size: 20),
              suffixIcon: esPassword && mostrarToggle
                  ? IconButton(
                icon: Icon(
                  (mostrarToggle ? _mostrarContrasena : _mostrarConfirmar)
                      ? Icons.visibility : Icons.visibility_off,
                  color: const Color(0xFF717273),
                  size: 20,
                ),
                onPressed: () {
                  setState(() {
                    if (mostrarToggle) {
                      _mostrarContrasena = !_mostrarContrasena;
                    } else {
                      _mostrarConfirmar = !_mostrarConfirmar;
                    }
                  });
                },
              )
                  : null,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFA1A1A1), width: 1.5),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFafc000), width: 1.8),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.red, width: 1.5),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.red, width: 1.8),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            ),
            style: const TextStyle(color: Color(0xFF444444), fontSize: 14),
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

  Future<void> _seleccionarFecha() async {
    final DateTime ahora = DateTime.now();
    final DateTime fechaMaxima = DateTime(ahora.year - 13, ahora.month, ahora.day);

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: fechaMaxima,
      firstDate: DateTime(1900),
      lastDate: fechaMaxima,
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFFafc000),
              onPrimary: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _fechaController.text = "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
      });
    }
  }

  // VALIDADORES
  String? _validarCorreo(String? value) {
    if (value == null || value.isEmpty) return 'El correo es obligatorio';
    if (!_emailRegex.hasMatch(value)) return 'Ingresa un correo válido';
    if (value.length > 100) return 'El correo es demasiado largo';
    return null;
  }

  String? _validarTelefono(String? value) {
    if (value == null || value.isEmpty) return 'El teléfono es obligatorio';
    if (!_telefonoRegex.hasMatch(value)) return 'El teléfono debe tener entre 10 y 15 dígitos y puede empezar con +';
    return null;
  }

  String? _validarContrasena(String? value) {
    if (value == null || value.isEmpty) return 'La contraseña es obligatoria';
    if (value.length < 6) return 'La contraseña debe tener al menos 6 caracteres';
    if (value.length > 50) return 'La contraseña es demasiado larga';
    return null;
  }

  String? _validarConfirmarContrasena(String? value) {
    if (value == null || value.isEmpty) return 'Confirma tu contraseña';
    if (value != _contrasenaController.text) return 'Las contraseñas no coinciden';
    return null;
  }

  String? _validarObligatorio(String? value, String campo) {
    if (value == null || value.isEmpty) return 'El $campo es obligatorio';
    return null;
  }

  String? _validarRFC(String? value) {
    if (value == null || value.isEmpty) return 'El RFC es obligatorio';
    if (!_rfcRegex.hasMatch(value.toUpperCase())) return 'RFC no válido';
    return null;
  }

  String? _validarSoloLetras(String? value, String campo) {
    if (value == null || value.isEmpty) return 'El $campo es obligatorio';
    if (!_soloLetrasRegex.hasMatch(value)) return 'El $campo solo puede contener letras y espacios';
    return null;
  }

  String? _validarSoloNumeros(String? value, String campo) {
    if (value == null || value.isEmpty) return 'La $campo es obligatoria';
    if (!_soloNumerosRegex.hasMatch(value)) return 'La $campo debe contener solo números';
    return null;
  }

  String? _validarUsuario(String? value) {
    if (value == null || value.isEmpty) return 'El usuario es obligatorio';
    if (!_usuarioRegex.hasMatch(value)) return 'El usuario solo puede contener letras, números y _';
    if (value.length < 3) return 'El usuario debe tener al menos 3 caracteres';
    if (value.length > 20) return 'El usuario es demasiado largo';
    if (!_usuarioDisponible) return 'Este usuario no está disponible';
    return null;
  }

  String? _validarDescripcion(String? value) {
    if (value == null || value.isEmpty) return 'La descripción es obligatoria';
    if (value.length < 10) return 'La descripción debe tener al menos 10 caracteres';
    if (value.length > 500) return 'La descripción es demasiado larga';
    return null;
  }

  String? _validarDireccion(String? value) {
    if (value == null || value.isEmpty) return 'La dirección es obligatoria';
    if (value.length < 10) return 'La dirección debe tener al menos 10 caracteres';
    if (value.length > 200) return 'La dirección es demasiado larga';
    return null;
  }

  String? _validarNombreFloreria(String? value) {
    if (value == null || value.isEmpty) return 'El nombre de la florería es obligatorio';
    if (value.length < 3) return 'El nombre debe tener al menos 3 caracteres';
    if (value.length > 100) return 'El nombre es demasiado largo';
    return null;
  }

  String? _validarCapacidad(String? value) {
    if (value == null || value.isEmpty) return 'La capacidad diaria es obligatoria';
    if (!_soloNumerosRegex.hasMatch(value)) return 'La capacidad debe ser un número';
    final capacidad = int.tryParse(value);
    if (capacidad == null || capacidad < 1) return 'La capacidad debe ser mayor a 0';
    if (capacidad > 1000) return 'La capacidad no puede ser mayor a 1000';
    return null;
  }

  String? _validarNombreResponsable(String? value) {
    if (value == null || value.isEmpty) return 'El nombre del responsable es obligatorio';
    if (!_soloLetrasRegex.hasMatch(value)) return 'El nombre solo puede contener letras y espacios';
    if (value.length < 3) return 'El nombre debe tener al menos 3 caracteres';
    if (value.length > 50) return 'El nombre es demasiado largo';
    return null;
  }

  Widget _selectorTipo() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          _botonTipo(0, 'Cliente', Icons.person_outline),
          const SizedBox(width: 10),
          _botonTipo(1, 'Florería', Icons.store_outlined),
        ],
      ),
    );
  }

  Widget _botonTipo(int index, String texto, IconData icono) {
    bool activo = _tipoSeleccionado == index;
    return Expanded(
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: activo ? const Color(0xFFafc000) : Colors.grey[300],
          foregroundColor: activo ? Colors.white : Colors.black54,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        onPressed: () {
          setState(() {
            _tipoSeleccionado = index;
          });
        },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icono, size: 18),
            const SizedBox(width: 6),
            Text(texto, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          ],
        ),
      ),
    );
  }

  Widget _fotoPerfilWidget() {
    return GestureDetector(
      onTap: () => _seleccionarImagen(true),
      child: Stack(
        children: [
          CircleAvatar(
            radius: 45,
            backgroundColor: const Color(0xFFF0F0F0),
            backgroundImage: _fotoPerfil != null ? FileImage(_fotoPerfil!) : null,
            child: _fotoPerfil == null
                ? const Icon(Icons.camera_alt, size: 25, color: Color(0xFF717273))
                : null,
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: const BoxDecoration(
                color: Color(0xFFafc000),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.edit, color: Colors.white, size: 14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fotoFloreriaWidget() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Foto de la florería *',
          style: TextStyle(color: Color(0xFF444444), fontWeight: FontWeight.w500, fontSize: 14),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () => _seleccionarImagen(false),
          child: Container(
            height: 120,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFFF0F0F0),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFA1A1A1), width: 1.5),
            ),
            child: _fotoFloreria != null
                ? ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(_fotoFloreria!, fit: BoxFit.cover),
            )
                : const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.store, size: 35, color: Color(0xFF717273)),
                SizedBox(height: 6),
                Text('Agregar foto', style: TextStyle(color: Color(0xFF717273), fontSize: 12)),
              ],
            ),
          ),
        ),
        if (_enviado && _tipoSeleccionado == 1 && _fotoFloreria == null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'La foto de la florería es obligatoria',
              style: TextStyle(color: Colors.red, fontSize: 12),
            ),
          ),
      ],
    );
  }

  Widget _camposCliente() {
    return Column(
      children: [
        _campoTexto(
          label: 'Nombre',
          controller: _nombreController,
          icon: Icons.person_outline,
          obligatorio: true,
          validator: (value) => _validarSoloLetras(value, 'nombre'),
          inputFormatters: [
            SoloLetrasFormatter(),
            LengthLimitingTextInputFormatter(50),
          ],
        ),
        _campoTexto(
          label: 'Apellidos',
          controller: _apellidosController,
          icon: Icons.person_outlined,
          obligatorio: true,
          validator: (value) => _validarSoloLetras(value, 'apellido'),
          inputFormatters: [
            SoloLetrasFormatter(),
            LengthLimitingTextInputFormatter(50),
          ],
        ),
        _campoTexto(
          label: 'Usuario',
          controller: _usuarioController,
          icon: Icons.account_circle_outlined,
          obligatorio: true,
          validator: _validarUsuario,
          inputFormatters: [
            FilteringTextInputFormatter.allow(_usuarioRegex),
            LengthLimitingTextInputFormatter(20),
          ],
          mostrarMensajeUsuario: true,
        ),
        GestureDetector(
          onTap: _seleccionarFecha,
          child: AbsorbPointer(
            child: _campoTexto(
              label: 'Fecha de nacimiento',
              controller: _fechaController,
              icon: Icons.calendar_today_outlined,
              obligatorio: true,
              validator: (value) => _validarObligatorio(value, 'fecha de nacimiento'),
              onTap: _seleccionarFecha,
            ),
          ),
        ),
        _campoTexto(
          label: 'Teléfono',
          controller: _telefonoController,
          icon: Icons.phone_outlined,
          tipo: TextInputType.phone,
          obligatorio: true,
          validator: _validarTelefono,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9+]')),
            LengthLimitingTextInputFormatter(15),
          ],
        ),
        _campoTexto(
          label: 'Correo electrónico',
          controller: _correoController,
          icon: Icons.email_outlined,
          tipo: TextInputType.emailAddress,
          obligatorio: true,
          validator: _validarCorreo,
          inputFormatters: [
            LengthLimitingTextInputFormatter(100),
          ],
        ),
        _campoTexto(
          label: 'Contraseña',
          controller: _contrasenaController,
          icon: Icons.lock_outline,
          esPassword: true,
          mostrarToggle: true,
          obligatorio: true,
          validator: _validarContrasena,
          inputFormatters: [
            LengthLimitingTextInputFormatter(50),
          ],
        ),
        _campoTexto(
          label: 'Confirmar contraseña',
          controller: _confirmarController,
          icon: Icons.lock_outline,
          esPassword: true,
          mostrarToggle: false,
          obligatorio: true,
          validator: _validarConfirmarContrasena,
          inputFormatters: [
            LengthLimitingTextInputFormatter(50),
          ],
        ),
      ],
    );
  }

  Widget _dropdownMunicipio() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        value: _municipioSeleccionado,
        items: _municipiosMichoacan.map((String municipio) {
          return DropdownMenuItem<String>(
            value: municipio,
            child: Text(
              municipio,
              style: const TextStyle(fontSize: 14),
              overflow: TextOverflow.ellipsis,
            ),
          );
        }).toList(),
        onChanged: (String? nuevoMunicipio) {
          setState(() {
            _municipioSeleccionado = nuevoMunicipio;
          });
        },
        decoration: InputDecoration(
          labelText: 'Municipio *',
          labelStyle: const TextStyle(color: Color(0xFF444444), fontSize: 14),
          prefixIcon: const Icon(Icons.location_city_outlined, color: Color(0xFF717273), size: 20),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFA1A1A1), width: 1.5),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFafc000), width: 1.8),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.red, width: 1.5),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.red, width: 1.8),
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
        ),
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'Selecciona un municipio';
          }
          return null;
        },
        isExpanded: true,
      ),
    );
  }

  Widget _camposFloreria() {
    return Column(
      children: [
        _campoTexto(
          label: 'Nombre de la florería',
          controller: _nombreFloreriaController,
          icon: Icons.store_outlined,
          obligatorio: true,
          validator: _validarNombreFloreria,
          inputFormatters: [
            LengthLimitingTextInputFormatter(100),
          ],
        ),
        _campoTexto(
          label: 'Nombre del responsable',
          controller: _nombreResponsableController,
          icon: Icons.person_outlined,
          obligatorio: true,
          validator: _validarNombreResponsable,
          inputFormatters: [
            SoloLetrasFormatter(),
            LengthLimitingTextInputFormatter(50),
          ],
        ),
        _campoTexto(
          label: 'RFC de la florería',
          controller: _rfcController,
          icon: Icons.badge_outlined,
          obligatorio: true,
          validator: _validarRFC,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9&Ñ]')),
            UpperCaseTextFormatter(),
            LengthLimitingTextInputFormatter(13),
          ],
        ),
        _campoTexto(
          label: 'Descripción',
          controller: _descripcionController,
          icon: Icons.description_outlined,
          tipo: TextInputType.multiline,
          obligatorio: true,
          validator: _validarDescripcion,
          maxLines: 3,
          inputFormatters: [
            LengthLimitingTextInputFormatter(500),
          ],
        ),
        _campoTexto(
          label: 'Correo electrónico',
          controller: _correoController,
          icon: Icons.email_outlined,
          tipo: TextInputType.emailAddress,
          obligatorio: true,
          validator: _validarCorreo,
          inputFormatters: [
            LengthLimitingTextInputFormatter(100),
          ],
        ),
        _campoTexto(
          label: 'Teléfono de la florería',
          controller: _telefonoFloreriaController,
          icon: Icons.phone_outlined,
          tipo: TextInputType.phone,
          obligatorio: true,
          validator: _validarTelefono,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9+]')),
            LengthLimitingTextInputFormatter(15),
          ],
        ),
        _campoTexto(
          label: 'Dirección',
          controller: _direccionController,
          icon: Icons.location_on_outlined,
          obligatorio: true,
          validator: _validarDireccion,
          maxLines: 2,
          inputFormatters: [
            LengthLimitingTextInputFormatter(200),
          ],
        ),
        const SizedBox(height: 12),
        Column(
          children: [
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              child: DropdownButtonFormField<String>(
                value: _estadoSeleccionado,
                items: ['Michoacán'].map((String estado) {
                  return DropdownMenuItem<String>(
                    value: estado,
                    child: Text(
                      estado,
                      style: const TextStyle(fontSize: 14),
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: (String? nuevoEstado) {},
                decoration: InputDecoration(
                  labelText: 'Estado *',
                  labelStyle: const TextStyle(color: Color(0xFF444444), fontSize: 14),
                  prefixIcon: const Icon(Icons.map_outlined, color: Color(0xFF717273), size: 20),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFA1A1A1), width: 1.5),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFafc000), width: 1.8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                ),
                isExpanded: true,
              ),
            ),
            _dropdownMunicipio(),
          ],
        ),
        const SizedBox(height: 12),
        _campoTexto(
          label: 'Capacidad diaria',
          controller: _capacidadController,
          icon: Icons.inventory_2_outlined,
          tipo: TextInputType.number,
          obligatorio: true,
          validator: _validarCapacidad,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(4),
          ],
        ),
        const SizedBox(height: 12),
        _fotoFloreriaWidget(),
        const SizedBox(height: 12),
        _campoTexto(
          label: 'Contraseña',
          controller: _contrasenaController,
          icon: Icons.lock_outline,
          esPassword: true,
          mostrarToggle: true,
          obligatorio: true,
          validator: _validarContrasena,
          inputFormatters: [
            LengthLimitingTextInputFormatter(50),
          ],
        ),
        _campoTexto(
          label: 'Confirmar contraseña',
          controller: _confirmarController,
          icon: Icons.lock_outline,
          esPassword: true,
          mostrarToggle: false,
          obligatorio: true,
          validator: _validarConfirmarContrasena,
          inputFormatters: [
            LengthLimitingTextInputFormatter(50),
          ],
        ),
      ],
    );
  }

  void _mostrarToast(String mensaje, bool esExito) {
    if (!mounted) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (esExito) {
        CherryToast.success(
          title: Text(
            mensaje,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          description: null,
          animationType: AnimationType.fromTop,
          animationDuration: const Duration(milliseconds: 400),
          toastDuration: const Duration(seconds: 3),
          autoDismiss: true,
        ).show(context);
      } else {
        CherryToast.error(
          title: Text(
            mensaje,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          description: null,
          animationType: AnimationType.fromTop,
          animationDuration: const Duration(milliseconds: 400),
          toastDuration: const Duration(seconds: 3),
          autoDismiss: true,
        ).show(context);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEFEDED),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool isSmallScreen = constraints.maxWidth < 380;
            final bool isVerySmallScreen = constraints.maxWidth < 350;

            return Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                    horizontal: isVerySmallScreen ? 8 : 12,
                    vertical: isVerySmallScreen ? 12 : 16
                ),
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          width: isSmallScreen ? 32 : 36,
                          height: isSmallScreen ? 32 : 36,
                          decoration: BoxDecoration(
                            color: const Color(0xFFA1A1A1),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black26.withOpacity(0.2),
                                blurRadius: 4,
                                offset: const Offset(2, 2),
                              ),
                            ],
                          ),
                          child: Icon(
                              Icons.arrow_back_ios_new,
                              color: Colors.white,
                              size: isSmallScreen ? 14 : 16
                          ),
                        ),
                      ),
                    ),

                    SizedBox(height: isSmallScreen ? 12 : 16),

                    Container(
                      width: double.infinity,
                      constraints: BoxConstraints(
                          maxWidth: isVerySmallScreen ? 320 : 400
                      ),
                      padding: EdgeInsets.all(isSmallScreen ? 14 : 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black26.withOpacity(0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Crear Cuenta',
                              style: TextStyle(
                                fontSize: isSmallScreen ? 20 : 22,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFFafc000),
                              ),
                            ),

                            SizedBox(height: isSmallScreen ? 12 : 16),

                            GestureDetector(
                              onTap: () => _seleccionarImagen(true),
                              child: Stack(
                                children: [
                                  CircleAvatar(
                                    radius: isSmallScreen ? 40 : 45,
                                    backgroundColor: const Color(0xFFF0F0F0),
                                    backgroundImage: _fotoPerfil != null ? FileImage(_fotoPerfil!) : null,
                                    child: _fotoPerfil == null
                                        ? Icon(
                                        Icons.camera_alt,
                                        size: isSmallScreen ? 22 : 25,
                                        color: const Color(0xFF717273)
                                    )
                                        : null,
                                  ),
                                  Positioned(
                                    bottom: 0,
                                    right: 0,
                                    child: Container(
                                      padding: const EdgeInsets.all(5),
                                      decoration: const BoxDecoration(
                                        color: Color(0xFFafc000),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                          Icons.edit,
                                          color: Colors.white,
                                          size: isSmallScreen ? 12 : 14
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            SizedBox(height: isSmallScreen ? 12 : 16),

                            _selectorTipo(),

                            SizedBox(height: isSmallScreen ? 16 : 20),

                            if (_tipoSeleccionado == 0) _camposCliente(),
                            if (_tipoSeleccionado == 1) _camposFloreria(),

                            SizedBox(height: isSmallScreen ? 16 : 20),

                            SizedBox(
                              width: double.infinity,
                              height: isSmallScreen ? 44 : 48,
                              child: ElevatedButton(
                                onPressed: _loading ? null : _registrar,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFafc000),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: _loading
                                    ? SizedBox(
                                  height: isSmallScreen ? 16 : 18,
                                  width: isSmallScreen ? 16 : 18,
                                  child: const CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                  ),
                                )
                                    : Text(
                                  'Registrarse',
                                  style: TextStyle(
                                    fontSize: isSmallScreen ? 15 : 16,
                                    color: Colors.white,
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
            );
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    _correoController.dispose();
    _contrasenaController.dispose();
    _confirmarController.dispose();
    _nombreController.dispose();
    _apellidosController.dispose();
    _usuarioController.dispose();
    _fechaController.dispose();
    _telefonoController.dispose();
    _nombreFloreriaController.dispose();
    _nombreResponsableController.dispose();
    _descripcionController.dispose();
    _telefonoFloreriaController.dispose();
    _direccionController.dispose();
    _rfcController.dispose();
    _capacidadController.dispose();
    super.dispose();
  }
}