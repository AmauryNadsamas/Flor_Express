import 'package:flutter/material.dart';
import 'package:floreriaexpressapp/servicios/api_service.dart';
import 'package:cherry_toast/cherry_toast.dart';
import 'package:floreriaexpressapp/servicios/carrito_service.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:floreriaexpressapp/pantallas/flujo_pago.dart';
import 'package:floreriaexpressapp/pantallas/favoritos_pantalla.dart';
import 'package:floreriaexpressapp/pantallas/mis_direcciones_pantalla.dart';
import 'package:floreriaexpressapp/pantallas/mis_pedidos_pantalla.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'inicio_pantalla_clientes.dart';
import 'menu_inferior.dart';

class CarritoPantalla extends StatefulWidget {
  final int idCliente;

  const CarritoPantalla({super.key, required this.idCliente});

  @override
  State<CarritoPantalla> createState() => _CarritoPantallaState();
}

class _CarritoPantallaState extends State<CarritoPantalla> {
  final Color verdeLima = const Color(0xFFAFC000);
  final Color verdeOscuro = const Color(0xFFAFC000);
  final Color morado = const Color(0xFFC33A94);
  bool _mostrarDetalles = false;
  List<Map<String, dynamic>> productos = [];
  bool isLoading = true;

  // Datos del usuario
  String _nombreUsuario = 'Usuario';
  String _fotoPerfil = 'assets/images/usuario.jpg';

  // Servicio de carrito - se inicializará en didChangeDependencies
  late CarritoService _carritoService;

  @override
  void initState() {
    super.initState();
    print('🚀 CarritoPantalla inicializado para cliente: ${widget.idCliente}');
    _cargarDatosUsuario();
    _verificarYcargarCarrito();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Obtener el servicio del Provider
    _carritoService = Provider.of<CarritoService>(context, listen: false);

    // Escuchar cambios en el servicio de carrito
    _carritoService.addListener(_onCarritoCambiado);
    print('👂 Listener agregado en CarritoPantalla');
  }

  @override
  void dispose() {
    // Remover listener
    _carritoService.removeListener(_onCarritoCambiado);
    super.dispose();
  }

