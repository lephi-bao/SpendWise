import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'exchange_rate_providers.dart';

class ExchangeRatePage extends ConsumerStatefulWidget {
  const ExchangeRatePage({super.key});

  @override
  ConsumerState<ExchangeRatePage> createState() => _ExchangeRatePageState();
}

class _ExchangeRatePageState extends ConsumerState<ExchangeRatePage> {
  static const List<String> _featuredCodes = [
    'VND',
    'USD',
    'EUR',
    'JPY',
    'GBP',
    'KRW',
    'SGD',
    'THB',
  ];

  final _amountController = TextEditingController(text: '1');
  String _fromCode = 'USD';
  String _toCode = 'VND';

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  String _formatRate(double value, String code) {
    if (code == 'VND' || code == 'JPY' || code == 'KRW') {
      return NumberFormat('#,##0', 'vi_VN').format(value);
    }
    return NumberFormat('#,##0.####', 'en_US').format(value);
  }

  @override
  Widget build(BuildContext context) {
    final ratesAsync = ref.watch(exchangeRatesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tỷ giá ngoại tệ'),
        actions: [
          IconButton(
            tooltip: 'Làm mới tỷ giá',
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(exchangeRatesProvider),
          ),
        ],
      ),
      body: ratesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.wifi_off_outlined,
                  size: 48,
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(height: 12),
                Text(
                  error.toString().replaceFirst('Exception: ', ''),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => ref.invalidate(exchangeRatesProvider),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Thử lại'),
                ),
              ],
            ),
          ),
        ),
        data: (model) {
          if (model.rates.isEmpty) {
            return const Center(child: Text('Không có dữ liệu tỷ giá.'));
          }

          final availableCodes = _featuredCodes
              .where((c) => model.rates.containsKey(c))
              .toList();
          final fromCode = availableCodes.contains(_fromCode)
              ? _fromCode
              : availableCodes.first;
          final toCode = availableCodes.contains(_toCode)
              ? _toCode
              : availableCodes.last;

          final rawAmount =
              double.tryParse(
                _amountController.text.replaceAll(',', '').trim(),
              ) ??
              0;
          final converted = rawAmount > 0
              ? model.convert(
                  amount: rawAmount,
                  fromCode: fromCode,
                  toCode: toCode,
                )
              : 0.0;

          final lastUpdatedText = model.lastUpdatedUnix > 0
              ? DateFormat('dd/MM/yyyy HH:mm')
                    .format(model.lastUpdatedDate.toLocal())
              : 'Không rõ';

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Quy đổi nhanh',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _amountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Số tiền',
                          prefixIcon: Icon(Icons.payments_outlined),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: fromCode,
                              decoration: const InputDecoration(
                                labelText: 'Từ',
                              ),
                              items: availableCodes
                                  .map(
                                    (c) => DropdownMenuItem(
                                      value: c,
                                      child: Text(c),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) setState(() => _fromCode = v);
                              },
                            ),
                          ),
                          IconButton(
                            tooltip: 'Đổi chiều',
                            icon: const Icon(Icons.swap_horiz),
                            onPressed: () => setState(() {
                              final tmp = _fromCode;
                              _fromCode = _toCode;
                              _toCode = tmp;
                            }),
                          ),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: toCode,
                              decoration: const InputDecoration(
                                labelText: 'Sang',
                              ),
                              items: availableCodes
                                  .map(
                                    (c) => DropdownMenuItem(
                                      value: c,
                                      child: Text(c),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) setState(() => _toCode = v);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primaryContainer
                              .withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${_formatRate(converted, toCode)} $toCode',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Tỷ giá quy đổi sang VND (cập nhật: $lastUpdatedText)',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              ...availableCodes.where((c) => c != 'VND').map((code) {
                final vndValue = model.rates.containsKey('VND')
                    ? model.convert(amount: 1, fromCode: code, toCode: 'VND')
                    : model.rates[code]!;
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Text(
                        code.substring(0, 2),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    title: Text('1 $code'),
                    trailing: Text(
                      model.rates.containsKey('VND')
                          ? '${_formatRate(vndValue, 'VND')} ₫'
                          : _formatRate(vndValue, code),
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}
