import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomadledger/data/models/exchange_rate_model.dart';
import 'package:nomadledger/data/repositories/exchange_repository_impl.dart';
import 'package:nomadledger/domain/repositories/exchange_repository.dart';

final exchangeRepositoryProvider = Provider<ExchangeRepository>((ref) {
  return ExchangeRepositoryImpl();
});

final exchangeRatesProvider = FutureProvider.autoDispose.family<ExchangeRateModel, String>(
  (ref, base) async {
    final repo = ref.watch(exchangeRepositoryProvider);
    return repo.getRates(base);
  },
);
