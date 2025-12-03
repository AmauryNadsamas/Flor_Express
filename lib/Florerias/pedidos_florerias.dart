import 'dart:math';
import 'package:floreriaexpressapp/Florerias/mas_florerias.dart';
import 'package:floreriaexpressapp/Florerias/notificaciones_florerias.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:floreriaexpressapp/servicios/api_service.dart';
import 'package:cherry_toast/cherry_toast.dart';
import 'package:cherry_toast/resources/arrays.dart';

const Color morado = Color(0xFFC33A94);
const Color verdeLima = Color(0xFFAFC000);
const Color grisClaro = Color(0xFFF5F5F5);

class PedidosFlorerias extends StatefulWidget {
  final int idFloreria;
  final int idUsuario;
  final String nombreFloreria;
  final String fotoPerfil;

  const PedidosFlorerias({
    super.key,
    required this.idFloreria,
    required this.idUsuario,
    required this.nombreFloreria,
    required this.fotoPerfil,
  });

  @override
  State<PedidosFlorerias> createState() => _PedidosFloreriasState();
}

class _PedidosFloreriasState extends State<PedidosFlorerias> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<dynamic> _pedidosDisponibles = [];
  List<dynamic> _misPedidos = [];
  List<dynamic> _pedidosFiltrados = [];
  bool _cargandoDisponibles = true;
  bool _cargandoMisPedidos = true;
  String _filtroEstado = 'Todos';
  final Map<int, String> _distanciasPedidos = {};

  final List<String> _filtros = ['Todos', 'Pendientes', 'En proceso', 'Completados'];

  // Métodos CherryToast
  void _mostrarExito(String mensaje) {
    CherryToast.success(
      title: const Text('¡Éxito!', style: TextStyle(fontWeight: FontWeight.bold)),
      description: Text(mensaje),
      animationType: AnimationType.fromTop,
      autoDismiss: true,
      displayCloseButton: false,
    ).show(context);
  }

  void _mostrarError(String mensaje) {
    CherryToast.error(
      title: const Text('Error', style: TextStyle(fontWeight: FontWeight.bold)),
      description: Text(mensaje),
      animationType: AnimationType.fromTop,
      autoDismiss: true,
      displayCloseButton: true,
    ).show(context);
  }

  void _mostrarInfo(String mensaje) {
    CherryToast.info(
      title: const Text('Información', style: TextStyle(fontWeight: FontWeight.bold)),
      description: Text(mensaje),
      animationType: AnimationType.fromTop,
      autoDismiss: true,
      displayCloseButton: false,
    ).show(context);
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _cargarPedidosDisponibles();
    _cargarMisPedidos();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _cargarPedidosDisponibles() async {
    try {
      setState(() {
        _cargandoDisponibles = true;
      });

      final response = await ApiService.obtenerPedidosDisponibles(widget.idFloreria);

      if (response['success'] == true && mounted) {
        setState(() {
          _pedidosDisponibles = response['pedidos'] ?? [];

          // Generar distancias consistentes
          for (var pedido in _pedidosDisponibles) {
            final idPedido = pedido['id_pedido'];
            if (!_distanciasPedidos.containsKey(idPedido)) {
              _distanciasPedidos[idPedido] = _generarDistanciaAleatoria();
            }
          }

          _cargandoDisponibles = false;
        });
      } else {
        if (mounted) {
          setState(() {
            _cargandoDisponibles = false;
          });
        }
        _mostrarError('Error al cargar pedidos disponibles');
      }
    } catch (e) {
      print('❌ Error cargando pedidos disponibles: $e');
      if (mounted) {
        setState(() {
          _cargandoDisponibles = false;
        });
      }
      _mostrarError('Error de conexión al cargar pedidos');
    }
  }

  Future<void> _cargarMisPedidos() async {
    try {
      setState(() {
        _cargandoMisPedidos = true;
      });

      final response = await ApiService.obtenerMisPedidosFloreria(widget.idFloreria);

      if (response['success'] == true && mounted) {
        List<dynamic> misPedidos = response['pedidos'] ?? [];

        // 🔥 CORRECCIÓN: Procesar las imágenes de MIS PEDIDOS
        for (var pedido in misPedidos) {
          if (pedido['detalles'] != null) {
            for (var detalle in pedido['detalles']) {
              // Asegurar que la imagen tenga la URL completa
              if (detalle['imagen_principal'] != null &&
                  !detalle['imagen_principal'].startsWith('http')) {

                // Construir URL completa si solo viene el path
                String imagenPath = detalle['imagen_principal'];
                if (imagenPath.startsWith('uploads/catalogo/')) {
                  detalle['imagen_principal'] =
                  'https://violet-bat-572358.hostingersite.com/flor_express/$imagenPath';
                }
              }

              // Debug para verificar
              print('🖼 MIS PEDIDOS - Producto: ${detalle['nombre_articulo']}');
              print('   URL Imagen: ${detalle['imagen_principal']}');
            }
          }
        }

        setState(() {
          _misPedidos = misPedidos;
          _aplicarFiltro('Todos');
          _cargandoMisPedidos = false;
        });

        print('✅ MIS Pedidos procesados: ${_misPedidos.length}');

      } else {
        if (mounted) {
          setState(() {
            _cargandoMisPedidos = false;
          });
        }
        print('❌ Error en respuesta MIS pedidos: ${response['message']}');
        _mostrarError('Error al cargar mis pedidos');
      }
    } catch (e) {
      print('❌ Error cargando MIS pedidos: $e');
      if (mounted) {
        setState(() {
          _cargandoMisPedidos = false;
        });
      }
      _mostrarError('Error de conexión al cargar mis pedidos');
    }
  }

  void _aplicarFiltro(String filtro) {
    setState(() {
      _filtroEstado = filtro;

      switch (filtro) {
        case 'Todos':
          _pedidosFiltrados = _misPedidos;
          break;
        case 'Pendientes':
          _pedidosFiltrados = _misPedidos.where((pedido) =>
          pedido['estado'] == 'confirmado' || pedido['estado'] == 'preparando').toList();
          break;
        case 'En proceso':
          _pedidosFiltrados = _misPedidos.where((pedido) =>
          pedido['estado'] == 'preparando' || pedido['estado'] == 'enviado').toList();
          break;
        case 'Completados':
          _pedidosFiltrados = _misPedidos.where((pedido) =>
          pedido['estado'] == 'entregado').toList();
          break;
        default:
          _pedidosFiltrados = _misPedidos;
      }
    });

  }

  Future<void> _actualizarEstadoPedido(int idPedido, String nuevoEstado, String nuevoEstadoRastreo) async {
    try {
      print('🔄 ACTUALIZANDO ESTADO PEDIDO:');
      print('   ID Pedido: $idPedido');
      print('   Nuevo Estado: $nuevoEstado');
      print('   Nuevo Estado Rastreo: $nuevoEstadoRastreo');

      final response = await ApiService.actualizarEstadoPedido(
        idPedido: idPedido,
        nuevoEstado: nuevoEstado,
        nuevoEstadoRastreo: nuevoEstadoRastreo,
      );

      print('📡 RESPUESTA SERVIDOR:');
      print('   Success: ${response['success']}');
      print('   Message: ${response['message']}');
      print('   Estado Actualizado: ${response['estado_actualizado']}');
      print('   Fecha Actualizada: ${response['fecha_actualizada']}');

      if (response['success'] == true && mounted) {
        _mostrarExito('Estado actualizado a: $nuevoEstadoRastreo');

        // Recargar los pedidos
        await _cargarMisPedidos();
      } else {
        _mostrarError(response['message'] ?? 'Error al actualizar el estado');
      }
    } catch (e) {
      print('❌ ERROR ACTUALIZANDO ESTADO: $e');
      _mostrarError('Error: $e');
    }
  }

  Future<void> _aceptarPedido(int idPedido) async {
    try {
      final response = await ApiService.aceptarPedido(idPedido, widget.idFloreria);

      if (response['success'] == true) {
        _mostrarExito(response['message'] ?? 'Pedido aceptado correctamente');

        // Actualizar ambas listas
        await _cargarPedidosDisponibles();
        await _cargarMisPedidos();
      } else {
        _mostrarError(response['message'] ?? 'Error al aceptar el pedido');
      }
    } catch (e) {
      _mostrarError('Error: $e');
    }
  }

  String _generarDistanciaAleatoria() {
    final random = Random();
    final distanciaMetros = random.nextInt(1401) + 100;
    if (distanciaMetros < 1000) {
      return '${distanciaMetros}m';
    } else {
      final distanciaKm = (distanciaMetros / 1000).toStringAsFixed(1);
      return '${distanciaKm}km';
    }
  }

  String _obtenerUrlImagenProducto(String? imagen) {
    if (imagen == null || imagen.isEmpty) {
      return 'assets/images/florr1.png';
    }

    if (imagen.startsWith('http')) {
      if (imagen.contains('uploads/catalogo/uploads/catalogo/')) {
        return imagen.replaceAll('uploads/catalogo/uploads/catalogo/', 'uploads/catalogo/');
      }
      return imagen;
    } else if (imagen.startsWith('assets/')) {
      return imagen;
    } else {
      return 'https://violet-bat-572358.hostingersite.com/flor_express/uploads/catalogo/$imagen';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: grisClaro,
      body: SafeArea(
        child: Column(
          children: [
            // AppBar personalizado - Mismo diseño que inicio
            Container(
              height: 65,
              margin: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFAFC000), const Color(0xFFC3D600)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Column(
                children: [
                  // Parte superior del AppBar
                  SizedBox(
                    height: kToolbarHeight,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Pedidos',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 24,
                            ),
                          ),
                          Row(
                            children: [
                              GestureDetector(
                                onTap: () {
                                  // Navegar a la pantalla de notificaciones
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (context) => NotificacionesFlorerias()),
                                  );
                                },
                                child: Container(
                                  width: 40,
                                  height: 40,
                                  padding: const EdgeInsets.all(6),
                                  decoration: const BoxDecoration(
                                    color: morado,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.notifications, color: Color(0xFFF2B9E2), size: 20),
                                ),
                              ),
                              const SizedBox(width: 10),
                              GestureDetector(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (context) => MasFlorerias(
                                      idFloreria: widget.idFloreria,
                                      idUsuario: widget.idUsuario,
                                      nombreFloreria: widget.nombreFloreria,
                                      fotoPerfil: widget.fotoPerfil,
                                    )),
                                  );
                                },
                                child: Container(
                                  width: 40,
                                  height: 40,
                                  padding: const EdgeInsets.all(6),
                                  decoration: const BoxDecoration(
                                    color: morado,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.person, color: Color(0xFFF2B9E2), size: 20),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // Tabs - Mejorado para responsividad
            Container(
              color: grisClaro,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(10),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicator: BoxDecoration(
                    color: verdeLima,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.grey[700],
                  dividerColor: Colors.transparent,
                  indicatorSize: TabBarIndicatorSize.tab,
                  tabs: const [
                    Tab(
                      child: Text(
                        'Pedidos disponibles',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14),
                      ),
                    ),
                    Tab(
                      child: Text(
                        'Mis Pedidos',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Contenido de los tabs
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  PedidosDisponiblesTab(
                    pedidos: _pedidosDisponibles,
                    cargando: _cargandoDisponibles,
                    distanciasPedidos: _distanciasPedidos,
                    onAceptarPedido: _aceptarPedido,
                    onActualizar: _cargarPedidosDisponibles,
                  ),
                  MisPedidosTab(
                    pedidos: _pedidosFiltrados,
                    cargando: _cargandoMisPedidos,
                    filtroActual: _filtroEstado,
                    filtros: _filtros,
                    onCambiarFiltro: _aplicarFiltro,
                    onActualizarEstado: _actualizarEstadoPedido,
                    onActualizar: _cargarMisPedidos,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PedidosDisponiblesTab extends StatelessWidget {
  final List<dynamic> pedidos;
  final bool cargando;
  final Map<int, String> distanciasPedidos;
  final Function(int) onAceptarPedido;
  final VoidCallback onActualizar;

  const PedidosDisponiblesTab({
    super.key,
    required this.pedidos,
    required this.cargando,
    required this.distanciasPedidos,
    required this.onAceptarPedido,
    required this.onActualizar,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Header con botón de actualizar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Pedidos disponibles',
                style: TextStyle(
                  color: morado,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              IconButton(
                onPressed: onActualizar,
                icon: const Icon(Icons.refresh),
                color: verdeLima,
              ),
            ],
          ),
        ),

        // Lista de pedidos
        Expanded(
          child: cargando
              ? const Center(child: CircularProgressIndicator(color: verdeLima))
              : pedidos.isEmpty
              ? _buildSinPedidos()
              : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: pedidos.length,
            itemBuilder: (context, index) {
              final pedido = pedidos[index];
              return _PedidoCardDisponible(
                pedido: pedido,
                distancia: distanciasPedidos[pedido['id_pedido']] ?? '1.2km',
                onAceptarPedido: onAceptarPedido,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSinPedidos() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(20),
        margin: const EdgeInsets.all(20),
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
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.inventory_2_outlined, size: 50, color: Colors.grey.shade400),
            const SizedBox(height: 10),
            Text(
              'No hay pedidos disponibles',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Los nuevos pedidos de tu municipio aparecerán aquí',
              style: TextStyle(
                color: Colors.grey.shade500,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _PedidoCardDisponible extends StatelessWidget {
  final Map<String, dynamic> pedido;
  final String distancia;
  final Function(int) onAceptarPedido;

  const _PedidoCardDisponible({
    required this.pedido,
    required this.distancia,
    required this.onAceptarPedido,
  });

  String _obtenerUrlImagenProducto(String? imagen) {
    if (imagen == null || imagen.isEmpty) {
      return 'https://violet-bat-572358.hostingersite.com/flor_express/assets/images/florr1.png';
    }

    // Si ya es una URL completa, devolverla tal cual
    if (imagen.startsWith('http')) {
      // Corregir URLs duplicadas
      if (imagen.contains('uploads/catalogo/uploads/catalogo/')) {
        return imagen.replaceAll('uploads/catalogo/uploads/catalogo/', 'uploads/catalogo/');
      }
      return imagen;
    }

    // Si es un path relativo, construir la URL completa
    if (imagen.startsWith('uploads/catalogo/')) {
      return 'https://violet-bat-572358.hostingersite.com/flor_express/$imagen';
    }

    // Si es un path de assets, construir la URL
    if (imagen.startsWith('assets/')) {
      return 'https://violet-bat-572358.hostingersite.com/flor_express/$imagen';
    }

    // Por defecto, asumir que es un archivo en uploads/catalogo/
    return 'https://violet-bat-572358.hostingersite.com/flor_express/uploads/catalogo/$imagen';
  }

  @override
  Widget build(BuildContext context) {
    final detalles = List<dynamic>.from(pedido['detalles'] ?? []);
    final direccion = pedido['direccion_completa'] ?? 'Dirección no disponible';
    final minutos = pedido['minutos_transcurridos'] ?? 0;

    String tiempoTexto = 'Hace un momento';
    if (minutos > 60) {
      final horas = (minutos / 60).floor();
      tiempoTexto = 'Hace $horas hora${horas > 1 ? 's' : ''}';
    } else if (minutos > 1) {
      tiempoTexto = 'Hace $minutos minutos';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade300,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Encabezado
          Row(
            children: [
              Icon(Icons.circle, size: 10, color: _obtenerColorEstado(pedido['estado'])),
              const SizedBox(width: 5),
              Text(
                '#FE-${pedido['id_pedido']}',
                style: const TextStyle(color: morado, fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const Spacer(),
              const Icon(Icons.location_on, size: 16, color: Colors.grey),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  direccion.length > 22 ? '${direccion.substring(0, 22)}...' : direccion,
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ),
              const SizedBox(width: 6),
              Image.asset(
                'assets/iconos/distancia-a-recorrer-entre-dos-puntos.png',
                width: 18,
                height: 18,
                color: Colors.grey,
              ),
              const SizedBox(width: 2),
              Text(
                distancia,
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Productos
          ...detalles.map((detalle) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: CachedNetworkImage(
                    imageUrl: _obtenerUrlImagenProducto(detalle['imagen_principal']),
                    width: 45,
                    height: 45,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      width: 45,
                      height: 45,
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.image, color: Colors.grey[400]),
                    ),
                    errorWidget: (context, url, error) => Container(
                      width: 45,
                      height: 45,
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.broken_image, color: Colors.grey[400]),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${detalle['nombre_articulo']} x${detalle['cantidad']}',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          )),

          const SizedBox(height: 10),

          // Total y tiempo
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total: \$${pedido['total']} MXN',
                style: const TextStyle(
                  color: morado,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              Text(
                tiempoTexto,
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 12,
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Botones
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton(
                onPressed: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (context) => DetallePedidoFlotante(
                      idPedido: pedido['id_pedido'],
                      onAceptarPedido: onAceptarPedido,
                      distancia: distancia,
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: morado),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                ),
                child: const Text(
                  'Ver detalles',
                  style: TextStyle(
                    color: morado,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () => onAceptarPedido(pedido['id_pedido']),
                style: ElevatedButton.styleFrom(
                  backgroundColor: verdeLima,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  elevation: 2,
                ),
                child: const Text(
                  'Aceptar pedido',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _obtenerColorEstado(String? estado) {
    switch (estado) {
      case 'pendiente':
        return Colors.orange;
      case 'confirmado':
        return Colors.blue;
      case 'preparando':
        return Colors.purple;
      case 'enviado':
        return Colors.green;
      case 'entregado':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }
}

class MisPedidosTab extends StatelessWidget {
  final List<dynamic> pedidos;
  final bool cargando;
  final String filtroActual;
  final List<String> filtros;
  final Function(String) onCambiarFiltro;
  final Function(int, String, String) onActualizarEstado;
  final VoidCallback onActualizar;

  const MisPedidosTab({
    super.key,
    required this.pedidos,
    required this.cargando,
    required this.filtroActual,
    required this.filtros,
    required this.onCambiarFiltro,
    required this.onActualizarEstado,
    required this.onActualizar,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Filtros responsivos
        Container(
          margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: grisClaro,
            borderRadius: BorderRadius.circular(20),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: filtros.map((filtro) {
                final bool activo = filtro == filtroActual;
                return GestureDetector(
                  onTap: () => onCambiarFiltro(filtro),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: activo ? verdeLima : Colors.grey[300],
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      filtro,
                      style: TextStyle(
                        color: activo ? Colors.white : Colors.grey,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),

        // Header
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Mis pedidos (${pedidos.length})',
                style: const TextStyle(
                  color: morado,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              IconButton(
                onPressed: onActualizar,
                icon: const Icon(Icons.refresh),
                color: verdeLima,
              ),
            ],
          ),
        ),

        // Lista de pedidos
        Expanded(
          child: cargando
              ? const Center(child: CircularProgressIndicator(color: verdeLima))
              : pedidos.isEmpty
              ? _buildSinPedidos()
              : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: pedidos.length,
            itemBuilder: (context, index) {
              final pedido = pedidos[index];
              return _PedidoCardMio(
                pedido: pedido,
                onActualizarEstado: onActualizarEstado,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSinPedidos() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(20),
        margin: const EdgeInsets.all(20),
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
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.shopping_bag_outlined, size: 50, color: Colors.grey.shade400),
            const SizedBox(height: 10),
            Text(
              'No hay pedidos en $filtroActual',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Los pedidos que aceptes aparecerán aquí',
              style: TextStyle(
                color: Colors.grey.shade500,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _PedidoCardMio extends StatelessWidget {
  final Map<String, dynamic> pedido;
  final Function(int, String, String) onActualizarEstado;

  const _PedidoCardMio({
    required this.pedido,
    required this.onActualizarEstado,
  });

  String _obtenerUrlImagenProducto(String? imagen) {
    if (imagen == null || imagen.isEmpty) {
      return 'assets/images/florr1.png';
    }
    if (imagen.startsWith('http')) {
      if (imagen.contains('uploads/catalogo/uploads/catalogo/')) {
        return imagen.replaceAll('uploads/catalogo/uploads/catalogo/', 'uploads/catalogo/');
      }
      return imagen;
    } else if (imagen.startsWith('assets/')) {
      return imagen;
    } else {
      return 'https://violet-bat-572358.hostingersite.com/flor_express/uploads/catalogo/$imagen';
    }
  }

  String _obtenerTextoEstado(String? estado) {
    switch (estado) {
      case 'pendiente':
        return 'Pendiente';
      case 'confirmado':
        return 'Confirmado';
      case 'preparando':
        return 'Preparando';
      case 'enviado':
        return 'Enviado';
      case 'entregado':
        return 'Entregado';
      default:
        return 'Pendiente';
    }
  }

  String _obtenerSiguienteEstado(String estadoActual) {
    switch (estadoActual) {
      case 'confirmado':
        return 'preparando';  // Comienza preparación
      case 'preparando':
        return 'enviado';     // Lo toma repartidor
      case 'enviado':
        return 'entregado';   // Se entrega al cliente
      default:
        return estadoActual;
    }
  }

  String _obtenerSiguienteEstadoRastreo(String estadoRastreoActual) {
    switch (estadoRastreoActual) {
      case 'Aceptado':
        return 'Preparando';  // La floreria comienza a preparar
      case 'Preparando':
        return 'En camino';   // El repartidor lo recoge
      case 'En camino':
        return 'Entregado';   // Se entrega al cliente
      default:
        return estadoRastreoActual;
    }
  }

  String _obtenerTextoBoton(String estadoActual) {
    switch (estadoActual) {
      case 'confirmado':
        return 'Comenzar preparación';
      case 'preparando':
        return 'Marcar como enviado';
      case 'enviado':
        return 'Marcar como entregado';
      default:
        return 'Actualizar estado';
    }
  }

  bool _puedeActualizarEstado(String estadoActual) {
    return estadoActual != 'entregado' && estadoActual != 'cancelado';
  }

  String _formatearFecha(String? fecha) {
    if (fecha == null) return 'Fecha no disponible';
    try {
      final dateTime = DateTime.parse(fecha);
      return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return 'Fecha inválida';
    }
  }

  @override
  Widget build(BuildContext context) {
    final detalles = List<dynamic>.from(pedido['detalles'] ?? []);
    final fechaAceptado = pedido['fecha_aceptado'];
    final estado = pedido['estado'] ?? 'pendiente';
    final estadoRastreo = pedido['estado_rastreo'] ?? 'Aceptado';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade300,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Encabezado
          Row(
            children: [
              Text(
                '#FE-${pedido['id_pedido']}',
                style: const TextStyle(color: morado, fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const Spacer(),
              Text(_formatearFecha(fechaAceptado), style: const TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(width: 4),
              Icon(
                estado == 'entregado' ? Icons.check_circle : Icons.pending,
                color: estado == 'entregado' ? verdeLima : Colors.orange,
                size: 18,
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Estado actual
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: _obtenerColorEstado(estado).withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${_obtenerTextoEstado(estado)} - $estadoRastreo',
              style: TextStyle(
                color: _obtenerColorEstado(estado),
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Productos - CORREGIDO: Ahora muestra las imágenes correctamente
          ...detalles.map((detalle) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: CachedNetworkImage(
                    imageUrl: _obtenerUrlImagenProducto(detalle['imagen_principal']),
                    width: 45,
                    height: 45,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      width: 45,
                      height: 45,
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.image, color: Colors.grey[400]),
                    ),
                    errorWidget: (context, url, error) => Container(
                      width: 45,
                      height: 45,
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.broken_image, color: Colors.grey[400]),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${detalle['nombre_articulo']} x${detalle['cantidad']}',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          )),

          const SizedBox(height: 10),

          // Total
          Text(
            'Total: \$${pedido['total']} MXN',
            style: const TextStyle(
              color: morado,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),

          const SizedBox(height: 10),

          // Botones
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (_puedeActualizarEstado(estado))
                ElevatedButton(
                  onPressed: () {
                    final nuevoEstado = _obtenerSiguienteEstado(estado);
                    final nuevoEstadoRastreo = _obtenerSiguienteEstadoRastreo(estadoRastreo);
                    onActualizarEstado(pedido['id_pedido'], nuevoEstado, nuevoEstadoRastreo);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: verdeLima,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  ),
                  child: Text(
                    _obtenerTextoBoton(estado),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (context) => DetallePedidoFlotante(
                      idPedido: pedido['id_pedido'],
                      onAceptarPedido: (id) {}, // No necesario en mis pedidos
                      distancia: '1.2km',
                      esMisPedidos: true,
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: morado),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                ),
                child: const Text(
                  'Ver detalles',
                  style: TextStyle(
                    color: morado,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _obtenerColorEstado(String? estado) {
    switch (estado) {
      case 'pendiente':
        return Colors.orange;
      case 'confirmado':
        return Colors.blue;
      case 'preparando':
        return Colors.purple;
      case 'enviado':
        return Colors.green;
      case 'entregado':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }
}

// 🔹 PANTALLA FLOTANTE AL 60% - Mismo diseño que en inicio
class DetallePedidoFlotante extends StatefulWidget {
  final int idPedido;
  final Function(int) onAceptarPedido;
  final String distancia;
  final bool esMisPedidos;

  const DetallePedidoFlotante({
    super.key,
    required this.idPedido,
    required this.onAceptarPedido,
    required this.distancia,
    this.esMisPedidos = false,
  });

  @override
  State<DetallePedidoFlotante> createState() => _DetallePedidoFlotanteState();
}

class _DetallePedidoFlotanteState extends State<DetallePedidoFlotante> {
  Map<String, dynamic>? _pedidoCompleto;
  List<dynamic> _detalles = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargarDetallesPedido();
  }

  Future<void> _cargarDetallesPedido() async {
    try {
      final response = await ApiService.obtenerDetallesPedido(widget.idPedido);

      if (response['success'] == true && mounted) {
        setState(() {
          _pedidoCompleto = response['pedido'];
          _detalles = List<dynamic>.from(response['detalles'] ?? []);
          _cargando = false;
        });
      } else {
        if (mounted) {
          setState(() {
            _cargando = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _cargando = false;
        });
      }
    }
  }

  String _obtenerUrlImagenProducto(String? imagen) {
    if (imagen == null || imagen.isEmpty) {
      return 'assets/images/florr1.png';
    }
    if (imagen.startsWith('http')) {
      if (imagen.contains('uploads/catalogo/uploads/catalogo/')) {
        return imagen.replaceAll('uploads/catalogo/uploads/catalogo/', 'uploads/catalogo/');
      }
      return imagen;
    } else if (imagen.startsWith('assets/')) {
      return imagen;
    } else {
      return 'https://violet-bat-572358.hostingersite.com/flor_express/uploads/catalogo/$imagen';
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      height: screenHeight * 0.6,
      margin: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Barra superior para arrastrar
          Container(
            margin: const EdgeInsets.only(top: 10, bottom: 5),
            width: 40,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.grey[400],
              borderRadius: BorderRadius.circular(5),
            ),
          ),

          // Encabezado fijo
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 3,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const SizedBox(width: 40),
                const Expanded(
                  child: Center(
                    child: Text(
                      'Detalles del pedido',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, size: 24),
                ),
              ],
            ),
          ),

          // Contenido
          Expanded(
            child: _cargando
                ? const Center(child: CircularProgressIndicator(color: verdeLima))
                : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Información del pedido
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '#FE-${_pedidoCompleto!['id_pedido']}',
                              style: const TextStyle(
                                color: morado,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: _obtenerColorEstado(_pedidoCompleto!['estado']).withOpacity(0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                _pedidoCompleto!['estado']?.toString().toUpperCase() ?? 'PENDIENTE',
                                style: TextStyle(
                                  color: _obtenerColorEstado(_pedidoCompleto!['estado']),
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Total: \$${_pedidoCompleto!['total']} MXN',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: morado,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              _obtenerTiempoTranscurrido(),
                              style: const TextStyle(color: Colors.grey, fontSize: 12),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Información del cliente
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Información del cliente',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.grey.shade300),
                              ),
                              child: Row(
                                children: [
                                  Image.asset(
                                    'assets/iconos/distancia-a-recorrer-entre-dos-puntos.png',
                                    width: 14,
                                    height: 14,
                                    color: Colors.grey,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    widget.distancia,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Icon(Icons.person, size: 16, color: Colors.grey),
                            const SizedBox(width: 8),
                            Text(
                              _pedidoCompleto!['nombre_receptor'] ??
                                  _pedidoCompleto!['nombre_cliente'] ?? 'Cliente',
                              style: const TextStyle(fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.location_on, size: 16, color: Colors.grey),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _pedidoCompleto!['direccion_completa'] ?? 'Dirección no disponible',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (_pedidoCompleto!['telefono_receptor'] != null && _pedidoCompleto!['telefono_receptor'].toString().isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(Icons.phone, size: 16, color: Colors.grey),
                              const SizedBox(width: 8),
                              Text(
                                _pedidoCompleto!['telefono_receptor'] ?? '',
                                style: const TextStyle(fontSize: 13),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Productos
                  const Text(
                    'Productos:',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 10),

                  if (_detalles.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Center(
                        child: Text(
                          'No hay productos en este pedido',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    )
                  else
                    ..._detalles.map((detalle) => Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: CachedNetworkImage(
                              imageUrl: _obtenerUrlImagenProducto(detalle['imagen_principal']),
                              width: 70,
                              height: 70,
                              fit: BoxFit.cover,
                              placeholder: (context, url) => Container(
                                width: 70,
                                height: 70,
                                decoration: BoxDecoration(
                                  color: Colors.grey[200],
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(Icons.image, color: Colors.grey[400]),
                              ),
                              errorWidget: (context, url, error) => Container(
                                width: 70,
                                height: 70,
                                decoration: BoxDecoration(
                                  color: Colors.grey[200],
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(Icons.broken_image, color: Colors.grey[400]),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${detalle['nombre_articulo']} x${detalle['cantidad']}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                if (detalle['mensaje_tarjeta'] != null && detalle['mensaje_tarjeta'].toString().isNotEmpty)
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Mensaje:',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '"${detalle['mensaje_tarjeta']}"',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey,
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                    ],
                                  ),
                                const SizedBox(height: 6),
                                Text(
                                  'Subtotal: \$${detalle['subtotal']} MXN',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: morado,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )),

                  const SizedBox(height: 30),

                  // Botones inferiores (solo mostrar en pedidos disponibles)
                  if (!widget.esMisPedidos)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: morado,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                            child: const Text(
                              'Rechazar',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              widget.onAceptarPedido(widget.idPedido);
                              Navigator.pop(context);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: verdeLima,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                            child: const Text(
                              'Aceptar pedido',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _obtenerColorEstado(String? estado) {
    switch (estado) {
      case 'pendiente':
        return Colors.orange;
      case 'confirmado':
        return Colors.blue;
      case 'preparando':
        return Colors.purple;
      case 'enviado':
        return Colors.green;
      case 'entregado':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  String _obtenerTiempoTranscurrido() {
    final minutos = _pedidoCompleto?['minutos_transcurridos'] ?? 0;

    if (minutos > 60) {
      final horas = (minutos / 60).floor();
      return 'Hace $horas hora${horas > 1 ? 's' : ''}';
    } else if (minutos > 1) {
      return 'Hace $minutos minutos';
    } else {
      return 'Hace un momento';
    }
  }
}