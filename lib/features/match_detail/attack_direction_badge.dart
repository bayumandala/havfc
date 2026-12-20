import 'package:material_ui/material_ui.dart';

import '../../core/constants/palette.dart';
import '../../domain/models/attack_direction.dart';

class AttackDirectionBadge extends StatelessWidget {
  final AttackDirection direction;
  final String prefix;

  const AttackDirectionBadge({
    super.key,
    required this.direction,
    this.prefix = 'Serang ke',
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$prefix ${direction.label.toLowerCase()}',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: HavColors.positiveInk,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              direction == AttackDirection.left
                  ? Icons.arrow_back_rounded
                  : Icons.arrow_forward_rounded,
              size: 16,
              color: HavColors.surface,
            ),
            const SizedBox(width: 6),
            Text(
              '$prefix ${direction.label.toLowerCase()}',
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: HavColors.surface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
