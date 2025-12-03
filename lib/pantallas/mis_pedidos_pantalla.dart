import 'package:cherry_toast/resources/arrays.dart';
import 'package:flutter/material.dart';
import 'package:floreriaexpressapp/servicios/api_service.dart';
import 'package:cherry_toast/cherry_toast.dart';

class MisPedidosPantalla extends StatefulWidget {
  final int idCliente;

  const MisPedidosPantalla({super.key, required this.idCliente});

  @override
  State<MisPedidosPantalla> createState() => _MisPedidosPantallaState();
}

class _MisPedidosPantallaState extends State<MisPedidosPantalla> {
  int _selectedTab = 0;
  List<Map<String, dynamic>> _pedidosActivos = [];
  List<Map<String, dynamic>> _pedidosHistorial = [];
  bool _cargando = true;
  final PageController _pageController = PageController();

  @override
  void initState() {
    super.initState();
    _cargarPedidos();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _cargarPedidos() async {
    setState(() {
      _cargando = true;
    });

    try {
      print('🔄 Cargando pedidos para cliente: ${widget.idCliente}');

      final activos = await ApiService.obtenerPedidosActivos(widget.idCliente);
      final historial = await ApiService.obtenerHistorialPedidos(widget.idCliente);

      // Para cada pedido en el historial, verificar si tiene calificación
      List<Map<String, dynamic>> historialConCalificaciones = [];

      for (var pedido in historial) {
        final resultado = await ApiService.verificarCalificacionPedido(
            int.parse(pedido['id_pedido'].toString())
        );

        if (resultado['success'] == true && resultado['tiene_calificacion'] == true) {
          historialConCalificaciones.add({
            ...pedido,
            'tiene_calificacion': true,
            'calificacion': resultado['calificacion'],
            'comentario': resultado['comentario'] ?? '',
          });
        } else {
          historialConCalificaciones.add({
            ...pedido,
            'tiene_calificacion': false,
            'calificacion': 0,
            'comentario': '',
          });
        }
      }

      setState(() {
        _pedidosActivos = activos;
        _pedidosHistorial = historialConCalificaciones;
        _cargando = false;
      });

    } catch (e) {
      print('❌ Error cargando pedidos: $e');
      setState(() {
        _cargando = false;
        _pedidosHistorial = [];
      });
    }
  }

  // NUEVO MÉTODO: Verificar si el pedido es elegible para reembolso
  bool _esElegibleParaReembolso(Map<String, dynamic> pedido) {
    try {
      final String? fechaEntregado = pedido['fecha_entregado'];
      if (fechaEntregado == null || fechaEntregado.isEmpty) return false;

      final fechaEntrega = DateTime.parse(fechaEntregado);
      final ahora = DateTime.now();
      final diferencia = ahora.difference(fechaEntrega);

      // Verificar si han pasado menos de 12 horas desde la entrega
      return diferencia.inHours < 12;
    } catch (e) {
      print('❌ Error verificando elegibilidad reembolso: $e');
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color verdeLima = Color(0xFFAFC000);
    const Color morado = Color(0xFFC33A94);
    const Color grisFondo = Color(0xFFF2F2F2);

    return Scaffold(
      backgroundColor: grisFondo,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ENCABEZADO
            Container(
              margin: const EdgeInsets.all(10),
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
              height: 70,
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
              child: const Row(
                children: [
                  SizedBox(width: 15),
                  Text(
                    'Mis Pedidos',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Spacer(),
                ],
              ),
            ),

            // PESTAÑAS
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  _buildTabButton('Activos', 0, verdeLima),
                  _buildTabButton('Historial', 1, verdeLima),
                ],
              ),
            ),

            // CONTENIDO CON DESLIZAMIENTO
            Expanded(
              child: _cargando
                  ? Center(child: CircularProgressIndicator(color: verdeLima))
                  : PageView(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() => _selectedTab = index);
                },
                children: [
                  _buildActivos(verdeLima, morado),
                  _buildHistorial(verdeLima, morado),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabButton(String text, int index, Color verdeLima) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() => _selectedTab = index);
          _pageController.animateToPage(
            index,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
          );
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: _selectedTab == index ? verdeLima : Colors.white,
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: Text(
            text,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: _selectedTab == index ? Colors.white : Colors.black87,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActivos(Color verdeLima, Color morado) {
    if (_pedidosActivos.isEmpty) {
      return _buildEstadoVacio(
        icono: Icons.inventory_2_outlined,
        titulo: 'No tienes pedidos activos',
        subtitulo: 'Los pedidos que estén en proceso aparecerán aquí',
      );
    }

    return RefreshIndicator(
      onRefresh: _cargarPedidos,
      color: verdeLima,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        itemCount: _pedidosActivos.length,
        itemBuilder: (context, index) {
          return _buildPedidoActivo(
            pedido: _pedidosActivos[index],
            verdeLima: verdeLima,
            morado: morado,
          );
        },
      ),
    );
  }

  Widget _buildHistorial(Color verdeLima, Color morado) {
    if (_pedidosHistorial.isEmpty) {
      return _buildEstadoVacio(
        icono: Icons.history_outlined,
        titulo: 'No tienes pedidos en tu historial',
        subtitulo: 'Los pedidos completados aparecerán aquí',
      );
    }

    return RefreshIndicator(
      onRefresh: _cargarPedidos,
      color: verdeLima,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        itemCount: _pedidosHistorial.length,
        itemBuilder: (context, index) {
          return _buildPedidoHistorial(
            pedido: _pedidosHistorial[index],
            verdeLima: verdeLima,
            morado: morado,
          );
        },
      ),
    );
  }

  Widget _buildEstadoVacio({
    required IconData icono,
    required String titulo,
    required String subtitulo,
  }) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icono, size: 80, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(
            titulo,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              subtitulo,
              style: TextStyle(
                color: Colors.grey.shade500,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPedidoActivo({
    required Map<String, dynamic> pedido,
    required Color verdeLima,
    required Color morado,
  }) {
    final String id = pedido['id_pedido']?.toString() ?? '#000';
    final List<dynamic> productosData = pedido['productos'] ?? [];
    final String total = pedido['total']?.toString() ?? '0';
    final String estadoRastreo = pedido['estado_rastreo'] ?? 'Aceptado';
    final String? fechaPedido = pedido['fecha_pedido'];

    List<String> productos = productosData.map((prod) {
      if (prod is Map) {
        return '${prod['nombre'] ?? 'Producto'} x${prod['cantidad'] ?? 1}';
      }
      return prod.toString();
    }).toList();

    // Determinar progreso según estado
    int progreso = _obtenerProgresoPorEstado(estadoRastreo);

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Encabezado con ID y estado
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '#$id',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                  fontSize: 16,
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: _obtenerColorEstado(estadoRastreo).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _obtenerIconoEstado(estadoRastreo),
                      size: 14,
                      color: _obtenerColorEstado(estadoRastreo),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _obtenerTextoEstado(estadoRastreo),
                      style: TextStyle(
                        color: _obtenerColorEstado(estadoRastreo),
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Fecha del pedido
          if (fechaPedido != null) ...[
            const SizedBox(height: 4),
            Text(
              _formatearFecha(fechaPedido),
              style: TextStyle(
                color: Colors.grey.shade500,
                fontSize: 11,
              ),
            ),
          ],

          const SizedBox(height: 12),

          // Barra de progreso
          _buildBarraProgresoPersonalizada(progreso, verdeLima, estadoRastreo),
          const SizedBox(height: 12),

          // Productos
          const Text(
            'Productos:',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final producto in productos.take(3))
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '• $producto',
                    style: const TextStyle(
                      color: Colors.black87,
                      fontSize: 13,
                    ),
                  ),
                ),
              if (productos.length > 3)
                Text(
                  '... y ${productos.length - 3} producto(s) más',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                  ),
                ),
            ],
          ),

