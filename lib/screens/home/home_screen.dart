import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/supabase_service.dart';
import '../../models/evidence_model.dart';
import '../../models/case_model.dart';
import '../../core/utils/utils.dart';
import '../verify/verify_screen.dart';
import '../profile/profile_screen.dart';

// ─── Govt Color Palette ───────────────────────────────────────────────────────
class _C {
  static const navy       = Color(0xFF0D2137);
  static const navyLight  = Color(0xFF1A3C6E);
  static const gold       = Color(0xFFC8A951);
  static const surface    = Color(0xFFF4F6FA);
  static const cardBg     = Color(0xFFFFFFFF);
  static const borderGrey = Color(0xFFDDE3EE);
  static const textDark   = Color(0xFF0D2137);
  static const textMid    = Color(0xFF4A5568);
  static const success    = Color(0xFF1B7A3E);
  static const error      = Color(0xFFB91C1C);
  static const imageColor = Color(0xFF1D4ED8);
  static const videoColor = Color(0xFF7C3AED);
  static const docColor   = Color(0xFF0F766E);
}

Color _evTypeColor(String t) {
  switch (t.toLowerCase()) {
    case 'image':    return _C.imageColor;
    case 'video':    return _C.videoColor;
    case 'document': return _C.docColor;
    default:         return _C.textMid;
  }
}

IconData _evTypeIcon(String t) {
  switch (t.toLowerCase()) {
    case 'image':    return Icons.image_outlined;
    case 'video':    return Icons.videocam_outlined;
    case 'audio':    return Icons.audiotrack_outlined;
    case 'document': return Icons.description_outlined;
    default:         return Icons.attach_file_outlined;
  }
}

// ─── Banner placeholder images (replace URLs with your real image links) ──────
const List<Map<String, dynamic>> _banners = [
  
  {
    'imageUrl': 'https://www.ncrb.gov.in/uploads/2022/May/20/1653043572_PM_Banner20225.jpg',
    'title':    'A smart govt initiative',
    'sub':      'Evidence hash immutably recorded on blockchain',
  },
  
  {
    'imageUrl': 'https://pibindia.wordpress.com/wp-content/uploads/2017/10/banner_digital2.png',
    'title':    'Smart police initiative',
    'sub':      'Secure & tamper-proof evidence on blockchain',
  },
  {
    'imageUrl': 'https://thuna.keralapolice.gov.in/b56ddae0501616a5f79ae96fb876acec.jpg',
    'title':    'IPFS File Storage ',
    'sub':      'Every file stored permanently on decentralised IPFS',
  },
  {
    'imageUrl': 'https://thuna.keralapolice.gov.in/b2fe085526125f8e7539b1cdda6263df.jpg',
    'title':    'Chain of Custody',
    'sub':      'GPS, timestamp & officer details auto-recorded',
  },
  
  {
    'imageUrl': 'https://cognitech.com/wp-content/uploads/2025/08/bulding.webp',
    'title':    'Court-Ready Reports',
    'sub':      'Verify evidence integrity anytime, anywhere',
  },
];

const String _marqueeText =
    // '🔒 All evidence is cryptographically hashed and stored on Ethereum Sepolia   ➤   '
    'శివ సాయి కటింగ్ చేయించుకుంటున్నాడు, మీసాలు తీసేస్తున్నాడు  ➤'
    '📍 GPS coordinates are automatically captured during evidence upload   ➤   '
    '🛡️ Evidence integrity can be verified anytime via the Verify tab   ➤   '
    '⚠️ Never share your login credentials with anyone   ➤   '
    '📋 All actions are logged in the audit trail for accountability   ➤   '
    '🏛️ This system complies with Government of India digital evidence standards   ➤   ';

// ─── Sponsor placeholder images ───────────────────────────────────────────────
const List<Map<String, String>> _sponsors = [
  {'url': 'https://digitalpolice.gov.in/Content/images/4.jpg', 'name': 'Ministry of Home'},
  {'url': 'https://digitalpolice.gov.in/Content/images/11.png', 'name': 'Digital India'},
  {'url': 'https://digitalpolice.gov.in/Content/images/5.jpg', 'name': 'NIC'},
  {'url': 'https://digitalpolice.gov.in/Content/images/1.jpg', 'name': 'MeiTY'},
  {'url': 'https://services.ecourts.gov.in/ecourtindia_v6/images/Justice_Logo.png', 'name': 'CBI'},
];

