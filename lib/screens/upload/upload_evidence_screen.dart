import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/evidence_provider.dart';
import '../../core/utils/utils.dart';
import '../../services/location_service.dart';
import '../../services/supabase_service.dart';
import '../../models/case_model.dart';

// ─── Govt Color Palette ───────────────────────────────────────────────────────
class _G {
  static const navy       = Color(0xFF0D2137);
  static const navyLight  = Color(0xFF1A3C6E);
  static const gold       = Color(0xFFC8A951);
  static const surface    = Color(0xFFF4F6FA);
  static const cardBg     = Color(0xFFFFFFFF);
  static const borderGrey = Color(0xFFDDE3EE);
  static const textDark   = Color(0xFF0D2137);
  static const textMid    = Color(0xFF4A5568);
  static const textLight  = Color(0xFF1E497D);
  static const success    = Color(0xFF1B7A3E);
  static const error      = Color(0xFFB91C1C);
  static const warning    = Color(0xFFB45309);
  static const skip       = Color(0xFF6B7280);
  static const imageColor = Color(0xFF1D4ED8);
  static const videoColor = Color(0xFF7C3AED);
  static const audioColor = Color(0xFFB45309);
  static const docColor   = Color(0xFF0F766E);
  static const otherColor = Color(0xFF374151);
}

// ─── Selected File Model ──────────────────────────────────────────────────────
class _SelectedFile {
  final File   file;
  final String fileName;
  final String fileType;
  String       description;

  _SelectedFile({
    required this.file,
    required this.fileName,
    required this.fileType,
    this.description = '',
  });

  String get sizeLabel {
    final kb = file.lengthSync() / 1024;
    return kb > 1024
        ? '${(kb / 1024).toStringAsFixed(1)} MB'
        : '${kb.toStringAsFixed(1)} KB';
  }

  IconData get icon {
    switch (fileType) {
      case 'image':    return Icons.image_rounded;
      case 'video':    return Icons.videocam_rounded;
      case 'audio':    return Icons.audiotrack_rounded;
      case 'document': return Icons.description_rounded;
      default:         return Icons.attach_file_rounded;
    }
  }

  Color get color {
    switch (fileType) {
      case 'image':    return _G.imageColor;
      case 'video':    return _G.videoColor;
      case 'audio':    return _G.audioColor;
      case 'document': return _G.docColor;
      default:         return _G.otherColor;
    }
  }

  String get typeLabel => fileType[0].toUpperCase() + fileType.substring(1);
}

// ─── Upload Result ────────────────────────────────────────────────────────────
enum _ResultStatus { success, skipped, failed }

class _UploadResult {
  final String        fileName;
  final _ResultStatus status;
  final String?       reason;
  _UploadResult({required this.fileName, required this.status, this.reason});
}

// ─── Case lookup state ────────────────────────────────────────────────────────
enum _CaseLookupState { idle, searching, found, notFound }

// ═══════════════════════════════════════════════════════════════════════════════
// UPLOAD EVIDENCE SCREEN
// ═══════════════════════════════════════════════════════════════════════════════
class UploadEvidenceScreen extends StatefulWidget {
  const UploadEvidenceScreen({super.key});
  @override
  State<UploadEvidenceScreen> createState() => _UploadEvidenceScreenState();
}

