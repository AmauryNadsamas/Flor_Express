// servicios/carrito_service.dart
import 'package:flutter/foundation.dart';

class CarritoService extends ChangeNotifier {
  bool _necesitaActualizacion = false;
  int _contadorActualizaciones = 0;

  bool get necesitaActualizacion => _necesitaActualizacion;
  int get contadorActualizaciones => _contadorActualizaciones;

  void marcarComoActualizado() {
    _necesitaActualizacion = false;
    notifyListeners();
  }

  void solicitarActualizacion() {
    _necesitaActualizacion = true;
    _contadorActualizaciones++;
    print('🔄 CarritoService: Solicitud de actualización #$_contadorActualizaciones');
    notifyListeners();
  }

  void forzarActualizacion() {
    _necesitaActualizacion = true;
    _contadorActualizaciones++;
    print('🔄 CarritoService: FORZANDO actualización #$_contadorActualizaciones');
    notifyListeners();
  }

  void limpiarEstado() {
    _necesitaActualizacion = false;
    notifyListeners();
  }
}