// ═══════════════════════════════════════════════════════════════════════════════
// HOME SCREEN
// ═══════════════════════════════════════════════════════════════════════════════
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Banner — uses very large page count for infinite loop effect
  static const int _virtualCount  = 50000;
  static const int _realCount     = 5;
  late PageController _bannerCtrl;
  int _currentBanner = 0;
  Timer? _bannerTimer;

  // Data
  List<CaseModel>     _myCases     = [];
  List<EvidenceModel> _myEvidences = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    // Start in the middle of the virtual list so both directions work
    final startPage = (_virtualCount ~/ 2).toInt();
    _bannerCtrl = PageController(initialPage: startPage);
    _currentBanner = startPage % _realCount;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _load();
      _startBannerTimer();
    });
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _bannerCtrl.dispose();
    super.dispose();
  }

  // ── Load data ─────────────────────────────────────────────────────────────
  Future<void> _load() async {
    setState(() => _loading = true);
    final user = context.read<AuthProvider>().user;
    if (user == null) { setState(() => _loading = false); return; }

    try {
      final allCases = await SupabaseService.instance.fetchCases();
      final allEvs   = await SupabaseService.instance
          .fetchEvidenceByOfficer(user.name, limit: 5);
      final caseIds  = allEvs.map((e) => e.caseId).toSet();
      // final myCases  = allCases
      //     .where((c) => caseIds.contains(c.caseId))
      //     .take(5)
      //     .toList();
      final myCases = allCases
    .where((c) => caseIds.contains(c.caseId))
    .toList()

  // 🔥 SORT BY LATEST UPDATED TIME
  ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt))

  // 🔥 TAKE TOP 5 AFTER SORTING
  ..retainWhere((_,) => true);

