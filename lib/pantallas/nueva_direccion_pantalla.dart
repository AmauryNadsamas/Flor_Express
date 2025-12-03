import 'package:flutter/material.dart';
import 'package:floreriaexpressapp/servicios/api_service.dart';
import 'package:floreriaexpressapp/pantallas/mapa_seleccion_pantalla.dart';
import 'package:cherry_toast/cherry_toast.dart';
import 'package:flutter/services.dart';

class NuevaDireccionPantalla extends StatefulWidget {
  final int idCliente;
  final VoidCallback onDireccionAgregada;

  const NuevaDireccionPantalla({
    super.key,
    required this.idCliente,
    required this.onDireccionAgregada,
  });

  @override
  State<NuevaDireccionPantalla> createState() => _NuevaDireccionPantallaState();
}

class _NuevaDireccionPantallaState extends State<NuevaDireccionPantalla> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _apellidosController = TextEditingController();
  final TextEditingController _telefonoController = TextEditingController();
  final TextEditingController _codigoPostalController = TextEditingController();
  final TextEditingController _coloniaController = TextEditingController();
  final TextEditingController _calleController = TextEditingController();
  final TextEditingController _referenciasController = TextEditingController();

  double? _longitud;
  double? _latitud;
  bool _isLoading = false;
  String? _municipioSeleccionado;

  // Lista completa de municipios de Michoacán en orden alfabético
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
  ]..sort(); // Ordenar alfabéticamente

  @override
  void initState() {
    super.initState();
    // Ordenar la lista alfabéticamente
    _municipiosMichoacan.sort();
  }

  Future<void> _seleccionarUbicacion() async {
    final resultado = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const MapaSeleccionPantalla(),
      ),
    );

    if (resultado != null) {
      setState(() {
        _longitud = resultado['longitud'];
        _latitud = resultado['latitud'];
      });
    }
  }

  void _guardarDireccion() async {
    if (!_formKey.currentState!.validate()) return;

    if (_municipioSeleccionado == null) {
      _mostrarError("Por favor selecciona un municipio");
      return;
    }

    setState(() { _isLoading = true; });

    try {
      final direccionData = {
        'id_cliente': widget.idCliente.toString(),
        'nombre_receptor': _nombreController.text.trim(),
        'apellidos_receptor': _apellidosController.text.trim(),
        'telefono_receptor': _telefonoController.text.trim(),
        'codigo_postal': _codigoPostalController.text.trim(),
        'estado': 'Michoacán', // Estado fijo
        'municipio': _municipioSeleccionado!, // Municipio seleccionado del dropdown
        'colonia': _coloniaController.text.trim(),
        'calle': _calleController.text.trim(),
        'referencias': _referenciasController.text.trim(),
        'longitud': _longitud?.toString() ?? '0',
        'latitud': _latitud?.toString() ?? '0',
      };

      final resultado = await ApiService.guardarDireccion(direccionData);

      setState(() { _isLoading = false; });

      if (resultado['success'] == true) {
        // Cerrar el modal y notificar
        Navigator.pop(context);
        widget.onDireccionAgregada();

        // Mostrar mensaje de éxito
        _mostrarExito("Dirección agregada correctamente");
      } else {
        _mostrarError(resultado['message'] ?? "Error al guardar la dirección");
      }
    } catch (e) {
      setState(() { _isLoading = false; });
      _mostrarError("Error de conexión: $e");
    }
  }

  void _mostrarExito(String mensaje) {
    CherryToast.success(
      title: const Text("¡Éxito!"),
      description: Text(mensaje),
      autoDismiss: true,
    ).show(context);
  }

  void _mostrarError(String mensaje) {
    CherryToast.error(
      title: const Text("Error"),
      description: Text(mensaje),
      autoDismiss: true,
    ).show(context);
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
    bool readOnly = false,
    String? initialValue,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        validator: validator,
        maxLines: maxLines,
        inputFormatters: inputFormatters,
        readOnly: readOnly,
        initialValue: initialValue,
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

  // Widget para el dropdown de municipio
  Widget _buildDropdownMunicipio() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        value: _municipioSeleccionado,
        items: _municipiosMichoacan.map((municipio) {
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
          prefixIcon: const Icon(Icons.location_city, color: Color(0xFF717273), size: 20),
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

  // Widget para mostrar la imagen del mapa cuando está seleccionada
  Widget _buildMapaSeleccionado() {
    return Stack(
      children: [
        // Imagen del mapa
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.asset(
            'assets/images/mapa_simulado.jpeg',
            width: double.infinity,
            height: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                color: const Color(0xFFE8F5E8),
                child: const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.map_outlined,
                        size: 40,
                        color: Color(0xFFAFC000),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Mapa no disponible',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        // Indicador de ubicación
        const Center(
          child: Icon(
            Icons.location_pin,
            color: Color(0xFFC33A94),
            size: 40,
          ),
        ),

        // Coordenadas en esquina inferior
        Positioned(
          bottom: 8,
          left: 8,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.9),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              'Lat: ${_latitud!.toStringAsFixed(6)}\nLng: ${_longitud!.toStringAsFixed(6)}',
              style: const TextStyle(
                fontSize: 10,
                color: Colors.black87,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),

        // Badge de confirmado
        Positioned(
          top: 8,
          right: 8,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFafc000),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check, color: Colors.white, size: 12),
                SizedBox(width: 4),
                Text(
                  'Seleccionado',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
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
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back, color: Color(0xFF717273)),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'Nueva Dirección',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _buildTextField(
                controller: _nombreController,
                label: 'Nombre(s)',
                icon: Icons.person,
                obligatorio: true,
                validator: (value) {
                  if (value == null || value.isEmpty) return 'El nombre es obligatorio';
                  return null;
                },
              ),
              _buildTextField(
                controller: _apellidosController,
                label: 'Apellidos',
                icon: Icons.person_outline,
                obligatorio: true,
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Los apellidos son obligatorios';
                  return null;
                },
              ),
              _buildTextField(
                controller: _telefonoController,
                label: 'Teléfono',
                icon: Icons.phone,
                keyboardType: TextInputType.phone,
                obligatorio: true,
                validator: (value) {
                  if (value == null || value.isEmpty) return 'El teléfono es obligatorio';
                  if (value.length != 10) return 'El teléfono debe tener 10 dígitos';
                  return null;
                },
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(10),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: _buildTextField(
                      controller: _codigoPostalController,
                      label: 'Código Postal',
                      icon: Icons.markunread_mailbox,
                      keyboardType: TextInputType.number,
                      obligatorio: true,
                      validator: (value) {
                        if (value == null || value.isEmpty) return 'El código postal es obligatorio';
                        if (value.length != 5) return 'El código postal debe tener 5 dígitos';
                        return null;
                      },
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(5),
                      ],
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    flex: 3,
                    child: _buildTextField(
                      controller: TextEditingController(text: 'Michoacán'),
                      label: 'Estado',
                      icon: Icons.map,
                      obligatorio: true,
                      readOnly: true, // Campo de solo lectura
                    ),
                  ),
                ],
              ),
              _buildDropdownMunicipio(),
              _buildTextField(
                controller: _coloniaController,
                label: 'Colonia',
                icon: Icons.location_city,
                obligatorio: true,
                validator: (value) {
                  if (value == null || value.isEmpty) return 'La colonia es obligatoria';
                  return null;
                },
              ),
              _buildTextField(
                controller: _calleController,
                label: 'Calle y número',
                icon: Icons.home,
                obligatorio: true,
                validator: (value) {
                  if (value == null || value.isEmpty) return 'La calle y número son obligatorios';
                  return null;
                },
              ),
              _buildTextField(
                controller: _referenciasController,
                label: 'Referencias (opcional)',
                icon: Icons.notes,
                maxLines: 2,
              ),
              const SizedBox(height: 20),

              // Sección de mapa
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Ubicación en el mapa',
                      style: TextStyle(
                        color: Color(0xFF444444),
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 150,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFA1A1A1), width: 1.5),
                      ),
                      child: _longitud == null || _latitud == null
                          ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.map_outlined, size: 40, color: Color(0xFF717273)),
                          const SizedBox(height: 10),
                          const Text(
                            'No se ha seleccionado ubicación',
                            style: TextStyle(color: Color(0xFF717273)),
                          ),
                        ],
                      )
                          : _buildMapaSeleccionado(),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: _seleccionarUbicacion,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: verdeLima,
                          side: const BorderSide(color: Color(0xFFafc000)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.map, size: 20),
                        label: const Text(
                          'Seleccionar en el mapa',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _guardarDireccion,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: verdeLima,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                      : const Text(
                    'Guardar dirección',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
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