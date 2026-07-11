// class EvidenceModel {
//   final String evidenceId;
//   final String caseId;
//   final String fileType;
//   final String description;
//   final String officerUploader;
//   final DateTime timestamp;
//   final String gpsLocation;
//   final String deviceId;
//   final String hash;
//   final String cid;
//   final String txHash;
//   final bool isPublic;
//   final DateTime createdAt;

//   const EvidenceModel({
//     required this.evidenceId,
//     required this.caseId,
//     required this.fileType,
//     required this.description,
//     required this.officerUploader,
//     required this.timestamp,
//     required this.gpsLocation,
//     required this.deviceId,
//     required this.hash,
//     required this.cid,
//     required this.txHash,
//     required this.isPublic,
//     required this.createdAt,
//   });

//   factory EvidenceModel.fromJson(Map<String, dynamic> json) {
//     return EvidenceModel(
//       evidenceId: json['evidence_id'] as String,
//       caseId: json['case_id'] as String,
//       fileType: json['file_type'] as String? ?? '',
//       description: json['description'] as String? ?? '',
//       officerUploader: json['officer_uploader'] as String? ?? '',
//       timestamp: DateTime.parse(
//           json['timestamp'] as String? ?? json['created_at'] as String),
//       gpsLocation: json['gps_location'] as String? ?? '',
//       deviceId: json['device_id'] as String? ?? '',
//       hash: json['hash'] as String? ?? '',
//       cid: json['cid'] as String? ?? '',
//       txHash: json['tx_hash'] as String? ?? '',
//       isPublic: json['is_public'] as bool? ?? false,
//       createdAt: DateTime.parse(json['created_at'] as String),
//     );
//   }

//   Map<String, dynamic> toJson() => {
//         'evidence_id': evidenceId,
//         'case_id': caseId,
//         'file_type': fileType,
//         'description': description,
//         'officer_uploader': officerUploader,
//         'timestamp': timestamp.toIso8601String(),
//         'gps_location': gpsLocation,
//         'device_id': deviceId,
//         'hash': hash,
//         'cid': cid,
//         'tx_hash': txHash,
//         'is_public': isPublic,
//         'created_at': createdAt.toIso8601String(),
//       };

//   String get ipfsUrl =>
//       'https://beige-giant-albatross-573.mypinata.cloud/ipfs/$cid';

//   bool get hasCid => cid.isNotEmpty;
//   bool get hasTxHash => txHash.isNotEmpty;
// }

class EvidenceModel {
  final String evidenceId;
  final String caseId;
  final String fileType;
  final String description;
  final String officerUploader;
  final DateTime timestamp;
  final String gpsLocation;
  final String deviceId;
  final String hash;
  final String cid;
  final String txHash;
  final bool isPublic;
  final DateTime createdAt;

  const EvidenceModel({
    required this.evidenceId,
    required this.caseId,
    required this.fileType,
    required this.description,
    required this.officerUploader,
    required this.timestamp,
    required this.gpsLocation,
    required this.deviceId,
    required this.hash,
    required this.cid,
    required this.txHash,
    required this.isPublic,
    required this.createdAt,
  });

  // ── Safe UTC-aware parser ───────────────────────────────────────────────────
  // Supabase returns timestamps like "2026-03-18 15:22:37.919375+00"
  // We must parse as UTC then convert to local for display.
  static DateTime _parseUtc(String raw) {
    // Normalise Supabase format: replace space with T, ensure Z suffix
    String s = raw.trim();
    // "2026-03-18 15:22:37.919375+00" → "2026-03-18T15:22:37.919375+00:00"
    s = s.replaceFirst(' ', 'T');
    // If ends with +00 (without minutes) append :00
    if (RegExp(r'\+00$').hasMatch(s)) s = '${s}:00';
    // If no timezone info at all, assume UTC
    if (!s.contains('+') && !s.endsWith('Z')) s = '${s}Z';
    return DateTime.parse(s).toLocal();
  }

  factory EvidenceModel.fromJson(Map<String, dynamic> json) {
    final rawTs = json['timestamp'] as String?
        ?? json['created_at'] as String;
    final rawCa = json['created_at'] as String;

    return EvidenceModel(
      evidenceId:      json['evidence_id']      as String,
      caseId:          json['case_id']           as String,
      fileType:        json['file_type']         as String? ?? '',
      description:     json['description']       as String? ?? '',
      officerUploader: json['officer_uploader']  as String? ?? '',
      timestamp:       _parseUtc(rawTs),
      gpsLocation:     json['gps_location']      as String? ?? '',
      deviceId:        json['device_id']         as String? ?? '',
      hash:            json['hash']              as String? ?? '',
      cid:             json['cid']               as String? ?? '',
      txHash:          json['tx_hash']           as String? ?? '',
      isPublic:        json['is_public']         as bool?   ?? false,
      createdAt:       _parseUtc(rawCa),
    );
  }

  Map<String, dynamic> toJson() => {
    'evidence_id':      evidenceId,
    'case_id':          caseId,
    'file_type':        fileType,
    'description':      description,
    'officer_uploader': officerUploader,
    'timestamp':        timestamp.toUtc().toIso8601String(),
    'gps_location':     gpsLocation,
    'device_id':        deviceId,
    'hash':             hash,
    'cid':              cid,
    'tx_hash':          txHash,
    'is_public':        isPublic,
    'created_at':       createdAt.toUtc().toIso8601String(),
  };

  String get ipfsUrl =>
      'https://beige-giant-albatross-573.mypinata.cloud/ipfs/$cid';

  bool get hasCid    => cid.isNotEmpty;
  bool get hasTxHash => txHash.isNotEmpty;
}