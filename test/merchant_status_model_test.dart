import 'package:flutter_test/flutter_test.dart';
import 'package:web_admin/features/merchant/models/merchant_model.dart';

void main() {
  Map<String, dynamic> fixture(String? status) => {
    'id': '00000000-0000-4000-8000-000000000001',
    'created_at': '2026-01-01T00:00:00Z',
    'operational_status': status,
    'approval_status': 'PENDING',
  };

  for (final status in ['UNKNOWN', 'unknown', 'UNRECOGNIZED', null]) {
    test('List and detail label $status as Chưa xác định', () {
      final list = MerchantListItem.fromJson(fixture(status));
      final detail = MerchantDetailModel.fromJson(fixture(status));
      expect(list.operationalLabel, 'Chưa xác định');
      expect(detail.operationalBadgeText, 'Chưa xác định');
      expect(list.approvalStatus, 'PENDING');
      expect(detail.approvalStatus, 'PENDING');
    });
  }

  test('Missing operation status stays unknown in list, detail and review', () {
    final json = fixture(null)..remove('operational_status');
    final list = MerchantListItem.fromJson(json);
    final detail = MerchantDetailModel.fromJson(json);
    expect(list.operationalStatus, 'UNKNOWN');
    expect(detail.operationalStatus, 'UNKNOWN');
    expect(detail.reviewDecision.operationalStatus, 'UNKNOWN');
  });

  test('Active and suspended labels are independent of pending KYC', () {
    expect(
      MerchantListItem.fromJson(fixture('ACTIVE')).operationalLabel,
      'Đang hoạt động',
    );
    expect(
      MerchantDetailModel.fromJson(fixture('ACTIVE')).operationalBadgeText,
      'ĐANG HOẠT ĐỘNG',
    );
    expect(
      MerchantListItem.fromJson(fixture('SUSPENDED')).operationalLabel,
      'Tạm khóa',
    );
    expect(
      MerchantDetailModel.fromJson(fixture('SUSPENDED')).operationalBadgeText,
      'TẠM KHÓA',
    );
  });

  test('Explicit legacy pending activation still keeps its own label', () {
    expect(
      MerchantListItem.fromJson(fixture('PENDING_ACTIVATION')).operationalLabel,
      'Chờ kích hoạt',
    );
    expect(
      MerchantDetailModel.fromJson(
        fixture('PENDING_ACTIVATION'),
      ).operationalBadgeText,
      'CHỜ KÍCH HOẠT',
    );
  });
}
