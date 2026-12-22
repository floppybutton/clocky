import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../features/dashboard/dashboard_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/time_cards/time_cards_screen.dart';
import '../state/clocky_controller.dart';
import 'theme/bento_widgets.dart';
import 'theme/clocky_theme.dart';

class ClockyApp extends StatelessWidget {
  const ClockyApp({super.key, required this.controller});

  final ClockyController controller;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ClockyController>.value(
      value: controller,
      child: Consumer<ClockyController>(
        builder: (context, ctrl, _) {
          return MaterialApp(
            title: 'Clocky',
            debugShowCheckedModeBanner: false,
            theme: ClockyTheme.build(ClockyPalette.morningMist),
            darkTheme: ClockyTheme.build(ClockyPalette.twilight),
            themeMode: ctrl.settings.themePreference.themeMode,
            home: const _ClockyHomeShell(),
          );
        },
      ),
    );
  }
}

class _ClockyHomeShell extends StatefulWidget {
  const _ClockyHomeShell();

  @override
  State<_ClockyHomeShell> createState() => _ClockyHomeShellState();
}

class _ClockyHomeShellState extends State<_ClockyHomeShell> {
  int _tabIndex = 0;
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _tabIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToTab(int index) {
    if (_tabIndex == index) return;
    setState(() => _tabIndex = index);
    if (_pageController.hasClients) {
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ClockyController>();
    final p = ClockyPalette.of(context);

    if (!controller.isLoaded) {
      return ClockyBackdrop(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Center(
            child: CircularProgressIndicator(color: p.peachAccent),
          ),
        ),
      );
    }

    return ClockyBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        body: PageView(
          controller: _pageController,
          physics: const BouncingScrollPhysics(),
          onPageChanged: (index) {
            if (_tabIndex != index) {
              setState(() => _tabIndex = index);
            }
          },
          children: [
            DashboardScreen(
              onOpenTimeCards: () => _goToTab(1),
              onOpenSettings: () => _goToTab(2),
            ),
            const TimeCardsScreen(),
            const SettingsScreen(),
          ],
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 14),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: p.navBarBg,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.22),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      _NavPillItem(
                        icon: Icons.donut_large_rounded,
                        label: 'Overview',
                        selected: _tabIndex == 0,
                        onTap: () => _goToTab(0),
                      ),
                      _NavPillItem(
                        icon: Icons.view_agenda_rounded,
                        label: 'Time Cards',
                        selected: _tabIndex == 1,
                        onTap: () => _goToTab(1),
                      ),
                      _NavPillItem(
                        icon: Icons.tune_rounded,
                        label: 'Settings',
                        selected: _tabIndex == 2,
                        onTap: () => _goToTab(2),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavPillItem extends StatelessWidget {
  const _NavPillItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = ClockyPalette.of(context);
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: selected ? p.peachAccent : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 19,
                color: selected ? p.peachAccentInk : p.inkSecondary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: selected ? p.peachAccentInk : p.inkSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
