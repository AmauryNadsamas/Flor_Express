import 'package:floreriaexpressapp/Florerias/mas_florerias.dart';
import 'package:floreriaexpressapp/Florerias/notificaciones_florerias.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:floreriaexpressapp/Florerias/menu_inferior_florerias.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';
import 'dart:io';
import 'package:excel/excel.dart';
import 'package:floreriaexpressapp/servicios/api_service.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:flutter/services.dart';
import 'package:cherry_toast/cherry_toast.dart';
import 'package:cherry_toast/resources/arrays.dart';
import 'package:shared_preferences/shared_preferences.dart';

class EstadisticasFlorerias extends StatefulWidget {
  final int idFloreria;
  final int idUsuario;
  final String nombreFloreria;
  final String fotoPerfil;

  const EstadisticasFlorerias({
    super.key,
    required this.idFloreria,
    required this.idUsuario, // AGREGAR AL CONSTRUCTOR
    required this.nombreFloreria,
    required this.fotoPerfil, // AGREGAR AL CONSTRUCTOR
  });

  @override
  State<EstadisticasFlorerias> createState() => _EstadisticasFloreriasState();
}

class _EstadisticasFloreriasState extends State<EstadisticasFlorerias> {
  int _selectedIndex = 2;
  bool _cargando = true;
  bool _error = false;

  // Filtros mejorados
  DateTime _fechaInicio = DateTime.now().subtract(const Duration(days: 30));
  DateTime _fechaFin = DateTime.now();
  String _tipoGrafica = 'barras';
  String _periodo = 'semanal'; // diario, semanal, mensual, anual

