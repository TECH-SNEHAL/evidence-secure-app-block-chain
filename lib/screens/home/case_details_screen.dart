import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/case_model.dart';
import '../../models/evidence_model.dart';
import '../../providers/case_provider.dart';
import '../../providers/evidence_provider.dart';
import '../../widgets/evidence_card.dart';
import '../../widgets/loading_widget.dart';
import '../../core/utils/utils.dart';

class CaseDetailsScreen extends StatefulWidget {
  final String caseId;
  const CaseDetailsScreen({super.key, required this.caseId});

  @override
  State<CaseDetailsScreen> createState() => _CaseDetailsScreenState();
}

class _CaseDetailsScreenState extends State<CaseDetailsScreen> {
  CaseModel? _case;
  bool _caseLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final caseModel =
        await context.read<CaseProvider>().getCaseById(widget.caseId);
    if (mounted) {
      setState(() {
        _case = caseModel;
        _caseLoading = false;
      });
    }
    if (mounted) {
      context
          .read<EvidenceProvider>()
          .loadEvidenceForCase(widget.caseId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('Case ${widget.caseId}'),
      ),
      body: _caseLoading
          ? const LoadingWidget(message: 'Loading case...')
          : CustomScrollView(
              slivers: [
                // ── Case Info Card ─────────────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: _case != null
                        ? _CaseInfoCard(caseModel: _case!)
                        : const SizedBox.shrink(),
                  ),
                ),

                // ── Evidence Header ────────────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                    child: Text(
                      'Evidence Items',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),

                // ── Evidence List ──────────────────────────────────────────
                Consumer<EvidenceProvider>(
                  builder: (ctx, evProv, _) {
                    if (evProv.caseLoading) {
                      return const SliverToBoxAdapter(
                        child:
                            LoadingWidget(message: 'Loading evidence...'),
                      );
                    }
                    if (evProv.caseEvidence.isEmpty) {
                      return SliverToBoxAdapter(
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Text(
                              'No evidence for this case',
                              style: theme.textTheme.bodyMedium
                                  ?.copyWith(color: Colors.grey),
                            ),
                          ),
                        ),
                      );
                    }
                    return SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (ctx, i) => EvidenceCard(
                          evidence: evProv.caseEvidence[i],
                        ),
                        childCount: evProv.caseEvidence.length,
                      ),
                    );
                  },
                ),
              ],
            ),
    );
  }
}

class _CaseInfoCard extends StatelessWidget {
  final CaseModel caseModel;
  const _CaseInfoCard({required this.caseModel});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    Color statusColor = caseModel.status == 'open'
        ? Colors.green
        : caseModel.status == 'closed'
            ? Colors.red
            : Colors.orange;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    caseModel.title,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: statusColor.withOpacity(0.4)),
                  ),
                  child: Text(
                    caseModel.status.toUpperCase(),
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _InfoRow(
                icon: Icons.category_outlined,
                label: 'Crime Type',
                value: caseModel.crimeType),
            _InfoRow(
                icon: Icons.location_city_outlined,
                label: 'Station',
                value: caseModel.station),
            _InfoRow(
                icon: Icons.badge_outlined,
                label: 'Lead Officer',
                value: caseModel.leadOfficer),
            _InfoRow(
                icon: Icons.gavel_outlined,
                label: 'Court Ref',
                value: caseModel.courtRef),
            _InfoRow(
                icon: Icons.calendar_today_outlined,
                label: 'Created',
                value: DateFormatter.format(caseModel.createdAt)),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: Colors.grey[500]),
          const SizedBox(width: 8),
          SizedBox(
            width: 100,
            child: Text(label,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: Colors.grey[500])),
          ),
          Expanded(
            child: Text(value.isEmpty ? '—' : value,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }
}