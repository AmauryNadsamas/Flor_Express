import 'package:flutter/material.dart';
import 'package:cherry_toast/cherry_toast.dart';
import 'package:flutter/services.dart';

import '../servicios/api_service.dart';
import 'confirmacion_pedido_pantalla.dart';
import 'mensaje_tarjeta.dart';

class MetodoPagoPantalla extends StatefulWidget {
  final int idCliente;
  final double total;
  final int idDireccion;

  const MetodoPagoPantalla({
    super.key,
    required this.idCliente,
    required this.total,
    required this.idDireccion,
  });

  @override
  State<MetodoPagoPantalla> createState() => _MetodoPagoPantallaState();
}

class _MetodoPagoPantallaState extends State<MetodoPagoPantalla> {
  String? metodoPagoSeleccionado;
  bool _isLoading = false; // VARIABLE FALTANTE AÑADIDA AQUÍ

  // Controladores para los campos de tarjeta
  final TextEditingController _numeroTarjetaController = TextEditingController();
  final TextEditingController _nombreTitularController = TextEditingController();
  final TextEditingController _fechaExpiracionController = TextEditingController();
  final TextEditingController _cvvController = TextEditingController();

  final Map<String, dynamic> metodosPago = {
    'tarjeta': {
      'nombre': 'Tarjeta de crédito/débito',
      'imagen': 'assets/images/tarjeta.jpg',
      'descripcion': 'Paga con tu tarjeta Visa, Mastercard o American Express',
    },
    'oxxo': {
      'nombre': 'OXXO',
      'imagen': 'assets/images/Oxxo.png',
      'descripcion': 'Paga en efectivo en cualquier tienda OXXO',
    },
    'mercadopago': {
      'nombre': 'Mercado Pago',
      'imagen': 'assets/images/mercadopago.jpg',
      'descripcion': 'Paga seguro con tu cuenta de Mercado Pago',
    },
    'paypal': {
      'nombre': 'PayPal',
      'imagen': 'assets/images/paypal.png',
      'descripcion': 'Paga seguro con tu cuenta PayPal',
    },
  };

  // Lista de tarjetas aceptadas con sus imágenes (solo visual)
  final List<Map<String, String>> tarjetasAceptadas = [
    {'nombre': 'VISA', 'imagen': 'assets/images/visa.png'},
    {'nombre': 'AMERICAN EXPRESS', 'imagen': 'assets/images/american_express.png'},
    {'nombre': 'DISCOVER', 'imagen': 'assets/images/discover.png'},
    {'nombre': 'MAESTRO', 'imagen': 'assets/images/maestro.png'},
    {'nombre': 'DINERS CLUB', 'imagen': 'assets/images/master_card.png'},
    {'nombre': 'CARNET', 'imagen': 'assets/images/carnet.png'},
  ];

