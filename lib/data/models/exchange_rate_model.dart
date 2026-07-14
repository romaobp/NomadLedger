class ExchangeRateModel {
  final String base;
  final Map<String, double> rates;
  final DateTime lastUpdated;

  ExchangeRateModel({
    required this.base,
    required this.rates,
    required this.lastUpdated,
  });

  factory ExchangeRateModel.fromJson(Map<String, dynamic> json) {
    final rawRates = json['rates'] as Map<String, dynamic>;
    return ExchangeRateModel(
      base: json['base_code'] as String? ?? 'USD',
      rates: rawRates.map((k, v) => MapEntry(k, (v as num).toDouble())),
      lastUpdated: DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'base': base,
        'rates': rates.map((k, v) => MapEntry(k, v.toString())),
        'lastUpdated': lastUpdated.toIso8601String(),
      };

  double convert(double amount, String from, String to) {
    final rateFrom = rates[from] ?? 1.0;
    final rateTo = rates[to] ?? 1.0;
    return amount * (rateTo / rateFrom);
  }
}
