import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:cherry_toast/cherry_toast.dart';
import 'package:lottie/lottie.dart';
import 'package:floreriaexpressapp/servicios/api_service.dart';
import 'package:floreriaexpressapp/pantallas/catalogo_pantalla.dart';
import 'package:floreriaexpressapp/pantallas/carrito_pantalla.dart';
import 'package:floreriaexpressapp/pantallas/mis_pedidos_pantalla.dart';
import 'package:floreriaexpressapp/pantallas/mas_pantalla.dart';
import 'package:floreriaexpressapp/pantallas/menu_inferior.dart';
import 'package:floreriaexpressapp/pantallas/amor_pantalla.dart';
import 'package:floreriaexpressapp/pantallas/despedida_pantalla.dart';
import 'package:floreriaexpressapp/pantallas/eventos_pantalla.dart';
import 'package:floreriaexpressapp/pantallas/categoria_pantalla.dart';
import 'package:floreriaexpressapp/servicios/carrito_service.dart';
import 'package:provider/provider.dart';

const Color verdeLima = Color(0xFFAFC000);

class InicioPantallaClientes extends StatefulWidget {
  final String nombreUsuario;
  final String fotoPerfil;
  final int idCliente;
  final int initialTabIndex;

  const InicioPantallaClientes({
    super.key,
    required this.nombreUsuario,
    required this.fotoPerfil,
    required this.idCliente,
    this.initialTabIndex = 0,
  });

  @override
  State<InicioPantallaClientes> createState() => _InicioPantallaClientesState();
}

class _InicioPantallaClientesState extends State<InicioPantallaClientes> {
  int _selectedIndex = 0;
  late final List<Widget> _pantallas;
  late CarritoService _carritoService;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialTabIndex;
    _carritoService = CarritoService();
    _inicializarPantallas();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _carritoService = Provider.of<CarritoService>(context, listen: false);
  }

  void _inicializarPantallas() {
    _pantallas = [
      _ContenidoInicio(
        nombreUsuario: widget.nombreUsuario,
        fotoPerfil: widget.fotoPerfil,
        idCliente: widget.idCliente,
      ),
      CatalogoPantalla(
        idCliente: widget.idCliente,
        nombreUsuario: widget.nombreUsuario,
        fotoPerfil: widget.fotoPerfil,
      ),
      CarritoPantalla(idCliente: widget.idCliente),
      MisPedidosPantalla(idCliente: widget.idCliente),
      MasPantalla(
        idCliente: widget.idCliente,
        nombreUsuario: widget.nombreUsuario,
        fotoPerfil: widget.fotoPerfil,
      ),
    ];
  }

  void _onItemTapped(int index) {
    print('🎯 Navegando a índice: $index');

    if (index == _selectedIndex) return; // Evitar navegación redundante

    if (index == 2) {
      print('🛒 Forzando actualización del carrito...');
      _carritoService.forzarActualizacion();
    }

    // Navegar a la misma pantalla pero con el nuevo índice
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
      body: IndexedStack(
        index: _selectedIndex,
        children: _pantallas,
      ),
      bottomNavigationBar: MenuInferior(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
      ),
    );
  }
}

class _ContenidoInicio extends StatefulWidget {
  final String nombreUsuario;
  final String fotoPerfil;
  final int idCliente;

  const _ContenidoInicio({
    required this.nombreUsuario,
    required this.fotoPerfil,
    required this.idCliente,
  });

  @override
  State<_ContenidoInicio> createState() => __ContenidoInicioState();
}

