import 'package:flutter/foundation.dart';
import '../models/case_model.dart';
import '../repositories/case_repository.dart';

class CaseProvider extends ChangeNotifier {
  final _repo = CaseRepository.instance;

  List<CaseModel> _cases = [];
  bool _loading = false;
  bool _hasMore = true;
  int _page = 0;
  String? _error;

  List<CaseModel> get cases => _cases;
  bool get loading => _loading;
  bool get hasMore => _hasMore;
  String? get error => _error;

  Future<void> loadCases({bool refresh = false}) async {
    if (_loading) return;
    if (refresh) {
      _page = 0;
      _cases = [];
      _hasMore = true;
    }
    if (!_hasMore) return;

    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final fetched = await _repo.getCases(page: _page);
      _cases = [..._cases, ...fetched];
      _hasMore = fetched.length == 20;
      _page++;
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<CaseModel?> getCaseById(String caseId) =>
      _repo.getCaseById(caseId);
}