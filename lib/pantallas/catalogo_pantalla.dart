import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:floreriaexpressapp/pantallas/favoritos_pantalla.dart';
import 'package:floreriaexpressapp/servicios/api_service.dart';
import 'package:cherry_toast/cherry_toast.dart';
import 'package:floreriaexpressapp/pantallas/inicio_pantalla_clientes.dart';
import 'package:lottie/lottie.dart';
import 'package:floreriaexpressapp/pantallas/menu_inferior.dart';
import 'package:floreriaexpressapp/pantallas/carrito_pantalla.dart';
import 'package:provider/provider.dart';
import 'package:floreriaexpressapp/servicios/carrito_service.dart';

class CatalogoPantalla extends StatefulWidget {
  final int idCliente;
  final String nombreUsuario;
  final String fotoPerfil;

  const CatalogoPantalla({
    super.key,
    required this.idCliente,
    required this.nombreUsuario,
    required this.fotoPerfil,
  });

  @override
  State<CatalogoPantalla> createState() => _CatalogoPantallaState();
}

class _CatalogoPantallaState extends State<CatalogoPantalla> {
  int _selectedCategoryIndex = 0;
  int _selectedSubCategoryIndex = 0;
  List<Map<String, dynamic>> productos = [];
  List<Map<String, dynamic>> productosFiltrados = [];
  List<bool> favoritos = [];
  bool isLoading = true;
  bool hasError = false;
  final TextEditingController _searchController = TextEditingController();
  String _filtroSeleccionado = 'Recomendado';

  // CATEGORÍAS COMPLETAS CON EVENTOS
  final Map<String, List<String>> categoriasSubcategorias = {
    'Regalos': ['Todos', 'Cumpleaños', 'Aniversario', 'Celebración'],
    'Amor': ['Todos', 'Rosas', 'Románticos', 'Lirios', 'Pasión'],
    'Eventos': ['Todos', 'Bodas', 'Aniversarios', 'Graduaciones'],
    'Despedidas': ['Todos', 'Coronas', 'Arreglos'],
  };

  // MAPEO DE IMÁGENES PARA CADA SUBCATEGORÍA
  final Map<String, String> subcategoriaImagenes = {
    // Regalos
    'Todos': 'assets/images/regalos.png',
    'Cumpleaños': 'assets/images/cumpleanos .png',
    'Aniversario': 'assets/images/aniversario.png',
    'Celebración': 'assets/images/celebracion.png',

    // Amor
    'Todos': 'assets/images/amor.png',
    'Rosas': 'assets/images/rosas.png',
    'Románticos': 'assets/images/romantico.png',
    'Lirios': 'assets/images/lirios.png',
    'Pasión': 'assets/images/pasion.png',

    // Eventos
    'Todos': 'assets/images/eventos.png',
    'Bodas': 'assets/images/boda.png',
    'Aniversarios': 'assets/images/aniversario-eventos.png',
    'Graduaciones': 'assets/images/graduacion.png',

    // Despedidas
    'Todos': 'assets/images/despedidas.png',
    'Coronas': 'assets/images/corona.png',
    'Arreglos': 'assets/images/arreglo_funebre.png',
  };

