import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import '../models/focus_session.dart';
import '../models/tree_species.dart';
import 'growing_tree_widget.dart';

class ForestGardenWidget extends StatelessWidget {
  final List<FocusSession> sessions;
  final String periodLabel;

  const ForestGardenWidget({
    super.key,
    required this.sessions,
    required this.periodLabel,
  });

  void _showSessionDetails(BuildContext context, FocusSession session) {
    final species = TreeSpecies.byId(session.treeSpeciesId);
    final dt = session.completedAt;
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final dateStr = '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} $hh:$mm';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GrowingTreeWidget(
              species: species,
              progress: 1.0,
              isWithered: !session.isCompleted,
              size: 110,
            ),
            const SizedBox(height: 8),
            Text(
              session.isCompleted ? species.name : 'Withered ${species.name}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              session.taskTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Chip(
                  avatar: const Icon(Icons.timer, size: 15),
                  label: Text('${session.durationMinutes}m'),
                  visualDensity: VisualDensity.compact,
                ),
                const SizedBox(width: 8),
                if (session.isCompleted)
                  Chip(
                    avatar: const Icon(Icons.monetization_on, size: 15, color: AppConstants.warningAmber),
                    label: Text('+${session.coinsEarned}'),
                    visualDensity: VisualDensity.compact,
                  )
                else
                  const Chip(
                    avatar: Icon(Icons.sentiment_dissatisfied, size: 15, color: AppConstants.witheredBrown),
                    label: Text('Abandoned'),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(dateStr, style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final healthyCount = sessions.where((s) => s.isCompleted).length;
    final witheredCount = sessions.where((s) => !s.isCompleted).length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF064E3B), Color(0xFF0F766E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF064E3B).withValues(alpha: 0.28),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(Icons.forest, color: Colors.white, size: 22),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        '$periodLabel Forest',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  witheredCount > 0
                      ? '$healthyCount grown · $witheredCount dry'
                      : '$healthyCount planted',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (sessions.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
                children: [
                  Icon(Icons.spa_outlined, color: Colors.white70, size: 36),
                  SizedBox(height: 8),
                  Text(
                    'No trees planted in this period yet.\nStart a focus session to grow your first tree!',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: sessions.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 0.92,
              ),
              itemBuilder: (context, index) {
                final session = sessions[sessions.length - 1 - index];
                final species = TreeSpecies.byId(session.treeSpeciesId);
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _showSessionDetails(context, session),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.all(4),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          GrowingTreeWidget(
                            species: species,
                            progress: 1.0,
                            isWithered: !session.isCompleted,
                            size: 48,
                          ),
                          Text(
                            '${session.durationMinutes}m',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: session.isCompleted ? Colors.white : Colors.white54,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
