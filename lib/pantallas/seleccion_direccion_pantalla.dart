import 'package:flutter/material.dart';
import 'package:floreriaexpressapp/servicios/api_service.dart';
import 'package:cherry_toast/cherry_toast.dart';
import 'package:lottie/lottie.dart';

import 'metodo_pago_pantalla.dart';
import 'nueva_direccion_pantalla.dart';

class SeleccionDireccionPantalla extends StatefulWidget {
  final int idCliente;
  final double total;

  const SeleccionDireccionPantalla({
    super.key,
    required this.idCliente,
    required this.total,
  });

  @override
  State<SeleccionDireccionPantalla> createState() => _SeleccionDireccionPantallaState();
}

class _SeleccionDireccionPantallaState extends State<SeleccionDireccionPantalla> {
  List<Map<String, dynamic>> direcciones = [];
  int? direccionSeleccionada;
  bool isLoading = true;
  bool hasError = false;

  @override
  void initState() {
    super.initState();
    _cargarDirecciones();
  }

  Future<void> _cargarDirecciones() async {
    try {
      final direccionesBD = await ApiService.obtenerDireccionesCliente(widget.idCliente);
      setState(() {
        direcciones = direccionesBD;
        isLoading = false;
        if (direcciones.isNotEmpty) {
          // Seleccionar la primera dirección por defecto
          direccionSeleccionada = direcciones[0]['id_direccion'];
        }
      });
    } catch (e) {
      setState(() {
        isLoading = false;
        hasError = true;
      });
    }
  }

  void _continuarAMetodoPago() {
    if (direccionSeleccionada == null) {
      _mostrarError("Por favor selecciona una dirección de entrega");
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MetodoPagoPantalla(
          idCliente: widget.idCliente,
          total: widget.total,
          idDireccion: direccionSeleccionada!,
        ),
      ),
    );
  }

  void _agregarNuevaDireccion() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => NuevaDireccionPantalla(
        idCliente: widget.idCliente,
        onDireccionAgregada: _cargarDirecciones,
      ),
    );
  }

  void _mostrarError(String mensaje) {
    CherryToast.error(
      title: const Text("Error"),
      description: Text(mensaje),
      autoDismiss: true,
    ).show(context);
  }

  Widget _buildDireccionCard(Map<String, dynamic> direccion) {
    bool isSelected = direccionSeleccionada == direccion['id_direccion'];
    const Color verdeLima = Color(0xFFAFC000);
    const Color morado = Color(0xFFC33A94);
    final bool esPrincipal = direccion['es_principal'] == 1;

    return GestureDetector(
      onTap: () {
        setState(() {
          direccionSeleccionada = direccion['id_direccion'];
        });
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
          border: isSelected ? Border.all(color: verdeLima, width: 2) : null,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 🔹 Fila superior con nombre y etiqueta "Principal"
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "${direccion['nombre_receptor']} ${direccion['apellidos_receptor']}",
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.black87,
                    ),
                  ),
                  Row(
                    children: [
                      if (esPrincipal)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: morado.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: morado),
                          ),
                          child: const Text(
                            "Principal",
                            style: TextStyle(
                              color: morado,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      const SizedBox(width: 10),
                      Radio<int>(
                        value: direccion['id_direccion'],
                        groupValue: direccionSeleccionada,
                        onChanged: (value) {
                          setState(() {
                            direccionSeleccionada = value;
                          });
                        },
                        activeColor: verdeLima,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // 🔸 Dirección completa
              Text(
                "${direccion['calle'] ?? ''}, ${direccion['colonia'] ?? ''}",
                style: const TextStyle(
                  color: Colors.black54,
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
              Text(
                "${direccion['municipio'] ?? ''}, ${direccion['estado'] ?? ''}",
                style: const TextStyle(
                  color: Colors.black54,
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
              Text(
                "C.P. ${direccion['codigo_postal'] ?? ''}",
                style: const TextStyle(
                  color: Colors.black54,
                  fontSize: 14,
                  height: 1.4,
                ),
              ),

              if (direccion['referencias'] != null && direccion['referencias'].isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  "Referencias: ${direccion['referencias']}",
                  style: const TextStyle(
                    color: Colors.black54,
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],

              const SizedBox(height: 8),
              Text(
                "Tel: ${direccion['telefono_receptor']}",
                style: const TextStyle(
                  color: Colors.black54,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F2),
      body: SafeArea(
        child: Column(
          children: [
            _buildEncabezado(),
            Expanded(child: _buildContenidoPrincipal()),
            _buildBotonContinuar(),
          ],
        ),
      ),
    );
  }

  // 🔥 NUEVO MÉTODO PARA EL BOTÓN CONTINUAR
  Widget _buildBotonContinuar() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      child: ElevatedButton(
        onPressed: _continuarAMetodoPago,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFAFC000),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
        child: const Text(
          'Continuar al pago',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
    );
  }

  Widget _buildEncabezado() {
    return Container(
      margin: const EdgeInsets.all(10),
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFAFC000), const Color(0xFFC3D600)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFAFC000).withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back, color: Colors.white),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Seleccionar Dirección',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContenidoPrincipal() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildListaDirecciones(),
        ],
      ),
    );
  }

  Widget _buildListaDirecciones() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEDEAE8),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: Text(
              '¿A dónde enviaremos tu pedido?',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF333333),
              ),
            ),
          ),

          if (isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(color: Color(0xFFAFC000)),
              ),
            ),

          if (hasError)
            _buildErrorWidget(),

          if (!isLoading && !hasError) ...[
            if (direcciones.isEmpty)
              _buildSinDirecciones()
            else
              ...direcciones.map(_buildDireccionCard).toList(),

            const SizedBox(height: 16),
            _buildBotonAgregar(),
          ],
        ],
      ),
    );
  }

  Widget _buildBotonAgregar() {
    return Container(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _agregarNuevaDireccion,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFAFC000),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(vertical: 15),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add, color: Colors.white, size: 20),
            SizedBox(width: 8),
            Text(
              'Agregar nueva dirección',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Lottie.asset(
            'assets/animaciones/No-Connection.json',
            width: 200,
            height: 200,
            fit: BoxFit.contain,
          ),
          const SizedBox(height: 20),
          const Text(
            'Error al cargar direcciones',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _cargarDirecciones,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFAFC000),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Reintentar',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSinDirecciones() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Lottie.asset(
            'assets/animaciones/Empty Box.json',
            width: 200,
            height: 200,
            fit: BoxFit.contain,
          ),
          const SizedBox(height: 20),
          const Text(
            'No tienes direcciones guardadas',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Agrega una dirección para poder recibir tus pedidos',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _agregarNuevaDireccion,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFAFC000),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Agregar dirección',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}