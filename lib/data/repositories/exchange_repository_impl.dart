import 'dart:convert';

import 'package:nomadledger/data/datasources/remote/exchange_rate_api.dart';
import 'package:nomadledger/data/models/exchange_rate_model.dart';
import 'package:nomadledger/domain/repositories/exchange_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ExchangeRepositoryImpl implements ExchangeRepository {
  final ExchangeRateApi _api = ExchangeRateApi();
  static const _cachePrefix = 'exchange_rates_';
  static const _timePrefix = 'exchange_time_';
  static const _cacheDuration = Duration(hours: 1);

  @override
  Future<ExchangeRateModel> getRates(String baseCurrency) async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString('$_cachePrefix$baseCurrency');
    final cachedTime = prefs.getString('$_timePrefix$baseCurrency');

    if (cached != null && cachedTime != null) {
      final time = DateTime.parse(cachedTime);
      final age = DateTime.now().difference(time);

      if (age < _cacheDuration) {
        final map = jsonDecode(cached) as Map<String, dynamic>;
        final rates = map.map((k, v) => MapEntry(k, double.parse(v as String)));
        return ExchangeRateModel(base: baseCurrency, rates: rates, lastUpdated: time);
      }
    }

    try {
      final fresh = await _api.fetchRates(baseCurrency);
      await prefs.setString(
        '$_cachePrefix$baseCurrency',
        jsonEncode(fresh.rates.map((k, v) => MapEntry(k, v.toString()))),
      );
      await prefs.setString('$_timePrefix$baseCurrency', fresh.lastUpdated.toIso8601String());
      return fresh;
    } catch (_) {
      if (cached != null && cachedTime != null) {
        final map = jsonDecode(cached) as Map<String, dynamic>;
        final rates = map.map((k, v) => MapEntry(k, double.parse(v as String)));
        return ExchangeRateModel(
          base: baseCurrency,
          rates: rates,
          lastUpdated: DateTime.parse(cachedTime),
        );
      }
      rethrow;
    }
  }
}
