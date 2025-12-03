import 'dart:async';
import 'package:flutter/material.dart';
import 'inicio_pantalla_clientes.dart';
import 'package:lottie/lottie.dart';

class SplasCargandoFloresPantalla extends StatefulWidget {
  final String nombreUsuario;
  final String fotoPerfil;
  final int idCliente;

  const SplasCargandoFloresPantalla({
    super.key,
    required this.nombreUsuario,
    required this.fotoPerfil,
    required this.idCliente,
  });

  @override
  State<SplasCargandoFloresPantalla> createState() => _SplasCargandoFloresPantallaState();
}

class _SplasCargandoFloresPantallaState extends State<SplasCargandoFloresPantalla>
    with TickerProviderStateMixin {
  late AnimationController _rotationController;
  late AnimationController _colorController;
  late Animation<Color?> _colorAnimation;

  @override
  void initState() {
    super.initState();

    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    _colorController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _colorAnimation = ColorTween(
      begin: const Color(0xFFC33A94),
      end: const Color(0xFFC3D600),
    ).animate(_colorController);

    // 🔹 Espera 2 segundos y luego abre la pantalla de inicio de clientes CON LOS DATOS REALES
    Timer(const Duration(seconds: 2), () {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => InicioPantallaClientes(
            nombreUsuario: widget.nombreUsuario,
            fotoPerfil: widget.fotoPerfil,
            idCliente: widget.idCliente,
          ),
        ),
      );
    });
  }

  @override
  void dispose() {
    _rotationController.dispose();
    _colorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // 🔹 Logo
            Image.asset(
              'assets/images/florExplress.png',
              width: 300,
              height: 300,
            ),
            const SizedBox(height: 20),

            const Text(
              'Cargando flores frescas para ti...',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 30),

            // 🔹 Flor animada
            AnimatedBuilder(
              animation: Listenable.merge([_rotationController, _colorController]),
              builder: (context, child) {
                return RotationTransition(
                  turns: _rotationController,
                  child: Lottie.asset(
                    'assets/animaciones/carga.json',
                    width: 100,
                    height: 100,
                    repeat: true,
                    animate: true,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}