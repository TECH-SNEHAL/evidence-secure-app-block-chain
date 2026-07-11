import 'dart:io';
import 'package:uuid/uuid.dart';
import '../models/evidence_model.dart';
import '../models/user_model.dart';
import '../services/supabase_service.dart';
import '../services/ipfs_service.dart';
import '../services/hash_service.dart';
import '../services/blockchain_service.dart';
import '../services/location_service.dart';
import '../core/constants/config.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Evidence Upload Request
// Contains all fields needed for one evidence upload.
// Police officer never needs to provide a private key —
// AppConfig.deployerPrivateKey is used automatically in the background.
// ─────────────────────────────────────────────────────────────────────────────

class EvidenceUploadRequest {
  // File
  final File   file;
  final String fileName;

  // Case information
  final String caseId;
  final String caseTitle;
  final String crimeType;
  final String station;
  final String courtRef;

  // Evidence information
  final String description;
  final String evidenceType;

  // Officer (from Supabase auth metadata)
  final UserModel officer;

  EvidenceUploadRequest({
    required this.file,
    required this.fileName,
    required this.caseId,
    required this.caseTitle,
    required this.crimeType,
    required this.station,
    required this.courtRef,
    required this.description,
    required this.evidenceType,
    required this.officer,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// Evidence Repository
// Orchestrates the full evidence lifecycle:
//   Upload   → hash → IPFS → blockchain → Supabase → audit log
//   Verify   → download from IPFS → rehash → compare DB + blockchain
//   Fetch    → from Supabase with UTC-aware timestamps
// ─────────────────────────────────────────────────────────────────────────────

class EvidenceRepository {
  EvidenceRepository._();
  static final EvidenceRepository instance = EvidenceRepository._();

  final _svc        = SupabaseService.instance;
  final _ipfs       = IpfsService.instance;
  final _hash       = HashService.instance;
  final _blockchain = BlockchainService.instance;
  final _location   = LocationService.instance;
  final _uuid       = const Uuid();

  // ─── Fetch ──────────────────────────────────────────────────────────────────

  /// Fetch latest 10 public evidences for Home screen.
  Future<List<EvidenceModel>> getLatestEvidence() =>
      _svc.fetchLatestEvidence();

  /// Fetch all evidences for a specific case (ordered oldest → newest).
  Future<List<EvidenceModel>> getEvidenceByCase(String caseId) =>
      _svc.fetchEvidenceByCase(caseId);

  /// Group a flat evidence list by caseId → used on Home screen.
  Map<String, List<EvidenceModel>> groupByCase(
      List<EvidenceModel> evidences) {
    final Map<String, List<EvidenceModel>> grouped = {};
    for (final e in evidences) {
      grouped.putIfAbsent(e.caseId, () => []).add(e);
    }
    return grouped;
  }

  // ─── Upload ─────────────────────────────────────────────────────────────────

  /// Full evidence upload pipeline:
  ///
  /// 1. Ensure case exists in Supabase (create new OR update updated_at)
  /// 2. Compute SHA-256 hash of the file
  /// 3. Upload file to Pinata IPFS → receive CID
  /// 4. Record (caseId, cid, hash) on Ethereum Sepolia blockchain
  ///    using the single deployer private key from AppConfig — officer
  ///    never knows about this step
  /// 5. Get GPS coordinates for chain of custody
  /// 6. Save all metadata to Supabase evidence table
  /// 7. Write audit log entry
  ///
  /// Returns the saved EvidenceModel with all fields populated.
  Future<EvidenceModel> uploadEvidence(EvidenceUploadRequest req) async {

    // ── Step 1: Ensure case exists ────────────────────────────────────────────
    // If case already exists → update updated_at timestamp
    // If case does not exist → create new case row
    await _ensureCaseExists(
      caseId:      req.caseId,
      title:       req.caseTitle,
      crimeType:   req.crimeType,
      station:     req.station,
      courtRef:    req.courtRef,
      leadOfficer: req.officer.name,
    );

    // ── Step 2: SHA-256 hash ──────────────────────────────────────────────────
    // Computed locally from raw file bytes before upload.
    // This becomes the tamper-detection fingerprint.
    final fileHash = await _hash.hashFile(req.file);

    // ── Step 3: Upload to Pinata IPFS ─────────────────────────────────────────
    // File is stored on IPFS. Returns a CID (Content Identifier).
    // CID is permanent and content-addressed — same file = same CID.
    final cid = await _ipfs.uploadFile(
      file:     req.file,
      fileName: req.fileName,
      metadata: {
        'name': req.fileName,
        'keyvalues': {
          'caseId':  req.caseId,
          'officer': req.officer.name,
          'hash':    fileHash,
        },
      },
    );

    // ── Step 4: Record on Ethereum Sepolia blockchain ─────────────────────────
    // Stores (caseId, cid, hash) permanently on-chain.
    // Uses YOUR one deployer private key from AppConfig automatically.
    // Police officers never see, enter, or know about this key.
    // Blockchain failure is non-fatal — evidence still saved to DB.
    // tx_hash will be empty string if blockchain call fails.
    String txHash = '';
    try {
      txHash = await _blockchain.storeEvidence(
        privateKey: AppConfig.deployerPrivateKey,
        caseId:     req.caseId,
        cid:        cid,
        hash:       fileHash,
        isPublic:   false,
      );
    } catch (blockchainError) {
      // Non-fatal — continue upload. tx_hash stays empty.
      // Officer can still verify against Supabase hash.
      txHash = '';
    }

    // ── Step 5: GPS location ──────────────────────────────────────────────────
    // Captured at time of upload for chain of custody record.
    final gps = await _location.getCurrentLocationString();

    // ── Step 6: Save to Supabase ──────────────────────────────────────────────
    // Store all evidence metadata in the evidence table.
    // Timestamp stored as UTC ISO string.
    final evidenceId = _uuid.v4();
    final now        = DateTime.now().toUtc();

    final data = {
      'evidence_id':      evidenceId,
      'case_id':          req.caseId,
      'file_type':        req.evidenceType,
      'description':      req.description,
      'officer_uploader': req.officer.name,
      'timestamp':        now.toIso8601String(),
      'gps_location':     gps,
      'device_id':        req.officer.id,
      'hash':             fileHash,
      'cid':              cid,
      'tx_hash':          txHash,
      'is_public':        false,
      'created_at':       now.toIso8601String(),
    };

    await _svc.insertEvidence(data);

    // ── Step 7: Audit log ─────────────────────────────────────────────────────
    // Record who uploaded what and when for admin audit trail.
    await _svc.logAction(
      userId: req.officer.id,
      action: 'upload_evidence',
      caseId: req.caseId,
    );

    // Return populated EvidenceModel (timestamps converted to local time)
    return EvidenceModel(
      evidenceId:      evidenceId,
      caseId:          req.caseId,
      fileType:        req.evidenceType,
      description:     req.description,
      officerUploader: req.officer.name,
      timestamp:       now.toLocal(),
      gpsLocation:     gps,
      deviceId:        req.officer.id,
      hash:            fileHash,
      cid:             cid,
      txHash:          txHash,
      isPublic:        false,
      createdAt:       now.toLocal(),
    );
  }

  // ─── Ensure Case Exists ──────────────────────────────────────────────────────

  /// Checks if a case exists in Supabase.
  ///
  /// If YES  → updates updated_at to now (so Last Updated reflects latest upload)
  /// If NO   → creates the case row with all metadata from the upload form
  Future<void> _ensureCaseExists({
    required String caseId,
    required String title,
    required String crimeType,
    required String station,
    required String courtRef,
    required String leadOfficer,
  }) async {
    final existing = await _svc.fetchCaseById(caseId);
    final now      = DateTime.now().toUtc().toIso8601String();

    if (existing != null) {
      // Case already exists → just update the Last Updated timestamp
      await _svc.updateCase(caseId, {'updated_at': now});
    } else {
      // New case → create it
      await _svc.createCase({
        'case_id':      caseId,
        'title':        title.isEmpty ? 'Case $caseId' : title,
        'crime_type':   crimeType,
        'station':      station,
        'lead_officer': leadOfficer,
        'court_ref':    courtRef,
        'status':       'open',
        'created_at':   now,
        'updated_at':   now,
      });
    }
  }

  // ─── Verify Evidence Integrity ───────────────────────────────────────────────

  /// Verifies whether an evidence file has been tampered with.
  ///
  /// Steps:
  /// 1. Download the file from IPFS using its CID
  /// 2. Recompute SHA-256 hash of downloaded bytes
  /// 3. Compare computed hash against Supabase stored hash (DB check)
  /// 4. Compare computed hash against blockchain stored hash (immutable check)
  ///
  /// Result:
  ///   SAFE    → both hashes match → file is intact
  ///   TAMPERED → any mismatch    → file has been modified
  Future<VerificationResult> verifyEvidence(EvidenceModel evidence) async {
    try {
      // 1. Download raw file bytes from IPFS (into memory only, not saved to device)
      final bytes = await _ipfs.downloadFile(evidence.cid);

      // 2. Recompute SHA-256 from downloaded bytes
      final computedHash = _hash.hashBytes(bytes);

      // 3. Compare with Supabase database hash
      final dbMatch = computedHash.toLowerCase() ==
          evidence.hash.toLowerCase();

      // 4. Compare with blockchain hash (if tx was recorded)
      bool    blockchainMatch = false;
      String? onChainHash;

      if (evidence.hasCid) {
        onChainHash = await _blockchain.getHashForCid(evidence.cid);
        if (onChainHash != null && onChainHash.isNotEmpty) {
          blockchainMatch = computedHash.toLowerCase() ==
              onChainHash.toLowerCase();
        }
      }

      return VerificationResult(
        isSafe:              dbMatch,
        dbHashMatch:         dbMatch,
        blockchainHashMatch: blockchainMatch,
        computedHash:        computedHash,
        storedHash:          evidence.hash,
        onChainHash:         onChainHash,
      );
    } catch (e) {
      // Verification failed (network error, IPFS unavailable, etc.)
      return VerificationResult(
        isSafe:              false,
        dbHashMatch:         false,
        blockchainHashMatch: false,
        computedHash:        '',
        storedHash:          evidence.hash,
        onChainHash:         null,
        error:               e.toString(),
      );
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Verification Result
// Holds the outcome of an integrity check.
// ─────────────────────────────────────────────────────────────────────────────

class VerificationResult {
  /// True only if DB hash matches. The primary integrity signal.
  final bool isSafe;

  /// Whether computed hash matches the hash stored in Supabase.
  final bool dbHashMatch;

  /// Whether computed hash matches the hash stored on Ethereum blockchain.
  final bool blockchainHashMatch;

  /// SHA-256 hash freshly computed from the downloaded IPFS file.
  final String computedHash;

  /// SHA-256 hash stored in Supabase at upload time.
  final String storedHash;

  /// SHA-256 hash retrieved from the blockchain (null if not recorded).
  final String? onChainHash;

  /// Error message if verification failed due to exception.
  final String? error;

  VerificationResult({
    required this.isSafe,
    required this.dbHashMatch,
    required this.blockchainHashMatch,
    required this.computedHash,
    required this.storedHash,
    this.onChainHash,
    this.error,
  });

  bool get hasError => error != null && error!.isNotEmpty;
}