class __ContenidoInicioState extends State<_ContenidoInicio> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  List<Map<String, dynamic>> flores = [];
  List<bool> favoritos = [];
  bool isLoading = true;
  bool hasError = false;
  bool _datosCargados = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (!_datosCargados) {
      _cargarDatos();
    }
  }

  Future<void> _cargarDatos() async {
    if (isLoading && flores.isNotEmpty) return;

    setState(() {
      isLoading = true;
      hasError = false;
    });

    try {
      print('🔄 Cargando datos para cliente: ${widget.idCliente}');
      final data = await ApiService.obtenerArreglosDestacados(idCliente: widget.idCliente);
      print('📦 Datos recibidos: ${data.length} elementos');

      setState(() {
        flores = data;
        favoritos = List.generate(flores.length, (i) => flores[i]['es_favorito'] ?? false);
        isLoading = false;
        hasError = false;
        _datosCargados = true;
      });

      print('✅ Datos cargados exitosamente');
    } catch (e) {
      setState(() {
        isLoading = false;
        hasError = true;
      });
      print('❌ Error cargando datos: $e');
    }
  }

  Future<void> _buscar(String query) async {
    if (query.trim().isEmpty) {
      _cargarDatos();
      return;
    }
    setState(() {
      isLoading = true;
      hasError = false;
    });

    try {
      final resultados = await ApiService.buscarProductos(query);
      setState(() {
        flores = resultados;
        favoritos = List.generate(flores.length, (_) => false);
        isLoading = false;
        hasError = false;
      });
    } catch (e) {
      setState(() {
        isLoading = false;
        hasError = true;
      });
      print('Error buscando: $e');
    }
  }

  Future<void> _toggleFavorito(int index) async {
    try {
      final idArticulo = flores[index]['id_articulo'] as int;
      final response = await ApiService.toggleFavorito(
        idCliente: widget.idCliente,
        idArticulo: idArticulo,
      );

      if (response['success'] == true) {
        setState(() {
          favoritos[index] = !favoritos[index];
          flores[index]['es_favorito'] = favoritos[index];
        });
        CherryToast.success(
          title: const Text("¡Listo!"),
          description: Text(favoritos[index] ? "Agregado a favoritos" : "Eliminado de favoritos"),
        ).show(context);
      } else {
        CherryToast.error(title: const Text("Error"), description: Text(response['message'])).show(context);
      }
    } catch (e) {
      CherryToast.error(title: const Text("Error"), description: const Text("Error de conexión")).show(context);
    }
  }

  Future<void> _agregarAlCarrito(int index, int cantidad) async {
    try {
      final idArticulo = flores[index]['id_articulo'] as int;
      final response = await ApiService.agregarAlCarrito(
        idCliente: widget.idCliente,
        idArticulo: idArticulo,
        cantidad: cantidad,
      );

      if (response['success'] == true) {
        CherryToast.success(
          title: const Text("¡Agregado!"),
          description: const Text("Producto añadido al carrito"),
        ).show(context);

        print('🔄 Solicitando actualización del carrito después de agregar producto');
        final carritoService = Provider.of<CarritoService>(context, listen: false);
        carritoService.solicitarActualizacion();
      } else {
        CherryToast.error(
            title: const Text("Error"),
            description: Text(response['message'] ?? "Error al agregar al carrito")
        ).show(context);
      }
    } catch (e) {
      CherryToast.error(
          title: const Text("Error"),
          description: const Text("Error de conexión al internet. Verifica tu conexión.")
      ).show(context);
    }
  }

  // NUEVO MÉTODO: Función para comprar ahora
  Future<void> _comprarAhora(int index, int cantidad) async {
    try {
      final idArticulo = flores[index]['id_articulo'] as int;
      final response = await ApiService.agregarAlCarrito(
        idCliente: widget.idCliente,
        idArticulo: idArticulo,
        cantidad: cantidad,
      );

      if (response['success'] == true) {
        // Navegar directamente al carrito después de agregar
        final carritoService = Provider.of<CarritoService>(context, listen: false);
        carritoService.solicitarActualizacion();

        // Navegar a la pantalla del carrito CON LOS DATOS REALES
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

        CherryToast.success(
          title: const Text("¡Producto agregado!"),
          description: const Text("Redirigiendo al carrito..."),
        ).show(context);
      } else {
        CherryToast.error(
            title: const Text("Error"),
            description: Text(response['message'] ?? "Error al agregar al carrito")
        ).show(context);
      }
    } catch (e) {
      CherryToast.error(
          title: const Text("Error"),
          description: const Text("Error de conexión al internet. Verifica tu conexión.")
      ).show(context);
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

  ImageProvider _obtenerImagenPerfil() {
    if (widget.fotoPerfil.startsWith('http')) {
      return NetworkImage(widget.fotoPerfil);
    } else if (widget.fotoPerfil.startsWith('assets/')) {
      return AssetImage(widget.fotoPerfil);
    } else {
      return const AssetImage('assets/images/usuario.jpg');
    }
  }

  // BOTONES FUNCIONALES EN EL HEADER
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

  Widget _categoriaImagen(String imgPath, String texto, LinearGradient gradiente, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        decoration: BoxDecoration(
          gradient: gradiente,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: gradiente.colors.first.withOpacity(0.3),
              blurRadius: 5,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(imgPath, width: 22, height: 22, color: Colors.white),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                texto,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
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
            onPressed: _cargarDatos,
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

  Widget _florCard({
    required String imagen,
    required String nombre,
    required String descripcion,
    required String precio,
    required bool esFavorito,
    required VoidCallback onFavoritoToggle,
    required int index,
  }) {
    return GestureDetector(
      onTap: () {
        // CORRECCIÓN: Abrir detalles al tocar la tarjeta completa
        _mostrarDetallesProducto(context, {
          'imagen': imagen,
          'nombre_articulo': nombre,
          'descripcion': descripcion,
          'precio_formateado': precio,
          'es_favorito': esFavorito,
          'id_articulo': flores[index]['id_articulo'],
        }, index);
      },
      child: Container(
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
            // Imagen con altura fija de 200
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
              child: Container(
                width: double.infinity,
                height: 200,
                color: Colors.grey[100],
                child: _buildImagenProducto(imagen.isNotEmpty ? imagen : 'assets/images/florr1.png'),
              ),
            ),
            // Contenido de la tarjeta
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nombre,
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
                    descripcion,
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
                          precio,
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
                        onTap: onFavoritoToggle,
                        child: Icon(
                          esFavorito ? Icons.favorite : Icons.favorite_border,
                          color: const Color(0xFFC33A94),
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
                      onPressed: () {
                        // CORRECCIÓN: Abrir detalles al presionar el botón
                        _mostrarDetallesProducto(context, {
                          'imagen': imagen,
                          'nombre_articulo': nombre,
                          'descripcion': descripcion,
                          'precio_formateado': precio,
                          'es_favorito': esFavorito,
                          'id_articulo': flores[index]['id_articulo'],
                        }, index);
                      },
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 360;

    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F2),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Header CON BOTONES FUNCIONALES
            Container(
              margin: const EdgeInsets.all(10),
              padding: EdgeInsets.symmetric(
                horizontal: isSmallScreen ? 12 : 15,
                vertical: 10,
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
                    color: const Color(0xFFAFC000).withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: isSmallScreen ? 22 : 25,
                    backgroundImage: widget.fotoPerfil.startsWith('http')
                        ? CachedNetworkImageProvider(widget.fotoPerfil) as ImageProvider
                        : _obtenerImagenPerfil(),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.nombreUsuario,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: isSmallScreen ? 16 : 18,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  // BOTÓN DE NOTIFICACIONES FUNCIONAL
                  _iconoCircular(Icons.notifications, onPressed: () {
                    _mostrarExito("Notificaciones - Próximamente");
                  }),
                  const SizedBox(width: 8),
                  // BOTÓN DE PERFIL FUNCIONAL - CON DATOS REALES
                  _iconoCircular(Icons.account_circle, onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => MasConMenuInferior(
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
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.symmetric(horizontal: 10),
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
                          // Barra de búsqueda
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(25),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 6,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: TextField(
                              controller: _searchController,
                              onChanged: _buscar,
                              decoration: InputDecoration(
                                hintText: 'Buscar flores, arreglos...',
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                prefixIcon: const Icon(Icons.search, color: Color(0xFFC33A94)),
                              ),
                            ),
                          ),

                          const SizedBox(height: 16),

                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 4),
                            child: Text(
                              '¿Qué te gustaría comprar hoy?',
                              style: TextStyle(
                                color: Color(0xFFAFC000),
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),

                          const SizedBox(height: 12),

                          // Categorías CON BOTONES FUNCIONALES - CON DATOS REALES
                          GridView.count(
                            physics: const NeverScrollableScrollPhysics(),
                            shrinkWrap: true,
                            crossAxisCount: 2,
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8,
                            childAspectRatio: isSmallScreen ? 3.0 : 3.2,
                            children: [
                              _categoriaImagen(
                                'assets/iconos/regalo.png',
                                'Regalos',
                                const LinearGradient(
                                  colors: [Color(0xffc3d600), Color(0xFFAFC000)],
                                ),
                                    () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => CategoriaConMenuInferior(
                                        idCliente: widget.idCliente,
                                        categoria: 'Regalos',
                                        nombreUsuario: widget.nombreUsuario,
                                        fotoPerfil: widget.fotoPerfil,
                                      ),
                                    ),
                                  );
                                },
                              ),
                              _categoriaImagen(
                                'assets/iconos/partido.png',
                                'Eventos',
                                const LinearGradient(
                                  colors: [Color(0xFF4256F4), Color(0xFF6A8CFF)],
                                ),
                                    () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => EventosConMenuInferior(
                                        idCliente: widget.idCliente,
                                        nombreUsuario: widget.nombreUsuario,
                                        fotoPerfil: widget.fotoPerfil,
                                      ),
                                    ),
                                  );
                                },
                              ),
                              _categoriaImagen(
                                'assets/iconos/silueta-en-forma-de-corazon.png',
                                'Amor',
                                const LinearGradient(
                                  colors: [Color(0xFFE53935), Color(0xFFFF6B6B)],
                                ),
                                    () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => AmorConMenuInferior(
                                        idCliente: widget.idCliente,
                                        nombreUsuario: widget.nombreUsuario,
                                        fotoPerfil: widget.fotoPerfil,
                                      ),
                                    ),
                                  );
                                },
                              ),
                              _categoriaImagen(
                                'assets/iconos/lazo-negro.png',
                                'Despedidas',
                                const LinearGradient(
                                  colors: [Color(0xFF2E2E2E), Color(0xFF555555)],
                                ),
                                    () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => DespedidasConMenuInferior(
                                        idCliente: widget.idCliente,
                                        nombreUsuario: widget.nombreUsuario,
                                        fotoPerfil: widget.fotoPerfil,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Sección de productos destacados
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.symmetric(horizontal: 10),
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
                            padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                            child: Text(
                              'Arreglos destacados',
                              style: TextStyle(
                                color: Color(0xFFAFC000),
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),

                          isLoading
                              ? const Center(child: CircularProgressIndicator(color: Color(0xFFAFC000)))
                              : hasError
                              ? _buildErrorWidget()
                              : flores.isEmpty
                              ? _buildEmptyWidget()
                              : GridView.builder(
                            physics: const NeverScrollableScrollPhysics(),
                            shrinkWrap: true,
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 15,
                              childAspectRatio: 0.72,
                              mainAxisExtent: _calculateCardHeight(),
                            ),
                            itemCount: flores.length,
                            itemBuilder: (context, index) {
                              final flor = flores[index];
                              return _florCard(
                                imagen: flor['imagen'] ?? 'assets/images/florr1.png',
                                nombre: flor['nombre_articulo'] ?? 'Sin nombre',
                                descripcion: flor['descripcion'] ?? 'Sin descripción',
                                precio: flor['precio_formateado'] ?? '\$0.00',
                                esFavorito: favoritos[index],
                                onFavoritoToggle: () => _toggleFavorito(index),
                                index: index,
                              );
                            },
                          ),
                        ],
                      ),
                    ),

                    // ESPACIO ADICIONAL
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

    if (screenHeight < 600) {
      return 340;
    } else if (screenHeight < 700) {
      return 350;
    } else {
      return 360;
    }
  }

  // MÉTODO ACTUALIZADO: Detalles de producto con el mismo estilo que catálogo
  void _mostrarDetallesProducto(BuildContext context, Map<String, dynamic> flor, int index) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _DetallesFlorPantalla(
        flor: flor,
        idCliente: widget.idCliente,
        esFavorito: favoritos[index],
        onFavoritoToggle: () => _toggleFavorito(index),
        onAgregarCarrito: (cant) => _agregarAlCarrito(index, cant),
        onComprarAhora: (cant) => _comprarAhora(index, cant),
      ),
    );
  }
}