final topCases = myCases.take(5).toList();


      if (mounted) setState(() {
        _myCases     = myCases;
        _myEvidences = allEvs;
        _loading     = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── Banner timer — loops left→right continuously ──────────────────────────
  void _startBannerTimer() {
    _bannerTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!mounted || !_bannerCtrl.hasClients) return;
      final nextPage = (_bannerCtrl.page ?? 0).toInt() + 1;
      _bannerCtrl.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
      );
    });
  }

  // ── Navigate to case file ─────────────────────────────────────────────────
  void _openCaseFile(String caseId) {
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => _CaseFileNavigator(caseId: caseId),
    ));
  }

  

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;

    return Scaffold(
      backgroundColor: _C.surface,
      body: RefreshIndicator(
        color: _C.navyLight,
        onRefresh: _load,
        child: CustomScrollView(
          slivers: [

            // ── Govt Header ────────────────────────────────────────────────
            SliverToBoxAdapter(child: _GovHeader(
                    officerName: user?.name ?? '',
                      role: user?.role ?? '',
                     station: user?.station ?? '',
                             ),
                         ),

            // ── Marquee Notice Bar ─────────────────────────────────────────
            SliverToBoxAdapter(child: _MarqueeBar()),

            // ── Auto-scroll Banners ────────────────────────────────────────
            SliverToBoxAdapter(child: _BannerSection(
              ctrl: _bannerCtrl,
              currentBanner: _currentBanner,
              onPageChanged: (page) {
                setState(() => _currentBanner = page % _realCount);
              },
            )),

            // ── My Recent Cases ────────────────────────────────────────────
            SliverToBoxAdapter(child: _SectionHeader(
              title: 'My Recent Cases',
              icon:  Icons.folder_special_outlined,
              sub:   'Latest 5 cases you are involved in',
            )),
            SliverToBoxAdapter(child: _loading
                ? _Loader()
                : _myCases.isEmpty
                    ? _EmptyCard('No cases found for your account')
                    : _MyCasesList(
                        cases: _myCases,
                        onTap: _openCaseFile)),

            // ── My Recent Uploads ──────────────────────────────────────────
            SliverToBoxAdapter(child: _SectionHeader(
              title: 'My Recent Uploads',
              icon:  Icons.upload_file_outlined,
              sub:   'Latest 5 evidences you uploaded',
            )),
            SliverToBoxAdapter(child: _loading
                ? _Loader()
                : _myEvidences.isEmpty
                    ? _EmptyCard('No evidence uploads found')
                    : _MyEvidencesList(
                        evidences: _myEvidences,
                        onCaseTap: _openCaseFile)),

            // ── Evidence Types Supported ───────────────────────────────────
            SliverToBoxAdapter(child: _SectionHeader(
              title: 'Evidence Types Supported',
              icon:  Icons.category_outlined,
              sub:   'All supported evidence formats',
            )),
            SliverToBoxAdapter(child: _EvidenceTypesScroll()),

            // ── Footer ────────────────────────────────────────────────────
            SliverToBoxAdapter(child: _Footer()),

            // ── Sponsor Marquee ────────────────────────────────────────────
            SliverToBoxAdapter(child: _SponsorMarquee()),

            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// GOVT HEADER
// ═══════════════════════════════════════════════════════════════════════════════
class _GovHeader extends StatelessWidget {
  final String officerName, role, station;
  const _GovHeader({
  required this.officerName,
  required this.role,
  required this.station,
});
  @override
  Widget build(BuildContext context) {
    return Container(
      color: _C.navy,
      child: SafeArea(
        bottom: false,
        child: Column(children: [
          // Main header row
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Indian Emblem
                _EmblemLogo(),
                const SizedBox(width: 12),
                // Title block
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'भारत सरकार  |  GOVERNMENT OF INDIA',
                      style: TextStyle(color: _C.gold, fontSize: 9,
                          fontWeight: FontWeight.w700, letterSpacing: 0.5),
                    ),
                    const SizedBox(height: 3),
                    const Text('EvidenceSecure',
                        style: TextStyle(color: Colors.white,
                            fontSize: 21, fontWeight: FontWeight.w800,
                            letterSpacing: 0.5)),
                    Text('Digital Police Evidence Management',
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.6),
                            fontSize: 10)),
                  ],
                )),
                const SizedBox(width: 10),
              
                Column(
  mainAxisAlignment: MainAxisAlignment.center,
  children: [
    _G20Logo(),
  ],
),
              ],
            ),
          ),
          // Officer info strip
          Container(
  width: double.infinity,
  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
  color: _C.navyLight.withValues(alpha: 0.45),
  child: Row(
    children: [
      const Icon(
        Icons.person_outline,
        color: _C.gold,
        size: 12,
      ),
      const SizedBox(width: 6),

      Expanded(
        child: Text(
          officerName.isEmpty
              ? 'Loading…'
              : '  ${officerName.toUpperCase()}     •     ${_rLabel(role)} ',
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
            fontWeight: FontWeight.w500, // 🔥 slightly better look
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ),
    ],
  ),
),
          // Gold gradient divider
          Container(height: 3,
              decoration: const BoxDecoration(
                  gradient: LinearGradient(
                      colors: [_C.gold, Color(0xFF8B6914)]))),
        ]),
      ),
    );
  }

  String _rLabel(String r) {
    switch (r) {
      case 'police': return 'Police Officer';
      case 'court':  return 'Court Official';
      case 'admin':  return 'Administrator';
      default:       return r;
    }
  }
}



class _EmblemLogo extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: 52,
    height: 52,
    decoration: const BoxDecoration(
      shape: BoxShape.circle,
    ),
    child: ClipOval(
      child: Image.network(
        'https://www.shutterstock.com/image-vector/indian-national-emblem-ashokas-lion-260nw-2535022975.jpg',
        fit: BoxFit.cover, // 🔥 fills entire circle
        errorBuilder: (_, __, ___) => const Icon(
          Icons.account_balance_outlined,
          color: _C.gold,
          size: 32,
        ),
        loadingBuilder: (_, child, prog) => prog == null
            ? child
            : const Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: _C.gold,
                  ),
                ),
              ),
      ),
    ),
  );
}

class _G20Logo extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
        // color: Colors.white.withValues(alpha: 0.08),
        color: const Color.fromARGB(255, 255, 255, 255),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
            color: const Color.fromARGB(255, 247, 245, 241).withValues(alpha: 0.3))),
    padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 1),
    child: Image.network(
      'https://digitalpolice.gov.in/Content/images/G20themeandlogo.png',
      height: 50, width: 80, fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => const Icon(
          Icons.person_outlined, color: _C.gold, size: 24),
      loadingBuilder: (_, child, prog) => prog == null ? child
          : const SizedBox(width: 80, height: 50,
              child: Center(child: SizedBox(width: 14, height: 14,
                  child: CircularProgressIndicator(
                      strokeWidth: 1.5, color: _C.gold)))),
    ));
}


