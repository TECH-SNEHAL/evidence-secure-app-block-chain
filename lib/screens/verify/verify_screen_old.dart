import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/evidence_model.dart';
import '../../providers/evidence_provider.dart';
import '../../repositories/evidence_repository.dart';
import '../../services/supabase_service.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/utils.dart';
import '../../widgets/loading_widget.dart';

class VerifyScreen extends StatefulWidget {
  const VerifyScreen({super.key});

  @override
  State<VerifyScreen> createState() => _VerifyScreenState();
}

class _VerifyScreenState extends State<VerifyScreen> {
  final _caseIdCtrl = TextEditingController();
  List<EvidenceModel> _evidenceList = [];
  bool _searching = false;
  String? _searchError;
  EvidenceModel? _selectedEvidence;

  @override
  void dispose() {
    _caseIdCtrl.dispose();
    super.dispose();
  }

  Future<void> _searchCase() async {
    final caseId = _caseIdCtrl.text.trim();
    if (caseId.isEmpty) return;

    setState(() {
      _searching = true;
      _searchError = null;
      _evidenceList = [];
      _selectedEvidence = null;
    });
    context.read<EvidenceProvider>().resetVerification();

    try {
      final list =
          await SupabaseService.instance.fetchEvidenceByCase(caseId);
      setState(() {
        _evidenceList = list;
        _searching = false;
        if (list.isEmpty) _searchError = 'No evidence found for this case.';
      });
    } catch (e) {
      setState(() {
        _searchError = 'Error: ${e.toString()}';
        _searching = false;
      });
    }
  }

  Future<void> _verify(EvidenceModel evidence) async {
    setState(() => _selectedEvidence = evidence);
    await context.read<EvidenceProvider>().verifyEvidence(evidence);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Verify Evidence')),
      body: Column(
        children: [
          // ── Search Bar ────────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(16),
            color: cs.primary.withOpacity(0.04),
            child: Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _caseIdCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Enter Case ID (e.g. FIR-2026-001)',
                      prefixIcon: Icon(Icons.search),
                      labelText: 'Case ID',
                    ),
                    onFieldSubmitted: (_) => _searchCase(),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: _searching ? null : _searchCase,
                  child: _searching
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2),
                        )
                      : const Text('Search'),
                ),
              ],
            ),
          ),

          Expanded(
            child: _searching
                ? const LoadingWidget(message: 'Searching...')
                : _searchError != null
                    ? _ErrorState(message: _searchError!)
                    : _evidenceList.isEmpty
                        ? _InitialState()
                        : _EvidenceResultList(
                            evidences: _evidenceList,
                            onVerify: _verify,
                            selectedEvidence: _selectedEvidence,
                          ),
          ),
        ],
      ),
    );
  }
}

// ─── Initial / Empty States ───────────────────────────────────────────────────

class _InitialState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.verified_outlined, size: 64, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text('Enter a Case ID to verify evidence',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: Colors.grey)),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  const _ErrorState({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(message,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
            textAlign: TextAlign.center),
      ),
    );
  }
}

// ─── Evidence Result List ─────────────────────────────────────────────────────

class _EvidenceResultList extends StatelessWidget {
  final List<EvidenceModel> evidences;
  final Function(EvidenceModel) onVerify;
  final EvidenceModel? selectedEvidence;

  const _EvidenceResultList({
    required this.evidences,
    required this.onVerify,
    required this.selectedEvidence,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: evidences.length,
      itemBuilder: (ctx, i) {
        final ev = evidences[i];
        final isSelected = selectedEvidence?.evidenceId == ev.evidenceId;
        return _EvidenceVerifyCard(
          evidence: ev,
          isSelected: isSelected,
          onVerify: () => onVerify(ev),
        );
      },
    );
  }
}

// ─── Evidence Verify Card ─────────────────────────────────────────────────────

class _EvidenceVerifyCard extends StatelessWidget {
  final EvidenceModel evidence;
  final bool isSelected;
  final VoidCallback onVerify;

