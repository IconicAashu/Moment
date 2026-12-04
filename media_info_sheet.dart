import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/theme/theme_extensions.dart';
import '../../features/media/data/media_actions_service.dart';
import '../../features/media/domain/media_info.dart';
import '../../features/media/domain/media_item.dart';
import 'moment_button.dart';

/// Displays file metadata and EXIF location details for a MediaItem.
Future<void> showMediaInfoSheet(BuildContext context, MediaItem item) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.colors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppDimensions.radiusSheet),
      ),
    ),
    builder: (_) => _MediaInfoSheet(item: item),
  );
}

class _MediaInfoSheet extends ConsumerStatefulWidget {
  const _MediaInfoSheet({required this.item});

  final MediaItem item;

  @override
  ConsumerState<_MediaInfoSheet> createState() => _MediaInfoSheetState();
}

class _MediaInfoSheetState extends ConsumerState<_MediaInfoSheet> {
  MediaInfo? _info;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final info =
        await ref.read(mediaActionsServiceProvider).getMediaInfo(widget.item);
    if (!mounted) return;
    setState(() {
      _info = info;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final item = widget.item;

    final resolution = (item.width > 0 && item.height > 0)
        ? '${item.width} × ${item.height}'
        : 'Unknown';
    final format = item.mimeType.isNotEmpty
        ? item.mimeType.toUpperCase()
        : item.displayName.split('.').last.toUpperCase();

    final created = _info?.dateCreated.millisecondsSinceEpoch != null &&
            _info!.dateCreated.millisecondsSinceEpoch > 0
        ? _formatDateTime(_info!.dateCreated)
        : _formatDateTime(item.dateTaken);

    final modified = _info?.dateModified.millisecondsSinceEpoch != null &&
            _info!.dateModified.millisecondsSinceEpoch > 0
        ? _formatDateTime(_info!.dateModified)
        : _formatDateTime(
            DateTime.fromMillisecondsSinceEpoch(item.dateModifiedSec * 1000),
          );

    final location = _loading
        ? 'Reading metadata...'
        : (_info != null && _info!.hasLocation
            ? '${_info!.latitude!.toStringAsFixed(5)}, ${_info!.longitude!.toStringAsFixed(5)}'
            : 'No location metadata');

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.space24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('File Information', style: typography.title2),
            const SizedBox(height: AppDimensions.space16),
            _InfoRow(label: 'Filename', value: item.displayName),
            _InfoRow(label: 'File size', value: formatFileSize(item.sizeBytes)),
            _InfoRow(label: 'Resolution', value: resolution),
            _InfoRow(label: 'Format', value: format),
            _InfoRow(label: 'Date created', value: created),
            _InfoRow(label: 'Date modified', value: modified),
            _InfoRow(label: 'Location', value: location),
            if (_info?.cameraModel != null)
              _InfoRow(label: 'Device', value: _info!.cameraModel!),
            Divider(color: colors.separator, height: AppDimensions.space24),
            MomentButton(
              label: 'Close',
              isFullWidth: true,
              variant: MomentButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDateTime(DateTime dt) {
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '${dt.year}-$m-$d  $h:$min';
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112.0,
            child: Text(
              label,
              style: typography.footnote.copyWith(color: colors.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: typography.callout.copyWith(color: colors.textPrimary),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}