// ═══════════════════════════════════════════════════════════════
// MARQUEE NOTICE BAR — PERFECT INFINITE LOOP (NO BREAK)
// ═══════════════════════════════════════════════════════════════
class _MarqueeBar extends StatefulWidget {
  const _MarqueeBar({super.key});

  @override
  State<_MarqueeBar> createState() => _MarqueeBarState();
}

class _MarqueeBarState extends State<_MarqueeBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  // 🔥 Duplicate text to remove gap
  late final String _loopText = _marqueeText + _marqueeText;

  // 🔥 Dynamic speed control
  Duration _getDuration(String text) {
    const speed = 60.0; // smaller = slower
    final estimatedWidth = text.length * 12.0;
    final seconds = estimatedWidth / speed;
    return Duration(milliseconds: (seconds * 1000).toInt());
  }

  @override
  void initState() {
    super.initState();

    _ctrl = AnimationController(vsync: this);

    Future.delayed(const Duration(seconds: 1), () {
      if (!mounted) return;

      _ctrl.duration = _getDuration(_loopText);
      _ctrl.repeat(); // 🔥 infinite loop
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textWidth = _loopText.length * 12.0;

    return Container(
      height: 30,
      color: _C.navyLight,
      child: Row(
        children: [
          // 🔶 NOTICE LABEL
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            color: _C.gold,
            alignment: Alignment.center,
            child: const Text(
              'NOTICE',
              style: TextStyle(
                color: _C.navy,
                fontSize: 10,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
              ),
            ),
          ),

          // 🔁 SCROLLING TEXT (NO GAP)
          Expanded(
            child: ClipRect(
              child: AnimatedBuilder(
                animation: _ctrl,
                builder: (_, __) {
                  return Transform.translate(
                    offset: Offset(-(_ctrl.value * textWidth), 0),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 12),
                      child: Text(
                        _loopText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.visible,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
// ══════════════════════════════════════════════════════════════════════
// BANNER SECTION — infinite loop left→right with real images
// ═══════════════════════════════════════════════════════════════════════════════
class _BannerSection extends StatelessWidget {
  final PageController ctrl;
  final int currentBanner;
  final Function(int) onPageChanged;

  static const int _virtual = 50000;
  static const int _real    = 5;

  const _BannerSection({required this.ctrl,
      required this.currentBanner, required this.onPageChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 4),
      child: Column(children: [
        SizedBox(
          height: 170,
          child: PageView.builder(
            controller: ctrl,
            itemCount: _virtual,
            onPageChanged: onPageChanged,
            itemBuilder: (_, virtualIdx) {
              final i = virtualIdx % _real;
              final b = _banners[i];
              return _BannerCard(
                imageUrl: b['imageUrl'] as String,
                title:    b['title']   as String,
                sub:      b['sub']     as String,
                index:    i,
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        // Dot indicators
        Row(mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_real, (i) => AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: i == currentBanner ? 20 : 6,
          height: 6,
          decoration: BoxDecoration(
              color: i == currentBanner ? _C.gold : _C.borderGrey,
              borderRadius: BorderRadius.circular(3))))),
        const SizedBox(height: 4),
      ]),
    );
  }
}

class _BannerCard extends StatelessWidget {
  final String imageUrl, title, sub;
  final int index;
  const _BannerCard({required this.imageUrl, required this.title,
      required this.sub, required this.index});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: _C.gold.withValues(alpha: 0.25)),
          boxShadow: [BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 8, offset: const Offset(0, 3))]),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(children: [
          // Background image
          Positioned.fill(
            child: Image.network(
              imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                  color: _C.navyLight,
                  child: const Center(child: Icon(
                      Icons.image_outlined,
                      color: Colors.white24, size: 48))),
              loadingBuilder: (_, child, prog) => prog == null
                  ? child
                  : Container(
                      color: _C.navy,
                      child: const Center(child: CircularProgressIndicator(
                          color: _C.gold, strokeWidth: 2))),
            ),
          ),
          // Dark gradient overlay
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                  gradient: LinearGradient(
                      begin: Alignment.centerRight,
                      end: Alignment.centerLeft,
                      colors: [
                        Colors.transparent,
                        _C.navy.withValues(alpha: 0.85),
                      ])),
            ),
          ),
          // Text content
          Positioned(
            left: 18, top: 0, bottom: 0,
            child: SizedBox(
              width: MediaQuery.of(context).size.width * 0.55,
              child: Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  mainAxisAlignment: MainAxisAlignment.end,
  children: [
    const SizedBox(height: 20), // 🔥 pushes content downward
    Text(title,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 15,
          fontWeight: FontWeight.w800,
          height: 1.2,
        )),
    const SizedBox(height: 6),
    Text(sub,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.75),
          fontSize: 11,
          height: 1.3,
        )),
    const SizedBox(height: 12), // 🔥 bottom spacing
  ],
)
            ),
          ),
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// MY RECENT CASES
// ═══════════════════════════════════════════════════════════════════════════════
class _MyCasesList extends StatelessWidget {
  final List<CaseModel> cases;
  final Function(String) onTap;
  const _MyCasesList({required this.cases, required this.onTap});
  @override
  Widget build(BuildContext context) => Column(
    children: cases.map((c) =>
        _CaseTile(caseModel: c, onTap: () => onTap(c.caseId))).toList());
}

class _CaseTile extends StatelessWidget {
  final CaseModel caseModel;
  final VoidCallback onTap;
  const _CaseTile({required this.caseModel, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final open = caseModel.status.toLowerCase() == 'open';
    final sc   = open ? _C.success : _C.error;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: _C.cardBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _C.borderGrey),
            boxShadow: [BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 6, offset: const Offset(0, 2))]),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: _C.navyLight.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.folder_special_outlined,
                color: _C.navyLight, size: 22)),
          const SizedBox(width: 12),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(caseModel.caseId,
                  style: const TextStyle(color: _C.navyLight,
                      fontSize: 13, fontWeight: FontWeight.w800,
                      fontFamily: 'monospace')),
              const SizedBox(height: 2),
              Text(caseModel.title,
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _C.textDark,
                      fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 3),
              Row(children: [
                const Icon(Icons.location_city_outlined,
                    size: 10, color: _C.textMid),
                const SizedBox(width: 3),
                Flexible(child: Text(caseModel.station,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: _C.textMid, fontSize: 10))),
                const SizedBox(width: 10),
                const Icon(Icons.update_outlined,
                    size: 10, color: _C.textMid),
                const SizedBox(width: 3),
                Text(DateFormatter.formatRelative(caseModel.updatedAt),
                    style: const TextStyle(
                        color: _C.textMid, fontSize: 10)),
              ]),
            ],
          )),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                  color: sc.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: sc.withValues(alpha: 0.3))),
              child: Text(caseModel.status.toUpperCase(),
                  style: TextStyle(color: sc, fontSize: 9,
                      fontWeight: FontWeight.w800))),
            const SizedBox(height: 6),
            const Icon(Icons.arrow_forward_ios,
                size: 12, color: _C.textMid),
          ]),
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// MY RECENT UPLOADS
// ═══════════════════════════════════════════════════════════════════════════════
class _MyEvidencesList extends StatelessWidget {
  final List<EvidenceModel> evidences;
  final Function(String) onCaseTap;
  const _MyEvidencesList({required this.evidences, required this.onCaseTap});
  @override
  Widget build(BuildContext context) => Column(
    children: evidences.map((e) =>
        _EvTile(evidence: e, onTap: () => onCaseTap(e.caseId))).toList());
}

