import 'package:flutter/material.dart';

class TreeSpecies {
  final String id;
  final String name;
  final String description;
  final int costCoins;
  final Color primaryColor;
  final Color secondaryColor;
  final Color accentColor;
  final Color trunkColor;
  final IconData icon;

  const TreeSpecies({
    required this.id,
    required this.name,
    required this.description,
    required this.costCoins,
    required this.primaryColor,
    required this.secondaryColor,
    required this.accentColor,
    required this.trunkColor,
    required this.icon,
  });

  static const List<TreeSpecies> all = [
    TreeSpecies(
      id: 'pine',
      name: 'Cedar Pine',
      description: 'Steady evergreen that thrives in quiet focus.',
      costCoins: 0,
      primaryColor: Color(0xFF059669),
      secondaryColor: Color(0xFF10B981),
      accentColor: Color(0xFF6EE7B7),
      trunkColor: Color(0xFF78350F),
      icon: Icons.park,
    ),
    TreeSpecies(
      id: 'oak',
      name: 'Meadow Oak',
      description: 'Strong broad canopy for deep work sessions.',
      costCoins: 0,
      primaryColor: Color(0xFF16A34A),
      secondaryColor: Color(0xFF4ADE80),
      accentColor: Color(0xFFBBF7D0),
      trunkColor: Color(0xFF6B4423),
      icon: Icons.nature,
    ),
    TreeSpecies(
      id: 'sakura',
      name: 'Sakura',
      description: 'Calm cherry blossoms symbolizing mindful progress.',
      costCoins: 80,
      primaryColor: Color(0xFFEC4899),
      secondaryColor: Color(0xFFF472B6),
      accentColor: Color(0xFFFCE7F3),
      trunkColor: Color(0xFF5C3A21),
      icon: Icons.local_florist,
    ),
    TreeSpecies(
      id: 'maple',
      name: 'Autumn Maple',
      description: 'Warm amber foliage earned through consistency.',
      costCoins: 120,
      primaryColor: Color(0xFFEA580C),
      secondaryColor: Color(0xFFF59E0B),
      accentColor: Color(0xFFFDE68A),
      trunkColor: Color(0xFF5B3719),
      icon: Icons.eco,
    ),
    TreeSpecies(
      id: 'bamboo',
      name: 'Zen Bamboo',
      description: 'Tall, resilient stalks for rhythmic sprints.',
      costCoins: 150,
      primaryColor: Color(0xFF0D9488),
      secondaryColor: Color(0xFF2DD4BF),
      accentColor: Color(0xFF99F6E4),
      trunkColor: Color(0xFF115E59),
      icon: Icons.grass,
    ),
    TreeSpecies(
      id: 'wisteria',
      name: 'Violet Wisteria',
      description: 'Graceful cascading blooms for long flow states.',
      costCoins: 220,
      primaryColor: Color(0xFF7C3AED),
      secondaryColor: Color(0xFFA78BFA),
      accentColor: Color(0xFFEDE9FE),
      trunkColor: Color(0xFF4C3022),
      icon: Icons.spa,
    ),
  ];

  static TreeSpecies byId(String id) {
    return all.firstWhere(
      (s) => s.id == id,
      orElse: () => all.first,
    );
  }
}
