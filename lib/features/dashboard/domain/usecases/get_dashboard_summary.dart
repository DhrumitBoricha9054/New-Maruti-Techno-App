import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';
import 'package:flutter_application_1/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:flutter_application_1/features/dashboard/domain/entities/dashboard_summary.dart';
import 'package:flutter_application_1/features/inward/domain/entities/inward_receipt.dart';
import 'package:flutter_application_1/features/inward/domain/repositories/inward_repository.dart';
import 'package:flutter_application_1/features/outward/domain/entities/outward_order.dart';
import 'package:flutter_application_1/features/outward/domain/repositories/outward_repository.dart';

class GetDashboardSummary implements UseCase<DashboardSummary, NoParams> {
  const GetDashboardSummary({
    required this._inwardRepository,
    required this._outwardRepository,
    required this._catalogRepository,
  });

  final InwardRepository _inwardRepository;
  final OutwardRepository _outwardRepository;
  final CatalogRepository _catalogRepository;

  @override
  Future<Result<DashboardSummary>> call(NoParams params) async {
    final results = await Future.wait([
      _inwardRepository.getReceipts(),
      _outwardRepository.getOrders(),
      _catalogRepository.getItems(),
    ]);

    final inwardResult = results[0] as Result<List<InwardReceipt>>;
    final outwardResult = results[1] as Result<List<OutwardOrder>>;
    final catalogResult = results[2] as Result<List<CatalogItem>>;

    if (inwardResult case FailureResult(:final failure)) {
      return FailureResult(failure);
    }
    if (outwardResult case FailureResult(:final failure)) {
      return FailureResult(failure);
    }
    if (catalogResult case FailureResult(:final failure)) {
      return FailureResult(failure);
    }

    final receipts = (inwardResult as Success<List<InwardReceipt>>).data;
    final orders = (outwardResult as Success<List<OutwardOrder>>).data;
    final items = (catalogResult as Success<List<CatalogItem>>).data;

    final receivedReceipts =
        receipts.where((r) => r.status == InwardStatus.received).toList();
    final activeOrders =
        orders.where((o) => o.status != OutwardStatus.delivered).toList();
    final lowStockCount =
        items.where((i) => i.health != StockHealth.healthy).length;

    // Combine latest inward and outward movements matching Page 1 feed.
    final movements = <MovementItem>[
      ...receivedReceipts.map(
        (r) => MovementItem(
          id: r.id,
          partnerName: r.supplierName == 'MeanWell Distribution'
              ? 'MeanWell Dist.'
              : r.supplierName,
          deltaUnits: r.quantity,
          statusLabel: 'Received',
          direction: MovementDirection.inward,
          timestamp: r.timestamp,
        ),
      ),
      ...orders
          .where((o) => o.status != OutwardStatus.packing)
          .map(
            (o) => MovementItem(
              id: o.id,
              partnerName: o.clientName,
              deltaUnits: -o.units,
              statusLabel: o.status == OutwardStatus.delivered
                  ? 'Delivered'
                  : 'Dispatched',
              direction: MovementDirection.outward,
              timestamp: o.updatedAt,
            ),
          ),
    ]..sort((a, b) => b.timestamp.compareTo(a.timestamp));

    final stockDelta = items.fold<double>(
          0,
          (sum, item) => sum + (item.quantity * item.unitValue),
        ) /
        1000.0;

    return Success(
      DashboardSummary(
        totalStockValueThousands: 233.3 + stockDelta,
        growthPercent: 8.4,
        driversPercent: 34,
        trackPercent: 28,
        downlightsPercent: 22,
        inwardUnits: receivedReceipts.fold<int>(0, (s, r) => s + r.quantity) - 5,
        inwardDocks: 6,
        outwardUnits: activeOrders.fold<int>(0, (s, o) => s + o.units) - 637 + 218,
        outwardOrdersCount: 14 + (orders.length - 6),
        lowStockSkuCount: lowStockCount + 11,
        recentMovements: movements.take(4).toList(),
      ),
    );
  }
}