class _UploadEvidenceScreenState extends State<UploadEvidenceScreen>
    with TickerProviderStateMixin {

  final _formKey     = GlobalKey<FormState>();
  final _imagePicker = ImagePicker();

  // ── Controllers ──────────────────────────────────────────────────────────────
  final _caseIdCtrl    = TextEditingController();
  final _titleCtrl     = TextEditingController();
  final _crimeTypeCtrl = TextEditingController();
  final _stationCtrl   = TextEditingController();
  final _courtRefCtrl  = TextEditingController();

  // ── Case lookup ───────────────────────────────────────────────────────────────
  _CaseLookupState _lookupState = _CaseLookupState.idle;
  CaseModel?       _foundCase;
  Timer?           _debounce;

  // ── Files ─────────────────────────────────────────────────────────────────────
  final List<_SelectedFile> _files = [];

  // ── GPS ───────────────────────────────────────────────────────────────────────
  String _gpsLocation = 'Tap to acquire';
  bool   _gpsLoading  = false;
  bool   _gpsAcquired = false;

  // ── Upload state ──────────────────────────────────────────────────────────────
  bool                _isUploading  = false;
  int                 _currentIndex = 0;
  String              _currentStep  = '';
  List<_UploadResult> _results      = [];
  bool                _allDone      = false;

  // ── Animations ────────────────────────────────────────────────────────────────
  late AnimationController _tickCtrl;
  late Animation<double>   _tickAnim;

  @override
  void initState() {
    super.initState();
    _tickCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900));
    _tickAnim = CurvedAnimation(
        parent: _tickCtrl, curve: Curves.elasticOut);
    _caseIdCtrl.addListener(_onCaseIdChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _caseIdCtrl.removeListener(_onCaseIdChanged);
    _caseIdCtrl.dispose();
    _titleCtrl.dispose();
    _crimeTypeCtrl.dispose();
    _stationCtrl.dispose();
    _courtRefCtrl.dispose();
    _tickCtrl.dispose();
    super.dispose();
  }

  // ── Case ID real-time lookup ───────────────────────────────────────────────
  void _onCaseIdChanged() {
    final id = _caseIdCtrl.text.trim();
    if (id.length < 3) {
      setState(() { _lookupState = _CaseLookupState.idle; _foundCase = null; });
      return;
    }
    _debounce?.cancel();
    setState(() => _lookupState = _CaseLookupState.searching);
    _debounce = Timer(const Duration(milliseconds: 600), () async {
      try {
        final c = await SupabaseService.instance.fetchCaseById(id);
        if (!mounted) return;
        if (c != null) {
          setState(() {
            _lookupState = _CaseLookupState.found;
            _foundCase   = c;
          });
        } else {
          setState(() {
            _lookupState = _CaseLookupState.notFound;
            _foundCase   = null;
          });
        }
      } catch (_) {
        if (mounted) setState(() => _lookupState = _CaseLookupState.notFound);
      }
    });
  }

  bool get _caseExists => _lookupState == _CaseLookupState.found;

  // ── GPS ────────────────────────────────────────────────────────────────────
  Future<void> _fetchGps() async {
    setState(() { _gpsLoading = true; _gpsAcquired = false; });
    final loc = await LocationService.instance.getCurrentLocationString();
    if (mounted) setState(() {
      _gpsLocation = loc;
      _gpsLoading  = false;
      _gpsAcquired = loc.contains(',');
    });
  }

  // ── File type detect ───────────────────────────────────────────────────────
  String _detectType(String name) {
    final ext = name.split('.').last.toLowerCase();
    if (['jpg','jpeg','png','gif','bmp','webp','heic'].contains(ext)) return 'image';
    if (['mp4','mov','avi','mkv','wmv','3gp'].contains(ext))          return 'video';
    if (['mp3','wav','aac','m4a','ogg'].contains(ext))                return 'audio';
    if (['pdf','doc','docx','txt','xls','xlsx','ppt','pptx'].contains(ext)) return 'document';
    return 'other';
  }

  void _sortFiles() {
    const o = {'image':0,'video':1,'audio':2,'document':3,'other':4};
    _files.sort((a,b) => (o[a.fileType]??4).compareTo(o[b.fileType]??4));
  }

  // ── Pick files ─────────────────────────────────────────────────────────────
  Future<void> _pickFiles() async {
    final r = await FilePicker.platform
        .pickFiles(allowMultiple: true, type: FileType.any);
    if (r != null) {
      setState(() {
        for (final f in r.files) {
          if (f.path != null && !_files.any((e) => e.fileName == f.name)) {
            _files.add(_SelectedFile(
                file: File(f.path!), fileName: f.name,
                fileType: _detectType(f.name)));
          }
        }
        _sortFiles();
      });
    }
  }

  // ── Capture photo ──────────────────────────────────────────────────────────
  Future<void> _capturePhoto() async {
    final p = await _imagePicker.pickImage(
        source: ImageSource.camera, imageQuality: 90);
    if (p != null && mounted) {
      final name = 'photo_${DateTime.now().millisecondsSinceEpoch}.jpg';
      setState(() {
        _files.add(_SelectedFile(
            file: File(p.path), fileName: name, fileType: 'image'));
        _sortFiles();
      });
    }
  }

  void _removeFile(int i) => setState(() => _files.removeAt(i));

  // ── Confirm dialog before upload ──────────────────────────────────────────
  Future<bool> _showConfirmDialog() async {
    final caseId = _caseIdCtrl.text.trim();
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                    color: _G.gold.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: _G.gold.withValues(alpha: 0.4))),
                child: const Icon(Icons.shield_rounded,
                    color: _G.gold, size: 36)),
              const SizedBox(height: 16),
              // Title
              const Text('Confirm Upload',
                  style: TextStyle(color: _G.navy,
                      fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              // Message
              Text.rich(TextSpan(children: [
                const TextSpan(
                    text: 'Are you sure you want to upload ',
                    style: TextStyle(color: _G.textMid, fontSize: 13)),
                TextSpan(
                    text: '${_files.length} file${_files.length > 1 ? "s" : ""}',
                    style: const TextStyle(color: _G.navy,
                        fontWeight: FontWeight.w700, fontSize: 13)),
                const TextSpan(
                    text: ' under Case ID\n',
                    style: TextStyle(color: _G.textMid, fontSize: 13)),
                TextSpan(
                    text: '"$caseId"',
                    style: const TextStyle(color: _G.navyLight,
                        fontWeight: FontWeight.w800, fontSize: 14,
                        fontFamily: 'monospace')),
                const TextSpan(
                    text: '?\n\nThis action will permanently record evidence on the blockchain.',
                    style: TextStyle(color: _G.textMid, fontSize: 12)),
              ])),
              const SizedBox(height: 20),
              // Warning note
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: _G.warning.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: _G.warning.withValues(alpha: 0.25))),
                child: Row(children: [
                  const Icon(Icons.info_outline_rounded,
                      color: _G.warning, size: 16),
                  const SizedBox(width: 8),
                  const Expanded(child: Text(
                    'Evidence recorded on blockchain cannot be deleted.',
                    style: TextStyle(color: _G.warning,
                        fontSize: 11, fontWeight: FontWeight.w500))),
                ])),
              const SizedBox(height: 20),
              // Buttons
              Row(children: [
                Expanded(child: OutlinedButton(
                  onPressed: () => Navigator.pop(context, false),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: _G.borderGrey),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10))),
                  child: const Text('Cancel',
                      style: TextStyle(color: _G.textMid,
                          fontWeight: FontWeight.w700)),
                )),
                const SizedBox(width: 12),
                Expanded(child: ElevatedButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _G.navy,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10))),
                  child: const Text('Yes, Upload',
                      style: TextStyle(color: Colors.white,
                          fontWeight: FontWeight.w700)),
                )),
              ]),
            ],
          ),
        ),
      ),
    );
    return result == true;
  }

  // ── Submit ─────────────────────────────────────────────────────────────────
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_files.isEmpty) {
      _showSnack('Please add at least one evidence file', isError: true);
      return;
    }

    // Confirm dialog
    final confirmed = await _showConfirmDialog();
    if (!confirmed) return;

    final user   = context.read<AuthProvider>().user!;
    final evProv = context.read<EvidenceProvider>();
    final caseId = _caseIdCtrl.text.trim();

    setState(() {
      _isUploading  = true;
      _currentIndex = 0;
      _currentStep  = '';
      _results      = [];
      _allDone      = false;
    });

    for (int i = 0; i < _files.length; i++) {
      final f = _files[i];
      setState(() { _currentIndex = i; _currentStep = 'Checking database...'; });

      // Duplicate check
      try {
        final evs = await SupabaseService.instance.fetchEvidenceByCase(caseId);
        final dup = evs.any((e) =>
            e.description.toLowerCase().contains(f.fileName.toLowerCase()));
        if (dup) {
          _results.add(_UploadResult(
              fileName: f.fileName, status: _ResultStatus.skipped,
              reason: 'Already exists in case evidence'));
          continue;
        }
      } catch (_) {}

      setState(() => _currentStep = 'Hashing file (SHA-256)...');
      await Future.delayed(const Duration(milliseconds: 200));
      setState(() => _currentStep = 'Uploading to IPFS...');

      final ok = await evProv.uploadEvidence(
        file:         f.file,
        fileName:     f.fileName,
        caseId:       caseId,
        caseTitle:    _titleCtrl.text.trim(),
        crimeType:    _crimeTypeCtrl.text.trim(),
        station:      _stationCtrl.text.trim(),
        courtRef:     _courtRefCtrl.text.trim(),
        description:  f.description.isEmpty
            ? '${f.typeLabel} evidence — ${f.fileName}' : f.description,
        evidenceType: f.fileType,
        officer:      user,
      );

      setState(() => _currentStep = ok
          ? 'Recorded on blockchain ✓' : 'Upload failed');
      await Future.delayed(const Duration(milliseconds: 500));

      _results.add(_UploadResult(
          fileName: f.fileName,
          status: ok ? _ResultStatus.success : _ResultStatus.failed,
          reason: ok ? null : evProv.uploadError));
    }

    setState(() { _isUploading = false; _allDone = true; });
    _tickCtrl.forward(from: 0);
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _caseIdCtrl.clear();
    _titleCtrl.clear();
    _crimeTypeCtrl.clear();
    _stationCtrl.clear();
    _courtRefCtrl.clear();
    setState(() {
      _files.clear();
      _results.clear();
      _allDone      = false;
      _currentIndex = 0;
      _lookupState  = _CaseLookupState.idle;
      _foundCase    = null;
      _gpsLocation  = 'Tap to acquire';
      _gpsAcquired  = false;
    });
    _tickCtrl.reset();
    context.read<EvidenceProvider>().resetUpload();
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? _G.error : _G.success,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8)),
    ));
  }

  // ─────────────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    if (_isUploading) return _UploadingView(
        current: _currentIndex, total: _files.length,
        step: _currentStep, file: _currentIndex < _files.length
            ? _files[_currentIndex] : null,
        results: _results);
    if (_allDone) return _DoneView(
        results: _results, caseId: _caseIdCtrl.text,
        tickAnim: _tickAnim, onReset: _resetForm);
    return _buildForm();
  }

  // ── FORM ──────────────────────────────────────────────────────────────────
  Widget _buildForm() {
    final user = context.watch<AuthProvider>().user;

    return Scaffold(
      backgroundColor: _G.surface,
      appBar: AppBar(
        backgroundColor: _G.navy,
        title: const Text('Upload Evidence',
            style: TextStyle(color: Colors.white,
                fontWeight: FontWeight.w700, fontSize: 17)),
        iconTheme: const IconThemeData(color: Colors.white),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: Container(height: 3,
              decoration: const BoxDecoration(gradient: LinearGradient(
                  colors: [_G.gold, _G.navyLight])))),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [

            // ── Case ID + real-time lookup ─────────────────────────────────
            _Card(title: 'CASE / FIR IDENTIFICATION',
                icon: Icons.folder_special_rounded,
                child: Column(children: [
              // Case ID field with live status
              _CaseIdField(
                ctrl:        _caseIdCtrl,
                lookupState: _lookupState,
              ),

              // Case found — show details
              if (_caseExists && _foundCase != null) ...[
                const SizedBox(height: 10),
                _CaseFoundBanner(caseModel: _foundCase!),
              ],

              // New case — show extra fields
              if (_lookupState == _CaseLookupState.notFound) ...[
                const SizedBox(height: 10),
                _NewCaseBanner(),
                const SizedBox(height: 12),
                _Field(ctrl: _titleCtrl, label: 'Case Title *',
                    hint: 'Brief title of the case',
                    icon: Icons.title_rounded,
                    validator: (v) => Validators.required(v, 'Case title')),
                const SizedBox(height: 10),
                _Field(ctrl: _crimeTypeCtrl, label: 'Crime Type *',
                    hint: 'e.g. Theft, Assault, Murder',
                    icon: Icons.gavel_rounded,
                    validator: (v) => Validators.required(v, 'Crime type')),
                const SizedBox(height: 10),
                _Field(ctrl: _stationCtrl, label: 'Police Station *',
                    hint: 'Station name',
                    icon: Icons.account_balance_rounded,
                    validator: (v) => Validators.required(v, 'Station')),
                const SizedBox(height: 10),
                _Field(ctrl: _courtRefCtrl,
                    label: 'Court Reference / Description',
                    hint: 'Optional — court reference or description',
                    icon: Icons.balance_rounded,
                    maxLines: 3),
              ],
            ])),
            const SizedBox(height: 14),

            // ── Evidence Files ─────────────────────────────────────────────
            // Only show if case ID is entered
            if (_caseIdCtrl.text.trim().length >= 3) ...[
              _Card(title: 'EVIDENCE FILES',
                  icon: Icons.attach_file_rounded,
                  child: Column(children: [
                // Action buttons — fixed layout to prevent overflow
                Row(children: [
                  Expanded(child: _ActionBtn(
                    icon:  Icons.folder_open_rounded,
                    label: 'Select Files',
                    sub:   'Any format',
                    color: _G.navyLight,
                    onTap: _pickFiles,
                  )),
                  const SizedBox(width: 10),
                  Expanded(child: _ActionBtn(
                    icon:  Icons.camera_alt_rounded,
                    label: 'Camera',
                    sub:   'Photo',
                    color: _G.success,
                    onTap: _capturePhoto,
                  )),
                ]),
                const SizedBox(height: 12),

                // Summary
                if (_files.isNotEmpty) ...[
                  _FileSummary(files: _files),
                  const SizedBox(height: 10),
                ],

                // File cards
                if (_files.isEmpty)
                  _EmptyFiles()
                else
                  ..._files.asMap().entries.map((e) => _FileCard(
                    file:     e.value,
                    index:    e.key,
                    onRemove: () => _removeFile(e.key),
                    onDescChanged: (d) =>
                        setState(() => _files[e.key].description = d),
                  )),
              ])),
              const SizedBox(height: 14),

              // ── Chain of Custody ───────────────────────────────────────
              _Card(title: 'CHAIN OF CUSTODY',
                  icon: Icons.verified_user_rounded,
                  trailing: _Badge('AUTO-GENERATED', _G.success),
                  child: _CocTable(
                    officer:    user?.name    ?? '',
                    badgeId:    user?.badgeId ?? '',
                    station:    user?.station ?? '',
                    timestamp:  DateFormatter.format(DateTime.now()),
                    gps:        _gpsLocation,
                    gpsLoading: _gpsLoading,
                    gpsAcquired: _gpsAcquired,
                    onRefreshGps: _fetchGps,
                  )),
              const SizedBox(height: 20),

              // ── Submit button ──────────────────────────────────────────
              _SubmitButton(
                fileCount: _files.length,
                onPressed: _files.isEmpty ? null : _submit,
              ),
              const SizedBox(height: 8),
              Center(child: Text(
                'SHA-256 hash → IPFS storage → Ethereum Sepolia blockchain',
                style: const TextStyle(color: _G.skip, fontSize: 11),
                textAlign: TextAlign.center)),
              const SizedBox(height: 32),
            ],

            // Show prompt if case ID not yet entered
            if (_caseIdCtrl.text.trim().length < 3) ...[
              const SizedBox(height: 24),
              Center(child: Column(children: [
                Icon(Icons.search_rounded,
                    size: 56, color: Colors.grey[300]),
                const SizedBox(height: 12),
                Text('Enter a Case ID above to continue',
                    style: TextStyle(color: Colors.grey[500],
                        fontSize: 14)),
                const SizedBox(height: 4),
                Text('System will check if case exists automatically',
                    style: TextStyle(color: Colors.grey[400],
                        fontSize: 12)),
              ])),
            ],
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// CASE ID FIELD — with real-time lookup indicator
// ═══════════════════════════════════════════════════════════════════════════════
class _CaseIdField extends StatelessWidget {
  final TextEditingController ctrl;
  final _CaseLookupState      lookupState;
  const _CaseIdField({required this.ctrl, required this.lookupState});

  @override
  Widget build(BuildContext context) {
    Color  borderColor = _G.borderGrey;
    Widget? suffix;

    switch (lookupState) {
      case _CaseLookupState.searching:
        borderColor = _G.gold;
        suffix = const SizedBox(width: 18, height: 18,
            child: CircularProgressIndicator(
                strokeWidth: 2, color: _G.gold));
        break;
      case _CaseLookupState.found:
        borderColor = _G.success;
        suffix = const Icon(Icons.check_circle_rounded,
            color: _G.success, size: 22);
        break;
      case _CaseLookupState.notFound:
        borderColor = _G.navyLight;
        suffix = const Icon(Icons.add_circle_rounded,
            color: _G.navyLight, size: 22);
        break;
      default:
        break;
    }

    return TextFormField(
      controller: ctrl,
      style: const TextStyle(color: _G.textDark, fontSize: 15,
          fontWeight: FontWeight.w700, fontFamily: 'monospace'),
      textCapitalization: TextCapitalization.characters,
      decoration: InputDecoration(
        labelText: 'Case ID / FIR Number *',
        hintText: 'e.g. FIR-2026-001',
        prefixIcon: const Icon(Icons.numbers_rounded,
            color: _G.navyLight, size: 20),
        suffixIcon: suffix != null
            ? Padding(padding: const EdgeInsets.only(right: 12),
                child: suffix)
            : null,
        filled:     true,
        fillColor:  _G.surface,
        labelStyle: const TextStyle(color: _G.textMid, fontSize: 13),
        hintStyle:  const TextStyle(color: _G.skip, fontSize: 13),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: borderColor, width: 1.5)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: borderColor, width: 1.5)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: borderColor, width: 2)),
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 14, vertical: 14),
      ),
      validator: (v) => Validators.required(v, 'Case ID'),
    );
  }
}

