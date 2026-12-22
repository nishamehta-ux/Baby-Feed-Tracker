import 'package:baby_feed_tracker/data/entry_store.dart';
import 'package:baby_feed_tracker/main.dart';
import 'package:baby_feed_tracker/models/entry.dart';
import 'package:baby_feed_tracker/models/passport.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

DateTime _monthsAgo(int months) {
  final now = DateTime.now();
  return DateTime(now.year, now.month - months, now.day);
}

Future<EntryStore> _store({int? months}) async {
  SharedPreferences.setMockInitialValues({'onboarded': true});
  final store = EntryStore();
  await store.load();
  if (months != null) await store.setBirthDate(_monthsAgo(months));
  return store;
}

Future<EntryStore> _startApp(WidgetTester tester, {int? months}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final store = await _store(months: months);
  await tester.pumpWidget(BabyFeedTrackerApp(store: store));
  return store;
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  test('meals arrive at 6 months, or whenever Profile says', () async {
    var store = await _store(months: 5);
    expect((store.eatsSolids, store.showSolidsNews), (false, false));

    store = await _store(months: 6);
    expect((store.eatsSolids, store.showSolidsNews), (true, true));
    await store.dismissSolidsNews();
    expect(store.showSolidsNews, isFalse);

    // An early starter, and one who isn't ready yet.
    store = await _store(months: 4);
    await store.setSolids(true);
    expect((store.eatsSolids, store.showSolidsNews), (true, false));
    store = await _store(months: 7);
    await store.setSolids(false);
    expect(store.eatsSolids, isFalse);
    await store.setSolids(null);
    expect(store.eatsSolids, isTrue);
  });

  test('foods tried and reactions go in the health passport', () {
    final t = DateTime(2026, 12, 1, 12);
    Entry meal(int day, List<String> foods, {String reaction = ''}) => Entry(
        id: '$day',
        type: EntryType.meal,
        start: t.add(Duration(days: day)),
        end: t.add(Duration(days: day)),
        foods: foods,
        reaction: reaction);
    final p = Passport.from(
      [
        meal(0, ['Banana']),
        meal(1, ['Banana', 'Egg'], reaction: 'Rash'),
      ],
      babyName: 'Anika',
      birthDate: null,
      now: DateTime(2026, 12, 5),
    );
    expect([for (final f in p.foods) f.name], ['Egg', 'Banana']);
    expect(p.reactions.single.reaction, 'Rash');
    expect(p.toText(), contains('Rash after Banana, Egg'));
  });

  testWidgets('a young baby sees milk only until Profile switches on solids', (tester) async {
    final store = await _startApp(tester, months: 4);
    await tester.tap(find.text('Add an entry'));
    await tester.pumpAndSettle();
    expect(find.text('Meal'), findsNothing);
    expect(find.text('Bottle feeding'), findsOneWidget);
    Navigator.of(tester.element(find.text('Bottle feeding'))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Milk and solids'));
    expect(store.solidsChoice, isTrue);
    expect(find.text('Set by age instead'), findsOneWidget);

    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    expect(find.text('First foods'), findsOneWidget); // the quick add tile

    // Log a meal: chosen and typed foods, how much, and a reaction.
    await tester.tap(find.text('Add an entry'));
    await tester.pumpAndSettle();
    expect(find.text('Bottle or cup'), findsOneWidget);
    await tester.tap(find.text('Meal').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Choose or type what they ate.'), findsOneWidget);
    await _tap(tester, find.text('Banana'));
    await tester.enterText(find.widgetWithText(TextField, 'e.g. Mango, rice'), 'mango');
    await _tap(tester, find.text('Most'));
    await _tap(tester, find.text('Loved it'));
    await _tap(tester, find.byType(Switch));
    await _tap(tester, find.text('Rash'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final m = store.entries.single;
    expect(m.foods, ['Banana', 'Mango']);
    expect((m.type, m.portion, m.mood, m.reaction),
        (EntryType.meal, MealPortion.most, MealMood.loved, 'Rash'));
    expect(find.text('Banana, Mango'), findsOneWidget);
    expect(find.text('1 meal', findRichText: true), findsOneWidget); // the day's chip
    expect(find.text('Last: Banana +1'), findsOneWidget);
  });

  testWidgets('at 6 months Today says meals have arrived; not yet hides them', (tester) async {
    final store = await _startApp(tester, months: 6);
    expect(find.textContaining('time for first foods'), findsOneWidget);
    await tester.tap(find.text('Not started yet'));
    await tester.pumpAndSettle();
    expect(find.textContaining('time for first foods'), findsNothing);
    expect((store.eatsSolids, store.solidsChoice), (false, false));
    expect(find.text('First foods'), findsNothing);
  });

  testWidgets('water is logged from the bottle drawer', (tester) async {
    final store = await _startApp(tester, months: 8);
    await store.dismissSolidsNews();
    await tester.tap(find.text('Add an entry'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bottle or cup'));
    await tester.pumpAndSettle();
    expect(find.text("Cow's\nmilk"), findsNothing); // from a year
    await _tap(tester, find.text('Water'));
    await tester.enterText(find.byType(TextField).first, '60');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final w = store.entries.single;
    expect((w.type, w.title, w.amountMl), (EntryType.drink, 'Water', 60));
    expect(find.text('60 ml water', findRichText: true), findsOneWidget); // the day's chip
  });
}
