import 'dart:async';
import 'package:flutter/material.dart';
import 'package:floreriaexpressapp/Florerias/inicio_floreria.dart';
import 'package:lottie/lottie.dart';

class SplashCargandoFloreriaPantalla extends StatefulWidget {
  final String nombreFloreria;
  final String fotoPerfil;
  final int idFloreria;
  final int idUsuario;

  const SplashCargandoFloreriaPantalla({
    super.key,
    required this.nombreFloreria,
    required this.fotoPerfil,
    required this.idFloreria,
    required this.idUsuario,
  });

  @override
  State<SplashCargandoFloreriaPantalla> createState() => _SplashCargandoFloreriaPantallaState();
}

class _SplashCargandoFloreriaPantallaState extends State<SplashCargandoFloreriaPantalla>
    with TickerProviderStateMixin {
  late AnimationController _rotationController;

  @override
  void initState() {
    super.initState();

    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    Timer(const Duration(seconds: 2), () {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => InicioFloreria(
            idFloreria: widget.idFloreria,
            idUsuario: widget.idUsuario,
            nombreFloreria: widget.nombreFloreria,
            fotoPerfil: widget.fotoPerfil,
          ),
        ),
      );
    });
  }

  @override
  void dispose() {
    _rotationController.dispose();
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
            Image.asset(
              'assets/images/florExplress.png',
              width: 300,
              height: 300,
            ),
            const SizedBox(height: 20),

            const Text(
              'Preparando tu floreria...',
              style: TextStyle(
                color: Color(0xFFC3D600),
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 30),

            AnimatedBuilder(
              animation: _rotationController,
              builder: (context, child) {
                return RotationTransition(
                  turns: _rotationController,
                  child: Lottie.asset(
                    'assets/animaciones/carga.json',
                    width: 100,
                    height: 100,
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