  // MAPEO CORREGIDO DE PRODUCTOS A CATEGORÍAS Y SUBCATEGORÍAS
  final Map<String, dynamic> productoMapeoCompleto = {
    'Ramo de Rosas Rojas': {'categoria': 'Amor', 'subcategorias': ['Rosas']},
    'Ramo Elegancia Roja': {'categoria': 'Amor', 'subcategorias': ['Románticos']},
    'Arreglo Esfera Pasión': {'categoria': 'Amor', 'subcategorias': ['Rosas']},
    'Bouquet Latido Apasionado': {'categoria': 'Amor', 'subcategorias': ['Románticos']},
    'Jarrón Pasión y Lirio': {'categoria': 'Amor', 'subcategorias': ['Lirios']},
    'Arreglo Múltiples Rosas': {'categoria': 'Amor', 'subcategorias': ['Románticos', 'Pasión', 'Rosas']},

    'Arreglo Aniversario Corazón': {'categoria': 'Regalos', 'subcategorias': ['Cumpleaños']},
    'Arreglo Cumpleaños Fiesta': {'categoria': 'Regalos', 'subcategorias': ['Cumpleaños']},
    'Cesta Floral Celebración': {'categoria': 'Regalos', 'subcategorias': ['Celebración']},
    'Mini Cesta Dulce': {'categoria': 'Regalos', 'subcategorias': ['Celebración']},
    'Ramo Explosión de Alegría': {'categoria': 'Regalos', 'subcategorias': ['Cumpleaños', 'Aniversario']},

    'Canasta Paz y Consuelo': {'categoria': 'Despedidas', 'subcategorias': ['Arreglos']},
    'Diseño Elevación Blanca': {'categoria': 'Despedidas', 'subcategorias': ['Arreglos']},
    'Centro de Paz Eterna': {'categoria': 'Despedidas', 'subcategorias': ['Arreglos']},
    'Ofrenda Recuerdo de Paz': {'categoria': 'Despedidas', 'subcategorias': ['Coronas']},
    'Corona Homenaje y Respeto': {'categoria': 'Despedidas', 'subcategorias': ['Coronas']},

    'Arreglo Cónico Éxito Radiante': {'categoria': 'Eventos', 'subcategorias': ['Graduaciones']},
    'Piramidal Alegría Vibrante': {'categoria': 'Eventos', 'subcategorias': ['Bodas', 'Graduaciones']},
    'Arreglo Fiesta Pasión y Luz': {'categoria': 'Eventos', 'subcategorias': ['Aniversarios']},
    'Arreglo Dulzura de Triunfo': {'categoria': 'Eventos', 'subcategorias': ['Graduaciones', 'Aniversarios', 'Bodas']},
    'Centro de Fiesta Abundancia': {'categoria': 'Eventos', 'subcategorias': ['Aniversarios']},
    'Cascada Floral Sol Naciente': {'categoria': 'Eventos', 'subcategorias': ['Aniversarios']},
    'Bajo Celebración Íntima': {'categoria': 'Eventos', 'subcategorias': ['Bodas']},
  };

  // MAPEO DE CATEGORÍAS DE BD A INTERFAZ
  final Map<String, String> categoriaBDaInterfaz = {
    'amor': 'Amor',
    'regalos': 'Regalos',
    'despedida': 'Despedidas',
    'eventos': 'Eventos',
  };

  @override
  void initState() {
    super.initState();
    _cargarCatalogo();
  }

