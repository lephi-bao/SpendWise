import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/exchange_rate_service.dart';
import '../domain/exchange_rate_model.dart';

final exchangeRateServiceProvider = Provider<ExchangeRateService>((ref) {
  return ExchangeRateService();
});

final exchangeRatesProvider = FutureProvider<ExchangeRateModel>((ref) async {
  final service = ref.watch(exchangeRateServiceProvider);
  return service.fetchLatestRates(baseCode: 'USD');
});
