import 'dart:math';
import 'package:floreriaexpressapp/Florerias/mi_perfil_florerias.dart';
import 'package:floreriaexpressapp/Florerias/notificaciones_florerias.dart';
import 'package:flutter/material.dart';
import 'package:floreriaexpressapp/Florerias/menu_inferior_florerias.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:floreriaexpressapp/servicios/api_service.dart';
import 'package:cherry_toast/cherry_toast.dart'; // 🔥 NUEVO: Importar CherryToast
// Importar las pantallas reales
import 'package:floreriaexpressapp/Florerias/pedidos_florerias.dart';
import 'package:floreriaexpressapp/Florerias/estadisticas_florerias.dart';
import 'package:floreriaexpressapp/Florerias/soporte_floreria.dart';
import 'package:floreriaexpressapp/Florerias/mas_florerias.dart';

class InicioFloreria extends StatefulWidget {
  final int idFloreria;
  final int idUsuario;
  final String nombreFloreria;
  final String fotoPerfil;

  const InicioFloreria({
    super.key,
    required this.idFloreria,
    required this.idUsuario,
    required this.nombreFloreria,
    required this.fotoPerfil,
  });

  @override
  State<InicioFloreria> createState() => _InicioFloreriaState();
}

class _InicioFloreriaState extends State<InicioFloreria> {
  int _selectedIndex = 0; // Índice 0 para Inicio
  bool _isRefreshingPedidos = false;
  Map<String, dynamic>? _estadisticas;
  List<dynamic> _pedidosDisponibles = [];
  bool _cargando = true;
  Map<String, dynamic>? _datosFloreria;
  final Map<int, String> _distanciasPedidos = {}; // 🔥 Almacena distancias por ID de pedido

  // Lista de pantallas REALES
  late List<Widget> _pantallas;

  @override
  void initState() {
    super.initState();
    _inicializarPantallas();
    _cargarDatosIniciales();
  }

  void _inicializarPantallas() {
    _pantallas = [
      _ContenidoInicio(
        idFloreria: widget.idFloreria,
        idUsuario: widget.idUsuario,
        nombreFloreria: widget.nombreFloreria,
        fotoPerfil: widget.fotoPerfil,
        estadisticas: _estadisticas,
        pedidosDisponibles: _pedidosDisponibles,
        datosFloreria: _datosFloreria,
        distanciasPedidos: _distanciasPedidos,
        cargando: _cargando,
        onActualizarPedidos: _actualizarPedidos,
        onAceptarPedido: _aceptarPedido,
        onCargarDatosIniciales: _cargarDatosIniciales,
        onActualizarEstadisticas: _actualizarEstadisticas, // 🔥 NUEVO
      ),
      PedidosFlorerias(
        idFloreria: widget.idFloreria,
        idUsuario: widget.idUsuario,
        nombreFloreria: widget.nombreFloreria,
        fotoPerfil: widget.fotoPerfil,
      ),
      EstadisticasFlorerias(
        idFloreria: widget.idFloreria,
        idUsuario: widget.idUsuario, // ← AGREGAR ESTE PARÁMETRO
        nombreFloreria: widget.nombreFloreria,
        fotoPerfil: widget.fotoPerfil, // ← AGREGAR ESTE PARÁMETRO
      ),
      SoporteFloreria(
        idFloreria: widget.idFloreria,
        idUsuario: widget.idUsuario,
        nombreFloreria: widget.nombreFloreria,
        fotoPerfil: widget.fotoPerfil,
      ),
      MasFlorerias(
        idFloreria: widget.idFloreria,
        idUsuario: widget.idUsuario,
        nombreFloreria: widget.nombreFloreria,
        fotoPerfil: widget.fotoPerfil,
      ),

    ];
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  Future<void> _cargarDatosIniciales() async {
    try {
      print('🏪 Cargando datos para florería ID: ${widget.idFloreria}');

      final futures = await Future.wait([
        ApiService.obtenerDatosFloreria(widget.idFloreria),
        ApiService.obtenerEstadisticasFloreria(widget.idFloreria),
        ApiService.obtenerPedidosDisponibles(widget.idFloreria),
      ]);

      if (mounted) {
        setState(() {
          _datosFloreria = futures[0]['success'] == true ? futures[0]['floreria'] : null;
          _estadisticas = futures[1]['success'] == true ? futures[1]['estadisticas'] : null;
          _pedidosDisponibles = futures[2]['success'] == true ? futures[2]['pedidos'] : [];

          // 🔥 Generar y almacenar distancias consistentes para cada pedido
          for (var pedido in _pedidosDisponibles) {
            final idPedido = pedido['id_pedido'];
            if (!_distanciasPedidos.containsKey(idPedido)) {
              _distanciasPedidos[idPedido] = _generarDistanciaAleatoria();
            }
          }

          _cargando = false;
        });

        // Actualizar las pantallas
        _inicializarPantallas();

        // 🔥 LOGS DETALLADOS
        print('✅ Datos cargados - Florería: ${_datosFloreria != null}');
        print('✅ Estadísticas: ${_estadisticas != null}');
        print('✅ Pedidos disponibles: ${_pedidosDisponibles.length}');
        print('📍 Distancias generadas: ${_distanciasPedidos.length}');

        // Información de debug del endpoint de pedidos
        if (futures[2]['success'] == true) {
          print('🏪 Municipio filtrado: ${futures[2]['municipio_filtrado']}');
          print('📊 Total pedidos sin filtro: ${futures[2]['total_pedidos_sin_filtro']}');
          print('📦 Pedidos encontrados: ${futures[2]['pedidos_encontrados']}');
        } else {
          print('❌ Error en pedidos: ${futures[2]['message']}');
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _cargando = false;
        });
        _inicializarPantallas();
      }
      print('❌ Error cargando datos iniciales: $e');
    }
  }

