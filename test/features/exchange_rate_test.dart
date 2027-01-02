import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:spendwise/features/exchange_rate/data/exchange_rate_service.dart';
import 'package:spendwise/features/exchange_rate/domain/exchange_rate_model.dart';

class _MockDio extends Mock implements Dio {}

void main() {
  final sampleJson = <String, dynamic>{
    'result': 'success',
    'base_code': 'USD',
    'time_last_update_unix': 1767000000,
    'rates': {'USD': 1, 'VND': 25000.0, 'EUR': 0.8, 'JPY': 150.0},
  };

  group('ExchangeRateModel', () {
    test('parse JSON và quy đổi chính xác (trực tiếp & chéo)', () {
      final model = ExchangeRateModel.fromJson(sampleJson);

      expect(model.baseCode, 'USD');
      expect(model.rates['VND'], 25000.0);

      // Cùng loại tiền
      expect(model.convert(amount: 100, fromCode: 'USD', toCode: 'USD'), 100);
      // USD -> VND
      expect(model.convert(amount: 2, fromCode: 'USD', toCode: 'VND'), 50000.0);
      // EUR -> VND (qua USD: 8 EUR / 0.8 = 10 USD -> 250,000 VND)
      expect(
        model.convert(amount: 8, fromCode: 'EUR', toCode: 'VND'),
        closeTo(250000.0, 0.001),
      );
    });

    test('ném ArgumentError khi mã tiền tệ không tồn tại', () {
      final model = ExchangeRateModel.fromJson(sampleJson);
      expect(
        () => model.convert(amount: 10, fromCode: 'USD', toCode: 'ABC'),
        throwsArgumentError,
      );
    });
  });

  group('ExchangeRateService', () {
    test('trả về ExchangeRateModel khi API trả về result = success', () async {
      final mockDio = _MockDio();
      when(() => mockDio.get('/latest/USD')).thenAnswer(
        (_) async =>
            Response
            (
              data: sampleJson,
              statusCode: 200,
              requestOptions: RequestOptions(path: '/latest/USD'),
            ),
      );

      final service = ExchangeRateService(dio: mockDio);
      final result = await service.fetchLatestRates(baseCode: 'USD');

      expect(result.baseCode, 'USD');
      expect(result.rates['VND'], 25000.0);
    });

    test('ném thông báo thân thiện khi mất kết nối mạng', () async {
      final mockDio = _MockDio();
      when(() => mockDio.get('/latest/USD')).thenThrow(
        DioException(
          type: DioExceptionType.connectionError,
          requestOptions: RequestOptions(path: '/latest/USD'),
        ),
      );

      final service = ExchangeRateService(dio: mockDio);
      await expectLater(
        () => service.fetchLatestRates(baseCode: 'USD'),
        throwsA(
          predicate((e) => e.toString().contains('Không có kết nối mạng')),
        ),
      );
    });
  });
}
