import '../../../core/utils/date_time_utils.dart';

class AuditLogsApiException implements Exception {
  final int statusCode;
  final String message;

  const AuditLogsApiException(this.message, {this.statusCode = 0});

  bool get isServiceUnavailable => statusCode == 503;

  @override
  String toString() => message;
}

class AuditActorItem {
  final String id;
  final String fullName;
  final String email;
  final String status;

  const AuditActorItem({
    required this.id,
    required this.fullName,
    required this.email,
    required this.status,
  });

  factory AuditActorItem.fromJson(Map<String, dynamic> json) {
    return AuditActorItem(
      id: json['id']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? 'Quản trị viên',
      email: json['email']?.toString() ?? '',
      status: json['status']?.toString() ?? 'ACTIVE',
    );
  }
}

class AuditActionSummary {
  final int totalRequests;
  final int writeRequests;
  final int failedRequests;
  final int avgDurationMs;

  const AuditActionSummary({
    required this.totalRequests,
    required this.writeRequests,
    required this.failedRequests,
    required this.avgDurationMs,
  });

  factory AuditActionSummary.empty() => const AuditActionSummary(
        totalRequests: 0,
        writeRequests: 0,
        failedRequests: 0,
        avgDurationMs: 0,
      );

  factory AuditActionSummary.fromJson(Map<String, dynamic> json) {
    final s = json['summary'] is Map
        ? Map<String, dynamic>.from(json['summary'] as Map)
        : json;
    return AuditActionSummary(
      totalRequests: _toInt(s['total_requests']),
      writeRequests: _toInt(s['write_requests']),
      failedRequests: _toInt(s['failed_requests']),
      avgDurationMs: _toInt(s['avg_duration_ms']),
    );
  }
}

class AuditActionLogItem {
  final String id;
  final String? adminId;
  final String adminName;
  final String adminEmail;
  final String module;
  final String moduleLabel;
  final String category;
  final String categoryLabel;
  final String actionLabel;
  final String method;
  final String route;
  final String? targetId;
  final int statusCode;
  final String outcome;
  final String outcomeLabel;
  final String? ip;
  final String? userAgent;
  final String? emailHash;
  final String? environment;
  final int durationMs;
  final DateTime occurredAt;

  const AuditActionLogItem({
    required this.id,
    this.adminId,
    required this.adminName,
    required this.adminEmail,
    required this.module,
    required this.moduleLabel,
    required this.category,
    required this.categoryLabel,
    required this.actionLabel,
    required this.method,
    required this.route,
    this.targetId,
    required this.statusCode,
    required this.outcome,
    required this.outcomeLabel,
    this.ip,
    this.userAgent,
    this.emailHash,
    this.environment,
    required this.durationMs,
    required this.occurredAt,
  });

  factory AuditActionLogItem.fromJson(Map<String, dynamic> json) {
    final admin = _asMap(json['admin']);
    final outcome = json['outcome']?.toString() ?? 'SUCCESS';
    return AuditActionLogItem(
      id: json['id']?.toString() ?? '',
      adminId: admin?['id']?.toString() ?? json['admin_id']?.toString(),
      adminName:
          admin?['name']?.toString() ??
          json['admin_name']?.toString() ??
          'Chưa xác thực',
      adminEmail:
          admin?['email']?.toString() ?? json['admin_email']?.toString() ?? '',
      module: json['module']?.toString() ?? 'other',
      moduleLabel: json['module_label']?.toString() ?? 'Khác',
      category: json['category']?.toString() ?? 'READ',
      categoryLabel: json['category_label']?.toString() ?? 'Truy vấn',
      actionLabel: json['action_label']?.toString() ?? 'Thao tác quản trị',
      method: json['method']?.toString() ?? 'GET',
      route: json['route']?.toString() ?? '',
      targetId: _nonEmptyOrNull(json['target_id']),
      statusCode: _toInt(json['status_code']),
      outcome: outcome,
      outcomeLabel:
          json['outcome_label']?.toString() ?? _fallbackOutcomeLabel(outcome),
      ip: _nonEmptyOrNull(json['ip']),
      userAgent: _nonEmptyOrNull(json['user_agent']),
      emailHash: _nonEmptyOrNull(json['email_hash']),
      environment: _nonEmptyOrNull(json['environment']),
      durationMs: _toInt(json['duration_ms']),
      occurredAt: parseLocalDateTimeOrNow(json['occurred_at']),
    );
  }
}

