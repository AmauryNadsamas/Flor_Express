import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:floreriaexpressapp/servicios/api_service.dart';
import 'package:cherry_toast/cherry_toast.dart';
import 'package:lottie/lottie.dart';
import 'dart:convert';

class FavoritosPantalla extends StatefulWidget {
  final int idCliente;

  const FavoritosPantalla({
    super.key,
    required this.idCliente,
  });

  @override
  State<FavoritosPantalla> createState() => _FavoritosPantallaState();
}

class _FavoritosPantallaState extends State<FavoritosPantalla> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  List<Map<String, dynamic>> _favoritos = [];
  List<Map<String, dynamic>> _favoritosFiltrados = [];
  bool _isLoading = true;
  bool _hasError = false;
  bool _datosCargados = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (!_datosCargados) {
      _cargarFavoritos();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _favoritos.clear();
    _favoritosFiltrados.clear();
    super.dispose();
  }

  Future<void> _cargarFavoritos() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      print('🔄 Cargando favoritos para cliente: ${widget.idCliente}');
      final List<Map<String, dynamic>> response = await ApiService.obtenerFavoritos(widget.idCliente);

      print('📦 Respuesta de favoritos: ${response.length} productos');

      if (mounted) {
        setState(() {
          _favoritos = _convertirListaSegura(response);
          _favoritosFiltrados = _favoritos;
          _isLoading = false;
          _hasError = false;
          _datosCargados = true;
        });
      }

      print('✅ Favoritos cargados: ${_favoritos.length} productos');

    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
        });
        print('❌ Error cargando favoritos: $e');
        _mostrarError("No se pudo cargar los favoritos: $e");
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

  Future<void> _eliminarFavorito(int index) async {
    try {
      if (index < 0 || index >= _favoritosFiltrados.length) return;

      final producto = _favoritosFiltrados[index];
      final int idArticulo = _parseIdArticulo(producto);

      if (idArticulo <= 0) {
        _mostrarError('No se pudo identificar el producto');
        return;
      }

      print('🗑️ Eliminando favorito - ID Artículo: $idArticulo');

      final response = await ApiService.toggleFavorito(
        idCliente: widget.idCliente,
        idArticulo: idArticulo,
      );

      final bool success = response['success'] == true;

      if (success) {
        // Encontrar el índice en la lista original
        final originalIndex = _favoritos.indexWhere((item) =>
        _parseIdArticulo(item) == idArticulo);

        if (originalIndex != -1) {
          _favoritos.removeAt(originalIndex);
        }

        setState(() {
          _favoritosFiltrados.removeAt(index);
        });

        _mostrarExito('Producto eliminado de favoritos');
      } else {
        final String mensaje = response['message'] ?? 'Error al eliminar de favoritos';
        _mostrarError(mensaje);
      }
    } catch (e) {
      print('❌ Error eliminando favorito: $e');
      _mostrarError('Error de conexión al eliminar favorito');
    }
  }

  Future<void> _agregarAlCarrito(int index, int cantidad) async {
    try {
      if (index < 0 || index >= _favoritosFiltrados.length) return;

      final producto = _favoritosFiltrados[index];
      final int idArticulo = _parseIdArticulo(producto);

      if (idArticulo <= 0) {
        _mostrarError('No se pudo identificar el producto');
        return;
      }

      print('🛒 Agregando al carrito - ID Artículo: $idArticulo');

      final response = await ApiService.agregarAlCarrito(
        idCliente: widget.idCliente,
        idArticulo: idArticulo,
        cantidad: cantidad,
      );

      final bool success = response['success'] == true;

      if (success) {
        _mostrarExito('Producto agregado al carrito');
      } else {
        final String mensaje = response['message'] ?? 'Error al agregar al carrito';
        _mostrarError(mensaje);
      }
    } catch (e) {
      print('❌ Error agregando al carrito: $e');
      _mostrarError('Error de conexión al agregar al carrito');
    }
  }

  Future<void> _buscar(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _favoritosFiltrados = _favoritos;
      });
      return;
    }

    final queryLower = query.toLowerCase();
    setState(() {
      _favoritosFiltrados = _favoritos.where((producto) {
        final nombre = _getSafeString(producto, ['nombre_articulo', 'nombre', 'titulo'], '').toLowerCase();
        final descripcion = _getSafeString(producto, ['descripcion', 'detalles'], '').toLowerCase();
        return nombre.contains(queryLower) || descripcion.contains(queryLower);
      }).toList();
    });
  }

  void _abrirDetallesProducto(int index) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(color: Color(0xFFAFC000)),
      ),
    );

    try {
      final detalles = await ApiService.obtenerDetallesProducto(
          _favoritosFiltrados[index]['id_articulo']);

      if (mounted) Navigator.pop(context);

      if (detalles['success'] == true && detalles['producto'] != null && mounted) {
        _mostrarDetallesProducto(detalles['producto'], index);
      } else if (mounted) {
        _mostrarDetallesConDatosLocales(index);
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        _mostrarDetallesConDatosLocales(index);
        _mostrarError("Error de conexión al cargar detalles");
      }
    }
  }

  void _mostrarDetallesProducto(Map<String, dynamic> producto, int index) {
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DetallesFlorFavoritoPantalla(
        flor: producto,
        idCliente: widget.idCliente,
        esFavorito: true, // Siempre es favorito en esta pantalla
        onFavoritoToggle: () => _eliminarFavorito(index),
        onAgregarCarrito: (cantidad) => _agregarAlCarrito(index, cantidad),
      ),
    );
  }

  void _mostrarDetallesConDatosLocales(int index) {
    if (!mounted) return;

    final producto = _favoritosFiltrados[index];
    Map<String, dynamic> productoLocal = {
      'id_articulo': producto['id_articulo'],
      'nombre_articulo': producto['nombre_articulo'] ?? 'Producto',
      'descripcion': producto['descripcion'] ?? 'Sin descripción',
      'precio': producto['precio'] is double
          ? producto['precio']
          : (double.tryParse(producto['precio']?.toString() ?? '0') ?? 0.0),
      'precio_formateado': producto['precio_formateado'] ?? '\$${producto['precio']} MXN',
      'imagen': producto['imagen'] ?? 'assets/images/florr1.png',
      'es_favorito': true,
    };

    _mostrarDetallesProducto(productoLocal, index);
  }

  // Métodos auxiliares
  int _parseIdArticulo(Map<String, dynamic> producto) {
    try {
      final dynamic id = producto['id_articulo'] ?? producto['id'] ?? producto['producto_id'];
      if (id is int) return id;
      if (id is String) return int.tryParse(id) ?? 0;
      if (id is double) return id.toInt();
      return 0;
    } catch (e) {
      return 0;
    }
  }

  String _getSafeString(Map<String, dynamic> map, List<String> keys, String defaultValue) {
    try {
      for (String key in keys) {
        final dynamic value = map[key];
        if (value != null) return value.toString();
      }
      return defaultValue;
    } catch (e) {
      return defaultValue;
    }
  }

  String _getSafePrecio(Map<String, dynamic> producto) {
    try {
      final precioFormateado = producto['precio_formateado'];
      if (precioFormateado != null) return precioFormateado.toString();

      final dynamic precio = producto['precio'] ?? producto['precio_venta'] ?? 0;
      if (precio is num) return '\$$precio MXN';
      if (precio is String) return '\$$precio MXN';
      return '\$0 MXN';
    } catch (e) {
      return '\$0 MXN';
    }
  }

  void _mostrarExito(String mensaje) {
    if (!mounted) return;
    CherryToast.success(
      title: const Text("¡Éxito!"),
      description: Text(mensaje),
      autoDismiss: true,
    ).show(context);
  }

  void _mostrarError(String mensaje) {
    if (!mounted) return;
    CherryToast.error(
      title: const Text("Error"),
      description: Text(mensaje),
      autoDismiss: true,
    ).show(context);
  }

  Widget _buildImagenProducto(String imagenUrl) {
    try {
      // CORREGIR LA URL ANTES DE FORMATEAR
      String imagenCorregida = imagenUrl;
      if (imagenUrl.contains('uploads/catalogo/uploads/catalogo')) {
        imagenCorregida = imagenUrl.replaceAll('uploads/catalogo/uploads/catalogo', 'uploads/catalogo');
        print('🛠️ URL corregida en pantalla: $imagenCorregida');
      }

      final String urlFormateada = ApiService.formatearUrlImagen(imagenCorregida);
      print('🖼️ Cargando imagen: $urlFormateada');

      if (urlFormateada.startsWith('http')) {
        return CachedNetworkImage(
          imageUrl: urlFormateada,
          fit: BoxFit.cover,
          placeholder: (context, url) => Container(
            color: Colors.grey[200],
            child: Center(
              child: CircularProgressIndicator(
                color: const Color(0xFFAFC000),
                strokeWidth: 2,
              ),
            ),
          ),
          errorWidget: (context, url, error) {
            print('❌ Error cargando imagen: $error - URL: $url');
            return Container(
              color: Colors.grey[200],
              child: Center(
                child: Image.asset(
                  'assets/images/florr1.png',
                  fit: BoxFit.cover,
                ),
              ),
            );
          },
        );
      } else {
        return Image.asset(
          urlFormateada,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            print('❌ Error cargando imagen local: $error');
            return Container(
              color: Colors.grey[200],
              child: Center(
                child: Image.asset(
                  'assets/images/florr1.png',
                  fit: BoxFit.cover,
                ),
              ),
            );
          },
        );
      }
    } catch (e) {
      print('❌ Error en _buildImagenProducto: $e');
      return Container(
        color: Colors.grey[200],
        child: Center(
          child: Image.asset(
            'assets/images/florr1.png',
            fit: BoxFit.cover,
          ),
        ),
      );
    }
  }

  Widget _buildErrorWidget() {
    return Container(
      height: 200,
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Lottie.asset(
            'assets/animaciones/No-Connection.json',
            width: 120,
            height: 120,
            fit: BoxFit.contain,
          ),
          const SizedBox(height: 12),
          const Text(
            'Sin conexión',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: _cargarFavoritos,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFAFC000),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            ),
            child: const Text(
              'Reintentar',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyWidget() {
    return Container(
      height: 150,
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Lottie.asset(
            'assets/animaciones/No-Connection.json',
            width: 80,
            height: 80,
            fit: BoxFit.contain,
          ),
          const SizedBox(height: 12),
          const Text(
            'No hay productos favoritos',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // TARJETA DE PRODUCTO MEJORADA (IGUAL QUE LAS OTRAS PANTALLAS)
  Widget _buildProductoCard(int index) {
    final producto = _favoritosFiltrados[index];
    const Color verdeLima = Color(0xFFAFC000);
    const Color morado = Color(0xFFC33A94);

    // OBTENER LA IMAGEN CORRECTAMENTE
    String imagen = _getSafeString(
        producto,
        ['imagen', 'imagen_url', 'imagen_principal'],
        'assets/images/florr1.png'
    );

    print('📸 Imagen del producto $index: $imagen');

    return Container(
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
        mainAxisSize: MainAxisSize.min,
        children: [
          // CONTENEDOR DE LA IMAGEN
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
            child: Container(
              width: double.infinity,
              height: 200,
              color: Colors.grey[100],
              child: _buildImagenProducto(imagen),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  producto['nombre_articulo'] ?? 'Producto',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    height: 1.2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  producto['descripcion'] ?? 'Sin descripción',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                    height: 1.3,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        _getSafePrecio(producto),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFC33A94),
                          fontSize: 13,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => _eliminarFavorito(index),
                      child: const Icon(
                        Icons.favorite,
                        color: Color(0xFFC33A94),
                        size: 20,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 32,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFAFC000),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                      padding: EdgeInsets.zero,
                    ),
                    onPressed: () => _agregarAlCarrito(index, 1),
                    child: const Text(
                      'Agregar',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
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

  // MÉTODO PARA CALCULAR ALTURA DE CARTAS (IGUAL QUE LAS OTRAS PANTALLAS)
  double _calculateCardHeight() {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    if (screenHeight < 600) {
      return 340;
    }
    else if (screenHeight < 700) {
      return 350;
    }
    else {
      return 360;
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    const Color verdeLima = Color(0xFFAFC000);
    const Color morado = Color(0xFFC33A94);

    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F2),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Header (IGUAL QUE LAS OTRAS PANTALLAS)
            Container(
              margin: const EdgeInsets.all(8),
              height: 70,
              padding: EdgeInsets.symmetric(
                horizontal: screenWidth < 340 ? 10 : 12,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFAFC000), const Color(0xFFC3D600)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: verdeLima.withOpacity(0.3),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                  ),
                  const SizedBox(width: 5),
                  const Expanded(
                    child: Text(
                      'Mis Favoritos',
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

            // Contenido principal (ESTRUCTURA SIMILAR A LAS OTRAS PANTALLAS)
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 100),
                child: Column(
                  children: [
                    // Sección de búsqueda
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEDEAE8),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Barra de búsqueda
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.08),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: TextField(
                              controller: _searchController,
                              onChanged: _buscar,
                              decoration: InputDecoration(
                                hintText: 'Buscar en favoritos...',
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                prefixIcon: const Icon(Icons.search, color: Color(0xFFC33A94), size: 20),
                                hintStyle: const TextStyle(fontSize: 14),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEDEAE8),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                            child: Text(
                              'Productos favoritos (${_favoritosFiltrados.length})',
                              style: TextStyle(
                                color: const Color(0xFFAFC000),
                                fontSize: screenWidth < 340 ? 16 : 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          _isLoading
                              ? const SizedBox(
                            height: 200,
                            child: Center(
                              child: CircularProgressIndicator(
                                color: Color(0xFFAFC000),
                                strokeWidth: 2,
                              ),
                            ),
                          )
                              : _hasError
                              ? _buildErrorWidget()
                              : _favoritosFiltrados.isEmpty
                              ? _buildEmptyWidget()
                              : GridView.builder(
                            physics: const NeverScrollableScrollPhysics(),
                            shrinkWrap: true,
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 15,
                              childAspectRatio: 0.72,
                              mainAxisExtent: _calculateCardHeight(), // MISMA ALTURA QUE LAS OTRAS PANTALLAS
                            ),
                            itemCount: _favoritosFiltrados.length,
                            itemBuilder: (context, index) => GestureDetector(
                              onTap: () => _abrirDetallesProducto(index),
                              child: _buildProductoCard(index),
                            ),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: MediaQuery.of(context).padding.bottom + 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// PANTALLA DE DETALLES MEJORADA (IGUAL QUE LAS OTRAS PANTALLAS)
class DetallesFlorFavoritoPantalla extends StatefulWidget {
  final Map<String, dynamic> flor;
  final int idCliente;
  final bool esFavorito;
  final VoidCallback onFavoritoToggle;
  final Function(int) onAgregarCarrito;

  const DetallesFlorFavoritoPantalla({
    super.key,
    required this.flor,
    required this.idCliente,
    required this.esFavorito,
    required this.onFavoritoToggle,
    required this.onAgregarCarrito,
  });

  @override
  State<DetallesFlorFavoritoPantalla> createState() => _DetallesFlorFavoritoPantallaState();
}

class _DetallesFlorFavoritoPantallaState extends State<DetallesFlorFavoritoPantalla> {
  int cantidad = 1;
  bool esFavorito = false;

  @override
  void initState() {
    super.initState();
    esFavorito = widget.esFavorito;
  }

  Widget _buildDetalleImagen(String? imageUrl) {
    final String urlFormateada = ApiService.formatearUrlImagen(imageUrl);
    print('🖼️ Imagen en detalles: $urlFormateada');

    if (urlFormateada.startsWith('http')) {
      return Container(
        width: double.infinity,
        height: 400,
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
              print('❌ Error cargando imagen en detalles: $error - URL: $url');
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
      height: 400,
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
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 360;

    return Container(
      margin: const EdgeInsets.only(top: 50),
      child: DraggableScrollableSheet(
        initialChildSize: 0.92,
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
                  padding: EdgeInsets.symmetric(horizontal: isSmallScreen ? 12 : 20),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: Icon(Icons.close, size: isSmallScreen ? 24 : 28, color: Colors.grey),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Detalles del producto',
                          style: TextStyle(
                            fontSize: isSmallScreen ? 16 : 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          setState(() => esFavorito = !esFavorito);
                          widget.onFavoritoToggle();
                        },
                        icon: Icon(
                          esFavorito ? Icons.favorite : Icons.favorite_border,
                          color: esFavorito ? const Color(0xFFC33A94) : Colors.grey,
                          size: isSmallScreen ? 24 : 28,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                Expanded(
                  child: SingleChildScrollView(
                    controller: scrollController,
                    padding: EdgeInsets.symmetric(
                      horizontal: isSmallScreen ? 12 : 20,
                      vertical: 12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        _buildDetalleImagen(widget.flor['imagen']),
                        const SizedBox(height: 16),

                        Text(
                          widget.flor['nombre_articulo'] ?? 'Sin nombre',
                          style: TextStyle(
                            fontSize: isSmallScreen ? 20 : 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),

                        Text(
                          widget.flor['precio_formateado'] ?? '\$${widget.flor['precio'] ?? '0'} MXN',
                          style: TextStyle(
                            fontSize: isSmallScreen ? 22 : 24,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFFC33A94),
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
                                  color: const Color(0xFFAFC000),
                                  size: isSmallScreen ? 28 : 35,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '(4.5)',
                              style: TextStyle(
                                fontSize: isSmallScreen ? 16 : 20,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        Text(
                          widget.flor['descripcion'] ?? 'Sin descripción',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: isSmallScreen ? 14 : 16,
                            color: Colors.grey,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 20),

                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: isSmallScreen ? 12 : 20,
                            vertical: 12,
                          ),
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
                              Text(
                                'Cantidad:',
                                style: TextStyle(
                                  fontSize: isSmallScreen ? 14 : 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Row(
                                children: [
                                  IconButton(
                                    onPressed: () {
                                      if (cantidad > 1) setState(() => cantidad--);
                                    },
                                    icon: Icon(Icons.remove_circle_outline,
                                        size: isSmallScreen ? 24 : 28, color: Colors.grey),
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
                                      style: TextStyle(
                                        fontSize: isSmallScreen ? 16 : 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () => setState(() => cantidad++),
                                    icon: Icon(Icons.add_circle_outline,
                                        size: isSmallScreen ? 24 : 28, color: Colors.grey),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () {},
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFC33A94),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                ),
                                child: Text(
                                  'Comprar ahora',
                                  style: TextStyle(
                                    fontSize: isSmallScreen ? 14 : 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () {
                                  widget.onAgregarCarrito(cantidad);
                                  Navigator.pop(context);
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFAFC000),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                ),
                                child: Text(
                                  'Agregar al carrito',
                                  style: TextStyle(
                                    fontSize: isSmallScreen ? 14 : 16,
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