  // 🔥 NUEVO: Método para actualizar solo las estadísticas
  Future<void> _actualizarEstadisticas() async {
    try {
      print('🔄 Actualizando estadísticas para florería ID: ${widget.idFloreria}');
      final response = await ApiService.obtenerEstadisticasFloreria(widget.idFloreria);

      if (response['success'] == true && mounted) {
        setState(() {
          _estadisticas = response['estadisticas'];
        });
        _inicializarPantallas(); // Actualizar las pantallas con las nuevas estadísticas

        // 🔥 LOGS DETALLADOS DE LAS ESTADÍSTICAS
        print('✅ Estadísticas actualizadas:');
        print('   📦 Pedidos completados: ${_estadisticas?['pedidos_completados']}');
        print('   💰 Ingresos del mes: ${_estadisticas?['ingresos_mes']}');
        print('   ⭐ Calificación promedio: ${_estadisticas?['calificacion_promedio']}');
      } else {
        print('❌ Error en respuesta de estadísticas: ${response['message']}');
      }
    } catch (e) {
      print('❌ Error actualizando estadísticas: $e');
    }
  }

  Future<void> _actualizarPedidos() async {
    try {
      final response = await ApiService.obtenerPedidosDisponibles(widget.idFloreria);
      if (response['success'] == true && mounted) {
        setState(() {
          _pedidosDisponibles = response['pedidos'] ?? [];

          // 🔥 Generar distancias para nuevos pedidos
          for (var pedido in _pedidosDisponibles) {
            final idPedido = pedido['id_pedido'];
            if (!_distanciasPedidos.containsKey(idPedido)) {
              _distanciasPedidos[idPedido] = _generarDistanciaAleatoria();
            }
          }
        });
        _inicializarPantallas();
      }
    } catch (e) {
      print('❌ Error actualizando pedidos: $e');
    }
  }

  Future<void> _aceptarPedido(int idPedido) async {
    try {
      final response = await ApiService.aceptarPedido(idPedido, widget.idFloreria);

      if (response['success'] == true) {
        // 🔥 CAMBIADO: Mostrar mensaje de éxito con CherryToast
        CherryToast.success(
          title: Text(response['message'] ?? 'Pedido aceptado correctamente'),
        ).show(context);

        // 🔥 ACTUALIZAR ESTADÍSTICAS Y PEDIDOS
        await Future.wait([
          _actualizarEstadisticas(), // 🔥 ACTUALIZAR ESTADÍSTICAS
          _actualizarPedidos(),
        ]);

        print('✅ Pedido aceptado y datos actualizados');
      } else {
        // 🔥 CAMBIADO: Mostrar mensaje de error con CherryToast
        CherryToast.error(
          title: Text(response['message'] ?? 'Error al aceptar el pedido'),
        ).show(context);
      }
    } catch (e) {
      // 🔥 CAMBIADO: Mostrar mensaje de error con CherryToast
      CherryToast.error(
        title: Text('Error: $e'),
      ).show(context);
    }
  }

