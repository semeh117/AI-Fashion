import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/aura_background.dart';
import '../../advisor/presentation/advisor_page.dart';
import '../../advisor/presentation/favorites_page.dart';
import '../../advisor/presentation/history_page.dart';
import '../../auth/providers/auth_controller.dart';
import '../../settings/presentation/settings_page.dart';
import '../../wardrobe/presentation/wardrobe_page.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _currentIndex = 0;

  final _titles = const [
    'Wardrobe Studio',
    'AI Advisor',
    'Wardrobe Stats',
    'Outfit History',
    'Profile Settings',
  ];

  final _pages = const [
    WardrobePage(),
    AdvisorPage(),
    OutfitHistoryPage(),
    SettingsPage(),
  ];

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).valueOrNull;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 980;

        return Scaffold(
          extendBody: true,
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_titles[_currentIndex]),
                if (user != null)
                  Text(
                    'Welcome, ${user.displayName}',
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Favorite outfits',
                onPressed: _openFavorites,
                icon: const Icon(Icons.favorite_border),
              ),
              Container(
                margin: const EdgeInsets.only(right: 10),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.78),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IconButton(
                  tooltip: 'Sign out',
                  onPressed: _logout,
                  icon: const Icon(Icons.logout),
                ),
              ),
            ],
          ),
          body: AuraBackground(
            child: isWide
                ? Row(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 10, 6, 16),
                        child: _PremiumRail(
                          currentIndex: _currentIndex,
                          onSelected: (index) {
                            setState(() {
                              _currentIndex = index;
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(0, 10, 14, 16),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(30),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.7),
                                border: Border.all(color: const Color(0xFFD3E3E5)),
                              ),
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 320),
                                child: _pages[_currentIndex],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                : AnimatedSwitcher(
                    duration: const Duration(milliseconds: 320),
                    child: _pages[_currentIndex],
                  ),
          ),
          bottomNavigationBar: isWide
              ? null
              : NavigationBar(
                  selectedIndex: _currentIndex,
                  onDestinationSelected: (index) {
                    setState(() {
                      _currentIndex = index;
                    });
                  },
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.checkroom_outlined),
                      selectedIcon: Icon(Icons.checkroom),
                      label: 'Wardrobe',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.auto_awesome_outlined),
                      selectedIcon: Icon(Icons.auto_awesome),
                      label: 'Advisor',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.history_outlined),
                      selectedIcon: Icon(Icons.history),
                      label: 'History',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.settings_outlined),
                      selectedIcon: Icon(Icons.settings),
                      label: 'Settings',
                    ),
                  ],
                ),
        );
      },
    );
  }

  Future<void> _logout() async {
    await ref.read(authControllerProvider.notifier).signOut();
    if (!mounted) {
      return;
    }
    showAppSnackBar(context, 'Session closed.');
  }

  void _openFavorites() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          extendBody: true,
          appBar: AppBar(
            title: const Text('Favorite Outfits'),
          ),
          body: AuraBackground(
            child: const FavoritesPage(),
          ),
        ),
      ),
    );
  }
}

class _PremiumRail extends StatelessWidget {
  const _PremiumRail({
    required this.currentIndex,
    required this.onSelected,
  });

  final int currentIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 110,
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: Colors.white.withOpacity(0.82),
        border: Border.all(color: const Color(0xFFD3E4E6)),
      ),
      child: NavigationRail(
        backgroundColor: Colors.transparent,
        selectedIndex: currentIndex,
        labelType: NavigationRailLabelType.all,
        onDestinationSelected: onSelected,
        destinations: const [
          NavigationRailDestination(
            icon: Icon(Icons.checkroom_outlined),
            selectedIcon: Icon(Icons.checkroom),
            label: Text('Wardrobe'),
          ),
          NavigationRailDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome),
            label: Text('Advisor'),
          ),
          NavigationRailDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: Text('Stats'),
          ),
          NavigationRailDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: Text('History'),
          ),
          NavigationRailDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: Text('Settings'),
          ),
        ],
      ),
    );
  }
}
