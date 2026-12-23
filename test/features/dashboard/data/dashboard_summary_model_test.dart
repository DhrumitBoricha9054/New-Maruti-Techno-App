import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/dashboard/data/models/dashboard_summary_model.dart';

void main() {
  test('parses /api/dashboard response cleanly', () {
    final json = {
      'kpis': {
        'totalItems': 12,
        'totalCustomers': 5,
        'totalInwards': 24,
        'pendingInwards': 6,
        'partialInwards': 8,
        'completedInwards': 10,
        'totalOutwards': 18,
      },
      'stockBalance': [
        {
          'itemId': 1,
          'itemName': 'LED Housing',
          'remainingPcs': 50,
          'remainingKg': 12.35,
        },
      ],
      'recentInwards': [
        {
          'id': 10,
          'inwardNo': 'IN-2026-010',
          'entryDate': '2026-12-21',
          'customerName': 'Apex Lighting',
          'status': 'partial',
        },
      ],
    };

    final entity = DashboardSummaryModel.fromJson(json).toEntity();
    expect(entity.kpis.totalItems, 12);
    expect(entity.kpis.totalOutwards, 18);
    expect(entity.totalRemainingPcs, 50);
    expect(entity.totalRemainingKg, 12.35);
    expect(entity.recentInwards.first.inwardNo, 'IN-2026-010');
  });
}
