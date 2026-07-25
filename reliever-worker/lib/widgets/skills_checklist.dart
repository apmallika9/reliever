import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme/app_theme.dart';
import '../models/models.dart';

/// Simple capability checklist — no resumes.
enum WorkerSkill {
  cashier('Cashier'),
  pharmacy('Pharmacy'),
  grocery('Grocery'),
  billing('Billing'),
  packing('Packing'),
  delivery('Delivery'),
  inventory('Inventory'),
  reception('Reception');

  const WorkerSkill(this.label);
  final String label;

  BusinessType? get businessType => switch (this) {
        WorkerSkill.pharmacy => BusinessType.pharmacy,
        WorkerSkill.grocery => BusinessType.grocery,
        _ => null,
      };
}

Set<WorkerSkill> parseWorkerSkills(String raw) {
  if (raw.trim().isEmpty) return {};
  final tokens = raw
      .toLowerCase()
      .split(RegExp(r'[,;/|]+'))
      .map((t) => t.trim())
      .where((t) => t.isNotEmpty)
      .toSet();
  return WorkerSkill.values
      .where(
        (skill) => tokens.any(
          (t) => t == skill.label.toLowerCase() || t == skill.name,
        ),
      )
      .toSet();
}

String encodeWorkerSkills(Iterable<WorkerSkill> skills) {
  return skills.map((s) => s.label).join(', ');
}

List<BusinessType> preferredCategoriesFromSkills(Iterable<WorkerSkill> skills) {
  final types = <BusinessType>{};
  for (final skill in skills) {
    final type = skill.businessType;
    if (type != null) types.add(type);
  }
  return types.toList();
}

class SkillsChecklist extends StatelessWidget {
  const SkillsChecklist({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final Set<WorkerSkill> selected;
  final ValueChanged<Set<WorkerSkill>> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'What can you do?',
          style: GoogleFonts.fraunces(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Pick everything you’re comfortable covering.',
          style: GoogleFonts.dmSans(
            color: AppColors.textSecondary,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 12),
        ...WorkerSkill.values.map((skill) {
          final checked = selected.contains(skill);
          return CheckboxListTile(
            value: checked,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: AppColors.accent,
            title: Text(
              skill.label,
              style: GoogleFonts.dmSans(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            onChanged: (value) {
              final next = {...selected};
              if (value == true) {
                next.add(skill);
              } else {
                next.remove(skill);
              }
              onChanged(next);
            },
          );
        }),
      ],
    );
  }
}
