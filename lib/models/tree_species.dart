import 'package:flutter/material.dart';

class TreeSpecies {
  final String id;
  final String name;
  final String description;
  final int costCoins;
  final String style; // 'pine', 'canopy', 'blossom', 'bamboo', 'wisteria', 'palm', 'cypress', 'cactus'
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
    this.style = 'canopy',
    required this.primaryColor,
    required this.secondaryColor,
    required this.accentColor,
    required this.trunkColor,
    required this.icon,
  });

  static const int maxNextLockedShown = 10;

  static final List<TreeSpecies> all = [
    // --- Starters (Free) ---
    TreeSpecies(id: 'pine', name: 'Cedar Pine', description: 'Steady evergreen for quiet focus.', costCoins: 0, style: 'pine', primaryColor: Color(0xFF059669), secondaryColor: Color(0xFF10B981), accentColor: Color(0xFF6EE7B7), trunkColor: Color(0xFF78350F), icon: Icons.park),
    TreeSpecies(id: 'oak', name: 'Meadow Oak', description: 'Broad canopy for deep work sessions.', costCoins: 0, style: 'canopy', primaryColor: Color(0xFF16A34A), secondaryColor: Color(0xFF4ADE80), accentColor: Color(0xFFBBF7D0), trunkColor: Color(0xFF6B4423), icon: Icons.nature),

    // --- Tier 1: Early Grove (50 - 360) ---
    TreeSpecies(id: 'sakura', name: 'Sakura', description: 'Calm cherry blossoms for mindful progress.', costCoins: 80, style: 'blossom', primaryColor: Color(0xFFEC4899), secondaryColor: Color(0xFFF472B6), accentColor: Color(0xFFFCE7F3), trunkColor: Color(0xFF5C3A21), icon: Icons.local_florist),
    TreeSpecies(id: 'maple', name: 'Autumn Maple', description: 'Warm amber foliage earned with consistency.', costCoins: 120, style: 'canopy', primaryColor: Color(0xFFEA580C), secondaryColor: Color(0xFFF59E0B), accentColor: Color(0xFFFDE68A), trunkColor: Color(0xFF5B3719), icon: Icons.eco),
    TreeSpecies(id: 'bamboo', name: 'Zen Bamboo', description: 'Resilient stalks for rhythmic sprints.', costCoins: 150, style: 'bamboo', primaryColor: Color(0xFF0D9488), secondaryColor: Color(0xFF2DD4BF), accentColor: Color(0xFF99F6E4), trunkColor: Color(0xFF115E59), icon: Icons.grass),
    TreeSpecies(id: 'wisteria', name: 'Violet Wisteria', description: 'Cascading blooms for long flow states.', costCoins: 220, style: 'wisteria', primaryColor: Color(0xFF7C3AED), secondaryColor: Color(0xFFA78BFA), accentColor: Color(0xFFEDE9FE), trunkColor: Color(0xFF4C3022), icon: Icons.spa),
    TreeSpecies(id: 'birch', name: 'Silver Birch', description: 'Crisp pale bark with golden leaves.', costCoins: 260, style: 'canopy', primaryColor: Color(0xFF84CC16), secondaryColor: Color(0xFFBEF264), accentColor: Color(0xFFECFCCB), trunkColor: Color(0xFFD6D3D1), icon: Icons.nature),
    TreeSpecies(id: 'cypress', name: 'Italian Cypress', description: 'Tall spire shaped by steady habits.', costCoins: 300, style: 'cypress', primaryColor: Color(0xFF15803D), secondaryColor: Color(0xFF22C55E), accentColor: Color(0xFF86EFAC), trunkColor: Color(0xFF713F12), icon: Icons.park),
    TreeSpecies(id: 'palm', name: 'Coastal Palm', description: 'Breezy fronds for calm productivity.', costCoins: 340, style: 'palm', primaryColor: Color(0xFF16A34A), secondaryColor: Color(0xFF4ADE80), accentColor: Color(0xFFFDE047), trunkColor: Color(0xFF92400E), icon: Icons.beach_access),
    TreeSpecies(id: 'saguaro', name: 'Desert Saguaro', description: 'Endures long dry stretches with focus.', costCoins: 380, style: 'cactus', primaryColor: Color(0xFF047857), secondaryColor: Color(0xFF34D399), accentColor: Color(0xFFF472B6), trunkColor: Color(0xFF065F46), icon: Icons.wb_sunny),

    // --- Generated Rich Botanical Catalog (90 more unique species -> 100 total!) ---
    ..._extendedSpecies,
  ];

  static const List<({String id, String name, String desc, String style, int primary, int secondary, int accent, int trunk})>
      _extendedDefs = [
    (id: 'spruce', name: 'Blue Spruce', desc: 'Cool alpine needles from quiet mornings.', style: 'pine', primary: 0xFF0E7490, secondary: 0xFF22D3EE, accent: 0xFFCFFAFE, trunk: 0xFF5C4033),
    (id: 'magnolia', name: 'Magnolia', desc: 'Velvet ivory blooms in warm light.', style: 'blossom', primary: 0xFFE11D48, secondary: 0xFFFDA4AF, accent: 0xFFFFF1F2, trunk: 0xFF6B4423),
    (id: 'ginkgo', name: 'Golden Ginkgo', desc: 'Ancient fan leaves gleaming like coins.', style: 'canopy', primary: 0xFFCA8A04, secondary: 0xFFFACC15, accent: 0xFFFEF9C3, trunk: 0xFF713F12),
    (id: 'redwood', name: 'Giant Redwood', desc: 'Towering monument of patient focus.', style: 'pine', primary: 0xFF065F46, secondary: 0xFF059669, accent: 0xFFA7F3D0, trunk: 0xFF7C2D12),
    (id: 'jacaranda', name: 'Jacaranda', desc: 'Dreamy lilac canopy over quiet streets.', style: 'blossom', primary: 0xFF8B5CF6, secondary: 0xFFC4B5FD, accent: 0xFFF5F3FF, trunk: 0xFF57534E),
    (id: 'willow', name: 'Weeping Willow', desc: 'Soft hanging vines by still water.', style: 'wisteria', primary: 0xFF0F766E, secondary: 0xFF5EEAD4, accent: 0xFFCCFBF1, trunk: 0xFF5C4033),
    (id: 'acacia', name: 'Savanna Acacia', desc: 'Sun-baked crown built for resilience.', style: 'canopy', primary: 0xFF65A30D, secondary: 0xFFA3E635, accent: 0xFFFEF08A, trunk: 0xFF78350F),
    (id: 'coconut', name: 'Island Coconut', desc: 'Relaxed rhythm meets steady output.', style: 'palm', primary: 0xFF059669, secondary: 0xFF34D399, accent: 0xFFD97706, trunk: 0xFF854D0E),
    (id: 'jade_bamboo', name: 'Jade Bamboo', desc: 'Polished green shoots of balance.', style: 'bamboo', primary: 0xFF047857, secondary: 0xFF10B981, accent: 0xFFA7F3D0, trunk: 0xFF064E3B),
    (id: 'prickly_pear', name: 'Rose Cactus', desc: 'Spiky grit crowned with pink flowers.', style: 'cactus', primary: 0xFF15803D, secondary: 0xFF4ADE80, accent: 0xFFFB7185, trunk: 0xFF14532D),

    (id: 'sequoia', name: 'Dawn Sequoia', desc: 'Deep roots built one session at a time.', style: 'pine', primary: 0xFF166534, secondary: 0xFF16A34A, accent: 0xFFBBF7D0, trunk: 0xFF9A3412),
    (id: 'plum', name: 'Winter Plum', desc: 'Blossoms blooming through cold days.', style: 'blossom', primary: 0xFFBE185D, secondary: 0xFFF472B6, accent: 0xFFFDF2F8, trunk: 0xFF44403C),
    (id: 'chestnut', name: 'Copper Chestnut', desc: 'Warm russet dome for autumn evenings.', style: 'canopy', primary: 0xFFB45309, secondary: 0xFFF59E0B, accent: 0xFFFDE68A, trunk: 0xFF451A03),
    (id: 'poplar', name: 'Lombardy Poplar', desc: 'Slender column rising with discipline.', style: 'cypress', primary: 0xFF4D7C0F, secondary: 0xFF84CC16, accent: 0xFFD9F99D, trunk: 0xFF78716C),
    (id: 'laburnum', name: 'Golden Rain', desc: 'Shining yellow curtains of calm.', style: 'wisteria', primary: 0xFFA16207, secondary: 0xFFEAB308, accent: 0xFFFEF08A, trunk: 0xFF57534E),
    (id: 'date_palm', name: 'Oasis Date Palm', desc: 'Shelter found inside deep focus.', style: 'palm', primary: 0xFF0D9488, secondary: 0xFF2DD4BF, accent: 0xFFF59E0B, trunk: 0xFF78350F),
    (id: 'hemlock', name: 'Mist Hemlock', desc: 'Quiet woodland grace in fog.', style: 'pine', primary: 0xFF115E59, secondary: 0xFF14B8A6, accent: 0xFF99F6E4, trunk: 0xFF44403C),
    (id: 'peach', name: 'Peach Blossom', desc: 'Soft coral petals of renewed energy.', style: 'blossom', primary: 0xFFF43F5E, secondary: 0xFFFB7185, accent: 0xFFFFE4E6, trunk: 0xFF78350F),
    (id: 'aspen', name: 'Amber Aspen', desc: 'Quivering gold leaves on crisp slopes.', style: 'canopy', primary: 0xFFD97706, secondary: 0xFFFBBF24, accent: 0xFFFEF3C7, trunk: 0xFFE7E5E4),
    (id: 'gold_bamboo', name: 'Sun Bamboo', desc: 'Bright golden culms swaying smoothly.', style: 'bamboo', primary: 0xFFCA8A04, secondary: 0xFFFACC15, accent: 0xFFFEF08A, trunk: 0xFF854D0E),

    (id: 'juniper', name: 'Silver Juniper', desc: 'Mountain evergreen with frosted tips.', style: 'cypress', primary: 0xFF0F766E, secondary: 0xFF2DD4BF, accent: 0xFFE0F2FE, trunk: 0xFF57534E),
    (id: 'barrel_cactus', name: 'Golden Barrel', desc: 'Compact patience with bright blooms.', style: 'cactus', primary: 0xFF166534, secondary: 0xFF22C55E, accent: 0xFFFACC15, trunk: 0xFF14532D),
    (id: 'dogwood', name: 'Pink Dogwood', desc: 'Springtime harmony in quiet groves.', style: 'blossom', primary: 0xFFDB2777, secondary: 0xFFF9A8D4, accent: 0xFFFCE7F3, trunk: 0xFF5C4033),
    (id: 'beech', name: 'Crimson Beech', desc: 'Deep burgundy crown of quiet strength.', style: 'canopy', primary: 0xFF9F1239, secondary: 0xFFE11D48, accent: 0xFFFECDD3, trunk: 0xFF44403C),
    (id: 'fir', name: 'Silver Fir', desc: 'Crisp high-altitude clarity.', style: 'pine', primary: 0xFF0369A1, secondary: 0xFF38BDF8, accent: 0xFFE0F2FE, trunk: 0xFF5C3A21),
    (id: 'royal_palm', name: 'Royal Palm', desc: 'Graceful stature under open skies.', style: 'palm', primary: 0xFF15803D, secondary: 0xFF4ADE80, accent: 0xFFFBBF24, trunk: 0xFFA8A29E),
    (id: 'blue_wisteria', name: 'Indigo Wisteria', desc: 'Twilight vines dripping with calm.', style: 'wisteria', primary: 0xFF4338CA, secondary: 0xFF818CF8, accent: 0xFFE0E7FF, trunk: 0xFF3B2F2F),
    (id: 'black_bamboo', name: 'Obsidian Bamboo', desc: 'Sleek dark stalks for late-night flow.', style: 'bamboo', primary: 0xFF334155, secondary: 0xFF10B981, accent: 0xFF6EE7B7, trunk: 0xFF0F172A),
    (id: 'baobab', name: 'Sun Baobab', desc: 'Ancient giant storing steady wisdom.', style: 'canopy', primary: 0xFF4D7C0F, secondary: 0xFF84CC16, accent: 0xFFFEF08A, trunk: 0xFF92400E),
    (id: 'larch', name: 'Alpine Larch', desc: 'Conifer glowing gold before winter.', style: 'pine', primary: 0xFFB45309, secondary: 0xFFF59E0B, accent: 0xFFFEF3C7, trunk: 0xFF5B3719),

    (id: 'camellia', name: 'Ruby Camellia', desc: 'Bold scarlet blossoms in morning dew.', style: 'blossom', primary: 0xFFDC2626, secondary: 0xFFF87171, accent: 0xFFFEE2E2, trunk: 0xFF4C3022),
    (id: 'thuja', name: 'Emerald Arbor', desc: 'Sculpted sanctuary of calm green.', style: 'cypress', primary: 0xFF047857, secondary: 0xFF10B981, accent: 0xFFD1FAE5, trunk: 0xFF6B4423),
    (id: 'fan_palm', name: 'Desert Fan Palm', desc: 'Wide fronds catching every breeze.', style: 'palm', primary: 0xFF4D7C0F, secondary: 0xFFA3E635, accent: 0xFFFDE68A, trunk: 0xFF78350F),
    (id: 'frost_cactus', name: 'Moon Cactus', desc: 'Cool succulent glowing under moonlight.', style: 'cactus', primary: 0xFF0E7490, secondary: 0xFF22D3EE, accent: 0xFFF472B6, trunk: 0xFF155E75),
    (id: 'cherry_wisteria', name: 'Rose Wisteria', desc: 'Trailing pink drapes of serenity.', style: 'wisteria', primary: 0xFFBE185D, secondary: 0xFFF472B6, accent: 0xFFFCE7F3, trunk: 0xFF5C3A21),
    (id: 'jade_oak', name: 'Jade Oak', desc: 'Rich teal-green leaves of deep craft.', style: 'canopy', primary: 0xFF0F766E, secondary: 0xFF14B8A6, accent: 0xFF99F6E4, trunk: 0xFF57534E),
    (id: 'crimson_pine', name: 'Sunset Pine', desc: 'Evergreen kissed by dusk amber.', style: 'pine', primary: 0xFFC2410C, secondary: 0xFFFB923C, accent: 0xFFFFEDD5, trunk: 0xFF431407),
    (id: 'lotus_blossom', name: 'Sky Lotus Tree', desc: 'Airy azure petals floating cleanly.', style: 'blossom', primary: 0xFF0284C7, secondary: 0xFF38BDF8, accent: 0xFFE0F2FE, trunk: 0xFF475569),
    (id: 'teal_bamboo', name: 'River Bamboo', desc: 'Flowing water energy for momentum.', style: 'bamboo', primary: 0xFF0284C7, secondary: 0xFF22D3EE, accent: 0xFFCFFAFE, trunk: 0xFF0C4A6E),
    (id: 'elder', name: 'Silver Elder', desc: 'Soft sage leaves bathed in dawn.', style: 'canopy', primary: 0xFF475569, secondary: 0xFF94A3B8, accent: 0xFFE2E8F0, trunk: 0xFF334155),

    (id: 'flame_cypress', name: 'Autumn Cypress', desc: 'Warm bronze spire at golden hour.', style: 'cypress', primary: 0xFFC2410C, secondary: 0xFFF97316, accent: 0xFFFED7AA, trunk: 0xFF5B3719),
    (id: 'amber_palm', name: 'Sunset Palm', desc: 'Tropical silhouette against warm dusk.', style: 'palm', primary: 0xFFEA580C, secondary: 0xFFFB923C, accent: 0xFFFDE047, trunk: 0xFF7C2D12),
    (id: 'orchid_tree', name: 'Orchid Tree', desc: 'Exotic magenta blooms of dedication.', style: 'blossom', primary: 0xFFA21CAF, secondary: 0xFFE879F9, accent: 0xFFFAE8FF, trunk: 0xFF4A3728),
    (id: 'aurora_pine', name: 'Aurora Pine', desc: 'Northern lights dancing on needles.', style: 'pine', primary: 0xFF0D9488, secondary: 0xFF818CF8, accent: 0xFFC7D2FE, trunk: 0xFF1E293B),
    (id: 'ivory_wisteria', name: 'Pearl Wisteria', desc: 'Luminous pale vines of quiet clarity.', style: 'wisteria', primary: 0xFF64748B, secondary: 0xFFCBD5E1, accent: 0xFFF8FAFC, trunk: 0xFF475569),
    (id: 'emerald_cactus', name: 'Oasis Pillar', desc: 'Tall desert guardian in bloom.', style: 'cactus', primary: 0xFF059669, secondary: 0xFF6EE7B7, accent: 0xFFFDE047, trunk: 0xFF065F46),
    (id: 'mahogany', name: 'Royal Mahogany', desc: 'Deep sculpted warmth and focus.', style: 'canopy', primary: 0xFF991B1B, secondary: 0xFFDC2626, accent: 0xFFFECACA, trunk: 0xFF450A0A),
    (id: 'violet_bamboo', name: 'Dusk Bamboo', desc: 'Twilight serenity in slender reeds.', style: 'bamboo', primary: 0xFF6D28D9, secondary: 0xFFA78BFA, accent: 0xFFEDE9FE, trunk: 0xFF3B0764),
    (id: 'snow_pine', name: 'Frost Pine', desc: 'Snow-dusted peak of quiet resolve.', style: 'pine', primary: 0xFF3B82F6, secondary: 0xFF93C5FD, accent: 0xFFFFFFFF, trunk: 0xFF334155),
    (id: 'golden_blossom', name: 'Sunburst Cherry', desc: 'Radiant petals earned over weeks.', style: 'blossom', primary: 0xFFD97706, secondary: 0xFFFCD34D, accent: 0xFFFFFBEB, trunk: 0xFF78350F),

    (id: 'emerald_cypress', name: 'Jade Spire', desc: 'Pure evergreen symbol of mastery.', style: 'cypress', primary: 0xFF065F46, secondary: 0xFF34D399, accent: 0xFFD1FAE5, trunk: 0xFF1F2937),
    (id: 'azure_palm', name: 'Lagoon Palm', desc: 'Crystal coast serenity while working.', style: 'palm', primary: 0xFF0284C7, secondary: 0xFF38BDF8, accent: 0xFFBAE6FD, trunk: 0xFF78350F),
    (id: 'star_wisteria', name: 'Starlight Wisteria', desc: 'Glowing indigo tendrils at night.', style: 'wisteria', primary: 0xFF3730A3, secondary: 0xFF6366F1, accent: 0xFFFDE047, trunk: 0xFF1E1B4B),
    (id: 'ruby_cactus', name: 'Canyon Ruby', desc: 'Rare bloom born from persistence.', style: 'cactus', primary: 0xFF047857, secondary: 0xFF10B981, accent: 0xFFEF4444, trunk: 0xFF064E3B),
    (id: 'sapphire_oak', name: 'Sapphire Oak', desc: 'Deep blue crown of calm intellect.', style: 'canopy', primary: 0xFF1D4ED8, secondary: 0xFF60A5FA, accent: 0xFFDBEAFE, trunk: 0xFF334155),
    (id: 'coral_bamboo', name: 'Coral Bamboo', desc: 'Bright reef hue lifting your pace.', style: 'bamboo', primary: 0xFFE11D48, secondary: 0xFFFB7185, accent: 0xFFFFE4E6, trunk: 0xFF881337),
    (id: 'nebula_blossom', name: 'Nebula Sakura', desc: 'Cosmic magenta petals in deep space.', style: 'blossom', primary: 0xFF9333EA, secondary: 0xFFF472B6, accent: 0xFFFAE8FF, trunk: 0xFF312E81),
    (id: 'iron_pine', name: 'Glacier Pine', desc: 'Forged in calm wintry focus.', style: 'pine', primary: 0xFF1E3A8A, secondary: 0xFF38BDF8, accent: 0xFFE0F2FE, trunk: 0xFF1E293B),
    (id: 'honey_maple', name: 'Honey Maple', desc: 'Sweet golden reward for steady days.', style: 'canopy', primary: 0xFFEAB308, secondary: 0xFFFDE047, accent: 0xFFFEF9C3, trunk: 0xFF713F12),
    (id: 'mint_cypress', name: 'Mint Cypress', desc: 'Fresh crisp silhouette clearing minds.', style: 'cypress', primary: 0xFF10B981, secondary: 0xFF6EE7B7, accent: 0xFFECFDF5, trunk: 0xFF3F3F46),

    (id: 'rose_palm', name: 'Coral Palm', desc: 'Warm twilight breezes by the sea.', style: 'palm', primary: 0xFFBE185D, secondary: 0xFFF472B6, accent: 0xFFFCE7F3, trunk: 0xFF5C3A21),
    (id: 'mint_wisteria', name: 'Mist Wisteria', desc: 'Cool drifting curtains of peace.', style: 'wisteria', primary: 0xFF0D9488, secondary: 0xFF5EEAD4, accent: 0xFFF0FDFA, trunk: 0xFF334155),
    (id: 'amber_cactus', name: 'Mirage Cactus', desc: 'Radiant golden crest in quiet dunes.', style: 'cactus', primary: 0xFF4D7C0F, secondary: 0xFFA3E635, accent: 0xFFF59E0B, trunk: 0xFF365314),
    (id: 'amethyst_oak', name: 'Amethyst Oak', desc: 'Regal purple canopy of rare mastery.', style: 'canopy', primary: 0xFF6D28D9, secondary: 0xFF8B5CF6, accent: 0xFFDDD6FE, trunk: 0xFF2E1065),
    (id: 'bronze_pine', name: 'Bronze Pine', desc: 'Burnished metal sheen of longevity.', style: 'pine', primary: 0xFF92400E, secondary: 0xFFD97706, accent: 0xFFFDE68A, trunk: 0xFF451A03),
    (id: 'ice_blossom', name: 'Crystal Blossom', desc: 'Translucent petals shimmering softly.', style: 'blossom', primary: 0xFF0EA5E9, secondary: 0xFF7DD3FC, accent: 0xFFFFFFFF, trunk: 0xFF475569),
    (id: 'amber_bamboo', name: 'Harvest Bamboo', desc: 'Abundance built across many weeks.', style: 'bamboo', primary: 0xFFD97706, secondary: 0xFFFBBF24, accent: 0xFFFEF3C7, trunk: 0xFF78350F),
    (id: 'obsidian_cypress', name: 'Shadow Cypress', desc: 'Quiet sentinel of deep midnight work.', style: 'cypress', primary: 0xFF1E293B, secondary: 0xFF475569, accent: 0xFF94A3B8, trunk: 0xFF0F172A),
    (id: 'lavender_palm', name: 'Lavender Palm', desc: 'Dreamy pastel fronds for calm focus.', style: 'palm', primary: 0xFF7C3AED, secondary: 0xFFC4B5FD, accent: 0xFFF5F3FF, trunk: 0xFF4C1D95),
    (id: 'sunset_wisteria', name: 'Solar Wisteria', desc: 'Amber tendrils catching evening sun.', style: 'wisteria', primary: 0xFFEA580C, secondary: 0xFFFBBF24, accent: 0xFFFEF3C7, trunk: 0xFF431407),

    (id: 'cobalt_cactus', name: 'Indigo Saguaro', desc: 'Rare midnight-blue desert spire.', style: 'cactus', primary: 0xFF1E40AF, secondary: 0xFF60A5FA, accent: 0xFFFEF08A, trunk: 0xFF1E3A8A),
    (id: 'ember_oak', name: 'Ember Oak', desc: 'Glowing core of relentless focus.', style: 'canopy', primary: 0xFFDC2626, secondary: 0xFFFB923C, accent: 0xFFFEF08A, trunk: 0xFF450A0A),
    (id: 'jade_pine', name: 'Imperial Pine', desc: 'Timeless evergreen prized by masters.', style: 'pine', primary: 0xFF047857, secondary: 0xFF34D399, accent: 0xFFFDE047, trunk: 0xFF1F2937),
    (id: 'plum_blossom', name: 'Imperial Plum', desc: 'Noble magenta bloom of dedication.', style: 'blossom', primary: 0xFF831843, secondary: 0xFFEC4899, accent: 0xFFFBCFE8, trunk: 0xFF3B0764),
    (id: 'sky_bamboo', name: 'Cloud Bamboo', desc: 'Weightless clarity high above noise.', style: 'bamboo', primary: 0xFF38BDF8, secondary: 0xFFBAE6FD, accent: 0xFFFFFFFF, trunk: 0xFF0369A1),
    (id: 'royal_cypress', name: 'Crown Cypress', desc: 'Tall pillar crowned in bright gold.', style: 'cypress', primary: 0xFF4338CA, secondary: 0xFF818CF8, accent: 0xFFFACC15, trunk: 0xFF1E1B4B),
    (id: 'emerald_palm', name: 'Sanctuary Palm', desc: 'Peaceful haven of deep calm.', style: 'palm', primary: 0xFF065F46, secondary: 0xFF10B981, accent: 0xFF6EE7B7, trunk: 0xFF5B3719),
    (id: 'aurora_wisteria', name: 'Aurora Wisteria', desc: 'Shimmering curtains of northern light.', style: 'wisteria', primary: 0xFF06B6D4, secondary: 0xFFA78BFA, accent: 0xFFCCFBF1, trunk: 0xFF1E293B),
    (id: 'pearl_cactus', name: 'Prism Cactus', desc: 'Opalescent sheen earned over months.', style: 'cactus', primary: 0xFF0F766E, secondary: 0xFF5EEAD4, accent: 0xFFE879F9, trunk: 0xFF134E4A),
    (id: 'celestial_oak', name: 'Celestial Oak', desc: 'Ancient canopy dusted with starlight.', style: 'canopy', primary: 0xFF312E81, secondary: 0xFF6366F1, accent: 0xFFFDE047, trunk: 0xFF0F172A),

    (id: 'gold_pine', name: 'Gilded Pine', desc: 'Radiant evergreen of true discipline.', style: 'pine', primary: 0xFFA16207, secondary: 0xFFFACC15, accent: 0xFFFFFFFF, trunk: 0xFF422006),
    (id: 'diamond_blossom', name: 'Diamond Sakura', desc: 'Rare crystalline petals of focus.', style: 'blossom', primary: 0xFF0284C7, secondary: 0xFFE0F2FE, accent: 0xFFFDF4FF, trunk: 0xFF1E293B),
    (id: 'emerald_bamboo', name: 'Mythic Bamboo', desc: 'Unbreakable poise under pressure.', style: 'bamboo', primary: 0xFF059669, secondary: 0xFF34D399, accent: 0xFFFDE047, trunk: 0xFF064E3B),
    (id: 'solar_cypress', name: 'Phoenix Cypress', desc: 'Rising flame of renewed ambition.', style: 'cypress', primary: 0xFFEA580C, secondary: 0xFFFACC15, accent: 0xFFFFFBEB, trunk: 0xFF7C2D12),
    (id: 'star_palm', name: 'Astral Palm', desc: 'Breezy canopy beneath bright galaxies.', style: 'palm', primary: 0xFF4F46E5, secondary: 0xFF38BDF8, accent: 0xFFFDE047, trunk: 0xFF1E1B4B),
    (id: 'royal_wisteria', name: 'Sovereign Wisteria', desc: 'Majestic drapes of deep mastery.', style: 'wisteria', primary: 0xFF5B21B6, secondary: 0xFFC084FC, accent: 0xFFFDE68A, trunk: 0xFF2E1065),
    (id: 'sun_cactus', name: 'Solstice Cactus', desc: 'Crown of summer gold in stillness.', style: 'cactus', primary: 0xFFB45309, secondary: 0xFFFBBF24, accent: 0xFFFFFFFF, trunk: 0xFF451A03),
    (id: 'prism_oak', name: 'Elder Worldtree', desc: 'Living legend of your entire forest.', style: 'canopy', primary: 0xFF059669, secondary: 0xFF38BDF8, accent: 0xFFFDE047, trunk: 0xFF451A03),
    (id: 'lunar_pine', name: 'Lunar Pine', desc: 'Silver glow under quiet moonbeams.', style: 'pine', primary: 0xFF475569, secondary: 0xFFE2E8F0, accent: 0xFF93C5FD, trunk: 0xFF0F172A),
    (id: 'eternal_sakura', name: 'Eternal Sakura', desc: 'Timeless bloom for true focus masters.', style: 'blossom', primary: 0xFFDB2777, secondary: 0xFFFBCFE8, accent: 0xFFFDE047, trunk: 0xFF4C1D95),
  ];

  static final List<TreeSpecies> _extendedSpecies = List.generate(
    _extendedDefs.length,
    (index) {
      final d = _extendedDefs[index];
      // Escalating costs from 420 up to 5,000+ coins so users always have new trees to unlock
      final cost = 420 + (index * 45) + ((index ~/ 10) * 120);
      return TreeSpecies(
        id: d.id,
        name: d.name,
        description: d.desc,
        costCoins: cost,
        style: d.style,
        primaryColor: Color(d.primary),
        secondaryColor: Color(d.secondary),
        accentColor: Color(d.accent),
        trunkColor: Color(d.trunk),
        icon: _iconForStyle(d.style),
      );
    },
  );

  static IconData _iconForStyle(String style) {
    switch (style) {
      case 'pine':
      case 'cypress':
        return Icons.park;
      case 'blossom':
        return Icons.local_florist;
      case 'bamboo':
        return Icons.grass;
      case 'wisteria':
        return Icons.spa;
      case 'palm':
        return Icons.beach_access;
      case 'cactus':
        return Icons.wb_sunny;
      case 'canopy':
      default:
        return Icons.nature;
    }
  }

  // --- Deterministic Procedural Endless Trees (indices >= 100: 'gen_100', 'gen_101', ...) ---
  static const List<String> _genPrefixes = [
    'Verdant', 'Luminous', 'Sylvan', 'Gilded',
    'Twilight', 'Ethereal', 'Sovereign', 'Solstice',
    'Radiant', 'Whispering', 'Arcane', 'Boreal',
    'Opal', 'Velvet', 'Astral', 'Primordial',
  ];

  static const List<({String name, String style})> _genBases = [
    (name: 'Cedar', style: 'pine'),
    (name: 'Oak', style: 'canopy'),
    (name: 'Sakura', style: 'blossom'),
    (name: 'Maple', style: 'canopy'),
    (name: 'Bamboo', style: 'bamboo'),
    (name: 'Wisteria', style: 'wisteria'),
    (name: 'Cypress', style: 'cypress'),
    (name: 'Palm', style: 'palm'),
    (name: 'Saguaro', style: 'cactus'),
    (name: 'Willow', style: 'wisteria'),
    (name: 'Birch', style: 'canopy'),
    (name: 'Redwood', style: 'pine'),
    (name: 'Ginkgo', style: 'canopy'),
    (name: 'Spruce', style: 'pine'),
    (name: 'Magnolia', style: 'blossom'),
    (name: 'Juniper', style: 'cypress'),
  ];

  static const List<({int primary, int secondary, int accent, int trunk})> _genPalettes = [
    (primary: 0xFF059669, secondary: 0xFF34D399, accent: 0xFFFDE047, trunk: 0xFF5C3A21),
    (primary: 0xFF0D9488, secondary: 0xFF5EEAD4, accent: 0xFFF0FDFA, trunk: 0xFF1F2937),
    (primary: 0xFF7C3AED, secondary: 0xFFC084FC, accent: 0xFFFAE8FF, trunk: 0xFF2E1065),
    (primary: 0xFFDB2777, secondary: 0xFFF472B6, accent: 0xFFFCE7F3, trunk: 0xFF4C1D95),
    (primary: 0xFFEA580C, secondary: 0xFFFBBF24, accent: 0xFFFEF3C7, trunk: 0xFF451A03),
    (primary: 0xFF0284C7, secondary: 0xFF38BDF8, accent: 0xFFE0F2FE, trunk: 0xFF1E293B),
    (primary: 0xFF4F46E5, secondary: 0xFF818CF8, accent: 0xFFFDE047, trunk: 0xFF1E1B4B),
    (primary: 0xFF16A34A, secondary: 0xFF86EFAC, accent: 0xFFFEF9C3, trunk: 0xFF6B4423),
    (primary: 0xFFCA8A04, secondary: 0xFFFACC15, accent: 0xFFFFFFFF, trunk: 0xFF422006),
    (primary: 0xFFE11D48, secondary: 0xFFFB7185, accent: 0xFFFFE4E6, trunk: 0xFF4C0519),
    (primary: 0xFF0E7490, secondary: 0xFF22D3EE, accent: 0xFFE879F9, trunk: 0xFF155E75),
    (primary: 0xFF65A30D, secondary: 0xFFA3E635, accent: 0xFFECFCCB, trunk: 0xFF365314),
    (primary: 0xFF9333EA, secondary: 0xFFF472B6, accent: 0xFFFFFFFF, trunk: 0xFF312E81),
    (primary: 0xFFB45309, secondary: 0xFFF59E0B, accent: 0xFFFDE68A, trunk: 0xFF431407),
    (primary: 0xFF334155, secondary: 0xFF94A3B8, accent: 0xFF38BDF8, trunk: 0xFF0F172A),
    (primary: 0xFF065F46, secondary: 0xFF10B981, accent: 0xFF6EE7B7, trunk: 0xFF3B2F2F),
  ];

  static String _romanNumeral(int n) {
    if (n <= 1) return '';
    const map = [
      (10, 'X'), (9, 'IX'), (5, 'V'), (4, 'IV'), (1, 'I'),
    ];
    var rem = n;
    final buf = StringBuffer();
    for (final entry in map) {
      while (rem >= entry.$1) {
        buf.write(entry.$2);
        rem -= entry.$1;
      }
    }
    return buf.toString();
  }

  /// Deterministically generates an endless tree species for any global [index] >= `all.length`.
  static TreeSpecies generateAt(int index) {
    final offset = (index - all.length).clamp(0, 1 << 30);
    final cycleLen = _genPrefixes.length * _genBases.length; // 256 unique names per tier
    final tier = (offset ~/ cycleLen) + 2; // Tier II starts at #100
    final inCycle = offset % cycleLen;

    final prefix = _genPrefixes[(inCycle * 7 + tier) % _genPrefixes.length];
    final base = _genBases[inCycle % _genBases.length];
    final pal = _genPalettes[(inCycle * 5 + tier * 3) % _genPalettes.length];
    final suffix = tier > 2 ? ' ${_romanNumeral(tier)}' : '';
    final cost = 5600 + (offset * 120) + ((offset ~/ 10) * 200);

    return TreeSpecies(
      id: 'gen_$index',
      name: '$prefix ${base.name}$suffix',
      description: 'Rare Tier ${_romanNumeral(tier)} botanical specimen discovered in your endless forest.',
      costCoins: cost,
      style: base.style,
      primaryColor: Color(pal.primary),
      secondaryColor: Color(pal.secondary),
      accentColor: Color(pal.accent),
      trunkColor: Color(pal.trunk),
      icon: _iconForStyle(base.style),
    );
  }

  /// Returns all unlocked species (including procedural ones) plus ONLY the next [maxNextLocked] locked species.
  static ({List<TreeSpecies> visible, bool hasMoreEndless}) visibleForPicker(
    List<String> unlockedIds, {
    int maxNextLocked = maxNextLockedShown,
  }) {
    final unlockedSet = unlockedIds.toSet();
    final owned = <TreeSpecies>[
      for (final s in all)
        if (unlockedSet.contains(s.id)) s,
    ];
    // Include any unlocked procedural species
    final ownedGenIndices = unlockedIds
        .where((id) => id.startsWith('gen_'))
        .map((id) => int.tryParse(id.substring(4)))
        .whereType<int>()
        .where((idx) => idx >= all.length)
        .toList()
      ..sort();
    for (final idx in ownedGenIndices) {
      owned.add(generateAt(idx));
    }

    final nextLocked = <TreeSpecies>[];
    for (final s in all) {
      if (!unlockedSet.contains(s.id)) {
        nextLocked.add(s);
        if (nextLocked.length >= maxNextLocked) break;
      }
    }

    var genCursor = all.length;
    while (nextLocked.length < maxNextLocked) {
      final candidate = generateAt(genCursor);
      if (!unlockedSet.contains(candidate.id)) {
        nextLocked.add(candidate);
      }
      genCursor++;
    }

    return (visible: [...owned, ...nextLocked], hasMoreEndless: true);
  }

  static TreeSpecies byId(String id) {
    if (id.startsWith('gen_')) {
      final idx = int.tryParse(id.substring(4));
      if (idx != null && idx >= all.length) {
        return generateAt(idx);
      }
    }
    return all.firstWhere(
      (s) => s.id == id,
      orElse: () => all.first,
    );
  }
}