  // 🔥 NUEVO: Generar distancia aleatoria entre 100m y 1.5km
  String _generarDistanciaAleatoria() {
    final random = Random();
    // Generar número entre 100 y 1500 (metros)
    final distanciaMetros = random.nextInt(1401) + 100;

    if (distanciaMetros < 1000) {
      return '${distanciaMetros}m';
    } else {
      final distanciaKm = (distanciaMetros / 1000).toStringAsFixed(1);
      return '${distanciaKm}km';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F2),
      body: _pantallas[_selectedIndex],
      bottomNavigationBar: MenuInferiorFlorerias(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
      ),
    );
  }
}

// Widget para el contenido de inicio
class _ContenidoInicio extends StatefulWidget {
  final int idFloreria;
  final int idUsuario;
  final String nombreFloreria;
  final String fotoPerfil;
  final Map<String, dynamic>? estadisticas;
  final List<dynamic> pedidosDisponibles;
  final Map<String, dynamic>? datosFloreria;
  final Map<int, String> distanciasPedidos;
  final bool cargando;
  final VoidCallback onActualizarPedidos;
  final Function(int) onAceptarPedido;
  final VoidCallback onCargarDatosIniciales;
  final VoidCallback onActualizarEstadisticas; // 🔥 NUEVO

  const _ContenidoInicio({
    required this.idFloreria,
    required this.idUsuario,
    required this.nombreFloreria,
    required this.fotoPerfil,
    required this.estadisticas,
    required this.pedidosDisponibles,
    required this.datosFloreria,
    required this.distanciasPedidos,
    required this.cargando,
    required this.onActualizarPedidos,
    required this.onAceptarPedido,
    required this.onCargarDatosIniciales,
    required this.onActualizarEstadisticas, // 🔥 NUEVO
  });

  @override
  State<_ContenidoInicio> createState() => __ContenidoInicioState();
}

class __ContenidoInicioState extends State<_ContenidoInicio> {

  // 🔥 NUEVO: Key para forzar reconstrucción cuando cambien las estadísticas
  final GlobalKey _contenidoKey = GlobalKey();

