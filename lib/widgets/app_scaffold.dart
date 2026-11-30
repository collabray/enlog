import 'package:flutter/material.dart';

class AppTabItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;

  const AppTabItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });
}

class AppScaffold extends StatelessWidget {
  final Widget body;
  final int currentIndex;
  final ValueChanged<int> onTabChanged;
  final List<AppTabItem>? tabs;
  final Widget? headerStats;
  final List<Widget>? banners;

  const AppScaffold({
    super.key,
    required this.body,
    required this.currentIndex,
    required this.onTabChanged,
    this.tabs,
    this.headerStats,
    this.banners,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final defaultTabs = const [
      AppTabItem(
        label: 'Add',
        icon: Icons.add_circle_outline,
        activeIcon: Icons.add_circle,
      ),
      AppTabItem(
        label: 'Logbook',
        icon: Icons.menu_book_outlined,
        activeIcon: Icons.menu_book,
      ),
      AppTabItem(
        label: 'Progress',
        icon: Icons.bar_chart_outlined,
        activeIcon: Icons.bar_chart,
      ),
      AppTabItem(
        label: 'Export',
        icon: Icons.download_outlined,
        activeIcon: Icons.download,
      ),
      AppTabItem(
        label: 'Settings',
        icon: Icons.tune_outlined,
        activeIcon: Icons.tune,
      ),
    ];

    final effectiveTabs = tabs ?? defaultTabs;

    return Scaffold(
      appBar: AppBar(
        title: const _EngLogBrand(),
        actions: [
          if (headerStats != null) headerStats!,
        ],
        elevation: 0,
      ),
      body: Column(
        children: [
          if (banners != null && banners!.isNotEmpty) ...banners!,
          Expanded(child: body),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: onTabChanged,
        destinations: effectiveTabs.map((t) {
          return NavigationDestination(
            icon: Icon(t.icon, color: colorScheme.onSurface.withOpacity(0.6)),
            selectedIcon: Icon(t.activeIcon, color: colorScheme.onPrimary),
            label: t.label,
          );
        }).toList(),
      ),
    );
  }
}

class _EngLogBrand extends StatelessWidget {
  const _EngLogBrand();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _EngLogIcon(),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'EngLog',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 18,
                color: Colors.white,
                letterSpacing: 0.01,
              ),
            ),
            Text(
              "Engineer's logbook",
              style: TextStyle(
                fontSize: 11,
                color: Colors.white.withOpacity(0.78),
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _EngLogIcon extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(32, 32),
      painter: _LogoIconPainter(),
    );
  }
}

class _LogoIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    // Background rect — use app-bar primary colour (navy in Blueprint)
    paint.color = const Color(0xFF1A3A6B);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width, size.height),
        const Radius.circular(4),
      ),
      paint,
    );
    // Page (off-white card)
    paint.color = const Color(0xFFF4F6FB);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(7, 4, 18, 16),
        const Radius.circular(2),
      ),
      paint,
    );
    // Ruled lines on page
    final linePaint = Paint()
      ..color = const Color(0xFF3A6EA5)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(const Offset(10, 9),    const Offset(22, 9),    linePaint);
    canvas.drawLine(const Offset(10, 12.5), const Offset(22, 12.5), linePaint);
    canvas.drawLine(const Offset(10, 16),   const Offset(17, 16),   linePaint);
    // Amber ruler accent
    final rulerPaint = Paint()
      ..color = const Color(0xFFF5A623)
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(const Offset(4,  27), const Offset(28, 27), rulerPaint);
    canvas.drawLine(const Offset(4,  24), const Offset(4,  30), rulerPaint);
    canvas.drawLine(const Offset(28, 24), const Offset(28, 30), rulerPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