  // Método para cargar datos del usuario desde SharedPreferences
  Future<void> _cargarDatosUsuario() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _nombreUsuario = prefs.getString('userName') ?? 'Usuario';
        _fotoPerfil = prefs.getString('userPhoto') ?? 'assets/images/usuario.jpg';
      });
      print('👤 Datos usuario cargados en Carrito: $_nombreUsuario, $_fotoPerfil');
    } catch (e) {
      print('❌ Error cargando datos usuario: $e');
      // Datos por defecto
      setState(() {
        _nombreUsuario = 'Usuario';
        _fotoPerfil = 'assets/images/usuario.jpg';
      });
    }
  }

  // Método para manejar cambios en el carrito
  void _onCarritoCambiado() {
    print('🔄 CarritoPantalla: Recibió notificación de cambio');
    print('📊 Estado necesitaActualizacion: ${_carritoService.necesitaActualizacion}');

    if (_carritoService.necesitaActualizacion) {
      print('🔄 CarritoService solicita actualización - Cargando carrito...');
      if (mounted) {
        _cargarCarrito();
        _carritoService.marcarComoActualizado();
      }
    }
  }

  Future<void> _verificarYcargarCarrito() async {
    print('🔍 INICIANDO VERIFICACIÓN DEL CARRITO');
    print('👤 ID Cliente: ${widget.idCliente}');

    final verificacion = await ApiService.verificarCarrito(widget.idCliente);
    print('📋 Resultado verificación: $verificacion');

    await _cargarCarrito();
  }

  Future<void> _cargarCarrito() async {
    if (!mounted) return;

    setState(() => isLoading = true);
    try {
      print('🔄 Cargando carrito para cliente ID: ${widget.idCliente}');

      final data = await ApiService.obtenerCarrito(widget.idCliente);
      print('📦 Respuesta cruda del carrito: $data');

      if (!mounted) return;
      setState(() {
        productos = data.map((p) {
          final producto = {
            'id_articulo': p['id_articulo'] ?? 0,
            'seleccionado': p['seleccionado'] ?? true,
            'cantidad': p['cantidad'] is int ? p['cantidad'] : 1,
            'precio': (p['precio'] is num)
                ? (p['precio'] as num).toDouble()
                : double.tryParse(p['precio']?.toString() ?? '0') ?? 0.0,
            'nombre_articulo': p['nombre_articulo'] ?? 'Producto',
            'imagen': p['imagen'] ?? 'assets/images/florr1.png',
            'descripcion': p['descripcion'] ?? 'Descripción no disponible',
          };
          return producto;
        }).toList();
        isLoading = false;
      });

      print('✅ Carrito cargado exitosamente: ${productos.length} productos');

    } catch (e) {
      print('❌ Error cargando carrito: $e');
      if (!mounted) return;
      setState(() {
        productos = [];
        isLoading = false;
      });
      _mostrarError("No se pudo cargar el carrito");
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
      title: const Text("Éxito"),
      description: Text(mensaje),
      autoDismiss: true,
    ).show(context);
  }

  // 🔥 NUEVO: Widget para iconos circulares (igual que en InicioPantallaClientes)
  Widget _iconoCircular(IconData icono, {VoidCallback? onPressed}) {
    return Container(
      width: 40,
      height: 40,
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
        onPressed: onPressed,
        icon: Icon(icono, color: const Color(0xFFF2B9E2), size: 20),
        padding: EdgeInsets.zero,
      ),
    );
  }

  // 🔥 NUEVO: Método para toggle de selección con base de datos
  void _toggleSeleccionProducto(int index) async {
    final nuevoEstado = !(productos[index]['seleccionado'] ?? true);

    setState(() {
      productos[index]['seleccionado'] = nuevoEstado;
    });

    // Actualizar en la base de datos
    try {
      final resultado = await ApiService.actualizarSeleccionCarrito(
        idCliente: widget.idCliente,
        idArticulo: productos[index]['id_articulo'],
        seleccionado: nuevoEstado,
      );

      if (resultado['success'] != true) {
        // Revertir si falla
        setState(() {
          productos[index]['seleccionado'] = !nuevoEstado;
        });
        print('❌ Error actualizando selección: ${resultado['message']}');
      } else {
        // Notificar cambios en el carrito
        _carritoService.solicitarActualizacion();
      }
    } catch (e) {
      // Revertir si hay error
      setState(() {
        productos[index]['seleccionado'] = !nuevoEstado;
      });
      print('❌ Error de conexión: $e');
    }
  }

  void _abrirDetallesProducto(Map<String, dynamic> producto) async {
    // Mostrar loading mientras carga los datos actualizados
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(color: Color(0xFFAFC000)),
      ),
    );

    try {
      print('🔍 Solicitando detalles del producto ID: ${producto['id_articulo']}');

      // Obtener datos actualizados del producto Y verificar si es favorito
      final detalles = await ApiService.obtenerDetallesProducto(producto['id_articulo']);
      final favoritoResult = await ApiService.verificarFavorito(
        idCliente: widget.idCliente,
        idArticulo: producto['id_articulo'],
      );

      Navigator.pop(context); // Cerrar loading

      print('📦 Respuesta detalles: $detalles');
      print('❤️ Estado favorito: $favoritoResult');

      bool esFavorito = false;
      if (favoritoResult['success'] == true) {
        esFavorito = favoritoResult['es_favorito'] == true;
      }

      if (detalles['success'] == true && detalles['producto'] != null && mounted) {
        // Combinar los detalles del producto con el estado de favorito
        Map<String, dynamic> productoConFavorito = {
          ...detalles['producto'],
          'es_favorito': esFavorito,
        };

        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (context) => DetallesFlorPantalla(
            flor: productoConFavorito,
            idCliente: widget.idCliente,
            esFavorito: productoConFavorito['es_favorito'] ?? false,
            onFavoritoToggle: () async {
              try {
                final resultado = await ApiService.toggleFavorito(
                  idCliente: widget.idCliente,
                  idArticulo: producto['id_articulo'],
                );

                if (resultado['success'] == true && mounted) {
                  // Actualizar el estado local del favorito
                  setState(() {
                    productoConFavorito['es_favorito'] = !productoConFavorito['es_favorito'];
                  });
                  _mostrarExito(resultado['message'] ?? "Favorito actualizado");
                } else if (mounted) {
                  _mostrarError(resultado['message'] ?? "Error al actualizar favorito");
                }
              } catch (e) {
                if (mounted) _mostrarError("Error de conexión: $e");
              }
            },
            onAgregarCarrito: (cantidad) async {
              try {
                final resultado = await ApiService.actualizarCantidadCarrito(
                  idCliente: widget.idCliente,
                  idArticulo: producto['id_articulo'],
                  cantidad: cantidad,
                );

                if (resultado['success'] == true && mounted) {
                  _mostrarExito("Cantidad actualizada en el carrito");
                  _cargarCarrito(); // ACTUALIZAR EL CARRITO
                  // Notificar a otras instancias que el carrito cambió
                  _carritoService.solicitarActualizacion();
                } else if (mounted) {
                  _mostrarError(resultado['message'] ?? "Error al actualizar el carrito");
                }
              } catch (e) {
                if (mounted) _mostrarError("Error de conexión: $e");
              }
            },
          ),
        );
      } else {
        // Si falla la API, usar los datos del carrito
        print('⚠️ Usando datos del carrito como respaldo');
        if (mounted) {
          Navigator.pop(context); // Asegurarse de cerrar el loading
          _mostrarDetallesConDatosLocales(producto, esFavorito: esFavorito);
        }
      }
    } catch (e) {
      Navigator.pop(context); // Cerrar loading
      print('❌ Error al cargar detalles: $e');
      if (mounted) {
        _mostrarDetallesConDatosLocales(producto, esFavorito: false);
      }
    }
  }

  void _mostrarDetallesConDatosLocales(Map<String, dynamic> producto, {bool esFavorito = false}) {
    Map<String, dynamic> productoLocal = {
      'id_articulo': producto['id_articulo'],
      'nombre_articulo': producto['nombre_articulo'] ?? 'Producto',
      'descripcion': producto['descripcion'] ?? 'Descripción no disponible',
      'precio': producto['precio'] is double
          ? producto['precio']
          : (double.tryParse(producto['precio']?.toString() ?? '0') ?? 0.0),
      'precio_formateado': '\$${producto['precio']} MXN',
      'imagen': producto['imagen'] ?? 'assets/images/florr1.png',
      'es_favorito': esFavorito,
    };

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DetallesFlorPantalla(
        flor: productoLocal,
        idCliente: widget.idCliente,
        esFavorito: productoLocal['es_favorito'] ?? false,
        onFavoritoToggle: () async {
          try {
            final resultado = await ApiService.toggleFavorito(
              idCliente: widget.idCliente,
              idArticulo: producto['id_articulo'],
            );

            if (resultado['success'] == true && mounted) {
              // Actualizar el estado local del favorito
              setState(() {
                productoLocal['es_favorito'] = !productoLocal['es_favorito'];
              });
              _mostrarExito(resultado['message'] ?? "Favorito actualizado");
            } else if (mounted) {
              _mostrarError(resultado['message'] ?? "Error al actualizar favorito");
            }
          } catch (e) {
            if (mounted) _mostrarError("Error de conexión: $e");
          }
        },
        onAgregarCarrito: (cantidad) async {
          try {
            final resultado = await ApiService.actualizarCantidadCarrito(
              idCliente: widget.idCliente,
              idArticulo: producto['id_articulo'],
              cantidad: cantidad,
            );

            if (resultado['success'] == true && mounted) {
              _mostrarExito("Cantidad actualizada en el carrito");
              _cargarCarrito(); // ACTUALIZAR EL CARRITO
              // Notificar a otras instancias que el carrito cambió
              _carritoService.solicitarActualizacion();
            } else if (mounted) {
              _mostrarError(resultado['message'] ?? "Error al actualizar el carrito");
            }
          } catch (e) {
            if (mounted) _mostrarError("Error de conexión: $e");
          }
        },
      ),
    );
  }

  Future<void> _actualizarCantidad(int index, int nuevaCantidad) async {
    if (nuevaCantidad < 1) return;

    try {
      final resultado = await ApiService.actualizarCantidadCarrito(
        idCliente: widget.idCliente,
        idArticulo: productos[index]['id_articulo'],
        cantidad: nuevaCantidad,
      );

      if (resultado['success'] == true) {
        setState(() {
          productos[index]['cantidad'] = nuevaCantidad;
        });
        _mostrarExito("Cantidad modificada");
        // Notificar a otras instancias que el carrito cambió
        _carritoService.solicitarActualizacion();
      } else {
        _mostrarError(resultado['message'] ?? "Falló al actualizar");
      }
    } catch (e) {
      _mostrarError("Error de conexión");
    }
  }

  Future<void> _eliminarProducto(int index) async {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Eliminar'),
        content: Text('¿Eliminar "${productos[index]['nombre_articulo']}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar')
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                final resultado = await ApiService.eliminarDelCarrito(
                  idCliente: widget.idCliente,
                  idArticulo: productos[index]['id_articulo'],
                );

                if (resultado['success'] == true) {
                  setState(() => productos.removeAt(index));
                  _mostrarExito("Producto removido");
                  await _cargarCarrito(); // ACTUALIZAR EL CARRITO COMPLETO
                  // Notificar a otras instancias que el carrito cambió
                  _carritoService.solicitarActualizacion();
                } else {
                  _mostrarError(resultado['message'] ?? "No se pudo eliminar");
                }
              } catch (e) {
                _mostrarError("Error de conexión");
              }
            },
            child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  int get _cantidadSeleccionados => productos.where((p) => p['seleccionado'] == true).length;

  double get _total {
    double total = 0;
    for (var p in productos) {
      if (p['seleccionado'] == true) {
        final precio = p['precio'] is double ? p['precio'] :
        (double.tryParse(p['precio']?.toString() ?? '0') ?? 0.0);
        final cantidad = p['cantidad'] is int ? p['cantidad'] : 1;
        total += precio * cantidad;
      }
    }
    return total;
  }

  double get _envio => _total > 0 ? 50.0 : 0.0;

  List<Map<String, dynamic>> get _productosSeleccionados =>
      productos.where((p) => p['seleccionado'] == true).toList();

  void _toggleDetalles() => setState(() => _mostrarDetalles = !_mostrarDetalles);

  void _procederPago() {
    if (_cantidadSeleccionados > 0) {
      // Calcular el total con envío
      double totalConEnvio = _total + _envio;

      // Navegar al flujo de pago
      FlujoPago.iniciarFlujoPago(
        context,
        widget.idCliente,
        totalConEnvio,
      );
    } else {
      _mostrarError("Selecciona al menos un producto para proceder al pago");
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 360;

    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F2),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.all(10),
              height: 70,
              padding: EdgeInsets.symmetric(
                horizontal: isSmallScreen ? 12 : 15,
                vertical: 10,
              ),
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
                  // Título centrado
                  Expanded(
                    child: Text(
                      'Mi Carrito',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: isSmallScreen ? 18 : 20,
                      ),
                    ),
                  ),

                  // Iconos a la derecha
                  _iconoCircular(
                    Icons.favorite,
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => FavoritosPantalla(idCliente: widget.idCliente),
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  // 🔥 CAMBIO: Botón de Mis Direcciones en lugar de Mis Pedidos
                  _iconoCircular(
                    Icons.location_on,
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => MisDireccionesConMenuInferior(
                            idCliente: widget.idCliente,
                            nombreUsuario: _nombreUsuario,
                            fotoPerfil: _fotoPerfil,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            // FILTROS
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                children: [
                  _filtroBoton('Todos (${productos.length})', seleccionado: true),
                  const SizedBox(width: 8),
                  _filtroBoton('Seleccionado ($_cantidadSeleccionados)', seleccionado: false),
                ],
              ),
            ),

            const SizedBox(height: 10),

            // LISTA DE PRODUCTOS
            Expanded(
              child: isLoading
                  ? const Center(
                  child: CircularProgressIndicator(color: Color(0xFFAFC000))
              )
                  : productos.isEmpty
                  ? _buildCarritoVacio()
                  : ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                itemCount: productos.length,
                itemBuilder: (context, index) => _buildProductoItem(productos[index], index),
              ),
            ),

            // FOOTER
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildCarritoVacio() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
              Icons.shopping_cart_outlined,
              size: 80,
              color: Colors.grey[400]
          ),
          const SizedBox(height: 10),
          Text(
              'Tu carrito está vacío',
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[600]
              )
          ),
          // const SizedBox(height: 8),
          Text(
              'Agrega productos para continuar',
              style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[500]
              )
          ),
        ],
      ),
    );
  }

  Widget _buildProductoItem(Map<String, dynamic> p, int index) {
    return GestureDetector(
      onTap: () => _abrirDetallesProducto(p),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2)
              )
            ]
        ),
        child: Row(
          children: [
            // CHECKBOX DE SELECCIÓN - MODIFICADO
            GestureDetector(
              onTap: () => _toggleSeleccionProducto(index),
              child: CircleAvatar(
                radius: 12,
                backgroundColor: (p['seleccionado'] ?? true) ? verdeLima : Colors.white,
                child: Icon(
                    (p['seleccionado'] ?? true) ? Icons.check : Icons.circle_outlined,
                    size: 18,
                    color: (p['seleccionado'] ?? true) ? Colors.white : Colors.grey
                ),
              ),
            ),
            const SizedBox(width: 10),

            // IMAGEN DEL PRODUCTO
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.grey[100]
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: _buildProductImage(p['imagen']),
              ),
            ),
            const SizedBox(width: 12),

            // INFORMACIÓN DEL PRODUCTO
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      p['nombre_articulo'] ?? 'Producto',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis
                  ),
                  const SizedBox(height: 6),
                  Text(
                      '\$${p['precio'] ?? '0'} MXN',
                      style: TextStyle(
                          color: morado,
                          fontWeight: FontWeight.bold,
                          fontSize: 15
                      )
                  ),
                  const SizedBox(height: 8),
                  _selectorCantidad(p, index),
                ],
              ),
            ),

            // BOTÓN ELIMINAR
            IconButton(
              onPressed: () => _eliminarProducto(index),
              icon: Icon(
                  Icons.delete_outline,
                  color: Colors.red[400],
                  size: 24
              ),
              padding: EdgeInsets.zero,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductImage(String? imageUrl) {
    final String urlFormateada = ApiService.formatearUrlImagen(imageUrl);

    // Para URLs HTTP/HTTPS usar Image.network
    if (urlFormateada.startsWith('http')) {
      return Image.network(
        urlFormateada,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Center(
            child: CircularProgressIndicator(
              value: loadingProgress.expectedTotalBytes != null
                  ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                  : null,
              color: verdeOscuro,
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          print('❌ Error cargando imagen: $error');
          print('📁 URL fallida: $urlFormateada');
          return Image.asset(
            'assets/images/florr1.png',
            fit: BoxFit.cover,
          );
        },
      );
    }

    // Para assets locales
    return Image.asset(
      urlFormateada,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return Image.asset(
          'assets/images/florr1.png',
          fit: BoxFit.cover,
        );
      },
    );
  }

  Widget _buildProductoDetalle(Map<String, dynamic> p) {
    final precio = p['precio'] is double ? p['precio'] :
    (double.tryParse(p['precio']?.toString() ?? '0') ?? 0.0);
    final cantidad = p['cantidad'] is int ? p['cantidad'] : 1;
    final subtotal = precio * cantidad;

    return GestureDetector(
      onTap: () => _abrirDetallesProducto(p),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        child: Row(
          children: [
            Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: Colors.grey[100]
                ),
                child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: _buildProductImage(p['imagen'])
                )
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      p['nombre_articulo'] ?? 'Producto',
                      style: const TextStyle(
                          fontWeight: FontWeight.w500,
                          fontSize: 14
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis
                  ),
                  const SizedBox(height: 4),
                  Row(
                      children: [
                        Text(
                            '\$$precio MXN',
                            style: TextStyle(
                                color: morado,
                                fontWeight: FontWeight.bold,
                                fontSize: 13
                            )
                        ),
                        const SizedBox(width: 8),
                        Text(
                            'x $cantidad',
                            style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 13
                            )
                        )
                      ]
                  ),
                ],
              ),
            ),
            Text(
                '\$${subtotal.toStringAsFixed(2)} MXN',
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14
                )
            ),
          ],
        ),
      ),
    );
  }

  Widget _selectorCantidad(Map<String, dynamic> p, int index) {
    final cantidad = p['cantidad'] ?? 1;
    return Container(
      height: 32,
      width: 100,
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey[300]!),
          color: Colors.grey[50]
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          GestureDetector(
              onTap: () => _actualizarCantidad(index, cantidad - 1),
              child: Icon(
                  Icons.remove,
                  size: 18,
                  color: cantidad > 1 ? Colors.grey : Colors.grey[300]
              )
          ),
          Container(width: 1, height: 20, color: Colors.grey[300]),
          Text(
              cantidad.toString(),
              style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14
              )
          ),
          Container(width: 1, height: 20, color: Colors.grey[300]),
          GestureDetector(
              onTap: () => _actualizarCantidad(index, cantidad + 1),
              child: const Icon(
                  Icons.add,
                  size: 18,
                  color: Colors.grey
              )
          ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Column(
      children: [
        if (_mostrarDetalles && _productosSeleccionados.isNotEmpty)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 10),
            padding: const EdgeInsets.all(15),
            decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20))
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                    'Detalles del pedido',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16
                    )
                ),
                const SizedBox(height: 12),
                ..._productosSeleccionados.map(_buildProductoDetalle).toList(),
                const SizedBox(height: 12),
                _filaDetalle('Subtotal:', '\$${_total.toStringAsFixed(2)}'),
                const SizedBox(height: 8),
                _filaDetalle('Envío:', '\$${_envio.toStringAsFixed(2)}'),
                const Divider(),
                const SizedBox(height: 8),
                _filaDetalle(
                    'Total:',
                    '\$${(_total + _envio).toStringAsFixed(2)} MXN',
                    isTotal: true
                ),
              ],
            ),
          ),

        if (productos.isNotEmpty)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 10),
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: _mostrarDetalles
                  ? const BorderRadius.vertical(bottom: Radius.circular(20))
                  : BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(
                  onTap: _toggleDetalles,
                  child: Row(
                    children: [
                      Text(
                          'Total: \$${(_total + _envio).toStringAsFixed(2)} MXN',
                          style: TextStyle(
                              color: morado,
                              fontWeight: FontWeight.bold,
                              fontSize: 16
                          )
                      ),
                      const SizedBox(width: 4),
                      Icon(
                          _mostrarDetalles ? Icons.arrow_drop_down : Icons.arrow_drop_up,
                          color: morado,
                          size: 20
                      ),
                    ],
                  ),
                ),

                GestureDetector(
                  onTap: _cantidadSeleccionados > 0 ? _procederPago : null,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    decoration: BoxDecoration(
                      color: _cantidadSeleccionados > 0 ? verdeLima : Colors.grey[400],
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Text(
                        'Comprar',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14
                        )
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _filaDetalle(String label, String value, {bool isTotal = false}) {
    return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
              label,
              style: TextStyle(
                  color: Colors.grey[700],
                  fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
                  fontSize: isTotal ? 16 : 14
              )
          ),
          Text(
              value,
              style: TextStyle(
                  color: isTotal ? morado : Colors.black,
                  fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
                  fontSize: isTotal ? 16 : 14
              )
          ),
        ]
    );
  }

  Widget _filtroBoton(String texto, {required bool seleccionado}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 6),
      decoration: BoxDecoration(
          color: seleccionado ? morado : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: morado)
      ),
      child: Text(
          texto,
          style: TextStyle(
              color: seleccionado ? Colors.white : morado,
              fontWeight: FontWeight.bold,
              fontSize: 13
          )
      ),
    );
  }
}

