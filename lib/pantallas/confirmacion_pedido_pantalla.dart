import 'package:flutter/material.dart';
import 'package:cherry_toast/cherry_toast.dart';
import 'package:floreriaexpressapp/servicios/api_service.dart';
import 'pedido_exitoso_pantalla.dart';

class ConfirmacionPedidoPantalla extends StatefulWidget {
  final int idCliente;
  final double total;
  final int idDireccion;
  final String metodoPago;
  final Map<String, dynamic>? datosTarjeta;
  final String mensajeTarjeta;

  const ConfirmacionPedidoPantalla({
    super.key,
    required this.idCliente,
    required this.total,
    required this.idDireccion,
    required this.metodoPago,
    this.datosTarjeta,
    required this.mensajeTarjeta,
  });

  @override
  State<ConfirmacionPedidoPantalla> createState() => _ConfirmacionPedidoPantallaState();
}

class _ConfirmacionPedidoPantallaState extends State<ConfirmacionPedidoPantalla> {
  final Color verdeLima = const Color(0xFFAFC000);
  final Color morado = const Color(0xFFC33A94);

  bool _isLoading = false;
  bool _isLoadingCarrito = true;
  List<Map<String, dynamic>> _productosCarrito = [];
  Map<String, dynamic> _direccionSeleccionada = {};
  double _subtotal = 0.0;
  double _envio = 50.0;
  Map<String, dynamic> _datosUsuario = {};
  bool _isLoadingUsuario = false;
  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  void _cargarDatos() async {
    await _cargarCarrito();
    await _cargarDireccion();
    await _cargarDatosUsuario(); // NUEVO: Cargar datos del usuario
    setState(() {
      _isLoadingCarrito = false;
    });
  }
  // En ConfirmacionPedidoPantalla, modifica el método _cargarDatosUsuario
  Future<void> _cargarDatosUsuario() async {
    try {
      setState(() {
        _isLoadingUsuario = true;
      });

      // Usar el nuevo método específico
      final resultado = await ApiService.obtenerDatosCliente(widget.idCliente);

      if (resultado['success'] == true && resultado['cliente'] != null) {
        setState(() {
          _datosUsuario = resultado['cliente'];
        });
        print('✅ Datos del usuario cargados: ${_datosUsuario['nombre']} - ${_datosUsuario['foto_perfil']}');
      } else {
        print('❌ No se pudieron cargar los datos del usuario: ${resultado['message']}');
        // Usar datos por defecto si hay error
        _datosUsuario = {
          'nombre': 'Usuario',
          'foto_perfil': 'assets/images/usuario.jpg'
        };
      }
    } catch (e) {
      print('❌ Error cargando datos del usuario: $e');
      // Datos por defecto en caso de error
      _datosUsuario = {
        'nombre': 'Usuario',
        'foto_perfil': 'assets/images/usuario.jpg'
      };
    } finally {
      setState(() {
        _isLoadingUsuario = false;
      });
    }
  }

  // MÉTODO MEJORADO: Obtener nombre completo del usuario (nombre + apellido)
  String _obtenerNombreUsuario() {
    // Primero intenta obtener de los datos del usuario
    if (_datosUsuario.isNotEmpty) {
      final nombre = _datosUsuario['nombre'] ?? '';
      final apellidos = _datosUsuario['apellidos'] ?? '';

      // Si tenemos tanto nombre como apellidos, combinarlos
      if (nombre.isNotEmpty && apellidos.isNotEmpty) {
        return '$nombre $apellidos'.trim();
      }

      // Si solo tenemos nombre
      if (nombre.isNotEmpty) {
        return nombre;
      }

      // Si tenemos nombre_completo
      final nombreCompleto = _datosUsuario['nombre_completo'] ?? '';
      if (nombreCompleto.isNotEmpty) {
        return nombreCompleto;
      }

      // Si tenemos usuario
      final usuario = _datosUsuario['usuario'] ?? '';
      if (usuario.isNotEmpty) {
        return usuario;
      }
    }

    // Si no hay datos del usuario, intenta obtener de la dirección
    if (_direccionSeleccionada.isNotEmpty) {
      final nombre = _direccionSeleccionada['nombre_receptor'] ?? '';
      final apellidos = _direccionSeleccionada['apellidos_receptor'] ?? '';
      final nombreCompleto = '$nombre $apellidos'.trim();
      if (nombreCompleto.isNotEmpty) return nombreCompleto;
    }

    return 'Usuario';
  }

