import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/dashboard/data/models/dashboard_summary_model.dart';

void main() {
  test('parses /api/dashboard response with charts and summaries cleanly', () {
    final json = {
      'kpis': {
        'totalItems': 12,
        'totalCustomers': 5,
        'totalSuppliers': 3,
        'totalInwards': 24,
        'pendingInwards': 6,
        'partialInwards': 8,
        'completedInwards': 10,
        'totalOutwards': 18,
      },
      'dailyActivity': [
        {
          'date': '2026-12-26',
          'label': '26 Dec',
          'inwardCount': 4,
          'outwardCount': 3,
        },
      ],
      'piMonthly': [
        {
          'month': '2026-12',
          'label': 'Dec 26',
          'subtotal': 10000,
          'gstAmount': 1800,
          'grandTotal': 11800,
          'count': 2,
        },
      ],
      'employeesToday': {
        'date': '2026-12-26',
        'presentCount': 8,
        'absentCount': 2,
        'totalHours': 64.5,
      },
      'allItems': [
        {
          'id': 1,
          'name': 'LED Housing',
          'itemType': 'customer',
          'inwardCount': 5,
          'outwardCount': 2,
          'piCount': 0,
        },
      ],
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
    expect(entity.kpis.totalSuppliers, 3);
    expect(entity.kpis.totalOutwards, 18);
    expect(entity.dailyActivity.first.inwardCount, 4);
    expect(entity.piMonthly.first.grandTotal, 11800);
    expect(entity.employeesToday.presentCount, 8);
    expect(entity.allItems.first.inwardCount, 5);
    expect(entity.totalRemainingPcs, 50);
    expect(entity.totalRemainingKg, 12.35);
    expect(entity.recentInwards.first.inwardNo, 'IN-2026-010');
  });
}