  @override
  void didUpdateWidget(_ContenidoInicio oldWidget) {
    super.didUpdateWidget(oldWidget);

    // 🔥 Forzar reconstrucción cuando las estadísticas cambien
    if (widget.estadisticas != oldWidget.estadisticas) {
      print('🔄 Estadísticas cambiaron, forzando reconstrucción');
      setState(() {
        // Esto forzará a reconstruir el widget con las nuevas estadísticas
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color verdeLima = Color(0xFFAFC000);
    const Color morado = Color(0xFFC33A94);
    final Color grisFondo = const Color(0xFFF2F2F2);

    return Scaffold(
      key: _contenidoKey, // 🔥 NUEVO: Key para forzar reconstrucción
      backgroundColor: grisFondo,
      body: SafeArea(
        bottom: false,
        child: widget.cargando
            ? const Center(child: CircularProgressIndicator(color: Color(0xFFAFC000)))
            : Column(
          children: [
            // 🔹 CABECERA SUPERIOR - MISMOS ESTILOS QUE EL SEGUNDO CÓDIGO
            Container(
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
                    color: verdeLima.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  // Círculo con foto de la floreria - MISMOS ESTILOS
                  CachedNetworkImage(
                    imageUrl: _obtenerUrlImagenPerfil(),
                    imageBuilder: (context, imageProvider) => Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        image: DecorationImage(
                          image: imageProvider,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    placeholder: (context, url) => Container(
                      width: 50,
                      height: 50,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.grey,
                      ),
                      child: const Icon(Icons.store, color: Colors.white, size: 25),
                    ),
                    errorWidget: (context, url, error) => Container(
                      width: 50,
                      height: 50,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.grey,
                      ),
                      child: const Icon(Icons.store, color: Colors.white, size: 25),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _obtenerNombreMostrar(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  // Icono de notificaciones con navegación
                  GestureDetector(
                    onTap: () {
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
                  const SizedBox(width: 8),
                  // Icono de perfil con navegación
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
            ),

            const SizedBox(height: 15),

            // 🔹 TARJETAS DE ESTADÍSTICAS
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _tarjetaEstadistica(
                    colorInicio: const Color(0xFFAFC000),
                    colorFin: const Color(0xFFAFC000),
                    icono: Icons.check_circle,
                    valor: widget.estadisticas?['pedidos_completados']?.toString() ?? '0',
                    texto: 'Pedidos Completados',
                  ),
                  _tarjetaEstadistica(
                    colorInicio: const Color(0xFF3A8FF5),
                    colorFin: const Color(0xFF4A9FF5),
                    icono: Icons.attach_money,
                    valor: '\$${(widget.estadisticas?['ingresos_mes'] ?? 0).toStringAsFixed(1)}',
                    texto: 'Ingresos del Mes',
                  ),
                  _tarjetaEstadistica(
                    colorInicio: const Color(0xFFD6549A),
                    colorFin: const Color(0xFFE663A1),
                    icono: Icons.star,
                    valor: (widget.estadisticas?['calificacion_promedio'] ?? 0).toString(),
                    texto: 'Calificación',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // 🔹 SECCIÓN DE PEDIDOS
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
              color: const Color(0xFFEDEAE8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Pedidos disponibles",
                    style: TextStyle(
                      color: verdeLima,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Row(
                    children: [
                      // 🔥 BOTÓN TEMPORAL PARA DEBUG DE ESTADÍSTICAS
                      IconButton(
                        onPressed: () {
                          widget.onActualizarEstadisticas();
                          print('🔄 Forzando actualización de estadísticas');
                        },
                        icon: Icon(Icons.analytics, color: Colors.blue),
                        tooltip: 'Actualizar estadísticas',
                      ),
                      IconButton(
                        onPressed: _actualizarPedidos, // Función local
                        icon: const Icon(Icons.refresh),
                        color: verdeLima,
                      ),
                    ],
                  ),
                ],
              ),
            ),


            const SizedBox(height: 10),

            // 🔹 LISTA DE PEDIDOS - PARTE DESPLAZABLE
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 15),
                child: widget.pedidosDisponibles.isEmpty
                    ? _tarjetaSinPedidos()
                    : ListView.builder(
                  itemCount: widget.pedidosDisponibles.length,
                  itemBuilder: (context, index) {
                    final pedido = widget.pedidosDisponibles[index];
                    return _tarjetaPedido(
                        context,
                        verdeLima,
                        morado,
                        pedido
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  void _actualizarPedidos() async {
    print('🔄 Actualizando lista de pedidos...');

    // Mostrar mensaje de carga
    CherryToast.info(
      title: const Text('Actualizando', style: TextStyle(fontWeight: FontWeight.bold)),
      description: const Text('Buscando nuevos pedidos...'),
      autoDismiss: true,
    ).show(context);

    try {
      // Aquí llamas a tu función que carga los pedidos
      // await _cargarPedidosDisponibles();

      // Simular una espera
      await Future.delayed(Duration(seconds: 3));

      // Mostrar mensaje de éxito
      CherryToast.success(
        title: const Text('¡Éxito!', style: TextStyle(fontWeight: FontWeight.bold)),
        description: const Text('Pedidos actualizados correctamente'),
        autoDismiss: true,
      ).show(context);

    } catch (e) {
      print('❌ Error al actualizar pedidos: $e');

      // Mostrar mensaje de error
      CherryToast.error(
        title: const Text('Error', style: TextStyle(fontWeight: FontWeight.bold)),
        description: const Text('No se pudieron cargar los pedidos'),
        autoDismiss: true,
      ).show(context);
    }
  }
  Widget _tarjetaSinPedidos() {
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

  // -------------------------------
  // 🔸 Widgets auxiliares
  // -------------------------------

  Widget _iconoCircular(IconData icono) {
    return Container(
      width: 40, // Mismo tamaño que el segundo código
      height: 40,
      decoration: BoxDecoration(
        color: morado, // Mismo color morado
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
        onPressed: () {},
        icon: Icon(icono, color: const Color(0xFFF2B9E2), size: 20), // Mismos colores
        padding: EdgeInsets.zero,
      ),
    );
  }

  Widget _tarjetaEstadistica({
    required Color colorInicio,
    required Color colorFin,
    required IconData icono,
    required String valor,
    required String texto,
  }) {
    // 🔥 LOG PARA DEBUG DE ESTADÍSTICAS
    print('🔍 Renderizando tarjeta: $texto - Valor: $valor');

    return Expanded(
      child: Container(
        height: 100,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [colorInicio, colorFin],
          ),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icono, color: Colors.white, size: 26),
            const SizedBox(height: 6),
            Text(
              valor,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                texto,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                ),
                maxLines: 2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tarjetaPedido(BuildContext context, Color verdeLima, Color morado, Map<String, dynamic> pedido) {
    final detalles = List<dynamic>.from(pedido['detalles'] ?? []);
    final direccion = pedido['direccion_completa'] ?? 'Dirección no disponible';
    final minutos = pedido['minutos_transcurridos'] ?? 0;
    final idPedido = pedido['id_pedido'];

    String tiempoTexto = 'Hace un momento';
    if (minutos > 60) {
      final horas = (minutos / 60).floor();
      tiempoTexto = 'Hace $horas hora${horas > 1 ? 's' : ''}';
    } else if (minutos > 1) {
      tiempoTexto = 'Hace $minutos minutos';
    }

    // 🔥 OBTENER DISTANCIA CONSISTENTE del mapa
    final distancia = widget.distanciasPedidos[idPedido] ?? _generarDistanciaAleatoria();

    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15), // Mismo border radius
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 8, // Mismo blur
            offset: const Offset(0, 4), // Mismo offset
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 🔹 Encabezado
          Row(
            children: [
              Icon(Icons.circle, size: 10, color: _obtenerColorEstado(pedido['estado'])),
              const SizedBox(width: 5),
              Text(
                '#FE-$idPedido',
                style: TextStyle(
                  color: morado,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const Spacer(),
              // 🔥 MODIFICADO: Agregar distancia a la dirección CON ICONO
              const Icon(Icons.location_on, color: Colors.grey, size: 16), // Mismo tamaño
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  direccion.length > 22 ? '${direccion.substring(0, 22)}...' : direccion,
                  style: const TextStyle(color: Colors.grey, fontSize: 12), // Mismo tamaño
                ),
              ),
              const SizedBox(width: 6),
              // 🔥 MODIFICADO: Icono de distancia cambiado por IMAGEN
              Image.asset(
                'assets/iconos/distancia-a-recorrer-entre-dos-puntos.png',
                width: 18, // Mismo tamaño que el icono anterior
                height: 18,
                color: Colors.grey, // Mismo color verde lima
              ),
              const SizedBox(width: 2),
              Text(
                distancia,
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 12, // Mismo tamaño

                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // 🔹 Lista de productos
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
                    placeholder: (context, url) => Image.asset(
                      'assets/images/florr1.png',
                      width: 45,
                      height: 45,
                      fit: BoxFit.cover,
                    ),
                    errorWidget: (context, url, error) => Image.asset(
                      'assets/images/florr1.png',
                      width: 45,
                      height: 45,
                      fit: BoxFit.cover,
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

          // 🔹 Total y tiempo
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total: \$${pedido['total']} MXN',
                style: TextStyle(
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

          // 🔹 Botones - MISMOS ESTILOS QUE EL SEGUNDO CÓDIGO
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton(
                onPressed: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (context) => DetallesPedidoScreen(
                      idPedido: idPedido,
                      onAceptarPedido: widget.onAceptarPedido,
                      distancia: distancia, // 🔥 Pasar la misma distancia
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: morado),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15), // Mismo border radius
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                ),
                child: Text(
                  'Ver detalles',
                  style: TextStyle(
                    color: morado,
                    fontWeight: FontWeight.bold,
                    fontSize: 13, // Mismo tamaño
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () => widget.onAceptarPedido(idPedido),
                style: ElevatedButton.styleFrom(
                  backgroundColor: verdeLima,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15), // Mismo border radius
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  elevation: 2,
                ),
                child: Text(
                  'Aceptar pedido',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14, // Mismo tamaño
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

  String _obtenerUrlImagenPerfil() {
    final foto = widget.datosFloreria?['foto_perfil_f'] ?? widget.fotoPerfil;

    print('🖼 Procesando imagen de perfil: $foto');

    if (foto.startsWith('http')) {
      // 🔥 Corregir URL duplicada
      if (foto.contains('uploads/florerias/uploads/florerias/')) {
        final urlCorregida = foto.replaceAll('uploads/florerias/uploads/florerias/', 'uploads/florerias/');
        print('🔄 URL corregida: $urlCorregida');
        return urlCorregida;
      }
      return foto;
    } else if (foto.startsWith('assets/')) {
      return foto;
    } else {
      return 'assets/images/usuario.jpg';
    }
  }

  String _obtenerNombreMostrar() {
    final nombre = widget.datosFloreria?['nombre_floreria'] ?? widget.nombreFloreria;

    if (nombre.isNotEmpty && nombre != 'Usuario') {
      return nombre;
    } else {
      return 'Mi Florería';
    }
  }

  String _obtenerUrlImagenProducto(String? imagen) {
    if (imagen == null || imagen.isEmpty) {
      return 'assets/images/florr1.png';
    }

    if (imagen.startsWith('http')) {
      // Corregir URL duplicada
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
}

// Detalles del pedido como pantalla flotante
class DetallesPedidoScreen extends StatefulWidget {
  final int idPedido;
  final Function(int) onAceptarPedido;
  final String distancia; // 🔥 Recibir la distancia como parámetro

  const DetallesPedidoScreen({
    super.key,
    required this.idPedido,
    required this.onAceptarPedido,
    required this.distancia, // 🔥 Nuevo parámetro requerido
  });

  @override
  State<DetallesPedidoScreen> createState() => _DetallesPedidoScreenState();
}

class _DetallesPedidoScreenState extends State<DetallesPedidoScreen> {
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
      print('🔍 Cargando detalles del pedido ID: ${widget.idPedido}');
      final response = await ApiService.obtenerDetallesPedido(widget.idPedido);

      print('📡 Respuesta detalles: ${response['success']}');
      print('📦 Datos pedido: ${response['pedido']}');
      print('📦 Detalles productos: ${response['detalles']}');

      if (response['success'] == true && mounted) {
        setState(() {
          _pedidoCompleto = response['pedido'];
          _detalles = List<dynamic>.from(response['detalles'] ?? []);
          _cargando = false;
        });

        print('✅ Detalles cargados: ${_detalles.length} productos');
      } else {
        if (mounted) {
          setState(() {
            _cargando = false;
          });
        }
        print('❌ Error en respuesta: ${response['message']}');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _cargando = false;
        });
      }
      print('❌ Error cargando detalles: $e');
    }
  }

  String _obtenerUrlImagenProducto(String? imagen) {
    if (imagen == null || imagen.isEmpty) {
      return 'assets/images/florr1.png';
    }

    if (imagen.startsWith('http')) {
      // Corregir URL duplicada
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
    const Color verdeLima = Color(0xFFAFC000);
    const Color morado = Color(0xFFC33A94);
    final screenHeight = MediaQuery.of(context).size.height;


    return Container(
      height: screenHeight * 0.8,
      margin: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(25), // Mismo border radius
          topRight: Radius.circular(25),
        ),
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

          // Encabezado fijo - TÍTULO CENTRADO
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
                const SizedBox(width: 40), // Espacio para balancear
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

          // Contenido del pedido
          Expanded(
            child: _cargando
                ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: Color(0xFFAFC000)),
                  SizedBox(height: 16),
                  Text('Cargando detalles del pedido...'),
                ],
              ),
            )
                : _pedidoCompleto == null
                ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 50, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'No se pudieron cargar los detalles',
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                ],
              ),
            )
                : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 🔥 MODIFICADO: Información del pedido - GRIS 50
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,// 🔥 CAMBIADO A GRIS 50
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

                  // 🔥 MODIFICADO: Información del cliente - GRIS 50 CON DISTANCIA EN SUPERIOR DERECHA
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white, // 🔥 CAMBIADO A GRIS 50
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 🔥 NUEVO: Fila superior con título y distancia a la derecha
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
                            // 🔥 DISTANCIA EN LA PARTE SUPERIOR DERECHA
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

                  // 🔥 MODIFICADO: Productos - GRIS 50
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
                        color: Colors.white, // 🔥 CAMBIADO A GRIS 50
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
                        color: Colors.white, // 🔥 CAMBIADO A GRIS 50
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
                              placeholder: (context, url) => Image.asset(
                                'assets/images/florr1.png',
                                width: 70,
                                height: 70,
                                fit: BoxFit.cover,
                              ),
                              errorWidget: (context, url, error) => Image.asset(
                                'assets/images/florr1.png',
                                width: 70,
                                height: 70,
                                fit: BoxFit.cover,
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

                  // 🔥 CORREGIDO: Botones inferiores - MISMOS ESTILOS
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: const Color(0xFFC33A94),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15), // Mismo border radius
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
                              borderRadius: BorderRadius.circular(15), // Mismo border radius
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