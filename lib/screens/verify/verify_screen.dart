import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import '../../models/evidence_model.dart';
import '../../models/case_model.dart';
import '../../providers/evidence_provider.dart';
import '../../repositories/evidence_repository.dart';
import '../../services/supabase_service.dart';
import '../../core/utils/utils.dart';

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

Color _typeColor(String t) {
  switch (t.toLowerCase()) {
    case 'image':    return _G.imageColor;
    case 'video':    return _G.videoColor;
    case 'audio':    return _G.audioColor;
    case 'document': return _G.docColor;
    default:         return _G.otherColor;
  }
}

IconData _typeIcon(String t) {
  switch (t.toLowerCase()) {
    case 'image':    return Icons.image_outlined;
    case 'video':    return Icons.videocam_outlined;
    case 'audio':    return Icons.audiotrack_outlined;
    case 'document': return Icons.description_outlined;
    default:         return Icons.insert_drive_file_outlined;
  }
}

bool _isMedia(String t) => t == 'image' || t == 'video';

// ─── Verify Screen ────────────────────────────────────────────────────────────
class VerifyScreen extends StatefulWidget {
  const VerifyScreen({super.key});
  @override
  State<VerifyScreen> createState() => _VerifyScreenState();
}

class _VerifyScreenState extends State<VerifyScreen> {
  final _ctrl = TextEditingController();
  bool        _searching = false;
  String?     _error;
  CaseModel?  _case;
  List<EvidenceModel> _evidences = [];

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  Future<void> _search() async {
    final id = _ctrl.text.trim();
    if (id.isEmpty) return;
    setState(() { _searching = true; _error = null; _case = null; _evidences = []; });
    try {
      final c = await SupabaseService.instance.fetchCaseById(id);
      final e = await SupabaseService.instance.fetchEvidenceByCase(id);
      if (mounted) setState(() {
        _searching = false; _case = c; _evidences = e;
        if (c == null && e.isEmpty)
          _error = 'No case found with ID "$id"';
      });
    } catch (ex) {
      if (mounted) setState(() { _searching = false; _error = ex.toString(); });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _G.surface,
      appBar: _govAppBar('Verify Evidence'),
      body: Column(children: [
        _SearchBar(ctrl: _ctrl, loading: _searching, onSearch: _search),
        Expanded(child:
          _searching ? _Loader() :
          _error != null ? _NotFound(msg: _error!) :
          (_case != null || _evidences.isNotEmpty)
            ? _CasePreview(caseModel: _case, evidences: _evidences,
                caseId: _ctrl.text.trim())
            : _Hint(),
        ),
      ]),
    );
  }
}

// ─── App Bar ──────────────────────────────────────────────────────────────────
PreferredSizeWidget _govAppBar(String title) => AppBar(
  backgroundColor: _G.navy,
  title: Text(title, style: const TextStyle(
      color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18)),
  iconTheme: const IconThemeData(color: Colors.white),
  elevation: 0,
  bottom: PreferredSize(
    preferredSize: const Size.fromHeight(3),
    child: Container(height: 3,
        decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [_G.gold, _G.navyLight])))),
);

// ─── Search Bar ───────────────────────────────────────────────────────────────
class _SearchBar extends StatelessWidget {
  final TextEditingController ctrl;
  final bool loading;
  final VoidCallback onSearch;
  const _SearchBar({required this.ctrl, required this.loading, required this.onSearch});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: const BoxDecoration(
          color: _G.navy,
          border: Border(bottom: BorderSide(color: _G.navyLight))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('CASE LOOKUP', style: TextStyle(
            color: _G.gold, fontSize: 10,
            fontWeight: FontWeight.w800, letterSpacing: 1.4)),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: TextField(
            controller: ctrl,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            onSubmitted: (_) => onSearch(),
            decoration: InputDecoration(
              hintText: 'Enter Case / FIR Number',
              hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
              prefixIcon: const Icon(Icons.search, color: Colors.white38, size: 20),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.07),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Colors.white12)),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: _G.gold, width: 1.5)),
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 13),
            ),
          )),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: loading ? null : onSearch,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
              decoration: BoxDecoration(
                  color: _G.gold, borderRadius: BorderRadius.circular(8)),
              child: loading
                  ? const SizedBox(width: 18, height: 18,
                      child: CircularProgressIndicator(
                          color: _G.navy, strokeWidth: 2))
                  : const Text('Search', style: TextStyle(
                      color: _G.navy,
                      fontWeight: FontWeight.w800,
                      fontSize: 14)),
            ),
          ),
        ]),
      ]),
    );
  }
}

class _Hint extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(child: Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Icon(Icons.find_in_page_outlined, size: 72, color: Colors.grey[300]),
      const SizedBox(height: 14),
      Text('Enter a Case / FIR Number to search',
          style: TextStyle(color: Colors.grey[500], fontSize: 14)),
      const SizedBox(height: 4),
      Text('e.g.  FIR-2026-001', style: TextStyle(
          color: Colors.grey[400], fontSize: 12, fontFamily: 'monospace')),
    ],
  ));
}

class _Loader extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Center(child: Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      CircularProgressIndicator(color: _G.navyLight),
      SizedBox(height: 16),
      Text('Searching case database…',
          style: TextStyle(color: _G.textMid, fontSize: 13)),
    ],
  ));
}

class _NotFound extends StatelessWidget {
  final String msg;
  const _NotFound({required this.msg});
  @override
  Widget build(BuildContext context) => Center(child: Padding(
    padding: const EdgeInsets.all(32),
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(Icons.search_off_outlined,
          size: 60, color: _G.error.withValues(alpha: 0.5)),
      const SizedBox(height: 14),
      Text(msg, style: const TextStyle(color: _G.error, fontSize: 14),
          textAlign: TextAlign.center),
    ]),
  ));
}

// ─── Case Preview Card ────────────────────────────────────────────────────────
class _CasePreview extends StatelessWidget {
  final CaseModel? caseModel;
  final List<EvidenceModel> evidences;
  final String caseId;
  const _CasePreview({required this.caseModel,
      required this.evidences, required this.caseId});

