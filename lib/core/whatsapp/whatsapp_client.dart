import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

/// Estati koneksyon WhatsApp
enum WhatsAppStatus {
  disconnected,
  initializing,
  scanQr,
  authenticated,
  ready,
  error,
  offline,
}

/// Eta konplè sèvis WhatsApp la
class WhatsAppState {
  const WhatsAppState({
    required this.status,
    this.qrDataUrl,
    this.rawQr,
    this.connectedPhone,
    this.pushName,
    this.validNumber = '',
    this.backupNumber = '',
    this.defaultCountryCode = '509',
    this.autoSendWelcome = true,
    this.autoSendReceipts = true,
    this.autoSendReminders = true,
    this.reminderDaysBefore = 7,
    this.queueLength = 0,
    this.lastError,
    this.lastChecked,
    this.isCloudBridge = false,
  });

  final WhatsAppStatus status;
  final String? qrDataUrl;
  final String? rawQr;
  final String? connectedPhone;
  final String? pushName;
  final String validNumber;
  final String backupNumber;
  final String defaultCountryCode;
  final bool autoSendWelcome;
  final bool autoSendReceipts;
  final bool autoSendReminders;
  final int reminderDaysBefore;
  final int queueLength;
  final String? lastError;
  final DateTime? lastChecked;
  final bool isCloudBridge;

  bool get isReady => status == WhatsAppStatus.ready;
  bool get isWaitingForQr => status == WhatsAppStatus.scanQr;
  bool get isOffline => status == WhatsAppStatus.offline;
  bool get isError => status == WhatsAppStatus.error;
  bool get isInitializing => status == WhatsAppStatus.initializing;

  WhatsAppState copyWith({
    WhatsAppStatus? status,
    String? qrDataUrl,
    String? rawQr,
    String? connectedPhone,
    String? pushName,
    String? validNumber,
    String? backupNumber,
    String? defaultCountryCode,
    bool? autoSendWelcome,
    bool? autoSendReceipts,
    bool? autoSendReminders,
    int? reminderDaysBefore,
    int? queueLength,
    String? lastError,
    DateTime? lastChecked,
    bool? isCloudBridge,
  }) {
    return WhatsAppState(
      status: status ?? this.status,
      qrDataUrl: qrDataUrl ?? this.qrDataUrl,
      rawQr: rawQr ?? this.rawQr,
      connectedPhone: connectedPhone ?? this.connectedPhone,
      pushName: pushName ?? this.pushName,
      validNumber: validNumber ?? this.validNumber,
      backupNumber: backupNumber ?? this.backupNumber,
      defaultCountryCode: defaultCountryCode ?? this.defaultCountryCode,
      autoSendWelcome: autoSendWelcome ?? this.autoSendWelcome,
      autoSendReceipts: autoSendReceipts ?? this.autoSendReceipts,
      autoSendReminders: autoSendReminders ?? this.autoSendReminders,
      reminderDaysBefore: reminderDaysBefore ?? this.reminderDaysBefore,
      queueLength: queueLength ?? this.queueLength,
      lastError: lastError,
      lastChecked: lastChecked ?? this.lastChecked,
      isCloudBridge: isCloudBridge ?? this.isCloudBridge,
    );
  }
}

/// Rezilta voye mesaj
class WhatsAppSendResult {
  const WhatsAppSendResult({
    required this.success,
    this.messageId,
    this.to,
    this.error,
  });

  final bool success;
  final String? messageId;
  final String? to;
  final String? error;
}

/// Rezime yon konvèsasyon WhatsApp (pou bouton Agrandi)
class WhatsAppChatSummary {
  const WhatsAppChatSummary({
    required this.id,
    required this.name,
    required this.phone,
    this.isGroup = false,
    this.unreadCount = 0,
    this.timestamp = 0,
    this.lastMessageBody = '',
    this.lastMessageFromMe = false,
    this.lastMessageHasMedia = false,
  });

  final String id;
  final String name;
  final String phone;
  final bool isGroup;
  final int unreadCount;
  final int timestamp;
  final String lastMessageBody;
  final bool lastMessageFromMe;
  final bool lastMessageHasMedia;

  factory WhatsAppChatSummary.fromJson(Map<String, dynamic> json) {
    final lm = json['lastMessage'] is Map
        ? Map<String, dynamic>.from(json['lastMessage'] as Map)
        : const <String, dynamic>{};
    return WhatsAppChatSummary(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? json['phone']?.toString() ?? 'Contact',
      phone: json['phone']?.toString() ?? '',
      isGroup: json['isGroup'] as bool? ?? false,
      unreadCount: (json['unreadCount'] as num?)?.toInt() ?? 0,
      timestamp: (json['timestamp'] as num?)?.toInt() ?? 0,
      lastMessageBody: lm['body']?.toString() ?? '',
      lastMessageFromMe: lm['fromMe'] as bool? ?? false,
      lastMessageHasMedia: lm['hasMedia'] as bool? ?? false,
    );
  }
}

/// Yon mesaj endividyèl nan yon konvèsasyon WhatsApp
class WhatsAppChatMessage {
  const WhatsAppChatMessage({
    required this.id,
    required this.body,
    required this.fromMe,
    required this.timestamp,
    this.type = 'chat',
    this.hasMedia = false,
  });

  final String id;
  final String body;
  final bool fromMe;
  final int timestamp;
  final String type;
  final bool hasMedia;

  factory WhatsAppChatMessage.fromJson(Map<String, dynamic> json) {
    return WhatsAppChatMessage(
      id: json['id']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      fromMe: json['fromMe'] as bool? ?? false,
      timestamp: (json['timestamp'] as num?)?.toInt() ?? 0,
      type: json['type']?.toString() ?? 'chat',
      hasMedia: json['hasMedia'] as bool? ?? false,
    );
  }
}

/// Modèl pou jesyon aksè abònman WhatsApp yon Gym pa Super Admin
class GymWhatsAppAccess {
  const GymWhatsAppAccess({
    required this.gymId,
    required this.gymName,
    required this.gymCode,
    this.gymPhone = '',
    required this.isEnabled,
    required this.status,
    this.startDate,
    this.endDate,
    this.backupPhone = '',
    this.notes = '',
    this.daysRemaining = 0,
    this.isValid = false,
  });

  final String gymId;
  final String gymName;
  final String gymCode;
  final String gymPhone;
  final bool isEnabled;
  final String status; // 'active', 'suspended', 'expired', 'inactive'
  final DateTime? startDate;
  final DateTime? endDate;
  final String backupPhone;
  final String notes;
  final int daysRemaining;
  final bool isValid;

  factory GymWhatsAppAccess.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic val) {
      if (val == null) return null;
      try {
        return DateTime.parse(val.toString());
      } catch (_) {
        return null;
      }
    }

    return GymWhatsAppAccess(
      gymId: json['gym_id']?.toString() ?? '',
      gymName: json['gym_name']?.toString() ?? 'Gym',
      gymCode: json['gym_code']?.toString() ?? '',
      gymPhone: json['gym_phone']?.toString() ?? '',
      isEnabled: json['is_enabled'] as bool? ?? false,
      status: json['status']?.toString() ?? 'inactive',
      startDate: parseDate(json['start_date']),
      endDate: parseDate(json['end_date']),
      backupPhone: json['backup_phone']?.toString() ?? '',
      notes: json['notes']?.toString() ?? '',
      daysRemaining: (json['days_remaining'] as num?)?.toInt() ?? 0,
      isValid: json['is_valid'] as bool? ?? false,
    );
  }
}

/// Rezilta verifikasyon aksè abònman WhatsApp pou yon Gym
class WhatsAppAccessCheckResult {
  const WhatsAppAccessCheckResult({
    required this.hasAccess,
    required this.status,
    this.daysRemaining = 0,
    this.startDate,
    this.endDate,
    this.backupPhone = '',
    this.message = '',
  });

