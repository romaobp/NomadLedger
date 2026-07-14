import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomadledger/presentation/providers/dashboard_provider.dart';
import 'package:nomadledger/presentation/providers/trip_provider.dart';
import 'package:nomadledger/presentation/screens/dashboard/insights_screen.dart';
import 'package:nomadledger/presentation/screens/settings/settings_screen.dart';
import 'package:nomadledger/presentation/screens/trips/trips_screen.dart';
import 'package:nomadledger/presentation/screens/audio/audio_notes_screen.dart';
import 'package:nomadledger/presentation/screens/budget/budget_screen.dart';
import 'package:nomadledger/presentation/screens/camera/price_scanner_screen.dart';
import 'package:nomadledger/presentation/screens/camera/receipt_scanner_screen.dart';
import 'package:nomadledger/presentation/screens/cash/cash_tracker_screen.dart';
import 'package:nomadledger/presentation/screens/goals/goals_screen.dart';
import 'package:nomadledger/presentation/screens/tools/tip_calculator_screen.dart';
import 'package:nomadledger/presentation/screens/tools/exchange_alerts_screen.dart';
import 'package:nomadledger/presentation/screens/traveler/cost_of_living_screen.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataAsync = ref.watch(dashboardDataProvider);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.auto_awesome_outlined),
            tooltip: 'Análisis IA',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const InsightsScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
        ],
      ),
      body: dataAsync.when(
        data: (data) => SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ActiveTripWidget(),
              _BalanceSummary(data: data, colors: colors),
              const SizedBox(height: 16),
              _PatrimonioCard(data: data, theme: theme),
              const SizedBox(height: 16),
              _MonthlyChart(data: data, colors: colors),
              const SizedBox(height: 16),
              _PieChartSection(data: data, colors: colors),
              const SizedBox(height: 16),
              _QuickActionsGrid(theme: theme),
              const SizedBox(height: 16),
            ],
          ),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}

class _BalanceSummary extends StatelessWidget {
  final DashboardData data;
  final ColorScheme colors;
  const _BalanceSummary({required this.data, required this.colors});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text('Balance del Período', style: Theme.of(context).textTheme.titleSmall?.copyWith(color: colors.onSurfaceVariant)),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '\$${data.balanceReal.toStringAsFixed(2)}',
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: data.balanceReal >= 0 ? Colors.green : Colors.red,
                        ),
                  ),
                  const SizedBox(width: 8),
                  Tooltip(
                    message: 'Balance Real = Operativo + Variación Activos - Variación Pasivos',
                    child: Icon(Icons.info_outline, size: 18, color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _BalanceDetailRow(label: 'Balance Operativo', amount: data.balanceOperativo, color: Colors.green),
            const SizedBox(height: 4),
            _BalanceDetailRow(label: 'Variación Activos', amount: data.variacionActivos, color: Colors.blue),
            const SizedBox(height: 4),
            _BalanceDetailRow(label: 'Variación Pasivos', amount: data.variacionPasivos, color: Colors.red),
            const SizedBox(height: 16),
            Row(
              children: [
                const Spacer(),
                _LabeledAmount(label: 'Ingresos', amount: data.totalIngresos, color: Colors.green),
                const Spacer(),
                _LabeledAmount(label: 'Gastos', amount: data.totalGastos, color: Colors.red),
                const Spacer(),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BalanceDetailRow extends StatelessWidget {
  final String label;
  final double amount;
  final Color color;
  const _BalanceDetailRow({required this.label, required this.amount, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey[600])),
        ),
        Text(
          '${amount >= 0 ? '+' : ''}\$${amount.toStringAsFixed(2)}',
          style: TextStyle(fontWeight: FontWeight.w600, color: color, fontSize: 13),
        ),
      ],
    );
  }
}