  @override
  Widget build(BuildContext context) {
    final c = caseModel;
    return ListView(padding: const EdgeInsets.all(16), children: [
      Center(child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        decoration: BoxDecoration(
            color: _G.success.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _G.success.withValues(alpha: 0.3))),
        child: const Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.check_circle_outline, color: _G.success, size: 14),
          SizedBox(width: 6),
          Text('CASE FOUND', style: TextStyle(
              color: _G.success, fontSize: 11,
              fontWeight: FontWeight.w800, letterSpacing: 1)),
        ]),
      )),
      const SizedBox(height: 16),

      Container(
        decoration: BoxDecoration(
            color: _G.cardBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _G.borderGrey),
            boxShadow: [BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 8, offset: const Offset(0, 2))]),
        child: Column(children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(color: _G.navy,
                borderRadius: BorderRadius.vertical(
                    top: Radius.circular(14))),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.folder_special_outlined,
                    color: _G.gold, size: 26)),
              const SizedBox(width: 12),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(caseId, style: const TextStyle(
                      color: _G.gold, fontSize: 17,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'monospace')),
                  if (c != null)
                    Text(c.title, style: const TextStyle(
                        color: Colors.white70, fontSize: 12)),
                ],
              )),
              if (c != null) _StatusPill(status: c.status),
            ]),
          ),
          if (c != null) Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              _InfoRow(Icons.gavel_outlined,          'Crime Type',   c.crimeType),
              _InfoRow(Icons.location_city_outlined,  'Station',      c.station),
              _InfoRow(Icons.badge_outlined,          'Lead Officer', c.leadOfficer),
              _InfoRow(Icons.account_balance_outlined,'Court Ref',    c.courtRef),
              _InfoRow(Icons.calendar_today_outlined, 'Filed On',     DateFormatter.format(c.createdAt)),
              _InfoRow(Icons.update_outlined,         'Last Updated', DateFormatter.format(c.updatedAt)),
            ]),
          ),
          Container(
            margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
                color: _G.navyLight.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: _G.navyLight.withValues(alpha: 0.15))),
            child: Row(children: [
              const Icon(Icons.inventory_2_outlined, color: _G.navyLight, size: 18),
              const SizedBox(width: 10),
              Text(
                '${evidences.length} Evidence File'
                '${evidences.length != 1 ? "s" : ""} on Record',
                style: const TextStyle(color: _G.navyLight,
                    fontSize: 13, fontWeight: FontWeight.w600)),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 14),

      GestureDetector(
        onTap: () => Navigator.push(context, PageRouteBuilder(
          pageBuilder: (_, a, __) => CaseFileScreen(
              caseModel: caseModel, evidences: evidences, caseId: caseId),
          transitionsBuilder: (_, a, __, child) => SlideTransition(
            position: Tween<Offset>(
                begin: const Offset(1, 0), end: Offset.zero)
                .animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
            child: child),
        )),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 15),
          decoration: BoxDecoration(
              color: _G.navy,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [BoxShadow(
                  color: _G.navy.withValues(alpha: 0.3),
                  blurRadius: 10, offset: const Offset(0, 4))]),
          child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.folder_open_outlined, color: _G.gold, size: 20),
            SizedBox(width: 10),
            Text('Open Case File', style: TextStyle(
                color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
            SizedBox(width: 8),
            Icon(Icons.arrow_forward_ios, color: Colors.white54, size: 13),
          ]),
        ),
      ),
      const SizedBox(height: 32),
    ]);
  }
}

// ─── Info Row ─────────────────────────────────────────────────────────────────
class _InfoRow extends StatelessWidget {
  final IconData icon; final String label; final String value;
  const _InfoRow(this.icon, this.label, this.value);
  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Padding(padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 14, color: _G.textMid),
        const SizedBox(width: 8),
        SizedBox(width: 90, child: Text(label,
            style: const TextStyle(color: _G.textMid, fontSize: 12))),
        Expanded(child: Text(value,
            maxLines: 3, overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: _G.textDark, fontSize: 12,
                fontWeight: FontWeight.w600))),
      ]));
  }
}

class _StatusPill extends StatelessWidget {
  final String status;
  const _StatusPill({required this.status});
  @override
  Widget build(BuildContext context) {
    final open  = status.toLowerCase() == 'open';
    final color = open ? _G.success : _G.error;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.3))),
      child: Text(status.toUpperCase(), style: TextStyle(
          color: color, fontSize: 10,
          fontWeight: FontWeight.w800, letterSpacing: .8)),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// CASE FILE SCREEN
// ═══════════════════════════════════════════════════════════════════════════════
class CaseFileScreen extends StatefulWidget {
  final CaseModel? caseModel;
  final List<EvidenceModel> evidences;
  final String caseId;
  const CaseFileScreen({super.key, required this.caseModel,
      required this.evidences, required this.caseId});
  @override
  State<CaseFileScreen> createState() => _CaseFileScreenState();
}

class _CaseFileScreenState extends State<CaseFileScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  @override
  void initState() { super.initState(); _tab = TabController(length: 2, vsync: this); }
  @override
  void dispose() { _tab.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _G.surface,
      appBar: AppBar(
        backgroundColor: _G.navy,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.caseId, style: const TextStyle(
              color: _G.gold, fontSize: 15,
              fontWeight: FontWeight.w800, fontFamily: 'monospace')),
          if (widget.caseModel != null)
            Text(widget.caseModel!.title,
                style: const TextStyle(color: Colors.white60, fontSize: 11)),
        ]),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        bottom: TabBar(
          controller: _tab,
          indicatorColor: _G.gold,
          indicatorWeight: 3,
          labelColor: _G.gold,
          unselectedLabelColor: Colors.white38,
          labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
          tabs: [
            const Tab(icon: Icon(Icons.info_outline, size: 16), text: 'Case Information'),
            Tab(icon: const Icon(Icons.attach_file_outlined, size: 16),
                text: 'Evidence (${widget.evidences.length})'),
          ],
        ),
      ),
      body: TabBarView(controller: _tab, children: [
        _CaseInfoTab(caseModel: widget.caseModel, caseId: widget.caseId),
        _EvidenceTab(evidences: widget.evidences),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// TAB 1 — CASE INFORMATION
// ═══════════════════════════════════════════════════════════════════════════════
class _CaseInfoTab extends StatelessWidget {
  final CaseModel? caseModel; final String caseId;
  const _CaseInfoTab({required this.caseModel, required this.caseId});

  @override
  Widget build(BuildContext context) {
    final c = caseModel;
    if (c == null) return Center(child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.info_outline, size: 48, color: Colors.grey[300]),
        const SizedBox(height: 12),
        Text('Case metadata not found', style: TextStyle(color: Colors.grey[500])),
      ],
    ));

    return ListView(padding: const EdgeInsets.all(16), children: [
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
            color: _G.navy, borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          const Icon(Icons.folder_special, color: _G.gold, size: 40),
          const SizedBox(width: 14),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(c.caseId, style: const TextStyle(
                  color: _G.gold, fontSize: 18,
                  fontWeight: FontWeight.w800, fontFamily: 'monospace')),
              Text(c.title, style: const TextStyle(
                  color: Colors.white70, fontSize: 13)),
            ],
          )),
          _StatusPill(status: c.status),
        ]),
      ),
      const SizedBox(height: 14),

      _Section(title: 'CASE DETAILS', icon: Icons.gavel_outlined, items: [
        _Item('Crime Type',   c.crimeType,  Icons.gavel_outlined),
        _Item('Status',       c.status,     Icons.flag_outlined),
        _Item('Filed On',     DateFormatter.format(c.createdAt), Icons.calendar_today_outlined),
        _Item('Last Updated', DateFormatter.format(c.updatedAt), Icons.update_outlined),
      ]),
      const SizedBox(height: 12),

      _Section(title: 'STATION & OFFICERS', icon: Icons.local_police_outlined, items: [
        _Item('Police Station', c.station,     Icons.location_city_outlined),
        _Item('Lead Officer',   c.leadOfficer, Icons.badge_outlined),
      ]),

      if (c.courtRef.isNotEmpty) ...[
        const SizedBox(height: 12),
        _Section(title: 'COURT INFORMATION', icon: Icons.account_balance_outlined, items: [
          _Item('Court Reference', c.courtRef, Icons.account_balance_outlined),
        ]),
      ],
      const SizedBox(height: 24),
    ]);
  }
}

