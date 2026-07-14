import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomadledger/presentation/screens/traveler/traveler_screen.dart';
import 'package:nomadledger/presentation/screens/trips/trips_screen.dart';

/// Pantalla unificada que fusiona el modo Viaje y Viajero.
/// Contiene dos secciones principales: gestión de viajes y herramientas de viajero.
class TravelHubScreen extends ConsumerStatefulWidget {
  const TravelHubScreen({super.key});

  @override
  ConsumerState<TravelHubScreen> createState() => _TravelHubScreenState();
}

class _TravelHubScreenState extends ConsumerState<TravelHubScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Viajero'),
        bottom: TabBar(
          controller: _tabCtrl,
          tabs: const [
            Tab(icon: Icon(Icons.flight_takeoff, size: 20), text: 'Mis Viajes'),
            Tab(icon: Icon(Icons.explore, size: 20), text: 'Herramientas'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          // Sección de viajes (antiguo TripsScreen)
          const TripsScreen(),
          // Sección de herramientas de viajero (antiguo TravelerScreen)
          const TravelerScreen(),
        ],
      ),
    );
  }
}