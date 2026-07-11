import '../models/case_model.dart';
import '../services/supabase_service.dart';

class CaseRepository {
  CaseRepository._();
  static final CaseRepository instance = CaseRepository._();

  final _svc = SupabaseService.instance;

  Future<List<CaseModel>> getCases({int page = 0}) =>
      _svc.fetchCases(page: page);

  Future<CaseModel?> getCaseById(String caseId) =>
      _svc.fetchCaseById(caseId);

  Future<String> createCase({
    required String caseId,
    required String title,
    required String crimeType,
    required String station,
    required String leadOfficer,
    required String courtRef,
  }) async {
    final data = {
      'case_id': caseId,
      'title': title,
      'crime_type': crimeType,
      'station': station,
      'lead_officer': leadOfficer,
      'court_ref': courtRef,
      'status': 'open',
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    };
    return _svc.createCase(data);
  }
}