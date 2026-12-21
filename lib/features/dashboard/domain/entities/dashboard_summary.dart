import 'package:equatable/equatable.dart';

enum MovementDirection { inward, outward }

class MovementItem extends Equatable {
  const MovementItem({
    required this.id,
    required this.partnerName,
    required this.deltaUnits,
    required this.statusLabel,
    required this.direction,
    required this.timestamp,
  });

  final String id;
  final String partnerName;
  final int deltaUnits;
  final String statusLabel;
  final MovementDirection direction;
  final DateTime timestamp;

  @override
  List<Object?> get props => [id, partnerName, deltaUnits, statusLabel, direction, timestamp];
}

class DashboardSummary extends Equatable {
  const DashboardSummary({
    required this.totalStockValueThousands,
    required this.growthPercent,
    required this.driversPercent,
    required this.trackPercent,
    required this.downlightsPercent,
    required this.inwardUnits,
    required this.inwardDocks,
    required this.outwardUnits,
    required this.outwardOrdersCount,
    required this.lowStockSkuCount,
    required this.recentMovements,
  });

  final double totalStockValueThousands;
  final double growthPercent;
  final int driversPercent;
  final int trackPercent;
  final int downlightsPercent;
  final int inwardUnits;
  final int inwardDocks;
  final int outwardUnits;
  final int outwardOrdersCount;
  final int lowStockSkuCount;
  final List<MovementItem> recentMovements;

  @override
  List<Object?> get props => [
        totalStockValueThousands,
        growthPercent,
        driversPercent,
        trackPercent,
        downlightsPercent,
        inwardUnits,
        inwardDocks,
        outwardUnits,
        outwardOrdersCount,
        lowStockSkuCount,
        recentMovements,
      ];
}
