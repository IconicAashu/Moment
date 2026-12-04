import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../media/domain/media_item.dart';

/// Tracks selected media item contentUris for multi-selection mode.
final mediaSelectionProvider =
    NotifierProvider<MediaSelectionNotifier, Set<String>>(
  MediaSelectionNotifier.new,
);

class MediaSelectionNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => const <String>{};

  bool get isSelectionMode => state.isNotEmpty;

  void enterWith(MediaItem item) {
    state = {item.contentUri};
  }

  void toggle(MediaItem item) {
    final next = Set<String>.from(state);
    if (!next.add(item.contentUri)) {
      next.remove(item.contentUri);
    }
    state = next;
  }

  void selectAll(List<MediaItem> items) {
    state = items.map((e) => e.contentUri).toSet();
  }

  void clear() {
    if (state.isNotEmpty) {
      state = const <String>{};
    }
  }
}
