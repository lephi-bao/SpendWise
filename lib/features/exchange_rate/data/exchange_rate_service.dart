import 'package:dio/dio.dart';

import '../domain/exchange_rate_model.dart';

class ExchangeRateService {
  ExchangeRateService({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: 'https://open.er-api.com/v6',
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 10),
            ),
          );

  final Dio _dio;

  Future<ExchangeRateModel> fetchLatestRates({String baseCode = 'USD'}) async {
    try {
      final response = await _dio.get('/latest/$baseCode');
      final data = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : null;
      if (data == null || data['result'] != 'success') {
        throw Exception('Dữ liệu tỷ giá trả về không hợp lệ.');
      }
      return ExchangeRateModel.fromJson(data);
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        throw Exception('Hết thời gian kết nối. Vui lòng thử lại.');
      }
      if (e.type == DioExceptionType.connectionError) {
        throw Exception('Không có kết nối mạng. Vui lòng kiểm tra Internet.');
      }
      throw Exception('Lỗi tải tỷ giá: ${e.message ?? 'Không xác định'}');
    }
  }
}
