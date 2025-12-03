import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:floreriaexpressapp/servicios/api_service.dart';
import 'package:cherry_toast/cherry_toast.dart';
import 'package:lottie/lottie.dart';
import 'dart:convert';

class AmorPantalla extends StatefulWidget {
  final int idCliente;

  const AmorPantalla({
    super.key,
    required this.idCliente,
  });

  @override
  State<AmorPantalla> createState() => _AmorPantallaState();
}

class _AmorPantallaState extends State<AmorPantalla> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  List<Map<String, dynamic>> productos = [];
  List<Map<String, dynamic>> productosFiltrados = [];
  List<bool> favoritos = [];
  bool isLoading = true;
  bool hasError = false;
  bool _datosCargados = false;
  final TextEditingController _searchController = TextEditingController();
  String _filtroSeleccionado = 'Recomendado';

  int _selectedSubCategoryIndex = 0;
  final List<String> subcategoriasAmor = ['Todos', 'Rosas', 'Románticos', 'Lirios', 'Pasión'];

  final Map<String, String> subcategoriaImagenes = {
    'Todos': 'assets/images/amor.png',
    'Rosas': 'assets/images/rosas.png',
    'Románticos': 'assets/images/romantico.png',
    'Lirios': 'assets/images/lirios.png',
    'Pasión': 'assets/images/pasion.png',
  };

  // MAPEO CORREGIDO - PRODUCTOS QUE PERTENECEN A AMOR
  final Map<String, dynamic> productoMapeoAmor = {
    'Ramo de Rosas Rojas': {'subcategorias': ['Rosas']},
    'Ramo Elegancia Roja': {'subcategorias': ['Románticos']},
    'Arreglo Esfera Pasión': {'subcategorias': ['Rosas']},
    'Bouquet Latido Apasionado': {'subcategorias': ['Románticos']},
    'Jarrón Pasión y Lirio': {'subcategorias': ['Lirios']},
    'Arreglo Múltiples Rosas': {'subcategorias': ['Románticos', 'Pasión', 'Rosas']}
  };

  @override
  void initState() {
    super.initState();
    if (!_datosCargados) {
      _cargarProductosAmor();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    productos.clear();
    productosFiltrados.clear();
    favoritos.clear();
    super.dispose();
  }

  bool _convertirABool(dynamic value) {
    if (value is bool) return value;
    if (value is int) return value == 1;
    if (value is String) {
      return value == '1' || value.toLowerCase() == 'true';
    }
    return false;
  }

  // MÉTODO CORREGIDO PARA CARGAR SOLO PRODUCTOS DE AMOR
  Future<void> _cargarProductosAmor() async {
    if (!mounted) return;

    if (_datosCargados && productos.isNotEmpty) {
      setState(() {
        isLoading = false;
        hasError = false;
      });
      return;
    }

    setState(() {
      isLoading = true;
      hasError = false;
    });

    try {
      // Obtener todos los productos destacados
      final data = await ApiService.obtenerArreglosDestacados(
        idCliente: widget.idCliente,
      ).timeout(const Duration(seconds: 30));

      if (mounted) {
        // FILTRAR SOLO LOS PRODUCTOS QUE PERTENECEN A AMOR
        final productosAmor = data.where((producto) {
          String nombreProducto = producto['nombre_articulo'] ?? '';
          return productoMapeoAmor.containsKey(nombreProducto);
        }).toList();

        setState(() {
          productos = productosAmor;
          productosFiltrados = _filtrarProductos();
          favoritos = List.generate(productos.length, (i) => _convertirABool(productos[i]['es_favorito']));
          isLoading = false;
          hasError = false;
          _datosCargados = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          isLoading = false;
          hasError = true;
        });
        _mostrarError("No se pudo cargar los productos. Verifica tu conexión.");
      }
    }
  }

  List<Map<String, dynamic>> _filtrarProductos() {
    if (productos.isEmpty) return [];

    final subcategoriaActual = subcategoriasAmor[_selectedSubCategoryIndex];

    final filtrados = productos.where((producto) {
      if (subcategoriaActual == 'Todos') return true;

      final nombreProducto = producto['nombre_articulo'] ?? '';
      return _perteneceASubcategoria(nombreProducto, subcategoriaActual);
    }).toList();

    return _aplicarFiltrosAdicionales(filtrados);
  }

  bool _perteneceASubcategoria(String nombreProducto, String subcategoria) {
    if (productoMapeoAmor.containsKey(nombreProducto)) {
      final mapeo = productoMapeoAmor[nombreProducto] as Map<String, dynamic>;
      final subcategorias = mapeo['subcategorias'] as List<dynamic>;
      return subcategorias.contains(subcategoria);
    }
    return false;
  }

  List<Map<String, dynamic>> _aplicarFiltrosAdicionales(List<Map<String, dynamic>> productos) {
    if (productos.isEmpty) return productos;

    List<Map<String, dynamic>> productosFiltrados = List.from(productos);

    switch (_filtroSeleccionado) {
      case 'Más popular':
        productosFiltrados.sort((a, b) => (b['id_articulo'] ?? 0).compareTo(a['id_articulo'] ?? 0));
        break;
      case 'Precio ↑':
        productosFiltrados.sort((a, b) {
          double precioA = _obtenerPrecioNumerico(a);
          double precioB = _obtenerPrecioNumerico(b);
          return precioA.compareTo(precioB);
        });
        break;
      case 'Precio ↓':
        productosFiltrados.sort((a, b) {
          double precioA = _obtenerPrecioNumerico(a);
          double precioB = _obtenerPrecioNumerico(b);
          return precioB.compareTo(precioA);
        });
        break;
      case 'Nombre':
        productosFiltrados.sort((a, b) => (a['nombre_articulo'] ?? '').compareTo(b['nombre_articulo'] ?? ''));
        break;
      case 'Recomendado':
      default:
        productosFiltrados.sort((a, b) => (b['id_articulo'] ?? 0).compareTo(a['id_articulo'] ?? 0));
        break;
    }

    return productosFiltrados;
  }

  double _obtenerPrecioNumerico(Map<String, dynamic> producto) {
    if (producto['precio'] is num) {
      return producto['precio'].toDouble();
    }

    String precioStr = producto['precio']?.toString() ?? '0';
    precioStr = precioStr.replaceAll(RegExp(r'[^\d.]'), '');
    return double.tryParse(precioStr) ?? 0.0;
  }

  void _actualizarFiltros() {
    if (mounted) {
      setState(() {
        productosFiltrados = _filtrarProductos();
      });
    }
  }

  // SUBCATEGORÍAS COMPLETAMENTE RESPONSIVAS
  Widget _buildSubcategoriaItem(String titulo, int index) {
    bool isSelected = index == _selectedSubCategoryIndex;

    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;
        final isTablet = screenWidth > 600;
        final isSmallPhone = screenWidth < 360;
        final isVerySmallPhone = screenWidth < 300;

        // Altura dinámica basada en el tamaño de la pantalla
        double containerHeight = isTablet ? 120 :
        isSmallPhone ? 100 :
        isVerySmallPhone ? 90 : 110;

        // Tamaños de imagen responsivos
        double imageSize = isVerySmallPhone ? 50 :
        isSmallPhone ? 60 :
        isTablet ? 80 : 70;

        return Container(
          margin: EdgeInsets.symmetric(horizontal: isVerySmallPhone ? 4 : 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Contenedor de imagen circular
              GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedSubCategoryIndex = index;
                  });
                  _actualizarFiltros();
                },
                child: Container(
                  width: imageSize,
                  height: imageSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    image: DecorationImage(
                      image: AssetImage(
                          subcategoriaImagenes[titulo] ?? 'assets/images/florr1.png'
                      ),
                      fit: BoxFit.cover,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                    border: isSelected
                        ? Border.all(color: const Color(0xFFAFC000), width: 2)
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              // Texto de la subcategoría
              SizedBox(
                width: imageSize + (isVerySmallPhone ? 15 : 20),
                child: Text(
                  titulo,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: isVerySmallPhone ? 10 :
                    isSmallPhone ? 11 :
                    isTablet ? 14 : 12,
                    fontWeight: FontWeight.w500,
                    color: isSelected ? const Color(0xFFAFC000) : Colors.black87,
                    height: 1.1,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _filtroBar() {
    final List<String> filtros = ['Recomendado', 'Más popular', 'Precio ↑', 'Precio ↓', 'Nombre'];
    final screenWidth = MediaQuery.of(context).size.width;
    final isVerySmallScreen = screenWidth < 340;

    return Container(
      height: 36,
      margin: EdgeInsets.symmetric(horizontal: isVerySmallScreen ? 8 : 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: filtros.map((filtro) {
          bool isPrecio = filtro.contains('Precio');
          return GestureDetector(
            onTap: () {
              setState(() {
                _filtroSeleccionado = filtro;
              });
              _actualizarFiltros();
            },
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: isVerySmallScreen ? 10 : 12, vertical: 6),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                color: _filtroSeleccionado == filtro ? const Color(0xFFAFC000) : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    filtro,
                    style: TextStyle(
                      fontSize: isVerySmallScreen ? 11 : 12,
                      fontWeight: FontWeight.w600,
                      color: _filtroSeleccionado == filtro ? Colors.white : Colors.black87,
                    ),
                  ),
                  if (isPrecio) ...[
                    const SizedBox(width: 3),
                    Icon(
                      filtro == 'Precio ↑' ? Icons.arrow_upward : Icons.arrow_downward,
                      size: 12,
                      color: _filtroSeleccionado == filtro ? Colors.white : Colors.black87,
                    ),
                  ],
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Future<void> _buscar(String query) async {
    if (query.trim().isEmpty) {
      _cargarProductosAmor();
      return;
    }

    if (mounted) {
      setState(() {
        isLoading = true;
        hasError = false;
      });
    }

    try {
      final resultados = await ApiService.buscarProductos(query).timeout(const Duration(seconds: 30));

      if (mounted) {
        // FILTRAR SOLO LOS PRODUCTOS DE AMOR DENTRO DE LOS RESULTADOS DE BÚSQUEDA
        final productosAmor = resultados.where((producto) {
          String nombreProducto = producto['nombre_articulo'] ?? '';
          return productoMapeoAmor.containsKey(nombreProducto);
        }).toList();

        setState(() {
          productos = productosAmor;
          productosFiltrados = _filtrarProductos();
          favoritos = List.generate(productos.length, (i) => _convertirABool(productos[i]['es_favorito']));
          isLoading = false;
          hasError = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          isLoading = false;
          hasError = true;
        });
        _mostrarError("Error al buscar productos. Verifica tu conexión.");
      }
    }
  }

  Future<void> _toggleFavorito(int index) async {
    if (!mounted) return;

    final producto = productosFiltrados[index];
    final idArticulo = producto['id_articulo'] as int;

    final estadoOriginal = favoritos[index];
    setState(() {
      favoritos[index] = !estadoOriginal;
    });

    try {
      final response = await ApiService.toggleFavorito(
        idCliente: widget.idCliente,
        idArticulo: idArticulo,
      ).timeout(const Duration(seconds: 10));

      if (response['success'] != true && mounted) {
        setState(() {
          favoritos[index] = estadoOriginal;
        });
        _mostrarError(response['message'] ?? "Error al actualizar favoritos");
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          favoritos[index] = estadoOriginal;
        });
        _mostrarError("Error de conexión");
      }
    }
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
      final detalles = await ApiService.obtenerDetallesProducto(productosFiltrados[index]['id_articulo']);
      final favoritoResult = await ApiService.verificarFavorito(
        idCliente: widget.idCliente,
        idArticulo: productosFiltrados[index]['id_articulo'],
      );

      if (mounted) Navigator.pop(context);

      bool esFavorito = false;
      if (favoritoResult['success'] == true) {
        esFavorito = _convertirABool(favoritoResult['es_favorito']);
      }

      if (detalles['success'] == true && detalles['producto'] != null && mounted) {
        Map<String, dynamic> productoConFavorito = {
          ...detalles['producto'],
          'es_favorito': esFavorito,
        };
        _mostrarDetallesProducto(productoConFavorito, index);
      } else if (mounted) {
        _mostrarDetallesConDatosLocales(index, esFavorito: esFavorito);
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        _mostrarDetallesConDatosLocales(index, esFavorito: false);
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
      builder: (context) => DetallesFlorAmorPantalla(
        flor: producto,
        idCliente: widget.idCliente,
        esFavorito: producto['es_favorito'] ?? false,
        onFavoritoToggle: () async {
          try {
            final resultado = await ApiService.toggleFavorito(
              idCliente: widget.idCliente,
              idArticulo: productosFiltrados[index]['id_articulo'],
            );

            if (resultado['success'] == true && mounted) {
              setState(() {
                int originalIndex = productos.indexWhere((p) => p['id_articulo'] == productosFiltrados[index]['id_articulo']);
                if (originalIndex != -1) {
                  favoritos[originalIndex] = !favoritos[originalIndex];
                  productos[originalIndex]['es_favorito'] = favoritos[originalIndex];
                }
                productosFiltrados[index]['es_favorito'] = !productosFiltrados[index]['es_favorito'];
                producto['es_favorito'] = productosFiltrados[index]['es_favorito'];
              });
              _mostrarExito(producto['es_favorito'] ? "Agregado a favoritos" : "Eliminado de favoritos");
            } else if (mounted) {
              _mostrarError(resultado['message'] ?? "Error al actualizar favoritos");
            }
          } catch (e) {
            if (mounted) _mostrarError("Error de conexión");
          }
        },
        onAgregarCarrito: (cantidad) async {
          try {
            final resultado = await ApiService.agregarAlCarrito(
              idCliente: widget.idCliente,
              idArticulo: productosFiltrados[index]['id_articulo'],
              cantidad: cantidad,
            );

            if (resultado['success'] == true && mounted) {
              _mostrarExito("Producto agregado al carrito");
            } else if (mounted) {
              _mostrarError(resultado['message'] ?? "Error al agregar al carrito");
            }
          } catch (e) {
            if (mounted) _mostrarError("Error de conexión");
          }
        },
      ),
    );
  }

  void _mostrarDetallesConDatosLocales(int index, {bool esFavorito = false}) {
    if (!mounted) return;

    Map<String, dynamic> productoLocal = {
      'id_articulo': productosFiltrados[index]['id_articulo'],
      'nombre_articulo': productosFiltrados[index]['nombre_articulo'] ?? 'Producto',
      'descripcion': productosFiltrados[index]['descripcion'] ?? 'Sin descripción',
      'precio': productosFiltrados[index]['precio'] is double
          ? productosFiltrados[index]['precio']
          : (double.tryParse(productosFiltrados[index]['precio']?.toString() ?? '0') ?? 0.0),
      'precio_formateado': productosFiltrados[index]['precio_formateado'] ?? '\$${productosFiltrados[index]['precio']} MXN',
      'imagen': productosFiltrados[index]['imagen'] ?? 'assets/images/florr1.png',
      'es_favorito': esFavorito,
    };

    _mostrarDetallesProducto(productoLocal, index);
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
  // VERSIÓN GARANTIZADA - TEXTO SIEMPRE COMPLETO
  Widget _buildSubcategoriaItemResponsive(String titulo, int index, {required double screenWidth}) {
    bool isSelected = index == _selectedSubCategoryIndex;

    // TAMAÑOS FIJOS PERO GARANTIZADOS PARA TEXTO COMPLETO
    double imageSize = screenWidth > 600 ? 90 : 75;
    double containerWidth = screenWidth > 600 ? 140 : 110; // CONTENEDORES MÁS ANCHOS
    double fontSize = screenWidth > 600 ? 14 : 12;

    // AJUSTE DE FUENTE SEGÚN LONGITUD DEL TEXTO
    if (titulo.length > 12) {
      fontSize -= 1;
    }
    if (titulo.length > 15) {
      fontSize -= 1;
    }

    String imagen = subcategoriaImagenes[titulo] ?? 'assets/images/florr1.png';

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedSubCategoryIndex = index;
        });
        _actualizarFiltros();
      },
      child: Container(
        width: containerWidth,
        margin: EdgeInsets.symmetric(horizontal: screenWidth > 600 ? 12 : 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // IMAGEN CIRCULAR
            Container(
              width: imageSize,
              height: imageSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                image: DecorationImage(
                  image: AssetImage(imagen),
                  fit: BoxFit.cover,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
                border: isSelected
                    ? Border.all(color: const Color(0xFFAFC000), width: 3.0)
                    : Border.all(color: Colors.grey.shade300, width: 1.5),
              ),
            ),
            const SizedBox(height: 8),

            // TEXTO - GARANTIZADO PARA MOSTRARSE COMPLETO
            SizedBox(
              width: containerWidth - 5, // Usar casi todo el ancho disponible
              child: Text(
                titulo,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  color: isSelected ? const Color(0xFFAFC000) : Colors.black87,
                  height: 1.2,
                ),
                maxLines: 2,
                overflow: TextOverflow.visible, // IMPORTANTE: No cortar con puntos suspensivos
                softWrap: true,
              ),
            ),
          ],
        ),
      ),
    );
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
            onPressed: _cargarProductosAmor,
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
            'assets/animaciones/Empty Box.json',
            width: 110,
            height: 110,
            fit: BoxFit.contain,
          ),
          const SizedBox(height: 12),
          const Text(
            'No hay productos disponibles',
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

  Widget _buildImagenProducto(String imagenUrl) {
    final String urlFormateada = ApiService.formatearUrlImagen(imagenUrl);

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
          return Image.asset(
            'assets/images/florr1.png',
            fit: BoxFit.cover,
          );
        },
      );
    }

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

  // TARJETA DE PRODUCTO CORREGIDA - BOTÓN "VER DETALLES"
  Widget _buildProductoCard(int index) {
    final producto = productosFiltrados[index];
    const Color verdeLima = Color(0xFFAFC000);
    const Color morado = Color(0xFFC33A94);

    int originalIndex = productos.indexWhere((p) => p['id_articulo'] == producto['id_articulo']);
    bool esFavorito = originalIndex != -1 ? favoritos[originalIndex] : false;

    String? imagenUrl = producto['imagen'];
    final imagenValida = imagenUrl?.isNotEmpty == true ? imagenUrl! : 'assets/images/florr1.png';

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
          // IMAGEN CLICKEABLE PARA DETALLES
          GestureDetector(
            onTap: () => _abrirDetallesProducto(index),
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
              child: Container(
                width: double.infinity,
                height: 200,
                color: Colors.grey[100],
                child: _buildImagenProducto(imagenValida),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // NOMBRE CLICKEABLE PARA DETALLES
                GestureDetector(
                  onTap: () => _abrirDetallesProducto(index),
                  child: Text(
                    producto['nombre_articulo'] ?? 'Producto',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      height: 1.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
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
                        producto['precio_formateado'] ?? '\$${producto['precio'] ?? '0'} MXN',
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
                      onTap: () => _toggleFavorito(index),
                      child: Icon(
                        esFavorito ? Icons.favorite : Icons.favorite_border,
                        color: const Color(0xFFC33A94),
                        size: 20,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // BOTÓN CAMBIADO A "VER DETALLES"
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
                    onPressed: () => _abrirDetallesProducto(index), // Abre detalles
                    child: const Text(
                      'Ver detalles', // Texto cambiado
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

  double _calculateCardHeight({double? screenWidth}) {
    final contextScreenWidth = screenWidth ?? MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    if (contextScreenWidth > 600) { // TABLET
      return 380; // Más alto para tablet
    } else if (screenHeight < 600) {
      return 340;
    } else if (screenHeight < 700) {
      return 350;
    } else {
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
            // Header
            Container(
              margin: const EdgeInsets.all(8),
              padding: EdgeInsets.symmetric(
                horizontal: screenWidth < 340 ? 10 : 12,
                vertical: 10,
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
                      'Amor y Pasión',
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

            // Contenido principal
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 100),
                child: Column(
                  children: [
                    // Sección de búsqueda y subcategorías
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
                                hintText: 'Buscar en amor...',
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                prefixIcon: const Icon(Icons.search, color: Color(0xFFC33A94), size: 20),
                                hintStyle: const TextStyle(fontSize: 14),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // CONTENEDOR DE SUBCATEGORÍAS CON MÁS ALTURA
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final screenWidth = constraints.maxWidth;

                              // Altura más generosa para asegurar que el texto quepa
                              double containerHeight = screenWidth > 600 ? 150 : 125;

                              return Container(
                                height: containerHeight,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                child: ListView.builder(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: subcategoriasAmor.length,
                                  itemBuilder: (context, index) {
                                    return _buildSubcategoriaItemResponsive(
                                      subcategoriasAmor[index],
                                      index,
                                      screenWidth: screenWidth,
                                    );
                                  },
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    _filtroBar(),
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
                              '${subcategoriasAmor[_selectedSubCategoryIndex]} (${productosFiltrados.length})',
                              style: TextStyle(
                                color: const Color(0xFFAFC000),
                                fontSize: screenWidth < 340 ? 16 : 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          isLoading
                              ? const SizedBox(
                            height: 200,
                            child: Center(
                              child: CircularProgressIndicator(
                                color: Color(0xFFAFC000),
                                strokeWidth: 2,
                              ),
                            ),
                          )
                              : hasError
                              ? _buildErrorWidget()
                              : productosFiltrados.isEmpty
                              ? _buildEmptyWidget()
                              : LayoutBuilder(
                            builder: (context, constraints) {
                              final screenWidth = constraints.maxWidth;
                              final crossAxisCount = screenWidth > 600 ? 3 : 2; // 3 columnas en tablet, 2 en celular

                              return GridView.builder(
                                physics: const NeverScrollableScrollPhysics(),
                                shrinkWrap: true,
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: crossAxisCount,
                                  crossAxisSpacing: screenWidth > 600 ? 15 : 10,
                                  mainAxisSpacing: screenWidth > 600 ? 20 : 15,
                                  childAspectRatio: screenWidth > 600 ? 0.68 : 0.72,
                                  mainAxisExtent: _calculateCardHeight(screenWidth: screenWidth),
                                ),
                                itemCount: productosFiltrados.length,
                                itemBuilder: (context, index) => _buildProductoCard(index),
                              );
                            },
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

// (La clase DetallesFlorAmorPantalla se mantiene igual)
class DetallesFlorAmorPantalla extends StatefulWidget {
  final Map<String, dynamic> flor;
  final int idCliente;
  final bool esFavorito;
  final VoidCallback onFavoritoToggle;
  final Function(int) onAgregarCarrito;

  const DetallesFlorAmorPantalla({
    super.key,
    required this.flor,
    required this.idCliente,
    required this.esFavorito,
    required this.onFavoritoToggle,
    required this.onAgregarCarrito,
  });

  @override
  State<DetallesFlorAmorPantalla> createState() => _DetallesFlorAmorPantallaState();
}

class _DetallesFlorAmorPantallaState extends State<DetallesFlorAmorPantalla> {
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