class _Item {
  final String l, v; final IconData i;
  const _Item(this.l, this.v, this.i);
}

class _Section extends StatelessWidget {
  final String title; final IconData icon; final List<_Item> items;
  const _Section({required this.title, required this.icon, required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
          color: _G.cardBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _G.borderGrey),
          boxShadow: [BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6, offset: const Offset(0, 2))]),
      child: Column(children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          decoration: const BoxDecoration(
              color: _G.navyLight,
              borderRadius: BorderRadius.vertical(top: Radius.circular(12))),
          child: Row(children: [
            Icon(icon, color: _G.gold, size: 15),
            const SizedBox(width: 8),
            Text(title, style: const TextStyle(
                color: _G.gold, fontSize: 11,
                fontWeight: FontWeight.w800, letterSpacing: 1.1)),
          ]),
        ),
        ...items.where((i) => i.v.isNotEmpty).map((it) {
          final isLongField = it.l.toLowerCase().contains('court') ||
              it.l.toLowerCase().contains('reference') ||
              it.l.toLowerCase().contains('description');
          return Column(children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              child: isLongField
                  ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Icon(it.i, size: 14, color: _G.textMid),
                        const SizedBox(width: 10),
                        Text(it.l, style: const TextStyle(
                            color: _G.textMid, fontSize: 12,
                            fontWeight: FontWeight.w600)),
                      ]),
                      const SizedBox(height: 6),
                      Text(it.v, style: const TextStyle(
                          color: _G.textDark, fontSize: 13,
                          fontWeight: FontWeight.w600, height: 1.4),
                          textAlign: TextAlign.justify),
                    ])
                  : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Icon(it.i, size: 14, color: _G.textMid),
                      const SizedBox(width: 10),
                      SizedBox(width: 110, child: Text(it.l,
                          style: const TextStyle(color: _G.textMid, fontSize: 12))),
                      Expanded(child: Text(it.v, style: const TextStyle(
                          color: _G.textDark, fontSize: 13,
                          fontWeight: FontWeight.w600))),
                    ]),
            ),
            if (it != items.last)
              const Divider(height: 1, indent: 16, endIndent: 16, color: _G.borderGrey),
          ]);
        }),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// TAB 2 — EVIDENCE FILES
// ═══════════════════════════════════════════════════════════════════════════════
class _EvidenceTab extends StatelessWidget {
  final List<EvidenceModel> evidences;
  const _EvidenceTab({required this.evidences});

  @override
  Widget build(BuildContext context) {
    if (evidences.isEmpty) return Center(child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.inbox_outlined, size: 64, color: Colors.grey[300]),
        const SizedBox(height: 12),
        Text('No evidence on record', style: TextStyle(color: Colors.grey[500])),
      ],
    ));

    final sorted = [...evidences]
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

    return ListView(padding: const EdgeInsets.all(16), children: [
      _EvidenceSummary(evidences: sorted),
      const SizedBox(height: 14),
      ...sorted.asMap().entries.map((e) => _EvidenceCard(
          evidence: e.value, index: e.key + 1,
          total: sorted.length, allEvidence: sorted,
          isLast: e.key == sorted.length - 1)),
    ]);
  }
}

class _EvidenceSummary extends StatelessWidget {
  final List<EvidenceModel> evidences;
  const _EvidenceSummary({required this.evidences});
  @override
  Widget build(BuildContext context) {
    final imgs  = evidences.where((e) => e.fileType == 'image').length;
    final vids  = evidences.where((e) => e.fileType == 'video').length;
    final docs  = evidences.where((e) => e.fileType == 'document').length;
    final other = evidences.length - imgs - vids - docs;
    return Wrap(spacing: 6, runSpacing: 6, children: [
      if (imgs  > 0) _Chip('$imgs Image${imgs>1?"s":""}',  _G.imageColor),
      if (vids  > 0) _Chip('$vids Video${vids>1?"s":""}',  _G.videoColor),
      if (docs  > 0) _Chip('$docs Doc${docs>1?"s":""}',    _G.docColor),
      if (other > 0) _Chip('$other Other',                  _G.otherColor),
      _Chip('Total ${evidences.length}', _G.navyLight, bold: true),
    ]);
  }
}

class _Chip extends StatelessWidget {
  final String label; final Color color; final bool bold;
  const _Chip(this.label, this.color, {this.bold = false});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3))),
    child: Text(label, style: TextStyle(
        color: color, fontSize: 11,
        fontWeight: bold ? FontWeight.w800 : FontWeight.w600)));
}

