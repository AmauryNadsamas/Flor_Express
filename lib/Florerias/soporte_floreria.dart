import 'package:floreriaexpressapp/Florerias/mas_florerias.dart';
import 'package:flutter/material.dart';
import 'package:floreriaexpressapp/Florerias/notificaciones_florerias.dart';
import 'package:floreriaexpressapp/Florerias/menu_inferior_florerias.dart';
import 'package:cherry_toast/cherry_toast.dart';
import 'package:cherry_toast/resources/arrays.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SoporteFloreria extends StatefulWidget {
  final int idFloreria;
  final int idUsuario;
  final String nombreFloreria;
  final String fotoPerfil;

  const SoporteFloreria({
    super.key,
    required this.idFloreria,
    required this.idUsuario,
    required this.nombreFloreria,
    required this.fotoPerfil,
  });

  @override
  State<SoporteFloreria> createState() => _SoporteFloreriaState();
}

class _SoporteFloreriaState extends State<SoporteFloreria> {
  bool mostrarChat = false;
  final TextEditingController _mensajeController = TextEditingController();

  List<Map<String, String>> mensajes = [
    {
      "texto": "Hola, tengo un problema con mis pedidos que realice.",
      "hora": "10:30 AM",
      "tipo": "usuario"
    },
    {
      "texto":
      "¡Hola! Gracias por comunicarte con soporte. ¿Podrías contarme un poco más del problema?",
      "hora": "10:32 AM",
      "tipo": "soporte"
    },
  ];

  @override
  void initState() {
    super.initState();
    // Mostrar mensaje de mantenimiento cuando se carga la pantalla
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _mostrarMantenimiento();
    });
  }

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

  void _mostrarMantenimiento() {
    CherryToast.warning(
      title: const Text('En Mantenimiento', style: TextStyle(fontWeight: FontWeight.bold)),
      description: const Text('El centro de soporte está temporalmente en mantenimiento. Por favor, intente más tarde.'),
      animationType: AnimationType.fromTop,
      autoDismiss: true,
      displayCloseButton: true,
    ).show(context);
  }

  @override
  Widget build(BuildContext context) {
    const Color morado = Color(0xFFC33A94);
    const Color verdeLima = Color(0xFFAFC000);

    return Scaffold(
      backgroundColor: const Color(0xFFEFEFEF),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.only(top: 10, left: 10, right: 10),
            child: Column(
              children: [
                // Encabezado verde
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFFAFC000), const Color(0xFFC3D600)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          // Flecha de regreso solo cuando sea "Conversación"
                          if (mostrarChat)
                            GestureDetector(
                              onTap: () {
                                // Cambiar el estado en lugar de navegar
                                setState(() {
                                  mostrarChat = false;
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.all(5),
                                margin: const EdgeInsets.only(right: 10),
                                child: const Icon(Icons.arrow_back,
                                    color: Colors.white, size: 24),
                              ),
                            ),
                          Text(
                            mostrarChat
                                ? 'Conversación'
                                : 'Centro de Soporte',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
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
                              print("🎯 Navegando a MasFlorerias desde Soporte");

                              // Obtener datos reales desde SharedPreferences
                              SharedPreferences prefs = await SharedPreferences.getInstance();
                              int idUsuario = prefs.getInt('idUsuario') ?? widget.idUsuario;
                              String fotoPerfil = prefs.getString('fotoPerfil') ?? widget.fotoPerfil;
                              String nombreFloreria = prefs.getString('nombreFloreria') ?? widget.nombreFloreria;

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

                const SizedBox(height: 20),

                // Contenedor principal blanco
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    padding: const EdgeInsets.all(16),
                    child: mostrarChat ? _chatWidget() : _listaSolicitudes(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // =======================
  // LISTA DE SOLICITUDES
  // =======================
  Widget _listaSolicitudes() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Título + botón nueva solicitud
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Solicitudes',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            GestureDetector(
              onTap: () {
                // ABRIR EL CHAT PERO NO PERMITIR ENVIAR MENSAJES
                setState(() {
                  mostrarChat = true;
                });
                _mostrarMantenimiento();
              },
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFAFC000),
                  borderRadius: BorderRadius.circular(20),
                ),
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: const Text(
                  '+ Nueva solicitud',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 15),

        // Lista de solicitudes
        _solicitudItem(
          nombre: 'Soporte Técnico',
          mensaje: 'Gracias por contactarnos',
          hora: '10:30',
        ),
        _solicitudItem(
          nombre: 'Soporte FlorExpress',
          mensaje: 'Hola, ¿cómo podemos ayudarte?',
          hora: '10:30',
        ),
      ],
    );
  }

  // =======================
  // CHAT DE SOPORTE (DESHABILITADO)
  // =======================
  Widget _chatWidget() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // AVISO DE MANTENIMIENTO EN EL CHAT
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.only(bottom: 15),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF3CD),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFFFEEBA)),
          ),
          child: Row(
            children: [
              const Icon(Icons.warning_amber, color: Color(0xFF856404), size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'El chat está temporalmente en mantenimiento. No puedes enviar mensajes por el momento.',
                  style: TextStyle(
                    color: const Color(0xFF856404),
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Lista de mensajes
        ListView.builder(
          itemCount: mensajes.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemBuilder: (context, index) {
            final mensaje = mensajes[index];
            bool esUsuario = mensaje["tipo"] == "usuario";

            return Align(
              alignment:
              esUsuario ? Alignment.centerLeft : Alignment.centerRight,
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 6),
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: esUsuario
                      ? const Color(0xFFF3F3F3)
                      : const Color(0xFFAFC000),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mensaje["texto"]!,
                      style: TextStyle(
                        color: esUsuario ? Colors.black : Colors.white,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      mensaje["hora"]!,
                      style: TextStyle(
                        color:
                        esUsuario ? Colors.grey : Colors.white70,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),

        const SizedBox(height: 20),

        // Campo de texto + botón enviar (DESHABILITADOS)
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _mensajeController,
                enabled: false, // CAMPO DESHABILITADO
                decoration: InputDecoration(
                  hintText: "Chat en mantenimiento - No puedes enviar mensajes",
                  filled: true,
                  fillColor: const Color(0xFFE9E9E9),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 15, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: null, // BOTÓN DESHABILITADO
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFC33A94).withOpacity(0.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: const Text(
                "Enviar",
                style: TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Botón para volver
        Center(
          child: TextButton(
            onPressed: () {
              setState(() {
                mostrarChat = false;
              });
              _mostrarInfo('Volviendo a la lista de solicitudes');
            },
            child: const Text(
              "← Volver a solicitudes",
              style: TextStyle(color: Colors.grey),
            ),
          ),
        ),
      ],
    );
  }

  // =======================
  // ITEM DE SOLICITUD
  // =======================
  Widget _solicitudItem({
    required String nombre,
    required String mensaje,
    required String hora,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF9F9F9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          // Avatar circular
          Container(
            width: 35,
            height: 35,
            decoration: const BoxDecoration(
              color: Color(0xFFAFC000),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Text(
              'S',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ),
          const SizedBox(width: 10),
          // Texto principal
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nombre,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  mensaje,
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Text(
            hora,
            style: const TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ],
      ),
    );
  }
}