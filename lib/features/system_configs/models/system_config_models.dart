/// Supported system_configs keys managed in Fee & Postpaid admin screen.
enum SystemConfigKey {
  postpaidConfig(
    apiKey: 'POSTPAID_CONFIG',
    title: 'Cấu hình Ví trả sau',
    shortTitle: 'Ví trả sau',
    description:
        'Thiết lập trạng thái kích hoạt, hạn mức mặc định, ngày chốt sao kê, ngày đến hạn và biểu phí Ví trả sau.',
  );

  const SystemConfigKey({
    required this.apiKey,
    required this.title,
    required this.shortTitle,
    required this.description,
  });

  final String apiKey;
  final String title;
  final String shortTitle;
  final String description;

  static SystemConfigKey fromApiKey(String rawKey) {
    return SystemConfigKey.values.firstWhere(
      (item) => item.apiKey == rawKey,
      orElse: () => SystemConfigKey.postpaidConfig,
    );
  }
}

class SystemConfigItem {
  const SystemConfigItem({
    required this.key,
    required this.label,
    required this.effectiveScope,
    required this.config,
    this.description,
    this.updatedAt,
    this.updatedBy,
    this.updatedByName,
    this.missing = false,
  });

  final String key;
  final String label;
  final String effectiveScope;
  final Map<String, dynamic> config;
  final String? description;
  final String? updatedAt;
  final String? updatedBy;
  final String? updatedByName;
  final bool missing;

  factory SystemConfigItem.fromJson(Map<String, dynamic> json) {
    return SystemConfigItem(
      key: (json['key'] ?? '').toString(),
      label: (json['label'] ?? json['key'] ?? '').toString(),
      effectiveScope: (json['effective_scope'] ?? '').toString(),
      config: json['config'] is Map
          ? Map<String, dynamic>.from(json['config'] as Map)
          : <String, dynamic>{},
      description: json['description']?.toString(),
      updatedAt: json['updated_at']?.toString(),
      updatedBy: json['updated_by']?.toString(),
      updatedByName: json['updated_by_name']?.toString(),
      missing: json['missing'] == true,
    );
  }
}

class SystemConfigDiffEntry {
  const SystemConfigDiffEntry({
    required this.path,
    required this.oldValue,
    required this.newValue,
  });

  final String path;
  final dynamic oldValue;
  final dynamic newValue;

  factory SystemConfigDiffEntry.fromJson(Map<String, dynamic> json) {
    return SystemConfigDiffEntry(
      path: (json['path'] ?? '').toString(),
      oldValue: json['old_value'],
      newValue: json['new_value'],
    );
  }
}

class SystemConfigPreviewResult {
  const SystemConfigPreviewResult({
    required this.key,
    required this.label,
    required this.effectiveScope,
    required this.dryRun,
    required this.hasChanges,
    required this.changedCount,
    required this.oldConfig,
    required this.proposedConfig,
    required this.changes,
    required this.simulation,
    required this.warnings,
  });

  final String key;
  final String label;
  final String effectiveScope;
  final bool dryRun;
  final bool hasChanges;
  final int changedCount;
  final Map<String, dynamic> oldConfig;
  final Map<String, dynamic> proposedConfig;
  final List<SystemConfigDiffEntry> changes;
  final Map<String, dynamic> simulation;
  final List<String> warnings;

