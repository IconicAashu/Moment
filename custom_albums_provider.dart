import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/custom_album.dart';

const _kCustomAlbumsKey = 'moment_custom_albums';

/// Local persistent manager for user-created custom albums (kept separate from system folders).
final customAlbumsProvider =
    NotifierProvider<CustomAlbumsNotifier, List<CustomAlbum>>(
  CustomAlbumsNotifier.new,
);

class CustomAlbumsNotifier extends Notifier<List<CustomAlbum>> {
  @override
  List<CustomAlbum> build() {
    _load();
    return const [];
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kCustomAlbumsKey);
      if (raw == null || !ref.mounted) return;
      final decoded = jsonDecode(raw) as List<dynamic>;
      state = decoded
          .whereType<Map<String, dynamic>>()
          .map(CustomAlbum.fromJson)
          .toList(growable: false);
    } catch (_) {}
  }

  Future<void> _persist(List<CustomAlbum> albums) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kCustomAlbumsKey,
        jsonEncode(albums.map((a) => a.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<CustomAlbum> createAlbum(String name) async {
    final trimmed = name.trim();
    final album = CustomAlbum(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: trimmed.isEmpty ? 'Untitled Album' : trimmed,
      itemUris: const [],
      createdAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    final next = [album, ...state];
    state = next;
    await _persist(next);
    return album;
  }

  Future<void> renameAlbum(String id, String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    final next = state
        .map((a) => a.id == id ? a.copyWith(name: trimmed) : a)
        .toList(growable: false);
    state = next;
    await _persist(next);
  }

  Future<void> deleteAlbum(String id) async {
    final next = state.where((a) => a.id != id).toList(growable: false);
    state = next;
    await _persist(next);
  }

  Future<void> addMediaToAlbum(String albumId, String contentUri) async {
    await addItemsToAlbum(albumId, [contentUri]);
  }

  /// Adds [contentUris] to [albumId] without duplicating existing entries.
  /// Returns the number of newly added items.
  Future<int> addItemsToAlbum(String albumId, List<String> contentUris) async {
    if (contentUris.isEmpty) return 0;
    int addedCount = 0;
    final next = state.map((a) {
      if (a.id != albumId) return a;
      final existing = a.itemUris.toSet();
      final additions = <String>[];
      for (final uri in contentUris) {
        if (existing.add(uri)) {
          additions.add(uri);
        }
      }
      if (additions.isEmpty) return a;
      addedCount = additions.length;
      return a.copyWith(itemUris: [...additions, ...a.itemUris]);
    }).toList(growable: false);

    if (addedCount > 0) {
      state = next;
      await _persist(next);
    }
    return addedCount;
  }

  Future<void> removeMediaFromAlbum(String albumId, String contentUri) async {
    final next = state.map((a) {
      if (a.id != albumId) return a;
      return a.copyWith(
        itemUris: a.itemUris.where((u) => u != contentUri).toList(growable: false),
      );
    }).toList(growable: false);
    state = next;
    await _persist(next);
  }
}
