import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomadledger/data/models/asset_model.dart';
import 'package:nomadledger/presentation/providers/asset_provider.dart';

class AssetFormDialog extends ConsumerStatefulWidget {
  final AssetModel? asset;

  const AssetFormDialog({super.key, this.asset});

  @override
  ConsumerState<AssetFormDialog> createState() => _AssetFormDialogState();
}

class _AssetFormDialogState extends ConsumerState<AssetFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _valueCtrl;
  late final TextEditingController _notesCtrl;
  late String _type;
  late String _category;
  late String _currency;

  final _types = ['corriente', 'no_corriente'];
  final _categories = ['cuenta_bancaria', 'inversion', 'cripto', 'propiedad', 'vehiculo', 'otro'];
  final _currencies = ['USD', 'EUR', 'ARS', 'BRL', 'COP', 'MXN', 'GBP', 'JPY'];

  @override
  void initState() {
    super.initState();
    final a = widget.asset;
    _nameCtrl = TextEditingController(text: a?.name ?? '');
    _valueCtrl = TextEditingController(text: a?.value.toString() ?? '');
    _notesCtrl = TextEditingController(text: a?.notes ?? '');
    _type = a?.type ?? 'corriente';
    _category = a?.category ?? 'cuenta_bancaria';
    _currency = a?.currency ?? 'USD';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _valueCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.asset != null;
    return AlertDialog(
      title: Text(isEditing ? 'Editar Activo' : 'Nuevo Activo'),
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
              SegmentedButton<String>(
                segments: _types.map((t) => ButtonSegment(value: t, label: Text(t == 'corriente' ? 'Corriente' : 'No corriente'))).toList(),
                selected: {_type},
                onSelectionChanged: (v) => setState(() => _type = v.first),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Categoría'),
                items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c.replaceAll('_', ' ')))).toList(),
                onChanged: (v) => setState(() => _category = v!),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _valueCtrl,
                      decoration: const InputDecoration(labelText: 'Valor'),
                      keyboardType: TextInputType.number,
                      validator: (v) => v == null || double.tryParse(v) == null ? 'Número válido' : null,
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
            final asset = AssetModel(
              id: widget.asset?.id,
              name: _nameCtrl.text.trim(),
              type: _type,
              category: _category,
              value: double.parse(_valueCtrl.text),
              currency: _currency,
              notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
            );
            final repo = ref.read(assetRepositoryProvider);
            if (isEditing) {
              await repo.update(asset);
            } else {
              await repo.insert(asset);
            }
            ref.invalidate(assetListProvider);
            if (context.mounted) Navigator.pop(context);
          },
          child: Text(isEditing ? 'Actualizar' : 'Guardar'),
        ),
      ],
    );
  }
}
