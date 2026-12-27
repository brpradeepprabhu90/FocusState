import 'package:flutter/material.dart';
import '../models/project.dart';

class ProjectFilterDropdown extends StatelessWidget {
  final List<Project> projects;
  final String? selectedProjectId;
  final ValueChanged<String?> onChanged;

  const ProjectFilterDropdown({
    super.key,
    required this.projects,
    required this.selectedProjectId,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String?>(
      initialValue: selectedProjectId,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Project',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        isDense: true,
      ),
      items: [
        const DropdownMenuItem<String?>(
          value: null,
          child: Text('All Projects', overflow: TextOverflow.ellipsis),
        ),
        ...projects.map((proj) {
          return DropdownMenuItem<String?>(
            value: proj.id,
            child: Row(
              children: [
                Icon(Icons.folder, size: 16, color: proj.color),
                const SizedBox(width: 6),
                Expanded(child: Text(proj.name, overflow: TextOverflow.ellipsis)),
              ],
            ),
          );
        }),
      ],
      onChanged: onChanged,
    );
  }
}