// ─── Evidence Card ────────────────────────────────────────────────────────────
class _EvidenceCard extends StatefulWidget {
  final EvidenceModel evidence;
  final int index, total;
  final List<EvidenceModel> allEvidence;
  final bool isLast;
  const _EvidenceCard({required this.evidence, required this.index,
      required this.total, required this.allEvidence, required this.isLast});
  @override
  State<_EvidenceCard> createState() => _EvidenceCardState();
}

class _EvidenceCardState extends State<_EvidenceCard> {
  bool _expanded  = false;
  bool _verifying = false;
  VerificationResult? _result;

  Future<void> _verify() async {
    setState(() { _verifying = true; _result = null; });
    final r = await EvidenceRepository.instance.verifyEvidence(widget.evidence);
    if (mounted) setState(() { _verifying = false; _result = r; });
  }

  void _openGallery() {
    final mediaList = widget.allEvidence
        .where((e) => _isMedia(e.fileType))
        .toList();
    if (mediaList.isEmpty) return;
    final startIndex = mediaList.indexWhere(
        (e) => e.evidenceId == widget.evidence.evidenceId);
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => _MediaGallery(
          mediaList: mediaList,
          startIndex: startIndex < 0 ? 0 : startIndex,
          totalAll: widget.total),
    ));
  }

  void _openDocViewer() {
    final url = IpfsHelper.cidToUrl(widget.evidence.cid);
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => _DocViewerScreen(
        url: url,
        title: widget.evidence.description.isEmpty
            ? 'Document Evidence'
            : widget.evidence.description,
        evidence: widget.evidence,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final e       = widget.evidence;
    final tc      = _typeColor(e.fileType);
    final ti      = _typeIcon(e.fileType);
    final isMedia = _isMedia(e.fileType);
    final isDoc   = e.fileType == 'document';

    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Column(children: [
        Container(
          width: 34, height: 34,
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: tc.withValues(alpha: 0.1),
              border: Border.all(color: tc.withValues(alpha: 0.4))),
          child: Center(child: Text('${widget.index}', style: TextStyle(
              color: tc, fontSize: 12, fontWeight: FontWeight.w800))),
        ),
        if (!widget.isLast)
          Container(width: 2, height: 16, color: _G.borderGrey),
      ]),
      const SizedBox(width: 12),

      Expanded(child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
            color: _G.cardBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _G.borderGrey),
            boxShadow: [BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 6, offset: const Offset(0, 2))]),
        child: Column(children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _Thumbnail(evidence: e, tc: tc, ti: ti),
                const SizedBox(width: 12),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e.description.isEmpty
                          ? '${e.fileType[0].toUpperCase()}${e.fileType.substring(1)} Evidence'
                          : e.description,
                      style: const TextStyle(color: _G.textDark,
                          fontSize: 13, fontWeight: FontWeight.w700),
                      maxLines: 3, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 5),
                    _TypeBadge(type: e.fileType, color: tc),
                    const SizedBox(height: 3),
                    Row(children: [
                      const Icon(Icons.access_time_outlined, size: 11, color: _G.textMid),
                      const SizedBox(width: 3),
                      Flexible(child: Text(DateFormatter.format(e.timestamp),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: _G.textMid, fontSize: 11))),
                    ]),
                    const SizedBox(height: 2),
                    Row(children: [
                      const Icon(Icons.person_outline, size: 11, color: _G.textMid),
                      const SizedBox(width: 3),
                      Flexible(child: Text(
                          e.officerUploader.isEmpty ? 'Unknown Officer' : e.officerUploader,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: _G.textMid, fontSize: 11))),
                    ]),
                  ],
                )),
                const SizedBox(width: 8),
                SizedBox(width: 54, child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (isMedia || isDoc)
                      GestureDetector(
                        onTap: isMedia ? _openGallery : _openDocViewer,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 5),
                          decoration: BoxDecoration(
                              color: isMedia
                                  ? _G.navyLight.withValues(alpha: 0.08)
                                  : _G.docColor.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: isMedia
                                  ? _G.navyLight.withValues(alpha: 0.2)
                                  : _G.docColor.withValues(alpha: 0.2))),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.open_in_full_outlined,
                                size: 12,
                                color: isMedia ? _G.navyLight : _G.docColor),
                            const SizedBox(width: 2),
                            Text('View', style: TextStyle(
                                color: isMedia ? _G.navyLight : _G.docColor,
                                fontSize: 10, fontWeight: FontWeight.w700)),
                          ]),
                        ),
                      ),
                    const SizedBox(height: 6),
                    Icon(_expanded ? Icons.expand_less : Icons.expand_more,
                        color: _G.textMid, size: 18),
                  ],
                )),
              ]),
            ),
          ),

          if (_expanded) ...[
            const Divider(height: 1, color: _G.borderGrey),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(children: [
                _HashTile('SHA-256 Hash', e.hash,    Icons.fingerprint_outlined),
                const SizedBox(height: 6),
                _HashTile('IPFS CID',     e.cid,     Icons.cloud_outlined),
                if (e.txHash.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  _HashTile('Blockchain Tx', e.txHash, Icons.link_outlined),
                ],
                const SizedBox(height: 14),
                _CocTimeline(evidence: e),
                const SizedBox(height: 14),
                if (_result == null && !_verifying)
                  _VerifyButton(onTap: _verify)
                else if (_verifying)
                  _VerifyingIndicator()
                else if (_result != null)
                  _VerifyResult(result: _result!),
              ]),
            ),
          ],
        ]),
      )),
    ]);
  }
}

// ─── Thumbnail ────────────────────────────────────────────────────────────────
class _Thumbnail extends StatelessWidget {
  final EvidenceModel evidence; final Color tc; final IconData ti;
  const _Thumbnail({required this.evidence, required this.tc, required this.ti});
  @override
  Widget build(BuildContext context) {
    final isImage = evidence.fileType == 'image' && evidence.hasCid;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: isImage
          ? Image.network(IpfsHelper.cidToUrl(evidence.cid),
              width: 56, height: 56, fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _IconBox(tc: tc, ti: ti),
              loadingBuilder: (_, child, prog) => prog == null ? child
                : Container(width: 56, height: 56,
                    color: tc.withValues(alpha: 0.05),
                    child: const Center(child: SizedBox(width: 20, height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: _G.navyLight)))))
          : _IconBox(tc: tc, ti: ti),
    );
  }
}

