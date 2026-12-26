import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/entry_store.dart';
import '../models/family.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'profile_screen.dart';

/// The Family card on Profile: who is tracking the baby, inviting someone
/// with a short link, and joining someone else's family.
class FamilyCard extends StatelessWidget {
  const FamilyCard({super.key, required this.store});

  final EntryStore store;

  Future<void> _invite(BuildContext context) async {
    // Invitations come from someone: sign in first if needed.
    if (store.account == null && !await promptSignIn(context, store)) return;
    if (!context.mounted) return;
    final invite = await showModalBottomSheet<Caregiver>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => _InviteSheet(store: store),
    );
    if (invite == null || !context.mounted) return;
    await store.saveCaregiver(invite);
    if (context.mounted) await sendInvite(context, store, invite);
  }

  @override
  Widget build(BuildContext context) {
    final account = store.account;
    final code = store.joinCode;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (store.family.isEmpty) ...[
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: AppColors.selected, shape: BoxShape.circle),
                  child: Icon(Icons.diversity_1_rounded, size: 22, color: AppColors.onSelected),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child:
                      Text('Bring in your village', style: Theme.of(context).textTheme.titleLarge),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Invite your partner, a grandparent or the nanny. Everyone logs to the same '
              'timeline, so nobody has to ask when ${babyCalled(store.babyName)} last ate.',
              style: TextStyle(color: AppColors.muted, height: 1.4),
            ),
          ] else
            Text(
              'Track ${babyCalled(store.babyName)} together. Everyone here can add and see '
              'entries.',
              style: TextStyle(color: AppColors.muted),
            ),
          const SizedBox(height: 12),
          _MemberRow(
            initial: account?.name ?? 'You',
            name: account == null ? 'You' : '${account.name} (you)',
            detail: account?.email ?? 'Not signed in',
            badge: 'Owner',
          ),
          for (final c in store.family)
            _MemberRow(
              initial: c.name,
              name: c.name,
              detail: [
                if (c.relationship.isNotEmpty) c.relationship else if (c.email.isNotEmpty) c.email,
                c.access.label,
              ].join(' · '),
              badge: c.joined ? null : 'Invited ${DateFormat('d MMM').format(c.invitedAt)}',
              onTap: () => _showMemberActions(context, store, c),
            ),
          if (code != null)
            Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
              decoration: BoxDecoration(
                color: AppColors.field,
                borderRadius: BorderRadius.circular(AppRadius.tile),
              ),
              child: Row(
                children: [
                  Icon(Icons.hourglass_top_rounded, size: 20, color: AppColors.muted),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Joining with code $code. This connects as soon as syncing between phones '
                      'is turned on.',
                      style: TextStyle(fontSize: AppText.label, color: AppColors.ink),
                    ),
                  ),
                  TextButton(
                    onPressed: () => store.setJoinCode(null),
                    child: const Text('Cancel'),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => _invite(context),
            icon: const Icon(Icons.person_add_alt_1_rounded, size: 20),
            label: const Text('Invite someone'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              shape: const StadiumBorder(),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: TextButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                showDragHandle: true,
                builder: (context) => _JoinSheet(store: store),
              ),
              child: const Text('Got an invite? Join a family'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shows [c]'s invite link with quick ways to send it: WhatsApp, Messages,
/// email, or any app from the share sheet.
Future<void> sendInvite(BuildContext context, EntryStore store, Caregiver c) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => _ShareInviteSheet(store: store, caregiver: c),
    );

Future<void> _showMemberActions(BuildContext context, EntryStore store, Caregiver c) async {
  final action = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 4),
            child: Text(c.name, style: Theme.of(context).textTheme.titleLarge),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(
              [if (c.relationship.isNotEmpty) c.relationship, inviteLink(c.code)].join(' · '),
              style: TextStyle(color: AppColors.muted),
            ),
          ),
          if (!c.joined)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              leading: Icon(Icons.share_rounded, color: AppColors.ink),
              title: const Text('Send the invite link again'),
              onTap: () => Navigator.pop(context, 'resend'),
            ),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 24),
            leading: Icon(Icons.swap_horiz_rounded, color: AppColors.ink),
            title:
                Text(c.access == Access.edit ? 'Change to view only' : 'Allow adding and editing'),
            onTap: () => Navigator.pop(context, 'access'),
          ),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 24),
            leading: Icon(Icons.person_remove_rounded, color: AppColors.danger),
            title: Text(c.joined ? 'Remove from family' : 'Cancel invite',
                style: TextStyle(color: AppColors.danger)),
            onTap: () => Navigator.pop(context, 'remove'),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (!context.mounted) return;
  switch (action) {
    case 'resend':
      await sendInvite(context, store, c);
    case 'access':
      await store
          .saveCaregiver(c.copyWith(access: c.access == Access.edit ? Access.view : Access.edit));
    case 'remove':
      await store.removeCaregiver(c.id);
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({
    required this.initial,
    required this.name,
    required this.detail,
    this.badge,
    this.onTap,
  });

  final String initial;
  final String name;
  final String detail;
  final String? badge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final letter = initial.trim().isEmpty ? '?' : initial.trim()[0].toUpperCase();
    return InkWell(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: AppColors.divider))),
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: AppColors.selected,
              foregroundColor: AppColors.onSelected,
              child: Text(letter, style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(detail,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: AppText.label, color: AppColors.muted)),
                ],
              ),
            ),
            if (badge != null) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.tag,
                  borderRadius: BorderRadius.circular(6),
                ),
                child:
                    Text(badge!, style: TextStyle(fontSize: AppText.caption, color: AppColors.ink)),
              ),
            ],
            if (onTap != null) Icon(Icons.chevron_right_rounded, color: AppColors.muted, size: 20),
          ],
        ),
      ),
    );
  }
}