class _PatrimonioCard extends StatelessWidget {
  final DashboardData data;
  final ThemeData theme;
  const _PatrimonioCard({required this.data, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Spacer(),
            _MiniStat(label: 'Activos', amount: data.totalAssets, icon: Icons.account_balance, color: Colors.green),
            const Spacer(),
            _MiniStat(label: 'Pasivos', amount: data.totalLiabilities, icon: Icons.credit_card, color: Colors.red),
            const Spacer(),
            _MiniStat(label: 'Patrimonio', amount: data.patrimonioNeto, icon: Icons.monetization_on, color: Colors.blue),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}

class _MonthlyChart extends StatelessWidget {
  final DashboardData data;
  final ColorScheme colors;
  const _MonthlyChart({required this.data, required this.colors});

  @override
  Widget build(BuildContext context) {
    final entries = data.balanceMensual.entries.toList();
    final maxVal = entries.map((e) => e.value.abs()).reduce((a, b) => a > b ? a : b);

    if (maxVal == 0) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.bar_chart, size: 48, color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3)),
                const SizedBox(height: 8),
                Text('Agrega movimientos para ver la evolución', style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ),
      );
    }

    final minVal = -maxVal;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Evolución Mensual (Operativo)', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 16),
            SizedBox(
              height: 180,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: maxVal * 1.2,
                  minY: minVal * 1.2,
                  barGroups: entries.asMap().entries.map((e) {
                    final i = e.key;
                    final entry = e.value;
                    return BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: entry.value,
                          color: entry.value >= 0 ? Colors.green : Colors.red,
                          width: 18,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                        ),
                      ],
                    );
                  }).toList(),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, _) {
                          final idx = value.toInt();
                          if (idx < 0 || idx >= entries.length) return const SizedBox.shrink();
                          final label = entries[idx].key.split('-').last;
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(label, style: const TextStyle(fontSize: 10)),
                          );
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: maxVal * 0.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PieChartSection extends StatelessWidget {
  final DashboardData data;
  final ColorScheme colors;
  const _PieChartSection({required this.data, required this.colors});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Gastos por Categoría', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            if (data.gastosPorCategoria.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(child: Text('Sin gastos registrados', style: theme.textTheme.bodySmall)),
              )
            else
              SizedBox(
                height: 200,
                child: Row(
                  children: [
                    Expanded(
                      child: PieChart(
                        PieChartData(
                          sections: _buildPieSections(data.gastosPorCategoria),
                          sectionsSpace: 2,
                          centerSpaceRadius: 30,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(child: _PieLegend(data: data.gastosPorCategoria)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<PieChartSectionData> _buildPieSections(Map<String, double> categories) {
    final total = categories.values.fold(0.0, (a, b) => a + b);
    final pieColors = [Colors.blue, Colors.red, Colors.orange, Colors.purple, Colors.teal, Colors.pink, Colors.amber, Colors.indigo];
    var i = 0;
    return categories.entries.map((e) {
      final pct = total > 0 ? (e.value / total * 100) : 0.0;
      final color = pieColors[i % pieColors.length];
      i++;
      return PieChartSectionData(
        value: e.value,
        color: color,
        radius: 45,
        title: '${pct.toStringAsFixed(0)}%',
        titleStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
      );
    }).toList();
  }
}

class _PieLegend extends StatelessWidget {
  final Map<String, double> data;
  const _PieLegend({required this.data});

  @override
  Widget build(BuildContext context) {
    final pieColors = [Colors.blue, Colors.red, Colors.orange, Colors.purple, Colors.teal, Colors.pink, Colors.amber, Colors.indigo];
    var i = 0;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: data.entries.map((e) {
        final color = pieColors[i % pieColors.length];
        i++;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: [
              Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${e.key.replaceAll('_', ' ')}  \$${e.value.toStringAsFixed(0)}',
                  style: const TextStyle(fontSize: 11),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _LabeledAmount extends StatelessWidget {
  final String label;
  final double amount;
  final Color color;
  const _LabeledAmount({required this.label, required this.amount, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text('\$${amount.toStringAsFixed(2)}', style: TextStyle(fontWeight: FontWeight.w600, color: color)),
        ),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final double amount;
  final IconData icon;
  final Color color;
  const _MiniStat({required this.label, required this.amount, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text('\$${amount.toStringAsFixed(0)}', style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 13)),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(label, style: Theme.of(context).textTheme.bodySmall),
        ),
      ],
    );
  }
}

// ─── Active trip mini widget on dashboard ─────────────────────────────────────

class _ActiveTripWidget extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tripAsync = ref.watch(activeTripProvider);
    return tripAsync.when(
      data: (trip) {
        if (trip == null) return const SizedBox.shrink();
        final theme = Theme.of(context);
        final color = trip.isOverBudget ? Colors.red : Colors.green;
        return GestureDetector(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TripsScreen())),
          child: Card(
            color: theme.colorScheme.primaryContainer,
            margin: const EdgeInsets.only(bottom: 16),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                const Icon(Icons.flight_takeoff, size: 20),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Viaje activo: ${trip.name}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  Text('${trip.destination} · \$${trip.spentAmount.toStringAsFixed(0)} / \$${trip.budgetAmount.toStringAsFixed(0)}',
                      style: theme.textTheme.bodySmall),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(value: trip.budgetProgress, minHeight: 4, color: color,
                        backgroundColor: theme.colorScheme.onPrimaryContainer.withValues(alpha: 0.2)),
                  ),
                ])),
                const Icon(Icons.chevron_right, size: 18),
              ]),
            ),
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
    );
  }
}

// ─── Quick Actions Grid (reemplaza el FAB speed-dial) ──────────────────────────

class _QuickActionsGrid extends StatelessWidget {
  final ThemeData theme;
  const _QuickActionsGrid({required this.theme});

  @override
  Widget build(BuildContext context) {
    final actions = [
      _ServiceCard(icon: Icons.document_scanner, label: 'Escanear recibo', color: Colors.purple, screen: const ReceiptScannerScreen()),
      _ServiceCard(icon: Icons.savings, label: 'Control efectivo', color: Colors.green, screen: const CashTrackerScreen()),
      _ServiceCard(icon: Icons.mic, label: 'Nota de voz', color: Colors.red, screen: const AudioNotesScreen()),
      _ServiceCard(icon: Icons.pie_chart, label: 'Presupuestos', color: Colors.blue, screen: const BudgetScreen()),
      _ServiceCard(icon: Icons.flag, label: 'Metas financieras', color: Colors.amber, screen: const GoalsScreen()),
      _ServiceCard(icon: Icons.calculate, label: 'Calculadora propina', color: Colors.orange, screen: const TipCalculatorScreen()),
      _ServiceCard(icon: Icons.notifications, label: 'Alertas de cambio', color: Colors.cyan, screen: const ExchangeAlertsScreen()),
      _ServiceCard(icon: Icons.public, label: 'Costo de vida', color: Colors.deepOrange, screen: const CostOfLivingScreen()),
      _ServiceCard(icon: Icons.camera_alt, label: 'Escanear precio', color: Colors.teal, screen: const PriceScannerScreen()),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Servicios', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: actions.map((a) => _ServiceCardWidget(action: a, theme: theme)).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _ServiceCard {
  final IconData icon;
  final String label;
  final Color color;
  final Widget screen;
  const _ServiceCard({required this.icon, required this.label, required this.color, required this.screen});
}

class _ServiceCardWidget extends StatelessWidget {
  final _ServiceCard action;
  final ThemeData theme;
  const _ServiceCardWidget({required this.action, required this.theme});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => action.screen)),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: (MediaQuery.of(context).size.width - 64) / 3 - 8,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: action.color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: action.color.withValues(alpha: 0.2)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(action.icon, size: 24, color: action.color),
            const SizedBox(height: 6),
            Text(
              action.label,
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: action.color),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}