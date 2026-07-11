// import 'dart:io';
// import 'package:flutter/foundation.dart';
// import '../models/evidence_model.dart';
// import '../models/user_model.dart';
// import '../repositories/evidence_repository.dart';

// enum UploadStatus { idle, uploading, success, error }

// class EvidenceProvider extends ChangeNotifier {
//   final _repo = EvidenceRepository.instance;

//   // ─── Latest Evidence (Home) ───────────────────────────────────────────────
//   List<EvidenceModel> _latestEvidence = [];
//   Map<String, List<EvidenceModel>> _grouped = {};
//   bool _homeLoading = false;
//   String? _homeError;

//   List<EvidenceModel> get latestEvidence => _latestEvidence;
//   Map<String, List<EvidenceModel>> get grouped => _grouped;
//   bool get homeLoading => _homeLoading;
//   String? get homeError => _homeError;

//   Future<void> loadLatestEvidence() async {
//     _homeLoading = true;
//     _homeError = null;
//     notifyListeners();
//     try {
//       _latestEvidence = await _repo.getLatestEvidence();
//       _grouped = _repo.groupByCase(_latestEvidence);
//     } catch (e) {
//       _homeError = e.toString();
//     } finally {
//       _homeLoading = false;
//       notifyListeners();
//     }
//   }

//   // ─── Evidence by Case ─────────────────────────────────────────────────────
//   List<EvidenceModel> _caseEvidence = [];
//   bool _caseLoading = false;

//   List<EvidenceModel> get caseEvidence => _caseEvidence;
//   bool get caseLoading => _caseLoading;

//   Future<void> loadEvidenceForCase(String caseId) async {
//     _caseLoading = true;
//     notifyListeners();
//     try {
//       _caseEvidence = await _repo.getEvidenceByCase(caseId);
//     } catch (_) {
//     } finally {
//       _caseLoading = false;
//       notifyListeners();
//     }
//   }

//   // ─── Upload ───────────────────────────────────────────────────────────────
//   UploadStatus _uploadStatus = UploadStatus.idle;
//   String? _uploadError;
//   EvidenceModel? _lastUploaded;
//   double _uploadProgress = 0;

//   UploadStatus get uploadStatus => _uploadStatus;
//   String? get uploadError => _uploadError;
//   EvidenceModel? get lastUploaded => _lastUploaded;
//   double get uploadProgress => _uploadProgress;

//   /// Police officer calls this — NO private key needed.
//   /// The app uses the deployer key from AppConfig automatically.
//   Future<bool> uploadEvidence({
//     required File file,
//     required String fileName,
//     required String caseId,
//     required String description,
//     required String evidenceType,
//     required UserModel officer,
//   }) async {
//     _uploadStatus = UploadStatus.uploading;
//     _uploadError = null;
//     _uploadProgress = 0.0;
//     notifyListeners();

//     try {
//       // Stage 1 — hashing
//       _uploadProgress = 0.1;
//       notifyListeners();

//       final req = EvidenceUploadRequest(
//         file:          file,
//         fileName:      fileName,
//         caseId:        caseId,
//         description:   description,
//         evidenceType:  evidenceType,
//         officer:       officer,
//       );

//       // Stage 2 — uploading to IPFS
//       _uploadProgress = 0.3;
//       notifyListeners();

//       final evidence = await _repo.uploadEvidence(req);

//       // Stage 3 — done
//       _uploadProgress = 1.0;
//       _lastUploaded = evidence;
//       _uploadStatus = UploadStatus.success;
//       notifyListeners();
//       return true;
//     } catch (e) {
//       _uploadError = e.toString().replaceAll('Exception: ', '');
//       _uploadStatus = UploadStatus.error;
//       notifyListeners();
//       return false;
//     }
//   }

//   void resetUpload() {
//     _uploadStatus = UploadStatus.idle;
//     _uploadError = null;
//     _lastUploaded = null;
//     _uploadProgress = 0;
//     notifyListeners();
//   }

//   // ─── Verification ─────────────────────────────────────────────────────────
//   VerificationResult? _lastVerification;
//   bool _verifying = false;
//   String? _verifyError;

//   VerificationResult? get lastVerification => _lastVerification;
//   bool get verifying => _verifying;
//   String? get verifyError => _verifyError;

//   Future<void> verifyEvidence(EvidenceModel evidence) async {
//     _verifying = true;
//     _verifyError = null;
//     _lastVerification = null;
//     notifyListeners();
//     try {
//       _lastVerification = await _repo.verifyEvidence(evidence);
//     } catch (e) {
//       _verifyError = e.toString();
//     } finally {
//       _verifying = false;
//       notifyListeners();
//     }
//   }

