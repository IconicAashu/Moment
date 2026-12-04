import 'package:material_ui/material_ui.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/theme/theme_extensions.dart';
import '../../features/media/domain/media_sort_filter.dart';
import 'moment_button.dart';

Future<void> showMediaSortFilterSheet(
  BuildContext context, {
  required MediaSortOption currentSort,
  required MediaFilterConfig currentFilter,
  required ValueChanged<MediaSortOption> onSortChanged,
  required ValueChanged<MediaFilterType> onFilterTypeChanged,
  required ValueChanged<DateTimeRange?> onDateRangeChanged,
  required VoidCallback onReset,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.colors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppDimensions.radiusSheet),
      ),
    ),
    builder: (sheetContext) {
      return _MediaSortFilterSheet(
        initialSort: currentSort,
        initialFilter: currentFilter,
        onSortChanged: onSortChanged,
        onFilterTypeChanged: onFilterTypeChanged,
        onDateRangeChanged: onDateRangeChanged,
        onReset: onReset,
      );
    },
  );
}

class _MediaSortFilterSheet extends StatefulWidget {
  const _MediaSortFilterSheet({
    required this.initialSort,
    required this.initialFilter,
    required this.onSortChanged,
    required this.onFilterTypeChanged,
    required this.onDateRangeChanged,
    required this.onReset,
  });

  final MediaSortOption initialSort;
  final MediaFilterConfig initialFilter;
  final ValueChanged<MediaSortOption> onSortChanged;
  final ValueChanged<MediaFilterType> onFilterTypeChanged;
  final ValueChanged<DateTimeRange?> onDateRangeChanged;
  final VoidCallback onReset;

  @override
  State<_MediaSortFilterSheet> createState() => _MediaSortFilterSheetState();
}

class _MediaSortFilterSheetState extends State<_MediaSortFilterSheet> {
  late MediaSortOption _sort;
  late MediaFilterConfig _filter;

  @override
  void initState() {
    super.initState();
    _sort = widget.initialSort;
    _filter = widget.initialFilter;
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: now,
      initialDateRange: _filter.dateRange,
      builder: (ctx, child) {
        return Theme(
          data: Theme.of(ctx).copyWith(
            colorScheme: Theme.of(ctx).colorScheme.copyWith(
                  primary: context.colors.accent,
                ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (picked != null && mounted) {
      setState(() => _filter = _filter.copyWith(dateRange: picked));
      widget.onDateRangeChanged(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.68,
        maxChildSize: 0.90,
        minChildSize: 0.45,
        builder: (_, controller) {
          return ListView(
            controller: controller,
            padding: const EdgeInsets.all(AppDimensions.space24),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Sort & Filter', style: typography.title2),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _sort = MediaSortOption.newestFirst;
                        _filter = const MediaFilterConfig();
                      });
                      widget.onReset();
                    },
                    child: Text(
                      'Reset',
                      style: typography.callout.copyWith(
                        color: colors.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.space16),
              Text('Sort By', style: typography.headline),
              const SizedBox(height: AppDimensions.space8),
              Wrap(
                spacing: AppDimensions.space8,
                runSpacing: AppDimensions.space8,
                children: MediaSortOption.values.map((opt) {
                  final selected = opt == _sort;
                  return ChoiceChip(
                    label: Text(
                      opt.label,
                      style: typography.footnote.copyWith(
                        color: selected ? Colors.white : colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    selected: selected,
                    onSelected: (_) {
                      setState(() => _sort = opt);
                      widget.onSortChanged(opt);
                    },
                    selectedColor: colors.accent,
                    backgroundColor: colors.surfaceSecondary,
                    side: BorderSide(
                      color: selected ? colors.accent : colors.separator,
                      width: 0.5,
                    ),
                    shape: const StadiumBorder(),
                    showCheckmark: false,
                  );
                }).toList(),
              ),
              const SizedBox(height: AppDimensions.space20),
              Text('Filter Media', style: typography.headline),
              const SizedBox(height: AppDimensions.space8),
              Wrap(
                spacing: AppDimensions.space8,
                runSpacing: AppDimensions.space8,
                children: MediaFilterType.values.map((type) {
                  final selected = type == _filter.filterType;
                  return ChoiceChip(
                    label: Text(
                      type.label,
                      style: typography.footnote.copyWith(
                        color: selected ? Colors.white : colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    selected: selected,
                    onSelected: (_) {
                      setState(
                        () => _filter = _filter.copyWith(filterType: type),
                      );
                      widget.onFilterTypeChanged(type);
                    },
                    selectedColor: colors.accent,
                    backgroundColor: colors.surfaceSecondary,
                    side: BorderSide(
                      color: selected ? colors.accent : colors.separator,
                      width: 0.5,
                    ),
                    shape: const StadiumBorder(),
                    showCheckmark: false,
                  );
                }).toList(),
              ),
              const SizedBox(height: AppDimensions.space20),
              Text('Date Range', style: typography.headline),
              const SizedBox(height: AppDimensions.space8),
              Row(
                children: [
                  Expanded(
                    child: MomentButton(
                      label: _filter.dateRange == null
                          ? 'Select Custom Date Range'
                          : '${_fmt(_filter.dateRange!.start)} – ${_fmt(_filter.dateRange!.end)}',
                      variant: MomentButtonVariant.secondary,
                      onPressed: _pickDateRange,
                    ),
                  ),
                  if (_filter.dateRange != null) ...[
                    const SizedBox(width: AppDimensions.space8),
                    IconButton(
                      tooltip: 'Clear date range',
                      onPressed: () {
                        setState(
                          () => _filter = _filter.copyWith(clearDateRange: true),
                        );
                        widget.onDateRangeChanged(null);
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppDimensions.space24),
              MomentButton(
                label: 'Done',
                isFullWidth: true,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          );
        },
      ),
    );
  }

  String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

Future<void> showAlbumSortSheet(
  BuildContext context, {
  required AlbumSortOption currentSort,
  required ValueChanged<AlbumSortOption> onSortChanged,
}) {
  final colors = context.colors;
  final typography = context.typography;

  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: colors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppDimensions.radiusSheet),
      ),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.space24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Sort Albums', style: typography.title2),
              const SizedBox(height: AppDimensions.space12),
              ...AlbumSortOption.values.map((opt) {
                final selected = opt == currentSort;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(opt.label, style: typography.callout),
                  trailing: selected
                      ? Icon(Icons.check_rounded, color: colors.accent)
                      : null,
                  onTap: () {
                    onSortChanged(opt);
                    Navigator.pop(sheetContext);
                  },
                );
              }),
            ],
          ),
        ),
      );
    },
  );
}
