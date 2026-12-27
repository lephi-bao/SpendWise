class AppDateUtils {
  AppDateUtils._();

  /// Trả về chuỗi tháng chuẩn "YYYY-MM" để lưu SQLite & khóa SharedPreferences.
  /// Ví dụ: "2026-12".
  static String toMonthKey(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    return '${date.year}-$month';
  }

  /// Trả về chuỗi tháng dạng "MM-YYYY" để hiển thị trực tiếp từ DateTime lên UI.
  /// Ví dụ: "12-2026".
  static String toDisplayMonth(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    return '$month-${date.year}';
  }

  /// Chuyển chuỗi "YYYY-MM" đọc từ SQLite sang "MM-YYYY" để hiển thị lên UI.
  /// Ví dụ: "2026-12" -> "12-2026".
  static String formatMonthKey(String monthKey) {
    final parts = monthKey.split('-');
    if (parts.length != 2) return monthKey;
    return '${parts[1]}-${parts[0]}';
  }

  /// Trả về timestamp epoch milliseconds hiện tại.
  static int nowMs() => DateTime.now().millisecondsSinceEpoch;
}
