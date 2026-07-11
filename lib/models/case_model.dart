// class CaseModel {
//   final String caseId;
//   final String title;
//   final String crimeType;
//   final String station;
//   final String leadOfficer;
//   final String courtRef;
//   final String status;
//   final DateTime createdAt;
//   final DateTime updatedAt;

//   const CaseModel({
//     required this.caseId,
//     required this.title,
//     required this.crimeType,
//     required this.station,
//     required this.leadOfficer,
//     required this.courtRef,
//     required this.status,
//     required this.createdAt,
//     required this.updatedAt,
//   });

//   factory CaseModel.fromJson(Map<String, dynamic> json) {
//     return CaseModel(
//       caseId: json['case_id'] as String,
//       title: json['title'] as String? ?? '',
//       crimeType: json['crime_type'] as String? ?? '',
//       station: json['station'] as String? ?? '',
//       leadOfficer: json['lead_officer'] as String? ?? '',
//       courtRef: json['court_ref'] as String? ?? '',
//       status: json['status'] as String? ?? 'open',
//       createdAt: DateTime.parse(json['created_at'] as String),
//       updatedAt: DateTime.parse(json['updated_at'] as String),
//     );
//   }

//   Map<String, dynamic> toJson() => {
//         'case_id': caseId,
//         'title': title,
//         'crime_type': crimeType,
//         'station': station,
//         'lead_officer': leadOfficer,
//         'court_ref': courtRef,
//         'status': status,
//         'created_at': createdAt.toIso8601String(),
//         'updated_at': updatedAt.toIso8601String(),
//       };

//   CaseModel copyWith({
//     String? caseId,
//     String? title,
//     String? crimeType,
//     String? station,
//     String? leadOfficer,
//     String? courtRef,
//     String? status,
//     DateTime? createdAt,
//     DateTime? updatedAt,
//   }) {
//     return CaseModel(
//       caseId: caseId ?? this.caseId,
//       title: title ?? this.title,
//       crimeType: crimeType ?? this.crimeType,
//       station: station ?? this.station,
//       leadOfficer: leadOfficer ?? this.leadOfficer,
//       courtRef: courtRef ?? this.courtRef,
//       status: status ?? this.status,
//       createdAt: createdAt ?? this.createdAt,
//       updatedAt: updatedAt ?? this.updatedAt,
//     );
//   }
// }

class CaseModel {
  final String caseId;
  final String title;
  final String crimeType;
  final String station;
  final String leadOfficer;
  final String courtRef;
  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;

  const CaseModel({
    required this.caseId,
    required this.title,
    required this.crimeType,
    required this.station,
    required this.leadOfficer,
    required this.courtRef,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  // ── Safe UTC-aware parser (same logic as EvidenceModel) ───────────────────
  static DateTime _parseUtc(String raw) {
    String s = raw.trim().replaceFirst(' ', 'T');
    if (RegExp(r'\+00$').hasMatch(s)) s = '${s}:00';
    if (!s.contains('+') && !s.endsWith('Z')) s = '${s}Z';
    return DateTime.parse(s).toLocal();
  }

  factory CaseModel.fromJson(Map<String, dynamic> json) {
    return CaseModel(
      caseId:      json['case_id']      as String,
      title:       json['title']        as String? ?? '',
      crimeType:   json['crime_type']   as String? ?? '',
      station:     json['station']      as String? ?? '',
      leadOfficer: json['lead_officer'] as String? ?? '',
      courtRef:    json['court_ref']    as String? ?? '',
      status:      json['status']       as String? ?? 'open',
      createdAt:   _parseUtc(json['created_at'] as String),
      updatedAt:   _parseUtc(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
    'case_id':      caseId,
    'title':        title,
    'crime_type':   crimeType,
    'station':      station,
    'lead_officer': leadOfficer,
    'court_ref':    courtRef,
    'status':       status,
    'created_at':   createdAt.toUtc().toIso8601String(),
    'updated_at':   updatedAt.toUtc().toIso8601String(),
  };

  CaseModel copyWith({
    String? title, String? crimeType, String? station,
    String? leadOfficer, String? courtRef, String? status,
    DateTime? createdAt, DateTime? updatedAt,
  }) {
    return CaseModel(
      caseId:      caseId,
      title:       title      ?? this.title,
      crimeType:   crimeType  ?? this.crimeType,
      station:     station    ?? this.station,
      leadOfficer: leadOfficer ?? this.leadOfficer,
      courtRef:    courtRef   ?? this.courtRef,
      status:      status     ?? this.status,
      createdAt:   createdAt  ?? this.createdAt,
      updatedAt:   updatedAt  ?? this.updatedAt,
    );
  }
}