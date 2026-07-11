import 'package:flutter/material.dart';
import '../core/constants/config.dart';

class FilePreviewWidget extends StatelessWidget {
  final String cid;
  final String fileType;

  const FilePreviewWidget({
    super.key,
    required this.cid,
    required this.fileType,
  });

  String get _url => '${AppConfig.ipfsGateway}/$cid';

  @override
  Widget build(BuildContext context) {
    if (fileType == 'image') {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.network(
          _url,
          height: 160,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _Placeholder(
            icon: Icons.broken_image_outlined,
            label: 'Image unavailable',
          ),
          loadingBuilder: (_, child, progress) {
            if (progress == null) return child;
            return Container(
              height: 160,
              color: Colors.grey[100],
              child: const Center(child: CircularProgressIndicator()),
            );
          },
        ),
      );
    }

    // Non-image: show placeholder with icon
    return _Placeholder(
      icon: _iconForType(fileType),
      label: fileType[0].toUpperCase() + fileType.substring(1),
    );
  }

  IconData _iconForType(String type) {
    switch (type) {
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
}

class _Placeholder extends StatelessWidget {
  final IconData icon;
  final String label;
  const _Placeholder({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 80,
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 28, color: Colors.grey[400]),
            const SizedBox(height: 4),
            Text(label,
                style: TextStyle(color: Colors.grey[400], fontSize: 12)),
          ],
        ),
      ),
    );
  }
}