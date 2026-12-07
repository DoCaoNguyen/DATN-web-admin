import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:web_admin/core/cache/admin_read_cache.dart';
import 'package:web_admin/core/network/api_constants.dart';
import 'package:web_admin/features/system_configs/data/system_config_api_service.dart';

void main() {
  test('ApiConstants defines adminSystemConfigs endpoints properly', () {
    expect(
      ApiConstants.adminSystemConfigs,
      equals('${ApiConstants.baseUrl}/admin/system-configs'),
    );
    expect(
      ApiConstants.adminSystemConfigItem('POSTPAID_CONFIG'),
      equals('${ApiConstants.baseUrl}/admin/system-configs/POSTPAID_CONFIG'),
    );
    expect(
      ApiConstants.adminSystemConfigPreview('POSTPAID_CONFIG'),
      equals(
        '${ApiConstants.baseUrl}/admin/system-configs/POSTPAID_CONFIG/preview',
      ),
    );
    expect(
      ApiConstants.adminSystemConfigHistory,
      equals('${ApiConstants.baseUrl}/admin/system-configs/history'),
    );
  });

  test('SystemConfigApiService caches POSTPAID_CONFIG, sends preview POST, invalidates cache on PUT, and filters history', () async {
    final requests = <String>[];
    var defaultCreditLimit = 2000000;
    final cache = AdminReadCache();

    final mockClient = MockClient((request) async {
      requests.add(
        '${request.method} ${request.url.path}${request.url.hasQuery ? '?${request.url.query}' : ''}',
      );
      if (request.method == 'GET' &&
          request.url.path.endsWith('/admin/system-configs/POSTPAID_CONFIG')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'key': 'POSTPAID_CONFIG',
              'label': 'Cấu hình Ví trả sau (BNPL)',
              'effective_scope': 'Áp dụng cho mở ví mới và chu kỳ sao kê sắp tới.',
              'config': {
                'enabled': true,
                'default_credit_limit': defaultCreditLimit,
                'min_account_days': 1,
                'billing_day': 20,
                'due_day': 5,
                'late_fee_tier1_bps': 525,
                'late_fee_tier2_bps': 1050,
                'late_fee_tier3_bps': 1575,
                'late_fee_tier4_bps': 2100,
                'monthly_service_fee': 20000,
                'free_service_fee_tx_count': 1,
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      if (request.method == 'POST' &&
          request.url.path.endsWith('/admin/system-configs/POSTPAID_CONFIG/preview')) {
        final payload = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'key': 'POSTPAID_CONFIG',
              'label': 'Cấu hình Ví trả sau (BNPL)',
              'effective_scope': 'Áp dụng cho mở ví mới và chu kỳ sao kê sắp tới.',
              'dry_run': true,
              'has_changes': true,
              'changed_count': 1,
              'old_config': {'default_credit_limit': defaultCreditLimit},
              'proposed_config': payload['config'],
              'diff': {
                'has_changes': true,
                'changed_count': 1,
                'changes': [
                  {
                    'path': 'default_credit_limit',
                    'old_value': defaultCreditLimit,
                    'new_value': 3000000,
                  }
                ],
              },
              'simulation': {'open_wallets_count': 5},
              'warnings': ['Cảnh báo thử nghiệm POSTPAID_CONFIG'],
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      if (request.method == 'PUT' &&
          request.url.path.endsWith('/admin/system-configs/POSTPAID_CONFIG')) {
        final payload = jsonDecode(request.body) as Map<String, dynamic>;
        expect(payload['reason'], equals('Nâng hạn mức mặc định Ví trả sau'));
        defaultCreditLimit = 3000000;
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {'key': 'POSTPAID_CONFIG', 'updated': true},
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      if (request.method == 'GET' &&
          request.url.path.endsWith('/admin/system-configs/history')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'items': [
                {
                  'id': 'audit-1',
                  'key': 'POSTPAID_CONFIG',
                  'action': 'SYSTEM_CONFIG_UPDATED',
                  'reason': 'Nâng hạn mức mặc định Ví trả sau',
                  'admin_name': 'Admin Root',
                  'created_at': '2026-11-21T06:00:00Z',
                  'old_values': {
                    'key': 'POSTPAID_CONFIG',
                    'config': {'default_credit_limit': 2000000}
                  },
                  'new_values': {
                    'key': 'POSTPAID_CONFIG',
                    'config': {'default_credit_limit': 3000000},
                    'diff': [
                      {
                        'path': 'default_credit_limit',
                        'old_value': 2000000,
                        'new_value': 3000000,
                      }
                    ]
                  }
                }
              ],
              'pagination': {
                'limit': 20,
                'offset': 0,
                'total_items': 1,
                'has_more': false,
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      return http.Response(
        jsonEncode({'success': false, 'message': 'Yêu cầu không hợp lệ'}),
        400,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });

    final service = SystemConfigApiService(
      client: mockClient,
      token: 'admin-test-token',
      cache: cache,
    );

    final first = await service.getConfig('POSTPAID_CONFIG');
    final second = await service.getConfig('POSTPAID_CONFIG');
    expect(first.config['default_credit_limit'], equals(2000000));
    expect(second.config['default_credit_limit'], equals(2000000));
    expect(requests.length, equals(1));

    final preview = await service.previewConfig('POSTPAID_CONFIG', {
      'enabled': true,
      'default_credit_limit': 3000000,
      'min_account_days': 1,
      'billing_day': 20,
      'due_day': 5,
      'late_fee_tier1_bps': 525,
      'late_fee_tier2_bps': 1050,
      'late_fee_tier3_bps': 1575,
      'late_fee_tier4_bps': 2100,
      'monthly_service_fee': 20000,
      'free_service_fee_tx_count': 1,
    });
    expect(preview.hasChanges, isTrue);
    expect(preview.changes.single.path, equals('default_credit_limit'));
    expect(preview.warnings.single, contains('POSTPAID_CONFIG'));

    final hist1 = await service.getHistory(key: 'POSTPAID_CONFIG');
    expect(hist1.totalItems, equals(1));
    await service.getHistory(key: 'POSTPAID_CONFIG');

    await service.updateConfig(
      'POSTPAID_CONFIG',
      preview.proposedConfig,
      reason: 'Nâng hạn mức mặc định Ví trả sau',
    );

    final afterUpdate = await service.getConfig('POSTPAID_CONFIG');
    expect(afterUpdate.config['default_credit_limit'], equals(3000000));
    await service.getHistory(key: 'POSTPAID_CONFIG');

    expect(
      requests.where((r) => r.startsWith('GET /api/v2/admin/system-configs/POSTPAID_CONFIG')).length,
      equals(2),
    );
    expect(
      requests.where((r) => r.startsWith('GET /api/v2/admin/system-configs/history')).length,
      equals(2),
    );
  });

  test('SystemConfigApiService surfaces API error message on HTTP error status', () async {
    final mockClient = MockClient((request) async {
      return http.Response(
        jsonEncode({'success': false, 'message': 'Ngày chốt sao kê phải từ 1 đến 28'}),
        400,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });

    final service = SystemConfigApiService(
      client: mockClient,
      token: 'token',
      cache: AdminReadCache(),
    );

    expect(
      () => service.previewConfig('POSTPAID_CONFIG', {}),
      throwsA(
        predicate((e) => e.toString().contains('Ngày chốt sao kê phải từ 1 đến 28')),
      ),
    );
  });
}