class _EvTile extends StatelessWidget {
  final EvidenceModel evidence;
  final VoidCallback onTap;
  const _EvTile({required this.evidence, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tc = _evTypeColor(evidence.fileType);
    final ti = _evTypeIcon(evidence.fileType);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: _C.cardBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _C.borderGrey),
            boxShadow: [BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 6, offset: const Offset(0, 2))]),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start,
            children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
                color: tc.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8)),
            child: Icon(ti, color: tc, size: 20)),
          const SizedBox(width: 12),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Case ID tag
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                    color: _C.navyLight.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(4)),
                child: Text(evidence.caseId,
                    style: const TextStyle(color: _C.navyLight,
                        fontSize: 9, fontWeight: FontWeight.w700,
                        fontFamily: 'monospace'))),
              const SizedBox(height: 4),
              // Description — 2 lines
              Text(
                evidence.description.isEmpty
                    ? '${evidence.fileType[0].toUpperCase()}'
                      '${evidence.fileType.substring(1)} Evidence'
                    : evidence.description,
                maxLines: 2, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _C.textDark,
                    fontSize: 12, fontWeight: FontWeight.w600,
                    height: 1.3)),
              const SizedBox(height: 4),
              Row(children: [
                const Icon(Icons.access_time_outlined,
                    size: 10, color: _C.textMid),
                const SizedBox(width: 3),
                Flexible(child: Text(
                    DateFormatter.format(evidence.timestamp),
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: _C.textMid, fontSize: 10))),
              ]),
            ],
          )),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.start, children: [
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                  color: tc.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                      color: tc.withValues(alpha: 0.25))),
              child: Text(evidence.fileType.toUpperCase(),
                  style: TextStyle(color: tc, fontSize: 8,
                      fontWeight: FontWeight.w800))),
            const SizedBox(height: 6),
            const Icon(Icons.arrow_forward_ios,
                size: 12, color: _C.textMid),
          ]),
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// EVIDENCE TYPES HORIZONTAL SCROLL
// ═══════════════════════════════════════════════════════════════════════════════
class _EvidenceTypesScroll extends StatelessWidget {
  static const _types = [
    {'type': 'Image',    'icon': 'image',    'ext': 'JPG · PNG · HEIC',
     'color': '0xFF1D4ED8', 'bg': '0xFFEFF6FF'},
    {'type': 'Video',    'icon': 'video',    'ext': 'MP4 · MOV · AVI',
     'color': '0xFF7C3AED', 'bg': '0xFFF5F3FF'},
    {'type': 'Document', 'icon': 'document', 'ext': 'PDF · DOC · TXT',
     'color': '0xFF0F766E', 'bg': '0xFFF0FDFA'},
    {'type': 'Audio',    'icon': 'audio',    'ext': 'MP3 · WAV · AAC',
     'color': '0xFFB45309', 'bg': '0xFFFFFBEB'},
    {'type': 'Forensic', 'icon': 'forensic', 'ext': 'Any format',
     'color': '0xFF374151', 'bg': '0xFFF9FAFB'},
  ];

