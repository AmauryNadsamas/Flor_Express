import 'package:flutter/material.dart';
import 'package:floreriaexpressapp/Florerias/menu_inferior_florerias.dart';
import 'package:floreriaexpressapp/servicios/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:cherry_toast/cherry_toast.dart';
import 'package:cherry_toast/resources/arrays.dart';

class MisCalificacionesFlorerias extends StatefulWidget {
  final int idFloreria; // ✅ Recibir el ID como parámetro

  const MisCalificacionesFlorerias({
    super.key,
    required this.idFloreria, // ✅ Hacerlo requerido
  });

  @override
  State<MisCalificacionesFlorerias> createState() => _MisCalificacionesFloreriasState();
}

class _MisCalificacionesFloreriasState extends State<MisCalificacionesFlorerias> {
  final Color verdeLima = const Color(0xFFC3D600);
  final Color grisFondo = const Color(0xFFF6F6F6);
  final Color morado = const Color(0xFFC33A94);

  List<dynamic> _calificaciones = [];
  bool _isLoading = true;
  String _errorMessage = '';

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
    _cargarCalificaciones(); // ✅ Cargar directamente con el ID recibido
  }

  Future<void> _cargarCalificaciones() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      print('🔄 Cargando calificaciones para florería ID: ${widget.idFloreria}');

      final response = await ApiService.obtenerCalificacionesFloreria(widget.idFloreria);

      print('🔍 RESPUESTA API: ${response['success']}');
      print('📊 TOTAL CALIFICACIONES: ${response['calificaciones']?.length ?? 0}');

      if (response['success'] == true) {
        setState(() {
          _calificaciones = response['calificaciones'] ?? [];
          _isLoading = false;
        });
        _mostrarInfo('Calificaciones cargadas correctamente');
      } else {
        setState(() {
          _isLoading = false;
          _errorMessage = response['message'] ?? 'Error al cargar calificaciones';
        });
        _mostrarError(_errorMessage);
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Error de conexión: $e';
      });
      _mostrarError(_errorMessage);
    }
  }

  Future<void> _recargarCalificaciones() async {
    await _cargarCalificaciones();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: grisFondo,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 🔹 Encabezado
              Container(
                height: 65,
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFAFC000), const Color(0xFFC3D600)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        child: const Icon(Icons.arrow_back, color: Colors.white, size: 24),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        "Mis Calificaciones",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 22,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // 🔸 Contenido principal
              Expanded(
                child: _buildContent(),
              ),
            ],
          ),
        ),
      ),
      //bottomNavigationBar: const MenuInferiorFlorerias(),
    );
  }

  // ... (el resto del código permanece igual)
  Widget _buildContent() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFC3D600)),
        ),
      );
    }

    if (_errorMessage.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              color: Colors.grey,
              size: 64,
            ),
            const SizedBox(height: 16),
            Text(
              _errorMessage,
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 16,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _recargarCalificaciones,
              style: ElevatedButton.styleFrom(
                backgroundColor: verdeLima,
                foregroundColor: Colors.white,
              ),
              child: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }

    if (_calificaciones.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.star_outline,
              color: Colors.grey,
              size: 64,
            ),
            const SizedBox(height: 16),
            const Text(
              'No hay calificaciones disponibles',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tus clientes aparecerán aquí cuando te califiquen',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _recargarCalificaciones,
      color: verdeLima,
      child: ListView.builder(
        itemCount: _calificaciones.length,
        itemBuilder: (context, index) {
          final calificacion = _calificaciones[index];
          return _CalificacionItem(
            producto: calificacion['producto_nombre'] ?? 'Producto',
            pedido: calificacion['pedido_id'] ?? '#000',
            estrellas: calificacion['calificacion'] ?? 0,
            comentario: calificacion['comentario'] ?? 'Sin comentario',
            imagenUrl: calificacion['imagen'],
            fecha: calificacion['fecha'],
          );
        },
      ),
    );
  }
}

// 🔹 Widget de una calificación individual (código igual)
class _CalificacionItem extends StatelessWidget {
  final String producto;
  final String pedido;
  final int estrellas;
  final String comentario;
  final String? imagenUrl;
  final String? fecha;

  const _CalificacionItem({
    required this.producto,
    required this.pedido,
    required this.estrellas,
    required this.comentario,
    this.imagenUrl,
    this.fecha,
  });

  String _formatearFecha(String? fecha) {
    if (fecha == null) return '';

    try {
      final dateTime = DateTime.parse(fecha);
      return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return fecha;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Imagen del producto
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              imagenUrl ?? 'assets/images/florr1.png',
              width: 60,
              height: 60,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Image.asset(
                  'assets/images/florr1.png',
                  width: 60,
                  height: 60,
                  fit: BoxFit.cover,
                );
              },
            ),
          ),
          const SizedBox(width: 12),

          // Información del producto y cliente
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Fecha
                if (fecha != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      _formatearFecha(fecha),
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                  ),

                Text(
                  producto,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "Pedido: $pedido",
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 6),

                // Estrellas + puntuación
                Row(
                  children: [
                    Row(
                      children: List.generate(
                        5,
                            (index) => Icon(
                          index < estrellas
                              ? Icons.star
                              : Icons.star_border,
                          color: const Color(0xFFFFC107),
                          size: 18,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      "$estrellas.0",
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),
                Text(
                  comentario,
                  style: const TextStyle(
                    color: Colors.black54,
                    fontSize: 13,
                    height: 1.3,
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