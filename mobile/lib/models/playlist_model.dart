class PlaylistModel {
  final String id;
  final String name;
  final String description;
  final String? coverPath;
  final List<String> songIds;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  PlaylistModel({
    required this.id,
    required this.name,
    required this.description,
    this.coverPath,
    required this.songIds,
    this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'description': description,
        'coverPath': coverPath,
        'songIds': songIds,
        'createdAt': createdAt?.millisecondsSinceEpoch,
        'updatedAt': updatedAt?.millisecondsSinceEpoch,
      };

  factory PlaylistModel.fromMap(Map<String, dynamic> map) => PlaylistModel(
        id: map['id'] as String,
        name: map['name'] as String,
        description: map['description'] as String,
        coverPath: map['coverPath'] as String?,
        songIds: List<String>.from(map['songIds'] ?? []),
        createdAt: map['createdAt'] != null
            ? DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int)
            : null,
        updatedAt: map['updatedAt'] != null
            ? DateTime.fromMillisecondsSinceEpoch(map['updatedAt'] as int)
            : null,
      );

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
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PlaylistModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      coverPath: coverPath ?? this.coverPath,
      songIds: songIds ?? this.songIds,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

