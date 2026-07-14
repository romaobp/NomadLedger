import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

/// Servicio de geolocalización para detectar ubicación actual del usuario
/// y establecer automáticamente la moneda local por defecto.
class GeolocationService {
  /// Obtiene el código de país actual basado en GPS (ISO 3166-1 alpha-2).
  /// Retorna `null` si no se puede determinar la ubicación.
  Future<String?> getCurrentCountryCode() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return null;
      }
      if (permission == LocationPermission.deniedForever) return null;

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 10),
        ),
      );

      // Reverse geocoding via Nominatim (OpenStreetMap)
      final response = await http.get(
        Uri.parse(
          'https://nominatim.openstreetmap.org/reverse'
          '?lat=${position.latitude}&lon=${position.longitude}&format=json',
        ),
        headers: {'User-Agent': 'NomadLedger/1.0'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final address = data['address'] as Map<String, dynamic>?;
        if (address != null) {
          final countryCode = address['country_code'] as String?;
          return countryCode?.toUpperCase();
        }
      }
    } catch (_) {
      // Fallback silencioso: si no hay GPS o red, no forzar
    }
    return null;
  }

  /// Mapea código de país ISO a moneda local.
  static String? countryToCurrency(String countryCode) {
    const mapping = <String, String>{
      'US': 'USD', 'CA': 'CAD', 'MX': 'MXN',
      'AR': 'ARS', 'BO': 'BOB', 'BR': 'BRL', 'CL': 'CLP',
      'CO': 'COP', 'CR': 'CRC', 'CU': 'CUP', 'DO': 'DOP',
      'EC': 'USD', 'SV': 'USD', 'GT': 'GTQ', 'HN': 'HNL',
      'NI': 'NIO', 'PA': 'PAB', 'PY': 'PYG', 'PE': 'PEN',
      'UY': 'UYU', 'VE': 'VES',
      'ES': 'EUR', 'FR': 'EUR', 'DE': 'EUR', 'IT': 'EUR',
      'PT': 'EUR', 'NL': 'EUR', 'BE': 'EUR', 'AT': 'EUR',
      'GB': 'GBP', 'CH': 'CHF',
      'JP': 'JPY', 'CN': 'CNY', 'KR': 'KRW', 'IN': 'INR',
      'AU': 'AUD', 'NZ': 'NZD',
      'TH': 'THB', 'VN': 'VND', 'ID': 'IDR', 'MY': 'MYR',
      'PH': 'PHP', 'SG': 'SGD', 'AE': 'AED', 'TR': 'TRY',
      'RU': 'RUB', 'ZA': 'ZAR', 'EG': 'EGP',
    };
    return mapping[countryCode];
  }

  /// Mapea código de país ISO a locale de idioma.
  static String? countryToLocale(String countryCode) {
    const mapping = <String, String>{
      'ES': 'es', 'AR': 'es', 'BO': 'es', 'CL': 'es', 'CO': 'es',
      'CR': 'es', 'CU': 'es', 'DO': 'es', 'EC': 'es', 'SV': 'es',
      'GT': 'es', 'HN': 'es', 'MX': 'es', 'NI': 'es', 'PA': 'es',
      'PY': 'es', 'PE': 'es', 'UY': 'es', 'VE': 'es',
      'US': 'en', 'GB': 'en', 'CA': 'en', 'AU': 'en', 'NZ': 'en',
      'BR': 'pt', 'PT': 'pt',
      'FR': 'fr', 'BE': 'fr', 'CH': 'fr',
      'DE': 'de', 'AT': 'de',
      'IT': 'it',
      'JP': 'ja', 'CN': 'zh', 'KR': 'ko',
      'RU': 'ru',
    };
    return mapping[countryCode];
  }
}