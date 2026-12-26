import 'package:flutter/material.dart';

import '../theme.dart';

/// Choices of who someone is (Mum, Grandparent, Nanny…) plus Other, which
/// shows a field to type it. Reports the chosen or typed text, '' for none.
class RelationshipPicker extends StatefulWidget {
  const RelationshipPicker({
    super.key,
    required this.options,
    required this.onChanged,
    this.initial = '',
    this.otherHint = 'For example, Godmother',
  });

  final List<String> options;
  final String initial;
  final String otherHint;
  final ValueChanged<String> onChanged;

  @override
  State<RelationshipPicker> createState() => _RelationshipPickerState();
}

class _RelationshipPickerState extends State<RelationshipPicker> {
  late String? _choice = widget.initial.isEmpty
      ? null
      : widget.options.contains(widget.initial)
          ? widget.initial
          : 'Other';
  late final _other = TextEditingController(text: _choice == 'Other' ? widget.initial : '');

  @override
  void dispose() {
    _other.dispose();
    super.dispose();
  }

  void _pick(String choice) {
    setState(() => _choice = choice);
    widget.onChanged(choice == 'Other' ? _other.text.trim() : choice);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final r in [...widget.options, 'Other'])
              ChoiceChip(
                label: Text(r),
                selected: _choice == r,
                showCheckmark: false,
                selectedColor: AppColors.selected,
                labelStyle: TextStyle(
                  color: _choice == r ? AppColors.onSelected : AppColors.ink,
                  fontWeight: FontWeight.w700,
                ),
                onSelected: (_) => _pick(r),
              ),
          ],
        ),
        if (_choice == 'Other') ...[
          const SizedBox(height: 12),
          TextField(
            controller: _other,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (v) => widget.onChanged(v.trim()),
            decoration: InputDecoration(labelText: widget.otherHint),
          ),
        ],
      ],
    );
  }
}
