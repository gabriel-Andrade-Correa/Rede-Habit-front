import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_controller.dart';
import '../ui/app_chrome.dart';
import 'feed_screen.dart';
import 'habits_screen.dart';
import 'insights_screen.dart';
import 'profile_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const FeedScreen(),
      const HabitsScreen(),
      const InsightsScreen(),
      const ProfileScreen(),
    ];
    final bottomSafeGap = MediaQuery.paddingOf(context).bottom + 84;

    return Consumer<AppController>(
      builder: (context, controller, _) {
        return Scaffold(
          backgroundColor: const Color(0xFF141414),
          extendBody: true,
          extendBodyBehindAppBar: false,
          appBar: AppBar(
            backgroundColor: const Color(0xFF0A0A0A),
            foregroundColor: const Color(0xFFE2E8F0),
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            forceMaterialTransparency: false,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Rede Habit'),
                Text(
                  controller.user == null ? 'Seu ritmo, todo dia' : 'Ola, ${controller.user!.name}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: const Color(0xFFAEC3DA),
                      ),
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () => controller.refreshAll(),
              ),
              IconButton(
                icon: const Icon(Icons.logout),
                onPressed: () => controller.logout(),
              ),
            ],
          ),
          body: AppBackdrop(
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomSafeGap),
              child: pages[_currentIndex],
            ),
          ),
          bottomNavigationBar: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: NavigationBar(
                backgroundColor: const Color(0x55121212),
                indicatorColor: const Color(0x33474747),
                animationDuration: const Duration(milliseconds: 200),
                selectedIndex: _currentIndex,
                onDestinationSelected: (index) {
                  setState(() {
                    _currentIndex = index;
                  });
                },
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.dynamic_feed_outlined),
                    selectedIcon: Icon(Icons.dynamic_feed),
                    label: 'Feed',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.check_circle_outline),
                    selectedIcon: Icon(Icons.check_circle),
                    label: 'Habitos',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.insights_outlined),
                    selectedIcon: Icon(Icons.insights),
                    label: 'Stats',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.person_outline),
                    selectedIcon: Icon(Icons.person),
                    label: 'Perfil',
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
