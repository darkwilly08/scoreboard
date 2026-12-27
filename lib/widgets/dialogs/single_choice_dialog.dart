import 'package:anotador/design_system/tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SingleChoiceDialog<T> {
  final Widget title;
  final List<T> items;
  final T? selected;

  const SingleChoiceDialog({
    required this.title,
    required this.items,
    required this.selected,
  });

  Widget _builder(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: title,
      contentPadding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
      ),
      content: SingleChildScrollView(
        child: SizedBox(
          width: MediaQuery.sizeOf(context).width,
          child: RadioGroup<T>(
            groupValue: selected,
            onChanged: (value) {
              HapticFeedback.selectionClick();
              Navigator.pop(context, value);
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: items
                  .map(
                    (item) => RadioListTile<T>(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      activeColor: scheme.primary,
                      title: Text(
                        item.toString(),
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      value: item,
                    ),
                  )
                  .toList(),
            ),
          ),
        ),
      ),
    );
  }

  Future<T?> show(BuildContext context) async {
    return showDialog<T>(context: context, builder: _builder);
  }
}