class _InviteSheet extends StatefulWidget {
  const _InviteSheet({required this.store});

  final EntryStore store;

  @override
  State<_InviteSheet> createState() => _InviteSheetState();
}

class _InviteSheetState extends State<_InviteSheet> {
  final _name = TextEditingController();
  final _other = TextEditingController();
  String? _relationship;
  Access _access = Access.edit;
  String? _error;

  bool get _isOther => _relationship == 'Other';

  @override
  void dispose() {
    _name.dispose();
    _other.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    final relationship = _isOther ? _other.text.trim() : (_relationship ?? '');
    if (name.isEmpty) {
      setState(() => _error = 'Enter their name.');
      return;
    }
    if (relationship.isEmpty) {
      setState(() => _error = _isOther ? 'Type who they are.' : 'Choose who they are.');
      return;
    }
    final lower = name.toLowerCase();
    if (widget.store.family.any((f) => f.name.toLowerCase() == lower)) {
      setState(() => _error = '$name is already in your family.');
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.pop(
      context,
      Caregiver(
        id: widget.store.newId(),
        name: name,
        relationship: relationship,
        access: _access,
        code: newInviteCode(),
        invitedAt: DateTime.now(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Invite someone', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              "You'll get a short link to send on WhatsApp, Messages or email.",
              style: TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _name,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(labelText: 'Their name'),
            ),
            const SizedBox(height: 16),
            Text('Who they are', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final r in [...relationships, 'Other'])
                  ChoiceChip(
                    label: Text(r),
                    selected: _relationship == r,
                    showCheckmark: false,
                    selectedColor: AppColors.selected,
                    labelStyle: TextStyle(
                      color: _relationship == r ? AppColors.onSelected : AppColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) => setState(() {
                      _error = null;
                      _relationship = r;
                    }),
                  ),
              ],
            ),
            if (_isOther) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _other,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'For example, Godmother'),
              ),
            ],
            const SizedBox(height: 16),
            Text('What they can do', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<Access>(
                showSelectedIcon: false,
                segments: [
                  for (final a in Access.values) ButtonSegment(value: a, label: Text(a.label)),
                ],
                selected: {_access},
                onSelectionChanged: (v) => setState(() => _access = v.first),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: TextStyle(color: AppColors.danger)),
            ],
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.link_rounded, size: 20),
              label: const Text('Create invite link'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                shape: const StadiumBorder(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The invite link, the message that goes with it, and one-tap ways to send
/// it.
class _ShareInviteSheet extends StatelessWidget {
  const _ShareInviteSheet({required this.store, required this.caregiver});

  final EntryStore store;
  final Caregiver caregiver;

  ({String subject, String body}) get _message =>
      inviteMessage(to: caregiver, from: store.account?.name ?? 'A parent', baby: store.babyName);

  /// Opens [uri] in another app; copies the message when nothing opens it.
  Future<void> _open(BuildContext context, Uri uri, String app) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    var opened = false;
    try {
      // Don't wait forever on a launcher that never answers.
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication)
          .timeout(const Duration(seconds: 5), onTimeout: () => false);
    } catch (_) {
      opened = false;
    }
    await store.saveCaregiver(caregiver.copyWith(invitedAt: DateTime.now()));
    if (!opened) {
      await Clipboard.setData(ClipboardData(text: _message.body));
      messenger.showSnackBar(SnackBar(
        content: Text("Couldn't open $app. The invite is copied: paste it to ${caregiver.name}."),
      ));
      return;
    }
    navigator.pop();
  }

  Future<void> _shareAny(BuildContext context, Rect origin) async {
    final navigator = Navigator.of(context);
    final m = _message;
    try {
      await SharePlus.instance.share(ShareParams(
        text: m.body,
        subject: m.subject,
        sharePositionOrigin: origin,
      ));
      await store.saveCaregiver(caregiver.copyWith(invitedAt: DateTime.now()));
      navigator.pop();
    } catch (_) {
      if (context.mounted) await _copy(context);
    }
  }

  Future<void> _copy(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: _message.body));
    await store.saveCaregiver(caregiver.copyWith(invitedAt: DateTime.now()));
    messenger.showSnackBar(const SnackBar(content: Text('Invite copied. Paste it anywhere.')));
  }

  @override
  Widget build(BuildContext context) {
    final m = _message;
    final text = Uri.encodeComponent(m.body);
    // iOS reads the body after "&", Android after "?".
    final sms = defaultTargetPlatform == TargetPlatform.iOS ? 'sms:&body=$text' : 'sms:?body=$text';
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Send ${caregiver.name} the invite',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Anyone with the link can join as ${caregiver.relationship.toLowerCase()}, '
              'so send it only to ${caregiver.name}.',
              style: TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            // The link, tap to copy.
            Material(
              color: AppColors.field,
              borderRadius: BorderRadius.circular(AppRadius.tile),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.tile),
                onTap: () => _copy(context),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                  child: Row(
                    children: [
                      Icon(Icons.link_rounded, color: AppColors.muted),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          inviteLink(caregiver.code),
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink),
                        ),
                      ),
                      Icon(Icons.copy_rounded, size: 20, color: AppColors.muted),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              m.body,
              style: TextStyle(fontSize: AppText.label, color: AppColors.muted),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _ShareAction(
                  icon: Icons.chat_rounded,
                  label: 'WhatsApp',
                  onTap: () => _open(context, Uri.parse('https://wa.me/?text=$text'), 'WhatsApp'),
                ),
                _ShareAction(
                  icon: Icons.sms_rounded,
                  label: 'Messages',
                  onTap: () => _open(context, Uri.parse(sms), 'Messages'),
                ),
                _ShareAction(
                  icon: Icons.mail_rounded,
                  label: 'Email',
                  onTap: () => _open(
                    context,
                    Uri.parse('mailto:?subject=${Uri.encodeComponent(m.subject)}&body=$text'),
                    'your email app',
                  ),
                ),
                Builder(
                  builder: (context) => _ShareAction(
                    icon: Icons.ios_share_rounded,
                    label: 'More',
                    onTap: () {
                      final box = context.findRenderObject() as RenderBox?;
                      final origin =
                          box == null ? Rect.zero : box.localToGlobal(Offset.zero) & box.size;
                      _shareAny(context, origin);
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ShareAction extends StatelessWidget {
  const _ShareAction({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.tile),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.selected,
                foregroundColor: AppColors.onSelected,
                child: Icon(icon),
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: TextStyle(
                      fontSize: AppText.label, fontWeight: FontWeight.w700, color: AppColors.ink),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _JoinSheet extends StatefulWidget {
  const _JoinSheet({required this.store});

  final EntryStore store;

  @override
  State<_JoinSheet> createState() => _JoinSheetState();
}

class _JoinSheetState extends State<_JoinSheet> {
  final _code = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final code = cleanInviteCode(_code.text);
    if (code.length != 6) {
      setState(() => _error = 'Paste the invite link, or its 6-letter code.');
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    await widget.store.setJoinCode(code);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Join a family', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Open the invite link on this phone, or paste it or its code here.',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _code,
            autofocus: true,
            textCapitalization: TextCapitalization.characters,
            textAlign: TextAlign.center,
            autocorrect: false,
            onSubmitted: (_) => _submit(),
            style: const TextStyle(
                fontSize: AppText.headline, fontWeight: FontWeight.w800, letterSpacing: 6),
            decoration: const InputDecoration(hintText: 'K7Q2MX'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: TextStyle(color: AppColors.danger)),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _submit,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              shape: const StadiumBorder(),
            ),
            child: const Text('Join'),
          ),
        ],
      ),
    );
  }
}