  IconData _icon(String n) {
    switch (n) {
      case 'image':    return Icons.image_outlined;
      case 'video':    return Icons.videocam_outlined;
      case 'document': return Icons.description_outlined;
      case 'audio':    return Icons.audiotrack_outlined;
      default:         return Icons.biotech_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 106,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 6),
        itemCount: _types.length,
        itemBuilder: (_, i) {
          final t     = _types[i];
          final color = Color(int.parse(t['color']!));
          final bg    = Color(int.parse(t['bg']!));
          return Container(
            width: 108,
            margin: const EdgeInsets.only(right: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: color.withValues(alpha: 0.2)),
                boxShadow: [BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 4, offset: const Offset(0, 2))]),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8)),
                  child: Icon(_icon(t['icon']!),
                      color: color, size: 18)),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t['type']!, style: TextStyle(
                        color: color, fontSize: 12,
                        fontWeight: FontWeight.w800)),
                    const SizedBox(height: 1),
                    Text(t['ext']!, style: const TextStyle(
                        color: _C.textMid, fontSize: 9),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// FOOTER
// ═══════════════════════════════════════════════════════════════════════════════
class _Footer extends StatefulWidget {
  @override
  State<_Footer> createState() => _FooterState();
}

class _FooterState extends State<_Footer> {
  String? _expanded;

  static const Map<String, String> _policies = {
    'Privacy Policy':
        'EvidenceSecure collects only the minimum data required to operate the digital evidence management system. '
        'Officer credentials, GPS locations, and device identifiers are collected solely for chain-of-custody '
        'documentation and are never shared with third parties.',
    'Copyright Policy':
        '© 2026 Government of India – Ministry of Home Affairs. All content, code, and evidence records '
        'stored in EvidenceSecure are protected under the Copyright Act, 1957. Unauthorised reproduction '
        'or distribution is strictly prohibited.',
    'Hyperlink Policy':
        'Links to external government portals are provided for informational purposes only. '
        'EvidenceSecure does not endorse or take responsibility for the content of external websites. '
        'Users should verify the authenticity of any linked resource.',
    'Accessibility Statement':
        'EvidenceSecure is committed to ensuring digital accessibility for all users including those '
        'with disabilities. We strive to conform to WCAG 2.1 AA standards. If you experience any '
        'accessibility barriers, please contact your system administrator.',
    'Terms & Conditions':
        'Access to EvidenceSecure is restricted to authorised government personnel only. '
        'Misuse of this system, including unauthorised access, tampering with evidence records, '
        'or sharing login credentials, is a criminal offence under applicable Indian law.',
    'Sitemap':
        '• Home Screen — Latest cases and evidence uploads\n'
        '• Upload Evidence — Multi-file evidence upload with IPFS & blockchain\n'
        '• Verify Evidence — Integrity check via SHA-256 and blockchain\n'
        '• Profile — Officer information and account management',
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(0, 16, 0, 0),
      decoration: const BoxDecoration(
          color: _C.navy,
          border: Border(top: BorderSide(color: _C.gold, width: 2))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Footer header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: Row(children: [
              const Icon(Icons.account_balance_outlined,
                  color: _C.gold, size: 18),
              const SizedBox(width: 8),
              Column(crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                const Text('Government of India',
                    style: TextStyle(color: _C.gold,
                        fontSize: 12, fontWeight: FontWeight.w800)),
                Text('Ministry of Home Affairs',
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.6),
                        fontSize: 10)),
              ]),
            ]),
          ),
          const Divider(color: Color(0xFF1E3A5F), height: 1),

          // Policy links — expandable
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: Text('LEGAL & POLICIES',
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.4),
                    fontSize: 9, fontWeight: FontWeight.w700,
                    letterSpacing: 1.2)),
          ),
          ..._policies.entries.map((entry) => _PolicyItem(
            title:    entry.key,
            content:  entry.value,
            isOpen:   _expanded == entry.key,
            onTap: () => setState(() =>
                _expanded = _expanded == entry.key ? null : entry.key),
          )),

          // Copyright bar
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 12),
            color: Colors.black.withValues(alpha: 0.3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Text(
                  '© 2026 Government of India  |  EvidenceSecure v1.0',
                  style: TextStyle(color: Colors.white54,
                      fontSize: 10, fontWeight: FontWeight.w500),
                  textAlign: TextAlign.center),
                const SizedBox(height: 2),
                Text('Powered by Supabase · IPFS (Pinata) · Ethereum Sepolia',
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.3),
                        fontSize: 9),
                    textAlign: TextAlign.center),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PolicyItem extends StatelessWidget {
  final String title, content;
  final bool isOpen;
  final VoidCallback onTap;
  const _PolicyItem({required this.title, required this.content,
      required this.isOpen, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: 16, vertical: 10),
          child: Row(children: [
            Icon(isOpen
                ? Icons.expand_less_outlined
                : Icons.expand_more_outlined,
                color: _C.gold, size: 16),
            const SizedBox(width: 8),
            Expanded(child: Text(title,
                style: const TextStyle(color: Colors.white70,
                    fontSize: 12, fontWeight: FontWeight.w600))),
          ]),
        ),
      ),
      if (isOpen)
        Padding(
          padding: const EdgeInsets.fromLTRB(40, 0, 16, 10),
          child: Text(content,
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.5),
                  fontSize: 11, height: 1.5))),
      Divider(color: Colors.white.withValues(alpha: 0.05),
          height: 1, indent: 16),
    ]);
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// SPONSOR MARQUEE — animated horizontal image scroll
// ═══════════════════════════════════════════════════════════════════════════════
class _SponsorMarquee extends StatefulWidget {
  @override
  State<_SponsorMarquee> createState() => _SponsorMarqueeState();
}

