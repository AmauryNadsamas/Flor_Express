import 'package:flutter/material.dart';
import 'package:floreriaexpressapp/pantallas/menu_inferior.dart';
import 'package:lottie/lottie.dart';
import 'package:cherry_toast/cherry_toast.dart';
import 'package:cherry_toast/resources/arrays.dart';
import 'package:floreriaexpressapp/servicios/api_service.dart';
import 'package:timeago/timeago.dart' as timeago;

class NotificacionesPantalla extends StatefulWidget {
  final int idCliente;
  const NotificacionesPantalla({super.key, required this.idCliente});

  @override
  State<NotificacionesPantalla> createState() => _NotificacionesPantallaState();
}

class _NotificacionesPantallaState extends State<NotificacionesPantalla> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  List<Map<String, dynamic>> _notificaciones = [];
  bool _isLoading = true;
  bool _hasError = false;
  bool _datosCargados = false;
  int? _idUsuario;

  @override
  void initState() {
    super.initState();
    if (!_datosCargados) {
      _obtenerIdUsuarioYCargarNotificaciones();
    }
  }

  Future<void> _obtenerIdUsuarioYCargarNotificaciones() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      print('🔄 Obteniendo id_usuario para cliente: ${widget.idCliente}');

      _idUsuario = await ApiService.obtenerIdUsuarioDesdeCliente(widget.idCliente);

      if (_idUsuario == null) {
        throw Exception('No se pudo obtener el id_usuario para este cliente');
      }

      print('✅ id_usuario obtenido: $_idUsuario');
      await _cargarNotificaciones();

    } catch (e) {
      print('❌ Error obteniendo id_usuario: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
        });

        WidgetsBinding.instance.addPostFrameCallback((_) {
          CherryToast.error(
            title: const Text("Error"),
            description: const Text("No se pudo cargar la información del usuario"),
            animationType: AnimationType.fromTop,
            animationDuration: const Duration(milliseconds: 800),
            autoDismiss: true,
          ).show(context);
        });
      }
    }
  }

  Future<void> _cargarNotificaciones() async {
    if (!mounted || _idUsuario == null) return;

    try {
      print('🔄 Cargando notificaciones para usuario: $_idUsuario');

      final notificaciones = await ApiService.obtenerNotificaciones(_idUsuario!);

      print('📨 Notificaciones recibidas del servidor: ${notificaciones.length}');

      if (mounted) {
        List<Map<String, dynamic>> notificacionesMapeadas = [];

        for (var notif in notificaciones) {
          try {
            final notificacionMapeada = _mapearNotificacionBD(notif);
            notificacionesMapeadas.add(notificacionMapeada);
          } catch (e) {
            print('❌ Error mapeando notificación: $e');
          }
        }

        setState(() {
          _notificaciones = notificacionesMapeadas;
          _isLoading = false;
          _hasError = false;
          _datosCargados = true;
        });

        if (notificacionesMapeadas.isEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            CherryToast.info(
              title: const Text("Sin Notificaciones"),
              description: const Text("No tienes notificaciones por el momento"),
              animationType: AnimationType.fromTop,
              animationDuration: const Duration(milliseconds: 800),
              autoDismiss: true,
            ).show(context);
          });
        }
      }

    } catch (e) {
      print('❌ Error cargando notificaciones: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
        });

        WidgetsBinding.instance.addPostFrameCallback((_) {
          CherryToast.error(
            title: const Text("Error"),
            description: const Text("No se pudieron cargar las notificaciones"),
            animationType: AnimationType.fromTop,
            animationDuration: const Duration(milliseconds: 800),
            autoDismiss: true,
          ).show(context);
        });
      }
    }
  }

  Map<String, dynamic> _mapearNotificacionBD(Map<String, dynamic> notifBD) {
    try {
      final String tipo = notifBD['tipo']?.toString() ?? 'sistema';
      final String titulo = notifBD['titulo']?.toString() ?? 'Notificación';
      final String mensaje = notifBD['mensaje']?.toString() ?? '';

      bool leido = false;
      final dynamic leidoValue = notifBD['leido'];
      if (leidoValue != null) {
        if (leidoValue is int) {
          leido = leidoValue == 1;
        } else if (leidoValue is bool) {
          leido = leidoValue;
        } else if (leidoValue is String) {
          leido = leidoValue == '1' || leidoValue.toLowerCase() == 'true';
        }
      }

      final String fechaStr = notifBD['fecha']?.toString() ?? '';

      IconData icono;
      Color color;

      switch (tipo) {
        case 'pedido':
          icono = Icons.inventory_2_outlined;
          color = const Color(0xFF4CAF50);
          break;
        case 'mensaje':
          icono = Icons.chat_outlined;
          color = const Color(0xFF2196F3);
          break;
        case 'pago':
          icono = Icons.payment_outlined;
          color = const Color(0xFFFF9800);
          break;
        case 'sistema':
        default:
          icono = Icons.notifications_outlined;
          color = const Color(0xFFC33A94);
          break;
      }

      String tiempo = 'Reciente';
      if (fechaStr.isNotEmpty) {
        try {
          final fecha = DateTime.parse(fechaStr);
          tiempo = timeago.format(fecha, locale: 'es');
        } catch (e) {
          tiempo = fechaStr;
        }
      }

      final dynamic idNotificacion = notifBD['id_notificacion'];
      int id = 0;
      if (idNotificacion != null) {
        if (idNotificacion is int) {
          id = idNotificacion;
        } else if (idNotificacion is String) {
          id = int.tryParse(idNotificacion) ?? 0;
        } else if (idNotificacion is double) {
          id = idNotificacion.toInt();
        }
      }

      return {
        'id': id,
        'tipo': tipo,
        'titulo': titulo,
        'descripcion': mensaje,
        'tiempo': tiempo,
        'icono': icono,
        'color': color,
        'leido': leido,
        'fecha_original': fechaStr,
      };
    } catch (e) {
      print('❌ Error crítico en _mapearNotificacionBD: $e');
      return {
        'id': 0,
        'tipo': 'sistema',
        'titulo': 'Error',
        'descripcion': 'No se pudo cargar esta notificación',
        'tiempo': 'Reciente',
        'icono': Icons.error_outline,
        'color': Colors.red,
        'leido': true,
        'fecha_original': '',
      };
    }
  }

  void _limpiarTodas() {
    if (_notificaciones.isEmpty || _idUsuario == null) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          "Limpiar Notificaciones",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFFAFC000),
          ),
        ),
        content: const Text(
          "¿Estás seguro de que quieres eliminar todas las notificaciones?",
          style: TextStyle(color: Colors.black54),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              "Cancelar",
              style: TextStyle(color: Colors.grey),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _limpiarNotificacionesBD();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFC33A94),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              "Limpiar",
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _limpiarNotificacionesBD() async {
    try {
      if (_idUsuario == null) return;

      final resultado = await ApiService.limpiarTodasNotificaciones(_idUsuario!);

      if (resultado['success'] == true) {
        setState(() {
          _notificaciones.clear();
        });

        CherryToast.success(
          title: const Text("Notificaciones Limpiadas"),
          description: const Text("Todas las notificaciones han sido eliminadas"),
          animationType: AnimationType.fromTop,
          autoDismiss: true,
        ).show(context);
      } else {
        CherryToast.error(
          title: const Text("Error"),
          description: Text(resultado['message'] ?? "No se pudieron eliminar las notificaciones"),
          animationType: AnimationType.fromTop,
          autoDismiss: true,
        ).show(context);
      }
    } catch (e) {
      CherryToast.error(
        title: const Text("Error"),
        description: const Text("Error al limpiar las notificaciones"),
        animationType: AnimationType.fromTop,
        autoDismiss: true,
      ).show(context);
    }
  }

  void _marcarComoLeido(int id) async {
    try {
      if (_idUsuario == null) return;

      final resultado = await ApiService.marcarNotificacionLeida(id);

      if (resultado['success'] == true) {
        setState(() {
          final index = _notificaciones.indexWhere((notif) => notif['id'] == id);
          if (index != -1) {
            _notificaciones[index]['leido'] = true;
          }
        });
      }
    } catch (e) {
      print('Error al marcar como leído: $e');
    }
  }

  void _eliminarNotificacion(int id) async {
    try {
      if (_idUsuario == null) return;

      final resultado = await ApiService.eliminarNotificacion(id);

      if (resultado['success'] == true) {
        setState(() {
          _notificaciones.removeWhere((notif) => notif['id'] == id);
        });

        CherryToast.success(
          title: const Text("Notificación Eliminada"),
          animationType: AnimationType.fromTop,
          autoDismiss: true,
        ).show(context);
      } else {
        CherryToast.error(
          title: const Text("Error"),
          description: Text(resultado['message'] ?? "No se pudo eliminar la notificación"),
          animationType: AnimationType.fromTop,
          autoDismiss: true,
        ).show(context);
      }
    } catch (e) {
      CherryToast.error(
        title: const Text("Error"),
        description: const Text("Error al eliminar la notificación"),
        animationType: AnimationType.fromTop,
        autoDismiss: true,
      ).show(context);
    }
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
            'Error al cargar notificaciones',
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
            onPressed: _obtenerIdUsuarioYCargarNotificaciones,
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
              'No tienes notificaciones',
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
                'Las notificaciones sobre tus pedidos y promociones aparecerán aquí',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey,
                ),
              ),
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: _obtenerIdUsuarioYCargarNotificaciones,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFAFC000),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
              ),
              child: const Text(
                'Actualizar',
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

  Widget _buildNotificacionCard(int index) {
    final notificacion = _notificaciones[index];
    final bool leido = notificacion['leido'] ?? false;
    final Color colorIcono = notificacion['color'] ?? const Color(0xFFAFC000);
    final IconData icono = notificacion['icono'] ?? Icons.notifications_outlined;

    return Dismissible(
      key: Key(notificacion['id'].toString()),
      direction: DismissDirection.endToStart,
      background: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFC33A94),
          borderRadius: BorderRadius.circular(15),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete_outline, color: Colors.white, size: 30),
      ),
      onDismissed: (direction) => _eliminarNotificacion(notificacion['id']),
      child: GestureDetector(
        onTap: () => _marcarComoLeido(notificacion['id']),
        child: Container(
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
            border: leido
                ? null
                : Border.all(
              color: const Color(0xFFAFC000).withOpacity(0.3),
              width: 1.5,
            ),
          ),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: colorIcono.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: colorIcono.withOpacity(0.3)),
                      ),
                      child: Icon(
                        icono,
                        color: colorIcono,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  notificacion['titulo'] ?? '',
                                  style: TextStyle(
                                    fontWeight: leido ? FontWeight.w600 : FontWeight.bold,
                                    fontSize: 16,
                                    color: Colors.black87,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                notificacion['tiempo'] ?? '',
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            notificacion['descripcion'] ?? '',
                            style: TextStyle(
                              color: Colors.black54,
                              fontSize: 13,
                              height: 1.4,
                              fontWeight: leido ? FontWeight.normal : FontWeight.w500,
                            ),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (!leido)
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Color(0xFFC33A94),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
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
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back, color: Colors.white),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Notificaciones',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _notificaciones.length.toString(),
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
      onRefresh: _obtenerIdUsuarioYCargarNotificaciones,
      color: const Color(0xFFAFC000),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildListaNotificaciones(),
          ],
        ),
      ),
    );
  }

  Widget _buildListaNotificaciones() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTituloSeccion(),
          const SizedBox(height: 16),
          _buildContenidoNotificaciones(),
        ],
      ),
    );
  }

  Widget _buildTituloSeccion() {
    final notificacionesNoLeidas = _notificaciones.where((notif) => !notif['leido']).length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Tus notificaciones (${_notificaciones.length})',
            style: const TextStyle(
              color: Color(0xFFAFC000),
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (_notificaciones.isNotEmpty)
            GestureDetector(
              onTap: _limpiarTodas,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFC33A94), width: 1),
                  borderRadius: BorderRadius.circular(20),
                  color: Colors.white,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(Icons.delete_outline, color: Color(0xFFC33A94), size: 16),
                    SizedBox(width: 5),
                    Text(
                      "Limpiar todas",
                      style: TextStyle(
                        color: Color(0xFFC33A94),
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildContenidoNotificaciones() {
    if (_isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: Column(
            children: [
              CircularProgressIndicator(color: Color(0xFFAFC000)),
              SizedBox(height: 16),
              Text(
                'Cargando notificaciones...',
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
    if (_notificaciones.isEmpty) {
      return _buildEmptyWidget();
    }
    return Column(
      children: [
        ListView.builder(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemCount: _notificaciones.length,
          itemBuilder: (context, index) => _buildNotificacionCard(index),
        ),
        const SizedBox(height: 20),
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
                  'Desliza hacia la izquierda para eliminar notificaciones',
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