// ... (El resto del código de DetallesFlorPantalla permanece igual)
class DetallesFlorPantalla extends StatefulWidget {
  final Map<String, dynamic> flor;
  final int idCliente;
  final bool esFavorito;
  final VoidCallback onFavoritoToggle;
  final Function(int) onAgregarCarrito;

  const DetallesFlorPantalla({
    super.key,
    required this.flor,
    required this.idCliente,
    required this.esFavorito,
    required this.onFavoritoToggle,
    required this.onAgregarCarrito,
  });

  @override
  State<DetallesFlorPantalla> createState() => _DetallesFlorPantallaState();
}

class _DetallesFlorPantallaState extends State<DetallesFlorPantalla> {
  int cantidad = 1;
  bool esFavorito = false;

  @override
  void initState() {
    super.initState();
    esFavorito = widget.esFavorito;
  }

  Widget _buildDetalleImagen(String? imageUrl) {
    final String urlFormateada = ApiService.formatearUrlImagen(imageUrl);

    if (urlFormateada.startsWith('http')) {
      return Container(
        width: double.infinity,
        height: 350,
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(15),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: CachedNetworkImage(
            imageUrl: urlFormateada,
            fit: BoxFit.cover,
            placeholder: (context, url) => Container(
              color: Colors.grey[200],
              child: Center(
                child: CircularProgressIndicator(
                  color: const Color(0xFFAFC000),
                ),
              ),
            ),
            errorWidget: (context, url, error) {
              print('❌ Error cargando imagen en detalles: $error');
              return Container(
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Image.asset(
                  'assets/images/florr1.png',
                  fit: BoxFit.cover,
                ),
              );
            },
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      height: 350,
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(15),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Image.asset(
          urlFormateada,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(15),
              ),
              child: Image.asset(
                'assets/images/florr1.png',
                fit: BoxFit.cover,
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color verdeLima = Color(0xFFAFC000);
    const Color morado = Color(0xFFC33A94);

    return Container(
      margin: const EdgeInsets.only(top: 50),
      child: DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) {
          return Container(
            decoration: const BoxDecoration(
              color: Color(0xFFF2F2F2),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(25),
                topRight: Radius.circular(25),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 15,
                  offset: Offset(0, -2),
                ),
              ],
            ),
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 10),
                  width: 50,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey[400],
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close, size: 28, color: Colors.grey),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Detalles del producto',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () {
                          setState(() => esFavorito = !esFavorito);
                          widget.onFavoritoToggle();
                        },
                        icon: Icon(
                          esFavorito ? Icons.favorite : Icons.favorite_border,
                          color: esFavorito ? morado : Colors.grey,
                          size: 28,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 15),
                Expanded(
                  child: SingleChildScrollView(
                    controller: scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        _buildDetalleImagen(widget.flor['imagen']),
                        const SizedBox(height: 20),

                        Text(
                          widget.flor['nombre_articulo'] ?? 'Sin nombre',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 8),

                        Text(
                          widget.flor['precio_formateado'] ?? '\$${widget.flor['precio'] ?? '0'} MXN',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: morado,
                          ),
                        ),
                        const SizedBox(height: 10),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              children: List.generate(
                                5,
                                    (index) => Icon(
                                  index < 4 ? Icons.star : Icons.star_half,
                                  color: verdeLima,
                                  size: 35,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              '(4.5)',
                              style: TextStyle(
                                fontSize: 20,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 15),

                        Text(
                          widget.flor['descripcion'] ?? 'Sin descripción',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.grey,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 25),

                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(15),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Cantidad:',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Row(
                                children: [
                                  IconButton(
                                    onPressed: () {
                                      if (cantidad > 1) setState(() => cantidad--);
                                    },
                                    icon: const Icon(Icons.remove_circle_outline,
                                        size: 28, color: Colors.grey),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: Colors.grey.shade300),
                                    ),
                                    child: Text(
                                      '$cantidad',
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () => setState(() => cantidad++),
                                    icon: const Icon(Icons.add_circle_outline,
                                        size: 28, color: Colors.grey),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 30),

                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: ElevatedButton(
                                onPressed: () {},
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: morado,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                ),
                                child: const Text(
                                  'Comprar ahora',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: ElevatedButton(
                                onPressed: () {
                                  widget.onAgregarCarrito(cantidad);
                                  Navigator.pop(context);
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: verdeLima,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                ),
                                child: const Text(
                                  'Agregar al carrito',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// CLASE WRAPPER PARA MIS DIRECCIONES CON MENÚ INFERIOR
class MisDireccionesConMenuInferior extends StatefulWidget {
  final int idCliente;
  final String nombreUsuario;
  final String fotoPerfil;

  const MisDireccionesConMenuInferior({
    super.key,
    required this.idCliente,
    required this.nombreUsuario,
    required this.fotoPerfil,
  });

  @override
  State<MisDireccionesConMenuInferior> createState() => _MisDireccionesConMenuInferiorState();
}

class _MisDireccionesConMenuInferiorState extends State<MisDireccionesConMenuInferior> {
  void _onItemTapped(int index) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => InicioPantallaClientes(
          nombreUsuario: widget.nombreUsuario,
          fotoPerfil: widget.fotoPerfil,
          idCliente: widget.idCliente,
          initialTabIndex: index,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F2),
      body: MisDireccionesPantalla(idCliente: widget.idCliente),
    );
  }
}