class _IconBox extends StatelessWidget {
  final Color tc; final IconData ti;
  const _IconBox({required this.tc, required this.ti});
  @override
  Widget build(BuildContext context) => Container(
    width: 56, height: 56,
    decoration: BoxDecoration(
        color: tc.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: tc.withValues(alpha: 0.2))),
    child: Icon(ti, color: tc, size: 26));
}

class _TypeBadge extends StatelessWidget {
  final String type; final Color color;
  const _TypeBadge({required this.type, required this.color});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.25))),
    child: Text(type.toUpperCase(), style: TextStyle(
        color: color, fontSize: 9, fontWeight: FontWeight.w800)));
}

// ─── Hash Tile ────────────────────────────────────────────────────────────────
class _HashTile extends StatelessWidget {
  final String label, value; final IconData icon;
  const _HashTile(this.label, this.value, this.icon);
  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) return const SizedBox.shrink();
    return GestureDetector(
      onLongPress: () {
        Clipboard.setData(ClipboardData(text: value));
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('$label copied'),
          backgroundColor: _G.navyLight,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          duration: const Duration(seconds: 1)));
      },
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
            color: _G.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _G.borderGrey)),
        child: Row(children: [
          Icon(icon, size: 14, color: _G.textMid),
          const SizedBox(width: 8),
          SizedBox(width: 80, child: Text(label,
              style: const TextStyle(color: _G.textMid, fontSize: 11))),
          Expanded(child: Text(
            value.length > 32
                ? '${value.substring(0, 14)}…${value.substring(value.length - 8)}'
                : value,
            style: const TextStyle(color: _G.navyLight,
                fontSize: 11, fontFamily: 'monospace'),
            overflow: TextOverflow.ellipsis)),
          const Icon(Icons.copy_outlined, size: 12, color: _G.textMid),
        ])));
  }
}

// ─── Chain of Custody ─────────────────────────────────────────────────────────
class _CocTimeline extends StatelessWidget {
  final EvidenceModel evidence;
  const _CocTimeline({required this.evidence});

  @override
  Widget build(BuildContext context) {
    final events = <_Evt>[
      _Evt(Icons.person_outlined, 'Uploaded by Officer',
          evidence.officerUploader.isEmpty ? 'Unknown Officer' : evidence.officerUploader,
          DateFormatter.format(evidence.timestamp), _G.navyLight),
      _Evt(Icons.gps_fixed_outlined, 'GPS Location at Upload',
          evidence.gpsLocation.isEmpty ? 'Not recorded' : evidence.gpsLocation,
          '', _G.success),
      if (evidence.txHash.isNotEmpty)
        _Evt(Icons.verified_outlined, 'Recorded on Blockchain',
            'Sepolia Tx: ${evidence.txHash.length > 16 ? '${evidence.txHash.substring(0, 16)}…' : evidence.txHash}',
            DateFormatter.format(evidence.createdAt), _G.videoColor),
    ];

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: _G.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _G.borderGrey)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.timeline_outlined, color: _G.navyLight, size: 14),
          SizedBox(width: 6),
          Text('CHAIN OF CUSTODY', style: TextStyle(
              color: _G.navyLight, fontSize: 10,
              fontWeight: FontWeight.w800, letterSpacing: 1.1)),
        ]),
        const SizedBox(height: 12),
        ...events.asMap().entries.map((e) =>
            _TRow(evt: e.value, isLast: e.key == events.length - 1)),
      ]),
    );
  }
}

class _Evt {
  final IconData icon;
  final String title, value, time;
  final Color color;
  const _Evt(this.icon, this.title, this.value, this.time, this.color);
}

class _TRow extends StatelessWidget {
  final _Evt evt; final bool isLast;
  const _TRow({required this.evt, required this.isLast});
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Column(children: [
        Container(width: 28, height: 28,
          decoration: BoxDecoration(shape: BoxShape.circle,
              color: evt.color.withValues(alpha: 0.1),
              border: Border.all(color: evt.color.withValues(alpha: 0.35))),
          child: Icon(evt.icon, color: evt.color, size: 13)),
        if (!isLast) Container(width: 1, height: 28, color: _G.borderGrey),
      ]),
      const SizedBox(width: 10),
      Expanded(child: Padding(
        padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(evt.title, style: const TextStyle(
              color: _G.textDark, fontSize: 11, fontWeight: FontWeight.w700)),
          Text(evt.value, style: const TextStyle(
              color: _G.textMid, fontSize: 10, fontFamily: 'monospace'),
              maxLines: 2, overflow: TextOverflow.ellipsis),
          if (evt.time.isNotEmpty)
            Text(evt.time, style: const TextStyle(color: _G.skip, fontSize: 10)),
        ]),
      )),
    ]);
}

// ─── Verify Button ────────────────────────────────────────────────────────────
class _VerifyButton extends StatelessWidget {
  final VoidCallback onTap;
  const _VerifyButton({required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
          color: _G.navy, borderRadius: BorderRadius.circular(8)),
      child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.verified_user_outlined, color: _G.gold, size: 18),
        SizedBox(width: 8),
        Text('Check Evidence Integrity', style: TextStyle(
            color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
      ])));
}

class _VerifyingIndicator extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
        color: _G.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _G.borderGrey)),
    child: const Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        SizedBox(width: 18, height: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: _G.navyLight)),
        SizedBox(width: 12),
        Flexible(child: Text('Downloading file from IPFS…',
            style: TextStyle(color: _G.textMid, fontSize: 12))),
      ]),
      SizedBox(height: 6),
      Text('Computing SHA-256 hash & comparing with\ndatabase and blockchain records…',
          style: TextStyle(color: _G.skip, fontSize: 11),
          textAlign: TextAlign.center),
    ]));
}

class _VerifyResult extends StatelessWidget {
  final VerificationResult result;
  const _VerifyResult({required this.result});

