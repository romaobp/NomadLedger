import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomadledger/data/models/liability_model.dart';
import 'package:nomadledger/presentation/providers/liability_provider.dart';

class LiabilityFormDialog extends ConsumerStatefulWidget {
  final LiabilityModel? liability;

  const LiabilityFormDialog({super.key, this.liability});

  @override
  ConsumerState<LiabilityFormDialog> createState() => _LiabilityFormDialogState();
}

class _LiabilityFormDialogState extends ConsumerState<LiabilityFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _totalCtrl;
  late final TextEditingController _remainingCtrl;
  late final TextEditingController _interestCtrl;
  late final TextEditingController _notesCtrl;
  late String _type;
  late String _currency;

  final _types = ['tarjeta_credito', 'prestamo', 'hipoteca', 'otro'];
  final _currencies = ['USD', 'EUR', 'ARS', 'BRL', 'COP', 'MXN', 'GBP', 'JPY'];

  @override
  void initState() {
    super.initState();
    final l = widget.liability;
    _nameCtrl = TextEditingController(text: l?.name ?? '');
    _totalCtrl = TextEditingController(text: l?.totalAmount.toString() ?? '');
    _remainingCtrl = TextEditingController(text: l?.remainingAmount.toString() ?? '');
    _interestCtrl = TextEditingController(text: l?.interestRate?.toString() ?? '');
    _notesCtrl = TextEditingController(text: l?.notes ?? '');
    _type = l?.type ?? 'tarjeta_credito';
    _currency = l?.currency ?? 'USD';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _totalCtrl.dispose();
    _remainingCtrl.dispose();
    _interestCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.liability != null;
    return AlertDialog(
      title: Text(isEditing ? 'Editar Pasivo' : 'Nuevo Pasivo'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Nombre'),
                validator: (v) => v == null || v.trim().isEmpty ? 'Requerido' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _type,
                decoration: const InputDecoration(labelText: 'Tipo'),
                items: _types.map((t) => DropdownMenuItem(value: t, child: Text(t.replaceAll('_', ' ')))).toList(),
                onChanged: (v) => setState(() => _type = v!),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _totalCtrl,
                      decoration: const InputDecoration(labelText: 'Total'),
                      keyboardType: TextInputType.number,
                      validator: (v) => v == null || double.tryParse(v) == null ? 'Número' : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _remainingCtrl,
                      decoration: const InputDecoration(labelText: 'Restante'),
                      keyboardType: TextInputType.number,
                      validator: (v) => v == null || double.tryParse(v) == null ? 'Número' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _interestCtrl,
                      decoration: const InputDecoration(labelText: 'Interés % (opcional)'),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _currency,
                      items: _currencies.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                      onChanged: (v) => setState(() => _currency = v!),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesCtrl,
                decoration: const InputDecoration(labelText: 'Notas (opcional)'),
                maxLines: 2,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(
          onPressed: () async {
            if (!_formKey.currentState!.validate()) return;
            final liability = LiabilityModel(
              id: widget.liability?.id,
              name: _nameCtrl.text.trim(),
              type: _type,
              totalAmount: double.parse(_totalCtrl.text),
              remainingAmount: double.parse(_remainingCtrl.text),
              currency: _currency,
              interestRate: double.tryParse(_interestCtrl.text),
              notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
            );
            final repo = ref.read(liabilityRepositoryProvider);
            if (isEditing) {
              await repo.update(liability);
            } else {
              await repo.insert(liability);
            }
            ref.invalidate(liabilityListProvider);
            if (context.mounted) Navigator.pop(context);
          },
          child: Text(isEditing ? 'Actualizar' : 'Guardar'),
        ),
      ],
    );
  }
}
