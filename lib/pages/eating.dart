import 'package:flutter/widgets.dart';

import '../logic/orders.dart';
import '../nav.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/motion.dart';
import '../widgets/plate.dart';
import 'orders.dart';

class FoodOrdersPage extends StatelessWidget {
  const FoodOrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store, nav = context.nav, all = store.ordersOf(food: true);
    final open = all.where((o) => o.open).toList(), past = all.where((o) => !o.open).toList();
    return Pg(
      top: const TabBarTitle('Orders'),
      body: Scroll([
        if (all.isEmpty)
          EmptyPlate(
            title: 'No food ordered yet',
            text: store.who != null ? 'What you order shows here.' : 'Log in to see your orders.',
            button: store.who != null
                ? Btn('Find something to eat', onTap: () => nav.tab('fhome'))
                : Btn('Log in', onTap: () => nav.go('login')),
          ),
        for (final o in open)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
            child: OpenOrderCard(o, key: ValueKey(o.id)),
          ),
        if (past.isNotEmpty) FoodHd(open.isEmpty ? 'You ate' : 'Before that', top: open.isEmpty ? 8 : 26),
        for (final o in past) PastOrderRow(o),
        const SizedBox(height: 20),
      ]),
    );
  }
}

/// A clean plate, for pages with nothing on them yet.
class EmptyPlate extends StatelessWidget {
  const EmptyPlate({super.key, required this.title, required this.text, required this.button});
  final String title, text;
  final Widget button;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(32, 44, 32, 10),
    child: Column(children: [
      const PopIn(rise: 14, child: BarePlate(size: 168, rim: Color(0xFFB5482F))),
      const SizedBox(height: 34),
      foodHead(title, 28, align: TextAlign.center),
      const SizedBox(height: 8),
      ft(text, 16.5, 400, F.mute, 1.45, TextAlign.center),
      const SizedBox(height: 22),
      button,
    ]),
  );
}