class _SponsorMarqueeState extends State<_SponsorMarquee>
    with SingleTickerProviderStateMixin {
  late ScrollController _scrollCtrl;
  Timer? _scrollTimer;

  @override
  void initState() {
    super.initState();
    _scrollCtrl = ScrollController();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _autoScroll();
    });
  }

  void _autoScroll() {
    _scrollTimer = Timer.periodic(
      const Duration(milliseconds: 40), // 🔥 smoother speed
      (_) {
        if (!mounted || !_scrollCtrl.hasClients) return;

        final max = _scrollCtrl.position.maxScrollExtent;
        final cur = _scrollCtrl.offset;

        if (cur >= max) {
          _scrollCtrl.jumpTo(0);
        } else {
          _scrollCtrl.animateTo(
            cur + 1.2, // 🔥 smooth movement
            duration: const Duration(milliseconds: 40),
            curve: Curves.linear,
          );
        }
      },
    );
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _scrollTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allSponsors = [..._sponsors, ..._sponsors, ..._sponsors];

    return Container(
      color: _C.cardBg,
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Row(
              children: [
                Container(
                  width: 3,
                  height: 14,
                  decoration: BoxDecoration(
                    color: _C.gold,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'ASSOCIATED ORGANISATIONS',
                  style: TextStyle(
                    color: _C.textDark,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),

          SizedBox(
            height: 70,
            child: ListView.builder(
              controller: _scrollCtrl,
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              itemCount: allSponsors.length,
              itemBuilder: (_, i) {
                final s = allSponsors[i % _sponsors.length];

                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: const BoxDecoration(), // ❌ no box
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.network(
                        s['url']!,
                        height: 40,
                        width: 90,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.account_balance_outlined,
                          color: _C.navyLight,
                          size: 22,
                        ),
                        loadingBuilder: (_, child, prog) =>
                            prog == null
                                ? child
                                : const SizedBox(
                                    width: 90,
                                    height: 40,
                                    child: Center(
                                      child: SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 1.5,
                                          color: _C.navyLight,
                                        ),
                                      ),
                                    ),
                                  ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        s['name']!,
                        style: const TextStyle(
                          color: _C.textMid,
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// SHARED WIDGETS
// ═══════════════════════════════════════════════════════════════════════════════

class _SectionHeader extends StatelessWidget {
  final String title, sub;
  final IconData icon;
  const _SectionHeader({required this.title, required this.sub,
      required this.icon});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 18, 14, 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.center,
          children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
              color: _C.navyLight.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, color: _C.navyLight, size: 16)),
        const SizedBox(width: 10),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(
                color: _C.textDark, fontSize: 14,
                fontWeight: FontWeight.w800)),
            Text(sub, style: const TextStyle(
                color: _C.textMid, fontSize: 10)),
          ],
        )),
        Container(
          padding: const EdgeInsets.symmetric(
              horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
              color: _C.navyLight.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                  color: _C.navyLight.withValues(alpha: 0.15))),
          child: const Text('LATEST 5',
              style: TextStyle(color: _C.navyLight, fontSize: 8,
                  fontWeight: FontWeight.w800, letterSpacing: 0.5))),
      ]),
    );
  }
}

