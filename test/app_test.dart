import 'package:baby_feed_tracker/data/entry_store.dart';
import 'package:baby_feed_tracker/main.dart';
import 'package:baby_feed_tracker/models/appointment.dart';
import 'package:baby_feed_tracker/models/entry.dart';
import 'package:baby_feed_tracker/models/family.dart';
import 'package:baby_feed_tracker/screens/entry_sheet.dart';
import 'package:baby_feed_tracker/screens/passport_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<EntryStore> _startApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues({'onboarded': true});
  final store = EntryStore();
  await store.load();
  await tester.pumpWidget(BabyFeedTrackerApp(store: store));
  return store;
}

/// Opens the add drawer and picks a feeding type from it.
Future<void> _openAdd(WidgetTester tester, String option) async {
  await tester.tap(find.byTooltip('Add an entry'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('log bottles from the drawer and see them in the summary', (tester) async {
    final store = await _startApp(tester);
    expect(find.text('Start with the next feed'), findsOneWidget);
    expect(find.byTooltip('Add an entry'), findsOneWidget);

    // Formula, 30 ml.
    await _openAdd(tester, 'Bottle feeding');
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byTooltip('More'));
      await tester.pump();
    }
    expect(find.text('30'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(store.entries.single.type, EntryType.bottle);
    expect(find.text('Formula (bottle)'), findsOneWidget);
    expect(find.text('Last feeding just now · Formula 30 ml', findRichText: true), findsOneWidget);
    expect(find.text('Bottle 30 ml'), findsOneWidget); // quick-add repeats it

    // Breast milk, reusing the last amount.
    await _openAdd(tester, 'Bottle feeding');
    await tester.tap(find.text('Breast\nmilk'));
    await tester.pump();
    await tester.tap(find.text('Yes'));
    await tester.pump();
    expect(
      find.descendant(of: find.byType(EntrySheet), matching: find.text('30')),
      findsOneWidget,
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(store.entries, hasLength(2));
    expect(find.text('60 ml bottle', findRichText: true), findsOneWidget);
    expect(find.text('Breast milk (bottle)'), findsOneWidget);
    expect(find.text('Timeline'), findsOneWidget);
    expect(find.text('2 entries'), findsOneWidget);

    // The Trends tab lists today; tapping it comes back to the Today summary.
    await tester.tap(find.text('Trends'));
    await tester.pumpAndSettle();
    expect(find.text('Average per day'), findsNothing);
    expect(find.textContaining('averages a day'), findsNothing);
    final now = DateTime.now();
    final dayRow = find.byKey(ValueKey('day-${now.year}-${now.month}-${now.day}'));
    expect(find.descendant(of: dayRow, matching: find.text('60 ml')), findsOneWidget);
    await tester.ensureVisible(dayRow);
    await tester.pumpAndSettle();
    await tester.tap(dayRow);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open on Today to edit'));
    await tester.pumpAndSettle();
    expect(find.text('Timeline'), findsOneWidget);
  });

  testWidgets('breastfeeding needs a timed side before saving', (tester) async {
    final store = await _startApp(tester);

    await _openAdd(tester, 'Breastfeeding');
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Start a timer or enter the time for a side.'), findsOneWidget);
    expect(store.entries, isEmpty);

    await tester.tap(find.text('Start left'));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1100)));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final saved = store.entries.single;
    expect(saved.type, EntryType.breast);
    expect(saved.endSide, BreastSide.left);
    expect(saved.leftDuration, greaterThan(Duration.zero));
    expect(find.text('Breastfeeding'), findsWidgets);
  });

  testWidgets('closing a drawer with input asks before discarding', (tester) async {
    final store = await _startApp(tester);

    await _openAdd(tester, 'Bottle feeding');
    await tester.tap(find.byTooltip('More'));
    await tester.pump();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Discard this entry?'), findsOneWidget);

    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('Discard this entry?'), findsNothing);
    expect(store.entries, isEmpty);
  });

  testWidgets('log a diaper, a pump, a routine and a weight', (tester) async {
    final store = await _startApp(tester);

    // Diaper: wet and dirty with a rash.
    await _openAdd(tester, 'Diaper');
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Choose wet, dirty or dry.'), findsOneWidget);
    // The quick-add tiles behind the drawer also say Wet and Dirty.
    await tester.tap(find.text('Wet').last);
    await tester.tap(find.text('Dirty').last);
    await tester.tap(find.byType(Switch));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(store.entries.single.diaper, DiaperKind.both);
    expect(store.entries.single.rash, isTrue);
    expect(find.text('1 diaper', findRichText: true), findsOneWidget);

    // Pumping: 60 ml left and 50 ml right.
    await _openAdd(tester, 'Pumping');
    await tester.tap(find.text('Per side'));
    await tester.pump();
    for (var i = 0; i < 12; i++) {
      await tester.tap(find.byTooltip('More').first);
      await tester.pump();
    }
    for (var i = 0; i < 10; i++) {
      await tester.tap(find.byTooltip('More').last);
      await tester.pump();
    }
    expect(find.text('Total 110 ml'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final pump = store.entries.firstWhere((e) => e.type == EntryType.pump);
    expect((pump.leftMl, pump.rightMl, pump.amountMl), (60, 50, 110));
    expect(find.text('110 ml pumped', findRichText: true), findsOneWidget);

    // Routine from the presets.
    await _openAdd(tester, 'Routine');
    await tester.tap(find.text('Tummy time'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(store.entries.where((e) => e.type == EntryType.routine).single.title, 'Tummy time');

    // Measurement: a weight needs a number, in the unit chosen.
    await _openAdd(tester, 'Measurement');
    await tester.tap(find.text('Weight'));
    await tester.pump();
    await tester.enterText(find.byType(TextField).first, 'heavy');
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Enter the weight as a number.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '3,9');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final weight = store.entries.firstWhere((e) => e.type == EntryType.measurement);
    expect((weight.title, weight.value, weight.unit), ('Weight', '3.9', 'kg'));
    expect(weight.duration, Duration.zero);
    expect(find.text('3.9 kg'), findsOneWidget);

    await _openAdd(tester, 'Measurement');
    await tester.tap(find.text('Temperature'));
    await tester.pump();
    await tester.tap(find.text('°F'));
    await tester.pump();
    await tester.enterText(find.byType(TextField).first, '99.5');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final temp = store.entries.firstWhere((e) => e.title == 'Temperature');
    expect((temp.type, temp.value, temp.unit), (EntryType.measurement, '99.5', '°F'));
  });

  testWidgets('medicine: search a name and add the dose', (tester) async {
    final store = await _startApp(tester);
    await _openAdd(tester, 'Medicine and vaccines');
    await tester.tap(find.text('Medicine').last);
    await tester.pump();
    await tester.enterText(find.byType(TextField).first, 'para');
    await tester.pump();
    await tester.tap(find.text('Paracetamol'));
    await tester.pump();
    await tester.enterText(find.byType(TextField).at(1), '2.5');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final e = store.entries.single;
    expect((e.type, e.title, e.value), (EntryType.medicine, 'Medicine', 'Paracetamol 2.5 ml'));
  });

  testWidgets('Other can log something without a preset', (tester) async {
    final store = await _startApp(tester);

    await _openAdd(tester, 'Other');
    await tester.tap(find.text('Something else'));
    await tester.pump();
    await tester.enterText(find.byType(TextField).first, 'Doctor visit');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final e = store.entries.single;
    expect((e.type, e.title, e.value), (EntryType.other, 'Doctor visit', ''));
  });

  testWidgets('profile shows measurements and opens their chart', (tester) async {
    final store = await _startApp(tester);
    final now = DateTime.now();
    Entry weight(int daysAgo, String kg) => Entry(
          id: 'w$daysAgo',
          type: EntryType.measurement,
          start: DateTime(now.year, now.month, now.day - daysAgo, 9),
          end: DateTime(now.year, now.month, now.day - daysAgo, 9),
          title: 'Weight',
          value: kg,
          unit: 'kg',
        );
    await store.upsert(weight(14, '3.9'));
    await store.upsert(weight(7, '4.1'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Trends'));
    await tester.pumpAndSettle();
    expect(find.text('Measurements'), findsNothing);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Health passport'));
    await tester.pumpAndSettle();
    final row = find.text('4.1 kg');
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    expect(find.text('Latest measurements'), findsOneWidget);
    expect(find.textContaining('+0.2 kg since'), findsOneWidget);

    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.text('All values'), findsOneWidget);
    expect(find.text('3.9 kg'), findsWidgets);
  });

  testWidgets('quick add starts a breastfeeding timer that saves from Today', (tester) async {
    final store = await _startApp(tester);

    await tester.tap(find.text('Breastfeed'));
    await tester.pump();
    expect(store.live?.type, EntryType.breast);
    // Nothing runs until a side is picked.
    expect(find.text('Choose a side to start'), findsOneWidget);
    expect(store.live!.running, isFalse);
    expect(
        tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Finish')).onPressed, isNull);

    await tester.tap(find.text('Left'));
    await tester.pump();
    expect(find.text('Timing left side'), findsOneWidget);

    // Switch to the right side, let a second pass, then finish and save.
    await tester.tap(find.text('Right'));
    await tester.pump();
    expect(find.text('Timing right side'), findsOneWidget);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1100)));
    await tester.ensureVisible(find.text('Finish'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finish'));
    await tester.pumpAndSettle();
    expect(find.byType(EntrySheet), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final saved = store.entries.single;
    expect(saved.type, EntryType.breast);
    expect(saved.endSide, BreastSide.right);
    expect(saved.rightDuration, greaterThan(Duration.zero));
    expect(store.live, isNull);
  });

  testWidgets('quick add logs a diaper at once, with undo', (tester) async {
    final store = await _startApp(tester);

    // The quick-add row scrolls sideways; bring the tile into view first.
    await tester.ensureVisible(find.text('Wet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wet'));
    await tester.pump();
    expect(store.entries.single.diaper, DiaperKind.wet);
    await tester.pump(const Duration(milliseconds: 750)); // snackbar slides in
    expect(find.text('Logged diaper · wet'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pump();
    expect(store.entries, isEmpty);
  });

  testWidgets('tapping a day in trends opens its timeline in a sheet', (tester) async {
    final store = await _startApp(tester);
    final now = DateTime.now();
    final at = DateTime(now.year, now.month, now.day, 0, 5);
    await store.upsert(Entry(
      id: 'r1',
      type: EntryType.routine,
      start: at,
      end: at,
      title: 'Tummy time',
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Trends'));
    await tester.pumpAndSettle();
    final dayRow = find.byKey(ValueKey('day-${now.year}-${now.month}-${now.day}'));
    await tester.ensureVisible(dayRow);
    await tester.pumpAndSettle();
    await tester.tap(dayRow);
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: find.byType(BottomSheet), matching: find.text('Tummy time')),
      findsOneWidget,
    );

    await tester.tap(find.text('Open on Today to edit'));
    await tester.pumpAndSettle();
    expect(find.text('Timeline'), findsOneWidget);
  });

  testWidgets('sign in and log out from the profile tab', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final store = await _startApp(tester);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('You are not signed in'), findsOneWidget);

    final signIn = find.widgetWithText(FilledButton, 'Sign in');
    await tester.ensureVisible(signIn);
    await tester.pumpAndSettle();
    await tester.tap(signIn);
    await tester.pumpAndSettle();
    final create = find.widgetWithText(FilledButton, 'Create account');
    await tester.enterText(find.widgetWithText(TextField, 'Your name'), 'Sam');
    await tester.ensureVisible(create);
    await tester.pumpAndSettle();
    await tester.tap(create);
    await tester.pump();
    expect(find.text('Choose who you are to the baby.'), findsOneWidget);
    await tester.tap(find.text('Other'));
    await tester.pump();
    await tester.enterText(find.widgetWithText(TextField, 'For example, Godmother'), 'Godfather');
    await tester.enterText(find.widgetWithText(TextField, 'Email'), 'not-an-email');
    await tester.ensureVisible(create);
    await tester.pumpAndSettle();
    await tester.tap(create);
    await tester.pump();
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Email'), 'sam@example.com');
    await tester.enterText(find.widgetWithText(TextField, 'Password'), 'short');
    await tester.ensureVisible(create);
    await tester.pumpAndSettle();
    await tester.tap(create);
    await tester.pump();
    expect(find.text('Use at least 8 characters for the password.'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Password'), 'babysleeps');
    await tester.ensureVisible(create);
    await tester.pumpAndSettle();
    await tester.tap(create);
    await tester.pumpAndSettle();
    expect(store.account?.email, 'sam@example.com');
    expect(store.myRelationship, 'Godfather');
    expect(find.textContaining('Godfather · sam@example.com'), findsOneWidget);
    expect(find.text('sam@example.com'), findsWidgets);

    final logOut = find.widgetWithText(OutlinedButton, 'Log out');
    await tester.ensureVisible(logOut);
    await tester.pumpAndSettle();
    await tester.tap(logOut);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Log out'));
    await tester.pumpAndSettle();
    expect(store.account, isNull);
    expect(find.text('You are not signed in'), findsOneWidget);

    // Back in with the same account: the password is checked.
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('New here? Create an account'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Email'), 'SAM@example.com');
    await tester.enterText(find.widgetWithText(TextField, 'Password'), 'wrong-one');
    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await tester.pumpAndSettle();
    expect(find.text('That password is not right.'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Password'), 'babysleeps');
    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await tester.pumpAndSettle();
    expect(store.account?.name, 'Sam');
  });

  testWidgets('birth date shows the age on Today', (tester) async {
    final store = await _startApp(tester);
    final now = DateTime.now();
    await store.setBirthDate(DateTime(now.year, now.month, now.day - 21));
    await tester.pumpAndSettle();
    expect(find.text('3 weeks old'), findsWidgets);
  });

  testWidgets('bottle amount can be typed', (tester) async {
    final store = await _startApp(tester);
    await _openAdd(tester, 'Bottle feeding');
    await tester.enterText(
      find.descendant(of: find.byType(EntrySheet), matching: find.byType(TextField)).first,
      '125',
    );
    await tester.pump();
    await tester.tap(find.byTooltip('More'));
    await tester.pump();
    expect(find.text('135'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(store.entries.single.amountMl, 135);
  });

  testWidgets('only sleep has a timer among routines', (tester) async {
    await _startApp(tester);
    await _openAdd(tester, 'Routine');
    await tester.tap(find.text('Bath'));
    await tester.pump();
    expect(find.byTooltip('Enter the time'), findsNothing);
    await tester.tap(find.text('Sleep'));
    await tester.pump();
    expect(find.byTooltip('Enter the time'), findsOneWidget);
  });

  testWidgets('a timed sleep shows as time a day in trends', (tester) async {
    final store = await _startApp(tester);
    await _openAdd(tester, 'Routine');
    await tester.tap(find.text('Sleep'));
    await tester.pump();
    // Starting now, so it's on today whatever the time (a length typed with
    // no start set ends now, which just after midnight starts yesterday).
    final start = find.text('Start time');
    await tester.ensureVisible(start);
    await tester.pumpAndSettle();
    await tester.tap(start);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Now'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Total time'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('45 min'));
    await tester.pump();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.textContaining('45 m'), findsWidgets); // end time row
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final sleep = store.entries.single;
    expect((sleep.title, sleep.duration), ('Sleep', const Duration(minutes: 45)));
    expect(find.text('45 m'), findsOneWidget); // timeline detail

    await tester.tap(find.text('Trends'));
    await tester.pumpAndSettle();
    final now = DateTime.now();
    final dayRow = find.byKey(ValueKey('day-${now.year}-${now.month}-${now.day}'));
    await tester.ensureVisible(dayRow);
    await tester.pumpAndSettle();
    expect(find.descendant(of: dayRow, matching: find.text('Sleep 45m')), findsOneWidget);
    expect(find.textContaining('a day'), findsWidgets);
  });

  testWidgets('quick add puts the most used first', (tester) async {
    final store = await _startApp(tester);
    double x(String text) => tester.getTopLeft(find.text(text).first).dx;
    // Default order before anything is logged.
    expect(x('Breastfeed'), lessThan(x('Pump')));

    final now = DateTime.now();
    for (var i = 0; i < 3; i++) {
      final t = now.subtract(Duration(hours: i + 1));
      await store.upsert(
          Entry(id: 'd$i', type: EntryType.diaper, start: t, end: t, diaper: DiaperKind.dirty));
    }
    final p = now.subtract(const Duration(hours: 5));
    await store.upsert(Entry(id: 'p', type: EntryType.pump, start: p, end: p, amountMl: 50));
    await tester.pumpAndSettle();

    // Dirty diapers (3), then pumping (1), then the rest in default order.
    expect(x('Dirty'), lessThan(x('Pump')));
    expect(x('Pump'), lessThan(x('Breastfeed')));
    expect(x('Breastfeed'), lessThan(x('Wet')));
  });

  testWidgets('health passport opens from profile and copies its summary', (tester) async {
    final store = await _startApp(tester);
    final t = DateTime.now().subtract(const Duration(days: 2));
    await store.upsert(
        Entry(id: 'v', type: EntryType.medicine, start: t, end: t, title: 'Vaccine', value: 'BCG'));
    await store.upsert(Entry(
        id: 'w',
        type: EntryType.measurement,
        start: t,
        end: t,
        title: 'Weight',
        value: '4.2',
        unit: 'kg'));
    await tester.pumpAndSettle();

    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform,
        (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Health passport'));
    await tester.pumpAndSettle();
    expect(find.text('BCG'), findsOneWidget);
    expect(find.text('4.2 kg'), findsOneWidget);
    expect(find.text('No medicines logged yet.'), findsOneWidget);

    await tester.tap(find.text('Copy'));
    await tester.pumpAndSettle();
    expect(copied, contains('BCG'));
    expect(find.text('Copied. Paste it into a message or email.'), findsOneWidget);
  });

  testWidgets('invite someone with a link to send from quick actions', (tester) async {
    final store = await _startApp(tester);
    await store.signIn(const Account(name: 'Nisha', email: 'nisha@example.com'));
    await tester.pumpAndSettle();
    // WhatsApp isn't installed in tests: the launcher says it couldn't open.
    final opened = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/url_launcher'),
      (call) async {
        opened.add((call.arguments as Map)['url'] as String);
        return false;
      },
    );
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    final invite = find.text('Invite someone');
    await tester.ensureVisible(invite);
    await tester.pumpAndSettle();
    await tester.tap(invite);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Their name'), 'Raj');
    await tester.tap(find.text('Create invite link'));
    await tester.pump();
    expect(find.text('Choose or type who they are.'), findsOneWidget);
    await tester.tap(find.text('Grandparent'));
    await tester.tap(find.text('Create invite link'));
    await tester.pumpAndSettle();

    final raj = store.family.single;
    expect((raj.name, raj.relationship, raj.access), ('Raj', 'Grandparent', Access.edit));
    expect(find.text(inviteLink(raj.code)), findsOneWidget);
    expect(
        find.textContaining('Please accept the invitation for our grandparent.'), findsOneWidget);

    await tester.tap(find.text('WhatsApp'));
    await tester.pumpAndSettle();
    expect(opened.single, startsWith('https://wa.me/?text=Please%20accept'));
    expect(find.textContaining("Couldn't open WhatsApp. The invite is copied"), findsOneWidget);
    Navigator.of(tester.element(find.text('WhatsApp'))).pop();
    await tester.pumpAndSettle();
    expect(find.text('Grandparent · Can add and edit'), findsOneWidget);
  });

  testWidgets('join a family with a code', (tester) async {
    final store = await _startApp(tester);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    final join = find.text('Got an invite? Join a family');
    await tester.ensureVisible(join);
    await tester.pumpAndSettle();
    await tester.tap(join);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'k7q');
    await tester.tap(find.text('Join'));
    await tester.pump();
    expect(find.text('Paste the invite link, or its 6-letter code.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'k7q 2mx');
    await tester.tap(find.text('Join'));
    await tester.pump();
    // They say who they are to the baby before joining.
    expect(find.text('Choose who you are to the baby.'), findsOneWidget);
    await tester.tap(find.text('Grandparent'));
    await tester.pump();
    await tester.ensureVisible(find.text('Join'));
    await tester.tap(find.text('Join'));
    await tester.pumpAndSettle();
    expect(store.myRelationship, 'Grandparent');
    expect(store.joinCode, 'K7Q2MX');
    expect(find.textContaining('Joining with code K7Q2MX'), findsOneWidget);
  });

  testWidgets('add, edit and delete an appointment in the calendar', (tester) async {
    final store = await _startApp(tester);
    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing planned. A free day.'), findsOneWidget);

    await tester.tap(find.text('Add appointment'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vaccination'));
    await tester.pump();
    await tester.enterText(find.widgetWithText(TextField, 'Where'), 'Riverside clinic');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final a = store.appointments.single;
    expect((a.kind, a.title, a.place),
        (AppointmentKind.vaccination, 'Vaccination', 'Riverside clinic'));
    expect(find.text('NEXT UP'), findsOneWidget);

    // Edit from the day's list, then delete.
    await tester.ensureVisible(find.text('Vaccination').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vaccination').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'What'), '8-week jabs');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(store.appointments.single.title, '8-week jabs');

    await tester.ensureVisible(find.text('8-week jabs').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('8-week jabs').last);
    await tester.pumpAndSettle();
    final delete = find.text('Delete appointment');
    await tester.ensureVisible(delete);
    await tester.pumpAndSettle();
    await tester.tap(delete);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(store.appointments, isEmpty);
  });

  testWidgets('today shows the next appointment within a week', (tester) async {
    final store = await _startApp(tester);
    final soon = DateTime.now().add(const Duration(days: 3));
    await store.saveAppointment(Appointment(
      id: 'a',
      kind: AppointmentKind.checkup,
      title: '2-month check-up',
      start: DateTime(soon.year, soon.month, soon.day, 10, 30),
    ));
    await store.saveAppointment(Appointment(
      id: 'b',
      kind: AppointmentKind.doctor,
      title: 'Far away',
      start: DateTime.now().add(const Duration(days: 30)),
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('2-month check-up', findRichText: true), findsOneWidget);
    expect(find.textContaining('in 3 days', findRichText: true), findsOneWidget);
    expect(find.textContaining('Far away', findRichText: true), findsNothing);

    // Dismissing hides it, and it stays hidden after a restart.
    await tester.tap(find.byTooltip('Dismiss'));
    await tester.pumpAndSettle();
    expect(find.textContaining('2-month check-up', findRichText: true), findsNothing);
    final reloaded = EntryStore();
    await reloaded.load();
    expect(reloaded.dismissedAppointment, 'a');

    // The calendar still has it.
    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle();
    expect(find.text('NEXT UP'), findsOneWidget);
  });

  testWidgets('visit notes after an appointment', (tester) async {
    final store = await _startApp(tester);
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    await store.saveAppointment(Appointment(
      id: 'v',
      kind: AppointmentKind.checkup,
      title: '6-week check',
      start: DateTime(yesterday.year, yesterday.month, yesterday.day, 10),
      withWhom: 'Dr Patel',
    ));
    await tester.pumpAndSettle();

    // Today stays clean; the visit's row in the calendar invites notes.
    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle();
    final add = find.text('Add visit notes').last;
    await tester.ensureVisible(add);
    await tester.pumpAndSettle();
    await tester.tap(add);
    await tester.pumpAndSettle();
    // Notes come before the appointment's details.
    expect(
      tester.getTopLeft(find.text('Visit notes')).dy,
      lessThan(tester.getTopLeft(find.text('Appointment details')).dy),
    );
    expect(find.text('Visit notes'), findsOneWidget);
    await tester.enterText(
        find.widgetWithText(TextField, 'e.g. Weight on track. Next vaccines at 12 weeks.'),
        'Gaining well. Start tummy time twice a day.');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(store.appointments.single.visitNotes, 'Gaining well. Start tummy time twice a day.');

    // The calendar's past visits show the notes instead of the prompt.
    final notes = find.text('Gaining well. Start tummy time twice a day.');
    await tester.ensureVisible(notes.last);
    expect(notes, findsWidgets);
    expect(find.text('PAST VISITS'), findsOneWidget);
    expect(find.text('Add visit notes'), findsNothing);

    // And so does the health passport.
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Health passport'));
    await tester.pumpAndSettle();
    final recent = find.text('Recent visits');
    await tester.scrollUntilVisible(recent, 300,
        scrollable: find
            .descendant(of: find.byType(PassportScreen), matching: find.byType(Scrollable))
            .first);
    expect(recent, findsOneWidget);
  });

  testWidgets('breastfeeding total time can be entered by hand', (tester) async {
    final store = await _startApp(tester);
    await _openAdd(tester, 'Breastfeeding');
    // Ended on right, then type the total.
    await tester.tap(find.text('Right').last);
    await tester.pump();
    final total = find.text('Total time');
    await tester.ensureVisible(total);
    await tester.pumpAndSettle();
    await tester.tap(total);
    await tester.pumpAndSettle();
    await tester.tap(find.text('15 min'));
    await tester.pump();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('15 m'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final e = store.entries.single;
    expect((e.breastDuration, e.rightDuration, e.endSide),
        (const Duration(minutes: 15), const Duration(minutes: 15), BreastSide.right));
  });

  testWidgets('routine total time can be entered without start or end', (tester) async {
    final store = await _startApp(tester);
    await _openAdd(tester, 'Routine');
    await tester.tap(find.text('Sleep'));
    await tester.pump();
    final total = find.text('Total time');
    await tester.ensureVisible(total);
    await tester.pumpAndSettle();
    await tester.tap(total);
    await tester.pumpAndSettle();
    await tester.tap(find.text('15 min'));
    await tester.pump();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('15 m'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final e = store.entries.single;
    expect(e.duration, const Duration(minutes: 15));
    // It just ended, so it doesn't end in the future.
    expect(e.end.isAfter(DateTime.now()), isFalse);
  });

  testWidgets('first time: welcome, what the app does, then the baby', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final store = EntryStore();
    await store.load();
    expect(store.onboarded, isFalse);
    await tester.pumpWidget(BabyFeedTrackerApp(store: store));

    expect(find.text('Welcome to\nOh baby baby!'), findsOneWidget);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.text("We've got you, day and night"), findsOneWidget);
    expect(find.text('Share with family'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // An account comes before the baby's details.
    expect(find.text("Let's get you set up"), findsOneWidget);
    expect(find.text('Skip'), findsNothing);
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your name.'), findsOneWidget);
    expect(find.text('Now, tell us about your little one'), findsNothing);
    await tester.enterText(find.widgetWithText(TextField, 'Your name'), 'Nisha');
    await tester.tap(find.text('Mum'));
    await tester.pump();
    await tester.enterText(find.widgetWithText(TextField, 'Email'), 'nisha@example.com');
    await tester.enterText(find.widgetWithText(TextField, 'Password'), 'anika2026');
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    expect(store.account?.email, 'nisha@example.com');
    expect(store.myRelationship, 'Mum');

    expect(find.text('Now, tell us about your little one'), findsOneWidget);
    // The name and date of birth are needed to start.
    await tester.enterText(find.widgetWithText(TextField, "Baby's name"), 'Anika');
    await tester.tap(find.text("Let's begin"));
    await tester.pumpAndSettle();
    expect(find.text("Add your baby's date of birth."), findsOneWidget);
    await tester.tap(find.text('Date of birth'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Let's begin"));
    await tester.pumpAndSettle();
    expect(store.babyName, 'Anika');
    expect(store.hasBabyDetails, isTrue);
    expect(find.byTooltip('Add an entry'), findsOneWidget);
    expect(find.text('Add details'), findsNothing);

    // It doesn't come back, and Profile can show the introduction again.
    final again = EntryStore();
    await again.load();
    expect(again.onboarded, isTrue);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    final replay = find.text('See the welcome again');
    await tester.ensureVisible(replay);
    await tester.pumpAndSettle();
    await tester.tap(replay);
    await tester.pumpAndSettle();
    // The whole flow, baby details included, back to Profile at the end.
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text("You're all set"), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, "Baby's name"), findsOneWidget);
    expect(find.text('Anika'), findsOneWidget);
    await tester.tap(find.text("Let's begin"));
    await tester.pumpAndSettle();
    expect(find.text('See the welcome again'), findsOneWidget);
    expect(store.babyName, 'Anika');
  });

  testWidgets('people with entries from before skip the welcome', (tester) async {
    SharedPreferences.setMockInitialValues({'baby_name': 'Anika'});
    final store = EntryStore();
    await store.load();
    expect(store.onboarded, isTrue);
  });

  testWidgets('trends invite the first entry, then switch to months', (tester) async {
    final store = await _startApp(tester);
    await tester.tap(find.text('Trends'));
    await tester.pumpAndSettle();
    expect(find.text('Your patterns will show up here'), findsOneWidget);
    expect(find.text('Last 7 days'), findsNothing);

    await store.upsert(Entry(
      id: 'a',
      type: EntryType.bottle,
      start: DateTime.now().subtract(const Duration(days: 1)),
      end: DateTime.now().subtract(const Duration(days: 1)),
      amountMl: 90,
    ));
    await tester.pumpAndSettle();
    expect(find.text('Your patterns will show up here'), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('Last 7 days'), findsOneWidget);

    // A rolling window: back 7 days at a time, not to a calendar week.
    await tester.tap(find.byTooltip('Previous 7 days'));
    await tester.pumpAndSettle();
    final ago = DateTime.now().subtract(const Duration(days: 7));
    expect(find.text('7 days to ${DateFormat('d MMM').format(ago)}'), findsOneWidget);
    await tester.tap(find.byTooltip('Next 7 days'));
    await tester.pumpAndSettle();
    expect(find.text('Last 7 days'), findsOneWidget);

    expect(find.text('Month'), findsNothing);
  });

  testWidgets('quick add buttons can be closed and added back', (tester) async {
    final store = await _startApp(tester);
    expect(find.text('Wet'), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('Close Diaper, Wet'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close Diaper, Wet'));
    await tester.pumpAndSettle();
    expect(store.hiddenQuickActions, {'wet'});
    expect(find.text('Wet'), findsNothing);

    await tester.ensureVisible(find.byTooltip('Add a quick button (1 closed)'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add a quick button (1 closed)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wet'));
    await tester.pumpAndSettle();
    expect(find.text('Wet'), findsOneWidget);
    expect(store.hiddenQuickActions, isEmpty);
  });

  testWidgets('quick add opens routine and medicine drawers', (tester) async {
    await _startApp(tester);
    final medicine = find.text('Dose or vaccine');
    await tester.ensureVisible(medicine);
    await tester.pumpAndSettle();
    await tester.tap(medicine);
    await tester.pumpAndSettle();
    expect(find.text('Medicine and vaccines'), findsOneWidget);
    expect(find.text('Vaccine'), findsOneWidget);
    expect(find.text('Weight'), findsNothing);
  });

  testWidgets('quick add repeats the last routine', (tester) async {
    final store = await _startApp(tester);
    final t = DateTime.now().subtract(const Duration(hours: 2));
    await store
        .upsert(Entry(id: 'r', type: EntryType.routine, start: t, end: t, title: 'Tummy time'));
    await tester.pumpAndSettle();
    final tile = find.text('Tummy time').first;
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(store.entries.where((e) => e.title == 'Tummy time').length, 2);
  });

  testWidgets('trends cards can be closed and added back', (tester) async {
    final store = await _startApp(tester);
    await store.upsert(Entry(
      id: 'a',
      type: EntryType.bottle,
      start: DateTime.now().subtract(const Duration(days: 1)),
      end: DateTime.now().subtract(const Duration(days: 1)),
      amountMl: 90,
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Trends'));
    await tester.pumpAndSettle();

    expect(find.text('Formula'), findsOneWidget);
    await tester.tap(find.byTooltip('Close Formula'));
    await tester.pumpAndSettle();
    expect(find.text('Formula'), findsNothing);
    expect(store.hiddenAverages, contains('Formula'));

    final add = find.text('Add a card (1)');
    await tester.ensureVisible(add);
    await tester.pumpAndSettle();
    await tester.tap(add);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Formula'));
    await tester.pumpAndSettle();
    expect(find.text('Formula'), findsOneWidget);
    expect(store.hiddenAverages, isEmpty);
    expect(find.textContaining('Add a card'), findsNothing);
  });

  testWidgets('tapping an average card lists the days behind it', (tester) async {
    final store = await _startApp(tester);
    final today = DateTime.now();
    for (var k = 1; k <= 2; k++) {
      final d = DateTime(today.year, today.month, today.day - k, 10);
      await store
          .upsert(Entry(id: 'b$k', type: EntryType.bottle, start: d, end: d, amountMl: 60 * k));
    }
    await tester.pumpAndSettle();
    await tester.tap(find.text('Trends'));
    await tester.pumpAndSettle();
    expect(find.text('90 ml a day'), findsOneWidget);
    await tester.tap(find.text('90 ml a day'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Each day behind the average of 90 ml a day'), findsOneWidget);
    expect(find.text('60 ml'), findsWidgets);
    expect(find.text('120 ml'), findsWidgets);
  });

  testWidgets('diapers can be added back after closing every trends card', (tester) async {
    final store = await _startApp(tester);
    final day = DateTime.now().subtract(const Duration(days: 1));
    await store.upsert(Entry(
        id: 'd', type: EntryType.diaper, start: day, end: day, diaper: DiaperKind.values.first));
    await store
        .upsert(Entry(id: 'r', type: EntryType.routine, title: 'Bath', start: day, end: day));
    for (final n in [
      'Breastfeeding',
      'Formula',
      'Breast milk by bottle',
      'Pumped',
      'Diapers',
      'Bath'
    ]) {
      await store.setAverageHidden(n, true);
    }
    await tester.pumpAndSettle();
    await tester.tap(find.text('Trends'));
    await tester.pumpAndSettle();
    final add = find.text('Add a card (6)');
    await tester.ensureVisible(add);
    await tester.pumpAndSettle();
    await tester.tap(add);
    await tester.pumpAndSettle();
    final diapers = find.text('Diapers').last;
    await tester.scrollUntilVisible(diapers, 100, scrollable: find.byType(Scrollable).last);
    await tester.tap(diapers);
    await tester.pumpAndSettle();
    expect(store.hiddenAverages, isNot(contains('Diapers')));
  });

  testWidgets('leaving the baby out of the welcome: Today asks until it is added', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final store = EntryStore();
    await store.load();
    await store.createAccount(const Account(name: 'Nisha', email: 'n@example.com'), 'anika2026');
    await tester.pumpWidget(BabyFeedTrackerApp(store: store));

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text("I'll add these later"));
    await tester.pumpAndSettle();
    expect(store.onboarded, isTrue);
    expect(find.text('Tell us about your little one'), findsOneWidget);

    await tester.tap(find.text('Add details'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text("Add your baby's name and date of birth."), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, "Baby's name"), 'Anika');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text("Add your baby's date of birth."), findsOneWidget);
    await tester.tap(find.text('Date of birth'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(store.babyName, 'Anika');
    expect(find.text('Add details'), findsNothing);
    expect(find.byTooltip('Add an entry'), findsOneWidget);
  });
}
