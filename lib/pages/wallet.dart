import 'package:flutter/widgets.dart';

import '../data/models.dart' show Side;
import '../logic/orders.dart';
import '../logic/text.dart';
import '../nav.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/fetching.dart';
import '../widgets/fields.dart';
import '../widgets/icons.dart';

/// Money that came back, and what it was spent on.
class WalletPage extends StatelessWidget {
  const WalletPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store, nav = context.nav, m = store.mine, has = m?.wallet ?? 0;
    final going = m?.cashouts.where((c) => c.status != 'sent').toList() ?? const [];
    if (store.unheard) return const Fetching('Wallet', mine: true);
    return Pg(
      top: const Bar('Wallet'),
      body: Scroll(fresh: true, [
        Container(
          margin: const EdgeInsets.fromLTRB(20, 6, 20, 0),
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
          decoration: BoxDecoration(color: C.door, borderRadius: rounded(24)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('You have', style: ts(16, w: 500, c: C.on)),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(naira(has), style: ts(44, w: 750, c: C.on, ls: -1.6, lh: 1.15)),
            ),
            const SizedBox(height: 16),
            Two([
              Btn('Send to my bank', style: BtnStyle.white, height: 50, size: 16, pad: 8,
                  onTap: has >= 100 ? () => nav.go('cashout') : null),
              Btn(nav.side == Side.food ? 'Order food' : 'Shop', style: BtnStyle.white, height: 50, size: 16, pad: 8, onTap: () => nav.tab('home')),
            ]),
          ]),
        ),
        for (final c in going)
          Tip(
            icon: c.status == 'back' ? 'ret' : 'clock',
            margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              tx(
                c.status == 'back' ? '${naira(c.sum)} came back' : '${naira(c.sum)} is on its way',
                16,
                650,
              ),
              Text(
                c.status == 'back' && c.note.isNotEmpty ? c.note : 'To ${c.bank.bank}, ${c.bank.number}',
                style: tipStyle,
              ),
            ]),
          ),
        const Hd('In and out', top: 28),
        if (m == null || m.moves.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: tx('Nothing yet. If an order is cancelled, your money comes here.', 16, 400, C.mute, 0, 1.45),
          ),
        for (final l in m?.moves ?? const [])
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.symmetric(vertical: 13),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: context.skin.line))),
            child: Row(spacing: 13, children: [
              Ic(l.sum > 0 ? 'plus' : 'minus', size: 20, width: 2.6, color: l.sum > 0 ? C.green : C.mute),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  tx(l.why, 16, 550, null, 0, 1.35),
                  small(cap(store.when(l.at))),
                ]),
              ),
              tx('${l.sum > 0 ? '+' : '−'}${naira(l.sum.abs())}', 16.5, 700, l.sum > 0 ? C.green : null),
            ]),
          ),
        const SizedBox(height: 28),
      ]),
    );
  }
}

/// Sends money from the wallet to a bank.
class CashOutPage extends StatefulWidget {
  const CashOutPage({super.key});
  @override
  State<CashOutPage> createState() => _CashOutPageState();
}

class _CashOutPageState extends PageState<CashOutPage> with Fields {
  @override
  List<String> get fieldOrder => const ['sum', 'bank', 'number', 'holder'];

  int get _has => store.mine?.wallet ?? 0;

  @override
  Future<void> submit() async {
    final sum = int.tryParse(value('sum').replaceAll(RegExp(r'\D'), '')) ?? 0;
    final number = value('number').replaceAll(RegExp(r'\D'), '');
    final ok = check({
      'sum': sum < 100 ? 'Send at least ₦100' : sum > _has ? 'You have ${naira(_has)}' : null,
      'bank': value('bank').length > 1 ? null : 'Which bank is it?',
      'number': number.length == 10 ? null : 'Enter the 10 digits of your account number',
      'holder': value('holder').length > 1 ? null : 'Enter the name on the account',
    });
    if (!ok) return;
    final here = nav.staying();
    if (await attempt(() => store.cashOut(sum, value('bank'), number, value('holder')))) {
      if (here()) nav.back();
      nav.toast('${naira(sum)} is on its way to your bank');
    }
  }

  @override
  Widget build(BuildContext context) => store.unheard ? const Fetching('Send to my bank', mine: true) : Pg(
        top: const Bar('Send to my bank'),
        body: Scroll([
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              field('sum', 'How much?', kind: FieldKind.digits, start: '$_has', hint: 'You have ${naira(_has)}'),
              field('bank', 'Bank', kind: FieldKind.name, placeholder: 'Such as Opay or GTBank'),
              field('number', 'Account number', kind: FieldKind.digits, max: 10),
              field('holder', 'Name on the account', kind: FieldKind.name, start: store.who?.name ?? ''),
            ]),
          ),
        ]),
        bottom: Foot([Expanded(child: Btn('Send', busy: busy, onTap: submit))]),
      );
}