// ── Case Found Banner ──────────────────────────────────────────────────────────
class _CaseFoundBanner extends StatelessWidget {
  final CaseModel caseModel;
  const _CaseFoundBanner({required this.caseModel});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: _G.success.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _G.success.withValues(alpha: 0.3))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.check_circle_rounded,
              color: _G.success, size: 16),
          const SizedBox(width: 8),
          const Text('CASE FOUND', style: TextStyle(
              color: _G.success, fontSize: 11,
              fontWeight: FontWeight.w800, letterSpacing: 0.8)),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
                color: caseModel.status == 'open'
                    ? _G.success.withValues(alpha: 0.1)
                    : _G.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: caseModel.status == 'open'
                        ? _G.success.withValues(alpha: 0.3)
                        : _G.error.withValues(alpha: 0.3))),
            child: Text(caseModel.status.toUpperCase(),
                style: TextStyle(
                    color: caseModel.status == 'open'
                        ? _G.success : _G.error,
                    fontSize: 9, fontWeight: FontWeight.w800))),
        ]),
        const SizedBox(height: 8),
        _InfoLine(Icons.title_rounded,
            caseModel.title),
        _InfoLine(Icons.gavel_rounded,
            caseModel.crimeType),
        _InfoLine(Icons.location_city_rounded,
            caseModel.station),
      ]),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final IconData icon; final String value;
  const _InfoLine(this.icon, this.value);
  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Padding(padding: const EdgeInsets.only(top: 4),
      child: Row(children: [
        Icon(icon, size: 12, color: _G.textMid),
        const SizedBox(width: 6),
        Expanded(child: Text(value,
            style: const TextStyle(color: _G.textDark,
                fontSize: 12, fontWeight: FontWeight.w500))),
      ]));
  }
}

