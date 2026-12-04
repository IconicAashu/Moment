import 'package:flutter/foundation.dart';

@immutable
class CustomAlbum {
  const CustomAlbum({
    required this.id,
    required this.name,
    required this.itemUris,
    required this.createdAtMs,
  });

  final String id;
  final String name;
  final List<String> itemUris;
  final int createdAtMs;

  CustomAlbum copyWith({
    String? name,
    List<String>? itemUris,
  }) {
    return CustomAlbum(
      id: id,
      name: name ?? this.name,
      itemUris: itemUris ?? this.itemUris,
      createdAtMs: createdAtMs,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'itemUris': itemUris,
        'createdAtMs': createdAtMs,
      };

  factory CustomAlbum.fromJson(Map<String, dynamic> json) {
    final rawUris = json['itemUris'] as List<dynamic>? ?? const [];
    return CustomAlbum(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Album',
      itemUris: rawUris.whereType<String>().toList(growable: false),
      createdAtMs: (json['createdAtMs'] as num?)?.toInt() ?? 0,
    );
  }
}