  const _EvidenceVerifyCard({
    required this.evidence,
    required this.isSelected,
    required this.onVerify,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Icon(Icons.attach_file_outlined,
                    size: 18, color: cs.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    evidence.description.isEmpty
                        ? 'Evidence ${evidence.evidenceId.substring(0, 8)}'
                        : evidence.description,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w600),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Chip(
                  label: Text(evidence.fileType),
                  padding: EdgeInsets.zero,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Uploaded by ${evidence.officerUploader} · '
              '${DateFormatter.formatRelative(evidence.createdAt)}',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 4),
            _HashRow(label: 'CID', value: evidence.cid),
            _HashRow(label: 'Hash', value: evidence.hash),

            const SizedBox(height: 12),
            if (!isSelected)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: onVerify,
                  icon: const Icon(Icons.verified_user_outlined),
                  label: const Text('Verify Integrity'),
                ),
              )
            else
              Consumer<EvidenceProvider>(
                builder: (_, evProv, __) {
                  if (evProv.verifying) {
                    return const _VerifyingIndicator();
                  }
                  if (evProv.lastVerification != null) {
                    return _VerificationResultWidget(
                      result: evProv.lastVerification!,
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _HashRow extends StatelessWidget {
  final String label;
  final String value;
  const _HashRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        children: [
          SizedBox(
            width: 40,
            child: Text(label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey[500])),
          ),
          Expanded(
            child: Text(
              value.length > 30
                  ? '${value.substring(0, 30)}...'
                  : value,
              style: const TextStyle(
                fontSize: 11,
                fontFamily: 'monospace',
                color: Colors.blueGrey,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Verifying Indicator ──────────────────────────────────────────────────────

class _VerifyingIndicator extends StatelessWidget {
  const _VerifyingIndicator();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Row(
        children: [
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: 12),
          Text('Downloading from IPFS & verifying hash...'),
        ],
      ),
    );
  }
}

// ─── Verification Result Widget ───────────────────────────────────────────────

class _VerificationResultWidget extends StatelessWidget {
  final VerificationResult result;
  const _VerificationResultWidget({required this.result});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSafe = result.isSafe && !result.hasError;
    final bgColor =
        isSafe ? AppTheme.safeColor.withOpacity(0.08) : AppTheme.tamperedColor.withOpacity(0.08);
    final borderColor =
        isSafe ? AppTheme.safeColor.withOpacity(0.4) : AppTheme.tamperedColor.withOpacity(0.4);
    final iconColor =
        isSafe ? AppTheme.safeColor : AppTheme.tamperedColor;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isSafe ? Icons.verified_outlined : Icons.gpp_bad_outlined,
                color: iconColor,
                size: 28,
              ),
              const SizedBox(width: 10),
              Text(
                isSafe ? '✓ EVIDENCE SAFE' : '✗ EVIDENCE TAMPERED',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: iconColor,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          if (result.hasError) ...[
            const SizedBox(height: 8),
            Text('Error: ${result.error}',
                style: TextStyle(
                    color: AppTheme.tamperedColor, fontSize: 12)),
          ] else ...[
            const SizedBox(height: 10),
            _CheckRow(
              label: 'Database Hash Match',
              passed: result.dbHashMatch,
            ),
            _CheckRow(
              label: 'Blockchain Hash Match',
              passed: result.blockchainHashMatch,
              na: result.onChainHash == null,
            ),
            const Divider(height: 16),
            _MonoRow(
                label: 'Computed',
                value: result.computedHash),
            _MonoRow(
                label: 'Stored DB',
                value: result.storedHash),
            if (result.onChainHash != null)
              _MonoRow(
                  label: 'On-Chain',
                  value: result.onChainHash!),
          ],
        ],
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  final String label;
  final bool passed;
  final bool na;
  const _CheckRow(
      {required this.label, required this.passed, this.na = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(
            na
                ? Icons.remove_circle_outline
                : passed
                    ? Icons.check_circle_outline
                    : Icons.cancel_outlined,
            size: 16,
            color: na
                ? Colors.grey
                : passed
                    ? AppTheme.safeColor
                    : AppTheme.tamperedColor,
          ),
          const SizedBox(width: 8),
          Text(
            '$label: ${na ? 'N/A' : passed ? 'PASS' : 'FAIL'}',
            style: TextStyle(
              fontSize: 13,
              color: na
                  ? Colors.grey
                  : passed
                      ? AppTheme.safeColor
                      : AppTheme.tamperedColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _MonoRow extends StatelessWidget {
  final String label;
  final String value;
  const _MonoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 70,
            child: Text(label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey[500])),
          ),
          Expanded(
            child: Text(
              value.length > 24
                  ? '${value.substring(0, 24)}...'
                  : value,
              style: const TextStyle(
                  fontSize: 11, fontFamily: 'monospace'),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}