class _NewCaseBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
        color: _G.navyLight.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _G.navyLight.withValues(alpha: 0.2))),
    child: Row(children: [
      const Icon(Icons.add_circle_rounded, color: _G.navyLight, size: 16),
      const SizedBox(width: 8),
      const Expanded(child: Text(
        'New case — fill all required fields below',
        style: TextStyle(color: _G.navyLight, fontSize: 12,
            fontWeight: FontWeight.w600))),
    ]));
}

// ═══════════════════════════════════════════════════════════════════════════════
// SHARED WIDGETS
// ═══════════════════════════════════════════════════════════════════════════════

class _Card extends StatelessWidget {
  final String  title; final IconData icon;
  final Widget  child; final Widget? trailing;
  const _Card({required this.title, required this.icon,
      required this.child, this.trailing});
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(color: _G.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _G.borderGrey),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6, offset: const Offset(0, 2))]),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
            color: _G.navy.withValues(alpha: 0.03),
            borderRadius: const BorderRadius.vertical(
                top: Radius.circular(12)),
            border: const Border(
                bottom: BorderSide(color: _G.borderGrey))),
        child: Row(children: [
          Icon(icon, size: 15, color: _G.navy),
          const SizedBox(width: 8),
          Text(title, style: const TextStyle(color: _G.navy,
              fontSize: 11, fontWeight: FontWeight.w800,
              letterSpacing: 0.8)),
          const Spacer(),
          if (trailing != null) trailing!,
        ])),
      Padding(padding: const EdgeInsets.all(14), child: child),
    ]));
}