// CLASE ACTUALIZADA: Mismo estilo que en catálogo con funcionalidad completa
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

                        // BOTONES ACTUALIZADOS: Comprar ahora funcional
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () {
                                  widget.onComprarAhora(cantidad);
                                  Navigator.pop(context);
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

// CLASES WRAPPER CON MENÚ INFERIOR PARA TODAS LAS PANTALLAS - ACTUALIZADAS CON DATOS REALES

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
  int _selectedIndex = 2; // Índice del carrito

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

class MasConMenuInferior extends StatefulWidget {
  final int idCliente;
  final String nombreUsuario;
  final String fotoPerfil;

  const MasConMenuInferior({
    super.key,
    required this.idCliente,
    required this.nombreUsuario,
    required this.fotoPerfil,
  });

  @override
  State<MasConMenuInferior> createState() => _MasConMenuInferiorState();
}

class _MasConMenuInferiorState extends State<MasConMenuInferior> {
  int _selectedIndex = 4; // Índice de Más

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
      body: MasPantalla(idCliente: widget.idCliente,
        nombreUsuario: widget.nombreUsuario,
        fotoPerfil: widget.fotoPerfil,),
      bottomNavigationBar: MenuInferior(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
      ),
    );
  }
}

class CategoriaConMenuInferior extends StatefulWidget {
  final int idCliente;
  final String categoria;
  final String nombreUsuario;
  final String fotoPerfil;

