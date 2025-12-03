import 'package:flutter/material.dart';
import 'package:floreriaexpressapp/Florerias/menu_inferior_florerias.dart';
import 'package:cherry_toast/cherry_toast.dart';
import 'package:cherry_toast/resources/arrays.dart';

class NotificacionesFlorerias extends StatefulWidget {
  const NotificacionesFlorerias({super.key});

  @override
  State<NotificacionesFlorerias> createState() => _NotificacionesFloreriasState();
}

class _NotificacionesFloreriasState extends State<NotificacionesFlorerias> {
  // COLORES DEFINIDOS INTERNAMENTE
  static const Color _verdeLima = Color(0xFFAFC000);
  static const Color _grisFondo = Color(0xFFF6F6F6);
  static const Color _morado = Color(0xFFC33A94);
  static const Color _verdeGradiente = Color(0xFFC3D600);

  // Lista de notificaciones
  List<Map<String, dynamic>> _notificaciones = [
    {
      'id': 1,
      'icono': Icons.shopping_bag_outlined,
      'titulo': "Nuevo Pedido Recibido",
      'descripcion': "Has recibido un nuevo pedido de flores. Revisa los detalles.",
      'tiempo': "Hace 10 minutos",
    },
    {
      'id': 2,
      'icono': Icons.star_border,
      'titulo': "Nueva Calificación",
      'descripcion': "Un cliente calificó tu servicio con 5 estrellas",
      'tiempo': "Hace 1 hora",
    },
    {
      'id': 3,
      'icono': Icons.chat_bubble_outline,
      'titulo': "Mensaje del administrador",
      'descripcion': "Un cliente te ha enviado un mensaje sobre un pedido.",
      'tiempo': "Hace 2 horas",
    },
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

  // Método para eliminar una notificación
  void _eliminarNotificacion(int id) {
    setState(() {
      _notificaciones.removeWhere((notif) => notif['id'] == id);
    });
    _mostrarInfo('Notificación eliminada');
  }

  // Método para limpiar todas las notificaciones
  void _limpiarTodas() {
    setState(() {
      _notificaciones.clear();
    });
    _mostrarInfo('Todas las notificaciones han sido eliminadas');
  }

  // Diálogo de confirmación para eliminar
  Future<bool> _mostrarDialogoConfirmacion(Map<String, dynamic> notificacion) async {
    return await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {return AlertDialog(
        backgroundColor: Colors.white, // Fondo blanco
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15), // Bordes redondeados
        ),
        title: const Text(
          "Eliminar Notificación",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        content: Text(
          "¿Estás seguro de que quieres eliminar \"${notificacion['titulo']}\"?",
          style: const TextStyle(
            color: Colors.black54,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            style: TextButton.styleFrom(
              foregroundColor: _verdeLima, // Color del texto verde lima
            ),
            child: const Text(
              "Cancelar",
              style: TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () {
              _eliminarNotificacion(notificacion['id']);
              Navigator.of(context).pop(true);
            },
            child: const Text(
              "Eliminar",
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      );
      },
    ) ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _grisFondo,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(width: 12),

              // ENCABEZADO
              Container(
                height: 65,
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [_verdeLima, _verdeGradiente],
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
                        child: const Icon(Icons.arrow_back,
                            color: Colors.white, size: 24),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        "Notificaciones",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 24,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 15),

              // BOTÓN "LIMPIAR TODAS"
              if (_notificaciones.isNotEmpty)
                Align(
                  alignment: Alignment.centerLeft,
                  child: GestureDetector(
                    onTap: _limpiarTodas,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        border: Border.all(color: _morado, width: 1),
                        borderRadius: BorderRadius.circular(20),
                        color: Colors.white,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.delete_outline,
                              color: Color(0xFFC33A94), size: 18),
                          SizedBox(width: 5),
                          Text(
                            "Limpiar todas",
                            style: TextStyle(
                              color: Color(0xFFC33A94),
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              const SizedBox(height: 20),

              // LISTA DE NOTIFICACIONES
              Expanded(
                child: _notificaciones.isEmpty
                    ? _buildSinNotificaciones()
                    : ListView.builder(
                  itemCount: _notificaciones.length,
                  itemBuilder: (context, index) {
                    final notificacion = _notificaciones[index];
                    return _buildNotificacionDeslizable(notificacion);
                  },
                ),
              ),

              const SizedBox(height: 5),

              // BOTÓN "ACTUALIZAR"
              SizedBox(
                width: double.infinity,
                height: 45,
                child: ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _notificaciones.add({
                        'id': DateTime.now().millisecondsSinceEpoch,
                        'icono': Icons.notifications,
                        'titulo': "Notificación Actualizada",
                        'descripcion': "Las notificaciones se han actualizado correctamente.",
                        'tiempo': "Ahora",
                      });
                    });
                    _mostrarExito('Notificaciones actualizadas');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _verdeLima,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 3,
                  ),
                  child: const Text(
                    "Actualizar",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // WIDGET PARA NOTIFICACIÓN DESLIZABLE
  Widget _buildNotificacionDeslizable(Map<String, dynamic> notificacion) {
    return Dismissible(
      key: Key(notificacion['id'].toString()),
      direction: DismissDirection.endToStart,
      background: _buildFondoDeslizar(),
      confirmDismiss: (direction) async {
        return await _mostrarDialogoConfirmacion(notificacion);
      },
      onDismissed: (direction) {
        _eliminarNotificacion(notificacion['id']);
      },
      child: _notificacionItem(
        icono: notificacion['icono'],
        titulo: notificacion['titulo'],
        descripcion: notificacion['descripcion'],
        tiempo: notificacion['tiempo'],
        onTapEliminar: () => _mostrarDialogoConfirmacion(notificacion),
      ),
    );
  }

  // FONDO AL DESLIZAR
  Widget _buildFondoDeslizar() {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: Colors.red,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: EdgeInsets.only(right: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Icon(Icons.delete, color: Colors.white, size: 28),
              SizedBox(width: 8),
              Text(
                "Eliminar",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // WIDGET CUANDO NO HAY NOTIFICACIONES
  Widget _buildSinNotificaciones() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_off, size: 80, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          const Text(
            "No hay notificaciones",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "Tus notificaciones aparecerán aquí",
            style: TextStyle(
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  // WIDGET DE UNA NOTIFICACIÓN INDIVIDUAL
  Widget _notificacionItem({
    required IconData icono,
    required String titulo,
    required String descripcion,
    required String tiempo,
    VoidCallback? onTapEliminar,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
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
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F7F7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icono, color: const Color(0xFFAED136), size: 28),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  descripcion,
                  style: const TextStyle(
                    color: Colors.black54,
                    fontSize: 13,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  tiempo,
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          // BOTÓN DE BASURA INDIVIDUAL
          if (onTapEliminar != null)
            GestureDetector(
              onTap: onTapEliminar,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.delete_outline,
                  color: Colors.red.shade600,
                  size: 20,
                ),
              ),
            ),
        ],
      ),
    );
  }
}