class _Badge extends StatelessWidget {
  final String text; final Color color;
  const _Badge(this.text, this.color);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.3))),
    child: Text(text, style: TextStyle(color: color, fontSize: 8,
        fontWeight: FontWeight.w800, letterSpacing: 0.5)));
}

class _Field extends StatelessWidget {
  final TextEditingController ctrl;
  final String label; final IconData icon;
  final String? hint; final int maxLines;
  final String? Function(String?)? validator;
  const _Field({required this.ctrl, required this.label,
      required this.icon, this.hint, this.maxLines = 1, this.validator});
  @override
  Widget build(BuildContext context) => TextFormField(
    controller: ctrl, maxLines: maxLines,
    style: const TextStyle(color: _G.textDark, fontSize: 14),
    decoration: InputDecoration(
      labelText: label, hintText: hint,
      prefixIcon: Icon(icon, size: 18, color: _G.navyLight),
      filled: true, fillColor: _G.surface,
      labelStyle: const TextStyle(color: _G.textMid, fontSize: 13),
      hintStyle: const TextStyle(color: _G.skip, fontSize: 13),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: _G.borderGrey)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: _G.borderGrey)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: _G.navyLight, width: 2)),
      contentPadding: EdgeInsets.symmetric(
          horizontal: 14, vertical: maxLines > 1 ? 14 : 12),
    ),
    validator: validator);
}

// ─── Action Button — flexible, no overflow ─────────────────────────────────
class _ActionBtn extends StatelessWidget {
  final IconData icon; final String label, sub;
  final Color color; final VoidCallback onTap;
  const _ActionBtn({required this.icon, required this.label,
      required this.sub, required this.color, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.25))),
      child: Column(mainAxisAlignment: MainAxisAlignment.center,
          children: [
        Container(padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, color: color, size: 22)),
        const SizedBox(height: 6),
        Text(label, style: TextStyle(color: color,
            fontWeight: FontWeight.w700, fontSize: 13)),
        Text(sub, style: TextStyle(
            color: color.withValues(alpha: 0.65), fontSize: 10)),
      ])));
}