  @override
  Widget build(BuildContext context) {
    final safe = result.isSafe && !result.hasError;
    final ic   = safe ? _G.success : _G.error;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: ic.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: ic.withValues(alpha: 0.3))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(safe ? Icons.verified_outlined : Icons.gpp_bad_outlined,
              color: ic, size: 24),
          const SizedBox(width: 8),
          Text(safe ? 'EVIDENCE INTACT' : 'EVIDENCE TAMPERED',
              style: TextStyle(color: ic, fontSize: 15,
                  fontWeight: FontWeight.w800, letterSpacing: .5)),
        ]),
        if (result.hasError) ...[
          const SizedBox(height: 8),
          Text('Error: ${result.error}',
              style: const TextStyle(color: _G.error, fontSize: 12)),
        ] else ...[
          const SizedBox(height: 12),
          const Divider(color: _G.borderGrey, height: 1),
          const SizedBox(height: 12),
          _CkRow('Database Hash',   result.dbHashMatch),
          _CkRow('Blockchain Hash', result.blockchainHashMatch,
              na: result.onChainHash == null),
          const SizedBox(height: 12),
          const Divider(color: _G.borderGrey, height: 1),
          const SizedBox(height: 12),
          const Text('HASH COMPARISON', style: TextStyle(
              color: _G.navyLight, fontSize: 10,
              fontWeight: FontWeight.w800, letterSpacing: 1.1)),
          const SizedBox(height: 8),
          _HashRow(label: 'Computed\n(from IPFS file)',
              value: result.computedHash,
              color: safe ? _G.success : _G.error),
          const SizedBox(height: 6),
          _HashRow(label: 'Database\n(stored at upload)',
              value: result.storedHash,
              color: result.dbHashMatch ? _G.success : _G.error),
          if (result.onChainHash != null) ...[
            const SizedBox(height: 6),
            _HashRow(label: 'Blockchain\n(on-chain record)',
                value: result.onChainHash!,
                color: result.blockchainHashMatch ? _G.success : _G.error),
          ],
        ],
      ]),
    );
  }
}

class _HashRow extends StatelessWidget {
  final String label, value; final Color color;
  const _HashRow({required this.label, required this.value, required this.color});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.2))),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(width: 4, height: 36,
          decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(2))),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(
            color: color, fontSize: 10, fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        GestureDetector(
          onLongPress: () {
            Clipboard.setData(ClipboardData(text: value));
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Hash copied'),
              behavior: SnackBarBehavior.floating,
              duration: Duration(seconds: 1)));
          },
          child: Text(
            value.isEmpty ? '—'
              : value.length > 36
                  ? '${value.substring(0, 20)}…${value.substring(value.length - 8)}'
                  : value,
            style: const TextStyle(
                color: _G.textDark, fontSize: 11, fontFamily: 'monospace'),
            overflow: TextOverflow.ellipsis),
        ),
      ])),
    ]));
}

class _CkRow extends StatelessWidget {
  final String label; final bool passed; final bool na;
  const _CkRow(this.label, this.passed, {this.na = false});
  @override
  Widget build(BuildContext context) {
    final c = na ? _G.skip : passed ? _G.success : _G.error;
    return Padding(padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(children: [
        Icon(na ? Icons.remove_outlined
            : passed ? Icons.check_circle_outline
            : Icons.cancel_outlined, color: c, size: 15),
        const SizedBox(width: 8),
        Text('$label: ${na ? "N/A" : passed ? "PASS" : "FAIL"}',
            style: TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w600)),
      ]));
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// MEDIA GALLERY — images + inline video
// ═══════════════════════════════════════════════════════════════════════════════
class _MediaGallery extends StatefulWidget {
  final List<EvidenceModel> mediaList;
  final int startIndex, totalAll;
  const _MediaGallery({required this.mediaList,
      required this.startIndex, required this.totalAll});
  @override
  State<_MediaGallery> createState() => _MediaGalleryState();
}

class _MediaGalleryState extends State<_MediaGallery> {
  late PageController _page;
  late int _current;

  @override
  void initState() {
    super.initState();
    _current = widget.startIndex;
    _page    = PageController(initialPage: widget.startIndex);
  }

  @override
  void dispose() { _page.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final total = widget.mediaList.length;
    final ev    = widget.mediaList[_current];

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${_current + 1} / $total',
              style: const TextStyle(color: Colors.white,
                  fontSize: 16, fontWeight: FontWeight.w700)),
          Text('${ev.fileType.toUpperCase()} · ${DateFormatter.format(ev.timestamp)}',
              style: const TextStyle(color: Colors.white54, fontSize: 11)),
        ]),
        actions: [
          IconButton(
            icon: const Icon(Icons.link_outlined, color: _G.gold),
            tooltip: 'Copy IPFS Link',
            onPressed: () {
              Clipboard.setData(ClipboardData(text: IpfsHelper.cidToUrl(ev.cid)));
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('IPFS link copied'),
                backgroundColor: _G.navyLight,
                behavior: SnackBarBehavior.floating,
                duration: Duration(seconds: 1)));
            },
          ),
        ],
      ),
      body: Column(children: [
        // Dot progress bar
        Container(
          color: const Color(0xFF111111),
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(total, (i) => Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == _current ? 20 : 6, height: 4,
              decoration: BoxDecoration(
                  color: i == _current ? _G.gold : Colors.white24,
                  borderRadius: BorderRadius.circular(2))))),
        ),

        Expanded(child: PageView.builder(
          controller: _page,
          itemCount: total,
          onPageChanged: (i) => setState(() => _current = i),
          itemBuilder: (ctx, i) => _MediaPage(evidence: widget.mediaList[i]),
        )),

        // Bottom meta
        Container(
          color: const Color(0xFF111111),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              ev.description.isEmpty
                  ? '${ev.fileType[0].toUpperCase()}${ev.fileType.substring(1)} Evidence'
                  : ev.description,
              style: const TextStyle(color: Colors.white,
                  fontSize: 13, fontWeight: FontWeight.w700, height: 1.4),
              maxLines: 3, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 6),
            Row(children: [
              const Icon(Icons.person_outline, size: 12, color: Colors.white54),
              const SizedBox(width: 4),
              Flexible(child: Text(
                ev.officerUploader.isEmpty ? 'Unknown Officer' : ev.officerUploader,
                style: const TextStyle(color: Colors.white54, fontSize: 12),
                overflow: TextOverflow.ellipsis)),
            ]),
            const SizedBox(height: 2),
            Row(children: [
              const Icon(Icons.gps_fixed_outlined, size: 12, color: Colors.white54),
              const SizedBox(width: 4),
              Flexible(child: Text(
                ev.gpsLocation.isEmpty ? 'No GPS' : ev.gpsLocation,
                style: const TextStyle(color: Colors.white54, fontSize: 12),
                overflow: TextOverflow.ellipsis)),
            ]),
          ]),
        ),
      ]),
    );
  }
}

// ─── Single Media Page ────────────────────────────────────────────────────────
class _MediaPage extends StatelessWidget {
  final EvidenceModel evidence;
  const _MediaPage({required this.evidence});

