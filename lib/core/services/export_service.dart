import 'dart:io';
import 'package:nomadledger/data/models/asset_model.dart';
import 'package:nomadledger/data/models/liability_model.dart';
import 'package:nomadledger/data/models/transaction_model.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class ExportService {
  String _escapeCsv(String value) {
    if (value.contains(',') || value.contains('"') || value.contains('\n')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }

  Future<String> _exportTransactionsCsv(List<TransactionModel> txs) async {
    final buffer = StringBuffer();
    buffer.writeln('Tipo,Categoría,Monto,Moneda,Descripción,Fecha');
    for (final t in txs) {
      buffer.writeln(
          '${t.type},${t.category},${t.amount},${t.currency},${_escapeCsv(t.description ?? '')},${t.date.toIso8601String().substring(0, 10)}');
    }
    return buffer.toString();
  }

  Future<String> _exportAssetsCsv(List<AssetModel> assets) async {
    final buffer = StringBuffer();
    buffer.writeln('Nombre,Tipo,Categoría,Valor,Moneda,Notas');
    for (final a in assets) {
      buffer.writeln('${a.name},${a.type},${a.category},${a.value},${a.currency},${_escapeCsv(a.notes ?? '')}');
    }
    return buffer.toString();
  }

  Future<String> _exportLiabilitiesCsv(List<LiabilityModel> liabilities) async {
    final buffer = StringBuffer();
    buffer.writeln('Nombre,Tipo,MontoTotal,MontoRestante,Moneda,Interés');
    for (final l in liabilities) {
      buffer.writeln('${l.name},${l.type},${l.totalAmount},${l.remainingAmount},${l.currency},${l.interestRate ?? ''}');
    }
    return buffer.toString();
  }

  Future<void> exportAll({
    required List<TransactionModel> transactions,
    required List<AssetModel> assets,
    required List<LiabilityModel> liabilities,
  }) async {
    final dir = await getTemporaryDirectory();
    final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-').substring(0, 19);

    final txFile = File('${dir.path}/nomadledger_movimientos_$timestamp.csv');
    await txFile.writeAsString(await _exportTransactionsCsv(transactions));

    final assetFile = File('${dir.path}/nomadledger_activos_$timestamp.csv');
    await assetFile.writeAsString(await _exportAssetsCsv(assets));

    final liabilityFile = File('${dir.path}/nomadledger_pasivos_$timestamp.csv');
    await liabilityFile.writeAsString(await _exportLiabilitiesCsv(liabilities));

    await Share.shareXFiles(
      [XFile(txFile.path), XFile(assetFile.path), XFile(liabilityFile.path)],
      subject: 'NomadLedger - Exportación ${timestamp.substring(0, 10)}',
    );
  }
}
