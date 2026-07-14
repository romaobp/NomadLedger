import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomadledger/data/datasources/remote/country_api.dart';

final countryInfoProvider = FutureProvider.autoDispose.family<CountryInfo?, String>(
  (ref, countryName) async {
    if (countryName.trim().isEmpty) return null;
    try {
      final api = CountryApi();
      return await api.fetchCountry(countryName);
    } catch (_) {
      return null;
    }
  },
);