  void _continuarAConfirmacion() async {
    if (metodoPagoSeleccionado == null) {
      _mostrarError("Por favor selecciona un método de pago");
      return;
    }

    // Validar si se seleccionó tarjeta y los campos están llenos
    if (metodoPagoSeleccionado == 'tarjeta') {
      if (_numeroTarjetaController.text.isEmpty ||
          _nombreTitularController.text.isEmpty ||
          _fechaExpiracionController.text.isEmpty ||
          _cvvController.text.isEmpty) {
        _mostrarError("Por favor completa todos los datos de la tarjeta");
        return;
      }

      // Validar formato de número de tarjeta (debe tener 19 caracteres con espacios)
      if (_numeroTarjetaController.text.replaceAll(' ', '').length != 16) {
        _mostrarError("El número de tarjeta debe tener 16 dígitos");
        return;
      }

      // Validar formato de fecha (MM/AA)
      if (!_fechaExpiracionController.text.contains('/') ||
          _fechaExpiracionController.text.length != 5) {
        _mostrarError("La fecha debe tener formato MM/AA");
        return;
      }

      // Validar CVV (3 dígitos)
      if (_cvvController.text.length != 3) {
        _mostrarError("El CVV debe tener 3 dígitos");
        return;
      }
    }

    // Verificar si el carrito tiene productos de categoría amor/regalos
    setState(() {
      _isLoading = true;
    });

    try {
      final resultado = await ApiService.verificarCarritoCategoria(
        idCliente: widget.idCliente,
      );

      if (!mounted) return;

      if (resultado['success'] == true && resultado['tiene_categoria_especial'] == true) {
        // Navegar a pantalla de mensaje de tarjeta
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MensajeTarjetaPantalla(
              idCliente: widget.idCliente,
              total: widget.total,
              idDireccion: widget.idDireccion,
              metodoPago: metodoPagoSeleccionado!,
              datosTarjeta: metodoPagoSeleccionado == 'tarjeta'
                  ? {
                'numero': _numeroTarjetaController.text.replaceAll(' ', ''),
                'nombreTitular': _nombreTitularController.text,
                'fechaExpiracion': _fechaExpiracionController.text,
                'cvv': _cvvController.text,
              }
                  : null,
            ),
          ),
        );
      } else {
        // Navegar directamente a confirmación - CORREGIDO
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ConfirmacionPedidoPantalla(
              idCliente: widget.idCliente,
              total: widget.total,
              idDireccion: widget.idDireccion,
              metodoPago: metodoPagoSeleccionado!,
              datosTarjeta: metodoPagoSeleccionado == 'tarjeta'
                  ? {
                'numero': _numeroTarjetaController.text.replaceAll(' ', ''),
                'nombreTitular': _nombreTitularController.text,
                'fechaExpiracion': _fechaExpiracionController.text,
                'cvv': _cvvController.text,
              }
                  : null,
              mensajeTarjeta: '', // Esto debe ser String, no Map
            ),
          ),
        );
      }
    } catch (e) {
      _mostrarError("Error al verificar categorías del carrito: $e");
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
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
    bool obscureText = false,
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
        obscureText: obscureText,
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

  // Widget para mostrar las imágenes de las tarjetas (solo visual)
  Widget _buildTarjetasAceptadas() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: tarjetasAceptadas.map((tarjeta) {
        return Image.asset(
          tarjeta['imagen']!,
          width: 40,
          height: 25,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              width: 40,
              height: 25,
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(4),
              ),
              child: Center(
                child: Text(
                  tarjeta['nombre']!.substring(0, 1),
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            );
          },
        );
      }).toList(),
    );
  }

  Widget _buildTarjetaCard() {
    bool isSelected = metodoPagoSeleccionado == 'tarjeta';
    const Color verdeLima = Color(0xFFAFC000);

    return Column(
      children: [
        // Tarjeta de selección
        GestureDetector(
          onTap: () {
            setState(() {
              metodoPagoSeleccionado = 'tarjeta';
            });
          },
          child: Container(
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
              border: isSelected ? Border.all(color: verdeLima, width: 2) : null,
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      // Contenedor para la imagen
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.grey[300]!),
                        ),
                        child: Center(
                          child: Image.asset(
                            'assets/images/tarjeta.jpg',
                            width: 50,
                            height: 50,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  color: Colors.grey[200],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Center(
                                  child: Text(
                                    'Logo',
                                    style: TextStyle(
                                      color: Colors.grey,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),

                      // Información del método de pago
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tarjeta de crédito/débito',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: isSelected ? verdeLima : Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Paga con tu tarjeta Visa, Mastercard o American Express',
                              style: TextStyle(
                                color: Colors.black54,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Radio button
                      Radio<String>(
                        value: 'tarjeta',
                        groupValue: metodoPagoSeleccionado,
                        onChanged: (value) {
                          setState(() {
                            metodoPagoSeleccionado = value;
                          });
                        },
                        activeColor: verdeLima,
                      ),
                    ],
                  ),
                  // Mostrar siempre las tarjetas aceptadas (incluso cuando no está seleccionada)
                  const SizedBox(height: 12),
                  _buildTarjetasAceptadas(),
                ],
              ),
            ),
          ),
        ),

        // Formulario de tarjeta (solo cuando está seleccionado) - SOLO CAMPOS
        if (isSelected) _buildCamposTarjeta(),
      ],
    );
  }

  Widget _buildCamposTarjeta() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Número de tarjeta con formato
          _buildTextField(
            controller: _numeroTarjetaController,
            label: 'Número de tarjeta',
            icon: Icons.credit_card,
            keyboardType: TextInputType.number,
            obligatorio: true,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(19), // 16 dígitos + 3 espacios
              _TarjetaNumberInputFormatter(), // Formateador personalizado
            ],
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'El número de tarjeta es obligatorio';
              }
              if (value.replaceAll(' ', '').length != 16) {
                return 'El número de tarjeta debe tener 16 dígitos';
              }
              return null;
            },
          ),

          // Nombre del titular
          _buildTextField(
            controller: _nombreTitularController,
            label: 'Nombre del titular',
            icon: Icons.person,
            obligatorio: true,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'El nombre del titular es obligatorio';
              }
              return null;
            },
          ),

          // Fecha de expiración y CVV en fila
          Row(
            children: [
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(bottom: 4, left: 4),
                      child: Text(
                        'Fecha de expiración',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF444444),
                        ),
                      ),
                    ),
                    _buildTextField(
                      controller: _fechaExpiracionController,
                      label: 'MM/AA',
                      icon: Icons.calendar_today,
                      keyboardType: TextInputType.number,
                      obligatorio: true,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(5),
                        _FechaExpiracionInputFormatter(),
                      ],
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'La fecha es obligatoria';
                        }
                        if (value.length != 5) {
                          return 'Formato inválido (MM/AA)';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(bottom: 4, left: 4),
                      child: Text(
                        'Código de seguridad',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF444444),
                        ),
                      ),
                    ),
                    _buildTextField(
                      controller: _cvvController,
                      label: 'CVV',
                      icon: Icons.lock,
                      keyboardType: TextInputType.number,
                      obligatorio: true,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(3),
                      ],
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'El CVV es obligatorio';
                        }
                        if (value.length != 3) {
                          return 'El CVV debe tener 3 dígitos';
                        }
                        return null;
                      },
                      obscureText: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetodoPagoCard(String key, Map<String, dynamic> metodo) {
    // Si es tarjeta, usamos el widget especial
    if (key == 'tarjeta') {
      return _buildTarjetaCard();
    }

    bool isSelected = metodoPagoSeleccionado == key;
    const Color verdeLima = Color(0xFFAFC000);

    return GestureDetector(
      onTap: () {
        setState(() {
          metodoPagoSeleccionado = key;
        });
      },
      child: Container(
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
          border: isSelected ? Border.all(color: verdeLima, width: 2) : null,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Contenedor para SOLO la imagen del logo
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: Center(
                  child: Image.asset(
                    metodo['imagen'],
                    width: 50,
                    height: 50,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      // Si la imagen no carga, mostrar un placeholder
                      return Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Center(
                          child: Text(
                            'Logo',
                            style: TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(width: 16),

              // Información del método de pago
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      metodo['nombre'],
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: isSelected ? verdeLima : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      metodo['descripcion'],
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              // Radio button
              Radio<String>(
                value: key,
                groupValue: metodoPagoSeleccionado,
                onChanged: (value) {
                  setState(() {
                    metodoPagoSeleccionado = value;
                  });
                },
                activeColor: verdeLima,
              ),
            ],
          ),
        ),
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
            _buildEncabezado(),
            Expanded(child: _buildContenidoPrincipal()),
            _buildBotonContinuar(),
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
              'Método de Pago',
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
          _buildListaMetodosPago(),
        ],
      ),
    );
  }

  Widget _buildListaMetodosPago() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(10),
      padding: const EdgeInsets.all(16),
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
          const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: Text(
              'Selecciona cómo quieres pagar',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF333333),
              ),
            ),
          ),

          // Mostrar todos los métodos de pago
          ...metodosPago.entries.map(
                (entry) => _buildMetodoPagoCard(entry.key, entry.value),
          ).toList(),

          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFAFC000).withOpacity(0.3)),
            ),
            child: const Row(
              children: [
                Icon(Icons.security, color: Color(0xFFAFC000), size: 16),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Tus datos de pago están protegidos con encriptación de última generación.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBotonContinuar() {
    const Color verdeLima = Color(0xFFAFC000);
    const Color morado = Color(0xFFC33A94);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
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
      child: Column(
        children: [
          // Resumen del total
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total a pagar:',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              Text(
                '\$${widget.total.toStringAsFixed(2)} MXN',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFC33A94),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Botón continuar
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _continuarAConfirmacion,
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
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
                  : const Text(
                'Continuar a confirmación',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    // Limpiar los controladores
    _numeroTarjetaController.dispose();
    _nombreTitularController.dispose();
    _fechaExpiracionController.dispose();
    _cvvController.dispose();
    super.dispose();
  }
}

// Formateador para el número de tarjeta (0000 0000 0000 0000)
class _TarjetaNumberInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    var text = newValue.text.replaceAll(' ', '');
    if (text.length > 16) {
      text = text.substring(0, 16);
    }
    var formatted = '';
    for (int i = 0; i < text.length; i++) {
      if (i > 0 && i % 4 == 0) {
        formatted += ' ';
      }
      formatted += text[i];
    }
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

// Formateador para la fecha de expiración (MM/AA)
class _FechaExpiracionInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    var text = newValue.text.replaceAll('/', '');
    if (text.length > 4) {
      text = text.substring(0, 4);
    }
    var formatted = '';
    for (int i = 0; i < text.length; i++) {
      if (i == 2) {
        formatted += '/';
      }
      formatted += text[i];
    }
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}