//   void resetVerification() {
//     _lastVerification = null;
//     _verifyError = null;
//     notifyListeners();
//   }
// }

import 'dart:io';
import 'package:flutter/foundation.dart';
import '../models/evidence_model.dart';
import '../models/user_model.dart';
import '../repositories/evidence_repository.dart';

enum UploadStatus { idle, uploading, success, error }

class EvidenceProvider extends ChangeNotifier {
  final _repo = EvidenceRepository.instance;

  // ───────────────── Latest Evidence (Home) ─────────────────

  List<EvidenceModel> _latestEvidence = [];
  Map<String, List<EvidenceModel>> _grouped = {};
  bool _homeLoading = false;
  String? _homeError;

  List<EvidenceModel> get latestEvidence => _latestEvidence;
  Map<String, List<EvidenceModel>> get grouped => _grouped;
  bool get homeLoading => _homeLoading;
  String? get homeError => _homeError;

  Future<void> loadLatestEvidence() async {
    _homeLoading = true;
    _homeError = null;
    notifyListeners();

    try {
      _latestEvidence = await _repo.getLatestEvidence();
      _grouped = _repo.groupByCase(_latestEvidence);
    } catch (e) {
      _homeError = e.toString();
    } finally {
      _homeLoading = false;
      notifyListeners();
    }
  }

  // ───────────────── Evidence By Case ─────────────────

  List<EvidenceModel> _caseEvidence = [];
  bool _caseLoading = false;

  List<EvidenceModel> get caseEvidence => _caseEvidence;
  bool get caseLoading => _caseLoading;

  Future<void> loadEvidenceForCase(String caseId) async {
    _caseLoading = true;
    notifyListeners();

    try {
      _caseEvidence = await _repo.getEvidenceByCase(caseId);
    } catch (_) {} finally {
      _caseLoading = false;
      notifyListeners();
    }
  }

  // ───────────────── Upload Evidence ─────────────────

  UploadStatus _uploadStatus = UploadStatus.idle;
  String? _uploadError;
  EvidenceModel? _lastUploaded;
  double _uploadProgress = 0;

  UploadStatus get uploadStatus => _uploadStatus;
  String? get uploadError => _uploadError;
  EvidenceModel? get lastUploaded => _lastUploaded;
  double get uploadProgress => _uploadProgress;

  Future<bool> uploadEvidence({
    required File file,
    required String fileName,
    required String caseId,
    required String caseTitle,
    required String crimeType,
    required String station,
    required String courtRef,
    required String description,
    required String evidenceType,
    required UserModel officer,
  }) async {
    _uploadStatus = UploadStatus.uploading;
    _uploadError = null;
    _uploadProgress = 0.0;
    notifyListeners();

    try {
      _uploadProgress = 0.1;
      notifyListeners();

      final req = EvidenceUploadRequest(
        file: file,
        fileName: fileName,
        caseId: caseId,
        caseTitle: caseTitle,
        crimeType: crimeType,
        station: station,
        courtRef: courtRef,
        description: description,
        evidenceType: evidenceType,
        officer: officer,
      );

      _uploadProgress = 0.3;
      notifyListeners();

      final evidence = await _repo.uploadEvidence(req);

      _uploadProgress = 1.0;
      _lastUploaded = evidence;
      _uploadStatus = UploadStatus.success;
      notifyListeners();

      return true;
    } catch (e) {
      _uploadError = e.toString().replaceAll('Exception: ', '');
      _uploadStatus = UploadStatus.error;
      notifyListeners();
      return false;
    }
  }

  void resetUpload() {
    _uploadStatus = UploadStatus.idle;
    _uploadError = null;
    _lastUploaded = null;
    _uploadProgress = 0;
    notifyListeners();
  }

  // ───────────────── Verification ─────────────────

  VerificationResult? _lastVerification;
  bool _verifying = false;
  String? _verifyError;

  VerificationResult? get lastVerification => _lastVerification;
  bool get verifying => _verifying;
  String? get verifyError => _verifyError;

  Future<void> verifyEvidence(EvidenceModel evidence) async {
    _verifying = true;
    _verifyError = null;
    _lastVerification = null;
    notifyListeners();

    try {
      _lastVerification = await _repo.verifyEvidence(evidence);
    } catch (e) {
      _verifyError = e.toString();
    } finally {
      _verifying = false;
      notifyListeners();
    }
  }

  void resetVerification() {
    _lastVerification = null;
    _verifyError = null;
    notifyListeners();
  }
}