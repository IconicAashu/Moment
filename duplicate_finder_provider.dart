import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../media/data/media_actions_service.dart';
import '../../media/domain/media_item.dart';
import '../../media/presentation/media_library_provider.dart';
import '../data/duplicate_scanner_service.dart';
import '../domain/duplicate_finder.dart';

@immutable
class DuplicateFinderState {
  const DuplicateFinderState({
    this.isScanning = false,
    this.processedCount = 0,
    this.totalCount = 0,
    this.hasScanned = false,
    this.result = const DuplicateScanResult(),
    this.keepOverrides = const {},
    this.selectedForDeleteUris = const {},
  });

  final bool isScanning;
  final int processedCount;
  final int totalCount;
  final bool hasScanned;
  final DuplicateScanResult result;
  final Map<String, String> keepOverrides;
  final Set<String> selectedForDeleteUris;

  double get progress =>
      totalCount > 0 ? (processedCount / totalCount).clamp(0.0, 1.0) : 0.0;

  String keepUriFor(DuplicateGroup group) =>
      keepOverrides[group.id] ?? group.keepUri;

  int get selectedDeleteBytes {
    int total = 0;
    for (final group in result.allGroups) {
      for (final item in group.items) {
        if (selectedForDeleteUris.contains(item.contentUri)) {
          total += item.sizeBytes;
        }
      }
    }
    return total;
  }

  DuplicateFinderState copyWith({
    bool? isScanning,
    int? processedCount,
    int? totalCount,
    bool? hasScanned,
    DuplicateScanResult? result,
    Map<String, String>? keepOverrides,
    Set<String>? selectedForDeleteUris,
  }) {
    return DuplicateFinderState(
      isScanning: isScanning ?? this.isScanning,
      processedCount: processedCount ?? this.processedCount,
      totalCount: totalCount ?? this.totalCount,
      hasScanned: hasScanned ?? this.hasScanned,
      result: result ?? this.result,
      keepOverrides: keepOverrides ?? this.keepOverrides,
      selectedForDeleteUris:
          selectedForDeleteUris ?? this.selectedForDeleteUris,
    );
  }
}

final duplicateFinderProvider =
    NotifierProvider<DuplicateFinderNotifier, DuplicateFinderState>(
  DuplicateFinderNotifier.new,
);

class DuplicateFinderNotifier extends Notifier<DuplicateFinderState> {
  @override
  DuplicateFinderState build() => const DuplicateFinderState();

  Future<void> startScan() async {
    if (state.isScanning) return;
    final library = ref.read(mediaLibraryProvider);
    if (library.isLoading && library.items.isEmpty) return;
    if (!library.permissionStatus.hasAccess || library.items.isEmpty) {
      state = state.copyWith(
        hasScanned: true,
        result: const DuplicateScanResult(),
      );
      return;
    }

    state = state.copyWith(
      isScanning: true,
      processedCount: 0,
      totalCount: library.items.length,
    );

    final scanner = ref.read(duplicateScannerServiceProvider);
    final result = await scanner.scanDuplicates(
      library.items,
      onProgress: (processed, total) {
        if (!ref.mounted) return;
        state = state.copyWith(processedCount: processed, totalCount: total);
      },
    );
    if (!ref.mounted) return;

    // Pre-select duplicate copies (keeping the original copy in each group)
    final preSelected = <String>{};
    for (final group in result.allGroups) {
      for (final item in group.items) {
        if (item.contentUri != group.keepUri) {
          preSelected.add(item.contentUri);
        }
      }
    }

    state = state.copyWith(
      isScanning: false,
      hasScanned: true,
      processedCount: result.processedCount,
      result: result,
      keepOverrides: const {},
      selectedForDeleteUris: preSelected,
    );
  }

  Future<void> cancelScan() async {
    if (!state.isScanning) return;
    await ref.read(duplicateScannerServiceProvider).cancelScan();
  }

  void setKeepCopy(DuplicateGroup group, String keepUri) {
    final nextKeep = Map<String, String>.from(state.keepOverrides);
    nextKeep[group.id] = keepUri;

    final nextSelected = Set<String>.from(state.selectedForDeleteUris);
    // Ensure the newly kept copy is never marked for deletion
    nextSelected.remove(keepUri);
    for (final item in group.items) {
      if (item.contentUri != keepUri) {
        nextSelected.add(item.contentUri);
      }
    }

    state = state.copyWith(
      keepOverrides: nextKeep,
      selectedForDeleteUris: nextSelected,
    );
  }

  void toggleDeleteItem(DuplicateGroup group, String contentUri) {
    if (contentUri == state.keepUriFor(group)) return;
    final nextSelected = Set<String>.from(state.selectedForDeleteUris);
    if (!nextSelected.add(contentUri)) {
      nextSelected.remove(contentUri);
    }
    state = state.copyWith(selectedForDeleteUris: nextSelected);
  }

  void toggleSelectGroup(DuplicateGroup group) {
    final keepUri = state.keepUriFor(group);
    final deletable = group.items
        .where((e) => e.contentUri != keepUri)
        .map((e) => e.contentUri)
        .toList();
    final allSelected =
        deletable.every((u) => state.selectedForDeleteUris.contains(u));
    final nextSelected = Set<String>.from(state.selectedForDeleteUris);
    if (allSelected) {
      nextSelected.removeAll(deletable);
    } else {
      nextSelected.addAll(deletable);
    }
    state = state.copyWith(selectedForDeleteUris: nextSelected);
  }

  Future<bool> deleteSelected() async {
    if (state.selectedForDeleteUris.isEmpty) return false;

    final targetItems = <MediaItem>[];
    for (final group in state.result.allGroups) {
      for (final item in group.items) {
        if (state.selectedForDeleteUris.contains(item.contentUri)) {
          targetItems.add(item);
        }
      }
    }
    if (targetItems.isEmpty) return false;

    final ok =
        await ref.read(mediaActionsServiceProvider).moveToTrash(targetItems);
    if (!ok || !ref.mounted) return false;

    final deletedUris = targetItems.map((e) => e.contentUri).toSet();
    List<DuplicateGroup> prune(List<DuplicateGroup> groups) {
      return groups
          .map(
            (g) => DuplicateGroup(
              id: g.id,
              category: g.category,
              items: g.items
                  .where((m) => !deletedUris.contains(m.contentUri))
                  .toList(growable: false),
              keepUri: g.keepUri,
            ),
          )
          .where((g) => g.items.length >= 2)
          .toList(growable: false);
    }

    state = state.copyWith(
      result: DuplicateScanResult(
        exactPhotoGroups: prune(state.result.exactPhotoGroups),
        similarPhotoGroups: prune(state.result.similarPhotoGroups),
        duplicateVideoGroups: prune(state.result.duplicateVideoGroups),
        processedCount: state.result.processedCount,
        wasCancelled: state.result.wasCancelled,
      ),
      selectedForDeleteUris: const {},
    );

    await ref.read(mediaLibraryProvider.notifier).refreshMedia(silent: true);
    return true;
  }
}
