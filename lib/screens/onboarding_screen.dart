import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/entry_store.dart';
import '../models/entry.dart';
import '../models/summary.dart';
import '../theme.dart';
import '../widgets/app_logo.dart';
import '../widgets/common.dart';
import 'account_form.dart';
import 'profile_screen.dart';

/// The first-time welcome: what the app does, an account, then the baby's
/// details (which need the account first). With
/// [replay] (from Profile) it runs the same flow again and closes at the end.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.store, this.replay = false});

  final EntryStore store;
  final bool replay;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pages = PageController();
  late final _name =
      TextEditingController(text: widget.store.babyName == 'My baby' ? '' : widget.store.babyName);
  final _account = GlobalKey<AccountFormState>();
  late bool _creating = !widget.store.hasSavedAccount;
  String? _babyError;
  int _page = 0;

  static const _count = 4;
  static const _accountPage = 2;
  bool get _last => _page == _count - 1;
  bool get _signedIn => widget.store.account != null;

  @override
  void dispose() {
    _pages.dispose();
    _name.dispose();
    super.dispose();
  }

  void _go(int page) => _pages.animateToPage(page,
      duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic);

  Future<void> _next() async {
    // The baby's details come once there's an account.
    if (_page == _accountPage && !_signedIn) {
      final ok = await _account.currentState?.submit() ?? false;
      if (ok && mounted) _go(_page + 1);
      return;
    }
    if (!_last) return _go(_page + 1);
    FocusManager.instance.primaryFocus?.unfocus();
    final missing = babyDetailsMissing(_name.text, widget.store.birthDate);
    setState(() => _babyError = missing);
    if (missing != null) return;
    await widget.store.setBabyName(_name.text);
    await _done();
  }

  /// Leaves the welcome without the baby's details: Today asks for them.
  Future<void> _later() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_name.text.trim().isNotEmpty) await widget.store.setBabyName(_name.text);
    await _done();
  }

  Future<void> _done() async {
    if (widget.replay) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    await widget.store.finishOnboarding();
  }

  String get _cta => switch (_page) {
        0 => 'Get started',
        _accountPage when !_signedIn => _creating ? 'Create account' : 'Log in',
        _ when !_last => 'Continue',
        _ => "Let's begin",
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Back, progress, and a way past the introduction.
            SizedBox(
              height: 56,
              child: Row(
                children: [
                  SizedBox(
                    width: 64,
                    child: _page > 0 || widget.replay
                        ? IconButton(
                            tooltip: _page == 0 ? 'Close' : 'Back',
                            onPressed: _page == 0
                                ? () => Navigator.of(context).pop()
                                : () => _go(_page - 1),
                            icon: Icon(
                              _page == 0 ? Icons.close_rounded : Icons.arrow_back_rounded,
                              color: AppColors.ink,
                            ),
                          )
                        : null,
                  ),
                  Expanded(child: _Dots(count: _count, current: _page)),
                  SizedBox(
                    width: 64,
                    // Skip the introduction, not the account.
                    child: _page < _accountPage
                        ? TextButton(onPressed: () => _go(_accountPage), child: const Text('Skip'))
                        : null,
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pages,
                // Buttons only, so a swipe can't get past the account.
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (p) => setState(() => _page = p),
                children: [
                  const _WelcomePage(),
                  const _FeaturesPage(),
                  ListenableBuilder(
                    listenable: widget.store,
                    builder: (context, _) => _AccountPage(
                      store: widget.store,
                      formKey: _account,
                      onModeChanged: (creating) => setState(() => _creating = creating),
                    ),
                  ),
                  ListenableBuilder(
                    listenable: widget.store,
                    builder: (context, _) =>
                        BabyDetailsForm(store: widget.store, name: _name, error: _babyError),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(24, 8, 24, _last ? 4 : 16),
              child: FilledButton(
                onPressed: _next,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(Style.buttonHeight),
                  shape: const StadiumBorder(),
                ),
                child: Text(_cta),
              ),
            ),
            if (_last)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TextButton(onPressed: _later, child: const Text("I'll add these later")),
              ),
          ],
        ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == current ? 22 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == current ? AppColors.primary : AppColors.divider,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    );
  }
}

