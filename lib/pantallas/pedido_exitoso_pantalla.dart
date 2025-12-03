import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';
import 'package:flutter/foundation.dart';
import 'package:barcode/barcode.dart';
import 'package:image/image.dart' as img;
import 'package:floreriaexpressapp/pantallas/catalogo_pantalla.dart';
import 'package:floreriaexpressapp/pantallas/mis_pedidos_pantalla.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'inicio_pantalla_clientes.dart';

class PedidoExitosoPantalla extends StatefulWidget {
  final int idPedido;
  final String referenciaTransaccion;
  final double total;
  final String metodoPago;
  final int idCliente;
  final String nombreUsuario;
  final String fotoPerfil;

  const PedidoExitosoPantalla({
    super.key,
    required this.idPedido,
    required this.referenciaTransaccion,
    required this.total,
    required this.metodoPago,
    required this.idCliente,
    required this.nombreUsuario,
    required this.fotoPerfil,
  });

  @override
  State<PedidoExitosoPantalla> createState() => _PedidoExitosoPantallaState();
}

class _PedidoExitosoPantallaState extends State<PedidoExitosoPantalla> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _headerAnimation;
  late Animation<double> _contentAnimation;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _headerAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.0, 0.6, curve: Curves.easeOutCubic),
    ));

    _contentAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.4, 1.0, curve: Curves.easeOutCubic),
    ));

    // Iniciar animación después de que el widget se construya
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _animationController.forward();
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  String _obtenerTextoMetodoPago() {
    switch (widget.metodoPago) {
      case 'tarjeta':
        return 'Tarjeta de crédito/débito';
      case 'oxxo':
        return 'OXXO Pay';
      case 'mercadopago':
        return 'Mercado Pago';
      case 'paypal':
        return 'PayPal';
      default:
        return 'Método de pago';
    }
  }

  String _obtenerInstruccionesPago() {
    if (widget.metodoPago == 'oxxo') {
      return 'Tu pedido ha sido procesado. Descarga tu recibo y realiza el pago en OXXO.';
    }
    return '¡Tu pedido ha sido confirmado! Recibirás una confirmación por correo electrónico.';
  }

  Color _obtenerColorMetodoPago() {
    switch (widget.metodoPago) {
      case 'oxxo':
        return const Color(0xFFF15A29); // Naranja OXXO
      case 'tarjeta':
        return const Color(0xFF3366CC); // Azul tarjeta
      case 'mercadopago':
        return const Color(0xFF00B1EA); // Azul Mercado Pago
      case 'paypal':
        return const Color(0xFF003087); // Azul PayPal
      default:
        return const Color(0xFFAFC000); // Verde principal
    }
  }

  IconData _obtenerIconoMetodoPago() {
    switch (widget.metodoPago) {
      case 'oxxo':
        return Icons.store;
      case 'tarjeta':
        return Icons.credit_card;
      case 'mercadopago':
        return Icons.account_balance_wallet;
      case 'paypal':
        return Icons.payment;
      default:
        return Icons.payment;
    }
  }

  // ========== MÉTODOS PARA PDF (MANTENIDOS) ==========
  Future<Uint8List> _generateBarcodeImage(String data) async {
    try {
      final bc = Barcode.code128();
      if (!bc.isValid(data)) {
        throw Exception('Datos inválidos para código de barras: $data');
      }
      final svg = bc.toSvg(data, width: 300, height: 80, fontHeight: 0);
      final image = img.Image(width: 300, height: 80);
      img.fill(image, color: img.ColorRgb8(255, 255, 255));
      _drawSimpleBarcode(image, data);
      final pngBytes = img.encodePng(image);
      return Uint8List.fromList(pngBytes);
    } catch (e) {
      print('Error generando código de barras: $e');
      final image = img.Image(width: 300, height: 80);
      img.fill(image, color: img.ColorRgb8(255, 255, 255));
      _drawTextFallback(image, data);
      final pngBytes = img.encodePng(image);
      return Uint8List.fromList(pngBytes);
    }
  }

  void _drawSimpleBarcode(img.Image image, String data) {
    final barWidth = 2.0;
    double x = 10.0;
    final bytes = data.codeUnits;
    for (int i = 0; i < bytes.length; i++) {
      final byte = bytes[i];
      for (int bit = 0; bit < 8; bit++) {
        if ((byte >> bit) & 1 == 1) {
          final startX = (x + (i * 8 + bit) * barWidth).toInt();
          for (int w = 0; w < barWidth.toInt(); w++) {
            for (int h = 0; h < image.height; h++) {
              if (startX + w < image.width) {
                image.setPixel(startX + w, h, img.ColorRgb8(0, 0, 0));
              }
            }
          }
        }
        x += barWidth / 8;
      }
    }
  }

  void _drawTextFallback(img.Image image, String text) {
    final textX = 50;
    final textY = 40;
    for (int i = 0; i < text.length; i++) {
      if (i < 20) {
        final charX = textX + (i * 10);
        _drawChar(image, text[i], charX, textY);
      }
    }
  }

  void _drawChar(img.Image image, String char, int x, int y) {
    final code = char.codeUnitAt(0);
    for (int i = 0; i < 5; i++) {
      for (int j = 0; j < 7; j++) {
        if ((code >> (i + j)) & 1 == 1 && x + i < image.width && y + j < image.height) {
          image.setPixel(x + i, y + j, img.ColorRgb8(0, 0, 0));
        }
      }
    }
  }

  Future<void> _generarPDFOxxo(BuildContext context) async {
    try {
      final pdf = pw.Document();
      final ByteData logoFloreriaData = await rootBundle.load('assets/images/florExplress.png');
      final Uint8List logoFloreriaBytes = logoFloreriaData.buffer.asUint8List();

      Uint8List? logoOxxoBytes;
      try {
        final ByteData logoOxxoData = await rootBundle.load('assets/images/Oxxo.png');
        logoOxxoBytes = logoOxxoData.buffer.asUint8List();
      } catch (e) {
        print('Logo OXXO no encontrado: $e');
      }

      final barcodeBytes = await _generateBarcodeImage(widget.referenciaTransaccion);

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Row(
                      children: [
                        pw.Container(
                          width: 60,
                          height: 60,
                          child: pw.Image(
                            pw.MemoryImage(logoFloreriaBytes),
                            fit: pw.BoxFit.contain,
                          ),
                        ),
                        pw.SizedBox(width: 15),
                        pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              'FLOR EXPRESS',
                              style: pw.TextStyle(
                                fontSize: 18,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColor.fromInt(0xFFAFC000),
                              ),
                            ),
                            pw.Text(
                              'Orden de Pago OXXO',
                              style: pw.TextStyle(
                                fontSize: 12,
                                color: PdfColor.fromInt(0xFF6C757D),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (logoOxxoBytes != null)
                      pw.Container(
                        width: 70,
                        height: 35,
                        child: pw.Image(
                          pw.MemoryImage(logoOxxoBytes),
                          fit: pw.BoxFit.contain,
                        ),
                      ),
                  ],
                ),
                pw.SizedBox(height: 25),
                pw.Divider(thickness: 2, color: PdfColor.fromInt(0xFFAFC000)),
                pw.SizedBox(height: 20),
                pw.Center(
                  child: pw.Text(
                    'ORDEN DE PAGO OXXO',
                    style: pw.TextStyle(
                      fontSize: 20,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColor.fromInt(0xFF2D3748),
                    ),
                  ),
                ),
                pw.SizedBox(height: 30),
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.all(20),
                  decoration: pw.BoxDecoration(
                    color: PdfColor.fromInt(0xFFF7FAFC),
                    borderRadius: pw.BorderRadius.circular(12),
                    border: pw.Border.all(color: PdfColor.fromInt(0xFFE2E8F0)),
                  ),
                  child: pw.Column(
                    children: [
                      pw.Text(
                        'REFERENCIA DE PAGO',
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColor.fromInt(0xFF2D3748),
                        ),
                      ),
                      pw.SizedBox(height: 15),
                      pw.Container(
                        padding: const pw.EdgeInsets.all(15),
                        decoration: pw.BoxDecoration(
                          color: PdfColor.fromInt(0xFFFFFFFF),
                          borderRadius: pw.BorderRadius.circular(8),
                          border: pw.Border.all(
                            color: PdfColor.fromInt(0xFFAFC000),
                            width: 1.5,
                          ),
                        ),
                        child: pw.Text(
                          widget.referenciaTransaccion,
                          style: pw.TextStyle(
                            fontSize: 16,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColor.fromInt(0xFF2D3748),
                            letterSpacing: 1.5,
                          ),
                          textAlign: pw.TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 20),
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.all(20),
                  decoration: pw.BoxDecoration(
                    color: PdfColor.fromInt(0xFFFFFFFF),
                    borderRadius: pw.BorderRadius.circular(12),
                    border: pw.Border.all(color: PdfColor.fromInt(0xFFE2E8F0)),
                  ),
                  child: pw.Column(
                    children: [
                      pw.Text(
                        'CÓDIGO DE BARRAS',
                        style: pw.TextStyle(
                          fontSize: 14,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColor.fromInt(0xFF2D3748),
                        ),
                      ),
                      pw.SizedBox(height: 15),
                      pw.Container(
                        color: PdfColors.white,
                        padding: const pw.EdgeInsets.all(10),
                        child: pw.Center(
                          child: pw.Column(
                            children: [
                              pw.Image(
                                pw.MemoryImage(barcodeBytes),
                                width: 250,
                                height: 60,
                              ),
                              pw.SizedBox(height: 10),
                              pw.Text(
                                widget.referenciaTransaccion,
                                style: pw.TextStyle(
                                  fontSize: 10,
                                  fontWeight: pw.FontWeight.bold,
                                  color: PdfColors.black,
                                  letterSpacing: 1.5,
                                ),
                                textAlign: pw.TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 20),
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.all(25),
                  decoration: pw.BoxDecoration(
                    color: PdfColor.fromInt(0xFFAFC000),
                    borderRadius: pw.BorderRadius.circular(15),
                  ),
                  child: pw.Column(
                    children: [
                      pw.Text(
                        'TOTAL A PAGAR',
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColor.fromInt(0xFFFFFFFF),
                        ),
                      ),
                      pw.SizedBox(height: 10),
                      pw.Text(
                        '\$${widget.total.toStringAsFixed(2)} MXN',
                        style: pw.TextStyle(
                          fontSize: 28,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColor.fromInt(0xFFFFFFFF),
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 25),
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.all(20),
                  decoration: pw.BoxDecoration(
                    color: PdfColor.fromInt(0xFFFFFFFF),
                    borderRadius: pw.BorderRadius.circular(15),
                    border: pw.Border.all(color: PdfColor.fromInt(0xFFE2E8F0)),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'INFORMACIÓN DEL PEDIDO',
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColor.fromInt(0xFFC33A94),
                        ),
                      ),
                      pw.SizedBox(height: 15),
                      _buildInfoRowPDF('Número de pedido:', '#${widget.idPedido}'),
                      _buildInfoRowPDF('Fecha de generación:', _formatDateTime(DateTime.now())),
                      _buildInfoRowPDF('Método de pago:', 'OXXO Pay'),
                      _buildInfoRowPDF('Estatus:', 'Pendiente de pago'),
                    ],
                  ),
                ),
                pw.SizedBox(height: 25),
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.all(20),
                  decoration: pw.BoxDecoration(
                    color: PdfColor.fromInt(0xFFFFFBEB),
                    borderRadius: pw.BorderRadius.circular(15),
                    border: pw.Border.all(color: PdfColor.fromInt(0xFFFBD38D)),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'INSTRUCCIONES PARA PAGAR EN OXXO',
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColor.fromInt(0xFFDD6B20),
                        ),
                      ),
                      pw.SizedBox(height: 15),
                      _buildNumberedStepPDF('Acude a cualquier tienda OXXO', 1),
                      _buildNumberedStepPDF('Di en caja: "Quiero pagar un servicio"', 2),
                      _buildNumberedStepPDF('Proporciona la referencia mostrada arriba', 3),
                      _buildNumberedStepPDF('Realiza el pago por la cantidad exacta', 4),
                      _buildNumberedStepPDF('Guarda tu comprobante de pago OXXO', 5),
                      pw.SizedBox(height: 15),
                      pw.Container(
                        padding: const pw.EdgeInsets.all(12),
                        decoration: pw.BoxDecoration(
                          color: PdfColor.fromInt(0xFFFFFAF0),
                          borderRadius: pw.BorderRadius.circular(10),
                          border: pw.Border.all(color: PdfColor.fromInt(0xFFED8936)),
                        ),
                        child: pw.Row(
                          children: [
                            pw.Text(
                              '⏰ ',
                              style: pw.TextStyle(fontSize: 14),
                            ),
                            pw.SizedBox(width: 8),
                            pw.Expanded(
                              child: pw.Text(
                                'TIEMPO LÍMITE: 24 horas para realizar el pago',
                                style: pw.TextStyle(
                                  fontSize: 12,
                                  fontWeight: pw.FontWeight.bold,
                                  color: PdfColor.fromInt(0xFFDD6B20),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 25),
                pw.Divider(color: PdfColor.fromInt(0xFFE2E8F0)),
                pw.SizedBox(height: 10),
                pw.Text(
                  'Florería Express - ${_formatDateTime(DateTime.now())}',
                  style: pw.TextStyle(
                    fontSize: 10,
                    color: PdfColor.fromInt(0xFF718096),
                  ),
                  textAlign: pw.TextAlign.center,
                ),
              ],
            );
          },
        ),
      );

      final Uint8List pdfBytes = await pdf.save();
      await Printing.sharePdf(
        bytes: pdfBytes,
        filename: 'comprobante_oxxo_${widget.referenciaTransaccion}.pdf',
      );

    } catch (e) {
      print('Error al generar PDF: $e');
      if (context.mounted) {
        _mostrarInformacionPago(context);
      }
    }
  }

  pw.Widget _buildInfoRowPDF(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 10),
      child: pw.Row(
        children: [
          pw.Expanded(
            flex: 2,
            child: pw.Text(
              label,
              style: pw.TextStyle(
                fontSize: 12,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromInt(0xFF4A5568),
              ),
            ),
          ),
          pw.Expanded(
            flex: 3,
            child: pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 12,
                color: PdfColor.fromInt(0xFF2D3748),
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildNumberedStepPDF(String text, int stepNumber) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 12),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(
            width: 22,
            height: 22,
            decoration: pw.BoxDecoration(
              color: PdfColor.fromInt(0xFFC33A94),
              shape: pw.BoxShape.circle,
            ),
            child: pw.Center(
              child: pw.Text(
                stepNumber.toString(),
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColor.fromInt(0xFFFFFFFF),
                ),
              ),
            ),
          ),
          pw.SizedBox(width: 12),
          pw.Expanded(
            child: pw.Text(
              text,
              style: pw.TextStyle(
                fontSize: 12,
                color: PdfColor.fromInt(0xFF4A5568),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  void _mostrarInformacionPago(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Comprobante OXXO - Florería Express'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildInfoDialog('Número de pedido:', '#${widget.idPedido}'),
              _buildInfoDialog('Referencia OXXO:', widget.referenciaTransaccion),
              _buildInfoDialog('Total a pagar:', '\$${widget.total.toStringAsFixed(2)} MXN'),
              SizedBox(height: 16),
              Text(
                'Instrucciones para pagar en OXXO:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),
              SizedBox(height: 8),
              Text('1. Ve a cualquier tienda OXXO'),
              Text('2. Di: "Quiero pagar un servicio"'),
              Text('3. Proporciona esta referencia:'),
              Container(
                padding: EdgeInsets.all(8),
                margin: EdgeInsets.symmetric(vertical: 8),
                color: Colors.grey[100],
                child: Text(
                  widget.referenciaTransaccion,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              Text('4. Paga: \$${widget.total.toStringAsFixed(2)} MXN'),
              Text('5. Guarda tu comprobante'),
              SizedBox(height: 8),
              Container(
                padding: EdgeInsets.all(8),
                color: Colors.orange[50],
                child: Text(
                  '⚠️ Tienes 24 horas para realizar el pago',
                  style: TextStyle(
                    color: Colors.orange[800],
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cerrar'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Clipboard.setData(ClipboardData(text: widget.referenciaTransaccion));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Referencia copiada al portapapeles')),
              );
            },
            child: Text('Copiar Referencia'),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoDialog(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(
            '$label ',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: Colors.grey[700]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(String title, String value, IconData icon, BuildContext context, {bool isTotal = false}) {
    final isSmall = MediaQuery.of(context).size.width < 380;

    return Container(
      padding: EdgeInsets.all(isSmall ? 12 : 14),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: isTotal ? const Color(0xFFC33A94) : const Color(0xFFAFC000),
            size: isSmall ? 18 : 20,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: isSmall ? 12 : 13,
                    color: Colors.grey[600],
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: isSmall ? 14 : 16,
                    fontWeight: FontWeight.bold,
                    color: isTotal ? const Color(0xFFC33A94) : const Color(0xFF333333),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstructionStep(String text, BuildContext context) {
    final isSmall = MediaQuery.of(context).size.width < 380;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 20,
            height: 20,
            margin: EdgeInsets.only(top: 2, right: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF2E7D32),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: const Color(0xFF2E7D32),
                fontSize: isSmall ? 13 : 14,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool esOxxo = widget.metodoPago == 'oxxo';
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isSmall = screenWidth < 380;
    final bool isMedium = screenWidth < 600;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // HEADER CON GRADIENTE MODERNO Y ANIMACIÓN
            AnimatedBuilder(
              animation: _headerAnimation,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(0, (1 - _headerAnimation.value) * -50),
                  child: Opacity(
                    opacity: _headerAnimation.value,
                    child: Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(
                        horizontal: isSmall ? 20 : 24,
                        vertical: isSmall ? 16 : 20,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            const Color(0xFFAFC000),
                            const Color(0xFF8FA300),
                          ],
                        ),
                        borderRadius: const BorderRadius.only(
                          bottomLeft: Radius.circular(24),
                          bottomRight: Radius.circular(24),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          // Animación de carrito exitoso en lugar del icono de palomita
                          Container(
                            width: isSmall ? 100 : 120,
                            height: isSmall ? 100 : 120,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Stack(
                              children: [
                                // Animación centrada perfectamente
                                Center(
                                  child: Container(
                                    width: isSmall ? 400 : 500, // Tamaño ajustado para mejor centrado
                                    height: isSmall ? 400 : 500,
                                    child: Lottie.asset(
                                      'assets/animaciones/carrito_exio.json',
                                      fit: BoxFit.contain,
                                      repeat: true,
                                      alignment: Alignment.center,
                                      errorBuilder: (context, error, stackTrace) {
                                        return Icon(
                                          Icons.check_rounded,
                                          color: const Color(0xFFAFC000),
                                          size: isSmall ? 40 : 50,
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: isSmall ? 16 : 20),

                          // Título principal con animación de escala
                          Transform.scale(
                            scale: _headerAnimation.value,
                            child: Text(
                              '¡Pedido Confirmado!',
                              style: TextStyle(
                                fontSize: isSmall ? 22 : 26,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          SizedBox(height: isSmall ? 8 : 12),

                          // Subtítulo con animación de fade in
                          AnimatedOpacity(
                            opacity: _headerAnimation.value,
                            duration: const Duration(milliseconds: 600),
                            child: Text(
                              _obtenerInstruccionesPago(),
                              style: TextStyle(
                                fontSize: isSmall ? 14 : 16,
                                color: Colors.white.withOpacity(0.9),
                                height: 1.4,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),

            Expanded(
              child: AnimatedBuilder(
                animation: _contentAnimation,
                builder: (context, child) {
                  return Transform.translate(
                    offset: Offset(0, (1 - _contentAnimation.value) * 30),
                    child: Opacity(
                      opacity: _contentAnimation.value,
                      child: SingleChildScrollView(
                        padding: EdgeInsets.all(isSmall ? 16 : 20),
                        child: Column(
                          children: [
                            // TARJETA DE INFORMACIÓN PRINCIPAL
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.all(isSmall ? 16 : 20),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.05),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                                border: Border.all(
                                  color: Colors.grey.withOpacity(0.1),
                                ),
                              ),
                              child: Column(
                                children: [
                                  // Método de pago con icono
                                  Container(
                                    padding: EdgeInsets.all(isSmall ? 12 : 16),
                                    decoration: BoxDecoration(
                                      color: _obtenerColorMetodoPago().withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: _obtenerColorMetodoPago().withOpacity(0.2),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          padding: EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: _obtenerColorMetodoPago(),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(
                                            _obtenerIconoMetodoPago(),
                                            color: Colors.white,
                                            size: isSmall ? 18 : 20,
                                          ),
                                        ),
                                        SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Método de pago',
                                                style: TextStyle(
                                                  fontSize: isSmall ? 12 : 13,
                                                  color: Colors.grey[600],
                                                ),
                                              ),
                                              Text(
                                                _obtenerTextoMetodoPago(),
                                                style: TextStyle(
                                                  fontSize: isSmall ? 14 : 16,
                                                  fontWeight: FontWeight.bold,
                                                  color: _obtenerColorMetodoPago(),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(height: 16),

                                  // Información del pedido
                                  _buildInfoItem(
                                    'Número de pedido',
                                    '#${widget.idPedido}',
                                    Icons.receipt_long,
                                    context,
                                  ),
                                  SizedBox(height: 12),

                                  _buildInfoItem(
                                    'Total',
                                    '\$${widget.total.toStringAsFixed(2)} MXN',
                                    Icons.attach_money,
                                    context,
                                    isTotal: true,
                                  ),
                                  SizedBox(height: 12),

                                  // Referencia de pago (solo para OXXO)
                                  if (esOxxo) ...[
                                    Container(
                                      width: double.infinity,
                                      padding: EdgeInsets.all(isSmall ? 14 : 16),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFF8E1),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: const Color(0xFFFFC107),
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Icon(
                                                Icons.qr_code,
                                                color: const Color(0xFFF15A29),
                                                size: 18,
                                              ),
                                              SizedBox(width: 8),
                                              Text(
                                                'Referencia OXXO',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  color: const Color(0xFFF15A29),
                                                  fontSize: isSmall ? 14 : 15,
                                                ),
                                              ),
                                            ],
                                          ),
                                          SizedBox(height: 8),
                                          Container(
                                            width: double.infinity,
                                            padding: EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius: BorderRadius.circular(8),
                                              border: Border.all(
                                                color: const Color(0xFFF15A29).withOpacity(0.3),
                                              ),
                                            ),
                                            child: Text(
                                              widget.referenciaTransaccion,
                                              style: TextStyle(
                                                fontSize: isSmall ? 16 : 18,
                                                fontWeight: FontWeight.bold,
                                                color: const Color(0xFFF15A29),
                                                letterSpacing: 1.5,
                                              ),
                                              textAlign: TextAlign.center,
                                            ),
                                          ),
                                          SizedBox(height: 8),
                                          Text(
                                            'Presiona para copiar',
                                            style: TextStyle(
                                              color: Colors.grey[600],
                                              fontSize: 12,
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                        ],
                                      ),
                                    ),
                                    SizedBox(height: 16),
                                  ],
                                ],
                              ),
                            ),

                            SizedBox(height: 20),

                            // BOTÓN DE DESCARGAR PDF (solo para OXXO)
                            if (esOxxo)
                              Container(
                                width: double.infinity,
                                height: isSmall ? 50 : 56,
                                child: ElevatedButton(
                                  onPressed: () => _generarPDFOxxo(context),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFF15A29),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    elevation: 2,
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.picture_as_pdf,
                                        color: Colors.white,
                                        size: isSmall ? 18 : 20,
                                      ),
                                      SizedBox(width: 8),
                                      Text(
                                        'Descargar Recibo OXXO',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: isSmall ? 14 : 16,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                            // INSTRUCCIONES OXXO
                            if (esOxxo) ...[
                              SizedBox(height: 20),
                              Container(
                                width: double.infinity,
                                padding: EdgeInsets.all(isSmall ? 16 : 20),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE8F5E8),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: const Color(0xFFAFC000),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.info_outline,
                                          color: const Color(0xFF2E7D32),
                                        ),
                                        SizedBox(width: 8),
                                        Text(
                                          'Instrucciones para pagar en OXXO',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: const Color(0xFF2E7D32),
                                            fontSize: isSmall ? 14 : 16,
                                          ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: 12),
                                    _buildInstructionStep('1. Acude a cualquier tienda OXXO', context),
                                    _buildInstructionStep('2. Di: "Quiero pagar un servicio"', context),
                                    _buildInstructionStep('3. Proporciona la referencia mostrada', context),
                                    _buildInstructionStep('4. Realiza el pago de \$${widget.total.toStringAsFixed(2)}', context),
                                    _buildInstructionStep('5. Guarda tu comprobante de pago', context),
                                    SizedBox(height: 12),
                                    Container(
                                      padding: EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFF8E1),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: const Color(0xFFFFC107),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.access_time,
                                            color: const Color(0xFFF57C00),
                                            size: 16,
                                          ),
                                          SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              'Tienes 24 horas para realizar el pago',
                                              style: TextStyle(
                                                color: const Color(0xFFF57C00),
                                                fontWeight: FontWeight.bold,
                                                fontSize: isSmall ? 12 : 13,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            SizedBox(height: 20),

                            // BOTONES DE ACCIÓN
                            Column(
                              children: [
                                SizedBox(
                                  width: double.infinity,
                                  height: isSmall ? 50 : 56,
                                  child: ElevatedButton(
                                    onPressed: () {
                                      Navigator.pushAndRemoveUntil(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => InicioPantallaClientes(
                                            nombreUsuario: widget.nombreUsuario,
                                            fotoPerfil: widget.fotoPerfil,
                                            idCliente: widget.idCliente,
                                            initialTabIndex: 0,
                                          ),
                                        ),
                                            (route) => false,
                                      );
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFFAFC000),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      elevation: 2,
                                    ),
                                    child: Text(
                                      'Seguir Comprando',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: isSmall ? 14 : 16,
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(height: 12),
                                SizedBox(
                                  width: double.infinity,
                                  height: isSmall ? 50 : 56,
                                  child: OutlinedButton(
                                    onPressed: () {
                                      Navigator.pushAndRemoveUntil(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => InicioPantallaClientes(
                                            nombreUsuario: widget.nombreUsuario,
                                            fotoPerfil: widget.fotoPerfil,
                                            idCliente: widget.idCliente,
                                            initialTabIndex: 3,
                                          ),
                                        ),
                                            (route) => false,
                                      );
                                    },
                                    style: OutlinedButton.styleFrom(
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      side: BorderSide(
                                        color: const Color(0xFFAFC000),
                                        width: 2,
                                      ),
                                    ),
                                    child: Text(
                                      'Ver Mis Pedidos',
                                      style: TextStyle(
                                        color: const Color(0xFFAFC000),
                                        fontWeight: FontWeight.bold,
                                        fontSize: isSmall ? 14 : 16,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}