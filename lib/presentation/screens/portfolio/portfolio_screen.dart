import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomadledger/data/models/asset_model.dart';
import 'package:nomadledger/data/models/liability_model.dart';
import 'package:nomadledger/presentation/providers/asset_provider.dart';
import 'package:nomadledger/presentation/providers/liability_provider.dart';
import 'package:nomadledger/presentation/screens/portfolio/widgets/asset_form_dialog.dart';
import 'package:nomadledger/presentation/screens/portfolio/widgets/liability_form_dialog.dart';

class PortfolioScreen extends ConsumerStatefulWidget {
  const PortfolioScreen({super.key});

  @override
  ConsumerState<PortfolioScreen> createState() => _PortfolioScreenState();
}

class _PortfolioScreenState extends ConsumerState<PortfolioScreen> {
  int _tab = 0; // 0 = assets, 1 = liabilities

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final assetsAsync = ref.watch(assetListProvider);
    final liabilitiesAsync = ref.watch(liabilityListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cartera'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, label: Text('Activos'), icon: Icon(Icons.trending_up)),
                ButtonSegment(value: 1, label: Text('Pasivos'), icon: Icon(Icons.trending_down)),
              ],
              selected: {_tab},
              onSelectionChanged: (v) => setState(() => _tab = v.first),
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showForm(context),
        child: const Icon(Icons.add),
      ),
      body: _tab == 0 ? _buildAssetsList(theme, assetsAsync) : _buildLiabilitiesList(theme, liabilitiesAsync),
    );
  }

  Widget _buildAssetsList(ThemeData theme, AsyncValue<List<AssetModel>> async) {
    return async.when(
      data: (assets) {
        if (assets.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.account_balance_wallet, size: 64, color: theme.colorScheme.primary.withValues(alpha: 0.3)),
                const SizedBox(height: 12),
                Text('Sin activos aún', style: theme.textTheme.titleMedium),
              ],
            ),
          );
        }
        final total = assets.fold(0.0, (sum, a) => sum + a.value);
        return Column(
          children: [
            Card(
              margin: const EdgeInsets.all(16),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Text('Total activos: ', style: theme.textTheme.titleSmall),
                    Text('\$${total.toStringAsFixed(2)}', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: Colors.green)),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: assets.length,
                itemBuilder: (_, i) => _AssetTile(asset: assets[i], onEdit: () => _showForm(context, asset: assets[i])),
              ),
            ),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }

  Widget _buildLiabilitiesList(ThemeData theme, AsyncValue<List<LiabilityModel>> async) {
    return async.when(
      data: (liabilities) {
        if (liabilities.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.credit_card, size: 64, color: theme.colorScheme.primary.withValues(alpha: 0.3)),
                const SizedBox(height: 12),
                Text('Sin pasivos aún', style: theme.textTheme.titleMedium),
              ],
            ),
          );
        }
        final total = liabilities.fold(0.0, (sum, l) => sum + l.remainingAmount);
        return Column(
          children: [
            Card(
              margin: const EdgeInsets.all(16),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Text('Total pasivos: ', style: theme.textTheme.titleSmall),
                    Text('\$${total.toStringAsFixed(2)}', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: Colors.red)),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: liabilities.length,
                itemBuilder: (_, i) => _LiabilityTile(liability: liabilities[i], onEdit: () => _showForm(context, liability: liabilities[i])),
              ),
            ),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }

  void _showForm(BuildContext context, {AssetModel? asset, LiabilityModel? liability}) {
    showDialog(
      context: context,
      builder: (_) => asset != null || _tab == 0
          ? AssetFormDialog(asset: asset)
          : LiabilityFormDialog(liability: liability),
    );
  }
}

class _AssetTile extends StatelessWidget {
  final AssetModel asset;
  final VoidCallback onEdit;

  const _AssetTile({required this.asset, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    final isCurrent = asset.type == 'corriente';
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isCurrent ? Colors.green.withValues(alpha: 0.15) : Colors.blue.withValues(alpha: 0.15),
          child: Icon(isCurrent ? Icons.account_balance : Icons.home, color: isCurrent ? Colors.green : Colors.blue),
        ),
        title: Text(asset.name, style: const TextStyle(fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
        subtitle: Text('${asset.category.replaceAll('_', ' ')} · ${asset.currency}', overflow: TextOverflow.ellipsis),
        trailing: FittedBox(fit: BoxFit.scaleDown, child: Text('\$${asset.value.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold))),
        onTap: onEdit,
      ),
    );
  }
}

class _LiabilityTile extends StatelessWidget {
  final LiabilityModel liability;
  final VoidCallback onEdit;

  const _LiabilityTile({required this.liability, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    final progress = liability.totalAmount > 0 ? liability.remainingAmount / liability.totalAmount : 1.0;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.red.withValues(alpha: 0.15),
          child: const Icon(Icons.credit_card, color: Colors.red),
        ),
        title: Text(liability.name, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${liability.type.replaceAll('_', ' ')} · ${liability.currency}'),
            const SizedBox(height: 4),
            LinearProgressIndicator(value: progress, color: progress > 0.7 ? Colors.red : Colors.orange),
          ],
        ),
        trailing: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('\$${liability.remainingAmount.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold)),
              Text('\$${liability.totalAmount.toStringAsFixed(0)}', style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        onTap: onEdit,
      ),
    );
  }
}
