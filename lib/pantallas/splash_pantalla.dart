import 'dart:async';
import 'package:flutter/material.dart';

class SplashPantalla extends StatefulWidget {
  const SplashPantalla({super.key});

  @override
  State<SplashPantalla> createState() => _SplashPantallaState();
}

class _SplashPantallaState extends State<SplashPantalla>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animacionEscala;

  @override
  void initState() {
    super.initState();

    // 🎬 Animación del logo (crece con rebote)
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );

    _animacionEscala = CurvedAnimation(
      parent: _controller,
      curve: Curves.elasticOut, // 🎯 efecto rebote
    );

    _controller.forward();

    Timer(const Duration(seconds: 4), () {
      Navigator.pushReplacementNamed(context, "/login");
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        color: const Color(0xFFB6CF36), // 🎨 Color sólido verde
        child: Center(
          child: ScaleTransition(
            scale: _animacionEscala,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 🌸 Logo circular con fondo blanco
                Container(
                  width: 130,
                  height: 130,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 8,
                        offset: Offset(2, 4),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Image.asset(
                      "assets/images/florExplress.png", // 🖼️ tu logo
                      fit: BoxFit.contain,
                    ),
                  ),
                ),

                const SizedBox(height: 25),

                // 🌷 Nombre de la app
                const Text(
                  "Flor Express",
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 1.2,
                  ),
                ),

                const SizedBox(height: 12),

                // ⏳ Texto secundario
                const Text(
                  "Cargando...",
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 16,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
