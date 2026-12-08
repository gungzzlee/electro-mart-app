import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../theme/widgets/widgets.dart';

/// Shell utama dengan Bottom Navigation kapsul melayang berisi 5 tombol bulat:
/// Dashboard, Pesanan, Tambah produk (tengah, cobalt), Produk, Pelanggan.
class AdminShellScreen extends StatelessWidget {
  const AdminShellScreen({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  static const Set<String> _topLevelPaths = {
    '/dashboard',
    '/pesanan',
    '/produk',
    '/pelanggan',
  };

  @override
  Widget build(BuildContext context) {
    final currentPath = GoRouterState.of(context).uri.path;
    final showBottomNav = _topLevelPaths.contains(currentPath);

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          Positioned.fill(child: navigationShell),
          if (showBottomNav)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: FloatingCapsuleBottomNav(
                currentIndex: navigationShell.currentIndex,
                onSelectBranch: (index) {
                  navigationShell.goBranch(
                    index,
                    initialLocation: index == navigationShell.currentIndex,
                  );
                },
                onAddProduct: () => context.push('/produk/tambah'),
              ),
            ),
        ],
      ),
    );
  }
}
