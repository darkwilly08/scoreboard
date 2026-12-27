import 'package:anotador/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class InformativeDialog {
  final Widget? title;
  final Widget? description;

  InformativeDialog({required this.title, required this.description});

  Widget _builder(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: title,
      content: SingleChildScrollView(
        child: SizedBox(
          width: MediaQuery.sizeOf(context).width,
          child: description,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () {
            HapticFeedback.lightImpact();
            Navigator.pop(context, true);
          },
          child: Text(l10n.accept),
        ),
      ],
    );
  }

  Future<bool?> show(BuildContext context) async {
    return showDialog<bool>(context: context, builder: _builder);
  }
}