  const CategoriaConMenuInferior({
    super.key,
    required this.idCliente,
    required this.categoria,
    required this.nombreUsuario,
    required this.fotoPerfil,
  });

  @override
  State<CategoriaConMenuInferior> createState() => _CategoriaConMenuInferiorState();
}

class _CategoriaConMenuInferiorState extends State<CategoriaConMenuInferior> {
  int _selectedIndex = 1; // Índice del catálogo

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
      body: RegalosPantalla(idCliente: widget.idCliente),
      bottomNavigationBar: MenuInferior(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
      ),
    );
  }
}

class EventosConMenuInferior extends StatefulWidget {
  final int idCliente;
  final String nombreUsuario;
  final String fotoPerfil;

  const EventosConMenuInferior({
    super.key,
    required this.idCliente,
    required this.nombreUsuario,
    required this.fotoPerfil,
  });

  @override
  State<EventosConMenuInferior> createState() => _EventosConMenuInferiorState();
}

class _EventosConMenuInferiorState extends State<EventosConMenuInferior> {
  int _selectedIndex = 1; // Índice del catálogo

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
      body: EventosPantalla(idCliente: widget.idCliente),
      bottomNavigationBar: MenuInferior(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
      ),
    );
  }
}

class AmorConMenuInferior extends StatefulWidget {
  final int idCliente;
  final String nombreUsuario;
  final String fotoPerfil;

  const AmorConMenuInferior({
    super.key,
    required this.idCliente,
    required this.nombreUsuario,
    required this.fotoPerfil,
  });

  @override
  State<AmorConMenuInferior> createState() => _AmorConMenuInferiorState();
}

class _AmorConMenuInferiorState extends State<AmorConMenuInferior> {
  int _selectedIndex = 1; // Índice del catálogo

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
      body: AmorPantalla(idCliente: widget.idCliente),
      bottomNavigationBar: MenuInferior(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
      ),
    );
  }
}

class DespedidasConMenuInferior extends StatefulWidget {
  final int idCliente;
  final String nombreUsuario;
  final String fotoPerfil;

  const DespedidasConMenuInferior({
    super.key,
    required this.idCliente,
    required this.nombreUsuario,
    required this.fotoPerfil,
  });

  @override
  State<DespedidasConMenuInferior> createState() => _DespedidasConMenuInferiorState();
}

class _DespedidasConMenuInferiorState extends State<DespedidasConMenuInferior> {
  int _selectedIndex = 1; // Índice del catálogo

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
      body: DespedidasPantalla(idCliente: widget.idCliente),
      bottomNavigationBar: MenuInferior(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
      ),
    );
  }
}