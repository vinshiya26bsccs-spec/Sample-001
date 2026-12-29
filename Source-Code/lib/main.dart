import 'package:flutter/material.dart';
import 'core/notify.dart';
import 'core/store.dart';
import 'core/theme.dart';
import 'core/widgets.dart';
import 'models/models.dart';
import 'screens/calendar.dart';
import 'screens/chores.dart';
import 'screens/home.dart';
import 'screens/more.dart';
import 'screens/shopping.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotifyService.init();
  final store = AppStore();
  await store.load();
  runApp(FamilyHubApp(store: store));
}

class FamilyHubApp extends StatelessWidget {
  final AppStore store;
  const FamilyHubApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => MaterialApp(
        title: 'Family Hub Board',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: themeModeForIndex(store.themeModeIndex),
        builder: (context, child) => AppStoreProvider(store: store, child: child ?? const SizedBox()),
        home: !store.loaded
            ? const Scaffold(body: Center(child: CircularProgressIndicator()))
            : store.onboarded
                ? const ShellScreen()
                : const OnboardingScreen(),
      ),
    );
  }
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _family = TextEditingController();
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final pages = [
      _slide('🏠', 'Welcome to Family Hub Board', 'One calm place for your family’s calendar, chores, shopping, notes and photos.'),
      _slide('📅', 'Plan together', 'Shared calendar with reminders, assignable chores that repeat, and shopping lists everyone can edit.'),
      _slide('📸', 'Private & offline', 'Everything is stored on this device first. No account needed — export a backup to move your hub to another phone.'),
    ];
    return Scaffold(
      body: SafeArea(child: Column(children: [
        Expanded(child: PageView.builder(
          itemCount: pages.length,
          onPageChanged: (i) => setState(() => _page = i),
          itemBuilder: (_, i) => pages[i],
        )),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 0; i < pages.length; i++)
            Container(margin: const EdgeInsets.all(4), width: i == _page ? 24 : 8, height: 8, decoration: BoxDecoration(color: i == _page ? Theme.of(context).colorScheme.primary : Colors.grey, borderRadius: BorderRadius.circular(8))),
        ]),
        Padding(padding: const EdgeInsets.all(20), child: Column(children: [
          if (_page < pages.length - 1)
            FilledButton(onPressed: () => setState(() => _page++), child: const Text('Next'))
          else ...[
            Form(key: _form, child: Column(children: [
              TextFormField(controller: _name, decoration: const InputDecoration(labelText: 'Your name *', prefixIcon: Icon(Icons.person_outline)), validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null),
              const SizedBox(height: 12),
              TextFormField(controller: _family, decoration: const InputDecoration(labelText: 'Family / workspace name *', prefixIcon: Icon(Icons.home_outlined)), validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null),
            ])),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () async {
                if (!_form.currentState!.validate()) return;
                await s.completeOnboarding(_name.text, _family.text);
                if (mounted) snack(context, 'Welcome, ${_name.text.trim()}! Your workspace “${_family.text.trim()}” is ready 🎉');
              },
              icon: const Icon(Icons.arrow_forward), label: const Text('Create my family workspace'),
            ),
            const SizedBox(height: 8),
            TextButton(onPressed: () async {
              await s.setThemeMode(0);
              s.onboarded = true;
              await s.commit();
            }, child: const Text('Explore the sample family workspace instead')),
          ],
        ])),
      ])),
    );
  }

  Widget _slide(String emoji, String title, String body) => Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(emoji, style: const TextStyle(fontSize: 84)),
          const SizedBox(height: 24),
          Text(title, style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          Text(body, style: Theme.of(context).textTheme.bodyLarge, textAlign: TextAlign.center),
        ]),
      );

  @override
  void dispose() { _name.dispose(); _family.dispose(); super.dispose(); }
}

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});
  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  int _index = 0;

  static const _titles = ['Family Hub Board', 'Calendar', 'Chores', 'Shopping', 'More'];

  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final pages = [
      HomeScreen(goTab: (i) => setState(() => _index = i)),
      const CalendarScreen(),
      const ChoresScreen(),
      const ShoppingScreen(),
      const MoreScreen(),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_index]),
        actions: [
          IconButton(tooltip: 'Search', icon: const Icon(Icons.search), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SearchScreen()))),
          Stack(children: [
            IconButton(tooltip: 'Notifications', icon: const Icon(Icons.notifications_outlined), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen()))),
            if (s.unread > 0)
              Positioned(right: 6, top: 6, child: Container(padding: const EdgeInsets.all(3), decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle), child: Text('${s.unread}', style: const TextStyle(color: Colors.white, fontSize: 10)))),
          ]),
        ],
      ),
      body: SafeArea(child: LayoutBuilder(builder: (context, constraints) {
        // Responsive: centre content on tablets/foldables, full-width on phones.
        final maxW = constraints.maxWidth > 900 ? 900.0 : constraints.maxWidth;
        return Center(child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxW), child: IndexedStack(index: _index, children: pages)));
      })),
      floatingActionButton: switch (_index) {
        1 => FloatingActionButton.extended(onPressed: () => showAddEventDialog(context), icon: const Icon(Icons.add), label: const Text('New event')),
        2 => FloatingActionButton.extended(onPressed: () => showAddChoreDialog(context), icon: const Icon(Icons.add), label: const Text('New chore')),
        3 => FloatingActionButton.extended(onPressed: () => _addShopItemQuick(context), icon: const Icon(Icons.add), label: const Text('Add item')),
        _ => null,
      },
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month), label: 'Calendar'),
          NavigationDestination(icon: Icon(Icons.check_circle_outline), selectedIcon: Icon(Icons.check_circle), label: 'Chores'),
          NavigationDestination(icon: Icon(Icons.shopping_cart_outlined), selectedIcon: Icon(Icons.shopping_cart), label: 'Shopping'),
          NavigationDestination(icon: Icon(Icons.more_horiz), label: 'More'),
        ],
      ),
    );
  }

  Future<void> _addShopItemQuick(BuildContext context) async {
    final s = context.store;
    if (s.shopLists.isEmpty) { snack(context, 'Create a shopping list first (Shopping tab)'); setState(() => _index = 3); return; }
    final name = await askText(context, title: 'Item name', hint: 'e.g. Milk');
    if (name == null) return;
    final list = s.shopLists.first;
    await s.addShopItem(list.id, ShopItem(id: newId(), name: name, addedBy: s.me?.id ?? ''));
    if (context.mounted) snack(context, '"$name" added to ${list.name}');
  }
}