class AuditChangeTarget {
  final String type;
  final String id;
  final String label;
  final String sublabel;
  final String? userId;

  const AuditChangeTarget({
    required this.type,
    required this.id,
    required this.label,
    required this.sublabel,
    this.userId,
  });

  factory AuditChangeTarget.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const AuditChangeTarget(
        type: 'USER',
        id: '',
        label: 'Không xác định',
        sublabel: '',
      );
    }
    return AuditChangeTarget(
      type: json['type']?.toString() ?? 'USER',
      id: json['id']?.toString() ?? '',
      label: json['label']?.toString() ?? 'Không xác định',
      sublabel: json['sublabel']?.toString() ?? '',
      userId: _nonEmptyOrNull(json['user_id']),
    );
  }

  String get typeLabel {
    switch (type.toUpperCase()) {
      case 'CONFIG':
        return 'Cấu hình';
      case 'TRANSACTION':
        return 'Giao dịch';
      case 'MERCHANT':
        return 'Merchant';
      default:
        return 'Người dùng';
    }
  }
}

class AuditChangeLogItem {
  final String id;
  final String action;
  final String actionLabel;
  final String actionGroup;
  final String actionGroupLabel;
  final String reason;
  final Map<String, dynamic>? oldValues;
  final Map<String, dynamic>? newValues;
  final String? adminId;
  final String adminName;
  final String adminEmail;
  final AuditChangeTarget target;
  final DateTime createdAt;

  const AuditChangeLogItem({
    required this.id,
    required this.action,
    required this.actionLabel,
    required this.actionGroup,
    required this.actionGroupLabel,
    required this.reason,
    this.oldValues,
    this.newValues,
    this.adminId,
    required this.adminName,
    required this.adminEmail,
    required this.target,
    required this.createdAt,
  });

  factory AuditChangeLogItem.fromJson(Map<String, dynamic> json) {
    final admin = _asMap(json['admin']);
    return AuditChangeLogItem(
      id: json['id']?.toString() ?? '',
      action: json['action']?.toString() ?? '',
      actionLabel: json['action_label']?.toString() ?? 'Thao tác quản trị',
      actionGroup: json['action_group']?.toString() ?? 'OTHER',
      actionGroupLabel: json['action_group_label']?.toString() ?? 'Khác',
      reason: json['reason']?.toString() ?? '',
      oldValues: _asMap(json['old_values']),
      newValues: _asMap(json['new_values']),
      adminId: admin?['id']?.toString(),
      adminName: admin?['name']?.toString() ?? 'Quản trị viên',
      adminEmail: admin?['email']?.toString() ?? '',
      target: AuditChangeTarget.fromJson(_asMap(json['target'])),
      createdAt: parseLocalDateTimeOrNow(json['created_at']),
    );
  }
}

class AuditPaginatedResult<T> {
  final List<T> items;
  final int totalItems;
  final int totalPages;
  final int currentPage;
  final int limit;

  const AuditPaginatedResult({
    required this.items,
    required this.totalItems,
    required this.totalPages,
    required this.currentPage,
    required this.limit,
  });

  factory AuditPaginatedResult.empty({int limit = 20}) => AuditPaginatedResult(
        items: const [],
        totalItems: 0,
        totalPages: 1,
        currentPage: 1,
        limit: limit,
      );
}

Map<String, dynamic>? _asMap(dynamic raw) {
  if (raw is Map<String, dynamic>) return raw;
  if (raw is Map) {
    return raw.map((k, v) => MapEntry(k.toString(), v));
  }
  return null;
}

int _toInt(dynamic raw) {
  if (raw is int) return raw;
  if (raw is num) return raw.round();
  return int.tryParse(raw?.toString() ?? '') ?? 0;
}

String? _nonEmptyOrNull(dynamic raw) {
  if (raw == null) return null;
  final text = raw.toString().trim();
  return text.isEmpty ? null : text;
}

String _fallbackOutcomeLabel(String outcome) {
  switch (outcome.toUpperCase()) {
    case 'SUCCESS':
      return 'Thành công';
    case 'FAILED':
      return 'Thất bại';
    case 'ABORTED':
      return 'Hủy giữa chừng';
    default:
      return outcome;
  }
}
