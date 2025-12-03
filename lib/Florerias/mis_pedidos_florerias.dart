import 'package:floreriaexpressapp/Florerias/notificaciones_florerias.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:floreriaexpressapp/servicios/api_service.dart';
import 'package:floreriaexpressapp/Florerias/menu_inferior_florerias.dart';
import 'package:intl/intl.dart';
import 'package:cherry_toast/cherry_toast.dart';
import 'package:cherry_toast/resources/arrays.dart';

const Color morado = Color(0xFFC33A94);
const Color verdeLima = Color(0xFFAFC000);
const Color verdeLimaClaro = Color(0xFFE8F5A2);
const Color grisClaro = Color(0xFFF8F9FA);
const Color grisMedio = Color(0xFFE9ECEF);
const Color grisOscuro = Color(0xFF6C757D);

class MisPedidosFlorerias extends StatefulWidget {
  final int idFloreria;
  final int idUsuario;
  final String nombreFloreria;
  final String fotoPerfil;

  const MisPedidosFlorerias({
    super.key,
    required this.idFloreria,
    required this.idUsuario,
    required this.nombreFloreria,
    required this.fotoPerfil,
  });

  @override
  State<MisPedidosFlorerias> createState() => _MisPedidosFloreriasState();
}

class _MisPedidosFloreriasState extends State<MisPedidosFlorerias> {
  List<dynamic> _misPedidos = [];
  List<dynamic> _pedidosFiltrados = [];
  bool _cargando = true;
  bool _error = false;
  String _filtroEstado = 'Todos';
  final Map<String, int> _contadoresEstados = {
    'Todos': 0,
    'Pendientes': 0,
    'En proceso': 0,
    'Completados': 0,
  };

