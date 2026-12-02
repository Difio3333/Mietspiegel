import 'package:material_ui/material_ui.dart';

import 'reference_gallery.dart';

/// A selectable answer: radio-style ([multi] false) or checkbox-style.
/// Disabled options stay visible and say why, so users learn the rules.
class ChoiceTile extends StatelessWidget {
  const ChoiceTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.description,
    this.disabledReason,
    this.multi = false,
    this.imageKey,
    this.leading,
  });

  final String label;
  final String? description;
  final bool selected;
  final VoidCallback onTap;
  final String? disabledReason;
  final bool multi;
  final String? imageKey;
  final Widget? leading;

  bool get enabled => disabledReason == null;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final icon = multi
        ? (selected ? Icons.check_box : Icons.check_box_outline_blank)
        : (selected ? Icons.radio_button_checked : Icons.radio_button_unchecked);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: selected ? scheme.primary : scheme.outlineVariant,
          width: selected ? 2 : 1,
        ),
      ),
      color: selected ? scheme.primaryContainer.withValues(alpha: 0.35) : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: enabled ? scheme.primary : scheme.outline),
            const SizedBox(width: 12),
            if (leading != null) ...[leading!, const SizedBox(width: 8)],
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label,
                    style: text.titleSmall?.copyWith(
                        color: enabled ? null : scheme.outline)),
                if (description != null) ...[
                  const SizedBox(height: 2),
                  Text(description!,
                      style: text.bodySmall?.copyWith(
                          color: enabled ? scheme.onSurfaceVariant : scheme.outline)),
                ],
                if (!enabled) ...[
                  const SizedBox(height: 4),
                  Row(children: [
                    Icon(Icons.block, size: 14, color: scheme.outline),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(disabledReason!,
                          style: text.labelSmall?.copyWith(color: scheme.outline)),
                    ),
                  ]),
                ],
                if (imageKey != null) ReferenceGallery(imageKey: imageKey!),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
