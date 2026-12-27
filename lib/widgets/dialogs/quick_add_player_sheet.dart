import 'package:anotador/controllers/user_controller.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:anotador/model/user.dart';
import 'package:anotador/widgets/custom_text_button.dart';
import 'package:anotador/widgets/custom_text_form_field.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class QuickAddPlayerSheet extends StatefulWidget {
  final String? initialName;

  const QuickAddPlayerSheet({Key? key, this.initialName}) : super(key: key);

  static Future<User?> show(BuildContext context, {String? initialName}) {
    return showModalBottomSheet<User>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => QuickAddPlayerSheet(initialName: initialName),
    );
  }

  @override
  State<QuickAddPlayerSheet> createState() => _QuickAddPlayerSheetState();
}

class _QuickAddPlayerSheetState extends State<QuickAddPlayerSheet> {
  final _formKey = GlobalKey<FormState>();
  late String _name;
  bool _isGuest = true;
  bool _isFavorite = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _name = widget.initialName?.trim() ?? '';
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;
    setState(() => _isSaving = true);

    final trimmed = _name.trim();
    final userController = Provider.of<UserController>(context, listen: false);
    final User created;
    if (_isGuest) {
      created = await userController.findOrCreateGuest(trimmed);
    } else {
      created = await userController.addPlayer(
        User(
          name: trimmed,
          initial: trimmed[0].toUpperCase(),
          favorite: _isFavorite,
        ),
      );
    }

    if (mounted) {
      Navigator.pop(context, created);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        left: 16,
        right: 16,
        top: 20,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.quick_add_player,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            CustomTextFormField(
              labelText: l10n.input_name,
              initialValue: _name,
              onChanged: (val) => _name = val,
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return l10n.error_field_mandatory;
                }
                return null;
              },
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.guest_only_this_match),
              value: _isGuest,
              onChanged: (val) => setState(() => _isGuest = val),
            ),
            if (!_isGuest)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.favorite),
                value: _isFavorite,
                onChanged: (val) => setState(() => _isFavorite = val),
              ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                CustomTextButton(
                  onTap: () => Navigator.pop(context),
                  text: l10n.cancel,
                ),
                CustomTextButton(
                  onTap: _handleSave,
                  text: l10n.save,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
