/// Unit mode enforced by Inward and Outward endpoints.
enum StockMode { pcs, kg }

extension StockModeX on StockMode {
  String get apiValue => name;

  String get label => this == StockMode.pcs ? 'PCS' : 'KG';

  String formatQty(double qty) {
    if (this == StockMode.pcs) {
      return qty.round().toString();
    }
    return qty.toStringAsFixed(3);
  }
}