  @override
  Widget build(BuildContext context) {
    final url = IpfsHelper.cidToUrl(evidence.cid);
    if (evidence.fileType == 'image') {
      return InteractiveViewer(
        child: Center(child: Image.network(
          url, fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => const Center(child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.broken_image_outlined, color: Colors.white38, size: 64),
              SizedBox(height: 12),
              Text('Image unavailable', style: TextStyle(color: Colors.white38)),
            ],
          )),
          loadingBuilder: (_, child, prog) => prog == null ? child
            : Center(child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    value: prog.expectedTotalBytes != null
                        ? prog.cumulativeBytesLoaded / prog.expectedTotalBytes!
                        : null,
                    color: _G.gold),
                  const SizedBox(height: 12),
                  const Text('Loading from IPFS…',
                      style: TextStyle(color: Colors.white54, fontSize: 12)),
                ])),
        )),
      );
    }
    return _VideoPlayerPage(url: url);
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// VIDEO PLAYER — inline with controls
// ═══════════════════════════════════════════════════════════════════════════════
class _VideoPlayerPage extends StatefulWidget {
  final String url;
  const _VideoPlayerPage({required this.url});
  @override
  State<_VideoPlayerPage> createState() => _VideoPlayerPageState();
}

class _VideoPlayerPageState extends State<_VideoPlayerPage> {
  late VideoPlayerController _controller;
  bool _initialized   = false;
  bool _hasError      = false;
  bool _showControls  = true;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url))
      ..initialize().then((_) {
        if (mounted) setState(() => _initialized = true);
      }).catchError((_) {
        if (mounted) setState(() => _hasError = true);
      });
    _controller.addListener(() { if (mounted) setState(() {}); });
  }

  @override
  void dispose() { _controller.dispose(); super.dispose(); }

  void _togglePlay() =>
      _controller.value.isPlaying ? _controller.pause() : _controller.play();

  void _toggleControls() =>
      setState(() => _showControls = !_showControls);

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      return Center(child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.videocam_off_outlined, color: Colors.white38, size: 64),
          const SizedBox(height: 12),
          const Text('Video unavailable',
              style: TextStyle(color: Colors.white38, fontSize: 14)),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () {
              Clipboard.setData(ClipboardData(text: widget.url));
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('Video link copied — open in browser'),
                backgroundColor: _G.videoColor,
                behavior: SnackBarBehavior.floating,
                duration: Duration(seconds: 2)));
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                  color: _G.videoColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _G.videoColor.withValues(alpha: 0.4))),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.copy_outlined, color: _G.videoColor, size: 16),
                SizedBox(width: 6),
                Text('Copy Video Link', style: TextStyle(
                    color: _G.videoColor, fontWeight: FontWeight.w700)),
              ])),
          ),
        ],
      ));
    }

    if (!_initialized) {
      return const Center(child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: _G.gold),
          SizedBox(height: 14),
          Text('Loading video from IPFS…',
              style: TextStyle(color: Colors.white54, fontSize: 13)),
        ],
      ));
    }

    final pos   = _controller.value.position;
    final dur   = _controller.value.duration;
    final ratio = dur.inMilliseconds > 0
        ? pos.inMilliseconds / dur.inMilliseconds
        : 0.0;

    return GestureDetector(
      onTap: _toggleControls,
      child: Stack(alignment: Alignment.center, children: [
        Center(child: AspectRatio(
            aspectRatio: _controller.value.aspectRatio,
            child: VideoPlayer(_controller))),

        if (_showControls) ...[
          Positioned.fill(child: Container(color: Colors.black38)),

          GestureDetector(
            onTap: _togglePlay,
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                  color: _G.videoColor.withValues(alpha: 0.8),
                  shape: BoxShape.circle),
              child: Icon(
                _controller.value.isPlaying ? Icons.pause : Icons.play_arrow,
                color: Colors.white, size: 40)),
          ),

          Positioned(left: 0, right: 0, bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              decoration: BoxDecoration(
                  gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [Colors.black.withValues(alpha: 0.8), Colors.transparent])),
              child: Column(children: [
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: _G.gold,
                    inactiveTrackColor: Colors.white24,
                    thumbColor: _G.gold,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                    trackHeight: 3,
                    overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                  ),
                  child: Slider(
                    value: ratio.clamp(0.0, 1.0),
                    onChanged: (v) => _controller.seekTo(
                        Duration(milliseconds: (v * dur.inMilliseconds).round())),
                  ),
                ),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text(_fmt(pos), style: const TextStyle(
                      color: Colors.white70, fontSize: 11, fontFamily: 'monospace')),
                  Text(_fmt(dur), style: const TextStyle(
                      color: Colors.white38, fontSize: 11, fontFamily: 'monospace')),
                ]),
              ]),
            ),
          ),
        ],
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// DOCUMENT VIEWER — downloads PDF from IPFS, renders natively with flutter_pdfview
// ═══════════════════════════════════════════════════════════════════════════════
enum _DocLoadState { downloading, rendering, error }

class _DocViewerScreen extends StatefulWidget {
  final String url, title;
  final EvidenceModel evidence;
  const _DocViewerScreen({required this.url, required this.title,
      required this.evidence});
  @override
  State<_DocViewerScreen> createState() => _DocViewerScreenState();
}

class _DocViewerScreenState extends State<_DocViewerScreen> {
  _DocLoadState      _state = _DocLoadState.downloading;
  String?            _localPath;
  String?            _errorMsg;
  int                _currentPage = 0;
  int                _totalPages  = 0;
  bool               _pdfReady    = false;
  PDFViewController? _pdfCtrl;

  @override
  void initState() { super.initState(); _download(); }

  @override
  void dispose() {
    if (_localPath != null) {
      try { File(_localPath!).deleteSync(); } catch (_) {}
    }
    super.dispose();
  }

  Future<void> _download() async {
    setState(() { _state = _DocLoadState.downloading; _errorMsg = null; _pdfReady = false; });
    try {
      final res = await http.get(Uri.parse(widget.url))
          .timeout(const Duration(seconds: 30));
      if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');

      final bytes = res.bodyBytes;
      if (!_isPdf(bytes)) {
        throw Exception(
            'File is not a PDF.\nTap the link icon (top-right)\nto open in browser.');
      }

      final dir  = await getTemporaryDirectory();
      final path = '${dir.path}/ev_${DateTime.now().millisecondsSinceEpoch}.pdf';
      await File(path).writeAsBytes(bytes, flush: true);

      if (mounted) setState(() { _localPath = path; _state = _DocLoadState.rendering; });
    } catch (e) {
      if (mounted) setState(() { _errorMsg = e.toString(); _state = _DocLoadState.error; });
    }
  }