  Future<void> _cargarCatalogo() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      hasError = false;
    });

    try {
      final data = await ApiService.obtenerArreglosDestacados(idCliente: widget.idCliente);

      if (mounted) {
        setState(() {
          productos = data;
          productosFiltrados = _filtrarProductos();
          favoritos = List.generate(productos.length, (i) => productos[i]['es_favorito'] ?? false);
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
        _mostrarError("No se pudo cargar el catálogo: $e");
      }
    }
  }

  List<Map<String, dynamic>> _filtrarProductos() {
    if (productos.isEmpty) return [];

    String categoriaActual = categoriasSubcategorias.keys.toList()[_selectedCategoryIndex];
    String subcategoriaActual = categoriasSubcategorias[categoriaActual]![_selectedSubCategoryIndex];

    List<Map<String, dynamic>> filtrados = [];

    for (var producto in productos) {
      String nombreProducto = producto['nombre_articulo'] ?? '';
      String categoriaBD = producto['categoria']?.toString().toLowerCase() ?? '';
      String categoriaProducto = categoriaBDaInterfaz[categoriaBD] ?? '';

      if (categoriaBD.isEmpty && productoMapeoCompleto.containsKey(nombreProducto)) {
        var mapeo = productoMapeoCompleto[nombreProducto] as Map<String, dynamic>;
        categoriaProducto = mapeo['categoria'] ?? '';
      }

      bool perteneceACategoria = categoriaProducto == categoriaActual;

      if (perteneceACategoria) {
        if (subcategoriaActual == 'Todos') {
          filtrados.add(producto);
        } else {
          bool perteneceASubcategoria = _perteneceASubcategoria(nombreProducto, subcategoriaActual);
          if (perteneceASubcategoria) {
            filtrados.add(producto);
          }
        }
      }
    }

    return _aplicarFiltrosAdicionales(filtrados);
  }

  bool _perteneceASubcategoria(String nombreProducto, String subcategoria) {
    if (productoMapeoCompleto.containsKey(nombreProducto)) {
      var mapeo = productoMapeoCompleto[nombreProducto] as Map<String, dynamic>;
      var subcategorias = mapeo['subcategorias'] as List<dynamic>;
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

  Future<void> _buscar(String query) async {
    if (query.trim().isEmpty) {
      _cargarCatalogo();
      return;
    }
    if (mounted) {
      setState(() {
        isLoading = true;
        hasError = false;
      });
    }
    try {
      final resultados = await ApiService.buscarProductos(query);

      if (mounted) {
        setState(() {
          productos = resultados;
          productosFiltrados = _filtrarProductos();
          favoritos = List.generate(productos.length, (i) => productos[i]['es_favorito'] ?? false);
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
      }
    }
  }

  Future<void> _toggleFavorito(int index) async {
    try {
      final idArticulo = productosFiltrados[index]['id_articulo'] as int;
      final response = await ApiService.toggleFavorito(
        idCliente: widget.idCliente,
        idArticulo: idArticulo,
      );

      if (response['success'] == true && mounted) {
        setState(() {
          int originalIndex = productos.indexWhere((p) => p['id_articulo'] == idArticulo);
          if (originalIndex != -1) {
            favoritos[originalIndex] = !favoritos[originalIndex];
          }
        });

        if (response['message']?.contains('agregado') == true ||
            response['message']?.contains('eliminado') == true) {
          _mostrarExito(response['message']!);
        }
      } else if (response['success'] == false && mounted) {
        _mostrarError(response['message'] ?? "Error al actualizar favoritos");
      }
    } catch (e) {
      if (mounted) {
        _mostrarError("Error de conexión al internet. Verifica tu conexión.");
      }
    }
  }

  Future<void> _agregarAlCarrito(int index, int cantidad) async {
    try {
      final idArticulo = productosFiltrados[index]['id_articulo'] as int;
      final response = await ApiService.agregarAlCarrito(
        idCliente: widget.idCliente,
        idArticulo: idArticulo,
        cantidad: cantidad,
      );

      if (response['success'] == true) {
        _mostrarExito("Producto añadido al carrito");

        // ✅ CORRECCIÓN: Actualizar el carrito de forma más robusta
        print('🔄 Solicitando actualización del carrito después de agregar producto');
        final carritoService = Provider.of<CarritoService>(context, listen: false);
        carritoService.solicitarActualizacion();

        // ✅ AGREGAR: Forzar una actualización adicional para asegurar
        await Future.delayed(const Duration(milliseconds: 500));
        carritoService.forzarActualizacion();

      } else {
        _mostrarError(response['message'] ?? "Error al agregar al carrito");
      }
    } catch (e) {
      _mostrarError("Error de conexión al internet. Verifica tu conexión.");
      print('❌ Error en _agregarAlCarrito: $e');
    }
  }

  Future<void> _comprarAhora(int index, int cantidad) async {
    try {
      final idArticulo = productosFiltrados[index]['id_articulo'] as int;
      final response = await ApiService.agregarAlCarrito(
        idCliente: widget.idCliente,
        idArticulo: idArticulo,
        cantidad: cantidad,
      );

      if (response['success'] == true) {
        final carritoService = Provider.of<CarritoService>(context, listen: false);
        carritoService.solicitarActualizacion();

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CarritoConMenuInferior(
              idCliente: widget.idCliente,
              nombreUsuario: widget.nombreUsuario,
              fotoPerfil: widget.fotoPerfil,
            ),
          ),
        );

        _mostrarExito("Producto agregado. Redirigiendo al carrito...");
      } else {
        _mostrarError(response['message'] ?? "Error al agregar al carrito");
      }
    } catch (e) {
      _mostrarError("Error de conexión al internet. Verifica tu conexión.");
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
      // ✅ OBTENER EL ID DEL ARTÍCULO CORRECTAMENTE
      final idArticulo = productosFiltrados[index]['id_articulo'] as int;

      print('🔍 Cargando detalles para producto ID: $idArticulo');

      final detalles = await ApiService.obtenerDetallesProducto(idArticulo);
      final favoritoResult = await ApiService.verificarFavorito(
        idCliente: widget.idCliente,
        idArticulo: idArticulo,
      );

      if (mounted) Navigator.pop(context);

      bool esFavorito = false;
      if (favoritoResult['success'] == true) {
        esFavorito = favoritoResult['es_favorito'] == true;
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
      print('❌ Error cargando detalles: $e');
      if (mounted) {
        Navigator.pop(context);
        _mostrarDetallesConDatosLocales(index, esFavorito: false);
        _mostrarError("Error de conexión al cargar detalles: $e");
      }
    }
  }

  void _mostrarDetallesProducto(Map<String, dynamic> producto, int index) {
    if (!mounted) return;

    // ✅ OBTENER EL ID DEL ARTÍCULO CORRECTAMENTE
    final idArticulo = productosFiltrados[index]['id_articulo'] as int;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _DetallesFlorPantalla(
        flor: producto,
        idCliente: widget.idCliente,
        esFavorito: producto['es_favorito'] ?? false,
        onFavoritoToggle: () async {
          try {
            final resultado = await ApiService.toggleFavorito(
              idCliente: widget.idCliente,
              idArticulo: idArticulo, // ✅ USAR LA VARIABLE CORRECTA
            );

            if (resultado['success'] == true && mounted) {
              setState(() {
                producto['es_favorito'] = !producto['es_favorito'];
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
            print('🛒 Agregando al carrito desde detalles - ID: $idArticulo, Cantidad: $cantidad');

            final resultado = await ApiService.agregarAlCarrito(
              idCliente: widget.idCliente,
              idArticulo: idArticulo,
              cantidad: cantidad,
            );

            print('📡 Respuesta del servidor: $resultado');

            if (resultado['success'] == true) {
              // ✅ CORRECCIÓN: Verificar si el widget todavía está montado ANTES de usar Provider
              if (mounted) {
                _mostrarExito("Producto agregado al carrito");

                // ✅ CORRECCIÓN: Usar un try-catch separado para el Provider
                try {
                  final carritoService = Provider.of<CarritoService>(context, listen: false);
                  carritoService.solicitarActualizacion();

                  // Usar un delay más corto y verificar mounted
                  await Future.delayed(const Duration(milliseconds: 200));

                  if (mounted) {
                    carritoService.forzarActualizacion();
                  }
                } catch (e) {
                  print('⚠️ Error actualizando carrito service: $e');
                  // No mostrar error al usuario, solo log
                }
              }
            } else {
              if (mounted) {
                _mostrarError(resultado['message'] ?? "Error al agregar al carrito");
              }
            }
          } catch (e) {
            print('❌ Error en onAgregarCarrito: $e');
            if (mounted) {
              _mostrarError("Error de conexión: $e");
            }
          }
        },
        onComprarAhora: (cantidad) async {
          try {
            print('🛒 Comprar ahora desde detalles - ID: $idArticulo, Cantidad: $cantidad');

            final resultado = await ApiService.agregarAlCarrito(
              idCliente: widget.idCliente,
              idArticulo: idArticulo, // ✅ USAR LA VARIABLE CORRECTA
              cantidad: cantidad,
            );

            print('📡 Respuesta del servidor: $resultado');

            if (resultado['success'] == true && mounted) {
              // ✅ ACTUALIZACIÓN ROBUSTA ANTES DE NAVEGAR
              final carritoService = Provider.of<CarritoService>(context, listen: false);
              carritoService.solicitarActualizacion();
              await Future.delayed(const Duration(milliseconds: 300));
              carritoService.forzarActualizacion();

              Navigator.pop(context);

              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CarritoConMenuInferior(
                    idCliente: widget.idCliente,
                    nombreUsuario: widget.nombreUsuario,
                    fotoPerfil: widget.fotoPerfil,
                  ),
                ),
              );

              _mostrarExito("Producto agregado. Redirigiendo al carrito...");
            } else if (mounted) {
              _mostrarError(resultado['message'] ?? "Error al agregar al carrito");
            }
          } catch (e) {
            print('❌ Error en onComprarAhora: $e');
            if (mounted) _mostrarError("Error de conexión: $e");
          }
        },
      ),
    );
  }

  void _mostrarDetallesConDatosLocales(int index, {bool esFavorito = false}) {
    if (!mounted) return;

    // ✅ OBTENER EL ID DEL ARTÍCULO CORRECTAMENTE
    final idArticulo = productosFiltrados[index]['id_articulo'] as int;

    Map<String, dynamic> productoLocal = {
      'id_articulo': idArticulo, // ✅ USAR LA VARIABLE CORRECTA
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

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        CherryToast.error(
          title: const Text("Error"),
          description: Text(mensaje),
          autoDismiss: true,
        ).show(context);
      }
    });
  }

  void _mostrarExito(String mensaje) {
    if (!mounted) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        CherryToast.success(
          title: const Text("¡Éxito!"),
          description: Text(mensaje),
          autoDismiss: true,
        ).show(context);
      }
    });
  }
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

  Widget _buildSubcategoriaItem(String titulo, int index) {
    bool isSelected = index == _selectedSubCategoryIndex;

    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;
        final isSmall = screenWidth < 360;
        final isVerySmall = screenWidth < 300;
        final isTablet = screenWidth > 600;

        double imageSize = isVerySmall ? 50 :
        isSmall ? 60 :
        isTablet ? 80 : 70;
        double fontSize = isVerySmall ? 10 :
        isSmall ? 11 :
        isTablet ? 14 : 12;

        String imagen = subcategoriaImagenes[titulo] ?? 'assets/images/florr1.png';

        return GestureDetector(
          onTap: () {
            setState(() {
              _selectedSubCategoryIndex = index;
            });
            _actualizarFiltros();
          },
          child: Container(
            margin: EdgeInsets.symmetric(horizontal: isVerySmall ? 4 : 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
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
                const SizedBox(height: 6),
                SizedBox(
                  width: imageSize + (isVerySmall ? 15 : 20),
                  child: Text(
                    titulo,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: fontSize,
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
          ),
        );
      },
    );
  }
  Widget _filtroBar() {
    final List<String> filtros = ['Recomendado', 'Más popular', 'Precio ↑', 'Precio ↓', 'Nombre'];

    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;
        final isSmall = screenWidth < 360;
        final isVerySmall = screenWidth < 300;

        double fontSize = isVerySmall ? 10 : (isSmall ? 11 : 12);
        double horizontalPadding = isVerySmall ? 8 : (isSmall ? 10 : 12);

        return Container(
          height: 40,
          margin: EdgeInsets.symmetric(horizontal: isVerySmall ? 6 : 8, vertical: 8),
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
                  padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 8),
                  margin: const EdgeInsets.symmetric(horizontal: 2),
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
                          fontSize: fontSize,
                          fontWeight: FontWeight.w600,
                          color: _filtroSeleccionado == filtro ? Colors.white : Colors.black87,
                        ),
                      ),
                      if (isPrecio) ...[
                        const SizedBox(width: 3),
                        Icon(
                          filtro == 'Precio ↑' ? Icons.arrow_upward : Icons.arrow_downward,
                          size: fontSize,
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
      },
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
            onPressed: _cargarCatalogo,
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
          // Imagen del producto - ahora es clickeable para abrir detalles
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
                // Nombre del producto - clickeable para abrir detalles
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
                // BOTÓN MODIFICADO: Ahora abre detalles en lugar de agregar al carrito directamente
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
                    onPressed: () => _abrirDetallesProducto(index), // Cambiado para abrir detalles
                    child: const Text(
                      'Ver detalles',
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

  @override
  Widget build(BuildContext context) {
    const Color verdeLima = Color(0xFFAFC000);
    const Color morado = Color(0xFFC33A94);

    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isVerySmallScreen = screenWidth < 340;
    final isSmallScreen = screenWidth < 360;
    final isTablet = screenWidth > 600;

    String categoriaActual = categoriasSubcategorias.keys.toList()[_selectedCategoryIndex];
    List<String> subcategoriasActuales = categoriasSubcategorias[categoriaActual]!;

    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F2),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Header ACTUALIZADO CON BOTONES FUNCIONALES
            Container(
              margin: const EdgeInsets.all(8),
              padding: EdgeInsets.symmetric(
                horizontal: isVerySmallScreen ? 12 : 15,
                vertical: 12,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [const Color(0xFFAFC000), const Color(0xFFC3D600)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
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
                  const SizedBox(width: 5),
                  const Expanded(
                    child: Text(
                      'Catálogo',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                    ),
                  ),
                  // BOTÓN DE CARRITO FUNCIONAL
                  _iconoCircular(Icons.shopping_cart, onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => CarritoConMenuInferior(
                          idCliente: widget.idCliente,
                          nombreUsuario: widget.nombreUsuario,
                          fotoPerfil: widget.fotoPerfil,
                        ),
                      ),
                    );
                  }),
                  const SizedBox(width: 6),
                  // BOTÓN DE FAVORITOS FUNCIONAL
                  _iconoCircular(Icons.favorite, onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => FavoritosConMenuInferior(
                          idCliente: widget.idCliente,
                          nombreUsuario: widget.nombreUsuario,
                          fotoPerfil: widget.fotoPerfil,
                        ),
                      ),
                    );
                  }),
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
                    // Sección de búsqueda y categorías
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
                                hintText: 'Buscar flores, arreglos...',
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                prefixIcon: const Icon(Icons.search, color: Color(0xFFC33A94), size: 20),
                                hintStyle: const TextStyle(fontSize: 14),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: List.generate(categoriasSubcategorias.keys.length, (index) {
                                bool isSelected = _selectedCategoryIndex == index;
                                return GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      _selectedCategoryIndex = index;
                                      _selectedSubCategoryIndex = 0;
                                    });
                                    _actualizarFiltros();
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 150),
                                    padding: EdgeInsets.symmetric(
                                        horizontal: isVerySmallScreen ? 12 : 16,
                                        vertical: 6
                                    ),
                                    margin: const EdgeInsets.symmetric(horizontal: 4),
                                    decoration: BoxDecoration(
                                      color: isSelected ? verdeLima : Colors.transparent,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      categoriasSubcategorias.keys.toList()[index],
                                      style: TextStyle(
                                        color: isSelected ? Colors.white : Colors.black87,
                                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                        fontSize: isVerySmallScreen ? 12 : 14,
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ),
                          const SizedBox(height: 10),

                          LayoutBuilder(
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
                                height: containerHeight, // ✅ ALTURA DINÁMICA
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                child: ListView.builder(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: subcategoriasActuales.length,
                                  itemBuilder: (context, index) {
                                    return Container(
                                      margin: EdgeInsets.symmetric(horizontal: isVerySmallPhone ? 4 : 6),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          // Contenedor de imagen circular
                                          Container(
                                            width: imageSize,
                                            height: imageSize,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: Colors.white,
                                              image: DecorationImage(
                                                image: AssetImage(
                                                    subcategoriaImagenes[subcategoriasActuales[index]] ??
                                                        'assets/images/florr1.png'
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
                                              border: _selectedSubCategoryIndex == index
                                                  ? Border.all(color: const Color(0xFFAFC000), width: 2)
                                                  : null,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          // Texto de la subcategoría
                                          SizedBox(
                                            width: imageSize + (isVerySmallPhone ? 15 : 20),
                                            child: Text(
                                              subcategoriasActuales[index],
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontSize: isVerySmallPhone ? 10 :
                                                isSmallPhone ? 11 :
                                                isTablet ? 14 : 12,
                                                fontWeight: FontWeight.w500,
                                                color: _selectedSubCategoryIndex == index
                                                    ? const Color(0xFFAFC000)
                                                    : Colors.black87,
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
                              'Productos de $categoriaActual (${productosFiltrados.length})',
                              style: TextStyle(
                                color: const Color(0xFFAFC000),
                                fontSize: isVerySmallScreen ? 16 : 18,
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
                              final crossAxisCount = constraints.maxWidth > 600 ? 3 : 2;
                              return GridView.builder(
                                physics: const NeverScrollableScrollPhysics(),
                                shrinkWrap: true,
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: crossAxisCount,
                                  crossAxisSpacing: 10,
                                  mainAxisSpacing: 15,
                                  childAspectRatio: 0.72,
                                  mainAxisExtent: _calculateCardHeight(),
                                ),
                                itemCount: productosFiltrados.length,
                                itemBuilder: (context, index) => _buildProductoCard(index),
                              );
                            },
                          ),
                        ],
                      ),
                    ),

                    // Espacio final para asegurar que no se corte el contenido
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

  // FUNCIÓN PARA CALCULAR ALTURA DINÁMICA DE LAS TARJETAS
  double _calculateCardHeight() {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth > 600;

    if (isTablet) {
      return 380;
    } else if (screenHeight < 600) {
      return 340;
    } else if (screenHeight < 700) {
      return 350;
    } else {
      return 360;
    }
  }
}

// (Las clases _DetallesFlorPantalla, CarritoConMenuInferior y FavoritosConMenuInferior
// se mantienen exactamente igual que en tu código original)

// CLASE DETALLES ACTUALIZADA CON COMPRAR AHORA FUNCIONAL
class _DetallesFlorPantalla extends StatefulWidget {
  final Map<String, dynamic> flor;
  final int idCliente;
  final bool esFavorito;
  final VoidCallback onFavoritoToggle;
  final Function(int) onAgregarCarrito;
  final Function(int) onComprarAhora;

  const _DetallesFlorPantalla({
    super.key,
    required this.flor,
    required this.idCliente,
    required this.esFavorito,
    required this.onFavoritoToggle,
    required this.onAgregarCarrito,
    required this.onComprarAhora,
  });

  @override
  State<_DetallesFlorPantalla> createState() => __DetallesFlorPantallaState();
}

class __DetallesFlorPantallaState extends State<_DetallesFlorPantalla> {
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
    final isTablet = screenWidth > 600;

    return Container(
      margin: const EdgeInsets.only(top: 50),
      child: DraggableScrollableSheet(
        initialChildSize: isTablet ? 0.85 : 0.92,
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

                        // BOTONES ACTUALIZADOS: Comprar ahora funcional
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () {
                                  widget.onComprarAhora(cantidad);
                                },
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

// CLASES WRAPPER PARA OTRAS PANTALLAS

class CarritoConMenuInferior extends StatefulWidget {
  final int idCliente;
  final String nombreUsuario;
  final String fotoPerfil;

  const CarritoConMenuInferior({
    super.key,
    required this.idCliente,
    required this.nombreUsuario,
    required this.fotoPerfil,
  });

  @override
  State<CarritoConMenuInferior> createState() => _CarritoConMenuInferiorState();
}

class _CarritoConMenuInferiorState extends State<CarritoConMenuInferior> {
  int _selectedIndex = 2;

  void _onItemTapped(int index) {
    if (index == _selectedIndex) return;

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
      body: CarritoPantalla(idCliente: widget.idCliente),
      bottomNavigationBar: MenuInferior(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
      ),
    );
  }
}

class FavoritosConMenuInferior extends StatefulWidget {
  final int idCliente;
  final String nombreUsuario;
  final String fotoPerfil;

  const FavoritosConMenuInferior({
    super.key,
    required this.idCliente,
    required this.nombreUsuario,
    required this.fotoPerfil,
  });

  @override
  State<FavoritosConMenuInferior> createState() => _FavoritosConMenuInferiorState();
}

class _FavoritosConMenuInferiorState extends State<FavoritosConMenuInferior> {
  int _selectedIndex = 1;

  void _onItemTapped(int index) {
    if (index == _selectedIndex) return;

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
      body: FavoritosPantalla(idCliente: widget.idCliente),
      bottomNavigationBar: MenuInferior(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
      ),
    );
  }
}