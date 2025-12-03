import 'package:flutter/material.dart';
import 'package:cherry_toast/cherry_toast.dart';
import 'package:floreriaexpressapp/servicios/api_service.dart';
import 'package:floreriaexpressapp/pantallas/confirmacion_pedido_pantalla.dart';

class MensajeTarjetaPantalla extends StatefulWidget {
  final int idCliente;
  final double total;
  final int idDireccion;
  final String metodoPago;
  final Map<String, dynamic>? datosTarjeta;

  const MensajeTarjetaPantalla({
    super.key,
    required this.idCliente,
    required this.total,
    required this.idDireccion,
    required this.metodoPago,
    this.datosTarjeta,
  });

  @override
  State<MensajeTarjetaPantalla> createState() => _MensajeTarjetaPantallaState();
}

class _MensajeTarjetaPantallaState extends State<MensajeTarjetaPantalla> {
  final Color verdeLima = const Color(0xFFAFC000);
  final Color morado = const Color(0xFFC33A94);
  final Color grisOscuro = const Color(0xFF333333);
  final Color grisMedio = const Color(0xFF666666);

  bool _isLoading = false;
  List<Map<String, dynamic>> _productosEspeciales = [];
  Map<int, TextEditingController> _controladoresMensajes = {};
  Map<int, FocusNode> _focusNodes = {};
  TextEditingController? _controllerConFoco;

  // Lista de sugerencias de mensajes interactivas
  final List<Map<String, dynamic>> _sugerenciasMensajes = [
    {
      'categoria': 'Amor Romántico',
      'mensaje': 'Cada flor representa un latido de mi corazón por ti. Te amo infinitamente.',
      'emoji': '💝',
      'color': Color(0xFFFF6B6B)
    },
    {
      'categoria': 'Amor Dulce',
      'mensaje': 'Eres la razón por la que mi corazón sonríe cada día. Te amo.',
      'emoji': '🥰',
      'color': Color(0xFFFF9E6B)
    },
    {
      'categoria': 'Nuevo Amor',
      'mensaje': 'Contigo cada momento es especial. Gracias por llegar a mi vida.',
      'emoji': '🌷',
      'color': Color(0xFFFFD166)
    },
    {
      'categoria': 'Cumpleaños Feliz',
      'mensaje': 'Que este nuevo año de vida esté lleno de bendiciones y alegrías. ¡Felicidades!',
      'emoji': '🎂',
      'color': Color(0xFF06D6A0)
    },
    {
      'categoria': 'Cumpleaños Especial',
      'mensaje': 'Que todos tus sueños se hagan realidad. ¡Feliz cumpleaños!',
      'emoji': '🌟',
      'color': Color(0xFF118AB2)
    },
    {
      'categoria': 'Agradecimiento',
      'mensaje': 'Gracias por siempre estar ahí. Tu apoyo significa todo para mí.',
      'emoji': '🙏',
      'color': Color(0xFF073B4C)
    },
    {
      'categoria': 'Apoyo',
      'mensaje': 'Estoy aquí para ti, siempre. Eres más fuerte de lo que crees.',
      'emoji': '🤗',
      'color': Color(0xFF7209B7)
    },
    {
      'categoria': 'Felicitaciones',
      'mensaje': '¡Felicidades por tu logro! Mereces todo el éxito del mundo.',
      'emoji': '🎉',
      'color': Color(0xFFF15BB5)
    },
    {
      'categoria': 'Aniversario',
      'mensaje': 'Cada año a tu lado es un regalo. Feliz aniversario.',
      'emoji': '🌼',
      'color': Color(0xFF9B5DE5)
    },
    {
      'categoria': 'Sanación',
      'mensaje': 'Que estas flores te traigan paz y tranquilidad. Pronta recuperación.',
      'emoji': '💐',
      'color': Color(0xFF00BBF9)
    },
  ];

  @override
  void initState() {
    super.initState();
    _cargarProductosEspeciales();
  }

  @override
  void dispose() {
    for (var controller in _controladoresMensajes.values) {
      controller.dispose();
    }
    for (var focusNode in _focusNodes.values) {
      focusNode.dispose();
    }
    super.dispose();
  }

  Future<void> _cargarProductosEspeciales() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final resultado = await ApiService.obtenerProductosEspecialesCarrito(
        idCliente: widget.idCliente,
      );

      if (!mounted) return;