  bool _isPdf(Uint8List b) =>
      b.length >= 4 && b[0] == 0x25 && b[1] == 0x50 && b[2] == 0x44 && b[3] == 0x46;

  void _copyLink() {
    Clipboard.setData(ClipboardData(text: widget.url));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: const Text('IPFS link copied'),
      backgroundColor: _G.navyLight,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      action: SnackBarAction(label: 'OK', textColor: _G.gold, onPressed: () {}),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _G.surface,
      appBar: AppBar(
        backgroundColor: _G.navy,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.title,
              style: const TextStyle(color: Colors.white,
                  fontSize: 14, fontWeight: FontWeight.w700),
              maxLines: 1, overflow: TextOverflow.ellipsis),
          const Text('Document Evidence',
              style: TextStyle(color: Colors.white54, fontSize: 11)),
        ]),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: Container(height: 3,
              decoration: const BoxDecoration(
                  gradient: LinearGradient(colors: [_G.gold, _G.navyLight])))),
        actions: [
          // Page counter
          if (_pdfReady && _totalPages > 0)
            Center(child: Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12)),
                child: Text('${_currentPage + 1} / $_totalPages',
                    style: const TextStyle(
                        color: _G.gold, fontSize: 12,
                        fontWeight: FontWeight.w700, fontFamily: 'monospace')),
              ),
            )),
          IconButton(
            icon: const Icon(Icons.link_outlined, color: _G.gold),
            tooltip: 'Copy IPFS Link',
            onPressed: _copyLink,
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    switch (_state) {

      case _DocLoadState.downloading:
        return const Center(child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(width: 48, height: 48,
                child: CircularProgressIndicator(color: _G.navyLight, strokeWidth: 3)),
            SizedBox(height: 16),
            Text('Downloading from IPFS…',
                style: TextStyle(color: _G.textMid,
                    fontSize: 14, fontWeight: FontWeight.w600)),
            SizedBox(height: 6),
            Text('This may take a moment',
                style: TextStyle(color: _G.skip, fontSize: 12)),
          ],
        ));

      case _DocLoadState.error:
        return Center(child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.description_outlined,
                size: 64, color: _G.error.withValues(alpha: 0.5)),
            const SizedBox(height: 16),
            Text(_errorMsg ?? 'Failed to load document',
                style: const TextStyle(color: _G.error, fontSize: 13),
                textAlign: TextAlign.center),
            const SizedBox(height: 24),
            // Copy link fallback
            GestureDetector(
              onTap: _copyLink,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                    color: _G.docColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _G.docColor.withValues(alpha: 0.3))),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.copy_outlined, color: _G.docColor, size: 16),
                  SizedBox(width: 8),
                  Text('Copy Link to Open in Browser',
                      style: TextStyle(color: _G.docColor,
                          fontWeight: FontWeight.w700, fontSize: 13)),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            // Retry
            GestureDetector(
              onTap: _download,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                    color: _G.navy, borderRadius: BorderRadius.circular(8)),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.refresh_outlined, color: _G.gold, size: 16),
                  SizedBox(width: 8),
                  Text('Retry', style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
                ]),
              ),
            ),
          ]),
        ));

      case _DocLoadState.rendering:
        return Stack(children: [
          PDFView(
            filePath: _localPath!,
            enableSwipe: true,
            swipeHorizontal: false,
            autoSpacing: true,
            pageFling: true,
            fitPolicy: FitPolicy.BOTH,
            backgroundColor: _G.surface,
            onRender: (pages) {
              if (mounted) setState(() {
                _totalPages = pages ?? 0;
                _pdfReady   = true;
              });
            },
            onPageChanged: (page, total) {
              if (mounted) setState(() {
                _currentPage = page ?? 0;
                _totalPages  = total ?? 0;
              });
            },
            onViewCreated: (ctrl) => _pdfCtrl = ctrl,
            onError: (e) {
              if (mounted) setState(() {
                _errorMsg = e.toString();
                _state    = _DocLoadState.error;
              });
            },
            onPageError: (page, e) => debugPrint('PDF page $page error: $e'),
          ),

          // Spinner while PDF engine initialises
          if (!_pdfReady)
            Container(
              color: _G.surface,
              child: const Center(child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(width: 40, height: 40,
                      child: CircularProgressIndicator(
                          color: _G.navyLight, strokeWidth: 3)),
                  SizedBox(height: 14),
                  Text('Rendering document…',
                      style: TextStyle(color: _G.textMid, fontSize: 13)),
                ],
              )),
            ),

          // Bottom navigation bar (prev / next)
          if (_pdfReady && _totalPages > 1)
            Positioned(left: 0, right: 0, bottom: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                    color: _G.navy.withValues(alpha: 0.92),
                    border: const Border(top: BorderSide(color: _G.navyLight))),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _PdfNavBtn(
                      icon: Icons.chevron_left,
                      label: 'Prev',
                      enabled: _currentPage > 0,
                      onTap: () => _pdfCtrl?.setPage(_currentPage - 1),
                    ),
                    Text('Page ${_currentPage + 1} of $_totalPages',
                        style: const TextStyle(
                            color: _G.gold, fontSize: 13,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'monospace')),
                    _PdfNavBtn(
                      icon: Icons.chevron_right,
                      label: 'Next',
                      enabled: _currentPage < _totalPages - 1,
                      onTap: () => _pdfCtrl?.setPage(_currentPage + 1),
                    ),
                  ],
                ),
              ),
            ),
        ]);
    }
  }
}

// ─── PDF Nav Button ───────────────────────────────────────────────────────────
class _PdfNavBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;
  const _PdfNavBtn({required this.icon, required this.label,
      required this.enabled, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = enabled ? _G.gold : Colors.white24;
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon == Icons.chevron_left)
          Icon(icon, color: color, size: 22),
        Text(label, style: TextStyle(
            color: color, fontSize: 13, fontWeight: FontWeight.w700)),
        if (icon == Icons.chevron_right)
          Icon(icon, color: color, size: 22),
      ]),
    );
  }
}