  final List<Map<String, dynamic>> _filtros = [
    {'valor': 'Todos', 'icono': Icons.all_inclusive, 'color': morado},
    {'valor': 'Pendientes', 'icono': Icons.pending_actions, 'color': Colors.orange},
    {'valor': 'En proceso', 'icono': Icons.autorenew, 'color': Colors.blue},
    {'valor': 'Completados', 'icono': Icons.check_circle, 'color': Colors.green},
  ];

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
    _cargarMisPedidos();
  }

  Future<void> _cargarMisPedidos() async {
    try {
      setState(() {
        _cargando = true;
        _error = false;
      });

      final response = await ApiService.obtenerMisPedidosFloreria(widget.idFloreria);

      if (response['success'] == true && mounted) {
        List<dynamic> misPedidos = response['pedidos'] ?? [];

        // Procesar las imágenes de MIS PEDIDOS
        for (var pedido in misPedidos) {
          if (pedido['detalles'] != null) {
            for (var detalle in pedido['detalles']) {
              if (detalle['imagen_principal'] != null &&
                  !detalle['imagen_principal'].startsWith('http')) {
                String imagenPath = detalle['imagen_principal'];
                if (imagenPath.startsWith('uploads/catalogo/')) {
                  detalle['imagen_principal'] =
                  'https://violet-bat-572358.hostingersite.com/flor_express/$imagenPath';
                }
              }
            }
          }
        }

        _actualizarContadoresEstados(misPedidos);

        setState(() {
          _misPedidos = misPedidos;
          _aplicarFiltro('Todos');
          _cargando = false;
        });

        print('✅ MIS Pedidos cargados: ${_misPedidos.length}');

      } else {
        if (mounted) {
          setState(() {
            _error = true;
            _cargando = false;
          });
        }
      }
    } catch (e) {
      print('❌ Error cargando MIS pedidos: $e');
      if (mounted) {
        setState(() {
          _error = true;
          _cargando = false;
        });
      }
    }
  }

  void _actualizarContadoresEstados(List<dynamic> pedidos) {
    _contadoresEstados['Todos'] = pedidos.length;
    _contadoresEstados['Pendientes'] = pedidos.where((pedido) =>
    pedido['estado'] == 'confirmado' || pedido['estado'] == 'preparando').length;
    _contadoresEstados['En proceso'] = pedidos.where((pedido) =>
    pedido['estado'] == 'preparando' || pedido['estado'] == 'enviado').length;
    _contadoresEstados['Completados'] = pedidos.where((pedido) =>
    pedido['estado'] == 'entregado').length;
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

  Color _obtenerColorEstado(String? estado) {
    if (estado == null) return Colors.grey;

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
      case 'cancelado':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Future<void> _actualizarEstadoPedido(int idPedido, String nuevoEstado, String nuevoEstadoRastreo) async {
    try {
      final response = await ApiService.actualizarEstadoPedido(
        idPedido: idPedido,
        nuevoEstado: nuevoEstado,
        nuevoEstadoRastreo: nuevoEstadoRastreo,
      );

      if (response['success'] == true && mounted) {
        _mostrarExito('Estado actualizado a: $nuevoEstadoRastreo');
        await _cargarMisPedidos();
      } else {
        _mostrarError(response['message'] ?? 'Error al actualizar el estado');
      }
    } catch (e) {
      _mostrarError('Error: $e');
    }
  }

  void _mostrarDialogoActualizacion(int idPedido, String estadoActual, String estadoRastreoActual) {
    final siguienteEstado = _obtenerSiguienteEstado(estadoActual);
    final siguienteEstadoRastreo = _obtenerSiguienteEstadoRastreo(estadoRastreoActual);
    final textoBoton = _obtenerTextoBoton(estadoActual);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white, // Fondo blanco
        title: const Text('Actualizar Estado del Pedido'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('¿Estás seguro de que quieres $textoBoton?'),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100, // Gris claro
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Row(
                children: [
                  Icon(Icons.arrow_forward, color: _obtenerColorEstado(estadoActual)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'De: $estadoRastreoActual',
                          style: TextStyle(
                            color: _obtenerColorEstado(estadoActual),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'A: $siguienteEstadoRastreo',
                          style: TextStyle(
                            color: _obtenerColorEstado(siguienteEstado),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(
              backgroundColor: const Color(0xFFC33A94), // Rosa fucsia
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            ),
            child: const Text(
              'Cancelar',
              style: TextStyle(color: Colors.white),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _actualizarEstadoPedido(idPedido, siguienteEstado, siguienteEstadoRastreo);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: verdeLima,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            ),
            child: const Text('Confirmar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  String _obtenerSiguienteEstado(String estadoActual) {
    switch (estadoActual) {
      case 'confirmado': return 'preparando';
      case 'preparando': return 'enviado';
      case 'enviado': return 'entregado';
      default: return estadoActual;
    }
  }

  String _obtenerSiguienteEstadoRastreo(String estadoRastreoActual) {
    switch (estadoRastreoActual) {
      case 'Aceptado': return 'Preparando';
      case 'Preparando': return 'En camino';
      case 'En camino': return 'Entregado';
      default: return estadoRastreoActual;
    }
  }

  String _obtenerTextoBoton(String estadoActual) {
    switch (estadoActual) {
      case 'confirmado': return 'comenzar la preparación';
      case 'preparando': return 'marcar como enviado';
      case 'enviado': return 'marcar como entregado';
      default: return 'actualizar estado';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: grisClaro,
      body: SafeArea(
        child: Column(
          children: [
            // Header Mejorado
            _buildHeader(),

            // Filtros Mejorados
            _buildFiltros(),

            // Resumen de Pedidos
            _buildResumenPedidos(),

            // Lista de Pedidos
            Expanded(
              child: _cargando
                  ? _buildCargando()
                  : _error
                  ? _buildError()
                  : _pedidosFiltrados.isEmpty
                  ? _buildSinPedidos()
                  : _buildListaPedidos(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      height: 70,
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [verdeLima,  Color(0xFFC3D600)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  child: const Icon(Icons.arrow_back,
                      color: Colors.white, size: 24),
                ),
              ),
              const SizedBox(width: 12), // Espacio entre flecha y texto
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    "Mis pedidos",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                  Text(
                    '${_misPedidos.length} pedidos totales',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Row(
            children: [
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => NotificacionesFlorerias(),
                    ),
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
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFiltros() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(8),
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
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _filtros.map((filtro) {
            final bool activo = filtro['valor'] == _filtroEstado;
            final int contador = _contadoresEstados[filtro['valor']] ?? 0;

            return GestureDetector(
              onTap: () => _aplicarFiltro(filtro['valor']),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: activo ? filtro['color'] : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: activo ? filtro['color'] : Colors.grey.shade300,
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      filtro['icono'],
                      size: 16,
                      color: activo ? Colors.white : filtro['color'],
                    ),
                    const SizedBox(width: 6),
                    Text(
                      filtro['valor'],
                      style: TextStyle(
                        color: activo ? Colors.white : filtro['color'],
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: activo ? Colors.white.withOpacity(0.3) : Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        contador.toString(),
                        style: TextStyle(
                          color: activo ? Colors.white : filtro['color'],
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildResumenPedidos() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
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
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildItemResumen('Total', _misPedidos.length, Icons.shopping_bag, morado),
          _buildItemResumen('Pendientes', _contadoresEstados['Pendientes']!, Icons.pending, Colors.orange),
          _buildItemResumen('En Proceso', _contadoresEstados['En proceso']!, Icons.autorenew, Colors.blue),
          _buildItemResumen('Completados', _contadoresEstados['Completados']!, Icons.check_circle, Colors.green),
        ],
      ),
    );
  }

  Widget _buildItemResumen(String titulo, int valor, IconData icono, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icono, color: color, size: 18),
        ),
        const SizedBox(height: 4),
        Text(
          valor.toString(),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          titulo,
          style: const TextStyle(
            fontSize: 12,
            color: grisOscuro,
          ),
        ),
      ],
    );
  }

  Widget _buildCargando() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: verdeLima),
          const SizedBox(height: 16),
          Text(
            'Cargando tus pedidos...',
            style: TextStyle(
              color: grisOscuro,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 60, color: Colors.red.shade300),
          const SizedBox(height: 16),
          const Text(
            'Error al cargar los pedidos',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.red,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Por favor, intenta de nuevo',
            style: TextStyle(color: grisOscuro),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _cargarMisPedidos,
            style: ElevatedButton.styleFrom(
              backgroundColor: verdeLima,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }

  Widget _buildSinPedidos() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.shopping_bag_outlined, size: 80, color: Colors.grey.shade400),
          const SizedBox(height: 20),
          Text(
            'No hay pedidos en $_filtroEstado',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: grisOscuro,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Los pedidos que aceptes aparecerán aquí',
            style: TextStyle(color: grisOscuro),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _cargarMisPedidos,
            style: ElevatedButton.styleFrom(
              backgroundColor: verdeLima,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.refresh),
            label: const Text('Actualizar'),
          ),
        ],
      ),
    );
  }

  Widget _buildListaPedidos() {
    return RefreshIndicator(
      onRefresh: _cargarMisPedidos,
      color: verdeLima,
      backgroundColor: Colors.white,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _pedidosFiltrados.length,
        itemBuilder: (context, index) {
          final pedido = _pedidosFiltrados[index];
          return _PedidoCardCompleto(
            pedido: pedido,
            onActualizarEstado: _mostrarDialogoActualizacion,
            onVerDetalles: () => _mostrarDetallesPedido(pedido),
          );
        },
      ),
    );
  }

  void _mostrarDetallesPedido(Map<String, dynamic> pedido) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DetallePedidoFlotanteCompleto(pedido: pedido),
    );
  }
}

class _PedidoCardCompleto extends StatelessWidget {
  final Map<String, dynamic> pedido;
  final Function(int, String, String) onActualizarEstado;
  final VoidCallback onVerDetalles;

  const _PedidoCardCompleto({
    required this.pedido,
    required this.onActualizarEstado,
    required this.onVerDetalles,
  });

  Color _obtenerColorEstado(String estado) {
    switch (estado) {
      case 'confirmado': return Colors.blue;
      case 'preparando': return Colors.purple;
      case 'enviado': return Colors.green;
      case 'entregado': return Colors.green;
      case 'cancelado': return Colors.red;
      default: return Colors.grey;
    }
  }

  String _obtenerUrlImagenProducto(String? imagen) {
    if (imagen == null || imagen.isEmpty) {
      return 'https://violet-bat-572358.hostingersite.com/flor_express/assets/images/florr1.png';
    }
    if (imagen.startsWith('http')) {
      if (imagen.contains('uploads/catalogo/uploads/catalogo/')) {
        return imagen.replaceAll('uploads/catalogo/uploads/catalogo/', 'uploads/catalogo/');
      }
      return imagen;
    } else if (imagen.startsWith('assets/')) {
      return 'https://violet-bat-572358.hostingersite.com/flor_express/$imagen';
    } else {
      return 'https://violet-bat-572358.hostingersite.com/flor_express/uploads/catalogo/$imagen';
    }
  }

  String _formatearFecha(String? fecha) {
    if (fecha == null) return 'Fecha no disponible';
    try {
      final dateTime = DateTime.parse(fecha);
      return DateFormat('dd/MM/yyyy HH:mm').format(dateTime);
    } catch (e) {
      return 'Fecha inválida';
    }
  }

  String _obtenerTextoEstado(String estado) {
    switch (estado) {
      case 'confirmado': return 'Confirmado';
      case 'preparando': return 'Preparando';
      case 'enviado': return 'Enviado';
      case 'entregado': return 'Entregado';
      default: return 'Pendiente';
    }
  }

  bool _puedeActualizarEstado(String estado) {
    return estado != 'entregado' && estado != 'cancelado';
  }

  @override
  Widget build(BuildContext context) {
    final detalles = List<dynamic>.from(pedido['detalles'] ?? []);
    final estado = pedido['estado'] ?? 'pendiente';
    final estadoRastreo = pedido['estado_rastreo'] ?? 'Aceptado';
    final fechaAceptado = pedido['fecha_aceptado'];

    // Determinar si mostrar el icono de carrito (solo para estado "enviado")
    final bool mostrarIconoCarrito = estado == 'enviado';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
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
      ),
      child: Column(
        children: [
          // Header del pedido
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '#FE-${pedido['id_pedido']}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: morado,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatearFecha(fechaAceptado),
                        style: const TextStyle(
                          fontSize: 12,
                          color: grisOscuro,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _obtenerColorEstado(estado),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _obtenerTextoEstado(estado),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Contenido del pedido
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Estado de rastreo
                Row(
                  children: [
                    if (mostrarIconoCarrito)
                      Icon(Icons.local_shipping, size: 16, color: _obtenerColorEstado(estado))
                    else
                      Icon(Icons.inventory_2, size: 16, color: _obtenerColorEstado(estado)),
                    const SizedBox(width: 8),
                    Text(
                      estadoRastreo,
                      style: TextStyle(
                        color: _obtenerColorEstado(estado),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Productos
                ...detalles.map((detalle) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: CachedNetworkImage(
                          imageUrl: _obtenerUrlImagenProducto(detalle['imagen_principal']),
                          width: 60,
                          height: 60,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: grisMedio,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(Icons.image, color: Colors.grey.shade400),
                          ),
                          errorWidget: (context, url, error) => Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: grisMedio,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(Icons.broken_image, color: Colors.grey.shade400),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              detalle['nombre_articulo'],
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Cantidad: ${detalle['cantidad']}',
                              style: const TextStyle(
                                color: grisOscuro,
                                fontSize: 12,
                              ),
                            ),
                            if (detalle['mensaje_tarjeta'] != null && detalle['mensaje_tarjeta'].toString().isNotEmpty)
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 2),
                                  Text(
                                    '"${detalle['mensaje_tarjeta']}"',
                                    style: const TextStyle(
                                      color: grisOscuro,
                                      fontSize: 11,
                                      fontStyle: FontStyle.italic,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                      Text(
                        '\$${detalle['subtotal']}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: morado,
                        ),
                      ),
                    ],
                  ),
                )),

                const SizedBox(height: 8),

                // Total
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total del pedido:',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '\$${pedido['total']} MXN',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: morado,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Botones de acción
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(20),
                bottomRight: Radius.circular(20),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onVerDetalles,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: morado,
                      side: const BorderSide(color: morado),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    icon: const Icon(Icons.remove_red_eye, size: 16),
                    label: const Text('Ver Detalles', style: TextStyle(fontSize: 13)),
                  ),
                ),
                const SizedBox(width: 10),
                if (_puedeActualizarEstado(estado))
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => onActualizarEstado(
                        pedido['id_pedido'],
                        estado,
                        estadoRastreo,
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: verdeLima,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                      icon: const Icon(Icons.update, size: 16),
                      label: const Text('Actualizar', style: TextStyle(fontSize: 13)),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DetallePedidoFlotanteCompleto extends StatelessWidget {
  final Map<String, dynamic> pedido;

  const DetallePedidoFlotanteCompleto({super.key, required this.pedido});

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

  String _formatearFecha(String? fecha) {
    if (fecha == null) return 'No disponible';
    try {
      final dateTime = DateTime.parse(fecha);
      return DateFormat('dd/MM/yyyy HH:mm').format(dateTime);
    } catch (e) {
      return 'Fecha inválida';
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final detalles = List<dynamic>.from(pedido['detalles'] ?? []);

    return Container(
      height: screenHeight * 0.85,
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
                      'Detalles Completos del Pedido',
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
            child: SingleChildScrollView(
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
                              '#FE-${pedido['id_pedido']}',
                              style: const TextStyle(
                                color: morado,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: _obtenerColorEstado(pedido['estado']).withOpacity(0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                pedido['estado']?.toString().toUpperCase() ?? 'PENDIENTE',
                                style: TextStyle(
                                  color: _obtenerColorEstado(pedido['estado']),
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
                              'Total: \$${pedido['total']} MXN',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: morado,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              _formatearFecha(pedido['fecha_aceptado']),
                              style: const TextStyle(color: Colors.grey, fontSize: 12),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Text(
                              pedido['estado_rastreo'] ?? 'Aceptado',
                              style: TextStyle(
                                color: _obtenerColorEstado(pedido['estado']),
                                fontWeight: FontWeight.w600,
                              ),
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
                        const Text(
                          'Información del cliente',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Icon(Icons.person, size: 16, color: Colors.grey),
                            const SizedBox(width: 8),
                            Text(
                              pedido['nombre_receptor'] ?? pedido['nombre_cliente'] ?? 'Cliente',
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
                                    pedido['direccion_completa'] ?? 'Dirección no disponible',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (pedido['telefono_receptor'] != null && pedido['telefono_receptor'].toString().isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(Icons.phone, size: 16, color: Colors.grey),
                              const SizedBox(width: 8),
                              Text(
                                pedido['telefono_receptor'] ?? '',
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

                  if (detalles.isEmpty)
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
                    ...detalles.map((detalle) => Container(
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
                                  'Precio unitario: \$${detalle['precio_unitario']}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey,
                                  ),
                                ),
                                const SizedBox(height: 4),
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
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}