import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomadledger/core/services/travel_advisor_service.dart';

final travelAdvisorProvider = Provider<TravelAdvisorService>((ref) => TravelAdvisorService());

final travelTipsProvider = FutureProvider.autoDispose.family<String, String>(
  (ref, country) async {
    if (country.trim().isEmpty) return '';
    final service = ref.read(travelAdvisorProvider);
    try {
      return await service.getTravelTips(country);
    } catch (e) {
      if (e.toString().contains('API_KEY_MISSING')) {
        return 'API_KEY_MISSING';
      }
      rethrow;
    }
  },
);
