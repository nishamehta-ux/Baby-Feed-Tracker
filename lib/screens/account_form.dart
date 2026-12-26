import 'package:flutter/material.dart';

import '../data/entry_store.dart';
import '../models/family.dart';
import '../theme.dart';
import '../widgets/relationship_picker.dart';

/// Create an account (name, email, password) or log in to one, for the
/// welcome and for Profile. The button that submits it belongs to the page
/// around it, which calls [AccountFormState.submit].
class AccountForm extends StatefulWidget {
  const AccountForm({super.key, required this.store, this.onModeChanged});

  final EntryStore store;

  /// Tells the page whether the form is creating an account (true) or
  /// logging in, so its button can say so.
  final ValueChanged<bool>? onModeChanged;

  @override
  State<AccountForm> createState() => AccountFormState();
}

class AccountFormState extends State<AccountForm> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  late String _relationship = widget.store.myRelationship;
  late bool _creating = !widget.store.hasSavedAccount;
  bool _showPassword = false;
  bool _busy = false;
  String? _error;

  /// Whether the form is creating an account rather than logging in.
  bool get creating => _creating;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _switchMode() {
    setState(() {
      _creating = !_creating;
      _error = null;
    });
    widget.onModeChanged?.call(_creating);
  }

  /// Checks the form and creates the account or logs in. Completes with true
  /// once signed in.
  Future<bool> submit() async {
    if (_busy) return false;
    final name = _name.text.trim();
    final email = _email.text.trim();
    final password = _password.text;
    String? error;
    if (_creating && name.isEmpty) {
      error = 'Enter your name.';
    } else if (_creating && _relationship.isEmpty) {
      error = 'Choose who you are to the baby.';
    } else if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      error = 'Enter a valid email address.';
    } else if (_creating && password.length < 8) {
      error = 'Use at least 8 characters for the password.';
    } else if (!_creating && password.isEmpty) {
      error = 'Enter your password.';
    }
    if (error != null) {
      setState(() => _error = error);
      return false;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _busy = true);
    if (_creating) {
      await widget.store.setMyRelationship(_relationship);
      await widget.store.createAccount(Account(name: name, email: email), password);
    } else {
      error = await widget.store.logIn(email, password);
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
    return error == null;
  }

  @override
  Widget build(BuildContext context) {
    return AutofillGroup(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_creating) ...[
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
              decoration: const InputDecoration(labelText: 'Your name'),
            ),
            const SizedBox(height: 16),
            Text('Who are you to the baby?', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            RelationshipPicker(
              options: myRelationships,
              initial: _relationship,
              otherHint: 'For example, Godmother',
              onChanged: (v) => setState(() {
                _relationship = v;
                _error = null;
              }),
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autocorrect: false,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(labelText: 'Email'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _password,
            obscureText: !_showPassword,
            textInputAction: TextInputAction.done,
            autocorrect: false,
            enableSuggestions: false,
            autofillHints: [_creating ? AutofillHints.newPassword : AutofillHints.password],
            onSubmitted: (_) => submit(),
            decoration: InputDecoration(
              labelText: 'Password',
              helperText: _creating ? 'At least 8 characters' : null,
              suffixIcon: IconButton(
                tooltip: _showPassword ? 'Hide password' : 'Show password',
                onPressed: () => setState(() => _showPassword = !_showPassword),
                icon: Icon(
                  _showPassword ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                  color: AppColors.muted,
                ),
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: TextStyle(color: AppColors.danger)),
          ],
          if (_busy) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
          ],
          const SizedBox(height: 8),
          TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: _switchMode,
            child:
                Text(_creating ? 'Already have an account? Log in' : 'New here? Create an account'),
          ),
        ],
      ),
    );
  }
}