  final bool hasAccess;
  final String status; // 'active', 'suspended', 'expired', 'inactive'
  final int daysRemaining;
  final DateTime? startDate;
  final DateTime? endDate;
  final String backupPhone;
  final String message;

  factory WhatsAppAccessCheckResult.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic val) {
      if (val == null) return null;
      try {
        return DateTime.parse(val.toString());
      } catch (_) {
        return null;
      }
    }

    return WhatsAppAccessCheckResult(
      hasAccess: json['has_access'] as bool? ?? false,
      status: json['status']?.toString() ?? 'inactive',
      daysRemaining: (json['days_remaining'] as num?)?.toInt() ?? 0,
      startDate: parseDate(json['start_date']),
      endDate: parseDate(json['end_date']),
      backupPhone: json['backup_phone']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
    );
  }
}

/// Statistik itilizasyon yon kle API CVISUAL
class GatewayApiUsage {
  const GatewayApiUsage({
    this.sentToday = 0,
    this.sentThisMonth = 0,
    this.reservedToday = 0,
    this.reservedThisMonth = 0,
  });

  final int sentToday;
  final int sentThisMonth;
  final int reservedToday;
  final int reservedThisMonth;

  factory GatewayApiUsage.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const GatewayApiUsage();
    return GatewayApiUsage(
      sentToday: (json['sent_today'] as num?)?.toInt() ?? 0,
      sentThisMonth: (json['sent_this_month'] as num?)?.toInt() ?? 0,
      reservedToday: (json['reserved_today'] as num?)?.toInt() ?? 0,
      reservedThisMonth: (json['reserved_this_month'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Modèl yon lokatè / kle API CVISUAL (Master oswa Sit Web Ekstèn)
class GatewayApiTenant {
  const GatewayApiTenant({
    required this.id,
    required this.name,
    this.email,
    required this.apiKey,
    this.planTier = 'starter',
    this.dailyQuota = 15,
    this.monthlyQuota = 300,
    this.isActive = false,
    this.isMasterAdmin = false,
    this.createdAt,
    this.usage = const GatewayApiUsage(),
    this.dedicatedAccountIndices = const [],
    this.expiresAt,
    this.autoReplyEnabled = true,
  });

  final String id;
  final String name;
  final String? email;
  final String apiKey;
  final String planTier;
  final int dailyQuota;
  final int monthlyQuota;
  final bool isActive;
  final bool isMasterAdmin;
  final DateTime? createdAt;
  final GatewayApiUsage usage;
  final List<int> dedicatedAccountIndices;
  final DateTime? expiresAt;
  final bool autoReplyEnabled;

  bool get isExpired => expiresAt != null && DateTime.now().isAfter(expiresAt!);
  int? get daysRemaining {
    if (expiresAt == null) return null;
    final diff = expiresAt!.difference(DateTime.now()).inDays;
    return diff < 0 ? 0 : diff;
  }

  factory GatewayApiTenant.fromJson(Map<String, dynamic> json) {
    return GatewayApiTenant(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Integration',
      email: json['email']?.toString(),
      apiKey: json['api_key']?.toString() ?? '',
      planTier: json['plan_tier']?.toString() ?? 'starter',
      dailyQuota: (json['daily_quota'] as num?)?.toInt() ?? 15,
      monthlyQuota: (json['monthly_quota'] as num?)?.toInt() ?? 300,
      isActive: json['is_active'] as bool? ?? false,
      isMasterAdmin: json['is_master_admin'] as bool? ?? false,
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'].toString()) : null,
      usage: json['usage'] is Map
          ? GatewayApiUsage.fromJson(Map<String, dynamic>.from(json['usage'] as Map))
          : const GatewayApiUsage(),
      dedicatedAccountIndices: (json['dedicated_account_indices'] as List?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          const [],
      expiresAt: json['expires_at'] != null ? DateTime.tryParse(json['expires_at'].toString()) : null,
      autoReplyEnabled: json['auto_reply'] is Map ? (json['auto_reply']['enabled'] != false) : true,
    );
  }
}

/// Enfòmasyon Master API Key + lyen dokimantasyon
class GatewayMasterKeyInfo {
  const GatewayMasterKeyInfo({
    required this.tenant,
    required this.usage,
    required this.baseUrl,
    required this.docsUrl,
    required this.llmsUrl,
    required this.openapiUrl,
  });

  final GatewayApiTenant tenant;
  final GatewayApiUsage usage;
  final String baseUrl;
  final String docsUrl;
  final String llmsUrl;
  final String openapiUrl;

  factory GatewayMasterKeyInfo.fromJson(Map<String, dynamic> json) {
    final integ = json['integration'] is Map
        ? Map<String, dynamic>.from(json['integration'] as Map)
        : const <String, dynamic>{};
    final base = integ['base_url']?.toString() ?? WhatsAppClient.defaultCloudGatewayUrl;
    return GatewayMasterKeyInfo(
      tenant: GatewayApiTenant.fromJson(
        Map<String, dynamic>.from((json['tenant'] as Map?) ?? const <String, dynamic>{}),
      ),
      usage: json['usage'] is Map
          ? GatewayApiUsage.fromJson(Map<String, dynamic>.from(json['usage'] as Map))
          : const GatewayApiUsage(),
      baseUrl: base,
      docsUrl: integ['docs_url']?.toString() ?? '$base/api/v1/docs',
      llmsUrl: integ['llms_url']?.toString() ?? '$base/llms.txt',
      openapiUrl: integ['openapi_url']?.toString() ?? '$base/api/v1/openapi.json',
    );
  }
}

/// Kliyan HTTP ak Cloud Bridge pou kominike ak WhatsApp Web

/// Modèl pou yon kont nan Cluster Multi-Kont WhatsApp la
class WhatsAppAccountInfo {
  const WhatsAppAccountInfo({
    required this.id,
    required this.accountIndex,
    required this.label,
    this.phoneNumber,
    this.pushName,
    required this.serviceStatus,
    this.qrCode,
    this.isEnabled = true,
    this.dailyLimit = 40,
    this.sentToday = 0,
    this.totalSent = 0,
    this.lastSentAt,
    this.lastHeartbeat,
    this.isOnline = false,
    this.restrictedUntil,
    this.restrictionReason,
    this.lastError,
  });

  final String id;
  final int accountIndex;
  final String label;
  final String? phoneNumber;
  final String? pushName;
  final String serviceStatus;
  final String? qrCode;
  final bool isEnabled;
  final int dailyLimit;
  final int sentToday;
  final int totalSent;
  final DateTime? lastSentAt;
  final DateTime? lastHeartbeat;
  final bool isOnline;
  final DateTime? restrictedUntil;
  final String? restrictionReason;
  final String? lastError;

  bool get isReady => serviceStatus.toUpperCase() == 'READY';
  bool get isWaitingForQr =>
      serviceStatus.toUpperCase() == 'SCAN_QR' ||
      (qrCode != null && qrCode!.isNotEmpty && serviceStatus.toUpperCase() != 'READY' && serviceStatus.toUpperCase() != 'RESTRICTED');
  bool get isError => serviceStatus.toUpperCase() == 'ERROR';
  bool get isDisconnected => serviceStatus.toUpperCase() == 'DISCONNECTED';
  bool get isInitializing => serviceStatus.toUpperCase() == 'INITIALIZING';
  bool get isRestricted {
    if (serviceStatus.toUpperCase() == 'RESTRICTED') {
      if (restrictedUntil == null) return true;
      return restrictedUntil!.isAfter(DateTime.now());
    }
    return false;
  }

  factory WhatsAppAccountInfo.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic val) {
      if (val == null) return null;
      try {
        return DateTime.parse(val.toString());
      } catch (_) {
        return null;
      }
    }

    final rawStatus = (json['service_status'] ?? json['status'])?.toString() ?? 'DISCONNECTED';
    final rawQr = (json['qr_code'] ?? json['qr'] ?? json['rawQr'])?.toString();
    final rawIndex = (json['account_index'] ?? json['index'] as num?)?.toInt() ?? 1;
    final rawLabel = json['label']?.toString() ?? 'Liy ' + rawIndex.toString();
    final rawPhone = (json['phone_number'] ?? json['phone'])?.toString();
    final rawPush = (json['push_name'] ?? json['pushName'])?.toString();
    final rawEnabled = (json['is_enabled'] ?? json['isEnabled'] as bool?) ?? true;
    final rawDailyLimit = (json['daily_limit'] ?? json['dailyLimit'] as num?)?.toInt() ?? 40;
    final rawSentToday = (json['sent_today'] ?? json['sentToday'] as num?)?.toInt() ?? 0;
    final rawTotalSent = (json['total_sent'] ?? json['totalSent'] as num?)?.toInt() ?? 0;
    final rawOnline = (json['is_online'] ?? json['isOnline'] as bool?) ?? false;

    return WhatsAppAccountInfo(
      id: json['id']?.toString() ?? 'acc_' + rawIndex.toString(),
      accountIndex: rawIndex,
      label: rawLabel,
      phoneNumber: rawPhone,
      pushName: rawPush,
      serviceStatus: rawStatus,
      qrCode: rawQr,
      isEnabled: rawEnabled,
      dailyLimit: rawDailyLimit,
      sentToday: rawSentToday,
      totalSent: rawTotalSent,
      lastSentAt: parseDate(json['last_sent_at'] ?? json['lastSentAt']),
      lastHeartbeat: parseDate(json['last_heartbeat'] ?? json['lastHeartbeat']),
      isOnline: rawOnline,
      restrictedUntil: parseDate(json['restricted_until'] ?? json['restrictedUntil']),
      restrictionReason: (json['restriction_reason'] ?? json['restrictionReason'])?.toString(),
      lastError: (json['last_error'] ?? json['lastError'])?.toString(),
    );
  }
}

class WhatsAppClient {
  static const String defaultCloudGatewayUrl = 'https://cvisual-whatsapp-gateway-e79p.onrender.com';

  static String runtimeGatewayUrl = defaultCloudGatewayUrl;
  static bool isSystemEnabled = true;
  static String runtimeApiKey = '';

  static void configureRuntime({String? gatewayUrl, bool? enabled, String? apiKey}) {
    if (gatewayUrl != null && gatewayUrl.trim().isNotEmpty) {
      runtimeGatewayUrl = normalizeGatewayUrl(gatewayUrl);
    }
    if (enabled != null) {
      isSystemEnabled = enabled;
    }
    if (apiKey != null) {
      runtimeApiKey = apiKey.trim();
    }
  }

  WhatsAppClient({String? baseUrl}) : baseUrl = baseUrl ?? runtimeGatewayUrl;

  final String baseUrl;

  /// Normalise URL sèvis WhatsApp la: ranplase ansyen adrès lokal (127.0.0.1/localhost) ak Cloud 24/7 la
  static String normalizeGatewayUrl(String raw) {
    final cleaned = raw.trim().replaceAll(RegExp(r'/+$'), '');
    if (cleaned.isEmpty) return defaultCloudGatewayUrl;
    final lower = cleaned.toLowerCase();
    if (lower == 'http://127.0.0.1:47812' ||
        lower == 'http://localhost:47812' ||
        lower.contains('cvisual-whatsapp-gateway.onrender.com') ||
        (kIsWeb && (lower.contains('127.0.0.1') || lower.contains('localhost')))) {
      return defaultCloudGatewayUrl;
    }
    return cleaned;
  }

  String get effectiveBaseUrl => normalizeGatewayUrl(baseUrl);

  static bool isFastLaneKind(String kind) {
    final k = kind.trim().toLowerCase();
    return const {
      'receipt',
      'welcome',
      'otp',
      'test',
      'manual_direct',
    }.contains(k);
  }

  /// Netwaye epi mete nimewo nan bon fòma entènasyonal (egz: 50937001122)
  static String normalizePhone(String raw, {String defaultCountryCode = '509'}) {
    var digits = raw.replaceAll(RegExp(r'\D'), '');
    final cleanCode = defaultCountryCode.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 8 && cleanCode.isNotEmpty) {
      digits = cleanCode + digits;
    }
    return digits;
  }

  /// Verifye estati sèvis WhatsApp la (CVISUAL API v1 lè gen kle API, sinon /api/status)
  Future<WhatsAppState> checkStatus({String? validNumberFallback}) async {
    final targetBase = effectiveBaseUrl;
    if (runtimeApiKey.isNotEmpty) {
      try {
        final uri = Uri.parse('$targetBase/api/v1/status');
        final response = await http.get(
          uri,
          headers: {'Authorization': 'Bearer $runtimeApiKey'},
        ).timeout(const Duration(seconds: 8));
        if (response.statusCode == 200) {
          final data = jsonDecode(response.body) as Map<String, dynamic>;
          final readyCount = (data['ready_accounts'] as num?)?.toInt() ?? 0;
          final accounts = (data['accounts'] as List?) ?? const [];
          final firstReady = accounts.cast<Map?>().firstWhere(
            (a) => a?['status']?.toString().toUpperCase() == 'READY',
            orElse: () => null,
          );
          return WhatsAppState(
            status: readyCount > 0 ? WhatsAppStatus.ready : WhatsAppStatus.disconnected,
            connectedPhone: firstReady?['phone']?.toString(),
            pushName: data['tenant']?['name']?.toString() ?? 'CVISUAL API',
            validNumber: (validNumberFallback ?? '').trim(),
            lastChecked: DateTime.now(),
            isCloudBridge: true,
          );
        } else if (response.statusCode == 401 || response.statusCode == 403) {
          return WhatsAppState(
            status: WhatsAppStatus.error,
            lastError: 'Kle API CVISUAL la pa valid oswa li bloke (HTTP ${response.statusCode}).',
            lastChecked: DateTime.now(),
            isCloudBridge: true,
          );
        }
      } catch (e) {
        return WhatsAppState(
          status: WhatsAppStatus.offline,
          lastError: 'Pa ka kontakte sit CVISUAL la: $e',
          lastChecked: DateTime.now(),
          isCloudBridge: true,
        );
      }
    }

    // Fallback: Kominike dirèkteman ak /api/status si pa gen kle API v1
    try {
      final uri = Uri.parse('$targetBase/api/status');
      final response = await http.get(uri).timeout(const Duration(seconds: 6));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final rawStatus = data['status'] as String? ?? 'DISCONNECTED';
        final config = data['config'] as Map<String, dynamic>? ?? {};

        final status = switch (rawStatus.toUpperCase()) {
          'READY' => WhatsAppStatus.ready,
          'SCAN_QR' => WhatsAppStatus.scanQr,
          'AUTHENTICATED' => WhatsAppStatus.authenticated,
          'INITIALIZING' => WhatsAppStatus.initializing,
          'ERROR' => WhatsAppStatus.error,
          _ => WhatsAppStatus.disconnected,
        };

        final isCloud = data['securgym'] != null || targetBase.contains('onrender.com');
        return WhatsAppState(
          status: status,
          qrDataUrl: data['qr'] as String?,
          rawQr: data['rawQr'] as String?,
          connectedPhone: data['phone'] as String?,
          pushName: data['pushname'] as String?,
          validNumber: (config['validNumber'] as String? ?? validNumberFallback ?? '').trim(),
          backupNumber: (config['backupNumber'] as String? ?? '').trim(),
          defaultCountryCode: (config['defaultCountryCode'] as String? ?? '509').trim(),
          autoSendWelcome: config['autoSendWelcome'] as bool? ?? true,
          autoSendReceipts: config['autoSendReceipts'] as bool? ?? true,
          autoSendReminders: config['autoSendReminders'] as bool? ?? true,
          reminderDaysBefore: config['reminderDaysBefore'] as int? ?? 7,
          queueLength: (data['queueLength'] as num?)?.toInt() ?? 0,
          lastError: data['lastError'] as String?,
          lastChecked: DateTime.now(),
          isCloudBridge: isCloud,
        );
      }
    } catch (_) {
      // Fallback via Supabase si HTTP Render pa disponib tanporèman
    }

    // 2. Cloud Bridge: Rale estati a depi Supabase kote sèvis la voye heartbeat
    return await _checkStatusFromSupabase(validNumberFallback: validNumberFallback);
  }

  /// Rale estati sèvis la depi Supabase (Cloud Bridge)
  Future<WhatsAppState> _checkStatusFromSupabase({String? validNumberFallback}) async {
    try {
      final res = await Supabase.instance.client.rpc('platform_whatsapp_config_get');
      if (res != null) {
        final data = Map<String, dynamic>.from(res as Map);
        final isOnline = data['is_online'] as bool? ?? false;
        final rawStatus = data['service_status'] as String? ?? 'OFFLINE';

        final status = switch (rawStatus.toUpperCase()) {
          'READY' => isOnline ? WhatsAppStatus.ready : WhatsAppStatus.offline,
          'SCAN_QR' => isOnline ? WhatsAppStatus.scanQr : WhatsAppStatus.offline,
          'AUTHENTICATED' => isOnline ? WhatsAppStatus.authenticated : WhatsAppStatus.offline,
          'INITIALIZING' => isOnline ? WhatsAppStatus.initializing : WhatsAppStatus.offline,
          'DISCONNECTED' => isOnline ? WhatsAppStatus.disconnected : WhatsAppStatus.offline,
          'ERROR' => WhatsAppStatus.error,
          _ => WhatsAppStatus.offline,
        };

        return WhatsAppState(
          status: status,
          qrDataUrl: data['qr_code'] as String?,
          connectedPhone: data['connected_phone'] as String?,
          pushName: data['push_name'] as String?,
          validNumber: (data['valid_number'] as String? ?? validNumberFallback ?? '').trim(),
          defaultCountryCode: (data['default_country_code'] as String? ?? '509').trim(),
          autoSendWelcome: data['auto_send_welcome'] as bool? ?? true,
          autoSendReceipts: data['auto_send_receipts'] as bool? ?? true,
          autoSendReminders: data['auto_send_reminders'] as bool? ?? true,
          reminderDaysBefore: data['reminder_days_before'] as int? ?? 7,
          queueLength: (data['queue_length'] as num?)?.toInt() ?? 0,
          lastError: data['last_error'] as String?,
          lastChecked: DateTime.now(),
          isCloudBridge: true,
        );
      }
    } catch (e) {
      debugPrint('[WhatsApp] Erè lekti Supabase heartbeat: $e');
    }

    return WhatsAppState(
      status: WhatsAppStatus.offline,
      lastError: 'Sèvis WhatsApp la pa reponn',
      lastChecked: DateTime.now(),
    );
  }

  /// Anrejistre konfigirasyon an nan sèvis la (nimewo valid, backup, etc.)
  Future<bool> saveConfig({
    required String validNumber,
    String backupNumber = '',
    String defaultCountryCode = '509',
    bool autoSendWelcome = true,
    bool autoSendReceipts = true,
    bool autoSendReminders = true,
    int reminderDaysBefore = 7,
  }) async {
    final targetBase = effectiveBaseUrl;
    // 1. Sove dirèkteman sou sèvis Cloud / lokal la si aksesib
    try {
      final uri = Uri.parse('$targetBase/api/config');
      await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'validNumber': validNumber.trim(),
          'backupNumber': backupNumber.trim(),
          'defaultCountryCode': defaultCountryCode.trim(),
          'autoSendWelcome': autoSendWelcome,
          'autoSendReceipts': autoSendReceipts,
          'autoSendReminders': autoSendReminders,
          'reminderDaysBefore': reminderDaysBefore,
        }),
      ).timeout(const Duration(seconds: 8));
    } catch (_) {}

    // 2. Sove nan Supabase (pou tout aparèy jwenn li)
    try {
      await Supabase.instance.client.rpc('platform_whatsapp_config_set', params: {
        'p_gateway_url': targetBase,
        'p_valid_number': validNumber.trim(),
        'p_default_country_code': defaultCountryCode.trim(),
        'p_auto_send_receipts': autoSendReceipts,
        'p_auto_send_reminders': autoSendReminders,
        'p_auto_send_welcome': autoSendWelcome,
        'p_reminder_days_before': reminderDaysBefore,
      });
      return true;
    } catch (e) {
      debugPrint('[WhatsApp] Erè sovgad config nan Supabase: $e');
      return false;
    }
  }

  /// Chanje nimewo WhatsApp oswa konekte yon nouvo nimewo (Switch Account / Clear Auth)
  Future<bool> switchAccount({String? newNumber, String? backupNumber}) async {
    final uri = Uri.parse('$effectiveBaseUrl/api/switch-account');
    try {
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          if (newNumber != null && newNumber.isNotEmpty) 'newNumber': newNumber.trim(),
          if (backupNumber != null) 'backupNumber': backupNumber.trim(),
        }),
      ).timeout(const Duration(seconds: 20));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Voye yon mesaj WhatsApp (via CVISUAL API v1 lè gen kle API, sinon Fast/Slow Lane)
  Future<WhatsAppSendResult> sendMessage({
    required String to,
    required String message,
    String? pdfBase64,
    String? pdfFileName,
    String kind = 'manual',
    String? gymId,
  }) async {
    final cleanPhone = normalizePhone(to);
    final normKind = kind.trim().toLowerCase();

    // 0. Mòd Kliyan Ofisyèl CVISUAL (API Key cv_live_...)
    if (runtimeApiKey.isNotEmpty) {
      try {
        final uri = Uri.parse('$effectiveBaseUrl/api/v1/messages/send');
        final response = await http.post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $runtimeApiKey',
          },
          body: jsonEncode({
            'to': cleanPhone.isNotEmpty ? cleanPhone : to.trim(),
            'message': message.trim(),
            'kind': normKind,
            'mode': isFastLaneKind(normKind) ? 'sync' : 'async',
            if (pdfBase64 != null && pdfBase64.isNotEmpty) 'pdf_base64': pdfBase64,
            if (pdfFileName != null && pdfFileName.isNotEmpty) 'pdf_file_name': pdfFileName,
          }),
        ).timeout(const Duration(seconds: 25));

        final data = jsonDecode(response.body) as Map<String, dynamic>;
        if ((response.statusCode == 200 || response.statusCode == 202) && data['ok'] == true) {
          return WhatsAppSendResult(
            success: true,
            messageId: data['message_id']?.toString() ?? data['messageId']?.toString(),
            to: data['to']?.toString() ?? cleanPhone,
          );
        }
        return WhatsAppSendResult(
          success: false,
          error: data['error']?.toString() ?? 'Erè CVISUAL API (HTTP ${response.statusCode})',
        );
      } catch (e) {
        return WhatsAppSendResult(
          success: false,
          error: 'Pa ka voye mesaj sou CVISUAL API: $e',
        );
      }
    }

    // 1. Fast Lane (Resi, Byenvini, OTP, Tès, Dirèk): voye imedyatman sou Render Cloud HTTP
    if (isFastLaneKind(normKind)) {
      try {
        final uri = Uri.parse('$effectiveBaseUrl/api/send');
        final response = await http.post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'to': cleanPhone.isNotEmpty ? cleanPhone : to.trim(),
            'message': message.trim(),
            'kind': normKind,
            if (gymId != null && gymId.isNotEmpty) 'gymId': gymId,
            if (pdfBase64 != null && pdfBase64.isNotEmpty) 'pdfBase64': pdfBase64,
            if (pdfBase64 != null && pdfBase64.isNotEmpty) 'pdf_base64': pdfBase64,
            if (pdfFileName != null && pdfFileName.isNotEmpty) 'pdfFileName': pdfFileName,
            if (pdfFileName != null && pdfFileName.isNotEmpty) 'pdf_file_name': pdfFileName,
          }),
        ).timeout(const Duration(seconds: 25));

        final data = jsonDecode(response.body) as Map<String, dynamic>;
        if ((response.statusCode == 200 || response.statusCode == 202) && data['ok'] == true) {
          return WhatsAppSendResult(
            success: true,
            messageId: data['messageId']?.toString(),
            to: data['to']?.toString() ?? cleanPhone,
          );
        }
        if (response.statusCode == 422 && data['blocked'] == true) {
          return WhatsAppSendResult(
            success: false,
            error: data['error']?.toString() ?? 'Mesaj bloke pa pwoteksyon Anti-Ban.',
          );
        }
        if (data['ok'] == false && data['error'] != null) {
          return WhatsAppSendResult(
            success: false,
            error: data['error'].toString(),
          );
        }
      } catch (e) {
        debugPrint('[WhatsApp] Voye HTTP echwe, n ap pase pa Supabase Outbox: $e');
      }
    }

    // 2. Slow Lane (Rapèl J-7 / J-2, Kanpay Marketing) oswa Fallback Outbox si Cloud HTTP tanporèman okipe
    try {
      final outboxId = await Supabase.instance.client.rpc(
        'whatsapp_enqueue_message',
        params: {
          'p_to_phone': cleanPhone,
          'p_message': message.trim(),
          'p_gym_id': (gymId != null && gymId.isNotEmpty) ? gymId : null,
          'p_kind': normKind,
          'p_pdf_base64': pdfBase64,
          'p_pdf_file_name': pdfFileName,
        },
      );
      return WhatsAppSendResult(
        success: true,
        messageId: outboxId?.toString(),
        to: cleanPhone,
      );
    } catch (cloudErr) {
      return WhatsAppSendResult(
        success: false,
        error: cloudErr.toString(),
      );
    }
  }

  /// Voye yon mesaj tès dirèkteman (montre erè egzak la si Liy lan poko konekte)
  Future<WhatsAppSendResult> sendTestMessage({
    String? to,
    String? message,
  }) async {
    final targetPhone = to?.trim() ?? '';
    final msg = message?.trim() ?? '🏋️ *SecurGYM* - Tès mesaj koneksyon WhatsApp.';

    // 1. Eseye voye dirèkteman via HTTP Cloud 24h/24
    try {
      final uri = Uri.parse('$effectiveBaseUrl/api/test');
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          if (targetPhone.isNotEmpty) 'to': targetPhone,
          'message': msg,
        }),
      ).timeout(const Duration(seconds: 25));

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200 && data['ok'] == true) {
        return WhatsAppSendResult(
          success: true,
          messageId: data['messageId']?.toString(),
          to: data['to']?.toString() ?? targetPhone,
        );
      }
      return WhatsAppSendResult(
        success: false,
        error: data['error']?.toString() ?? 'Sèvis WhatsApp la retounen HTTP ${response.statusCode}.',
      );
    } catch (e) {
      debugPrint('[WhatsApp] Tès HTTP Cloud echwe, n ap pase pa Supabase Outbox: $e');
    }

    // 2. Fallback Supabase Outbox sèlman si sèvè HTTP a pa t ka jwenn
    try {
      final cleanPhone = normalizePhone(targetPhone);
      final outboxId = await Supabase.instance.client.rpc(
        'whatsapp_enqueue_message',
        params: {
          'p_to_phone': cleanPhone,
          'p_message': msg,
          'p_kind': 'test',
        },
      );
      return WhatsAppSendResult(
        success: true,
        messageId: outboxId?.toString(),
        to: cleanPhone,
      );
    } catch (e) {
      return WhatsAppSendResult(
        success: false,
        error: e.toString(),
      );
    }
  }

  /// Rekonekte / Rafrechi kòd QR
  Future<bool> reconnect() async {
    final uri = Uri.parse('$effectiveBaseUrl/api/initialize');
    try {
      final response = await http.post(uri).timeout(const Duration(seconds: 15));
      if (response.statusCode == 200) return true;
    } catch (_) {}
    try {
      await Supabase.instance.client
          .from('platform_whatsapp_accounts')
          .update({'service_status': 'RESTART_REQUESTED'})
          .eq('account_index', 1);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Reyinisyalize sesyon an nèt (wipe auth epi kreye nouvo sesyon)
  Future<bool> resetSession() async {
    final uri = Uri.parse('$effectiveBaseUrl/api/reset');
    try {
      final response = await http.post(uri).timeout(const Duration(seconds: 18));
      if (response.statusCode == 200) return true;
    } catch (_) {}
    try {
      await Supabase.instance.client
          .from('platform_whatsapp_accounts')
          .update({'service_status': 'RESET_REQUESTED'})
          .eq('account_index', 1);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Dekonekte sesyon WhatsApp la
  Future<bool> logout({bool clearSession = true}) async {
    final uri = Uri.parse('$effectiveBaseUrl/api/logout');
    try {
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'clearSession': clearSession}),
      ).timeout(const Duration(seconds: 15));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Lese verifikasyon otomatik rapèl échéance sou Supabase
  Future<Map<String, dynamic>?> triggerExpirationCheck({String? targetGymId}) async {
    // 1. Eseye via sèvis Cloud HTTP
    try {
      final uri = Uri.parse('$effectiveBaseUrl/api/cron/check-expirations');
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(targetGymId != null ? {'gymId': targetGymId} : {}),
      ).timeout(const Duration(seconds: 15));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        if (data['ok'] == true && data['result'] != null) {
          return Map<String, dynamic>.from(data['result'] as Map);
        }
      }
    } catch (_) {}

    // 2. Cloud Bridge Supabase RPC
    try {
      final res = await Supabase.instance.client.rpc(
        'cron_check_whatsapp_expiration_reminders',
        params: targetGymId != null ? {'p_target_gym_id': targetGymId} : {},
      );
      if (res != null) {
        return Map<String, dynamic>.from(res as Map);
      }
    } catch (e) {
      debugPrint('[WhatsApp] Erè triggerExpirationCheck: $e');
    }
    return null;
  }

  /// Rale lis tout liy WhatsApp nan Cluster a depi sèvis Cloud la oswa Supabase
  Future<List<WhatsAppAccountInfo>> fetchAccountsList() async {
    // 1. Eseye dirèkteman via sèvis Cloud HTTP pou jwenn kòd QR ak estati an tan reyèl
    try {
      final uri = Uri.parse('$effectiveBaseUrl/api/accounts');
      final response = await http.get(uri).timeout(const Duration(seconds: 6));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        if (data['ok'] == true && data['accounts'] is List) {
          return (data['accounts'] as List)
              .map((a) => WhatsAppAccountInfo.fromJson(Map<String, dynamic>.from(a as Map)))
              .toList();
        }
      }
    } catch (_) {}

    // 2. Cloud Bridge Supabase RPC
    try {
      final res = await Supabase.instance.client.rpc('platform_whatsapp_accounts_list');
      if (res != null && res is List) {
        return res
            .map((a) => WhatsAppAccountInfo.fromJson(Map<String, dynamic>.from(a as Map)))
            .toList();
      }
    } catch (e) {
      debugPrint('[WhatsApp] Erè fetchAccountsList: $e');
    }
    return [];
  }

  /// Kreye yon nouvo plas liy WhatsApp nan cluster a
  Future<bool> createAccountSlot({required String label, int dailyLimit = 40}) async {
    try {
      final res = await Supabase.instance.client.rpc(
        'platform_whatsapp_account_create',
        params: {'p_label': label, 'p_daily_limit': dailyLimit},
      );
      return res != null;
    } catch (e) {
      debugPrint('[WhatsApp] Erè createAccountSlot: $e');
      return false;
    }
  }

  /// Rekonekte / Rafrechi kòd QR yon liy espesifik
  Future<bool> restartAccount(int accountIndex) async {
    bool httpAttemptedAndRejected = false;
    try {
      final uri = Uri.parse('$effectiveBaseUrl/api/accounts/$accountIndex/initialize');
      final res = await http.post(uri).timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) return true;
      if (res.statusCode == 409 || res.statusCode == 404) {
        httpAttemptedAndRejected = true;
      }
    } catch (_) {}

    if (httpAttemptedAndRejected) return false;

    try {
      await Supabase.instance.client
          .from('platform_whatsapp_accounts')
          .update({'service_status': 'RESTART_REQUESTED'})
          .eq('account_index', accountIndex);
      return true;
    } catch (e) {
      debugPrint('[WhatsApp] Erè restartAccount via Supabase: $e');
      return false;
    }
  }

  /// Efase sesyon yon liy (Wipe) pou eskane yon lòt nimewo
  Future<bool> resetAccountSession(int accountIndex) async {
    bool httpAttemptedAndRejected = false;
    try {
      final uri = Uri.parse('$effectiveBaseUrl/api/accounts/$accountIndex/reset');
      final res = await http.post(uri).timeout(const Duration(seconds: 18));
      if (res.statusCode == 200) return true;
      if (res.statusCode == 409 || res.statusCode == 404) {
        httpAttemptedAndRejected = true;
      }
    } catch (_) {}

    if (httpAttemptedAndRejected) return false;

    try {
      await Supabase.instance.client
          .from('platform_whatsapp_accounts')
          .update({'service_status': 'RESET_REQUESTED'})
          .eq('account_index', accountIndex);
      return true;
    } catch (e) {
      debugPrint('[WhatsApp] Erè resetAccountSession via Supabase: $e');
      return false;
    }
  }

  /// Debloke manyèlman yon liy ki te an restriksyon 24h
  Future<bool> unrestrictAccount(int accountIndex) async {
    try {
      await Supabase.instance.client.rpc(
        'platform_whatsapp_account_unrestrict',
        params: {'p_account_index': accountIndex},
      );
      try {
        final uri = Uri.parse('$effectiveBaseUrl/api/accounts/$accountIndex/unrestrict');
        await http.post(uri).timeout(const Duration(seconds: 10));
      } catch (_) {}
      return true;
    } catch (e) {
      debugPrint('[WhatsApp] Erè unrestrictAccount: $e');
      return false;
    }
  }

  /// Aktive oswa dezaktive yon liy
  Future<bool> toggleAccount(int accountIndex, bool isEnabled) async {
    try {
      await Supabase.instance.client.rpc(
        'platform_whatsapp_account_toggle',
        params: {'p_account_index': accountIndex, 'p_is_enabled': isEnabled},
      );
      return true;
    } catch (e) {
      debugPrint('[WhatsApp] Erè toggleAccount: $e');
      return false;
    }
  }

  /// Efase yon liy nan cluster a
  Future<bool> deleteAccountSlot(int accountIndex) async {
    try {
      await Supabase.instance.client.rpc(
        'platform_whatsapp_account_delete',
        params: {'p_account_index': accountIndex},
      );
      return true;
    } catch (e) {
      debugPrint('[WhatsApp] Erè deleteAccountSlot: $e');
      return false;
    }
  }

  /// Vue globale Contrôle des messages (Super Admin)
  Future<Map<String, dynamic>?> fetchControlOverview() async {
    try {
      final res = await Supabase.instance.client.rpc('platform_whatsapp_control_overview');
      if (res != null && res is Map) {
        return Map<String, dynamic>.from(res);
      }
    } catch (e) {
      debugPrint('[WhatsApp] Erè fetchControlOverview: $e');
    }
    return null;
  }

  /// Envoi groupé sécurisé anti-doublon (Inscriptions manquées + J-7/J-2 + Retry échecs)
  Future<Map<String, dynamic>?> dispatchControlBatch({
    bool includeMissedRegistrations = true,
    bool includeRenewals = true,
    bool retryFailed = false,
  }) async {
    try {
      final res = await Supabase.instance.client.rpc(
        'platform_whatsapp_dispatch_batch',
        params: {
          'p_include_missed_registrations': includeMissedRegistrations,
          'p_include_renewals': includeRenewals,
          'p_retry_failed': retryFailed,
        },
      );
      if (res != null && res is Map) {
        return Map<String, dynamic>.from(res);
      }
    } catch (e) {
      debugPrint('[WhatsApp] Erè dispatchControlBatch: $e');
    }
    return null;
  }

  /// Relancer un message spécifique en échec
  Future<bool> retryOutboxItem(String outboxId) async {
    try {
      await Supabase.instance.client
          .from('whatsapp_messages_outbox')
          .update({
            'status': 'pending',
            'error_message': null,
            'attempts': 0,
            'retry_count': 0,
            'processed_at': null,
          })
          .eq('id', outboxId);
      return true;
    } catch (e) {
      debugPrint('[WhatsApp] Erè retryOutboxItem: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>> _runRemoteBridgeCommand({
    required int accountIndex,
    required String action,
    required Map<String, dynamic> payload,
    Duration timeout = const Duration(seconds: 16),
  }) async {
    final sb = Supabase.instance.client;
    final inserted = await sb
        .from('whatsapp_bridge_commands')
        .insert({
          'account_index': accountIndex,
          'action': action,
          'payload': payload,
          'status': 'pending',
        })
        .select('id')
        .single();
    final cmdId = inserted['id'].toString();
    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 450));
      final row = await sb
          .from('whatsapp_bridge_commands')
          .select('status, result, error_message')
          .eq('id', cmdId)
          .single();
      final status = row['status']?.toString() ?? 'pending';
      if (status == 'done') {
        final rawResult = row['result'];
        return rawResult is Map
            ? Map<String, dynamic>.from(rawResult)
            : <String, dynamic>{};
      }
      if (status == 'error') {
        throw Exception(row['error_message']?.toString() ?? 'Erreur serveur WhatsApp');
      }
    }
    throw TimeoutException('Le service WhatsApp Cloud n\'a pas répondu à temps.');
  }

  /// Liste des conversations pour "Agrandir WhatsApp" (Cloud HTTP ou Bridge Web)
  Future<List<WhatsAppChatSummary>> fetchAccountChats(int accountIndex, {int limit = 35}) async {
    try {
      final uri = Uri.parse('$effectiveBaseUrl/api/accounts/$accountIndex/chats?limit=$limit');
      final response = await http.get(uri).timeout(const Duration(seconds: 12));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        if (data['ok'] == true && data['chats'] is List) {
          return (data['chats'] as List)
              .map((c) => WhatsAppChatSummary.fromJson(Map<String, dynamic>.from(c as Map)))
              .toList();
        }
      }
    } catch (_) {}

    final remote = await _runRemoteBridgeCommand(
      accountIndex: accountIndex,
      action: 'list_chats',
      payload: {'limit': limit},
    );
    final chatsRaw = (remote['chats'] as List?) ?? const [];
    return chatsRaw
        .map((c) => WhatsAppChatSummary.fromJson(Map<String, dynamic>.from(c as Map)))
        .toList();
  }

  /// Messages d'un chat pour "Agrandir WhatsApp" (Cloud HTTP ou Bridge Web)
  Future<List<WhatsAppChatMessage>> fetchChatMessages(
    int accountIndex,
    String chatId, {
    int limit = 50,
  }) async {
    try {
      final encoded = Uri.encodeComponent(chatId);
      final uri = Uri.parse('$effectiveBaseUrl/api/accounts/$accountIndex/chats/$encoded/messages?limit=$limit');
      final response = await http.get(uri).timeout(const Duration(seconds: 12));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        if (data['ok'] == true && data['messages'] is List) {
          return (data['messages'] as List)
              .map((m) => WhatsAppChatMessage.fromJson(Map<String, dynamic>.from(m as Map)))
              .toList();
        }
      }
    } catch (_) {}

    final remote = await _runRemoteBridgeCommand(
      accountIndex: accountIndex,
      action: 'get_messages',
      payload: {'chatId': chatId, 'limit': limit},
    );
    final msgsRaw = (remote['messages'] as List?) ?? const [];
    return msgsRaw
        .map((m) => WhatsAppChatMessage.fromJson(Map<String, dynamic>.from(m as Map)))
        .toList();
  }

  /// Envoyer un message interactif depuis "Agrandir WhatsApp"
  Future<WhatsAppChatMessage?> sendChatMessage(
    int accountIndex,
    String chatId,
    String message,
  ) async {
    try {
      final uri = Uri.parse('$effectiveBaseUrl/api/accounts/$accountIndex/chats/send');
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'chatId': chatId, 'message': message.trim()}),
      ).timeout(const Duration(seconds: 15));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        if (data['ok'] == true && data['message'] is Map) {
          return WhatsAppChatMessage.fromJson(Map<String, dynamic>.from(data['message'] as Map));
        }
      }
    } catch (_) {}

    final remote = await _runRemoteBridgeCommand(
      accountIndex: accountIndex,
      action: 'send_chat',
      payload: {'chatId': chatId, 'message': message.trim()},
    );
    if (remote['message'] is Map) {
      return WhatsAppChatMessage.fromJson(Map<String, dynamic>.from(remote['message'] as Map));
    }
    return null;
  }

  /// Jenere yon Prompt konplè ki gen tout detay API a pou nenpòt IA (ChatGPT, Claude, Cursor, Gemini)
  static String buildAiIntegrationPrompt({
    required String baseUrl,
    required String apiKey,
    List<int>? dedicatedLines,
    String? planTier,
  }) {
    final cleanUrl = normalizeGatewayUrl(baseUrl);
    final safeKey = apiKey.trim().isNotEmpty ? apiKey.trim() : '<VOTRE_CLE_API>';
    final lines = dedicatedLines ?? const [];
    final effectivePlan = (planTier ?? 'pro').toLowerCase();

    final dedicatedSection = lines.isNotEmpty
        ? '''=== 2. LIY DÉDIÉES EXCLUSIVES & IZOLASYON TOTAL (PLAN ${effectivePlan.toUpperCase()}) ===
- Ligne(s) réservée(s) : Ligne #${lines.join(', #')} (Attribuée(s) exclusivement à votre entreprise)
- GARANTIE D'ISOLATION STRICTE (ZERO-LEAKAGE) :
  * Tous les messages envoyés avec cette clé API transitent UNIQUEMENT par vos lignes dédiées (#${lines.join(', #')}).
  * AUCUN message d'une autre entreprise, d'un autre gym ni de la plateforme générale ne passera JAMAIS par vos lignes. Vos cartes SIM sont 100% isolées.
  * Routage intelligent : Laissez le champ "account_index" vide pour un équilibrage automatique entre vos lignes dédiées, ou forcez un numéro précis via "account_index": ${lines.first}.
'''
        : (effectivePlan == 'pro'
            ? '''=== 2. PLAN PRO : SUPPORT DES LIY DÉDIÉES EXCLUSIVES ===
- Sur le Plan Pro, vous pouvez attacher 1 ou 2 lignes WhatsApp (SIM) dédiées exclusivement à votre entreprise.
- Isolation stricte : lorsque configurées, aucun autre message de la plateforme n'emprunte vos lignes.
'''
            : '');

    return '''Tu dois intégrer l'API REST CVISUAL WhatsApp Gateway dans mon application / site web backend.

=== 1. PARAMÈTRES DE CONNEXION ===
- Base URL : $cleanUrl
- Documentation IA (/llms.txt) : $cleanUrl/llms.txt
- OpenAPI 3.1 JSON : $cleanUrl/api/v1/openapi.json
- Documentation HTML : $cleanUrl/api/v1/docs
- Clé API : $safeKey
- En-têtes requis :
  Authorization: Bearer $safeKey
  Content-Type: application/json
  (ou X-API-Key: $safeKey)

RÈGLE DE SÉCURITÉ OBLIGATOIRE :
- Stocke la clé API côté serveur dans une variable d'environnement (.env : CVISUAL_WA_API_KEY=$safeKey).
- N'expose JAMAIS cette clé côté navigateur/frontend.

${dedicatedSection}=== ${dedicatedSection.isNotEmpty ? '3' : '2'}. ROUTAGE DUAL-LANE & ANTI-BAN META ===
1) FAST LANE (Instantané ~2.5s-6.5s, prioritaire, sans limite 25/jour) :
   - kind : "receipt", "welcome", "otp", "test", "manual_direct"
   - mode="sync" -> HTTP 200 (envoi immédiat si connecté, sinon 503 WHATSAPP_OFFLINE)
   - mode="async" (défaut recommandé) -> HTTP 202 (file prioritaire Fast Lane)
2) SLOW LANE (Relances & Campagnes 10-16 min + pauses + max 25/jour/SIM) :
   - kind : "reminder", "reminder_7d", "reminder_2d", "marketing", "manual"
   - DOIT utiliser mode="async" (HTTP 422 si mode="sync").

=== 3. FORMAT TÉLÉPHONE, SPINTAX, PDF & IDEMPOTENCE ===
- Téléphones : 8 chiffres locaux (ex: 31234567 -> auto +509) ou E.164 sans "+" (ex: 50931234567). 8 à 15 chiffres.
- Spintax intégré : "{Bonjour|Salut} Jean, votre reçu est prêt."
- PDF Base64 : "pdf_base64" (max 10 MB) + "pdf_file_name": "Recu.pdf".
- Anti-doublon : en-tête "Idempotency-Key: <id-unique>" (cache 15 min).

=== 4. ENDPOINTS REST (/api/v1) ===
- GET  $cleanUrl/health
- GET  $cleanUrl/api/v1/me
- GET  $cleanUrl/api/v1/status
- POST $cleanUrl/api/v1/numbers/check        { "phones": ["50931234567"] }
- POST $cleanUrl/api/v1/messages/send        { "to", "message", "kind", "mode", "pdf_base64", "pdf_file_name" }
- POST $cleanUrl/api/v1/messages/send-bulk   { "messages": [ ... ] }
- GET  $cleanUrl/api/v1/messages
- GET  $cleanUrl/api/v1/messages/:id/status
- POST $cleanUrl/api/v1/messages/:id/cancel
- POST $cleanUrl/api/v1/messages/:id/retry
- GET  $cleanUrl/api/v1/webhooks
- POST $cleanUrl/api/v1/webhooks/register    { "url": "https://...", "events": ["message.sent", "message.failed"] }
- POST $cleanUrl/api/v1/webhooks/:id/test
- DELETE $cleanUrl/api/v1/webhooks/:id

=== 5. WEBHOOK HMAC-SHA256 ===
Vérifie X-CVISUAL-Signature = "sha256=" + HMAC_SHA256(secret, timestamp + "." + rawBody) avec timingSafeEqual.

Tâche demandée :
Crée le client HTTP backend complet avec CVISUAL_WA_API_KEY, vérification GET /api/v1/me, gestion des erreurs 400/401/413/422/429/503 et séparation Fast Lane vs Slow Lane.''';
  }

  Map<String, String> _adminHeaders({bool includeJson = false}) {
    final token = Supabase.instance.client.auth.currentSession?.accessToken;
    if (token == null || token.isEmpty) {
      throw Exception('Session Super Admin expirée ou non authentifiée.');
    }
    return {
      if (includeJson) 'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Map<String, dynamic> _decodeJsonResponse(http.Response res) {
    final body = res.body.trim();
    if (body.isEmpty) return <String, dynamic>{};
    final decoded = jsonDecode(body);
    if (decoded is Map) {
      return Map<String, dynamic>.from(decoded);
    }
    return <String, dynamic>{};
  }

  Future<GatewayMasterKeyInfo> fetchMasterApiKey() async {
    final uri = Uri.parse('$effectiveBaseUrl/api/v1/admin/master-key');
    final res = await http
        .get(uri, headers: _adminHeaders())
        .timeout(const Duration(seconds: 15));
    final data = _decodeJsonResponse(res);
    if (res.statusCode >= 400 || data['ok'] != true) {
      throw Exception(data['error']?.toString() ?? 'HTTP ${res.statusCode}');
    }
    return GatewayMasterKeyInfo.fromJson(data);
  }

  Future<List<GatewayApiTenant>> listApiTenants() async {
    final uri = Uri.parse('$effectiveBaseUrl/api/v1/admin/api-keys');
    final res = await http
        .get(uri, headers: _adminHeaders())
        .timeout(const Duration(seconds: 15));
    final data = _decodeJsonResponse(res);
    if (res.statusCode >= 400 || data['ok'] != true) {
      throw Exception(data['error']?.toString() ?? 'HTTP ${res.statusCode}');
    }
    final list = data['tenants'] as List? ?? const [];
    return list
        .map((e) => GatewayApiTenant.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<GatewayApiTenant> createExternalApiKey({
    required String name,
    String? email,
    String planTier = 'pro',
    int? dailyQuota,
    int? monthlyQuota,
    List<int>? dedicatedAccountIndices,
  }) async {
    final uri = Uri.parse('$effectiveBaseUrl/api/v1/admin/api-keys');
    final res = await http
        .post(
          uri,
          headers: _adminHeaders(includeJson: true),
          body: jsonEncode({
            'name': name.trim(),
            if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
            'plan_tier': planTier,
            if (dailyQuota != null) 'daily_quota': dailyQuota,
            if (monthlyQuota != null) 'monthly_quota': monthlyQuota,
            if (dedicatedAccountIndices != null && dedicatedAccountIndices.isNotEmpty)
              'dedicated_account_indices': dedicatedAccountIndices,
            'is_active': true,
          }),
        )
        .timeout(const Duration(seconds: 15));
    final data = _decodeJsonResponse(res);
    if (res.statusCode >= 400 || data['ok'] != true || data['tenant'] is! Map) {
      throw Exception(data['error']?.toString() ?? 'HTTP ${res.statusCode}');
    }
    return GatewayApiTenant.fromJson(Map<String, dynamic>.from(data['tenant'] as Map));
  }


  Future<GatewayApiTenant> updateTenantDetails({
    required String tenantId,
    String? name,
    String? email,
    String? planTier,
    int? dailyQuota,
    int? monthlyQuota,
    bool? isActive,
    List<int>? dedicatedAccountIndices,
    DateTime? expiresAt,
    bool clearExpiresAt = false,
    int? durationDays,
    bool? autoReplyEnabled,
  }) async {
    final uri = Uri.parse('$effectiveBaseUrl/api/v1/admin/tenants/$tenantId');
    final Map<String, dynamic> body = {};
    if (name != null) body['name'] = name.trim();
    if (email != null) body['email'] = email.trim();
    if (planTier != null) body['plan_tier'] = planTier;
    if (dailyQuota != null) body['daily_quota'] = dailyQuota;
    if (monthlyQuota != null) body['monthly_quota'] = monthlyQuota;
    if (isActive != null) body['is_active'] = isActive;
    if (dedicatedAccountIndices != null) {
      body['dedicated_account_indices'] = dedicatedAccountIndices;
    }
    if (clearExpiresAt) {
      body['expires_at'] = null;
    } else if (expiresAt != null) {
      body['expires_at'] = expiresAt.toUtc().toIso8601String();
    } else if (durationDays != null) {
      body['duration_days'] = durationDays;
    }

    final res = await http
        .patch(
          uri,
          headers: _adminHeaders(includeJson: true),
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 15));
    final data = _decodeJsonResponse(res);
    if (res.statusCode >= 400 || data['ok'] != true || data['tenant'] is! Map) {
      throw Exception(data['error']?.toString() ?? 'HTTP ${res.statusCode}');
    }
    return GatewayApiTenant.fromJson(Map<String, dynamic>.from(data['tenant'] as Map));
  }

  Future<GatewayApiTenant> updateApiTenantDedicatedLines(
    String tenantId,
    List<int> dedicatedAccountIndices,
  ) async {
    final uri = Uri.parse('$effectiveBaseUrl/api/v1/admin/tenants/$tenantId');
    final res = await http
        .patch(
          uri,
          headers: _adminHeaders(includeJson: true),
          body: jsonEncode({'dedicated_account_indices': dedicatedAccountIndices}),
        )
        .timeout(const Duration(seconds: 15));
    final data = _decodeJsonResponse(res);
    if (res.statusCode >= 400 || data['ok'] != true || data['tenant'] is! Map) {
      throw Exception(data['error']?.toString() ?? 'HTTP ${res.statusCode}');
    }
    return GatewayApiTenant.fromJson(Map<String, dynamic>.from(data['tenant'] as Map));
  }

  Future<GatewayApiTenant> rotateApiKey(String tenantId) async {
    final uri = Uri.parse('$effectiveBaseUrl/api/v1/admin/api-keys/$tenantId/rotate');
    final res = await http
        .post(uri, headers: _adminHeaders(includeJson: true))
        .timeout(const Duration(seconds: 15));
    final data = _decodeJsonResponse(res);
    if (res.statusCode >= 400 || data['ok'] != true || data['tenant'] is! Map) {
      throw Exception(data['error']?.toString() ?? 'HTTP ${res.statusCode}');
    }
    return GatewayApiTenant.fromJson(Map<String, dynamic>.from(data['tenant'] as Map));
  }

  Future<GatewayApiTenant> toggleApiTenantActive(String tenantId, bool isActive) async {
    final uri = Uri.parse('$effectiveBaseUrl/api/v1/admin/tenants/$tenantId');
    final res = await http
        .patch(
          uri,
          headers: _adminHeaders(includeJson: true),
          body: jsonEncode({'is_active': isActive}),
        )
        .timeout(const Duration(seconds: 15));
    final data = _decodeJsonResponse(res);
    if (res.statusCode >= 400 || data['ok'] != true || data['tenant'] is! Map) {
      throw Exception(data['error']?.toString() ?? 'HTTP ${res.statusCode}');
    }
    return GatewayApiTenant.fromJson(Map<String, dynamic>.from(data['tenant'] as Map));
  }

  Future<void> deleteApiTenant(String tenantId) async {
    final uri = Uri.parse('$effectiveBaseUrl/api/v1/admin/tenants/$tenantId');
    final res = await http
        .delete(uri, headers: _adminHeaders())
        .timeout(const Duration(seconds: 15));
    final data = _decodeJsonResponse(res);
    if (res.statusCode >= 400 || data['ok'] != true) {
      throw Exception(data['error']?.toString() ?? 'HTTP ${res.statusCode}');
    }
  }

}

/// Riverpod provider pou kliyan WhatsApp la
final whatsAppClientProvider = Provider<WhatsAppClient>((ref) {
  return WhatsAppClient();
});
