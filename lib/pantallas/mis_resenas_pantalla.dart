import 'package:cherry_toast/resources/arrays.dart';
import 'package:flutter/material.dart';
import 'package:floreriaexpressapp/pantallas/menu_inferior.dart';
import 'package:lottie/lottie.dart';
import 'package:floreriaexpressapp/servicios/api_service.dart';
import 'package:cherry_toast/cherry_toast.dart';

class MisResenasPantalla extends StatefulWidget {
  final int idCliente;

  const MisResenasPantalla({super.key, required this.idCliente});

  @override
  State<MisResenasPantalla> createState() => _MisResenasPantallaState();
}

class _MisResenasPantallaState extends State<MisResenasPantalla> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  List<Map<String, dynamic>> _resenas = [];
  bool _isLoading = true;
  bool _hasError = false;
  bool _datosCargados = false;

  @override
  void initState() {
    super.initState();
    if (!_datosCargados) {
      _cargarResenas();
    }
  }

  Future<void> _cargarResenas() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      print('🔄 Cargando reseñas para cliente: ${widget.idCliente}');

      // Obtener pedidos del historial que tengan reseñas
      final historial = await ApiService.obtenerHistorialPedidos(widget.idCliente);

      List<Map<String, dynamic>> resenasConDetalles = [];

      for (var pedido in historial) {
        final resultado = await ApiService.verificarCalificacionPedido(
            int.parse(pedido['id_pedido'].toString())
        );

        if (resultado['success'] == true && resultado['tiene_calificacion'] == true) {
          // Obtener detalles del producto para la reseña
          final detallesProducto = await _obtenerDetallesProductoResena(pedido);

          resenasConDetalles.add({
            'id_pedido': pedido['id_pedido'],
            'calificacion': resultado['calificacion'],
            'comentario': resultado['comentario'] ?? '',
            'fecha_resena': pedido['fecha_pedido'] ?? 'Fecha no disponible',
            ...detallesProducto,
          });
        }
      }

      if (mounted) {
        setState(() {
          _resenas = resenasConDetalles;
          _isLoading = false;
          _hasError = false;
          _datosCargados = true;
        });

        // Mostrar notificación si no hay reseñas
        if (resenasConDetalles.isEmpty) {
          CherryToast.info(
            title: const Text("Sin Reseñas"),
            description: const Text("Aún no has calificado ningún pedido"),
            animationType: AnimationType.fromTop,
            animationDuration: const Duration(milliseconds: 800),
            autoDismiss: true,
          ).show(context);
        }
      }

    } catch (e) {
      print('❌ Error cargando reseñas: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
        });

        CherryToast.error(
          title: const Text("Error"),
          description: const Text("No se pudieron cargar las reseñas"),
          animationType: AnimationType.fromTop,
          animationDuration: const Duration(milliseconds: 800),
          autoDismiss: true,
        ).show(context);
      }
    }
  }

  Future<Map<String, dynamic>> _obtenerDetallesProductoResena(Map<String, dynamic> pedido) async {
    try {
      final productos = pedido['productos'] ?? [];
      if (productos.isNotEmpty) {
        final primerProducto = productos[0];
        if (primerProducto is Map) {
          return {
            'nombre_producto': primerProducto['nombre'] ?? 'Producto',
            'imagen_producto': primerProducto['imagen'] ?? primerProducto['imagen_principal'] ?? 'assets/images/florr1.png',
            'nombre_floreria': pedido['nombre_floreria'] ?? 'Florería Express',
          };
        }
      }
    } catch (e) {
      print('❌ Error obteniendo detalles producto: $e');
    }

    // Datos por defecto
    return {
      'nombre_producto': 'Producto del pedido',
      'imagen_producto': 'assets/images/florr1.png',
      'nombre_floreria': 'Florería Express',
    };
  }

  void _onItemTapped(int index) {
    print('Índice seleccionado: $index');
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
            'Error al cargar reseñas',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Revisa tu conexión e intenta nuevamente',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _cargarResenas,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFAFC000),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
            ),
            child: const Text(
              'Reintentar',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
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
              'No tienes reseñas aún',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 10),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                'Tus reseñas aparecerán aquí después de calificar tus pedidos entregados',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey,
                ),
              ),
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context); // Regresar a Mis Pedidos
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFAFC000),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
              ),
              child: const Text(
                'Ir a Mis Pedidos',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResenaCard(int index) {
    final resena = _resenas[index];
    final int calificacion = resena['calificacion'] ?? 5;
    const Color verdeLima = Color(0xFFAFC000);
    const Color morado = Color(0xFFC33A94);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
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
            // 🔹 Fila superior con información del pedido
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Pedido #${resena['id_pedido']}",
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Color(0xFFC33A94),
                  ),
                ),
                Text(
                  _formatearFechaResena(resena['fecha_resena']),
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // 🔸 Información de la floreria
            Text(
              resena['nombre_floreria'] ?? 'Florería Express',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 12),

            // 🔹 Producto e imagen
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Imagen del producto
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: _buildImagenProducto(resena['imagen_producto']),
                  ),
                ),
                const SizedBox(width: 12),

                // Información del producto
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        resena['nombre_producto'] ?? 'Producto',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Colors.black87,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),

                      // 🔸 Calificación con estrellas
                      Row(
                        children: [
                          // Estrellas
                          Row(
                            children: List.generate(5, (starIndex) {
                              return Icon(
                                Icons.star,
                                color: starIndex < calificacion
                                    ? const Color(0xFFFFC107)
                                    : Colors.grey[300],
                                size: 18,
                              );
                            }),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '$calificacion.0',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 🔹 Comentario
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8F9FA),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey[200]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tu comentario:',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '"${resena['comentario']}"',
                    style: const TextStyle(
                      color: Colors.black54,
                      fontSize: 13,
                      height: 1.4,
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

  Widget _buildImagenProducto(String? imagenUrl) {
    if (imagenUrl == null || imagenUrl.isEmpty) {
      return Icon(Icons.local_florist, color: Colors.grey[400], size: 30);
    }

    final String urlFormateada = ApiService.formatearUrlImagen(imagenUrl);

    if (urlFormateada.startsWith('http')) {
      return Image.network(
        urlFormateada,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Icon(Icons.local_florist, color: Colors.grey[400], size: 30);
        },
      );
    }

    return Image.asset(
      urlFormateada,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return Icon(Icons.local_florist, color: Colors.grey[400], size: 30);
      },
    );
  }

  String _formatearFechaResena(String fecha) {
    if (fecha.isEmpty || fecha == 'Fecha no disponible') {
      return 'Fecha no disponible';
    }

    try {
      DateTime date;

      if (fecha.contains('T')) {
        date = DateTime.parse(fecha);
      } else if (fecha.contains('-')) {
        List<String> parts = fecha.split(' ');
        date = DateTime.parse(parts[0]);
      } else {
        return fecha;
      }

      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return fecha;
    }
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
      bottomNavigationBar: MenuInferior(
        currentIndex: 4,
        onTap: _onItemTapped,
      ),
    );
  }

  Widget _buildEncabezado() {
    return Container(
      height: 70,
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
              'Mis Reseñas',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
          ),
          // Indicador de cantidad de reseñas
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _resenas.length.toString(),
              style: const TextStyle(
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

  Widget _buildContenidoPrincipal() {
    return RefreshIndicator(
      onRefresh: _cargarResenas,
      color: const Color(0xFFAFC000),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildListaResenas(),
          ],
        ),
      ),
    );
  }

  Widget _buildListaResenas() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTituloSeccion(),
          const SizedBox(height: 16),
          _buildContenidoResenas(),
        ],
      ),
    );
  }

  Widget _buildTituloSeccion() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Text(
        'Tus reseñas (${_resenas.length})',
        style: const TextStyle(
          color: Color(0xFFAFC000),
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildContenidoResenas() {
    if (_isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: Column(
            children: [
              CircularProgressIndicator(color: Color(0xFFAFC000)),
              SizedBox(height: 16),
              Text(
                'Cargando tus reseñas...',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (_hasError) {
      return _buildErrorWidget();
    }
    if (_resenas.isEmpty) {
      return _buildEmptyWidget();
    }
    return Column(
      children: [
        ListView.builder(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemCount: _resenas.length,
          itemBuilder: (context, index) => _buildResenaCard(index),
        ),
        const SizedBox(height: 20),
        // Mensaje informativo
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFAFC000).withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFAFC000).withOpacity(0.3)),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline, color: Color(0xFFAFC000), size: 16),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Tus reseñas ayudan a mejorar nuestro servicio',
                  style: TextStyle(
                    color: Color(0xFFAFC000),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}