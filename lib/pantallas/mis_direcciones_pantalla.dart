import 'package:flutter/material.dart';
import 'package:floreriaexpressapp/servicios/api_service.dart';
import 'package:cherry_toast/cherry_toast.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import 'dart:convert';

class MisDireccionesPantalla extends StatefulWidget {
  final int idCliente;

  const MisDireccionesPantalla({super.key, required this.idCliente});

  @override
  State<MisDireccionesPantalla> createState() => _MisDireccionesPantallaState();
}

class _MisDireccionesPantallaState extends State<MisDireccionesPantalla> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  List<Map<String, dynamic>> _direcciones = [];
  bool _isLoading = true;
  bool _hasError = false;
  bool _datosCargados = false;

  // Lista de municipios de Michoacán (sin duplicados)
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
    if (!_datosCargados) {
      _cargarDirecciones();
    }
  }

  @override
  void dispose() {
    _direcciones.clear();
    super.dispose();
  }

  Future<void> _cargarDirecciones() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      print('🔄 Cargando direcciones para cliente: ${widget.idCliente}');
      final List<Map<String, dynamic>> response = await ApiService.obtenerDireccionesCliente(widget.idCliente);

      print('📦 Respuesta de direcciones: ${response.length} direcciones');

      if (mounted) {
        setState(() {
          _direcciones = _convertirListaSegura(response);
          _isLoading = false;
          _hasError = false;
          _datosCargados = true;
        });
      }

      print('✅ Direcciones cargadas: ${_direcciones.length}');

    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
        });
        print('❌ Error cargando direcciones: $e');
        _mostrarError("No se pudo cargar las direcciones: $e");
      }
    }
  }

  List<Map<String, dynamic>> _convertirListaSegura(List<Map<String, dynamic>> data) {
    try {
      return data.map((item) {
        if (item is Map<String, dynamic>) {
          return item;
        } else if (item is Map) {
          return Map<String, dynamic>.from(item);
        } else {
          return <String, dynamic>{'error': 'Formato inválido'};
        }
      }).toList();
    } catch (e) {
      print('❌ Error convirtiendo lista: $e');
      return [];
    }
  }

  void _mostrarError(String mensaje) {
    if (!mounted) return;
    CherryToast.error(
      title: const Text("Error"),
      description: Text(mensaje),
      autoDismiss: true,
    ).show(context);
  }

  void _mostrarExito(String mensaje) {
    if (!mounted) return;
    CherryToast.success(
      title: const Text("¡Éxito!"),
      description: Text(mensaje),
      autoDismiss: true,
    ).show(context);
  }

  void _abrirFormularioAgregar() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => FormularioDireccion(
        idCliente: widget.idCliente,
        municipios: _municipiosMichoacan,
        onGuardar: () {
          _cargarDirecciones();
        },
      ),
    );
  }

  void _abrirFormularioEditar(Map<String, dynamic> direccion) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => FormularioDireccion(
        idCliente: widget.idCliente,
        direccion: direccion,
        municipios: _municipiosMichoacan,
        onGuardar: () {
          _cargarDirecciones();
        },
      ),
    );
  }

  void _eliminarDireccion(int idDireccion) async {
    final confirmacion = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar dirección'),
        content: const Text('¿Estás seguro de que quieres eliminar esta dirección?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar', style: TextStyle(color: Color(0xFFAFC000))),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmacion == true) {
      final resultado = await ApiService.eliminarDireccion(idDireccion);
      if (resultado['success'] == true) {
        _mostrarExito('Dirección eliminada correctamente');
        _cargarDirecciones();
      } else {
        _mostrarError(resultado['message'] ?? 'Error al eliminar la dirección');
      }
    }
  }

  void _establecerDireccionPrincipal(int idDireccion) async {
    final resultado = await ApiService.establecerDireccionPrincipal(idDireccion, widget.idCliente);
    if (resultado['success'] == true) {
      _mostrarExito('Dirección establecida como principal');
      _cargarDirecciones();
    } else {
      _mostrarError(resultado['message'] ?? 'Error al establecer dirección principal');
    }
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Lottie.asset(
            'assets/animaciones/No-Connection.json',
            width: 200,
            height: 200,
            fit: BoxFit.contain,
          ),
          const SizedBox(height: 20),
          const Text(
            'Error al cargar direcciones',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _cargarDirecciones,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFAFC000),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Reintentar',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyWidget() {
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Lottie.asset(
              'assets/animaciones/Empty Box.json',
              width: 200,
              height: 200,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 20),
            const Text(
              'No tienes direcciones guardadas',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Agrega una dirección para comenzar',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 20),
            _buildBotonAgregar(),
          ],
        ),
      ),
    );
  }

  Widget _buildBotonAgregar() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 20),
      child: ElevatedButton(
        onPressed: _abrirFormularioAgregar,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFAFC000),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(vertical: 15),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add, color: Colors.white, size: 20),
            SizedBox(width: 8),
            Text(
              'Agregar nueva dirección',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDireccionCard(int index) {
    final direccion = _direcciones[index];
    final bool esPrincipal = direccion['es_principal'] == 1;
    const Color verdeLima = Color(0xFFAFC000);
    const Color morado = Color(0xFFC33A94);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 🔹 Fila superior con nombre y etiqueta "Principal"
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  direccion['nombre_receptor'] ?? 'Sin nombre',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Colors.black87,
                  ),
                ),
                if (esPrincipal)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: morado.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: morado),
                    ),
                    child: const Text(
                      "Principal",
                      style: TextStyle(
                        color: morado,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),

            // 🔸 Dirección completa
            Text(
              "${direccion['calle'] ?? ''}, ${direccion['colonia'] ?? ''}",
              style: const TextStyle(
                color: Colors.black54,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            Text(
              "${direccion['municipio'] ?? ''}, ${direccion['estado'] ?? ''}",
              style: const TextStyle(
                color: Colors.black54,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            Text(
              "C.P. ${direccion['codigo_postal'] ?? ''}",
              style: const TextStyle(
                color: Colors.black54,
                fontSize: 14,
                height: 1.4,
              ),
            ),

            if (direccion['referencias'] != null && direccion['referencias'].isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                "Referencias: ${direccion['referencias']}",
                style: const TextStyle(
                  color: Colors.black54,
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],

            const SizedBox(height: 12),

            // 🔸 Línea divisoria
            Container(
              height: 1,
              color: Colors.grey[300],
            ),

            const SizedBox(height: 12),

            // 🔸 Acciones
            Row(
              children: [
                // Botón Editar
                Expanded(
                  child: GestureDetector(
                    onTap: () => _abrirFormularioEditar(direccion),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: verdeLima.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: verdeLima),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.edit, color: Color(0xFFAFC000), size: 16),
                          SizedBox(width: 5),
                          Text(
                            "Editar",
                            style: TextStyle(
                              color: Color(0xFFAFC000),
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),

                // Botón Eliminar
                Expanded(
                  child: GestureDetector(
                    onTap: () => _eliminarDireccion(direccion['id_direccion']),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.delete, color: Colors.red, size: 16),
                          SizedBox(width: 5),
                          Text(
                            "Eliminar",
                            style: TextStyle(
                              color: Colors.red,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),

                // Botón Establecer como Principal (solo si no es principal)
                if (!esPrincipal)
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _establecerDireccionPrincipal(direccion['id_direccion']),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: morado.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: morado),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.star, color: Color(0xFFC33A94), size: 16),
                            SizedBox(width: 5),
                            Text(
                              "Principal",
                              style: TextStyle(
                                color: Color(0xFFC33A94),
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F2),
      body: SafeArea(
        child: Column(
          children: [
            _buildEncabezado(),
            Expanded(child: _buildContenidoPrincipal()),
          ],
        ),
      ),
    );
  }

  Widget _buildEncabezado() {
    return Container(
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
            color: const Color(0xFFAFC000).withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back, color: Colors.white),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Mis Direcciones',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContenidoPrincipal() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildListaDirecciones(),
        ],
      ),
    );
  }

  Widget _buildListaDirecciones() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFEDEAE8),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTituloSeccion(),
          _buildContenidoDirecciones(),
        ],
      ),
    );
  }

  Widget _buildTituloSeccion() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
      child: Text(
        'Direcciones guardadas (${_direcciones.length})',
        style: const TextStyle(
          color: Color(0xFFAFC000),
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildContenidoDirecciones() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFFAFC000)));
    }
    if (_hasError) {
      return _buildErrorWidget();
    }
    if (_direcciones.isEmpty) {
      return _buildEmptyWidget();
    }
    return Column(
      children: [
        ListView.builder(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemCount: _direcciones.length,
          itemBuilder: (context, index) => _buildDireccionCard(index),
        ),
        const SizedBox(height: 20),
        _buildBotonAgregar(),
        const SizedBox(height: 10),
      ],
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

// Formulario para agregar/editar dirección
class FormularioDireccion extends StatefulWidget {
  final int idCliente;
  final Map<String, dynamic>? direccion;
  final List<String> municipios;
  final VoidCallback onGuardar;

  const FormularioDireccion({
    super.key,
    required this.idCliente,
    this.direccion,
    required this.municipios,
    required this.onGuardar,
  });

  @override
  State<FormularioDireccion> createState() => _FormularioDireccionState();
}

class _FormularioDireccionState extends State<FormularioDireccion> {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();
  final _nombreController = TextEditingController();
  final _apellidosController = TextEditingController();
  final _telefonoController = TextEditingController();
  final _codigoPostalController = TextEditingController();
  final _coloniaController = TextEditingController();
  final _calleController = TextEditingController();
  final _referenciasController = TextEditingController();

  String? _municipioSeleccionado;
  bool _enviado = false;
  bool _loading = false;

  // Expresiones regulares para validaciones
  final RegExp _soloLetrasRegex = RegExp(r'^[a-zA-ZáéíóúÁÉÍÓÚñÑ\s]+$');
  final RegExp _telefonoRegex = RegExp(r'^[0-9]{10}$');
  final RegExp _soloNumerosRegex = RegExp(r'^[0-9]+$');

  @override
  void initState() {
    super.initState();
    if (widget.direccion != null) {
      _cargarDatosExistente();
    }
  }

  void _cargarDatosExistente() {
    final direccion = widget.direccion!;
    _nombreController.text = direccion['nombre_receptor']?.toString() ?? '';
    _apellidosController.text = direccion['apellidos_receptor']?.toString() ?? '';
    _telefonoController.text = direccion['telefono_receptor']?.toString() ?? '';
    _codigoPostalController.text = direccion['codigo_postal']?.toString() ?? '';
    _coloniaController.text = direccion['colonia']?.toString() ?? '';
    _calleController.text = direccion['calle']?.toString() ?? '';
    _referenciasController.text = direccion['referencias']?.toString() ?? '';
    _municipioSeleccionado = direccion['municipio']?.toString();
  }

  Future<void> _guardarDireccion() async {
    setState(() {
      _enviado = true;
    });

    if (!_formKey.currentState!.validate()) {
      _mostrarError('Por favor corrige los errores en el formulario');
      return;
    }

    if (_municipioSeleccionado == null) {
      _mostrarError('Por favor selecciona un municipio');
      return;
    }

    setState(() => _loading = true);

    try {
      final direccion = <String, String>{
        'id_cliente': widget.idCliente.toString(),
        'nombre_receptor': _nombreController.text.trim(),
        'apellidos_receptor': _apellidosController.text.trim(),
        'telefono_receptor': _telefonoController.text.trim(),
        'codigo_postal': _codigoPostalController.text.trim(),
        'estado': 'Michoacán',
        'municipio': _municipioSeleccionado!,
        'colonia': _coloniaController.text.trim(),
        'calle': _calleController.text.trim(),
        'referencias': _referenciasController.text.trim(),
      };

      if (widget.direccion != null) {
        final idDireccion = widget.direccion!['id_direccion'];
        direccion['id_direccion'] = idDireccion.toString();
      }

      print('📤 Enviando datos: $direccion');

      final resultado = widget.direccion == null
          ? await ApiService.guardarDireccion(direccion)
          : await ApiService.actualizarDireccion(direccion);

      print('📥 Respuesta: $resultado');

      if (resultado['success'] == true) {
        widget.onGuardar();
        _mostrarExito(widget.direccion == null
            ? 'Dirección guardada correctamente'
            : 'Dirección actualizada correctamente');

        if (mounted) {
          Navigator.pop(context);
        }
      } else {
        _mostrarError(resultado['message'] ?? 'Error al guardar la dirección');
      }
    } catch (e) {
      print('❌ Error: $e');
      _mostrarError('Error de conexión: $e');
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _mostrarError(String mensaje) {
    if (!mounted) return;
    CherryToast.error(
      title: const Text("Error"),
      description: Text(mensaje),
      autoDismiss: true,
    ).show(context);
  }

  void _mostrarExito(String mensaje) {
    if (!mounted) return;
    CherryToast.success(
      title: const Text("¡Éxito!"),
      description: Text(mensaje),
      autoDismiss: true,
    ).show(context);
  }

  // VALIDADORES
  String? _validarObligatorio(String? value, String campo) {
    if (value == null || value.isEmpty) return 'El $campo es obligatorio';
    return null;
  }

  String? _validarSoloLetras(String? value, String campo) {
    if (value == null || value.isEmpty) return 'El $campo es obligatorio';
    if (!_soloLetrasRegex.hasMatch(value)) return 'El $campo solo puede contener letras y espacios';
    return null;
  }

  String? _validarTelefono(String? value) {
    if (value == null || value.isEmpty) return 'El teléfono es obligatorio';
    if (!_telefonoRegex.hasMatch(value)) return 'El teléfono debe tener 10 dígitos';
    return null;
  }

  String? _validarCodigoPostal(String? value) {
    if (value == null || value.isEmpty) return 'El código postal es obligatorio';
    if (!_soloNumerosRegex.hasMatch(value)) return 'El código postal debe contener solo números';
    if (value.length != 5) return 'El código postal debe tener 5 dígitos';
    return null;
  }

  // Widget para construir un campo de texto con el estilo del registro
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    int maxLines = 1,
    bool obligatorio = false,
    List<TextInputFormatter>? inputFormatters,
    void Function()? onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        validator: validator,
        maxLines: maxLines,
        inputFormatters: inputFormatters,
        onTap: onTap,
        decoration: InputDecoration(
          labelText: '$label${obligatorio ? ' *' : ''}',
          labelStyle: const TextStyle(color: Color(0xFF444444), fontSize: 14),
          prefixIcon: Icon(icon, color: const Color(0xFF717273), size: 20),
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
      ),
    );
  }

  // Widget para el dropdown de municipio con el nuevo estilo
  Widget _buildDropdownMunicipio() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        value: _municipioSeleccionado,
        items: widget.municipios.map((municipio) {
          return DropdownMenuItem(
            value: municipio,
            child: Text(
              municipio,
              style: const TextStyle(fontSize: 14),
              overflow: TextOverflow.ellipsis,
            ),
          );
        }).toList(),
        onChanged: (value) {
          setState(() {
            _municipioSeleccionado = value;
          });
        },
        decoration: InputDecoration(
          labelText: 'Municipio *',
          labelStyle: const TextStyle(color: Color(0xFF444444), fontSize: 14),
          prefixIcon: const Icon(Icons.location_on, color: Color(0xFF717273), size: 20),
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

  // Función para hacer scroll automático cuando se enfoca un campo
  void _scrollToField() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    const Color verdeLima = Color(0xFFafc000);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          controller: _scrollController,
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                widget.direccion == null ? 'Agregar dirección' : 'Editar dirección',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              _buildTextField(
                controller: _nombreController,
                label: 'Nombre(s)',
                icon: Icons.person,
                obligatorio: true,
                validator: (value) => _validarSoloLetras(value, 'nombre'),
                inputFormatters: [
                  SoloLetrasFormatter(),
                  LengthLimitingTextInputFormatter(50),
                ],
                onTap: _scrollToField,
              ),
              _buildTextField(
                controller: _apellidosController,
                label: 'Apellidos',
                icon: Icons.person_outline,
                obligatorio: true,
                validator: (value) => _validarSoloLetras(value, 'apellido'),
                inputFormatters: [
                  SoloLetrasFormatter(),
                  LengthLimitingTextInputFormatter(50),
                ],
                onTap: _scrollToField,
              ),
              _buildTextField(
                controller: _telefonoController,
                label: 'Teléfono',
                icon: Icons.phone,
                keyboardType: TextInputType.phone,
                obligatorio: true,
                validator: _validarTelefono,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(10),
                ],
                onTap: _scrollToField,
              ),
              _buildTextField(
                controller: _codigoPostalController,
                label: 'Código Postal',
                icon: Icons.markunread_mailbox,
                keyboardType: TextInputType.number,
                obligatorio: true,
                validator: _validarCodigoPostal,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(5),
                ],
                onTap: _scrollToField,
              ),
              _buildDropdownMunicipio(),
              _buildTextField(
                controller: _coloniaController,
                label: 'Colonia',
                icon: Icons.location_city,
                obligatorio: true,
                validator: (value) => _validarObligatorio(value, 'colonia'),
                inputFormatters: [
                  LengthLimitingTextInputFormatter(100),
                ],
                onTap: _scrollToField,
              ),
              _buildTextField(
                controller: _calleController,
                label: 'Calle y número',
                icon: Icons.home,
                obligatorio: true,
                validator: (value) => _validarObligatorio(value, 'calle y número'),
                inputFormatters: [
                  LengthLimitingTextInputFormatter(200),
                ],
                onTap: _scrollToField,
              ),
              _buildTextField(
                controller: _referenciasController,
                label: 'Referencias (opcional)',
                icon: Icons.notes,
                maxLines: 2,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(300),
                ],
                onTap: _scrollToField,
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _loading ? null : _guardarDireccion,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: verdeLima,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _loading
                      ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                      : Text(
                    widget.direccion == null ? 'Guardar' : 'Actualizar',
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _nombreController.dispose();
    _apellidosController.dispose();
    _telefonoController.dispose();
    _codigoPostalController.dispose();
    _coloniaController.dispose();
    _calleController.dispose();
    _referenciasController.dispose();
    super.dispose();
  }
}