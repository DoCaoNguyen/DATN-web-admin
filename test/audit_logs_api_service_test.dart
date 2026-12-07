import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:web_admin/core/cache/admin_read_cache.dart';
import 'package:web_admin/core/models/admin_change_history_model.dart';
import 'package:web_admin/features/audit_logs/data/audit_logs_api_service.dart';
import 'package:web_admin/features/audit_logs/models/audit_logs_models.dart';

void main() {
  test('AuditLogsApiService parses all 5 endpoints, caches 30s, bypasses on forceRefresh, and maps 503', () async {
    int actionsCalls = 0;
    int summaryCalls = 0;
    Uri? lastActionsUri;
    Uri? lastChangesUri;
    bool failMongo = false;

    final mockClient = MockClient((request) async {
      final path = request.url.path;
      if (path.endsWith('/admin/audit-logs/actors')) {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'items': [
                {
                  'id': 'adm-1',
                  'full_name': 'Nguyễn Quản Trị',
                  'email': 'admin@lumapay.vn',
                  'status': 'ACTIVE',
                },
              ],
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      if (path.endsWith('/admin/audit-logs/actions/summary')) {
        summaryCalls++;
        if (failMongo) {
          return http.Response(
            jsonEncode({
              'status': 'error',
              'message': 'Dữ liệu nhật ký truy vấn tạm thời không khả dụng',
            }),
            503,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'summary': {
                'total_requests': 42,
                'write_requests': 9,
                'failed_requests': 2,
                'avg_duration_ms': 37,
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      if (path.endsWith('/admin/audit-logs/actions')) {
        actionsCalls++;
        lastActionsUri = request.url;
        if (failMongo) {
          return http.Response(
            jsonEncode({
              'status': 'error',
              'message': 'Dữ liệu nhật ký truy vấn tạm thời không khả dụng',
            }),
            503,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'items': [
                {
                  'id': '6748512f8a9c1b0012ab34cd',
                  'admin': {
                    'id': 'adm-1',
                    'name': 'Nguyễn Quản Trị',
                    'email': 'admin@lumapay.vn',
                  },
                  'module': 'users',
                  'module_label': 'Người dùng',
                  'category': 'WRITE',
                  'category_label': 'Thay đổi dữ liệu',
                  'action_label': 'Cập nhật trạng thái người dùng',
                  'method': 'PATCH',
                  'route': '/api/v2/admin/user/:id/status',
                  'target_id': 'u-99',
                  'status_code': 200,
                  'outcome': 'SUCCESS',
                  'outcome_label': 'Thành công',
                  'ip': '203.0.113.10',
                  'duration_ms': 45,
                  'occurred_at': '2026-11-28T10:00:00.000Z',
                },
                {
                  'id': '6748512f8a9c1b0012ab34ce',
                  'admin': {'id': null, 'name': 'Chưa xác thực', 'email': ''},
                  'module': 'auth',
                  'module_label': 'Xác thực',
                  'category': 'AUTH',
                  'category_label': 'Xác thực',
                  'action_label': 'Đăng nhập quản trị',
                  'method': 'POST',
                  'route': '/api/v2/admin/auth/login',
                  'target_id': null,
                  'status_code': 401,
                  'outcome': 'FAILED',
                  'outcome_label': 'Thất bại',
                  'ip': null,
                  'duration_ms': 18,
                  'occurred_at': '2026-11-28T09:50:00.000Z',
                },
              ],
              'pagination': {
                'total_items': 2,
                'total_pages': 1,
                'current_page': 1,
                'limit': 20,
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      if (path.contains('/admin/audit-logs/actions/')) {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'id': '6748512f8a9c1b0012ab34cd',
              'admin': {
                'id': 'adm-1',
                'name': 'Nguyễn Quản Trị',
                'email': 'admin@lumapay.vn',
              },
              'module': 'users',
              'module_label': 'Người dùng',
              'category': 'WRITE',
              'category_label': 'Thay đổi dữ liệu',
              'action_label': 'Cập nhật trạng thái người dùng',
              'method': 'PATCH',
              'route': '/api/v2/admin/user/:id/status',
              'target_id': 'u-99',
              'status_code': 200,
              'outcome': 'SUCCESS',
              'outcome_label': 'Thành công',
              'ip': '203.0.113.10',
              'user_agent': 'Mozilla/5.0 Chrome/125',
              'email_hash': null,
              'environment': 'production',
              'duration_ms': 45,
              'occurred_at': '2026-11-28T10:00:00.000Z',
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      if (path.endsWith('/admin/audit-logs/changes')) {
        lastChangesUri = request.url;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'items': [
                {
                  'id': 'chg-1',
                  'action': 'SYSTEM_CONFIG_UPDATED',
                  'action_label': 'Cập nhật cấu hình hệ thống',
                  'action_group': 'CONFIG',
                  'action_group_label': 'Cấu hình & Biểu phí',
                  'reason': 'Cập nhật hạn mức mặc định Ví trả sau',
                  'old_values': {
                    'key': 'POSTPAID_CONFIG',
                    'config': {'due_day': 5},
                  },
                  'new_values': {
                    'key': 'POSTPAID_CONFIG',
                    'config': {'due_day': 8},
                  },
                  'admin': {
                    'id': 'adm-1',
                    'name': 'Nguyễn Quản Trị',
                    'email': 'admin@lumapay.vn',
                  },
                  'target': {
                    'type': 'CONFIG',
                    'id': 'POSTPAID_CONFIG',
                    'label': 'Cấu hình Ví trả sau',
                    'sublabel': 'POSTPAID_CONFIG',
                  },
                  'created_at': '2026-11-28T09:00:00.000Z',
                },
              ],
              'pagination': {
                'total_items': 1,
                'total_pages': 1,
                'current_page': 1,
                'limit': 20,
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      return http.Response('Not found', 404);
    });

    final cache = AdminReadCache();
    final service = AuditLogsApiService(
      client: mockClient,
      token: 'test-token',
      cache: cache,
    );

    final actors = await service.listActors();
    expect(actors.length, 1);
    expect(actors.first.fullName, 'Nguyễn Quản Trị');

    final start = DateTime(2026, 11, 1);
    final end = DateTime(2026, 11, 28);

    final page1 = await service.listActions(
      startDate: start,
      endDate: end,
      module: 'users',
      ip: '203.0.113.10',
      excludeSelfRead: true,
    );
    expect(page1.items.length, 2);
    expect(page1.items[0].ip, '203.0.113.10');
    expect(page1.items[1].ip, isNull);
    expect(lastActionsUri?.queryParameters['start_date'], '2026-11-01');
    expect(lastActionsUri?.queryParameters['end_date'], '2026-11-28');
    expect(lastActionsUri?.queryParameters['exclude_self_read'], 'true');
    expect(actionsCalls, 1);

    // Repeat call within 30s hits cache
    await service.listActions(
      startDate: start,
      endDate: end,
      module: 'users',
      ip: '203.0.113.10',
      excludeSelfRead: true,
    );
    expect(actionsCalls, 1);

    // forceRefresh bypasses cache
    await service.listActions(
      startDate: start,
      endDate: end,
      module: 'users',
      ip: '203.0.113.10',
      excludeSelfRead: true,
      forceRefresh: true,
    );
    expect(actionsCalls, 2);

    final summary = await service.getActionsSummary(
      startDate: start,
      endDate: end,
    );
    expect(summary.totalRequests, 42);
    expect(summary.writeRequests, 9);
    expect(summary.failedRequests, 2);
    expect(summary.avgDurationMs, 37);
    expect(summaryCalls, 1);

    final detail = await service.getActionDetail('6748512f8a9c1b0012ab34cd');
    expect(detail.userAgent, 'Mozilla/5.0 Chrome/125');
    expect(detail.environment, 'production');

    final changes = await service.listChanges(
      startDate: start,
      endDate: end,
      actionGroup: 'CONFIG',
    );
    expect(changes.items.length, 1);
    expect(changes.items.first.target.type, 'CONFIG');
    expect(changes.items.first.target.label, 'Cấu hình Ví trả sau');
    expect(lastChangesUri?.queryParameters['action_group'], 'CONFIG');

    // 503 Service Unavailable handling
    failMongo = true;
    await expectLater(
      service.listActions(startDate: start, endDate: end, forceRefresh: true),
      throwsA(
        isA<AuditLogsApiException>().having(
          (e) => e.isServiceUnavailable,
          'isServiceUnavailable',
          isTrue,
        ),
      ),
    );
  });

  test('AdminChangeHistoryItem maps postpaid, dispute and config Vietnamese labels', () {
    for (final entry in {
      'POSTPAID_WALLET_FROZEN': 'Khóa thủ công Ví trả sau',
      'POSTPAID_LIMIT_ADJUSTED': 'Điều chỉnh hạn mức Ví trả sau',
      'DISPUTE_OPENED': 'Mở hồ sơ tra soát giao dịch',
      'SYSTEM_CONFIG_UPDATED': 'Cập nhật cấu hình hệ thống',
      'SYSTEM_FEE_CONFIG_UPDATED': 'Cập nhật biểu phí mặc định',
    }.entries) {
      final item = AdminChangeHistoryItem(
        id: '1',
        action: entry.key,
        reason: 'test',
        adminName: 'Admin',
        adminEmail: 'a@b.vn',
        createdAt: DateTime(2026, 11, 28),
      );
      expect(item.actionLabel, entry.value);
    }
  });

  test('AuditLogsApiService sends poll=1 only for background polls and overwrites the shared cache key', () async {
    int actionsCalls = 0;
    int changesCalls = 0;
    Uri? lastActionsUri;
    Uri? lastChangesUri;

    final mockClient = MockClient((request) async {
      final path = request.url.path;
      if (path.endsWith('/admin/audit-logs/actions')) {
        actionsCalls++;
        lastActionsUri = request.url;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'items': [
                {
                  'id': 'act-$actionsCalls',
                  'admin': {
                    'id': 'adm-1',
                    'name': 'Nguyễn Quản Trị',
                    'email': 'admin@lumapay.vn',
                  },
                  'module': 'users',
                  'module_label': 'Người dùng',
                  'category': 'WRITE',
                  'category_label': 'Thay đổi dữ liệu',
                  'action_label': 'Thao tác #$actionsCalls',
                  'method': 'PATCH',
                  'route': '/api/v2/admin/user/:id/status',
                  'target_id': 'u-$actionsCalls',
                  'status_code': 200,
                  'outcome': 'SUCCESS',
                  'outcome_label': 'Thành công',
                  'ip': '203.0.113.10',
                  'duration_ms': 20,
                  'occurred_at': '2026-11-28T10:00:00.000Z',
                },
              ],
              'pagination': {
                'total_items': actionsCalls,
                'total_pages': 1,
                'current_page': 1,
                'limit': 20,
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      if (path.endsWith('/admin/audit-logs/changes')) {
        changesCalls++;
        lastChangesUri = request.url;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'items': [
                {
                  'id': 'chg-$changesCalls',
                  'action': 'SYSTEM_CONFIG_UPDATED',
                  'action_label': 'Thay đổi #$changesCalls',
                  'action_group': 'CONFIG',
                  'action_group_label': 'Cấu hình & Biểu phí',
                  'reason': 'Lý do #$changesCalls',
                  'old_values': {'v': changesCalls - 1},
                  'new_values': {'v': changesCalls},
                  'admin': {
                    'id': 'adm-1',
                    'name': 'Nguyễn Quản Trị',
                    'email': 'admin@lumapay.vn',
                  },
                  'target': {
                    'type': 'CONFIG',
                    'id': 'POSTPAID_CONFIG',
                    'label': 'Cấu hình Ví trả sau',
                    'sublabel': 'POSTPAID_CONFIG',
                  },
                  'created_at': '2026-11-28T09:00:00.000Z',
                },
              ],
              'pagination': {
                'total_items': changesCalls,
                'total_pages': 1,
                'current_page': 1,
                'limit': 20,
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      return http.Response('Not found', 404);
    });

    final cache = AdminReadCache();
    final service = AuditLogsApiService(
      client: mockClient,
      token: 'test-token',
      cache: cache,
    );

    final start = DateTime(2026, 11, 1);
    final end = DateTime(2026, 11, 28);

    // 1) Normal load: no poll param
    final firstActions = await service.listActions(startDate: start, endDate: end);
    expect(actionsCalls, 1);
    expect(lastActionsUri?.queryParameters.containsKey('poll'), isFalse);
    expect(firstActions.items.first.id, 'act-1');
    expect(cache.debugEntryCount, 1);

    // 2) Background poll: sends poll=1, bypasses cache, overwrites the same cache key
    final polledActions = await service.listActions(
      startDate: start,
      endDate: end,
      forceRefresh: true,
      isBackgroundPoll: true,
    );
    expect(actionsCalls, 2);
    expect(lastActionsUri?.queryParameters['poll'], '1');
    expect(polledActions.items.first.id, 'act-2');
    expect(cache.debugEntryCount, 1);

    // 3) Subsequent normal read within 30s hits the overwritten cache entry (act-2)
    final cachedActions = await service.listActions(startDate: start, endDate: end);
    expect(actionsCalls, 2);
    expect(cachedActions.items.first.id, 'act-2');

    // Same contract for listChanges
    final firstChanges = await service.listChanges(startDate: start, endDate: end);
    expect(changesCalls, 1);
    expect(lastChangesUri?.queryParameters.containsKey('poll'), isFalse);
    expect(firstChanges.items.first.id, 'chg-1');
    expect(cache.debugEntryCount, 2);

    final polledChanges = await service.listChanges(
      startDate: start,
      endDate: end,
      forceRefresh: true,
      isBackgroundPoll: true,
    );
    expect(changesCalls, 2);
    expect(lastChangesUri?.queryParameters['poll'], '1');
    expect(polledChanges.items.first.id, 'chg-2');
    expect(cache.debugEntryCount, 2);

    final cachedChanges = await service.listChanges(startDate: start, endDate: end);
    expect(changesCalls, 2);
    expect(cachedChanges.items.first.id, 'chg-2');
  });
}
