import 'package:flutter/material.dart';

import '../data/entry_store.dart';
import '../style.dart';
import 'onboarding_screen.dart';

/// Asks for the baby's name and date of birth when the welcome was left
/// without them. Opened from Today; closes once both are saved.
class BabyDetailsScreen extends StatefulWidget {
  const BabyDetailsScreen({super.key, required this.store});

  final EntryStore store;

  @override
  State<BabyDetailsScreen> createState() => _BabyDetailsScreenState();
}

class _BabyDetailsScreenState extends State<BabyDetailsScreen> {
  late final _name =
      TextEditingController(text: widget.store.babyName == 'My baby' ? '' : widget.store.babyName);
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final missing = babyDetailsMissing(_name.text, widget.store.birthDate);
    setState(() => _error = missing);
    if (missing != null) return;
    await widget.store.setBabyName(_name.text);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListenableBuilder(
                listenable: widget.store,
                builder: (context, _) =>
                    BabyDetailsForm(store: widget.store, name: _name, error: _error),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: FilledButton(
                onPressed: _save,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(Style.buttonHeight),
                  shape: const StadiumBorder(),
                ),
                child: const Text('Save'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