  // Datos esenciales
  List<Map<String, dynamic>> _ventasData = [];
  List<Map<String, dynamic>> _productosVendidos = [];
  List<Map<String, dynamic>> _resenas = [];
  Map<String, dynamic> _resumenGeneral = {};
  Map<String, dynamic> _crecimiento = {};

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
    _cargarDatosEstadisticas();
  }

  Future<void> _cargarDatosEstadisticas() async {
    try {
      setState(() {
        _cargando = true;
      });

      final response = await ApiService.obtenerEstadisticasDetalladas(
        widget.idFloreria,
        fechaInicio: _fechaInicio,
        fechaFin: _fechaFin,
        periodo: _periodo,
      );

      if (mounted) {
        setState(() {
          if (response['success'] == true) {
            // Datos de ventas
            _ventasData = List<Map<String, dynamic>>.from(
                response['ventas_semanales'] ?? response['ventas_data'] ?? []
            );

            // Productos más vendidos
            _productosVendidos = List<Map<String, dynamic>>.from(
                response['productos_mas_vendidos'] ?? []
            );

            // Resumen general
            _resumenGeneral = response['resumen_general'] ?? {};

            // Reseñas
            _resenas = List<Map<String, dynamic>>.from(
                response['resenas'] ?? []
            );

          } else {
            _cargarDatosPorDefecto();
            _error = true;
            _mostrarError('Error al cargar estadísticas');
          }
          _cargando = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _cargando = false;
          _error = true;
          _cargarDatosPorDefecto();
        });
        _mostrarError('Error de conexión: $e');
      }
    }
  }

  void _cargarDatosPorDefecto() {
    _ventasData = [];
    _productosVendidos = [];
    _resumenGeneral = {
      'total_ventas': 0,
      'total_pedidos': 0,
      'ticket_promedio': 0,
    };
    _resenas = [];
    _crecimiento = {'porcentaje': 0.0, 'tendencia': 'estable'};
  }

  Map<String, dynamic> _calcularCrecimiento() {
    if (_ventasData.length < 2) {
      return {'porcentaje': 0.0, 'tendencia': 'estable'};
    }

    final ventasActual = _ventasData.isNotEmpty ? _parseDouble(_ventasData.last['ingresos']) : 0;
    final ventasAnterior = _ventasData.length > 1 ? _parseDouble(_ventasData[_ventasData.length - 2]['ingresos']) : 0;

    double porcentaje = 0.0;
    if (ventasAnterior > 0) {
      porcentaje = ((ventasActual - ventasAnterior) / ventasAnterior) * 100;
    }

    return {
      'porcentaje': porcentaje,
      'tendencia': porcentaje > 0 ? 'positiva' : porcentaje < 0 ? 'negativa' : 'estable'
    };
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  Future<void> _seleccionarFechaInicio() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _fechaInicio,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: ColorScheme.light(
              primary: Color(0xFFAFC000),     // VERDE LIMA
              onPrimary: Colors.white,        // BLANCO
              surface: Colors.white,          // BLANCO
              onSurface: Color(0xFF616161),   // MORADO
            ),
            dialogBackgroundColor: Colors.white,
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _fechaInicio) {
      setState(() {
        _fechaInicio = picked;
      });
      _cargarDatosEstadisticas();
    }
  }

  Future<void> _seleccionarFechaFin() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _fechaFin,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: ColorScheme.light(
              primary: Color(0xFFAFC000),     // VERDE LIMA
              onPrimary: Colors.white,        // BLANCO
              surface: Colors.white,          // BLANCO
              onSurface: Color(0xFF616161),   // MORADO
            ),
            dialogBackgroundColor: Colors.white,
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _fechaFin) {
      setState(() {
        _fechaFin = picked;
      });
      _cargarDatosEstadisticas();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: SafeArea(
        child: _cargando
            ? _buildCargando()
            : _error
            ? _buildError()
            : _buildContenido(),
      ),
      //bottomNavigationBar: MenuInferiorFlorerias(
      // currentIndex: _selectedIndex,
      // onTap: _onItemTapped,
      //),
    );
  }

  Widget _buildCargando() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: Color(0xFFAFC000)),
          SizedBox(height: 16),
          Text('Cargando estadísticas...'),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 50, color: Colors.red),
          const SizedBox(height: 16),
          const Text(
            'Error al cargar las estadísticas',
            style: TextStyle(fontSize: 16, color: Colors.red),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: _cargarDatosEstadisticas,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFAFC000),
            ),
            child: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }

  Widget _buildContenido() {
    const Color morado = Color(0xFFC33A94);
    const Color verdeLima = Color(0xFFAFC000);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Encabezado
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
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Estadísticas',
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
                          onTap: () async {
                            print("🎯 Navegando a MasFlorerias");

                            // Obtener datos reales desde SharedPreferences
                            SharedPreferences prefs = await SharedPreferences.getInstance();
                            int idUsuario = prefs.getInt('idUsuario') ?? 0;
                            String fotoPerfil = prefs.getString('fotoPerfil') ?? '';
                            String nombreFloreria = prefs.getString('nombreFloreria') ?? widget.nombreFloreria;

                            if (idUsuario == 0) {
                              print("⚠️ Usuario no encontrado");
                              // Puedes mostrar un mensaje al usuario si quieres
                            }

                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => MasFlorerias(
                                idFloreria: widget.idFloreria,
                                idUsuario: idUsuario,
                                nombreFloreria: nombreFloreria,
                                fotoPerfil: fotoPerfil,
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
          ),

          const SizedBox(height: 16),

          // Filtros mejorados
          _buildFiltros(),

          const SizedBox(height: 16),

          // Botones de exportación
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _buildBotonExportacion(
                  'Excel',
                  Icons.table_chart,
                  Color(0xFFAFC000),
                  _generarExcel,
                ),
                const SizedBox(width: 8),
                _buildBotonExportacion(
                  'PDF',
                  Icons.picture_as_pdf,
                  morado,
                  _generarPDF,
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Resumen General Mejorado
          _buildResumenGeneral(),

          const SizedBox(height: 20),

          // Selector de tipo de gráfica
          _buildSelectorGrafica(),

          const SizedBox(height: 20),

          // Gráficas con el tipo seleccionado
          ..._buildTodasLasGraficas(),

          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildFiltros() {
    return _buildTarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Filtros',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 12),

          // Fechas
          // Fechas
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Fecha Inicio', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    GestureDetector(
                      onTap: _seleccionarFechaInicio,
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 4,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.calendar_today, size: 16, color: Colors.grey),
                            SizedBox(width: 8),
                            Text(
                              DateFormat('dd/MM/yyyy').format(_fechaInicio),
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Fecha Fin', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    GestureDetector(
                      onTap: _seleccionarFechaFin,
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 4,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.calendar_today, size: 16, color: Colors.grey),
                            SizedBox(width: 8),
                            Text(
                              DateFormat('dd/MM/yyyy').format(_fechaFin),
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Selector de período
          DropdownButtonFormField<String>(
            value: _periodo,
            onChanged: (value) {
              setState(() {
                _periodo = value!;
              });
              _cargarDatosEstadisticas();
            },
            items: [
              DropdownMenuItem(
                value: 'diario',
                child: Text('Diario', style: TextStyle(color: Colors.black87)),
              ),
              DropdownMenuItem(
                value: 'semanal',
                child: Text('Semanal', style: TextStyle(color: Colors.black87)),
              ),
              DropdownMenuItem(
                value: 'mensual',
                child: Text('Mensual', style: TextStyle(color: Colors.black87)),
              ),
              DropdownMenuItem(
                value: 'anual',
                child: Text('Anual', style: TextStyle(color: Colors.black87)),
              ),
            ],
            decoration: InputDecoration(
              labelText: 'Período de análisis',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide(color: Colors.grey.shade400),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide(color: Colors.grey.shade400),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide(color: Color(0xFFAFC000), width: 2),
              ),
              labelStyle: TextStyle(color: Colors.grey.shade600),
              floatingLabelStyle: TextStyle(color: Color(0xFFAFC000)),
              filled: true,
              fillColor: Colors.white,
              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            dropdownColor: Colors.white, // 🔥 ESTA LÍNEA HACE EL FONDO BLANCO
            icon: Icon(Icons.arrow_drop_down, color: Colors.grey.shade600),
            iconSize: 28,
            style: TextStyle(color: Colors.black87, fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildResumenGeneral() {
    final crecimientoPorcentaje = _crecimiento['porcentaje'] ?? 0.0;
    final tendencia = _crecimiento['tendencia'] ?? 'estable';
    final colorCrecimiento = tendencia == 'positiva' ? Colors.green : tendencia == 'negativa' ? Colors.red : Colors.grey;

    return _buildTarjeta(
      child: Column(
        children: [
          const Text(
            'Resumen General',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildTarjetaResumen(
                'Total Ventas',
                '\$${_formatNumber(_parseDouble(_resumenGeneral['total_ventas'] ?? 0).toInt())}',
                Icons.attach_money,
                Colors.green,
              ),
              _buildTarjetaResumen(
                'Pedidos',
                '${_resumenGeneral['total_pedidos'] ?? '0'}',
                Icons.shopping_cart,
                const Color(0xFFC33A94),
              ),
              _buildTarjetaResumen(
                'Ticket Prom.',
                '\$${_formatNumber(_parseDouble(_resumenGeneral['ticket_promedio'] ?? 0).toInt())}',
                Icons.receipt,
                const Color(0xFF3498db),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colorCrecimiento.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  tendencia == 'positiva' ? Icons.trending_up :
                  tendencia == 'negativa' ? Icons.trending_down : Icons.trending_flat,
                  color: colorCrecimiento,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'Crecimiento: ${crecimientoPorcentaje.toStringAsFixed(1)}%',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: colorCrecimiento,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatNumber(int number) {
    if (number >= 1000) {
      double result = number / 1000;
      return '${result.toStringAsFixed(result.truncateToDouble() == result ? 0 : 1)}K';
    }
    return number.toString();
  }

  Widget _buildTarjetaResumen(String titulo, String valor, IconData icono, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icono, color: color, size: 20),
        ),
        const SizedBox(height: 4),
        Text(
          titulo,
          style: const TextStyle(fontSize: 12, color: Colors.grey),
        ),
        const SizedBox(height: 4),
        Text(
          valor,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget _buildSelectorGrafica() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Wrap(
        spacing: 8,
        children: [
          _buildChipGrafica('Barras', 'barras', Icons.bar_chart),
          _buildChipGrafica('Líneas', 'lineas', Icons.show_chart),
          _buildChipGrafica('Pastel', 'pastel', Icons.pie_chart),
        ],
      ),
    );
  }

  Widget _buildChipGrafica(String texto, String tipo, IconData icono) {
    return ChoiceChip(
      backgroundColor: Colors.white,
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 16),
          const SizedBox(width: 4),
          Text(texto),
        ],
      ),
      selected: _tipoGrafica == tipo,
      onSelected: (selected) {
        setState(() {
          _tipoGrafica = tipo;
        });
      },
      selectedColor: const Color(0xFFAFC000),
      labelStyle: TextStyle(

        color: _tipoGrafica == tipo ? Colors.white : Colors.black,
      ),
    );
  }

  List<Widget> _buildTodasLasGraficas() {
    return [
      // Gráfica de Ventas
      _buildTarjeta(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.trending_up, size: 18, color: Color(0xFFAFC000)),
                const SizedBox(width: 8),
                const Text(
                  'Evolución de Ventas',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Período: ${_getPeriodoTexto()}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 220,
              child: _ventasData.isNotEmpty ? _buildGraficaVentas() : _buildSinDatos(),
            ),
            const SizedBox(height: 8),
            _buildLeyendaVentas(),
          ],
        ),
      ),

      const SizedBox(height: 20),

      // Gráfica de Productos Más Vendidos
      _buildTarjeta(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.star, size: 18, color: Color(0xFFC33A94)),
                const SizedBox(width: 8),
                const Text(
                  'Productos Más Vendidos',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 220,
              child: _productosVendidos.isNotEmpty ? _buildGraficaProductos() : _buildSinDatos(),
            ),
            const SizedBox(height: 8),
            _buildLeyendaProductos(),
          ],
        ),
      ),

      const SizedBox(height: 20),

      // Gráfica de Reseñas
      _buildTarjeta(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.rate_review, size: 18, color: Color(0xFF3498db)),
                const SizedBox(width: 8),
                const Text(
                  'Satisfacción del Cliente',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 220,
              child: _resenas.isNotEmpty ? _buildGraficaResenas() : _buildSinDatos(),
            ),
            const SizedBox(height: 8),
            _buildLeyendaResenas(),
          ],
        ),
      ),
    ];
  }

  Widget _buildSinDatos() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.bar_chart, size: 50, color: Colors.grey[400]),
          const SizedBox(height: 8),
          Text(
            'No hay datos disponibles',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  String _getPeriodoTexto() {
    switch (_periodo) {
      case 'diario': return 'Días';
      case 'semanal': return 'Semanas';
      case 'mensual': return 'Meses';
      case 'anual': return 'Años';
      default: return 'Semanas';
    }
  }

  Widget _buildGraficaVentas() {
    final maxVentas = _ventasData.fold<double>(0, (max, item) {
      final ventas = _parseDouble(item['ventas']);
      return ventas > max ? ventas : max;
    });

    switch (_tipoGrafica) {
      case 'lineas':
        return LineChart(
          LineChartData(
            gridData: FlGridData(
              show: true,
              drawVerticalLine: true,
              horizontalInterval: maxVentas > 0 ? maxVentas / 4 : 1,
            ),
            titlesData: FlTitlesData(
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) {
                    final index = value.toInt();
                    if (index >= 0 && index < _ventasData.length) {
                      return Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Text(
                          _ventasData[index]['periodo'] ?? _ventasData[index]['semana'] ?? '${index + 1}',
                          style: const TextStyle(fontSize: 10),
                        ),
                      );
                    }
                    return const Text('');
                  },
                ),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) {
                    return Text(
                      value.toInt().toString(),
                      style: const TextStyle(fontSize: 10),
                    );
                  },
                  interval: maxVentas > 0 ? maxVentas / 4 : 1,
                ),
              ),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            ),
            borderData: FlBorderData(show: true),
            lineBarsData: [
              LineChartBarData(
                spots: _ventasData.asMap().entries.map((entry) {
                  final index = entry.key;
                  final data = entry.value;
                  final ventas = _parseDouble(data['ventas']);
                  return FlSpot(index.toDouble(), ventas);
                }).toList(),
                isCurved: true,
                color: const Color(0xFFAFC000),
                barWidth: 4,
                belowBarData: BarAreaData(
                  show: true,
                  color: const Color(0xFFAFC000).withOpacity(0.3),
                ),
              ),
            ],
          ),
        );

      case 'pastel':
        final totalVentas = _ventasData.fold<double>(0, (sum, item) => sum + _parseDouble(item['ventas']));
        return PieChart(
          PieChartData(
            sections: _ventasData.asMap().entries.map((entry) {
              final index = entry.key;
              final data = entry.value;
              final ventas = _parseDouble(data['ventas']);
              final porcentaje = totalVentas > 0 ? ventas / totalVentas : 0;
              return PieChartSectionData(
                color: _getColorPorIndice(index),
                value: ventas,
                title: '${(porcentaje * 100).toStringAsFixed(0)}%',
                radius: 40,
                titleStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              );
            }).toList(),
          ),
        );

      default: // barras
        return BarChart(
          BarChartData(
            alignment: BarChartAlignment.spaceAround,
            borderData: FlBorderData(show: true),
            titlesData: FlTitlesData(
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) {
                    final index = value.toInt();
                    if (index >= 0 && index < _ventasData.length) {
                      return Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Text(
                          _ventasData[index]['periodo'] ?? _ventasData[index]['semana'] ?? '${index + 1}',
                          style: const TextStyle(fontSize: 10),
                        ),
                      );
                    }
                    return const Text('');
                  },
                ),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) {
                    return Text(
                      value.toInt().toString(),
                      style: const TextStyle(fontSize: 10),
                    );
                  },
                  interval: maxVentas > 0 ? maxVentas / 4 : 1,
                ),
              ),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            ),
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: maxVentas > 0 ? maxVentas / 4 : 1,
            ),
            barGroups: _ventasData.asMap().entries.map((entry) {
              final index = entry.key;
              final data = entry.value;
              final ventas = _parseDouble(data['ventas']);
              return BarChartGroupData(
                x: index,
                barRods: [
                  BarChartRodData(
                    toY: ventas,
                    color: const Color(0xFFB5E100),
                    width: 22,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ],
              );
            }).toList(),
          ),
        );
    }
  }

  Widget _buildLeyendaVentas() {
    final totalVentas = _ventasData.fold<double>(0, (sum, item) => sum + _parseDouble(item['ingresos']));
    final totalPedidos = _ventasData.fold<int>(0, (sum, item) => sum + _parseInt(item['ventas']));

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Total Período:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            Text(
              '\$${_formatNumber(totalVentas.toInt())} • $totalPedidos pedidos',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFFAFC000)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_ventasData.isNotEmpty)
          ..._ventasData.asMap().entries.map((entry) {
            final index = entry.key;
            final data = entry.value;
            final ventas = _parseDouble(data['ventas']);
            final ingresos = _parseDouble(data['ingresos']);
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: _getColorPorIndice(index),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${data['periodo'] ?? data['semana'] ?? 'Período ${index + 1}'}:',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  Text(
                    '${ventas.toInt()} ventas',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '\$${_formatNumber(ingresos.toInt())}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            );
          }).toList()
        else
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'No hay datos de ventas en el período seleccionado',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),
      ],
    );
  }

  Widget _buildGraficaProductos() {
    final maxVentas = _productosVendidos.fold<double>(0, (max, item) {
      final ventas = _parseInt(item['ventas']).toDouble();
      return ventas > max ? ventas : max;
    });

    switch (_tipoGrafica) {
      case 'lineas':
        return LineChart(
          LineChartData(
            gridData: FlGridData(
              show: true,
              drawVerticalLine: true,
              horizontalInterval: maxVentas > 0 ? maxVentas / 4 : 1,
            ),
            titlesData: FlTitlesData(
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) {
                    return Text(
                      value.toInt().toString(),
                      style: const TextStyle(fontSize: 10),
                    );
                  },
                  interval: maxVentas > 0 ? maxVentas / 4 : 1,
                ),
              ),
              bottomTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            ),
            borderData: FlBorderData(show: true),
            lineBarsData: [
              LineChartBarData(
                spots: _productosVendidos.asMap().entries.map((entry) {
                  final index = entry.key;
                  final data = entry.value;
                  final ventas = _parseInt(data['ventas']).toDouble();
                  return FlSpot(index.toDouble(), ventas);
                }).toList(),
                isCurved: true,
                color: const Color(0xFFC33A94),
                barWidth: 4,
                belowBarData: BarAreaData(
                  show: true,
                  color: const Color(0xFFC33A94).withOpacity(0.3),
                ),
              ),
            ],
          ),
        );

      case 'pastel':
        final totalVentas = _productosVendidos.fold<int>(0, (sum, item) => sum + _parseInt(item['ventas']));
        return PieChart(
          PieChartData(
            sections: _productosVendidos.asMap().entries.map((entry) {
              final index = entry.key;
              final data = entry.value;
              final ventas = _parseInt(data['ventas']);
              final porcentaje = totalVentas > 0 ? ventas / totalVentas : 0;
              return PieChartSectionData(
                color: _getColorPorIndice(index),
                value: ventas.toDouble(),
                title: '${(porcentaje * 100).toStringAsFixed(0)}%',
                radius: 40,
                titleStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              );
            }).toList(),
          ),
        );

      default: // barras
        return BarChart(
          BarChartData(
            alignment: BarChartAlignment.spaceAround,
            borderData: FlBorderData(show: true),
            titlesData: FlTitlesData(
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) {
                    return Text(
                      value.toInt().toString(),
                      style: const TextStyle(fontSize: 10),
                    );
                  },
                  interval: maxVentas > 0 ? maxVentas / 4 : 1,
                ),
              ),
              bottomTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            ),
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: maxVentas > 0 ? maxVentas / 4 : 1,
            ),
            barGroups: _productosVendidos.asMap().entries.map((entry) {
              final index = entry.key;
              final data = entry.value;
              final ventas = _parseInt(data['ventas']).toDouble();
              return BarChartGroupData(
                x: index,
                barRods: [
                  BarChartRodData(
                    toY: ventas,
                    color: const Color(0xFFC33A94),
                    width: 22,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ],
              );
            }).toList(),
          ),
        );
    }
  }

  Widget _buildLeyendaProductos() {
    final totalVentas = _productosVendidos.fold<int>(0, (sum, item) => sum + _parseInt(item['ventas']));

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Total productos vendidos:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            Text(
              '$totalVentas unidades',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFFC33A94)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_productosVendidos.isNotEmpty)
          ..._productosVendidos.asMap().entries.map((entry) {
            final index = entry.key;
            final data = entry.value;
            final ventas = _parseInt(data['ventas']);
            final porcentaje = _parseDouble(data['porcentaje']) * 100;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: _getColorPorIndice(index),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data['nombre_articulo'] ?? 'Producto',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          '$ventas ventas • ${porcentaje.toStringAsFixed(1)}%',
                          style: const TextStyle(fontSize: 10, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }).toList()
        else
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'No hay productos vendidos en el período seleccionado',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),
      ],
    );
  }

  Widget _buildGraficaResenas() {
    final calificaciones = Map<int, int>.fromIterable(
      List.generate(5, (i) => i + 1),
      key: (star) => star,
      value: (star) => _resenas.where((r) => _parseInt(r['calificacion']) == star).length,
    );

    final maxResenas = calificaciones.values.fold(0, (max, count) => count > max ? count : max);

    switch (_tipoGrafica) {
      case 'lineas':
        return LineChart(
          LineChartData(
            gridData: FlGridData(
              show: true,
              drawVerticalLine: true,
              horizontalInterval: maxResenas > 0 ? maxResenas / 4 : 1,
            ),
            titlesData: FlTitlesData(
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) {
                    return Text(
                      value.toInt().toString(),
                      style: const TextStyle(fontSize: 10),
                    );
                  },
                  interval: maxResenas > 0 ? maxResenas / 4 : 1,
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) {
                    final star = value.toInt();
                    if (star >= 1 && star <= 5) {
                      return Text('$star★', style: const TextStyle(fontSize: 10));
                    }
                    return const Text('');
                  },
                ),
              ),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            ),
            borderData: FlBorderData(show: true),
            lineBarsData: [
              LineChartBarData(
                spots: calificaciones.entries.map((entry) {
                  final star = entry.key;
                  final count = entry.value;
                  return FlSpot(star.toDouble(), count.toDouble());
                }).toList(),
                isCurved: true,
                color: const Color(0xFF3498db),
                barWidth: 4,
                belowBarData: BarAreaData(
                  show: true,
                  color: const Color(0xFF3498db).withOpacity(0.3),
                ),
              ),
            ],
          ),
        );

      case 'pastel':
        final totalResenas = calificaciones.values.fold(0, (a, b) => a + b);
        return PieChart(
          PieChartData(
            sections: calificaciones.entries.map((entry) {
              final star = entry.key;
              final count = entry.value;
              final porcentaje = totalResenas > 0 ? count / totalResenas : 0;
              return PieChartSectionData(
                color: _getColorPorIndice(star - 1),
                value: count.toDouble(),
                title: '${star}★\n${(porcentaje * 100).toStringAsFixed(0)}%',
                radius: 40,
                titleStyle: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              );
            }).toList(),
          ),
        );

      default: // barras
        return BarChart(
          BarChartData(
            alignment: BarChartAlignment.spaceAround,
            borderData: FlBorderData(show: true),
            titlesData: FlTitlesData(
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) {
                    return Text(
                      value.toInt().toString(),
                      style: const TextStyle(fontSize: 10),
                    );
                  },
                  interval: maxResenas > 0 ? maxResenas / 4 : 1,
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) {
                    final star = value.toInt();
                    if (star >= 1 && star <= 5) {
                      return Text('$star★', style: const TextStyle(fontSize: 10));
                    }
                    return const Text('');
                  },
                ),
              ),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            ),
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: maxResenas > 0 ? maxResenas / 4 : 1,
            ),
            barGroups: calificaciones.entries.map((entry) {
              final star = entry.key;
              final count = entry.value;
              return BarChartGroupData(
                x: star,
                barRods: [
                  BarChartRodData(
                    toY: count.toDouble(),
                    color: _getColorPorIndice(star - 1),
                    width: 22,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ],
              );
            }).toList(),
          ),
        );
    }
  }

  Widget _buildLeyendaResenas() {
    final totalResenas = _resenas.length;
    final promedio = totalResenas > 0
        ? _resenas.fold(0, (sum, r) => sum + _parseInt(r['calificacion'])) / totalResenas
        : 0;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Calificación promedio:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            Row(
              children: [
                Text(
                  promedio.toStringAsFixed(1),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.yellow),
                ),
                const SizedBox(width: 4),
                ...List.generate(5, (index) {
                  return Icon(
                    index < promedio.floor() ? Icons.star :
                    (index < promedio.ceil() ? Icons.star_half : Icons.star_border),
                    size: 16,
                    color: Colors.yellow,
                  );
                }),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Total reseñas: $totalResenas',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            if (_resenas.isNotEmpty)
              Text(
                'Última: ${DateFormat('dd/MM').format(DateTime.parse(_resenas.last['fecha']))}',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
          ],
        ),
      ],
    );
  }

  // Métodos auxiliares para parseo seguro
  int _parseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) {
      try {
        return int.tryParse(value) ?? 0;
      } catch (e) {
        return 0;
      }
    }
    return 0;
  }

  double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) {
      try {
        return double.tryParse(value) ?? 0.0;
      } catch (e) {
        return 0.0;
      }
    }
    return 0.0;
  }

  Color _getColorPorIndice(int index) {
    final colors = [
      const Color(0xFFAFC000),
      const Color(0xFFC33A94),
      const Color(0xFF3498db),
      const Color(0xFFe74c3c),
      const Color(0xFF2ecc71),
      const Color(0xFFf39c12),
    ];
    return colors[index % colors.length];
  }

  // Widgets auxiliares reutilizables
  Widget _buildIconoCircular(IconData icono, Color color) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Color(0xFFAFC000),
        shape: BoxShape.circle,
      ),
      child: Icon(icono, color: Colors.white, size: 24),
    );
  }

  Widget _buildBotonExportacion(String texto, IconData icono, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, color: Colors.white, size: 18),
            const SizedBox(width: 5),
            Text(
              texto,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTarjeta({required Widget child}) {

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
        ),
        child: child,
      ),
    );
  }

  // Generación de PDF mejorada
  Future<void> _generarPDF() async {
    try {
      final pdf = await _crearPDFCompleto();
      await Printing.layoutPdf(
        onLayout: (format) async => pdf.save(),
      );
      _mostrarExito('PDF generado correctamente');
    } catch (e) {
      _mostrarError('Error al generar PDF: $e');
    }
  }

  // Agrega esta función para cargar la imagen del logo
  Future<pw.Image?> _cargarLogo() async {
    try {
      // Opción 1: Si tienes el logo en assets
      final imageData = await rootBundle.load('assets/images/florExplress.png');
      final image = pw.MemoryImage(imageData.buffer.asUint8List());
      return pw.Image(image);

    } catch (e) {
      print('❌ Error cargando logo: $e');
      return null;
    }
  }

  Future<pw.Document> _crearPDFCompleto() async {
    final pdf = pw.Document();

    // Cargar el logo
    final logoImage = await _cargarLogo();

    // Definir colores
    final verdeLima = PdfColor.fromInt(0xFFAFC000);
    final gris = PdfColor.fromInt(0xFFEEEEEE);
    final Negro = PdfColor.fromInt(0xFF000000);

    // Estilos con colores de Flor Express
    final estiloTitulo = pw.TextStyle(
      fontSize: 20,
      fontWeight: pw.FontWeight.bold,
      color: verdeLima,
    );

    final estiloSubtitulo = pw.TextStyle(
      fontSize: 16,
      fontWeight: pw.FontWeight.bold,
      color: verdeLima,
    );

    final estiloNormal = pw.TextStyle(fontSize: 12);
    final estiloEncabezadoTabla = pw.TextStyle(
      fontSize: 12,
      fontWeight: pw.FontWeight.bold,
      color: PdfColors.white,
    );

    final estiloResaltado = pw.TextStyle(
      fontSize: 12,
      fontWeight: pw.FontWeight.bold,
      color: verdeLima,
    );

    pdf.addPage(
      pw.MultiPage(
        build: (context) => [
          // ENCABEZADO CON LOGO Y NOMBRE DE LA EMPRESA EN CONTENEDOR VERDE LIMA
          pw.Container(
            decoration: pw.BoxDecoration(
              color: verdeLima,
              borderRadius: pw.BorderRadius.circular(12),
            ),
            padding: const pw.EdgeInsets.all(16),
            child: pw.Row(
              children: [
                // Logo con imagen o fallback EN CÍRCULO BLANCO
                if (logoImage != null)
                  pw.Container(
                    width: 50,
                    height: 50,
                    decoration: pw.BoxDecoration(
                      color: PdfColors.white,
                      shape: pw.BoxShape.circle,
                    ),
                    child: pw.Center(
                      child: pw.Container(
                        width: 45,
                        height: 45,
                        child: logoImage,// Usar la imagen cargada
                      ),
                    ),
                  )
                else
                // Fallback si no se carga la imagen
                  pw.Container(
                    width: 50,
                    height: 50,
                    decoration: pw.BoxDecoration(
                      color: PdfColors.white,
                      shape: pw.BoxShape.circle,
                    ),
                    child: pw.Center(
                      child: pw.Text(
                        'FE',
                        style: pw.TextStyle(
                          color: verdeLima,
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                pw.SizedBox(width: 15),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'FLOR EXPRESS',
                      style: pw.TextStyle(
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.white,
                      ),
                    ),
                    pw.Text(
                      'Reporte de Estadísticas',
                      style: pw.TextStyle(
                        fontSize: 12,
                        color: PdfColors.white,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 20),

          // INFORMACIÓN DEL REPORTE
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: gris,
              border: pw.Border.all(color: verdeLima),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Florería: ${widget.nombreFloreria}',
                  style: estiloResaltado,
                ),
                pw.SizedBox(height: 5),
                pw.Text(
                  'Fecha: ${DateFormat('dd/MM/yyyy').format(DateTime.now())}',
                  style: estiloNormal,
                ),
                pw.Text(
                  'Período: ${DateFormat('dd/MM/yyyy').format(_fechaInicio)} - ${DateFormat('dd/MM/yyyy').format(_fechaFin)}',
                  style: estiloNormal,
                ),
                pw.Text(
                  'Tipo de análisis: ${_periodo.toUpperCase()}',
                  style: estiloNormal,
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 25),

          // RESUMEN GENERAL CON DISEÑO MEJORADO
          pw.Header(level: 1, child: pw.Text('Resumen General', style: estiloSubtitulo)),
          pw.TableHelper.fromTextArray(
            context: context,
            data: [
              ['Métrica', 'Valor'],
              ['Total Ventas', '\$${_resumenGeneral['total_ventas'] ?? '0'}'],
              ['Total Pedidos', '${_resumenGeneral['total_pedidos'] ?? '0'}'],
              ['Ticket Promedio', '\$${_resumenGeneral['ticket_promedio'] ?? '0'}'],
              ['Crecimiento', '${_crecimiento['porcentaje']?.toStringAsFixed(1) ?? '0'}%'],
            ],
            border: pw.TableBorder.all(color: PdfColors.grey),
            headerStyle: estiloEncabezadoTabla,
            headerDecoration: pw.BoxDecoration(color: verdeLima),
            cellStyle: estiloNormal,
            cellAlignments: {
              0: pw.Alignment.centerLeft,
              1: pw.Alignment.centerRight,
            },
            cellPadding: const pw.EdgeInsets.all(8),
          ),

          pw.SizedBox(height: 25),

          // VENTAS POR PERÍODO
          if (_ventasData.isNotEmpty) ...[
            pw.Header(level: 1, child: pw.Text('Ventas por ${_getPeriodoTexto()}', style: estiloSubtitulo)),
            pw.TableHelper.fromTextArray(
              context: context,
              data: [
                ['Período', 'Ventas', 'Ingresos'],
                ..._ventasData.map((venta) => [
                  venta['periodo'] ?? venta['semana'] ?? 'Período',
                  '${_parseDouble(venta['ventas'])}',
                  '\$${_parseDouble(venta['ingresos'])}'
                ]).toList(),
              ],
              border: pw.TableBorder.all(color: PdfColors.grey),
              headerStyle: estiloEncabezadoTabla,
              headerDecoration: pw.BoxDecoration(color: verdeLima),
              cellStyle: estiloNormal,
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerRight,
                2: pw.Alignment.centerRight,
              },
              cellPadding: const pw.EdgeInsets.all(6),
            ),
            pw.SizedBox(height: 25),
          ],

          // PRODUCTOS MÁS VENDIDOS
          if (_productosVendidos.isNotEmpty) ...[
            pw.Header(level: 1, child: pw.Text('Productos Más Vendidos', style: estiloSubtitulo)),
            pw.TableHelper.fromTextArray(
              context: context,
              data: [
                ['Producto', 'Ventas', 'Participación'],
                ..._productosVendidos.map((producto) => [
                  producto['nombre_articulo'] ?? 'Producto',
                  '${_parseInt(producto['ventas'])}',
                  '${(_parseDouble(producto['porcentaje']) * 100).toStringAsFixed(1)}%'
                ]).toList(),
              ],
              border: pw.TableBorder.all(color: PdfColors.grey),
              headerStyle: estiloEncabezadoTabla,
              headerDecoration: pw.BoxDecoration(color: verdeLima),
              cellStyle: estiloNormal,
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerRight,
                2: pw.Alignment.centerRight,
              },
              cellPadding: const pw.EdgeInsets.all(6),
            ),
            pw.SizedBox(height: 25),
          ],

          // RESEÑAS DE CLIENTES
          if (_resenas.isNotEmpty) ...[
            pw.Header(level: 1, child: pw.Text('Calificaciones de Clientes', style: estiloSubtitulo)),
            pw.TableHelper.fromTextArray(
              context: context,
              data: [
                ['Calificación', 'Comentario', 'Fecha'],
                ..._resenas.map((resena) => [
                  '★' * _parseInt(resena['calificacion']),
                  resena['comentario']?.toString().substring(0, (resena['comentario']?.toString().length ?? 0) > 30 ? 30 : (resena['comentario']?.toString().length ?? 0)) ?? 'Sin comentario',
                  DateFormat('dd/MM/yyyy').format(DateTime.parse(resena['fecha']))
                ]).toList(),
              ],
              border: pw.TableBorder.all(color: PdfColors.grey),
              headerStyle: estiloEncabezadoTabla,
              headerDecoration: pw.BoxDecoration(color: verdeLima),
              cellStyle: estiloNormal,
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerLeft,
                2: pw.Alignment.centerRight,
              },
              cellPadding: const pw.EdgeInsets.all(6),
            ),
          ],

          // PIE DE PÁGINA - CORREGIDO (el texto debe ser blanco sobre fondo verde)
          pw.Container(
            width: double.infinity,
            margin: const pw.EdgeInsets.only(top: 30),
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: verdeLima,
            ),
            child: pw.Center(
              child: pw.Text(
                'Generado por Flor Express - ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}',
                style: pw.TextStyle(
                  fontSize: 10,
                  color: PdfColors.white, // Texto blanco sobre fondo verde
                ),
              ),
            ),
          ),
        ],
      ),
    );

    return pdf;
  }

  // Generación de Excel mejorada
  Future<void> _generarExcel() async {
    try {
      var excel = Excel.createExcel();
      var sheet = excel['Estadisticas'];

      // Encabezado
      sheet.cell(CellIndex.indexByString('A1')).value = TextCellValue('FLOR EXPRESS');
      sheet.cell(CellIndex.indexByString('A2')).value = TextCellValue('Reporte de Estadísticas - ${widget.nombreFloreria}');
      sheet.cell(CellIndex.indexByString('A3')).value = TextCellValue('Fecha: ${DateFormat('dd/MM/yyyy').format(DateTime.now())}');
      sheet.cell(CellIndex.indexByString('A4')).value = TextCellValue('Período: ${DateFormat('dd/MM/yyyy').format(_fechaInicio)} - ${DateFormat('dd/MM/yyyy').format(_fechaFin)}');
      sheet.cell(CellIndex.indexByString('A5')).value = TextCellValue('Tipo de análisis: ${_periodo.toUpperCase()}');

      // Resumen General
      sheet.cell(CellIndex.indexByString('A7')).value = TextCellValue('RESUMEN GENERAL');
      sheet.cell(CellIndex.indexByString('A8')).value = TextCellValue('Total Ventas');
      sheet.cell(CellIndex.indexByString('B8')).value = TextCellValue('\$${_resumenGeneral['total_ventas'] ?? '0'}');
      sheet.cell(CellIndex.indexByString('A9')).value = TextCellValue('Total Pedidos');
      sheet.cell(CellIndex.indexByString('B9')).value = TextCellValue('${_resumenGeneral['total_pedidos'] ?? '0'}');
      sheet.cell(CellIndex.indexByString('A10')).value = TextCellValue('Ticket Promedio');
      sheet.cell(CellIndex.indexByString('B10')).value = TextCellValue('\$${_resumenGeneral['ticket_promedio'] ?? '0'}');
      sheet.cell(CellIndex.indexByString('A11')).value = TextCellValue('Crecimiento');
      sheet.cell(CellIndex.indexByString('B11')).value = TextCellValue('${_crecimiento['porcentaje']?.toStringAsFixed(1) ?? '0'}%');

      // Ventas por Período
      sheet.cell(CellIndex.indexByString('A13')).value = TextCellValue('VENTAS POR ${_getPeriodoTexto().toUpperCase()}');
      sheet.cell(CellIndex.indexByString('A14')).value = TextCellValue('Período');
      sheet.cell(CellIndex.indexByString('B14')).value = TextCellValue('Ventas');
      sheet.cell(CellIndex.indexByString('C14')).value = TextCellValue('Ingresos');

      for (int i = 0; i < _ventasData.length; i++) {
        final data = _ventasData[i];
        sheet.cell(CellIndex.indexByString('A${14 + i}')).value = TextCellValue(data['periodo'] ?? data['semana'] ?? '${i + 1}');
        sheet.cell(CellIndex.indexByString('B${14 + i}')).value = TextCellValue('${_parseDouble(data['ventas'])}');
        sheet.cell(CellIndex.indexByString('C${14 + i}')).value = TextCellValue('\$${_parseDouble(data['ingresos'])}');
      }

      // Productos Más Vendidos
      final startRow = 14 + _ventasData.length + 2;
      sheet.cell(CellIndex.indexByString('A$startRow')).value = TextCellValue('PRODUCTOS MÁS VENDIDOS');
      sheet.cell(CellIndex.indexByString('A${startRow + 1}')).value = TextCellValue('Producto');
      sheet.cell(CellIndex.indexByString('B${startRow + 1}')).value = TextCellValue('Ventas');
      sheet.cell(CellIndex.indexByString('C${startRow + 1}')).value = TextCellValue('Porcentaje');

      for (int i = 0; i < _productosVendidos.length; i++) {
        final data = _productosVendidos[i];
        sheet.cell(CellIndex.indexByString('A${startRow + 2 + i}')).value = TextCellValue(data['nombre_articulo'] ?? 'Producto');
        sheet.cell(CellIndex.indexByString('B${startRow + 2 + i}')).value = TextCellValue('${_parseInt(data['ventas'])}');
        sheet.cell(CellIndex.indexByString('C${startRow + 2 + i}')).value = TextCellValue('${(_parseDouble(data['porcentaje']) * 100).toStringAsFixed(1)}%');
      }

      // Reseñas
      final startRowResenas = startRow + _productosVendidos.length + 4;
      sheet.cell(CellIndex.indexByString('A$startRowResenas')).value = TextCellValue('CALIFICACIONES DE CLIENTES');
      sheet.cell(CellIndex.indexByString('A${startRowResenas + 1}')).value = TextCellValue('Calificación');
      sheet.cell(CellIndex.indexByString('B${startRowResenas + 1}')).value = TextCellValue('Comentario');
      sheet.cell(CellIndex.indexByString('C${startRowResenas + 1}')).value = TextCellValue('Fecha');

      for (int i = 0; i < _resenas.length; i++) {
        final data = _resenas[i];
        sheet.cell(CellIndex.indexByString('A${startRowResenas + 2 + i}')).value = TextCellValue('${'⭐' * _parseInt(data['calificacion'])}');
        sheet.cell(CellIndex.indexByString('B${startRowResenas + 2 + i}')).value = TextCellValue(data['comentario'] ?? 'Sin comentario');
        sheet.cell(CellIndex.indexByString('C${startRowResenas + 2 + i}')).value = TextCellValue(data['fecha'] ?? '');
      }

      final directory = await getTemporaryDirectory();
      final filePath = '${directory.path}/estadisticas_${DateTime.now().millisecondsSinceEpoch}.xlsx';
      final file = File(filePath);
      await file.writeAsBytes(excel.encode()!);

      await OpenFile.open(filePath);
      _mostrarExito('Excel generado correctamente');
    } catch (e) {
      _mostrarError('Error al generar Excel: $e');
    }
  }
}