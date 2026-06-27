import 'package:flutter/material.dart';

enum BadgeType {
  streak,
  milestone,
  explorer
}

class BadgeModel {
  final String id;
  final String name;
  final String description;
  final String iconAsset;
  final BadgeType type;
  final int requiredValue;
  final bool isUnlocked;
  final DateTime? unlockedAt;

  BadgeModel({
    required this.id,
    required this.name,
    required this.description,
    required this.iconAsset,
    required this.type,
    required this.requiredValue,
    this.isUnlocked = false,
    this.unlockedAt,
  });

  BadgeModel copyWith({
    bool? isUnlocked,
    DateTime? unlockedAt,
  }) {
    return BadgeModel(
      id: id,
      name: name,
      description: description,
      iconAsset: iconAsset,
      type: type,
      requiredValue: requiredValue,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      unlockedAt: unlockedAt ?? this.unlockedAt,
    );
  }
}