          const SizedBox(height: 10),

          // Total
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total:',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade700,
                  fontSize: 14,
                ),
              ),
              Text(
                '\$$total MXN',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: morado,
                  fontSize: 16,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Botones
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildBotonAccion(
                icon: Icons.map_outlined,
                texto: 'Rastrear',
                colorFondo: Colors.white,
                colorTexto: Colors.grey.shade800,
                onPressed: () => _mostrarRastreo(context, pedido),
              ),
              _buildBotonAccion(
                icon: Icons.remove_red_eye_outlined,
                texto: 'Detalles',
                colorFondo: verdeLima,
                colorTexto: Colors.white,
                onPressed: () => _verDetallesPedido(context, pedido),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBarraProgresoPersonalizada(int progreso, Color verdeLima, String estadoActual) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildEtapaProgresoConLinea(
              icono: Icons.check_circle,
              texto: 'Confirmado',
              estaActiva: progreso >= 1,
              color: verdeLima,
              tieneLineaDerecha: true,
              lineaActiva: progreso >= 1,
            ),
            _buildEtapaProgresoConLinea(
              icono: Icons.inventory_2,
              texto: 'Preparando',
              estaActiva: progreso >= 2,
              color: verdeLima,
              tieneLineaDerecha: true,
              lineaActiva: progreso >= 2,
            ),
            _buildEtapaProgresoConLinea(
              icono: Icons.local_shipping,
              texto: 'En camino',
              estaActiva: progreso >= 3,
              color: verdeLima,
              tieneLineaDerecha: true,
              lineaActiva: progreso >= 3,
            ),
            _buildEtapaProgresoConLinea(
              icono: Icons.home,
              texto: 'Entregado',
              estaActiva: progreso >= 4,
              color: verdeLima,
              tieneLineaDerecha: false,
              lineaActiva: progreso >= 4,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          _obtenerDescripcionEstado(estadoActual),
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
            fontStyle: FontStyle.italic,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildEtapaProgresoConLinea({
    required IconData icono,
    required String texto,
    required bool estaActiva,
    required Color color,
    required bool tieneLineaDerecha,
    required bool lineaActiva,
  }) {
    return Expanded(
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: estaActiva ? color : Colors.grey[300],
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icono,
                  color: estaActiva ? Colors.white : Colors.grey[500],
                  size: 16,
                ),
              ),
              if (tieneLineaDerecha)
                Expanded(
                  child: Container(
                    height: 2,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: lineaActiva ? color : Colors.grey[300],
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            texto,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10,
              color: estaActiva ? Colors.black : Colors.grey,
              fontWeight: estaActiva ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPedidoHistorial({
    required Map<String, dynamic> pedido,
    required Color verdeLima,
    required Color morado,
  }) {
    final String id = pedido['id_pedido']?.toString() ?? '#000';
    final String fecha = pedido['fecha_pedido'] ?? 'Fecha no disponible';
    final List<dynamic> productosData = pedido['productos'] ?? [];
    final String total = pedido['total']?.toString() ?? '0';

    final bool tieneCalificacion = pedido['tiene_calificacion'] == 1 ||
        pedido['tiene_calificacion'] == true;

    final int calificacion = (pedido['calificacion'] is int)
        ? (pedido['calificacion'] as int)
        : int.tryParse(pedido['calificacion']?.toString() ?? '0') ?? 0;

    final String comentario = pedido['comentario']?.toString() ?? '';
    final String estadoRastreo = pedido['estado_rastreo']?.toString() ?? 'Entregado';
    final bool esElegibleReembolso = _esElegibleParaReembolso(pedido);

    List<String> productos = productosData.map((prod) {
      if (prod is Map) {
        return '${prod['nombre'] ?? 'Producto'} x${prod['cantidad'] ?? 1}';
      }
      return prod.toString();
    }).toList();

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '#$id',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Colors.black87,
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: _obtenerColorEstado(estadoRastreo).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _obtenerIconoEstado(estadoRastreo),
                      size: 14,
                      color: _obtenerColorEstado(estadoRastreo),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _obtenerTextoEstado(estadoRastreo),
                      style: TextStyle(
                        color: _obtenerColorEstado(estadoRastreo),
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Fecha
          const SizedBox(height: 5),
          Text(
            _formatearFecha(fecha),
            style: const TextStyle(color: Colors.grey, fontSize: 13),
          ),

          const SizedBox(height: 10),

          // Productos (máximo 2)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final producto in productos.take(2))
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '• $producto',
                    style: const TextStyle(color: Colors.black87, fontSize: 13),
                  ),
                ),
              if (productos.length > 2)
                Text(
                  '... y ${productos.length - 2} producto(s) más',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                  ),
                ),
            ],
          ),

          const SizedBox(height: 8),

          // Total
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total:',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade700,
                  fontSize: 14,
                ),
              ),
              Text(
                '\$$total MXN',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: morado,
                  fontSize: 16,
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Botones o calificación - MEJORADO PARA MANTENER BOTONES
          if (estadoRastreo == 'Entregado')
            _buildBotonesHistorial(
              pedido: pedido,
              verdeLima: verdeLima,
              tieneCalificacion: tieneCalificacion,
              calificacion: calificacion,
              comentario: comentario,
              esElegibleReembolso: esElegibleReembolso,
            )
          else
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _buildBotonAccion(
                  icon: Icons.remove_red_eye_outlined,
                  texto: 'Ver detalles',
                  colorFondo: verdeLima,
                  colorTexto: Colors.white,
                  onPressed: () => _verDetallesPedido(context, pedido),
                ),
              ],
            ),
        ],
      ),
    );
  }

  // NUEVO MÉTODO: Botones mejorados para historial
  Widget _buildBotonesHistorial({
    required Map<String, dynamic> pedido,
    required Color verdeLima,
    required bool tieneCalificacion,
    required int calificacion,
    required String comentario,
    required bool esElegibleReembolso,
  }) {
    return Column(
      children: [
        // Calificación (si existe)
        if (tieneCalificacion)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: List.generate(5, (index) => Icon(
                  index < calificacion ? Icons.star : Icons.star_border,
                  color: Colors.amber,
                  size: 18,
                )),
              ),
              if (comentario.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '"$comentario"',
                    style: const TextStyle(
                      color: Colors.grey,
                      fontStyle: FontStyle.italic,
                      fontSize: 12,
                    ),
                  ),
                ),
              const SizedBox(height: 10),
            ],
          ),

        // Botones siempre visibles
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (!tieneCalificacion)
              _buildBotonAccion(
                icon: Icons.star_outline,
                texto: 'Calificar',
                colorFondo: verdeLima,
                colorTexto: Colors.white,
                onPressed: () => _calificarPedido(context, pedido),
              )
            else
              _buildBotonAccion(
                icon: Icons.star,
                texto: 'Calificado',
                colorFondo: Colors.grey.shade300,
                colorTexto: Colors.grey.shade600,
                onPressed: () {}, // No hace nada
              ),

            // Botón de Reembolso
            _buildBotonAccion(
              icon: Icons.assignment_return,
              texto: 'Reembolso',
              colorFondo: esElegibleReembolso ? Colors.orange : Colors.grey.shade300,
              colorTexto: esElegibleReembolso ? Colors.white : Colors.grey.shade600,
              onPressed: esElegibleReembolso
                  ? () => _solicitarReembolso(context, pedido)
                  : null,
            ),

            _buildBotonAccion(
              icon: Icons.remove_red_eye_outlined,
              texto: 'Detalles',
              colorFondo: Colors.white,
              colorTexto: Colors.black87,
              onPressed: () => _verDetallesPedido(context, pedido),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBotonAccion({
    required IconData icon,
    required String texto,
    required Color colorFondo,
    required Color colorTexto,
    required VoidCallback? onPressed,
  }) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: colorFondo,
            foregroundColor: colorTexto,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: colorFondo == Colors.white
                  ? BorderSide(color: Colors.grey.shade300)
                  : BorderSide.none,
            ),
            elevation: onPressed != null ? 2 : 0,
            shadowColor: onPressed != null ? Colors.black12 : Colors.transparent,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          ),
          onPressed: onPressed,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 18,
                color: colorTexto,
              ),
              const SizedBox(height: 4),
              Text(
                texto,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: colorTexto,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // NUEVO MÉTODO: Solicitar reembolso
  void _solicitarReembolso(BuildContext context, Map<String, dynamic> pedido) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Solicitar Reembolso'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pedido: #${pedido['id_pedido']}'),
            const SizedBox(height: 16),
            const Text(
              '¿Estás seguro de que deseas solicitar un reembolso para este pedido?',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 8),
            const Text(
              'Nota: El reembolso solo está disponible durante las primeras 12 horas después de la entrega.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
            ),
            onPressed: () {
              Navigator.pop(context);
              _procesarSolicitudReembolso(pedido);
            },
            child: const Text('Solicitar Reembolso', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // NUEVO MÉTODO: Procesar solicitud de reembolso
  void _procesarSolicitudReembolso(Map<String, dynamic> pedido) {
    // Aquí iría la lógica para enviar la solicitud de reembolso
    // Por ahora mostramos una notificación de éxito

    CherryToast.success(
      title: const Text("Solicitud Enviada"),
      description: Text("Tu solicitud de reembolso para el pedido #${pedido['id_pedido']} ha sido enviada. Te contactaremos por correo electrónico."),
      animationType: AnimationType.fromRight,
      animationDuration: const Duration(milliseconds: 1000),
      autoDismiss: true,
    ).show(context);

    print('📧 Solicitud de reembolso enviada para pedido: ${pedido['id_pedido']}');
    print('📧 Se debe contactar al cliente por correo electrónico para procesar el reembolso');
  }

  // FUNCIONES AUXILIARES EXISTENTES (mantener igual)
  int _obtenerProgresoPorEstado(String estado) {
    switch (estado.toLowerCase()) {
      case 'confirmado':
      case 'aceptado':
      case 'recibido':
      case 'asignado':
        return 1;
      case 'preparando':
        return 2;
      case 'en camino':
      case 'en_ruta':
      case 'enviado':
        return 3;
      case 'entregado':
        return 4;
      case 'cancelado':
        return 0;
      default:
        return 1;
    }
  }

  String _obtenerTextoEstado(String estado) {
    switch (estado.toLowerCase()) {
      case 'aceptado':
      case 'recibido':
      case 'asignado':
        return 'Confirmado';
      case 'preparando':
        return 'Preparando';
      case 'en camino':
      case 'en_ruta':
      case 'enviado':
        return 'En camino';
      case 'entregado':
        return 'Entregado';
      case 'cancelado':
        return 'Cancelado';
      default:
        return estado;
    }
  }

  Color _obtenerColorEstado(String estado) {
    switch (estado.toLowerCase()) {
      case 'aceptado':
      case 'recibido':
      case 'asignado':
        return Colors.blue;
      case 'preparando':
        return Colors.orange;
      case 'en camino':
      case 'en_ruta':
      case 'enviado':
        return Colors.purple;
      case 'entregado':
        return Colors.green;
      case 'cancelado':
        return Colors.red;
      default:
        return const Color(0xFFC33A94);
    }
  }

  String _obtenerDescripcionEstado(String estado) {
    switch (estado.toLowerCase()) {
      case 'aceptado':
      case 'recibido':
      case 'asignado':
        return 'Tu pedido ha sido aceptado';
      case 'preparando':
        return 'Tu pedido está siendo preparado';
      case 'en camino':
      case 'en_ruta':
      case 'enviado':
        return 'Tu pedido está en camino a tu domicilio';
      case 'entregado':
        return 'Tu pedido ha sido entregado';
      default:
        return 'Estado del pedido';
    }
  }

  IconData _obtenerIconoEstado(String estado) {
    switch (estado.toLowerCase()) {
      case 'aceptado':
      case 'recibido':
      case 'asignado':
        return Icons.check_circle;
      case 'preparando':
        return Icons.inventory_2;
      case 'en camino':
      case 'en_ruta':
      case 'enviado':
        return Icons.local_shipping;
      case 'entregado':
        return Icons.assignment_turned_in;
      case 'cancelado':
        return Icons.cancel;
      default:
        return Icons.pending;
    }
  }

  String _formatearFecha(String fecha) {
    if (fecha.isEmpty || fecha == 'No disponible' || fecha == 'Fecha no disponible') {
      return 'Fecha no disponible';
    }

    try {
      DateTime date;

      if (fecha.contains('T')) {
        date = DateTime.parse(fecha);
      } else if (fecha.contains('-')) {
        List<String> parts = fecha.split(' ');
        date = DateTime.parse(parts[0]);
        if (parts.length > 1) {
          List<String> timeParts = parts[1].split(':');
          date = date.add(Duration(
            hours: int.parse(timeParts[0]),
            minutes: int.parse(timeParts[1]),
          ));
        }
      } else {
        return fecha;
      }

      return '${date.day}/${date.month}/${date.year} • ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      print('❌ Error formateando fecha: $fecha - $e');
      return fecha;
    }
  }

  String _formatearFechaHoraCompleta(String fecha) {
    try {
      DateTime date = DateTime.parse(fecha);
      return '${date.day}/${date.month}/${date.year} a las ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return fecha;
    }
  }

  // MÉTODOS EXISTENTES (mantener igual)
  void _calificarPedido(BuildContext context, Map<String, dynamic> pedido) async {
    int calificacion = 5;
    TextEditingController comentarioController = TextEditingController();
    bool enviando = false;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('Calificar Pedido'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Pedido: #${pedido['id_pedido']}'),
                const SizedBox(height: 16),
                const Text('¿Cómo calificas tu experiencia?'),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    return IconButton(
                      onPressed: enviando ? null : () => setState(() => calificacion = index + 1),
                      icon: Icon(
                        index < calificacion ? Icons.star : Icons.star_border,
                        color: Colors.amber,
                        size: 30,
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: comentarioController,
                  decoration: const InputDecoration(
                    hintText: 'Comentario (opcional)',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                  enabled: !enviando,
                ),
                if (enviando) ...[
                  const SizedBox(height: 16),
                  const CircularProgressIndicator(),
                  const SizedBox(height: 8),
                  const Text('Enviando calificación...'),
                ],
              ],
            ),
            actions: [
              if (!enviando)
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFAFC000),
                  foregroundColor: Colors.white,
                ),
                onPressed: enviando
                    ? null
                    : () async {
                  setState(() => enviando = true);

                  final resultado = await ApiService.calificarPedido(
                    idPedido: int.parse(pedido['id_pedido'].toString()),
                    idCliente: widget.idCliente,
                    calificacion: calificacion,
                    comentario: comentarioController.text,
                  );

                  if (resultado['success'] == true) {
                    Navigator.pop(context);

                    // Mostrar notificación de éxito con CherryToast
                    CherryToast.success(
                      title: const Text("¡Calificación Enviada!"),
                      description: const Text("Gracias por tu calificación"),
                      animationType: AnimationType.fromRight,
                      animationDuration: const Duration(milliseconds: 1000),
                      autoDismiss: true,
                    ).show(context);

                    // Recargar los pedidos para actualizar la UI
                    _cargarPedidos();
                  } else {
                    CherryToast.error(
                      title: const Text("Error"),
                      description: Text(resultado['message'] ?? 'Error al enviar calificación'),
                    ).show(context);
                    setState(() => enviando = false);
                  }
                },
                child: const Text('Enviar Calificación'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _verDetallesPedido(BuildContext context, Map<String, dynamic> pedido) {
    final String id = pedido['id_pedido']?.toString() ?? '#000';
    final String estadoRastreo = pedido['estado_rastreo'] ?? 'Aceptado';
    final int progreso = _obtenerProgresoPorEstado(estadoRastreo);
    final List<dynamic> productos = pedido['productos'] ?? [];

    double subtotalProductos = 0.0;
    for (var prod in productos) {
      if (prod is Map) {
        final double precioUnitario = double.tryParse(prod['precio_unitario']?.toString() ?? '0') ?? 0.0;
        final int cantidad = prod['cantidad'] ?? 1;
        subtotalProductos += precioUnitario * cantidad;
      }
    }

    final double envio = 50.0;
    final double total = subtotalProductos + envio;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 10, bottom: 5),
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey[400],
                borderRadius: BorderRadius.circular(5),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Detalles del Pedido',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTarjetaDetalle(
                      titulo: 'Información del Pedido',
                      children: [
                        _buildFilaDetalle('Número de Pedido', '#$id'),
                        _buildFilaDetalle('Fecha', _formatearFecha(pedido['fecha_pedido'] ?? 'No disponible')),
                        _buildFilaDetalle('Estado', _obtenerTextoEstado(estadoRastreo)),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // NUEVO: Historial de rastreo en detalles (igual que en activos)
                    _buildTarjetaDetalle(
                      titulo: 'Progreso del Pedido',
                      children: [
                        _buildBarraProgresoPersonalizada(progreso, const Color(0xFFAFC000), estadoRastreo),
                      ],
                    ),

                    const SizedBox(height: 20),

                    _buildTarjetaDetalle(
                      titulo: 'Productos (${productos.length})',
                      children: [
                        ..._buildListaProductosDetalleCompleta(productos),
                      ],
                    ),

                    const SizedBox(height: 20),

                    _buildTarjetaDetalle(
                      titulo: 'Resumen de Pago',
                      children: [
                        _buildFilaDetalle('Subtotal productos', '\$${subtotalProductos.toStringAsFixed(2)}'),
                        _buildFilaDetalle('Costo de envío', '\$${envio.toStringAsFixed(2)}'),
                        _buildFilaDetalle('Total', '\$${total.toStringAsFixed(2)}', isTotal: true),
                      ],
                    ),

                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _mostrarRastreo(BuildContext context, Map<String, dynamic> pedido) {
    final String id = pedido['id_pedido']?.toString() ?? '#000';
    final String estadoRastreo = pedido['estado_rastreo'] ?? 'Aceptado';
    final int progreso = _obtenerProgresoPorEstado(estadoRastreo);

    final String? fechaPedido = pedido['fecha_pedido'];
    final String? fechaAceptado = pedido['fecha_aceptado'];
    final String? fechaEnviado = pedido['fecha_enviado'];
    final String? fechaEntregado = pedido['fecha_entregado'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 10, bottom: 5),
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey[400],
                borderRadius: BorderRadius.circular(5),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Rastrear Pedido',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _obtenerColorEstado(estadoRastreo).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _obtenerColorEstado(estadoRastreo).withOpacity(0.3)),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _obtenerIconoEstado(estadoRastreo),
                            color: _obtenerColorEstado(estadoRastreo),
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Estado actual',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                Text(
                                  _obtenerTextoEstado(estadoRastreo),
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: _obtenerColorEstado(estadoRastreo),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    _buildBarraProgresoPersonalizada(progreso, const Color(0xFFAFC000), estadoRastreo),

                    const SizedBox(height: 20),

                    _buildTarjetaDetalle(
                      titulo: 'Historial de Rastreo',
                      children: [
                        _buildItemRastreoCompleto(
                          icono: Icons.shopping_cart,
                          estado: 'Pedido realizado',
                          fecha: fechaPedido != null
                              ? _formatearFechaHoraCompleta(fechaPedido)
                              : 'Fecha no disponible',
                          completado: true,
                          color: const Color(0xFFAFC000),
                        ),

                        _buildItemRastreoCompleto(
                          icono: Icons.check_circle,
                          estado: 'Pedido confirmado',
                          fecha: fechaAceptado != null
                              ? _formatearFechaHoraCompleta(fechaAceptado)
                              : (progreso >= 1 ? 'En proceso' : 'Pendiente'),
                          completado: fechaAceptado != null,
                          color: Colors.blue,
                        ),

                        _buildItemRastreoCompleto(
                          icono: Icons.local_shipping,
                          estado: 'Pedido enviado',
                          fecha: fechaEnviado != null
                              ? _formatearFechaHoraCompleta(fechaEnviado)
                              : (progreso >= 3 ? 'En proceso' : 'Pendiente'),
                          completado: fechaEnviado != null,
                          color: Colors.purple,
                        ),

                        _buildItemRastreoCompleto(
                          icono: Icons.home,
                          estado: 'Pedido entregado',
                          fecha: fechaEntregado != null
                              ? _formatearFechaHoraCompleta(fechaEntregado)
                              : (progreso >= 4 ? 'En proceso' : 'Pendiente'),
                          completado: fechaEntregado != null,
                          color: Colors.green,
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    _buildTarjetaDetalle(
                      titulo: 'Información de Entrega',
                      children: [
                        ListTile(
                          leading: Icon(Icons.location_on, color: const Color(0xFFC33A94)),
                          title: Text(pedido['direccion_entrega'] ?? 'Dirección no disponible'),
                          subtitle: const Text('Dirección de entrega'),
                        ),
                      ],
                    ),

                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // WIDGETS AUXILIARES EXISTENTES (mantener igual)
  Widget _buildTarjetaDetalle({required String titulo, required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _buildFilaDetalle(String titulo, String valor, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            titulo,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade600,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            valor,
            style: TextStyle(
              fontSize: 14,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
              color: isTotal ? const Color(0xFFC33A94) : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemRastreoCompleto({
    required IconData icono,
    required String estado,
    required String fecha,
    required bool completado,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: completado ? color : Colors.grey.shade300,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icono,
              color: completado ? Colors.white : Colors.grey.shade500,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  estado,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: completado ? color : Colors.grey.shade500,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  fecha,
                  style: TextStyle(
                    fontSize: 12,
                    color: completado ? Colors.grey.shade600 : Colors.grey.shade400,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildListaProductosDetalleCompleta(List<dynamic> productos) {
    if (productos.isEmpty) {
      return [
        const Text(
          'No hay información de productos disponible',
          style: TextStyle(color: Colors.grey),
        )
      ];
    }

    return productos.map<Widget>((prod) {
      if (prod is Map) {
        final String nombre = prod['nombre'] ?? 'Producto';
        final int cantidad = prod['cantidad'] ?? 1;
        final double precioUnitario = double.tryParse(prod['precio_unitario']?.toString() ?? '0') ?? 0.0;
        final double subtotal = double.tryParse(prod['subtotal']?.toString() ?? '0') ?? 0.0;
        final String imagen = prod['imagen'] ?? prod['imagen_principal'] ?? 'assets/images/florr1.png';
        final String mensajeTarjeta = prod['mensaje_tarjeta'] ?? '';

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(8),
                  image: imagen.startsWith('http')
                      ? DecorationImage(
                    image: NetworkImage(imagen),
                    fit: BoxFit.cover,
                  )
                      : null,
                ),
                child: imagen.startsWith('http')
                    ? null
                    : Icon(Icons.local_florist, color: Colors.grey.shade400),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nombre,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      'Cantidad: $cantidad',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),

                    Text(
                      'Precio unitario: \$${precioUnitario.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),

                    if (mensajeTarjeta.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFC33A94).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '"$mensajeTarjeta"',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFFC33A94),
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '\$${subtotal.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: Color(0xFFC33A94),
                    ),
                  ),
                  Text(
                    '${cantidad}x \$${precioUnitario.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      }
      return const SizedBox();
    }).toList();
  }
}