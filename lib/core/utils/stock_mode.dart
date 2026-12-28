/// Unit mode enforced by Inward and Outward endpoints.
enum StockMode { pcs, kg, both }

extension StockModeX on StockMode {
  String get apiValue => name;

  String get label => switch (this) {
        StockMode.pcs => 'PCS',
        StockMode.kg => 'KG',
        StockMode.both => 'BOTH',
      };

  static StockMode fromApi(String? value) {
    return switch ((value ?? '').trim().toLowerCase()) {
      'kg' => StockMode.kg,
      'both' => StockMode.both,
      _ => StockMode.pcs,
    };
  }

  String formatQty(double qty) {
    if (this == StockMode.kg) {
      return qty.toStringAsFixed(3);
    }
    return formatDecimal(qty);
  }

  /// Formats PCS (which now supports decimals like `33.25` as well as whole numbers).
  static String formatDecimal(double value) {
    if ((value - value.roundToDouble()).abs() < 0.0005) {
      return value.round().toString();
    }
    final fixed = value.toStringAsFixed(3);
    return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
  }

  /// Auto-calculates PCS quantity from a net weight entered in **kg** and an
  /// item's unit weight stored in **gm** (`round3((netWeightKg * 1000) / itemWeightGm)`).
  static double? autoCalcPcsFromNetWeightKg({
    required double netWeightKg,
    required double itemWeightGm,
  }) {
    if (netWeightKg <= 0 || itemWeightGm <= 0) return null;
    final raw = (netWeightKg * 1000) / itemWeightGm;
    return double.parse(raw.toStringAsFixed(3));
  }
}
