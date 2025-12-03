import 'package:flutter/material.dart';
import 'package:cherry_toast/cherry_toast.dart';
import 'package:cherry_toast/resources/arrays.dart';
import 'package:floreriaexpressapp/servicios/api_service.dart';
import 'dart:async';

class RecuperarContrasenaPantalla extends StatefulWidget {
  const RecuperarContrasenaPantalla({super.key});

  @override
  State<RecuperarContrasenaPantalla> createState() => _RecuperarContrasenaPantallaState();
}

class _RecuperarContrasenaPantallaState extends State<RecuperarContrasenaPantalla> {
  final TextEditingController _identificacionController = TextEditingController();
  final TextEditingController _codigoController = TextEditingController();
  final TextEditingController _nuevaContrasenaController = TextEditingController();
  final TextEditingController _confirmarContrasenaController = TextEditingController();

  bool _cargando = false;
  bool _mostrarContrasena = false;
  bool _mostrarConfirmarContrasena = false;
  int _pasoActual = 1;
  int _tiempoReenvio = 60;
  Timer? _temporizador;

  @override
  void dispose() {
    _temporizador?.cancel();
    super.dispose();
  }

  void _limpiarErrores() {
    // Función para limpiar errores si se implementan
  }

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

  Future<void> _enviarCodigoVerificacion() async {
    _limpiarErrores();
    String identificacion = _identificacionController.text.trim();

    if (identificacion.isEmpty) {
      _mostrarError("Por favor ingresa tu correo o usuario");
      return;
    }

    setState(() => _cargando = true);

    try {
      final response = await ApiService.enviarCodigoVerificacion(identificacion);

      if (response['success'] == true) {
        setState(() {
          _pasoActual = 2;
          _cargando = false;
        });
        _mostrarExito(response['message'] ?? "Código de verificación enviado correctamente");
        _iniciarTemporizadorReenvio();
      } else {
        _mostrarError(response['message'] ?? "Error al enviar código");
        setState(() => _cargando = false);
      }
    } catch (e) {
      _mostrarError("Error de conexión: $e");
      setState(() => _cargando = false);
    }
  }

  Future<void> _verificarCodigo() async {
    _limpiarErrores();
    String identificacion = _identificacionController.text.trim();
    String codigo = _codigoController.text.trim();

    if (codigo.isEmpty) {
      _mostrarError("Ingresa el código de verificación");
      return;
    }

    setState(() => _cargando = true);

    try {
      final response = await ApiService.verificarCodigo(identificacion, codigo);

      if (response['success'] == true) {
        setState(() {
          _pasoActual = 3;
          _cargando = false;
        });
        _mostrarExito(response['message'] ?? "Código verificado correctamente");
      } else {
        _mostrarError(response['message'] ?? "Código incorrecto");
        setState(() => _cargando = false);
      }
    } catch (e) {
      _mostrarError("Error de conexión: $e");
      setState(() => _cargando = false);
    }
  }

  Future<void> _actualizarContrasena() async {
    _limpiarErrores();
    String identificacion = _identificacionController.text.trim();
    String codigo = _codigoController.text.trim();
    String nueva = _nuevaContrasenaController.text.trim();
    String confirmar = _confirmarContrasenaController.text.trim();

    if (nueva.isEmpty || confirmar.isEmpty) {
      _mostrarError("Completa todos los campos");
      return;
    }
    if (nueva.length < 6) {
      _mostrarError("La contraseña debe tener al menos 6 caracteres");
      return;
    }
    if (nueva != confirmar) {
      _mostrarError("Las contraseñas no coinciden");
      return;
    }

    setState(() => _cargando = true);

    try {
      final response = await ApiService.actualizarContrasena(
        identificacion: identificacion,
        codigo: codigo,
        nuevaContrasena: nueva,
      );

      if (response['success'] == true) {
        _mostrarExito(response['message'] ?? "Contraseña actualizada correctamente");
        await Future.delayed(const Duration(seconds: 2));

        if (mounted) {
          Navigator.pop(context);
        }
      } else {
        _mostrarError(response['message'] ?? "Error al actualizar contraseña");
      }
    } catch (e) {
      _mostrarError("Error de conexión: $e");
    } finally {
      if (mounted) {
        setState(() => _cargando = false);
      }
    }
  }