class _WelcomePage extends StatelessWidget {
  const _WelcomePage();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
      child: Column(
        children: [
          Container(
            width: 148,
            height: 148,
            padding: const EdgeInsets.all(30),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.hero,
            ),
            child: const AppMark(size: 88),
          ),
          const SizedBox(height: 32),
          Text(
            'Welcome to\nOh baby baby!',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 14),
          Text(
            "The early days go by in a blur. We'll keep track of the feeds, naps and diaper "
            'changes, so you can spend less time remembering and more time with your little one.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: AppText.subtitle, color: AppColors.muted, height: 1.4),
          ),
          const SizedBox(height: 28),
          // The everyday things, as a glance at what's coming.
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (type, label) in const [
                (EntryType.breast, 'Feeds'),
                (EntryType.pump, 'Pumping'),
                (EntryType.diaper, 'Diapers'),
                (EntryType.routine, 'Sleep'),
                (EntryType.measurement, 'Growth'),
              ])
                Container(
                  padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(40),
                    boxShadow: cardShadow,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      EntryIcon(type: type, size: EntryIcon.small),
                      const SizedBox(width: 8),
                      Text(label,
                          style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink)),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FeaturesPage extends StatelessWidget {
  const _FeaturesPage();

  /// Six things the app does, as colourful tiles: an icon and a few words.
  static final _features = [
    (Icons.touch_app_rounded, 'One-tap logging', Style.entryFeed),
    (Icons.view_timeline_rounded, 'Your day at a glance', Style.mist),
    (Icons.insights_rounded, 'Rhythms and trends', Style.entryRoutine),
    (Icons.calendar_month_rounded, 'Check-up reminders', Style.mint),
    (Icons.health_and_safety_rounded, 'Health passport', Style.entryMedicine),
    (Icons.group_add_rounded, 'Share with family', Style.entryMeasurement),
  ];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("We've got you, day and night", style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 6),
          Text('Everything in one place, even at 3am.',
              style: TextStyle(color: AppColors.muted, height: 1.35)),
          const SizedBox(height: 20),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.15,
            children: [
              for (final (icon, text, color) in _features)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(AppRadius.tile),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(color: AppColors.surface, shape: BoxShape.circle),
                        child: Icon(icon, size: 24, color: AppColors.ink),
                      ),
                      const Spacer(),
                      Text(
                        text,
                        style: TextStyle(
                          fontSize: AppText.subtitle,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// An account before the baby's details: create one, or log in.
class _AccountPage extends StatelessWidget {
  const _AccountPage({required this.store, required this.formKey, required this.onModeChanged});

  final EntryStore store;
  final GlobalKey<AccountFormState> formKey;
  final ValueChanged<bool> onModeChanged;

  @override
  Widget build(BuildContext context) {
    final account = store.account;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(account == null ? "Let's get you set up" : "You're all set",
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 6),
          Text(
            account == null
                ? 'An account keeps everything you log safe, and lets family join you later.'
                : '${account.name} · ${account.email}',
            style: TextStyle(color: AppColors.muted, height: 1.35),
          ),
          const SizedBox(height: 20),
          if (account == null)
            AccountForm(key: formKey, store: store, onModeChanged: onModeChanged),
        ],
      ),
    );
  }
}

/// The baby's photo, name and date of birth, for the welcome and for the
/// details screen Today opens when they're missing.
class BabyDetailsForm extends StatelessWidget {
  const BabyDetailsForm({super.key, required this.store, required this.name, this.error});

  final EntryStore store;
  final TextEditingController name;

  /// What's still missing, shown under the fields.
  final String? error;

  @override
  Widget build(BuildContext context) {
    final birth = store.birthDate;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Now, tell us about your little one',
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 6),
          Text(
            'Their name and birthday let us show how old they are on Today and in the health '
            "passport. A photo is a lovely extra. You can change any of this later.",
            style: TextStyle(color: AppColors.muted, height: 1.35),
          ),
          const SizedBox(height: 24),
          Center(
            child: Semantics(
              button: true,
              label: 'Add a photo',
              child: GestureDetector(
                onTap: () => pickBabyPhoto(context, store),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    BabyAvatar(photo: store.photo, size: 112),
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: CircleAvatar(
                        radius: 18,
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.onPrimary,
                        child: const Icon(Icons.photo_camera_rounded, size: 18),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: () => pickBabyPhoto(context, store),
              child: Text(store.photo == null ? 'Add a photo' : 'Change photo'),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: name,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(labelText: "Baby's name"),
          ),
          const SizedBox(height: 12),
          Material(
            color: AppColors.field,
            borderRadius: BorderRadius.circular(AppRadius.tile),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.tile),
              onTap: () {
                FocusManager.instance.primaryFocus?.unfocus();
                pickBirthDate(context, store);
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                child: Row(
                  children: [
                    Icon(Icons.cake_rounded, color: AppColors.muted),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Date of birth',
                              style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink)),
                          Text(
                            birth == null
                                ? 'Add'
                                : '${DateFormat('d MMMM yyyy').format(birth)} · '
                                    '${ageText(birth, DateTime.now())}',
                            style: TextStyle(color: AppColors.muted),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: AppColors.muted),
                  ],
                ),
              ),
            ),
          ),
          if (error != null) ...[
            const SizedBox(height: 12),
            Text(error!, style: TextStyle(color: AppColors.danger)),
          ],
        ],
      ),
    );
  }
}

/// Why the baby's details can't be saved yet, or null when they can.
String? babyDetailsMissing(String name, DateTime? birth) {
  final noName = name.trim().isEmpty;
  if (noName && birth == null) return "Add your baby's name and date of birth.";
  if (noName) return "Add your baby's name.";
  if (birth == null) return "Add your baby's date of birth.";
  return null;
}