class _FileSummary extends StatelessWidget {
  final List<_SelectedFile> files;
  const _FileSummary({required this.files});
  @override
  Widget build(BuildContext context) {
    final imgs = files.where((f) => f.fileType == 'image').length;
    final vids = files.where((f) => f.fileType == 'video').length;
    final docs = files.where((f) => f.fileType == 'document').length;
    final aud  = files.where((f) => f.fileType == 'audio').length;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: _G.navy.withValues(alpha: 0.03),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: _G.borderGrey)),
      child: Row(children: [
        Expanded(child: Wrap(spacing: 6, runSpacing: 4, children: [
          if (imgs > 0) _TypeChip('$imgs Img${imgs>1?"s":""}', _G.imageColor),
          if (vids > 0) _TypeChip('$vids Vid${vids>1?"s":""}', _G.videoColor),
          if (docs > 0) _TypeChip('$docs Doc${docs>1?"s":""}', _G.docColor),
          if (aud  > 0) _TypeChip('$aud Audio', _G.audioColor),
        ])),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(color: _G.navy,
              borderRadius: BorderRadius.circular(10)),
          child: Text('${files.length} Total',
              style: const TextStyle(color: Colors.white,
                  fontSize: 11, fontWeight: FontWeight.w700))),
      ]));
  }
}

class _TypeChip extends StatelessWidget {
  final String l; final Color c;
  const _TypeChip(this.l, this.c);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    decoration: BoxDecoration(color: c.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.withValues(alpha: 0.3))),
    child: Text(l, style: TextStyle(color: c, fontSize: 11,
        fontWeight: FontWeight.w600)));
}

class _EmptyFiles extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 20),
    child: Center(child: Column(children: [
      Icon(Icons.inbox_rounded, size: 40, color: Colors.grey[300]),
      const SizedBox(height: 8),
      Text('No files added yet',
          style: TextStyle(color: Colors.grey[500], fontSize: 13)),
      Text('Use buttons above to add evidence',
          style: TextStyle(color: Colors.grey[400], fontSize: 11)),
    ])));
}

// ─── File Card ─────────────────────────────────────────────────────────────
class _FileCard extends StatefulWidget {
  final _SelectedFile file; final int index;
  final VoidCallback onRemove; final Function(String) onDescChanged;
  const _FileCard({required this.file, required this.index,
      required this.onRemove, required this.onDescChanged});
  @override
  State<_FileCard> createState() => _FileCardState();
}

class _FileCardState extends State<_FileCard> {
  late final TextEditingController _ctrl;
  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.file.description);
  }
  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final f = widget.file;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: _G.cardBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: f.color.withValues(alpha: 0.2))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Header
        Container(
          padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
          decoration: BoxDecoration(
              color: f.color.withValues(alpha: 0.04),
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(10)),
              border: Border(bottom: BorderSide(
                  color: f.color.withValues(alpha: 0.12)))),
          child: Row(children: [
            Container(width: 22, height: 22,
              decoration: BoxDecoration(color: _G.navy,
                  borderRadius: BorderRadius.circular(5)),
              child: Center(child: Text('${widget.index + 1}',
                  style: const TextStyle(color: Colors.white,
                      fontSize: 10, fontWeight: FontWeight.w700)))),
            const SizedBox(width: 8),
            Container(padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                  color: f.color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6)),
              child: Icon(f.icon, color: f.color, size: 14)),
            const SizedBox(width: 8),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(f.fileName, maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600,
                        fontSize: 12, color: _G.textDark)),
                Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                        color: f.color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(3)),
                    child: Text(f.typeLabel, style: TextStyle(
                        color: f.color, fontSize: 9,
                        fontWeight: FontWeight.w700))),
                  const SizedBox(width: 5),
                  Text(f.sizeLabel, style: const TextStyle(
                      color: _G.textMid, fontSize: 10)),
                ]),
              ])),
            IconButton(icon: const Icon(Icons.close_rounded,
                color: _G.error, size: 18),
                onPressed: widget.onRemove,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints()),
          ])),
        // Image preview
        if (f.fileType == 'image')
          ClipRRect(child: Image.file(f.file,
              height: 120, width: double.infinity,
              fit: BoxFit.cover)),
        // Description
        Padding(
          padding: const EdgeInsets.all(10),
          child: TextField(
            controller: _ctrl, onChanged: widget.onDescChanged,
            style: const TextStyle(fontSize: 12, color: _G.textDark),
            decoration: InputDecoration(
              hintText: 'Describe this ${f.typeLabel.toLowerCase()} evidence...',
              hintStyle: const TextStyle(color: _G.skip, fontSize: 11),
              isDense: true, filled: true, fillColor: _G.surface,
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 8),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: const BorderSide(color: _G.borderGrey)),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: const BorderSide(color: _G.borderGrey))),
          )),
      ]));
  }
}

// ─── Chain of Custody Table ────────────────────────────────────────────────
class _CocTable extends StatelessWidget {
  final String officer, badgeId, station, timestamp, gps;
  final bool   gpsLoading, gpsAcquired;
  final VoidCallback onRefreshGps;
  const _CocTable({required this.officer, required this.badgeId,
      required this.station, required this.timestamp, required this.gps,
      required this.gpsLoading, required this.gpsAcquired,
      required this.onRefreshGps});
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _G.borderGrey)),
    child: Column(children: [
      _CocRow(Icons.person_rounded,          'Officer',    officer,    officer.isEmpty),
      _CocRow(Icons.badge_rounded,            'Badge ID',  badgeId,    badgeId.isEmpty),
      _CocRow(Icons.account_balance_rounded, 'Station',   station,    station.isEmpty),
      _CocRow(Icons.access_time_rounded,     'Timestamp', timestamp,  false),
      // GPS row
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(children: [
          Icon(gpsAcquired ? Icons.gps_fixed_rounded
              : Icons.gps_not_fixed_rounded,
              size: 15, color: gpsAcquired ? _G.success : _G.warning),
          const SizedBox(width: 8),
          const SizedBox(width: 68, child: Text('GPS',
              style: TextStyle(color: _G.textMid, fontSize: 12,
                  fontWeight: FontWeight.w600))),
          Expanded(child: gpsLoading
              ? const Row(children: [
                  SizedBox(width: 14, height: 14,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: _G.warning)),
                  SizedBox(width: 6),
                  Text('Acquiring...', style: TextStyle(
                      color: _G.warning, fontSize: 12))])
              : Text(gps, style: TextStyle(
                  color: gpsAcquired ? _G.success : _G.warning,
                  fontSize: 12, fontWeight: FontWeight.w500))),
          GestureDetector(onTap: onRefreshGps,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                    color: _G.navyLight.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(6)),
                child: Row(children: [
                  const Icon(Icons.refresh_rounded,
                      size: 13, color: _G.navyLight),
                  const SizedBox(width: 3),
                  const Text('GET GPS', style: TextStyle(
                      color: _G.navyLight, fontSize: 9,
                      fontWeight: FontWeight.w700)),
                ]))),
        ])),
    ]));
}