  factory SystemConfigPreviewResult.fromJson(Map<String, dynamic> json) {
    final diffMap = json['diff'] is Map
        ? Map<String, dynamic>.from(json['diff'] as Map)
        : const <String, dynamic>{};
    final rawChanges = diffMap['changes'] is List
        ? diffMap['changes'] as List
        : const [];
    final rawWarnings = json['warnings'] is List
        ? json['warnings'] as List
        : const [];

    return SystemConfigPreviewResult(
      key: (json['key'] ?? '').toString(),
      label: (json['label'] ?? json['key'] ?? '').toString(),
      effectiveScope: (json['effective_scope'] ?? '').toString(),
      dryRun: json['dry_run'] != false,
      hasChanges: json['has_changes'] == true,
      changedCount: (json['changed_count'] as num?)?.toInt() ?? rawChanges.length,
      oldConfig: json['old_config'] is Map
          ? Map<String, dynamic>.from(json['old_config'] as Map)
          : <String, dynamic>{},
      proposedConfig: json['proposed_config'] is Map
          ? Map<String, dynamic>.from(json['proposed_config'] as Map)
          : <String, dynamic>{},
      changes: rawChanges
          .whereType<Map>()
          .map((e) => SystemConfigDiffEntry.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      simulation: json['simulation'] is Map
          ? Map<String, dynamic>.from(json['simulation'] as Map)
          : <String, dynamic>{},
      warnings: rawWarnings.map((w) => w.toString()).toList(),
    );
  }
}

class SystemConfigHistoryItem {
  const SystemConfigHistoryItem({
    required this.id,
    required this.key,
    required this.action,
    required this.reason,
    this.adminId,
    this.adminName,
    this.adminPhone,
    this.anchorWalletId,
    this.oldValues,
    this.newValues,
    this.createdAt,
  });

  final String id;
  final String key;
  final String action;
  final String reason;
  final String? adminId;
  final String? adminName;
  final String? adminPhone;
  final String? anchorWalletId;
  final Map<String, dynamic>? oldValues;
  final Map<String, dynamic>? newValues;
  final String? createdAt;

  Map<String, dynamic> get oldConfigSnapshot {
    final raw = oldValues?['config'];
    return raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
  }

  Map<String, dynamic> get newConfigSnapshot {
    final raw = newValues?['config'];
    return raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
  }

  List<SystemConfigDiffEntry> get diffEntries {
    final rawDiff = newValues?['diff'];
    if (rawDiff is! List) return const [];
    return rawDiff
        .whereType<Map>()
        .map((e) => SystemConfigDiffEntry.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  factory SystemConfigHistoryItem.fromJson(Map<String, dynamic> json) {
    return SystemConfigHistoryItem(
      id: (json['id'] ?? '').toString(),
      key: (json['key'] ?? '').toString(),
      action: (json['action'] ?? '').toString(),
      reason: (json['reason'] ?? '').toString(),
      adminId: json['admin_id']?.toString(),
      adminName: json['admin_name']?.toString(),
      adminPhone: json['admin_phone']?.toString(),
      anchorWalletId: json['anchor_wallet_id']?.toString(),
      oldValues: json['old_values'] is Map
          ? Map<String, dynamic>.from(json['old_values'] as Map)
          : null,
      newValues: json['new_values'] is Map
          ? Map<String, dynamic>.from(json['new_values'] as Map)
          : null,
      createdAt: json['created_at']?.toString(),
    );
  }
}

class SystemConfigHistoryPage {
  const SystemConfigHistoryPage({
    required this.items,
    required this.totalItems,
    required this.limit,
    required this.offset,
    required this.hasMore,
  });

  final List<SystemConfigHistoryItem> items;
  final int totalItems;
  final int limit;
  final int offset;
  final bool hasMore;

  factory SystemConfigHistoryPage.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] is List ? json['items'] as List : const [];
    final pagination = json['pagination'] is Map
        ? Map<String, dynamic>.from(json['pagination'] as Map)
        : const <String, dynamic>{};
    final items = rawItems
        .whereType<Map>()
        .map((e) => SystemConfigHistoryItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final total = (pagination['total_items'] as num?)?.toInt() ??
        (json['total_items'] as num?)?.toInt() ??
        items.length;

    return SystemConfigHistoryPage(
      items: items,
      totalItems: total,
      limit: (pagination['limit'] as num?)?.toInt() ?? 20,
      offset: (pagination['offset'] as num?)?.toInt() ?? 0,
      hasMore: pagination['has_more'] == true,
    );
  }
}
