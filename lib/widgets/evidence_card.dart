import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/evidence_model.dart';
import '../providers/evidence_provider.dart';
import '../core/utils/utils.dart';
// import 'file_preview.dart';
import 'file_preview_widget.dart';

class EvidenceCard extends StatelessWidget {
  final EvidenceModel evidence;
  const EvidenceCard({super.key, required this.evidence});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Container(
        decoration: BoxDecoration(
          color: theme.cardTheme.color,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE0E4EA), width: 0.5),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Preview ────────────────────────────────────────────────
              if (evidence.hasCid &&
                  evidence.fileType == 'image')
                FilePreviewWidget(
                  cid: evidence.cid,
                  fileType: evidence.fileType,
                ),

              // ── Description ────────────────────────────────────────────
              Row(
                children: [
                  _FileTypeIcon(fileType: evidence.fileType),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          evidence.description.isEmpty
                              ? 'Evidence #${evidence.evidenceId.substring(0, 8)}'
                              : evidence.description,
                          style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'By ${evidence.officerUploader} · '
                          '${DateFormatter.formatRelative(evidence.createdAt)}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // ── Hash / CID ─────────────────────────────────────────────
              if (evidence.hasCid) ...[
                const SizedBox(height: 8),
                _MonoText(
                    prefix: 'CID',
                    value: evidence.cid),
              ],
              if (evidence.hash.isNotEmpty) ...[
                const SizedBox(height: 2),
                _MonoText(
                    prefix: 'SHA256',
                    value: evidence.hash),
              ],

              // ── Actions ────────────────────────────────────────────────
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed:
                          evidence.hasCid ? () => _verify(context) : null,
                      icon: const Icon(Icons.verified_outlined, size: 16),
                      label: const Text('Verify'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        textStyle: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: evidence.hasCid
                          ? () => _download(context)
                          : null,
                      icon: const Icon(Icons.download_outlined, size: 16),
                      label: const Text('Download'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        textStyle: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _verify(BuildContext context) {
    context.read<EvidenceProvider>().verifyEvidence(evidence);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Verification started — check Verify tab'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _download(BuildContext context) {
    final url = IpfsHelper.cidToUrl(evidence.cid);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('IPFS URL: $url'),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: 'Copy',
          onPressed: () {
            // Copy to clipboard
          },
        ),
      ),
    );
  }
}

// ─── File Type Icon ───────────────────────────────────────────────────────────

class _FileTypeIcon extends StatelessWidget {
  final String fileType;
  const _FileTypeIcon({required this.fileType});

  IconData get _icon {
    switch (fileType.toLowerCase()) {
      case 'image':
        return Icons.image_outlined;
      case 'video':
        return Icons.videocam_outlined;
      case 'audio':
        return Icons.audiotrack_outlined;
      case 'forensic':
        return Icons.biotech_outlined;
      default:
        return Icons.insert_drive_file_outlined;
    }
  }

  Color get _color {
    switch (fileType.toLowerCase()) {
      case 'image':
        return Colors.blue;
      case 'video':
        return Colors.purple;
      case 'audio':
        return Colors.orange;
      case 'forensic':
        return Colors.teal;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: _color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(_icon, color: _color, size: 20),
    );
  }
}

// ─── Mono text ────────────────────────────────────────────────────────────────

class _MonoText extends StatelessWidget {
  final String prefix;
  final String value;
  const _MonoText({required this.prefix, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          '$prefix: ',
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: Colors.grey[500]),
        ),
        Expanded(
          child: Text(
            value.length > 28
                ? '${value.substring(0, 28)}...'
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
    );
  }
}