class PlaylistModel {
  final String id;
  final String name;
  final String description;
  final String? coverPath;
  final List<String> songIds;

  PlaylistModel({
    required this.id,
    required this.name,
    required this.description,
    this.coverPath,
    required this.songIds,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'coverPath': coverPath,
        'songIds': songIds,
      };

  factory PlaylistModel.fromJson(Map<String, dynamic> json) => PlaylistModel(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String,
        coverPath: json['coverPath'] as String?,
        songIds: List<String>.from(json['songIds'] ?? []),
      );

  PlaylistModel copyWith({
    String? id,
    String? name,
    String? description,
    String? coverPath,
    List<String>? songIds,
  }) {
    return PlaylistModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      coverPath: coverPath ?? this.coverPath,
      songIds: songIds ?? this.songIds,
    );
  }
}
