import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import '../models/tree_species.dart';
import 'growing_tree_widget.dart';

class TreeSpeciesPickerSheet extends StatelessWidget {
  final String selectedSpeciesId;
  final List<String> unlockedSpeciesIds;
  final int focusCoins;
  final ValueChanged<String> onSelectSpecies;
  final bool Function(TreeSpecies) onUnlockSpecies;

  const TreeSpeciesPickerSheet({
    super.key,
    required this.selectedSpeciesId,
    required this.unlockedSpeciesIds,
    required this.focusCoins,
    required this.onSelectSpecies,
    required this.onUnlockSpecies,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final pickerData = TreeSpecies.visibleForPicker(unlockedSpeciesIds);
    final visibleSpecies = pickerData.visible;
    final hiddenLockedCount = pickerData.hiddenLockedCount;
    final ownedCount = TreeSpecies.all
        .where((s) => unlockedSpeciesIds.contains(s.id))
        .length;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: screenHeight * 0.8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.park, color: AppConstants.primaryForest),
                      SizedBox(width: 8),
                      Text(
                        'Choose Your Tree',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppConstants.warningAmber.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.monetization_on, size: 16, color: AppConstants.warningAmber),
                        const SizedBox(width: 4),
                        Text(
                          '$focusCoins',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppConstants.warningAmber,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Collected $ownedCount / ${TreeSpecies.all.length} trees · Showing your trees & the next ${TreeSpecies.maxNextLockedShown} to unlock.',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 14),
              Flexible(
                child: GridView.builder(
                  shrinkWrap: true,
                  itemCount: visibleSpecies.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.78,
                  ),
                  itemBuilder: (context, index) {
                    final species = visibleSpecies[index];
                    final isUnlocked = unlockedSpeciesIds.contains(species.id);
                    final isSelected = selectedSpeciesId == species.id;
                    final canAfford = focusCoins >= species.costCoins;

                    return InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        if (isUnlocked) {
                          onSelectSpecies(species.id);
                          Navigator.pop(context);
                        } else if (canAfford) {
                          final unlocked = onUnlockSpecies(species);
                          if (unlocked) {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('${species.name} unlocked and selected!'),
                                backgroundColor: AppConstants.primaryForestDark,
                              ),
                            );
                          }
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Need ${species.costCoins - focusCoins} more coins to unlock ${species.name}.',
                              ),
                            ),
                          );
                        }
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? species.primaryColor.withValues(alpha: 0.16)
                              : (isDark ? AppConstants.darkSurfaceAlt : AppConstants.lightSurfaceAlt),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected
                                ? species.primaryColor
                                : (isUnlocked
                                    ? Colors.transparent
                                    : Colors.grey.withValues(alpha: 0.25)),
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Opacity(
                                opacity: isUnlocked ? 1.0 : 0.45,
                                child: GrowingTreeWidget(
                                  species: species,
                                  progress: 1.0,
                                  size: 62,
                                ),
                              ),
                              const SizedBox(height: 4),
                              SizedBox(
                                width: 84,
                                child: Text(
                                  species.name,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                                ),
                              ),
                              const SizedBox(height: 3),
                              if (isSelected)
                                Text(
                                  'Selected',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: species.primaryColor,
                                  ),
                                )
                              else if (isUnlocked)
                                const Text(
                                  'Owned',
                                  style: TextStyle(fontSize: 10, color: Colors.grey),
                                )
                              else
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.monetization_on,
                                      size: 12,
                                      color: canAfford ? AppConstants.warningAmber : Colors.grey,
                                    ),
                                    const SizedBox(width: 2),
                                    Text(
                                      '${species.costCoins}',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: canAfford ? AppConstants.warningAmber : Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (hiddenLockedCount > 0) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: isDark ? AppConstants.darkSurfaceAlt : AppConstants.lightSurfaceAlt,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.lock_outline, size: 15, color: Colors.grey),
                      const SizedBox(width: 6),
                      Text(
                        '+$hiddenLockedCount more trees reveal as you unlock these',
                        style: const TextStyle(fontSize: 11.5, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
