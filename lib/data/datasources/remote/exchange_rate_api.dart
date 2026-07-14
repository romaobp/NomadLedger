import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:nomadledger/data/models/exchange_rate_model.dart';

class ExchangeRateApi {
  static const _baseUrl = 'https://open.er-api.com/v6/latest';

  Future<ExchangeRateModel> fetchRates(String baseCurrency) async {
    final uri = Uri.parse('$_baseUrl/$baseCurrency');
    final response = await http.get(uri).timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception('Error HTTP ${response.statusCode}');
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    if (json['result'] != 'success') {
      throw Exception('API error: ${json['error-type']}');
    }

    return ExchangeRateModel.fromJson(json);
  }
}
