import 'package:family_hub_board/core/store.dart';
import 'package:family_hub_board/main.dart';
import 'package:family_hub_board/models/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('onboarding shows welcome when not onboarded', (tester) async {
    final store = AppStore();
    await store.load();
    expect(store.onboarded, isFalse);
    await tester.pumpWidget(FamilyHubApp(store: store));
    await tester.pump();
    expect(find.text('Welcome to Family Hub Board'), findsOneWidget);
  });

  testWidgets('shell shows bottom navigation with 5 tabs and home content', (tester) async {
    final store = AppStore();
    await store.load();
    store.onboarded = true;
    await tester.pumpWidget(FamilyHubApp(store: store));
    await tester.pump(const Duration(milliseconds: 300));
    for (final label in ['Home', 'Calendar', 'Chores', 'Shopping', 'More']) {
      expect(find.text(label), findsWidgets, reason: 'missing tab $label');
    }
    expect(find.text('Today'), findsOneWidget);
  });

  testWidgets('tapping Calendar tab opens calendar with Add event FAB', (tester) async {
    final store = AppStore();
    await store.load();
    store.onboarded = true;
    await tester.pumpWidget(FamilyHubApp(store: store));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Calendar').last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('New event'), findsOneWidget);
  });

  test('store persists and reloads data via SharedPreferences mock', () async {
    final a = AppStore();
    await a.load();
    await a.completeOnboarding('Test Parent', 'The Test Family');
    expect(a.workspaceName, 'The Test Family');
    expect(a.members.length, 1);
    expect(a.workspaceCode.length, 6);

    await a.addEvent(CalEvent(
      id: newId(), title: 'Dentist', memberId: a.me!.id,
      start: DateTime.now().add(const Duration(days: 1)),
      end: DateTime.now().add(const Duration(days: 1, hours: 1)),
    ));
    final b = AppStore();
    await b.load();
    expect(b.workspaceName, 'The Test Family');
    expect(b.events.any((e) => e.title == 'Dentist'), isTrue);
  });

  test('recurring chore spawns next occurrence and history on completion', () async {
    final s = AppStore();
    await s.load();
    final memberId = s.me!.id;
    final chore = Chore(id: newId(), title: 'Clean room', assignedTo: memberId, recurrence: 'Weekly', due: DateTime.now());
    await s.addChore(chore);
    await s.completeChore(chore);
    expect(s.history.any((h) => h.choreTitle == 'Clean room'), isTrue);
    expect(s.chores.where((c) => c.title == 'Clean room' && !c.done).length, 1);
  });

  test('joinWithCode rejects wrong code and accepts correct code', () async {
    final s = AppStore();
    await s.load();
    expect(s.joinWithCode('WRONG1', 'New Person', 'Member'), isNotNull);
    final before = s.members.length;
    expect(s.joinWithCode(s.workspaceCode, 'New Person', 'Member'), isNull);
    expect(s.members.length, before + 1);
  });

  test('backup export/import round-trips', () async {
    final s = AppStore();
    await s.load();
    await s.completeOnboarding('A', 'Roundtrip Family');
    final raw = s.exportBackup();
    final other = AppStore();
    expect(other.importBackup(raw), isTrue);
    expect(other.workspaceName, 'Roundtrip Family');
    expect(other.importBackup('not json'), isFalse);
  });

  testWidgets('meets accessibility tap-target guideline on onboarding', (tester) async {
    final store = AppStore();
    await store.load();
    await tester.pumpWidget(FamilyHubApp(store: store));
    await tester.pump();
    expect(find.byType(FilledButton), findsWidgets);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  });
}
