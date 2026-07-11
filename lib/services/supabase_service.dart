import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/constants/config.dart';
import '../models/case_model.dart';
import '../models/evidence_model.dart';
import '../models/user_model.dart';

class SupabaseService {
  SupabaseService._();
  static final SupabaseService instance = SupabaseService._();

  SupabaseClient get _client => Supabase.instance.client;

  // ─── Auth ─────────────────────────────────────────────────────────────────

  Future<UserModel?> signIn(String email, String password) async {
    final res = await _client.auth.signInWithPassword(
      email: email, password: password);
    final user = res.user;
    if (user == null) return null;
    return UserModel.fromSupabaseMetadata(
        user.id, user.email ?? email, user.userMetadata);
  }

  Future<void> signOut() => _client.auth.signOut();

  UserModel? currentUser() {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    return UserModel.fromSupabaseMetadata(
        user.id, user.email ?? '', user.userMetadata);
  }

  bool get isAuthenticated => _client.auth.currentUser != null;

  // ─── Cases ────────────────────────────────────────────────────────────────

  Future<List<CaseModel>> fetchCases({
    int page = 0,
    int pageSize = AppConfig.paginationPageSize,
  }) async {
    final from = page * pageSize;
    final to   = from + pageSize - 1;
    final res  = await _client
        .from(AppConfig.casesTable)
        .select()
        .order('created_at', ascending: false)
        .range(from, to);
    return (res as List)
        .map((e) => CaseModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<CaseModel?> fetchCaseById(String caseId) async {
    final res = await _client
        .from(AppConfig.casesTable)
        .select()
        .eq('case_id', caseId)
        .maybeSingle();
    if (res == null) return null;
    return CaseModel.fromJson(res);
  }

  Future<String> createCase(Map<String, dynamic> data) async {
    final res = await _client
        .from(AppConfig.casesTable)
        .insert(data)
        .select('case_id')
        .single();
    return res['case_id'] as String;
  }

  /// Update specific fields of a case (e.g. updated_at after new evidence)
  Future<void> updateCase(String caseId, Map<String, dynamic> data) async {
    await _client
        .from(AppConfig.casesTable)
        .update(data)
        .eq('case_id', caseId);
  }

  // ─── Evidence ─────────────────────────────────────────────────────────────

  Future<List<EvidenceModel>> fetchLatestEvidence() async {
    final res = await _client
        .from(AppConfig.evidenceTable)
        .select()
        .eq('is_public', true)
        .order('created_at', ascending: false)
        .limit(AppConfig.latestEvidenceLimit);
    return (res as List)
        .map((e) => EvidenceModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<EvidenceModel>> fetchEvidenceByCase(String caseId) async {
    final res = await _client
        .from(AppConfig.evidenceTable)
        .select()
        .eq('case_id', caseId)
        .order('created_at', ascending: true); // oldest first for timeline
    return (res as List)
        .map((e) => EvidenceModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }


  Future<List<EvidenceModel>> fetchEvidenceByOfficer(
      String officerName, {int limit = 5}) async {
    final res = await _client
        .from(AppConfig.evidenceTable)
        .select()
        .eq('officer_uploader', officerName)
        .order('created_at', ascending: false)
        .limit(limit);
    return (res as List)
        .map((e) => EvidenceModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<EvidenceModel?> fetchEvidenceById(String evidenceId) async {
    final res = await _client
        .from(AppConfig.evidenceTable)
        .select()
        .eq('evidence_id', evidenceId)
        .maybeSingle();
    if (res == null) return null;
    return EvidenceModel.fromJson(res);
  }

  Future<void> insertEvidence(Map<String, dynamic> data) async {
    await _client.from(AppConfig.evidenceTable).insert(data);
  }

  // ─── Audit Logs ───────────────────────────────────────────────────────────

  Future<void> logAction({
    required String userId,
    required String action,
    String? caseId,
  }) async {
    await _client.from(AppConfig.auditLogsTable).insert({
      'user_id':   userId,
      'action':    action,
      'case_id':   caseId,
      'timestamp': DateTime.now().toUtc().toIso8601String(),
    });
  }
}