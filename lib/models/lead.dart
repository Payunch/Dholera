import 'dart:convert';

class Lead {
  final int id;
  final int? userId;
  final String name;
  final String phone;
  final String? email;
  final String source;
  final int timeSpent;
  final String status;
  final String? visitedPages;
  final String? notes;
  final DateTime? lastContacted;
  final bool verified;
  final bool returningVisitor;
  final int visitCount;
  final String? otpRaw;
  final String? passcodeRaw;
  final bool isRegistered;
  final bool isRead;
  final DateTime createdAt;
  final DateTime? updatedAt;

  final bool isPro;
  final String? browserFingerprint;
  final List<dynamic>? sessions;
  final List<String>? visitedPagesList;
  final Map<String, dynamic>? investorPreferences;
  final int whatsappSentCount;
  final String? whatsappStatus;
  final String? whatsappErrorMessage;
  final List<dynamic>? whatsappLogs;

  bool get isVerified => verified;
  bool get isAppUserSynced =>
      userId != null || source.toLowerCase().contains('app signup');

  int get score {
    var total = 0;
    if (verified) total += 20;
    if (returningVisitor || visitCount > 1) {
      total += 20 + ((visitCount - 1).clamp(0, 3) * 5);
    }
    if (timeSpent >= 120) {
      total += 15;
    } else if (timeSpent >= 30) {
      total += 10;
    }
    if (isRegistered || isAppUserSynced) total += 15;
    if (isPro) total += 15;
    if (status.toLowerCase() == 'hot') total += 30;
    return total.clamp(0, 100);
  }

  Lead({
    required this.id,
    this.userId,
    required this.name,
    required this.phone,
    this.email,
    required this.source,
    required this.timeSpent,
    required this.status,
    this.visitedPages,
    this.notes,
    this.lastContacted,
    required this.verified,
    required this.returningVisitor,
    required this.visitCount,
    this.otpRaw,
    this.passcodeRaw,
    required this.isRegistered,
    this.isRead = false,
    required this.createdAt,
    this.updatedAt,
    this.isPro = false,
    this.browserFingerprint,
    this.sessions,
    this.visitedPagesList,
    this.investorPreferences,
    this.whatsappSentCount = 0,
    this.whatsappStatus,
    this.whatsappErrorMessage,
    this.whatsappLogs,
  });

  factory Lead.fromJson(Map<String, dynamic> json) {
    List<String>? pages;
    if (json['visitedPages'] is List) {
      pages = List<String>.from(json['visitedPages']);
    }

    Map<String, dynamic>? preferences;
    final rawPrefs = json['investor_preferences'] ?? json['investorPreferences'];
    if (rawPrefs is Map) {
      preferences = Map<String, dynamic>.from(rawPrefs);
    } else if (rawPrefs is String && rawPrefs.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(rawPrefs);
        if (decoded is Map) {
          preferences = Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}
    }

    final rawLogs = json['whatsappLogs'] ?? json['whatsapp_logs'];
    final logs = rawLogs is List ? rawLogs : null;
    final latestLog = (logs != null && logs.isNotEmpty && logs.first is Map)
        ? Map<String, dynamic>.from(logs.first as Map)
        : null;

    final sentCount = json['whatsapp_sent_count'] is num
        ? (json['whatsapp_sent_count'] as num).toInt()
        : (int.tryParse(json['whatsapp_sent_count']?.toString() ?? '0') ?? 0);

    String? waStatus = json['whatsapp_status']?.toString() ??
        json['last_whatsapp_status']?.toString() ??
        latestLog?['status']?.toString();
    if ((waStatus == null || waStatus.isEmpty) && sentCount > 0) {
      waStatus = 'sent';
    }

    final waError = json['whatsapp_error_message']?.toString() ??
        latestLog?['error_message']?.toString();

    final parsedUserId = json['user_id'] is int
        ? json['user_id'] as int
        : int.tryParse(json['user_id']?.toString() ?? '');

    return Lead(
      id: json['id'] is int
          ? json['id']
          : (int.tryParse(json['id']?.toString() ?? '0') ?? 0),
      userId: parsedUserId,
      name: json['name']?.toString() ?? 'Unknown',
      phone: json['phone']?.toString() ?? '',
      email: json['email']?.toString(),
      source: json['source']?.toString() ?? 'Website',
      timeSpent: (json['totalTimeSpent'] is num
          ? (json['totalTimeSpent'] as num).toInt()
          : (json['timeSpent'] is num
              ? (json['timeSpent'] as num).toInt()
              : (int.tryParse(
                    json['totalTimeSpent']?.toString() ??
                        json['timeSpent']?.toString() ??
                        '0',
                  ) ??
                  0))),
      status: json['status']?.toString() ?? 'New',
      visitedPages: json['visited_pages']?.toString(),
      notes: json['notes']?.toString(),
      lastContacted: json['last_contacted'] != null
          ? DateTime.tryParse(json['last_contacted'].toString())
          : null,
      verified: _asBool(json['verified']),
      returningVisitor: _asBool(json['returning_visitor']),
      visitCount: json['visit_count'] is num
          ? (json['visit_count'] as num).toInt()
          : (int.tryParse(json['visit_count']?.toString() ?? '1') ?? 1),
      otpRaw: json['otp_raw']?.toString(),
      passcodeRaw: json['passcode_raw']?.toString(),
      isRegistered: _asBool(json['is_registered']),
      isRead: _asBool(json['isRead']),
      createdAt: json['createdAt'] != null
          ? (DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now())
          : DateTime.now(),
      updatedAt: (json['updatedAt'] ?? json['last_visit'] ?? json['lastSeenAt']) != null
          ? DateTime.tryParse(
              (json['updatedAt'] ?? json['last_visit'] ?? json['lastSeenAt']).toString(),
            )
          : null,
      isPro: _asBool(json['is_pro']),
      browserFingerprint: json['browserFingerprint']?.toString(),
      sessions: json['sessions'] is List ? json['sessions'] : null,
      visitedPagesList: pages,
      investorPreferences: preferences,
      whatsappSentCount: sentCount,
      whatsappStatus: waStatus,
      whatsappErrorMessage: waError,
      whatsappLogs: logs,
    );
  }