  // MÉTODO MEJORADO: Obtener foto de perfil
  String _obtenerFotoPerfil() {
    if (_datosUsuario.isNotEmpty) {
      final foto = _datosUsuario['foto_perfil'] ??
          _datosUsuario['imagen_perfil'] ??
          'assets/images/usuario.jpg';

      // Si la foto es una URL, devolverla tal cual
      if (foto.toString().startsWith('http')) {
        return foto.toString();
      }

      // Si es un path local, asegurarse de que sea válido
      if (foto.toString().isNotEmpty && foto != 'null') {
        return foto.toString();
      }
    }

    return 'assets/images/usuario.jpg';
  }

  Future<void> _cargarCarrito() async {
    try {
      final carrito = await ApiService.obtenerCarrito(widget.idCliente);
      setState(() {
        _productosCarrito = carrito;
        _calcularSubtotal();
      });
    } catch (e) {
      _mostrarError("Error al cargar el carrito: $e");
    }
  }

  void _calcularSubtotal() {
    double total = 0;
    for (var producto in _productosCarrito) {
      final precio = _parseDouble(producto['precio']);
      final cantidad = _parseInt(producto['cantidad']);
      total += precio * cantidad;
    }
    setState(() {
      _subtotal = total;
    });
  }

  double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  int _parseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is String) {
      try {
        String cleaned = value.replaceAll(RegExp(r'[^0-9]'), '');
        return int.parse(cleaned);
      } catch (e) {
        print('❌ Error parseando int: $value');
        return 0;
      }
    }
    if (value is double) return value.toInt();
    return 0;
  }

  Future<void> _cargarDireccion() async {
    try {
      final direcciones = await ApiService.obtenerDireccionesCliente(widget.idCliente);
      print('📍 Direcciones disponibles: $direcciones');

      final direccion = direcciones.firstWhere(
            (dir) => _parseInt(dir['id_direccion']) == widget.idDireccion,
        orElse: () => {},
      );

      if (direccion.isNotEmpty) {
        print('✅ Dirección encontrada: $direccion');
        setState(() {
          _direccionSeleccionada = direccion;
        });
      } else {
        print("❌ No se encontró la dirección con ID: ${widget.idDireccion}");
        print("📋 Direcciones disponibles: ${direcciones.map((d) => 'ID: ${d['id_direccion']} - ${d['nombre_receptor']}').toList()}");
      }
    } catch (e) {
      print("❌ Error al cargar dirección: $e");
    }
  }

  String _obtenerNombreCompleto() {
    final nombre = _direccionSeleccionada['nombre_receptor'] ?? '';
    final apellidos = _direccionSeleccionada['apellidos_receptor'] ?? '';
    return '$nombre $apellidos'.trim();
  }

  String _obtenerTelefono() {
    return _direccionSeleccionada['telefono_receptor'] ?? 'No especificado';
  }

  String _obtenerCiudad() {
    return _direccionSeleccionada['municipio'] ?? _direccionSeleccionada['ciudad'] ?? '';
  }

  String _obtenerTextoMetodoPago() {
    switch (widget.metodoPago) {
      case 'tarjeta':
        return 'Tarjeta de crédito/débito';
      case 'oxxo':
        return 'OXXO';
      case 'mercadopago':
        return 'Mercado Pago';
      case 'paypal':
        return 'PayPal';
      default:
        return 'Método de pago';
    }
  }


  void _confirmarPedido() async {
    // Validar que los IDs sean correctos antes de proceder
    if (widget.idCliente <= 0 || widget.idDireccion <= 0) {
      _mostrarError("Error: Datos del cliente o dirección inválidos");
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      print('🔄 Confirmando pedido...');
      print('   Cliente: ${widget.idCliente}');
      print('   Dirección: ${widget.idDireccion}');
      print('   Total: ${widget.total}');
      print('   Método: ${widget.metodoPago}');

      final resultado = await ApiService.crearPedido(
        idCliente: widget.idCliente,
        idDireccion: widget.idDireccion,
        total: widget.total,
        metodoPago: widget.metodoPago,
        mensajeTarjeta: widget.mensajeTarjeta,
      );

      if (!mounted) return;

      print('📡 Respuesta completa del servidor: $resultado');

      if (resultado['success'] == true) {
        final idPedido = _parseInt(resultado['id_pedido']);

        if (idPedido <= 0) {
          _mostrarError("Error: No se pudo obtener el ID del pedido");
          return;
        }

        final referencia = resultado['referencia_transaccion']?.toString() ?? '';

        print('✅ Pedido creado exitosamente:');
        print('   ID Pedido: $idPedido');
        print('   Referencia: $referencia');

        // Limpiar carrito
        await ApiService.limpiarCarrito(widget.idCliente);

        // ✅ CORRECCIÓN: Pasar los datos REALES del usuario con nombre completo
        final nombreUsuario = _obtenerNombreUsuario(); // Esto ahora incluye nombre + apellido
        final fotoPerfil = _obtenerFotoPerfil();

        print('👤 Datos del usuario para siguiente pantalla:');
        print('   Nombre completo: $nombreUsuario');
        print('   Foto: $fotoPerfil');
        print('   Datos completos: $_datosUsuario'); // Para debug

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => PedidoExitosoPantalla(
              idPedido: idPedido,
              referenciaTransaccion: referencia,
              total: widget.total,
              metodoPago: widget.metodoPago,
              idCliente: widget.idCliente,
              nombreUsuario: nombreUsuario, // ✅ NOMBRE COMPLETO (nombre + apellido)
              fotoPerfil: fotoPerfil,       // ✅ FOTO REAL
            ),
          ),
        );
      } else {
        final mensajeError = resultado['message'] ?? "Error al confirmar el pedido";
        print('❌ Error del servidor: $mensajeError');
        _mostrarError(mensajeError);
      }
    } catch (e) {
      print('❌ Error confirmando pedido: $e');
      _mostrarError("Error de conexión: $e");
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

  Widget _buildMapa() {
    return Container(
      height: 150,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        color: Colors.grey[200],
      ),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(15),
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
                          size: 50,
                          color: Color(0xFFAFC000),
                        ),
                        SizedBox(height: 16),
                        Text(
                          'Mapa de ubicación',
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const Center(
            child: Icon(
              Icons.location_pin,
              color: Color(0xFFC33A94),
              size: 60,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductoItem(Map<String, dynamic> producto) {
    final precio = _parseDouble(producto['precio']);
    final cantidad = _parseInt(producto['cantidad']);
    final nombre = producto['nombre_articulo'] ?? 'Producto';
    final imagen = ApiService.formatearUrlImagen(producto['imagen']);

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
        child: Row(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: Colors.grey[100],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  imagen,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.photo,
                        color: Colors.grey,
                      ),
                    );
                  },
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Container(
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFAFC000)),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(width: 16),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nombre,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Color(0xFF333333),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        '\$$precio MXN',
                        style: const TextStyle(
                          color: Color(0xFFC33A94),
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'x $cantidad',
                        style: const TextStyle(
                          color: Color(0xFF666666),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            Text(
              '\$${(precio * cantidad).toStringAsFixed(2)} MXN',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: Color(0xFF333333),
              ),
            ),
          ],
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
            // ENCABEZADO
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
                      'Confirmar Pedido',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // CONTENIDO PRINCIPAL
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(10),
                child: Column(
                  children: [
                    if (_isLoadingCarrito)
                      Container(
                        padding: const EdgeInsets.all(40),
                        child: const CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFAFC000)),
                        ),
                      )
                    else ...[
                      // RESUMEN DEL PEDIDO
                      _buildSeccion(
                        titulo: 'Resumen del pedido',
                        child: _productosCarrito.isEmpty
                            ? const Center(
                          child: Text(
                            'No hay productos en el carrito',
                            style: TextStyle(color: Colors.grey),
                          ),
                        )
                            : Column(
                          children: _productosCarrito
                              .map((producto) => _buildProductoItem(producto))
                              .toList(),
                        ),
                      ),

                      // DETALLES DEL PAGO - MEJORADO
                      _buildSeccion(
                        titulo: 'Detalles del pago',
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: [
                              // Tabla de detalles de pago
                              Container(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                child: Column(
                                  children: [
                                    _buildFilaPago(
                                      'Subtotal',
                                      '\$${_subtotal.toStringAsFixed(2)} MXN',
                                      isTotal: false,
                                    ),
                                    _buildFilaPago(
                                      'Costo de envío',
                                      '\$${_envio.toStringAsFixed(2)} MXN',
                                      isTotal: false,
                                    ),
                                    const Divider(height: 20, thickness: 1),
                                    _buildFilaPago(
                                      'Total a pagar',
                                      '\$${widget.total.toStringAsFixed(2)} MXN',
                                      isTotal: true,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // INFORMACIÓN DE ENTREGA
                      _buildSeccion(
                        titulo: 'Información de entrega',
                        child: Column(
                          children: [
                            _buildMapa(),
                            const SizedBox(height: 16),

                            if (_direccionSeleccionada.isNotEmpty)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(15),
                                  border: Border.all(color: Colors.grey[300]!),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildInfoDireccion(
                                      Icons.person,
                                      _obtenerNombreCompleto(),
                                    ),
                                    const SizedBox(height: 12),
                                    _buildInfoDireccion(
                                      Icons.phone,
                                      _obtenerTelefono(),
                                    ),
                                    const SizedBox(height: 12),
                                    _buildInfoDireccion(
                                      Icons.location_on,
                                      '${_direccionSeleccionada['calle'] ?? ''}, ${_direccionSeleccionada['colonia'] ?? ''}',
                                    ),
                                    const SizedBox(height: 8),
                                    Padding(
                                      padding: const EdgeInsets.only(left: 28),
                                      child: Text(
                                        '${_obtenerCiudad()}, ${_direccionSeleccionada['estado'] ?? ''}',
                                        style: const TextStyle(
                                          color: Color(0xFF666666),
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Padding(
                                      padding: const EdgeInsets.only(left: 28),
                                      child: Text(
                                        'C.P. ${_direccionSeleccionada['codigo_postal'] ?? ''}',
                                        style: const TextStyle(
                                          color: Color(0xFF666666),
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                    if (_direccionSeleccionada['referencias'] != null && _direccionSeleccionada['referencias'].toString().isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(left: 28, top: 8),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Referencias:',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: Color(0xFF333333),
                                                fontSize: 14,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              _direccionSeleccionada['referencias'].toString(),
                                              style: const TextStyle(
                                                color: Color(0xFF666666),
                                                fontSize: 14,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              )
                            else
                              const Text(
                                'Información de dirección no disponible',
                                style: TextStyle(color: Colors.grey),
                              ),
                          ],
                        ),
                      ),

                      // MÉTODO DE PAGO
                      _buildSeccion(
                        titulo: 'Método de pago',
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(color: Colors.grey[300]!),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 60,
                                height: 60,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Colors.grey[300]!),
                                ),
                                child: _buildLogoMetodoPago(),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _obtenerTextoMetodoPago(),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF333333),
                                        fontSize: 16,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    if (widget.metodoPago == 'tarjeta' && widget.datosTarjeta != null)
                                      Text(
                                        '**** **** **** ${widget.datosTarjeta!['numero'].toString().substring(widget.datosTarjeta!['numero'].toString().length - 4)}',
                                        style: const TextStyle(
                                          color: Color(0xFF666666),
                                          fontSize: 14,
                                        ),
                                      )
                                    else
                                      const Text(
                                        'Pago seguro y protegido',
                                        style: TextStyle(
                                          color: Color(0xFF666666),
                                          fontSize: 12,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),
                    ],
                  ],
                ),
              ),
            ),

            // PIE DE PÁGINA
            Container(
              width: double.infinity,
              margin: const EdgeInsets.all(10),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total a pagar:',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF333333),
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
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _confirmarPedido,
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
                        'Confirmar y pagar',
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
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSeccion({required String titulo, required Widget child}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 10, bottom: 12),
          child: Text(
            titulo,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: child,
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  // NUEVO MÉTODO MEJORADO para filas de pago
  Widget _buildFilaPago(String concepto, String monto, {bool isTotal = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            concepto,
            style: TextStyle(
              fontSize: isTotal ? 16 : 14,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
              color: isTotal ? const Color(0xFF333333) : const Color(0xFF666666),
            ),
          ),
          Text(
            monto,
            style: TextStyle(
              fontSize: isTotal ? 18 : 14,
              fontWeight: FontWeight.bold,
              color: isTotal ? const Color(0xFFC33A94) : const Color(0xFF333333),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoDireccion(IconData icon, String texto) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: const Color(0xFF717273)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            texto,
            style: const TextStyle(
              color: Color(0xFF333333),
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLogoMetodoPago() {
    String logoPath;
    switch (widget.metodoPago) {
      case 'tarjeta':
        logoPath = 'assets/images/tarjeta.jpg';
        break;
      case 'oxxo':
        logoPath = 'assets/images/Oxxo.png';
        break;
      case 'mercadopago':
        logoPath = 'assets/images/mercadopago.jpg';
        break;
      case 'paypal':
        logoPath = 'assets/images/paypal.png';
        break;
      default:
        logoPath = 'assets/images/tarjeta.jpg';
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.asset(
        logoPath,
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
    );
  }
}