  void _iniciarTemporizadorReenvio() {
    _temporizador?.cancel();
    _tiempoReenvio = 60;
    _temporizador = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_tiempoReenvio > 0) {
        setState(() => _tiempoReenvio--);
      } else {
        timer.cancel();
      }
    });
  }

  Widget _campoTexto({
    required String label,
    required TextEditingController controller,
    IconData? icon,
    bool esPassword = false,
    bool mostrarToggleContrasena = false,
    TextInputType tipo = TextInputType.text,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      child: TextField(
        controller: controller,
        obscureText: esPassword && !(mostrarToggleContrasena ? _mostrarContrasena : _mostrarConfirmarContrasena),
        keyboardType: tipo,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Color(0xFF444444)),
          prefixIcon: icon != null ? Icon(icon, color: const Color(0xFF717273)) : null,
          suffixIcon: esPassword
              ? IconButton(
            icon: Icon(
              (mostrarToggleContrasena ? _mostrarContrasena : _mostrarConfirmarContrasena)
                  ? Icons.visibility : Icons.visibility_off,
              color: const Color(0xFF717273),
            ),
            onPressed: () {
              setState(() {
                if (mostrarToggleContrasena) {
                  _mostrarContrasena = !_mostrarContrasena;
                } else {
                  _mostrarConfirmarContrasena = !_mostrarConfirmarContrasena;
                }
              });
            },
          )
              : null,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: const BorderSide(color: Color(0xFFA1A1A1), width: 1.5),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: const BorderSide(color: Color(0xFFafc000), width: 1.8),
          ),
        ),
        style: const TextStyle(color: Color(0xFF444444)),
      ),
    );
  }

  Widget _boton(String texto, Function accion) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _cargando ? null : () => accion(),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFafc000),
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: _cargando
            ? const SizedBox(
          height: 20,
          width: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
          ),
        )
            : Text(
          texto,
          style: const TextStyle(
              fontSize: 18,
              color: Colors.white,
              fontWeight: FontWeight.bold
          ),
        ),
      ),
    );
  }

  Widget _indicadorProgreso() {
    return LayoutBuilder(
      builder: (context, constraints) {
        bool isSmallScreen = constraints.maxWidth < 400;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _circuloProgreso(1, "Identificación", isSmallScreen),
              _lineaProgreso(isSmallScreen),
              _circuloProgreso(2, "Código", isSmallScreen),
              _lineaProgreso(isSmallScreen),
              _circuloProgreso(3, "Contraseña", isSmallScreen),
            ],
          ),
        );
      },
    );
  }

  Widget _circuloProgreso(int numero, String texto, bool isSmallScreen) {
    bool activo = numero <= _pasoActual;
    bool completado = numero < _pasoActual;

    return Column(
      children: [
        Container(
          width: isSmallScreen ? 25 : 30,
          height: isSmallScreen ? 25 : 30,
          decoration: BoxDecoration(
            color: activo ? const Color(0xFFafc000) : const Color(0xFFA1A1A1),
            shape: BoxShape.circle,
          ),
          child: completado
              ? Icon(Icons.check, color: Colors.white, size: isSmallScreen ? 14 : 18)
              : Center(
            child: Text(
              numero.toString(),
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: isSmallScreen ? 12 : 14,
              ),
            ),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          isSmallScreen ? _getShortText(texto) : texto,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: activo ? const Color(0xFFafc000) : const Color(0xFFA1A1A1),
            fontSize: isSmallScreen ? 10 : 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  String _getShortText(String texto) {
    switch (texto) {
      case "Identificación": return "Identificación";
      case "Código": return "Código";
      case "Contraseña": return "Contraseña";
      default: return texto;
    }
  }

  Widget _lineaProgreso(bool isSmallScreen) {
    return Container(
      width: isSmallScreen ? 15 : 30,
      height: 2,
      margin: EdgeInsets.symmetric(horizontal: isSmallScreen ? 3 : 5),
      color: const Color(0xFFafc000),
    );
  }

  Widget _pasoIdentificacion() {
    return Column(
      children: [
        _campoTexto(
          label: "Correo o usuario",
          controller: _identificacionController,
          icon: Icons.email_outlined,
        ),
        const SizedBox(height: 25),
        _boton("Enviar código de verificación", _enviarCodigoVerificacion),
      ],
    );
  }

  Widget _pasoVerificacion() {
    return Column(
      children: [
        Text(
          "Te enviamos un código de 6 dígitos a tu correo",
          textAlign: TextAlign.center,
          style: TextStyle(
            color: const Color(0xFF444444),
            fontSize: _getResponsiveFontSize(16),
          ),
        ),
        const SizedBox(height: 20),
        _campoTexto(
          label: "Código de verificación",
          controller: _codigoController,
          icon: Icons.vpn_key_outlined,
          tipo: TextInputType.number,
        ),
        const SizedBox(height: 10),
        TextButton(
          onPressed: _tiempoReenvio > 0 ? null : _enviarCodigoVerificacion,
          child: Text(
            _tiempoReenvio > 0
                ? "Reenviar código en $_tiempoReenvio seg"
                : "Reenviar código",
            style: TextStyle(
              color: _tiempoReenvio > 0
                  ? const Color(0xFFA1A1A1)
                  : const Color(0xFFC33A94),
              fontWeight: FontWeight.bold,
              fontSize: _getResponsiveFontSize(14),
            ),
          ),
        ),
        const SizedBox(height: 25),
        _boton("Verificar código", _verificarCodigo),
      ],
    );
  }

  Widget _pasoNuevaContrasena() {
    return Column(
      children: [
        _campoTexto(
          label: "Nueva contraseña",
          controller: _nuevaContrasenaController,
          icon: Icons.lock_outline,
          esPassword: true,
          mostrarToggleContrasena: true,
        ),
        _campoTexto(
          label: "Confirmar nueva contraseña",
          controller: _confirmarContrasenaController,
          icon: Icons.lock_outline,
          esPassword: true,
        ),
        const SizedBox(height: 25),
        _boton("Actualizar contraseña", _actualizarContrasena),
      ],
    );
  }

  double _getResponsiveFontSize(double baseSize) {
    final mediaQuery = MediaQuery.of(context);
    final scale = mediaQuery.textScaleFactor.clamp(0.8, 1.2);
    final width = mediaQuery.size.width;

    if (width < 360) return baseSize * 0.85;
    if (width < 400) return baseSize * 0.9;
    return baseSize;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEFEDED),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool isSmallScreen = constraints.maxWidth < 380;
            final bool isVerySmallScreen = constraints.maxWidth < 350;

            return Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                    horizontal: isVerySmallScreen ? 12 : 20,
                    vertical: isVerySmallScreen ? 10 : 15
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Botón de regresar - AHORA EN GRIS
                    Align(
                      alignment: Alignment.centerLeft,
                      child: GestureDetector(
                        onTap: () {
                          _limpiarErrores();
                          Navigator.pop(context);
                        },
                        child: Container(
                          width: isSmallScreen ? 35 : 40,
                          height: isSmallScreen ? 35 : 40,
                          decoration: BoxDecoration(
                            color: const Color(0xFFA1A1A1), // Cambiado a gris
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black26.withOpacity(0.2),
                                blurRadius: 4,
                                offset: const Offset(2, 2),
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.arrow_back_ios_new,
                            color: Colors.white,
                            size: isSmallScreen ? 16 : 20,
                          ),
                        ),
                      ),
                    ),

                    SizedBox(height: isSmallScreen ? 15 : 20),

                    // Contenedor principal - CENTRADO
                    Container(
                      width: double.infinity,
                      constraints: BoxConstraints(
                          maxWidth: isVerySmallScreen ? 320 : 400
                      ),
                      padding: EdgeInsets.all(isSmallScreen ? 18 : 24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(25),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black26.withOpacity(0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Icono
                          Container(
                            width: isSmallScreen ? 80 : 100,
                            height: isSmallScreen ? 80 : 100,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFFF6F6F6),
                            ),
                            child: ClipOval(
                              child: Image.asset(
                                'assets/iconos/restablecer-la-contrasena.png',
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),

                          SizedBox(height: isSmallScreen ? 15 : 20),

                          // Título
                          Text(
                            "Recuperar Contraseña",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: const Color(0xffafc000),
                              fontSize: isSmallScreen ? 22 : 26,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          SizedBox(height: isSmallScreen ? 20 : 25),

                          // Indicador de progreso
                          _indicadorProgreso(),

                          SizedBox(height: isSmallScreen ? 20 : 30),

                          // Contenido según el paso actual
                          if (_pasoActual == 1) _pasoIdentificacion(),
                          if (_pasoActual == 2) _pasoVerificacion(),
                          if (_pasoActual == 3) _pasoNuevaContrasena(),

                          SizedBox(height: isSmallScreen ? 15 : 20),

                          // Enlace para volver al login
                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                "¿Recordaste tu contraseña?",
                                style: TextStyle(
                                  color: const Color(0xffafc000),
                                  fontSize: _getResponsiveFontSize(14),
                                ),
                              ),
                              TextButton(
                                onPressed: () {
                                  _limpiarErrores();
                                  Navigator.pop(context);
                                },
                                child: Text(
                                  "Iniciar sesión",
                                  style: TextStyle(
                                    color: const Color(0xFFC33A94),
                                    fontWeight: FontWeight.bold,
                                    fontSize: _getResponsiveFontSize(14),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}