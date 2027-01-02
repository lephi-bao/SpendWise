class ExchangeRateModel {
  const ExchangeRateModel({
    required this.baseCode,
    required this.rates,
    required this.lastUpdatedUnix,
  });

  final String baseCode;
  final Map<String, double> rates;
  final int lastUpdatedUnix;

  factory ExchangeRateModel.fromJson(Map<String, dynamic> json) {
    final rawRates = json['rates'] as Map<String, dynamic>? ?? {};
    final parsedRates = <String, double>{
      for (final entry in rawRates.entries)
        entry.key: (entry.value as num).toDouble(),
    };

    return ExchangeRateModel(
      baseCode: (json['base_code'] as String?) ?? 'USD',
      rates: parsedRates,
      lastUpdatedUnix: (json['time_last_update_unix'] as num?)?.toInt() ?? 0,
    );
  }

  DateTime get lastUpdatedDate =>
      DateTime.fromMillisecondsSinceEpoch(lastUpdatedUnix * 1000);

  /// Quy đổi số tiền từ [fromCode] sang [toCode] dựa trên bảng tỷ giá hiện có.
  double convert({
    required double amount,
    required String fromCode,
    required String toCode,
  }) {
    if (fromCode == toCode) return amount;
    final fromRate = rates[fromCode];
    final toRate = rates[toCode];
    if (fromRate == null || toRate == null || fromRate <= 0) {
      throw ArgumentError('Không tìm thấy tỷ giá cho $fromCode hoặc $toCode.');
    }
    final inBase = amount / fromRate;
    return inBase * toRate;
  }
}
