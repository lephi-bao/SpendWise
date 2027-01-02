import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme_provider.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../core/utils/format_utils.dart';
import '../../budgets/presentation/budget_providers.dart';
import 'statistics_providers.dart';
import '../../transactions/presentation/transaction_providers.dart';

// Hiển thị bộ chọn tháng MM-YYYY, 3 thẻ tóm tắt (Thu / Chi / Chênh lệch), nút chuyển xem Chi tiêu / Thu nhập, biểu đồ Donut và danh sách chi tiết từng danh mục
class StatisticsPage extends ConsumerStatefulWidget {
  const StatisticsPage({super.key});

  @override
  ConsumerState<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends ConsumerState<StatisticsPage> {
  String _selectedType = 'expense';

  @override
  Widget build(BuildContext context) {
    final selectedMonth = ref.watch(selectedMonthProvider);
    final statsAsync = ref.watch(monthlyStatsProvider);
    final barChartAsync = ref.watch(monthlyBarChartProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Thống kê'),
        actions: [
          IconButton(
            tooltip: isDark
                ? 'Chuyển sang giao diện sáng'
                : 'Chuyển sang giao diện tối',
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
            onPressed: () =>
                ref.read(themeModeProvider.notifier).toggle(isDark),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: () =>
                      ref.read(selectedMonthProvider.notifier).previousMonth(),
                  icon: const Icon(Icons.chevron_left),
                ),
                Text(
                  'Tháng ${AppDateUtils.toDisplayMonth(selectedMonth)}',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                IconButton(
                  onPressed: () =>
                      ref.read(selectedMonthProvider.notifier).nextMonth(),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
          Expanded(
            child: statsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Lỗi tải thống kê: $e'),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => ref.invalidate(monthlyStatsProvider),
                      child: const Text('Thử lại'),
                    ),
                  ],
                ),
              ),
              data: (stats) {
                final isExpense = _selectedType == 'expense';
                final breakdown = isExpense
                    ? stats.expenseByCategory
                    : stats.incomeByCategory;
                final total = isExpense
                    ? stats.totalExpense
                    : stats.totalIncome;

                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _MetricCard(
                            label: 'Thu nhập',
                            amount: stats.totalIncome,
                            color: Colors.green,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _MetricCard(
                            label: 'Chi tiêu',
                            amount: stats.totalExpense,
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _MetricCard(
                            label: 'Chênh lệch',
                            amount: stats.netBalance,
                            color: stats.netBalance >= 0
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                          value: 'expense',
                          label: Text('Chi tiêu'),
                          icon: Icon(Icons.arrow_downward),
                        ),
                        ButtonSegment(
                          value: 'income',
                          label: Text('Thu nhập'),
                          icon: Icon(Icons.arrow_upward),
                        ),
                      ],
                      selected: {_selectedType},
                      onSelectionChanged: (sel) =>
                          setState(() => _selectedType = sel.first),
                    ),
                    const SizedBox(height: 20),
                    if (breakdown.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: Column(
                            children: [
                              Icon(
                                Icons.pie_chart_outline,
                                size: 52,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                isExpense
                                    ? 'Chưa có khoản chi trong tháng này'
                                    : 'Chưa có khoản thu trong tháng này',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ],
                          ),
                        ),
                      )
                    else ...[
                      Center(
                        child: SizedBox(
                          width: 210,
                          height: 210,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              CustomPaint(
                                size: const Size(210, 210),
                                painter: _DonutChartPainter(stats: breakdown),
                              ),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    isExpense ? 'Tổng chi' : 'Tổng thu',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    FormatUtils.formatCurrency(total),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      ...breakdown.map((stat) {
                        final color = FormatUtils.parseColor(stat.colorHex);
                        final percent = (stat.ratio * 100).toStringAsFixed(1);
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 18,
                                      backgroundColor: color.withValues(
                                        alpha: 0.15,
                                      ),
                                      child: Icon(
                                        FormatUtils.parseIcon(stat.icon),
                                        size: 18,
                                        color: color,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        stat.isCategoryDeleted
                                            ? '${stat.name} (đã xóa)'
                                            : stat.name,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          FormatUtils.formatCurrency(
                                            stat.amount,
                                          ),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          '$percent%',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    value: stat.ratio.clamp(0.0, 1.0),
                                    minHeight: 6,
                                    color: color,
                                    backgroundColor: color.withValues(
                                      alpha: 0.15,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                    const SizedBox(height: 20),
                    barChartAsync.when(
                      loading: () => const Card(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(child: CircularProgressIndicator()),
                        ),
                      ),
                      error: (e, _) => Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Lỗi tải biểu đồ 6 tháng: $e',
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                              FilledButton(
                                onPressed: () =>
                                    ref.invalidate(transactionsListProvider),
                                child: const Text('Thử lại'),
                              ),
                            ],
                          ),
                        ),
                      ),
                      data: (points) => _MonthlyBarChartCard(points: points),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.amount,
    required this.color,
  });

  final String label;
  final double amount;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                FormatUtils.formatCurrency(amount),
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DonutChartPainter extends CustomPainter {
  _DonutChartPainter({required this.stats});

  final List<CategoryStat> stats;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const strokeWidth = 28.0;
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    double startAngle = -math.pi / 2;
    for (final stat in stats) {
      final sweep = stat.ratio * 2 * math.pi;
      final paint = Paint()
        ..color = FormatUtils.parseColor(stat.colorHex)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;

      canvas.drawArc(rect, startAngle, sweep, false, paint);
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) =>
      oldDelegate.stats != stats;
}

class _MonthlyBarChartCard extends StatelessWidget {
  const _MonthlyBarChartCard({required this.points});

  final List<MonthlyBarPoint> points;

  @override
  Widget build(BuildContext context) {
    final maxValue = points.fold<double>(
      0,
      (max, p) => math.max(max, math.max(p.income, p.expense)),
    );
    final hasData = maxValue > 0;
    final incomeColor = Colors.green;
    final expenseColor = Theme.of(context).colorScheme.error;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Thu chi 6 tháng gần đây',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _LegendDot(color: incomeColor, label: 'Thu nhập'),
                const SizedBox(width: 16),
                _LegendDot(color: expenseColor, label: 'Chi tiêu'),
                const Spacer(),
                if (hasData)
                  Text(
                    'Đỉnh: ${FormatUtils.formatCurrency(maxValue)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (!hasData)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'Chưa có dữ liệu thu chi trong 6 tháng qua',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              )
            else ...[
              SizedBox(
                height: 180,
                width: double.infinity,
                child: CustomPaint(
                  painter: _BarChartPainter(
                    points: points,
                    maxValue: maxValue,
                    incomeColor: incomeColor,
                    expenseColor: expenseColor,
                    gridColor: Theme.of(context).colorScheme.outlineVariant
                        .withValues(alpha: 0.6),
                    highlightColor: Theme.of(context).colorScheme.primary
                        .withValues(alpha: 0.08),
                    labelStyle:
                        Theme.of(context).textTheme.bodySmall ??
                        const TextStyle(fontSize: 12),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _BarChartPainter extends CustomPainter {
  _BarChartPainter({
    required this.points,
    required this.maxValue,
    required this.incomeColor,
    required this.expenseColor,
    required this.gridColor,
    required this.highlightColor,
    required this.labelStyle,
  });

  final List<MonthlyBarPoint> points;
  final double maxValue;
  final Color incomeColor;
  final Color expenseColor;
  final Color gridColor;
  final Color highlightColor;
  final TextStyle labelStyle;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty || maxValue <= 0) return;

    const bottomPadding = 26.0;
    const topPadding = 8.0;
    final chartHeight = size.height - bottomPadding - topPadding;
    final baselineY = topPadding + chartHeight;
    final groupWidth = size.width / points.length;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    // Vẽ đường lưới ngang (0%, 50%, 100%)
    for (final factor in const [0.0, 0.5, 1.0]) {
      final y = baselineY - chartHeight * factor;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final barWidth = math.min(14.0, (groupWidth - 16) / 2).clamp(6.0, 14.0);
    const barGap = 4.0;

    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final groupLeft = i * groupWidth;
      final groupCenterX = groupLeft + groupWidth / 2;

      if (p.isSelected) {
        final highlightRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(groupLeft + 4, 0, groupWidth - 8, size.height),
          const Radius.circular(8),
        );
        canvas.drawRRect(highlightRect, Paint()..color = highlightColor);
      }

      // Cột Thu nhập
      final incomeHeight = (p.income / maxValue) * chartHeight;
      if (incomeHeight > 0) {
        final rect = RRect.fromRectAndCorners(
          Rect.fromLTWH(
            groupCenterX - barGap / 2 - barWidth,
            baselineY - incomeHeight,
            barWidth,
            incomeHeight,
          ),
          topLeft: const Radius.circular(4),
          topRight: const Radius.circular(4),
        );
        canvas.drawRRect(rect, Paint()..color = incomeColor);
      }

      // Cột Chi tiêu
      final expenseHeight = (p.expense / maxValue) * chartHeight;
      if (expenseHeight > 0) {
        final rect = RRect.fromRectAndCorners(
          Rect.fromLTWH(
            groupCenterX + barGap / 2,
            baselineY - expenseHeight,
            barWidth,
            expenseHeight,
          ),
          topLeft: const Radius.circular(4),
          topRight: const Radius.circular(4),
        );
        canvas.drawRRect(rect, Paint()..color = expenseColor);
      }

      // Nhãn tháng
      final tp = TextPainter(
        text: TextSpan(
          text: p.label,
          style: p.isSelected
              ? labelStyle.copyWith(fontWeight: FontWeight.bold)
              : labelStyle,
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(groupCenterX - tp.width / 2, baselineY + 6));
    }
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.maxValue != maxValue ||
      oldDelegate.incomeColor != incomeColor ||
      oldDelegate.expenseColor != expenseColor ||
      oldDelegate.gridColor != gridColor ||
      oldDelegate.highlightColor != highlightColor ||
      oldDelegate.labelStyle != labelStyle;
}
