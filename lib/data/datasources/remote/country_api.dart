import 'dart:convert';
import 'package:http/http.dart' as http;

class CountryInfo {
  final String name;
  final String capital;
  final String region;
  final String flagUrl;
  final String currencyCode;
  final String currencyName;
  final List<String> languages;
  final List<String> timezones;
  final double population;

  CountryInfo({
    required this.name,
    required this.capital,
    required this.region,
    required this.flagUrl,
    required this.currencyCode,
    required this.currencyName,
    required this.languages,
    required this.timezones,
    required this.population,
  });

  factory CountryInfo.fromJson(Map<String, dynamic> json) {
    final nameData = json['name'] as Map<String, dynamic>? ?? {};
    final currencies = json['currencies'] as Map<String, dynamic>? ?? {};
    final firstCurrency = currencies.entries.isNotEmpty ? currencies.entries.first : null;
    final langs = json['languages'] as Map<String, dynamic>? ?? {};

    return CountryInfo(
      name: nameData['common'] as String? ?? 'Unknown',
      capital: (json['capital'] as List?)?.firstOrNull as String? ?? '',
      region: json['region'] as String? ?? '',
      flagUrl: (json['flags'] as Map<String, dynamic>?)?['png'] as String? ?? '',
      currencyCode: firstCurrency?.key ?? '',
      currencyName: (firstCurrency?.value as Map<String, dynamic>?)?['name'] as String? ?? '',
      languages: langs.values.cast<String>().toList(),
      timezones: (json['timezones'] as List?)?.cast<String>() ?? [],
      population: (json['population'] as num?)?.toDouble() ?? 0,
    );
  }
}

class CountryApi {
  static const _baseUrl = 'https://restcountries.com/v3.1/name';

  Future<CountryInfo> fetchCountry(String name) async {
    final uri = Uri.parse('$_baseUrl/$name');
    final response = await http.get(uri).timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception('Country API error: ${response.statusCode}');
    }

    final list = jsonDecode(response.body) as List;
    if (list.isEmpty) throw Exception('Country not found');

    return CountryInfo.fromJson(list.first as Map<String, dynamic>);
  }
}