      if (resultado['success'] == true) {
        setState(() {
          _productosEspeciales = List<Map<String, dynamic>>.from(resultado['productos_especiales'] ?? []);

          for (var producto in _productosEspeciales) {
            final id = producto['id_articulo'];
            _controladoresMensajes[id] = TextEditingController();
            _focusNodes[id] = FocusNode();

            // Agregar listener para detectar cuándo un campo recibe foco
            _focusNodes[id]!.addListener(() {
              if (_focusNodes[id]!.hasFocus) {
                setState(() {
                  _controllerConFoco = _controladoresMensajes[id];
                });
              }
            });
          }
        });

        print('📦 Productos especiales cargados: ${_productosEspeciales.length}');
      } else {
        _mostrarError("Error al cargar productos especiales");
      }
    } catch (e) {
      _mostrarError("Error de conexión: $e");
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _continuarAConfirmacion() {
    bool todosTienenMensaje = true;
    for (var producto in _productosEspeciales) {
      final mensaje = _controladoresMensajes[producto['id_articulo']]?.text ?? '';
      if (mensaje.trim().isEmpty) {
        todosTienenMensaje = false;
        break;
      }
    }

    if (!todosTienenMensaje && _productosEspeciales.isNotEmpty) {
      _mostrarError("Por favor escribe un mensaje para cada producto especial");
      return;
    }

    final mensajeParaAPI = _convertirMensajesParaAPI();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ConfirmacionPedidoPantalla(
          idCliente: widget.idCliente,
          total: widget.total,
          idDireccion: widget.idDireccion,
          metodoPago: widget.metodoPago,
          datosTarjeta: widget.datosTarjeta,
          mensajeTarjeta: mensajeParaAPI,
        ),
      ),
    );
  }

  void _saltarMensaje() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ConfirmacionPedidoPantalla(
          idCliente: widget.idCliente,
          total: widget.total,
          idDireccion: widget.idDireccion,
          metodoPago: widget.metodoPago,
          datosTarjeta: widget.datosTarjeta,
          mensajeTarjeta: '',
        ),
      ),
    );
  }

  String _convertirMensajesParaAPI() {
    final mensajes = <String>[];
    for (var producto in _productosEspeciales) {
      final id = producto['id_articulo'];
      final mensaje = _controladoresMensajes[id]?.text ?? '';
      if (mensaje.trim().isNotEmpty) {
        mensajes.add('${producto['nombre_articulo']}: $mensaje');
      }
    }
    return mensajes.join(' | ');
  }

  void _aplicarSugerenciaMensaje(String mensaje) {
    if (_controllerConFoco != null) {
      // Reemplazar el texto en el campo con foco
      _controllerConFoco!.text = mensaje;
      _mostrarExito("Mensaje aplicado correctamente");
    } else {
      // Si no hay campo con foco, usar el primer campo disponible
      for (var producto in _productosEspeciales) {
        final id = producto['id_articulo'];
        final controller = _controladoresMensajes[id]!;
        controller.text = mensaje;
        _mostrarExito("Mensaje aplicado correctamente");
        break;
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

  void _mostrarExito(String mensaje) {
    CherryToast.success(
      title: const Text("Éxito"),
      description: Text(mensaje),
      autoDismiss: true,
    ).show(context);
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required FocusNode focusNode,
    required String label,
    int maxLines = 3,
    bool obligatorio = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        focusNode: focusNode,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: '$label${obligatorio ? ' *' : ''}',
          labelStyle: TextStyle(
            color: grisOscuro,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
          prefixIcon: Container(
            margin: const EdgeInsets.only(right: 8),
            child: Icon(Icons.edit, color: verdeLima, size: 20),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300, width: 1.5),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: verdeLima, width: 2.0),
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
        style: TextStyle(
          color: grisOscuro,
          fontSize: 14,
        ),
      ),
    );
  }

  Widget _buildProductoItem(Map<String, dynamic> producto, int index) {
    final id = producto['id_articulo'];
    final controller = _controladoresMensajes[id]!;
    final focusNode = _focusNodes[id]!;
    final imagenUrl = ApiService.formatearUrlImagen(producto['imagen_principal'] ?? producto['imagen']);

    final screenWidth = MediaQuery.of(context).size.width;
    final imageSize = screenWidth < 360 ? 70.0 : 85.0;
    final fontSizeNombre = screenWidth < 360 ? 15.0 : 17.0;
    final fontSizeCantidad = screenWidth < 360 ? 13.0 : 14.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: EdgeInsets.all(screenWidth < 360 ? 16 : 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: Colors.grey.shade100,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header del producto con número
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: verdeLima,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '${index + 1}',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Producto ${index + 1}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: grisMedio,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 16),

          Row(
            children: [
              // Imagen del producto - Mejorada
              Container(
                width: imageSize,
                height: imageSize,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.grey[50],
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    imagenUrl,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(verdeLima),
                          ),
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.photo, color: Colors.grey.shade400, size: imageSize * 0.4),
                      );
                    },
                  ),
                ),
              ),
              SizedBox(width: screenWidth < 360 ? 16 : 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      producto['nombre_articulo'] ?? 'Producto',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: fontSizeNombre,
                        color: grisOscuro,
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 8),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: verdeLima.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: verdeLima.withOpacity(0.2)),
                      ),
                      child: Text(
                        'Cantidad: ${producto['cantidad'] ?? 1}',
                        style: TextStyle(
                          color: verdeLima,
                          fontSize: fontSizeCantidad,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 20),

          // Campo de mensaje individual
          _buildTextField(
            controller: controller,
            focusNode: focusNode,
            label: 'Mensaje personalizado para la tarjeta',
            obligatorio: true,
            maxLines: 3,
          ),

          // Contador de caracteres
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Campo obligatorio',
                style: TextStyle(
                  fontSize: screenWidth < 360 ? 10 : 11,
                  color: grisMedio,
                  fontStyle: FontStyle.italic,
                ),
              ),
              Text(
                '${controller.text.length}/200 caracteres',
                style: TextStyle(
                  fontSize: screenWidth < 360 ? 10 : 11,
                  color: controller.text.length > 200 ? Colors.red : grisMedio,
                  fontWeight: controller.text.length > 200 ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSugerenciaMensaje(Map<String, dynamic> sugerencia, int index) {
    final screenWidth = MediaQuery.of(context).size.width;
    final cardWidth = screenWidth < 360 ? 170.0 : screenWidth < 400 ? 190.0 : 210.0;
    final fontSizeCategoria = screenWidth < 360 ? 13.0 : 14.0;
    final fontSizeMensaje = screenWidth < 360 ? 11.0 : 12.0;

    return GestureDetector(
      onTap: () => _aplicarSugerenciaMensaje(sugerencia['mensaje']),
      child: Container(
        width: cardWidth,
        margin: EdgeInsets.only(
            right: screenWidth < 360 ? 10 : 14,
            bottom: 8
        ),
        padding: EdgeInsets.all(screenWidth < 360 ? 14 : 18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              sugerencia['color'].withOpacity(0.95),
              sugerencia['color'].withOpacity(0.8),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: sugerencia['color'].withOpacity(0.3),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    sugerencia['emoji'],
                    style: TextStyle(fontSize: screenWidth < 360 ? 16 : 18),
                  ),
                ),
                SizedBox(width: screenWidth < 360 ? 8 : 10),
                Expanded(
                  child: Text(
                    sugerencia['categoria'],
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: fontSizeCategoria,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            SizedBox(height: screenWidth < 360 ? 8 : 10),
            Text(
              sugerencia['mensaje'],
              style: TextStyle(
                color: Colors.white,
                fontSize: fontSizeMensaje,
                height: 1.4,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: screenWidth < 360 ? 8 : 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.touch_app, color: Colors.white, size: 12),
                  SizedBox(width: 4),
                  Text(
                    'TOCA PARA USAR',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: screenWidth < 360 ? 8 : 9,
                      fontWeight: FontWeight.bold,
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

  Widget _buildEncabezado() {
    final screenWidth = MediaQuery.of(context).size.width;

    return Container(
      margin: EdgeInsets.all(screenWidth < 360 ? 12 : 16),
      padding: EdgeInsets.symmetric(
          horizontal: screenWidth < 360 ? 16 : 20,
          vertical: screenWidth < 360 ? 14 : 18
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [verdeLima, Color(0xFFB8D200)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: verdeLima.withOpacity(0.4),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              onPressed: () => Navigator.pop(context),
              icon: Icon(
                Icons.arrow_back_rounded,
                color: Colors.white,
                size: screenWidth < 360 ? 20 : 24,
              ),
              padding: EdgeInsets.all(8),
            ),
          ),
          SizedBox(width: screenWidth < 360 ? 12 : 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mensajes para Tarjetas',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: screenWidth < 360 ? 18 : 22,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Personaliza tu pedido con mensajes especiales',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: screenWidth < 360 ? 12 : 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContenidoPrincipal() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildListaContenido(),
        ],
      ),
    );
  }

  Widget _buildListaContenido() {
    final screenWidth = MediaQuery.of(context).size.width;

    return Container(
      width: double.infinity,
      margin: EdgeInsets.symmetric(
        horizontal: screenWidth < 360 ? 12 : 16,
        vertical: 8,
      ),
      padding: EdgeInsets.all(screenWidth < 360 ? 16 : 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_isLoading) ...[
            Center(
              child: Column(
                children: [
                  SizedBox(height: 40),
                  CircularProgressIndicator(color: verdeLima),
                  SizedBox(height: 16),
                  Text(
                    'Cargando productos especiales...',
                    style: TextStyle(
                      color: grisMedio,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ] else if (_productosEspeciales.isNotEmpty) ...[
            // Lista de productos con sus campos de mensaje
            ..._productosEspeciales.asMap().entries.map(
                  (entry) => _buildProductoItem(entry.value, entry.key),
            ).toList(),

            // SECCIÓN DE SUGERENCIAS INTERACTIVAS
            SizedBox(height: screenWidth < 360 ? 20 : 28),
            Container(
              padding: EdgeInsets.all(screenWidth < 360 ? 16 : 20),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: verdeLima.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.auto_awesome_rounded,
                          color: verdeLima,
                          size: screenWidth < 360 ? 20 : 22,
                        ),
                      ),
                      SizedBox(width: screenWidth < 360 ? 8 : 12),
                      Expanded(
                        child: Text(
                          'Inspírate con estos mensajes',
                          style: TextStyle(
                            fontSize: screenWidth < 360 ? 16 : 18,
                            fontWeight: FontWeight.w700,
                            color: grisOscuro,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: screenWidth < 360 ? 8 : 12),
                  Text(
                    '💫 Selecciona un mensaje para aplicarlo automáticamente en el campo activo',
                    style: TextStyle(
                      color: grisMedio,
                      fontSize: screenWidth < 360 ? 12 : 13,
                      height: 1.4,
                    ),
                  ),
                  SizedBox(height: screenWidth < 360 ? 16 : 20),

                  SizedBox(
                    height: screenWidth < 360 ? 190 : 210,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: _sugerenciasMensajes.length,
                      itemBuilder: (context, index) {
                        return _buildSugerenciaMensaje(_sugerenciasMensajes[index], index);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ] else if (!_isLoading) ...[
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(screenWidth < 360 ? 32 : 48),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: verdeLima.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_circle_outline_rounded,
                      color: verdeLima,
                      size: 40,
                    ),
                  ),
                  SizedBox(height: screenWidth < 360 ? 16 : 20),
                  Text(
                    'No hay productos que requieran mensaje especial',
                    style: TextStyle(
                      fontSize: screenWidth < 360 ? 15 : 17,
                      color: grisOscuro,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: screenWidth < 360 ? 8 : 12),
                  Text(
                    'Puedes continuar directamente con la confirmación de tu pedido',
                    style: TextStyle(
                      fontSize: screenWidth < 360 ? 13 : 14,
                      color: grisMedio,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBotonContinuar() {
    final screenWidth = MediaQuery.of(context).size.width;

    return Container(
      width: double.infinity,
      margin: EdgeInsets.all(screenWidth < 360 ? 12 : 16),
      padding: EdgeInsets.all(screenWidth < 360 ? 16 : 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: Colors.grey.shade100,
          width: 1,
        ),
      ),
      child: Column(
        children: [
          // Resumen del total
          Container(
            padding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total del pedido:',
                  style: TextStyle(
                    fontSize: screenWidth < 360 ? 15 : 16,
                    fontWeight: FontWeight.w600,
                    color: grisOscuro,
                  ),
                ),
                Text(
                  '\$${widget.total.toStringAsFixed(2)} MXN',
                  style: TextStyle(
                    fontSize: screenWidth < 360 ? 17 : 20,
                    fontWeight: FontWeight.w700,
                    color: morado,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: screenWidth < 360 ? 16 : 20),

          // Botón continuar principal
          SizedBox(
            width: double.infinity,
            height: screenWidth < 360 ? 52 : 56,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _continuarAConfirmacion,
              style: ElevatedButton.styleFrom(
                backgroundColor: verdeLima,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 2,
                shadowColor: verdeLima.withOpacity(0.3),
              ),
              child: _isLoading
                  ? SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
                  : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: screenWidth < 360 ? 18 : 20,
                  ),
                  SizedBox(width: 8),
                  Text(
                    _productosEspeciales.isEmpty
                        ? 'Continuar al Pago'
                        : 'Continuar con Mensajes',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: screenWidth < 360 ? 15 : 16,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Botón secundario (solo si hay productos)
          if (_productosEspeciales.isNotEmpty) ...[
            SizedBox(height: screenWidth < 360 ? 12 : 14),
            SizedBox(
              width: double.infinity,
              height: screenWidth < 360 ? 48 : 52,
              child: OutlinedButton(
                onPressed: _isLoading ? null : _saltarMensaje,
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  side: BorderSide(color: verdeLima, width: 2),
                ),
                child: Text(
                  'Continuar sin Mensajes',
                  style: TextStyle(
                    color: verdeLima,
                    fontSize: screenWidth < 360 ? 14 : 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ],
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
            _buildEncabezado(),
            Expanded(child: _buildContenidoPrincipal()),
            _buildBotonContinuar(),
          ],
        ),
      ),
    );
  }
}