import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomadledger/core/services/country_intelligence_service.dart';
import 'package:nomadledger/presentation/providers/advisor_provider.dart';

final countryIntelligenceServiceProvider = Provider<CountryIntelligenceService>((ref) {
  return CountryIntelligenceService(ref.read(geminiServiceProvider));
});

// ---------- param types ----------

class CityCountryParam {
  final String city;
  final String country;
  const CityCountryParam(this.city, this.country);

  @override
  bool operator ==(Object other) =>
      other is CityCountryParam && other.city == city && other.country == country;

  @override
  int get hashCode => Object.hash(city, country);
}

class ExchangeParam {
  final String city;
  final String country;
  final String from;
  final String to;
  const ExchangeParam(this.city, this.country, this.from, this.to);

  @override
  bool operator ==(Object other) =>
      other is ExchangeParam &&
      other.city == city &&
      other.country == country &&
      other.from == from &&
      other.to == to;

  @override
  int get hashCode => Object.hash(city, country, from, to);
}

// ---------- providers ----------

final cashAdviceProvider =
    FutureProvider.autoDispose.family<String, CityCountryParam>((ref, param) async {
  final svc = ref.read(countryIntelligenceServiceProvider);
  final apiKey = await ref.read(geminiServiceProvider).getApiKey() ?? '';
  if (apiKey.isEmpty) throw Exception('API_KEY_MISSING');
  return svc.getCashAdvice(city: param.city, country: param.country, apiKey: apiKey);
});

final bestExchangeProvider =
    FutureProvider.autoDispose.family<String, ExchangeParam>((ref, param) async {
  final svc = ref.read(countryIntelligenceServiceProvider);
  final apiKey = await ref.read(geminiServiceProvider).getApiKey() ?? '';
  if (apiKey.isEmpty) throw Exception('API_KEY_MISSING');
  return svc.getBestExchangeOptions(
    city: param.city,
    country: param.country,
    fromCurrency: param.from,
    toCurrency: param.to,
    apiKey: apiKey,
  );
});

final costOfLivingProvider =
    FutureProvider.autoDispose.family<String, String>((ref, place) async {
  final svc = ref.read(countryIntelligenceServiceProvider);
  final apiKey = await ref.read(geminiServiceProvider).getApiKey() ?? '';
  if (apiKey.isEmpty) throw Exception('API_KEY_MISSING');
  return svc.getCostOfLiving(countryOrCity: place, apiKey: apiKey);
});

final countryFinancialProfileProvider =
    FutureProvider.autoDispose.family<String, String>((ref, place) async {
  final svc = ref.read(countryIntelligenceServiceProvider);
  final apiKey = await ref.read(geminiServiceProvider).getApiKey() ?? '';
  if (apiKey.isEmpty) throw Exception('API_KEY_MISSING');
  return svc.getCountryFinancialProfile(countryOrCity: place, apiKey: apiKey);
});

final localDiscountsProvider =
    FutureProvider.autoDispose.family<String, CityCountryParam>((ref, param) async {
  final svc = ref.read(countryIntelligenceServiceProvider);
  final apiKey = await ref.read(geminiServiceProvider).getApiKey() ?? '';
  if (apiKey.isEmpty) throw Exception('API_KEY_MISSING');
  return svc.getLocalDiscounts(city: param.city, country: param.country, apiKey: apiKey);
});

final basicVocabularyProvider =
    FutureProvider.autoDispose.family<String, String>((ref, country) async {
  final svc = ref.read(countryIntelligenceServiceProvider);
  final apiKey = await ref.read(geminiServiceProvider).getApiKey() ?? '';
  if (apiKey.isEmpty) throw Exception('API_KEY_MISSING');
  return svc.getBasicVocabulary(country: country, apiKey: apiKey);
});

final taxesForTravelersProvider =
    FutureProvider.autoDispose.family<String, String>((ref, country) async {
  final svc = ref.read(countryIntelligenceServiceProvider);
  final apiKey = await ref.read(geminiServiceProvider).getApiKey() ?? '';
  if (apiKey.isEmpty) throw Exception('API_KEY_MISSING');
  return svc.getTaxesForTravelers(country: country, apiKey: apiKey);
});

final costOfLivingWorldRankingProvider =
    FutureProvider.autoDispose<String>((ref) async {
  final svc = ref.read(countryIntelligenceServiceProvider);
  final apiKey = await ref.read(geminiServiceProvider).getApiKey() ?? '';
  if (apiKey.isEmpty) throw Exception('API_KEY_MISSING');
  return svc.getCostOfLivingWorldRanking(apiKey: apiKey);
});
