import 'package:flutter/material.dart';

class MenuInferiorFlorerias extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const MenuInferiorFlorerias({super.key, required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    const Color verdeLima = Color(0xFFC3D600);
    return Container(
      decoration: BoxDecoration(boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 12, offset: const Offset(0, -4))]),
      child: ClipRRect(
        borderRadius: const BorderRadius.only(topLeft: Radius.circular(25), topRight: Radius.circular(25)),
        child: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: verdeLima,
          unselectedItemColor: Colors.grey,
          currentIndex: currentIndex.clamp(0, 4),
          onTap: onTap,
          items: [
            _navItem('assets/iconos/hogar.png', Icons.home, 'Inicio', 0),
            _navItem('assets/iconos/logistica.png', Icons.local_florist, 'Pedidos', 1),
            _navItem('assets/iconos/estadistico.png', Icons.shopping_cart, 'Estadísticas', 2),
            _navItem('assets/iconos/atencion-al-cliente.png', Icons.list_alt, 'Soporte', 3),
            _navItem('assets/iconos/lista.png', Icons.more_horiz, 'Más', 4),
          ],
        ),
      ),
    );
  }

  BottomNavigationBarItem _navItem(String iconPath, IconData fallback, String label, int index) {
    const Color verdeLima = Color(0xFFC3D600);
    return BottomNavigationBarItem(
      icon: SizedBox(
        height: 28,
        width: 28,
        child: Image.asset(
          iconPath,
          fit: BoxFit.contain,
          color: currentIndex == index ? verdeLima : Colors.grey,
          errorBuilder: (_, __, ___) => Icon(fallback, size: 24, color: currentIndex == index ? verdeLima : Colors.grey),
        ),
      ),
      label: label,
    );
  }
}