class _CocRow extends StatelessWidget {
  final IconData i; final String l, v; final bool empty;
  const _CocRow(this.i, this.l, this.v, this.empty);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: _G.borderGrey))),
    child: Row(children: [
      Icon(i, size: 14, color: _G.navyLight),
      const SizedBox(width: 8),
      SizedBox(width: 68, child: Text(l, style: const TextStyle(
          color: _G.textMid, fontSize: 12, fontWeight: FontWeight.w600))),
      Expanded(child: empty
          ? Row(children: [
              Icon(Icons.warning_amber_rounded,
                  size: 13, color: Colors.orange[600]),
              const SizedBox(width: 4),
              Text('Not set — update profile',
                  style: TextStyle(color: Colors.orange[600],
                      fontSize: 11))])
          : Text(v, style: const TextStyle(
              color: _G.textDark, fontSize: 12,
              fontWeight: FontWeight.w500))),
    ]));
}

// ─── Submit Button ──────────────────────────────────────────────────────────
class _SubmitButton extends StatelessWidget {
  final int fileCount; final VoidCallback? onPressed;
  const _SubmitButton({required this.fileCount, this.onPressed});
  @override
  Widget build(BuildContext context) {
    final on = onPressed != null;
    return GestureDetector(
      onTap: onPressed,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 17),
        decoration: BoxDecoration(
            color: on ? _G.navy : Colors.grey[300],
            borderRadius: BorderRadius.circular(12),
            border: on ? Border.all(
                color: _G.gold.withValues(alpha: 0.5), width: 1.5) : null,
            boxShadow: on ? [BoxShadow(
                color: _G.navy.withValues(alpha: 0.3),
                blurRadius: 12, offset: const Offset(0, 4))] : null),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.lock_rounded,
              color: on ? _G.gold : Colors.grey[500], size: 20),
          const SizedBox(width: 10),
          Text(fileCount == 0
              ? 'Add files to upload'
              : 'Secure & Upload $fileCount File${fileCount > 1 ? "s" : ""}',
              style: TextStyle(
                  color: on ? Colors.white : Colors.grey[500],
                  fontSize: 15, fontWeight: FontWeight.w700,
                  letterSpacing: 0.3)),
        ])));
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// UPLOADING VIEW
// ═══════════════════════════════════════════════════════════════════════════════
class _UploadingView extends StatelessWidget {
  final int current, total;
  final String step;
  final _SelectedFile? file;
  final List<_UploadResult> results;
  const _UploadingView({required this.current, required this.total,
      required this.step, required this.file, required this.results});

  @override
  Widget build(BuildContext context) {
    final prog = total == 0 ? 0.0 : (current + 1) / total;
    return Scaffold(
      backgroundColor: _G.navy,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(children: [
            const Spacer(),
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.06),
                  border: Border.all(
                      color: _G.gold.withValues(alpha: 0.4), width: 2)),
              child: const Icon(Icons.shield_rounded,
                  size: 52, color: _G.gold)),
            const SizedBox(height: 28),
            const Text('SECURING EVIDENCE',
                style: TextStyle(color: Colors.white,
                    fontSize: 20, fontWeight: FontWeight.w800,
                    letterSpacing: 1.2)),
            const SizedBox(height: 8),
            Text('File ${current + 1} of $total',
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.65),
                    fontSize: 14)),
            if (file != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                    color: file!.color.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                        color: file!.color.withValues(alpha: 0.4))),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(file!.icon, color: file!.color, size: 13),
                  const SizedBox(width: 6),
                  Flexible(child: Text(file!.fileName,
                      style: TextStyle(color: file!.color, fontSize: 11,
                          fontWeight: FontWeight.w600),
                      maxLines: 1, overflow: TextOverflow.ellipsis)),
                ])),
            ],
            const SizedBox(height: 32),
            ClipRRect(borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(value: prog,
                  minHeight: 8,
                  backgroundColor: Colors.white.withValues(alpha: 0.1),
                  color: _G.gold)),
            const SizedBox(height: 10),
            Text(step, style: TextStyle(
                color: Colors.white.withValues(alpha: 0.55),
                fontSize: 12)),
            const SizedBox(height: 24),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              _Pill('Hash',       step.contains('Hash')),
              _Arrow2(),
              _Pill('IPFS',       step.contains('IPFS')),
              _Arrow2(),
              _Pill('Blockchain', step.contains('blockchain')),
              _Arrow2(),
              _Pill('Database',   step.contains('Saved')),
            ]),
            const SizedBox(height: 24),
            // Live results
            if (results.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(8)),
                child: Column(children: results.map((r) {
                  final c = r.status == _ResultStatus.success
                      ? _G.success
                      : r.status == _ResultStatus.skipped
                          ? _G.skip : _G.error;
                  final ic = r.status == _ResultStatus.success
                      ? Icons.check_circle_rounded
                      : r.status == _ResultStatus.skipped
                          ? Icons.skip_next_rounded
                          : Icons.cancel_rounded;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(children: [
                      Icon(ic, color: c, size: 14),
                      const SizedBox(width: 8),
                      Expanded(child: Text(r.fileName,
                          style: TextStyle(color: Colors.white70,
                              fontSize: 11),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis)),
                    ]));
                }).toList()),
              ),
            const Spacer(),
            Text('Do not close the app',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.25),
                    fontSize: 11)),
          ]),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String l; final bool a;
  const _Pill(this.l, this.a);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
    decoration: BoxDecoration(
        color: a ? _G.gold : Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(5)),
    child: Text(l, style: TextStyle(
        color: a ? _G.navy : Colors.white38,
        fontSize: 9, fontWeight: a ? FontWeight.w800 : FontWeight.w400)));
}

