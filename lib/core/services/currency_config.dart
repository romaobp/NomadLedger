class CurrencyConfig {
  const CurrencyConfig._();

  static const Map<String, String> symbols = {
    'USD': r'$', 'EUR': r'€', 'GBP': r'£', 'JPY': r'¥',
    'ARS': r'$', 'BRL': r'R$', 'COP': r'$', 'CLP': r'$',
    'MXN': r'$', 'PEN': r'S/', 'UYU': r'$', 'BOB': r'Bs',
    'PYG': r'₲', 'VES': r'Bs', 'CNY': r'¥', 'KRW': r'₩',
    'INR': r'₹', 'CHF': r'CHF', 'CAD': r'CA$', 'AUD': r'A$',
  };

  static const List<String> popular = [
    'USD', 'EUR', 'ARS', 'BRL', 'COP', 'CLP', 'MXN', 'PEN',
    'GBP', 'JPY', 'UYU', 'BOB', 'PYG', 'VES', 'CNY', 'KRW',
    'INR', 'CHF', 'CAD', 'AUD',
  ];

  static String symbolOf(String code) => symbols[code] ?? r'$';
}
