import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/entry_store.dart';
import '../models/entry.dart';
import '../models/summary.dart';
import '../theme.dart';
import '../widgets/app_logo.dart';
import '../widgets/common.dart';
import 'profile_screen.dart';

/// The first-time welcome: what the app does, then the baby's details. With
/// [tourOnly] (from Profile) it shows just the introduction and closes.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.store, this.tourOnly = false});

  final EntryStore store;
  final bool tourOnly;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pages = PageController();
  late final _name =
      TextEditingController(text: widget.store.babyName == 'My baby' ? '' : widget.store.babyName);
  int _page = 0;

  int get _count => widget.tourOnly ? 2 : 3;
  bool get _last => _page == _count - 1;

  @override
  void dispose() {
    _pages.dispose();
    _name.dispose();
    super.dispose();
  }

  void _go(int page) => _pages.animateToPage(page,
      duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic);

  Future<void> _next() async {
    if (!_last) return _go(_page + 1);
    if (widget.tourOnly) return Navigator.of(context).pop();
    FocusManager.instance.primaryFocus?.unfocus();
    await widget.store.setBabyName(_name.text);
    await widget.store.finishOnboarding();
  }

  String get _cta => switch (_page) {
        0 => 'Get started',
        _ when !_last => 'Continue',
        _ => widget.tourOnly ? 'Done' : 'Start tracking',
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
                    child: _page > 0 || widget.tourOnly
                        ? IconButton(
                            tooltip: widget.tourOnly && _page == 0 ? 'Close' : 'Back',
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
                    child: !_last && !widget.tourOnly
                        ? TextButton(onPressed: () => _go(_count - 1), child: const Text('Skip'))
                        : null,
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pages,
                onPageChanged: (p) => setState(() => _page = p),
                children: [
                  const _WelcomePage(),
                  const _FeaturesPage(),
                  if (!widget.tourOnly)
                    ListenableBuilder(
                      listenable: widget.store,
                      builder: (context, _) => _BabyPage(store: widget.store, name: _name),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: FilledButton(
                onPressed: _next,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  shape: const StadiumBorder(),
                ),
                child: Text(_cta),
              ),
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
              color: AppColors.dark ? AppColors.forType(EntryType.breast) : AppColors.mist,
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
            'One calm place for feeds, sleep, diapers and health. Log in a tap, and let the app '
            'remember the rest.',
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
                (EntryType.other, 'Growth'),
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

  static const _features = [
    (
      Icons.touch_app_rounded,
      'Log in a tap',
      'Breastfeeding with a timer for each side, bottles, pumping, diapers, sleep and '
          'routines, then meals and first foods once they start solids.',
    ),
    (
      Icons.view_timeline_rounded,
      'See the day at a glance',
      "Today shows the timeline, the day's totals and which side to start on next.",
    ),
    (
      Icons.insights_rounded,
      'Spot the patterns',
      'Trends for the last 7 days or any month, with charts for weight, height and more.',
    ),
    (
      Icons.calendar_month_rounded,
      'Keep every appointment',
      'Check-ups and vaccinations in a calendar, with notes from each visit.',
    ),
    (
      Icons.health_and_safety_rounded,
      'Ready for the doctor',
      'A health passport with the latest weight, vaccines and medicines, shared in a tap.',
    ),
    (
      Icons.group_add_rounded,
      'Track together',
      'Invite your partner, a grandparent or the nanny with a link.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Here's what you can do", style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 20),
          for (final (icon, title, text) in _features)
            Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: AppColors.selected, shape: BoxShape.circle),
                    child: Icon(icon, size: 22, color: AppColors.onSelected),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 2),
                        Text(text, style: TextStyle(color: AppColors.muted, height: 1.35)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _BabyPage extends StatelessWidget {
  const _BabyPage({required this.store, required this.name});

  final EntryStore store;
  final TextEditingController name;

  @override
  Widget build(BuildContext context) {
    final birth = store.birthDate;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('About your baby', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 6),
          Text(
            'Their age shows on Today and in the health passport. You can change these any '
            'time in Profile.',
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
        ],
      ),
    );
  }
}