class _Arrow2 extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(horizontal: 2),
    child: Icon(Icons.arrow_forward_ios_rounded,
        size: 7, color: Colors.white30));
}

// ═══════════════════════════════════════════════════════════════════════════════
// DONE VIEW
// ═══════════════════════════════════════════════════════════════════════════════
class _DoneView extends StatelessWidget {
  final List<_UploadResult> results;
  final String caseId;
  final Animation<double> tickAnim;
  final VoidCallback onReset;
  const _DoneView({required this.results, required this.caseId,
      required this.tickAnim, required this.onReset});
  @override
  Widget build(BuildContext context) {
    final success = results.where((r) => r.status == _ResultStatus.success).length;
    final skipped = results.where((r) => r.status == _ResultStatus.skipped).length;
    final failed  = results.where((r) => r.status == _ResultStatus.failed).length;
    final allGood = failed == 0;

    return Scaffold(
      backgroundColor: _G.surface,
      appBar: AppBar(backgroundColor: _G.navy,
          title: const Text('Upload Complete',
              style: TextStyle(color: Colors.white,
                  fontWeight: FontWeight.w700)),
          automaticallyImplyLeading: false,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(3),
            child: Container(height: 3, color: _G.gold))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          const SizedBox(height: 16),
          ScaleTransition(scale: tickAnim,
            child: Container(
              width: 90, height: 90,
              decoration: BoxDecoration(shape: BoxShape.circle,
                  color: (allGood ? _G.success : _G.warning)
                      .withValues(alpha: 0.1),
                  border: Border.all(
                      color: allGood ? _G.success : _G.warning,
                      width: 2.5)),
              child: Icon(allGood
                  ? Icons.check_rounded : Icons.warning_amber_rounded,
                  size: 48,
                  color: allGood ? _G.success : _G.warning))),
          const SizedBox(height: 16),
          Text(allGood ? 'Evidence Secured!' : 'Completed with Issues',
              style: const TextStyle(color: _G.navy,
                  fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('Case: $caseId', style: const TextStyle(
              color: _G.textMid, fontSize: 13)),
          const SizedBox(height: 20),
          // Summary badges
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (success > 0) ...[
              _SummBadge(success, 'Uploaded',
                  _G.success, Icons.cloud_done_rounded),
              if (skipped > 0 || failed > 0) const SizedBox(width: 10),
            ],
            if (skipped > 0) ...[
              _SummBadge(skipped, 'Skipped',
                  _G.skip, Icons.skip_next_rounded),
              if (failed > 0) const SizedBox(width: 10),
            ],
            if (failed > 0)
              _SummBadge(failed, 'Failed',
                  _G.error, Icons.error_rounded),
          ]),
          const SizedBox(height: 20),
          // Results list
          Container(
            decoration: BoxDecoration(color: _G.cardBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _G.borderGrey)),
            child: Column(
              children: results.asMap().entries.map((entry) {
                final r = entry.value;
                final isLast = entry.key == results.length - 1;
                Color c; IconData ic; String s;
                switch (r.status) {
                  case _ResultStatus.success:
                    c = _G.success; ic = Icons.check_circle_rounded;
                    s = 'Uploaded successfully'; break;
                  case _ResultStatus.skipped:
                    c = _G.skip; ic = Icons.info_rounded;
                    s = 'Skipping — already exists in case evidence database'; break;
                  case _ResultStatus.failed:
                    c = _G.error; ic = Icons.cancel_rounded;
                    s = 'Failed'; break;
                }
                return Column(children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    child: Row(children: [
                      Icon(ic, color: c, size: 20),
                      const SizedBox(width: 10),
                      Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.fileName, style: const TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 13),
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text(s, style: TextStyle(color: c,
                              fontSize: 11, fontWeight: FontWeight.w500)),
                        ])),
                    ])),
                  if (!isLast)
                    const Divider(height: 1, color: _G.borderGrey),
                ]);
              }).toList(),
            )),
          const SizedBox(height: 24),
          SizedBox(width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onReset,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Upload More Evidence'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _G.navy, foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10))),
            )),
        ]),
      ),
    );
  }
}

class _SummBadge extends StatelessWidget {
  final int c; final String l; final Color col; final IconData ic;
  const _SummBadge(this.c, this.l, this.col, this.ic);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
        color: col.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: col.withValues(alpha: 0.3))),
    child: Column(children: [
      Icon(ic, color: col, size: 20),
      const SizedBox(height: 3),
      Text('$c', style: TextStyle(color: col, fontSize: 20,
          fontWeight: FontWeight.w800)),
      Text(l, style: TextStyle(color: col, fontSize: 10,
          fontWeight: FontWeight.w600)),
    ]));
}