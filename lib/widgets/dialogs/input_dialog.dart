import 'package:anotador/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class InputDialog {
  final Widget? title;
  final bool isNumber;
  String? val;

  InputDialog({required this.title, required this.isNumber, this.val});

  Widget _builder(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: title,
      content: SingleChildScrollView(
        child: SizedBox(
          width: MediaQuery.sizeOf(context).width,
          child: TextFormField(
            autofocus: true,
            initialValue: val,
            keyboardType: isNumber ? TextInputType.number : TextInputType.text,
            textInputAction: TextInputAction.done,
            inputFormatters: isNumber
                ? <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly]
                : null,
            onChanged: (value) => val = value,
            onFieldSubmitted: (_) => _handleAccept(context),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, null),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => _handleAccept(context),
          child: Text(l10n.accept),
        ),
      ],
    );
  }

  void _handleAccept(BuildContext context) {
    HapticFeedback.lightImpact();
    Navigator.pop(context, val);
  }

  Future<String?> show(BuildContext context) async {
    return showDialog<String>(context: context, builder: _builder);
  }
}
