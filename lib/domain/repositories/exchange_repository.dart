import 'package:nomadledger/data/models/exchange_rate_model.dart';

abstract class ExchangeRepository {
  Future<ExchangeRateModel> getRates(String baseCurrency);
}
