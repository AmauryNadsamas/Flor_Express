// flujo_pago.dart
import 'package:flutter/material.dart';
import 'package:floreriaexpressapp/pantallas/seleccion_direccion_pantalla.dart';

class FlujoPago {
  static void iniciarFlujoPago(BuildContext context, int idCliente, double total) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SeleccionDireccionPantalla(
          idCliente: idCliente,
          total: total,
        ),
      ),
    );
  }
}