  static bool _asBool(dynamic value, {bool fallback = false}) {
    if (value == null) return fallback;
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final normalized = value.toLowerCase().trim();
      if (normalized == 'true' || normalized == '1') return true;
      if (normalized == 'false' || normalized == '0') return false;
    }
    return fallback;
  }

  factory Lead.fromLocalMap(Map<String, dynamic> map) {
    return Lead(
      id: map['id'] is int
          ? map['id']
          : (int.tryParse(map['id']?.toString() ?? '0') ?? 0),
      userId: int.tryParse(map['user_id']?.toString() ?? ''),
      name: map['name']?.toString() ?? 'Unknown',
      phone: map['phone']?.toString() ?? '',
      source: map['source']?.toString() ?? 'Push',
      timeSpent: 0,
      status: map['status']?.toString() ?? 'New',
      verified: true,
      returningVisitor: false,
      visitCount: 1,
      isRegistered: false,
      isRead: false,
      createdAt: map['createdAt'] != null
          ? (DateTime.tryParse(map['createdAt'].toString()) ?? DateTime.now())
          : DateTime.now(),
    );
  }

  static List<Lead> fromList(List<dynamic> list) {
    return list.map((item) => Lead.fromJson(item)).toList();
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      if (userId != null) 'user_id': userId,
      'name': name,
      'phone': phone,
      'email': email,
      'source': source,
      'timeSpent': timeSpent,
      'status': status,
      'visited_pages': visitedPages,
      'notes': notes,
      'last_contacted': lastContacted?.toIso8601String(),
      'verified': verified,
      'returning_visitor': returningVisitor,
      'visit_count': visitCount,
      'otp_raw': otpRaw,
      'passcode_raw': passcodeRaw,
      'is_registered': isRegistered,
      'isRead': isRead,
      'createdAt': createdAt.toIso8601String(),
      if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
      'is_pro': isPro,
      'browserFingerprint': browserFingerprint,
      'sessions': sessions,
      'visitedPages': visitedPagesList,
      if (investorPreferences != null)
        'investor_preferences': investorPreferences,
      'whatsapp_sent_count': whatsappSentCount,
      if (whatsappStatus != null) 'whatsapp_status': whatsappStatus,
      if (whatsappErrorMessage != null)
        'whatsapp_error_message': whatsappErrorMessage,
      if (whatsappLogs != null) 'whatsappLogs': whatsappLogs,
    };
  }
}
