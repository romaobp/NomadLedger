import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomadledger/presentation/providers/navigation_provider.dart';
import 'package:nomadledger/presentation/screens/advisor/advisor_screen.dart';
import 'package:nomadledger/presentation/screens/dashboard/dashboard_screen.dart';
import 'package:nomadledger/presentation/screens/portfolio/portfolio_screen.dart';
import 'package:nomadledger/presentation/screens/transactions/transactions_screen.dart';
import 'package:nomadledger/presentation/screens/traveler/travel_hub_screen.dart';

class HomeShell extends ConsumerWidget {
  const HomeShell({super.key});

  static final _screens = <Widget>[
    const DashboardScreen(),
    const TransactionsScreen(),
    const PortfolioScreen(),
    const TravelHubScreen(),
    const AdvisorScreen(),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = ref.watch(navigationIndexProvider);

    return Scaffold(
      body: IndexedStack(index: currentIndex, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (i) =>
            ref.read(navigationIndexProvider.notifier).state = i,
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: 'Dashboard'),
          NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long),
              label: 'Movimientos'),
          NavigationDestination(
              icon: Icon(Icons.account_balance_wallet_outlined),
              selectedIcon: Icon(Icons.account_balance_wallet),
              label: 'Cartera'),
          NavigationDestination(
              icon: Icon(Icons.flight_outlined),
              selectedIcon: Icon(Icons.flight),
              label: 'Viajero'),
          NavigationDestination(
              icon: Icon(Icons.school_outlined),
              selectedIcon: Icon(Icons.school),
              label: 'FinBot'),
        ],
      ),
    );
  }
}