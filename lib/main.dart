import 'package:floreriaexpressapp/Florerias/estadisticas_florerias.dart';
import 'package:floreriaexpressapp/Florerias/inicio_floreria.dart';
import 'package:floreriaexpressapp/Florerias/mas_florerias.dart';
import 'package:floreriaexpressapp/Florerias/pedidos_florerias.dart';
import 'package:floreriaexpressapp/pantallas/mas_pantalla.dart';
import 'package:floreriaexpressapp/Florerias/soporte_floreria.dart';
import 'package:flutter/material.dart';
import 'pantallas/inicio_pantalla.dart';
import 'pantallas/catalogo_pantalla.dart';
import 'pantallas/carrito_pantalla.dart';
import 'pantallas/login_pantalla.dart';
import 'pantallas/registrar_pantalla.dart';
import 'pantallas/splash_pantalla.dart';
import 'pantallas/mis_pedidos_pantalla.dart';
import 'pantallas/favoritos_pantalla.dart';
import 'pantallas/inicio_pantalla_clientes.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:provider/provider.dart';
import 'package:floreriaexpressapp/servicios/carrito_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const FloreriaExpressApp());
}

class FloreriaExpressApp extends StatelessWidget {
  const FloreriaExpressApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Proveer el CarritoService a nivel global
        ChangeNotifierProvider(create: (context) => CarritoService()),
        // Puedes agregar más providers aquí si los necesitas
      ],
      child: MaterialApp(
        title: 'Florería Exprés',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          primaryColor: const Color(0xFF899661),
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF899661)),
        ),
        home: const SplashPantalla(),
        routes: {
          "/splash": (context) => const SplashPantalla(),
          "/login": (context) => const LoginPantalla(),
          "/register": (context) => const RegistrarPantalla(),
          "/inicio": (context) => const InicioPantalla(),
          //"/pedidos": (context) => const MisPedidosPantalla(),
          //"/favoritos": (context) => const FavoritosPantalla(),
          // Para rutas que requieren parámetros, es mejor usar Navigator.push con arguments
          //"/pedidosFloreria": (context) => const PedidosFlorerias(),
         // "/estadisticasFloreria": (context) =>  EstadisticasFlorerias(),
        //  "/soporteFloreria": (context) => const SoporteFloreria(),
          //"/masFloreria": (context) => const MasFlorerias(),
        },
      ),
    );
  }
}