class _Loader extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(24),
    child: Center(child: CircularProgressIndicator(
        color: _C.navyLight, strokeWidth: 2)));
}

class _EmptyCard extends StatelessWidget {
  final String msg;
  const _EmptyCard(this.msg);
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.fromLTRB(14, 0, 14, 8),
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
        color: _C.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _C.borderGrey)),
    child: Center(child: Text(msg,
        style: const TextStyle(color: _C.textMid, fontSize: 13))));
}

// ═══════════════════════════════════════════════════════════════════════════════
// CASE FILE NAVIGATOR — pre-loads case and opens CaseFileScreen
// ═══════════════════════════════════════════════════════════════════════════════
class _CaseFileNavigator extends StatefulWidget {
  final String caseId;
  const _CaseFileNavigator({required this.caseId});
  @override
  State<_CaseFileNavigator> createState() => _CaseFileNavigatorState();
}

class _CaseFileNavigatorState extends State<_CaseFileNavigator> {
  CaseModel? _case;
  List<EvidenceModel> _evidences = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final c = await SupabaseService.instance.fetchCaseById(widget.caseId);
      final e = await SupabaseService.instance
          .fetchEvidenceByCase(widget.caseId);
      if (mounted) setState(() {
        _case = c; _evidences = e; _loading = false;
      });
    } catch (ex) {
      if (mounted) setState(() {
        _error = ex.toString(); _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(
      backgroundColor: _C.surface,
      body: Center(child: CircularProgressIndicator(color: _C.navyLight)));

    if (_error != null) return Scaffold(
      backgroundColor: _C.surface,
      appBar: AppBar(backgroundColor: _C.navy,
          title: Text(widget.caseId,
              style: const TextStyle(color: _C.gold))),
      body: Center(child: Text(_error!,
          style: const TextStyle(color: _C.error))));

    return CaseFileScreen(
        caseModel: _case,
        evidences: _evidences,
        caseId: widget.caseId);
  }
}