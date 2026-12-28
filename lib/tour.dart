import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'data/catalog.dart';
import 'data/models.dart' show Side;
import 'logic/picks.dart';
import 'logic/store.dart';
import 'logic/text.dart';
import 'logic/version.dart';
import 'nav.dart';
import 'theme.dart';
import 'widgets/common.dart';
import 'widgets/icons.dart';

/// Every tour there is: the two circles, the Marketplace, Food, a shop's pages and a biker's.
/// The website has the same thing for sellers and bikers in website/src/tour.tsx.
const tourNames = ['start', 'market', 'food', 'shop', 'ride'];
const _seen = -1;

/// Something a tour can point at.
class Spot extends StatefulWidget {
  const Spot(this.name, {super.key, required this.child, this.round = false});
  final String name;

  /// It's lit in a circle.
  final bool round;
  final Widget child;

  static final _all = <String, List<BuildContext>>{};

  /// The first of [names] that's on the page in front.
  static BuildContext? find(List<String> names) {
    for (final name in names) {
      for (final c in (_all[name] ?? const <BuildContext>[]).reversed) {
        if (!c.mounted) continue;
        final box = c.findRenderObject();
        if (box is! RenderBox || !box.attached || !box.hasSize || box.size.width < 2 || box.size.height < 2) continue;
        var here = true;
        c.visitAncestorElements((e) {
          final w = e.widget;
          if (w is Offstage && w.offstage || w is IgnorePointer && w.ignoring) here = false;
          return here;
        });
        if (here) return c;
      }
    }
    return null;
  }

  @override
  State<Spot> createState() => _SpotState();
}

class _SpotState extends State<Spot> {
  @override
  void initState() {
    super.initState();
    (Spot._all[widget.name] ??= []).add(context);
  }

  @override
  void dispose() {
    Spot._all[widget.name]?.remove(context);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// One step of a tour.
class Stop {
  const Stop(this.title, this.text, {this.at, this.args = const [], this.on = const [], this.icon, this.end = 'Next'});
  final String title, text;

  /// The page it's on. Null stays where it is.
  final String? at;
  final List<String> args;

  /// What it points at: the first of these that can be seen.
  final List<String> on;

  /// Drawn when there's nothing to point at.
  final String? icon;

  /// What the button says that goes on.
  final String end;
}

const _door = Stop(
  'When the biker arrives',
  'Look at everything first. If it’s right, read out the 4 digits from your order. Keep them to yourself until then.',
  icon: 'lock',
);

/// The steps, for what there is on this phone right now.
List<Stop> stopsOf(String name, Store store) {
  final w = store.who, first = firstName(w?.name);
  switch (name) {
    case 'start':
      return const [
        Stop('Hello', 'Malete has two sides. Here’s what you’ll find in each.', icon: 'home'),
        Stop('Marketplace', 'Shoes, clothes, bags, gadgets and things for your room, from shops around Malete.', on: ['to market']),
        Stop('Food', 'Hot meals and cold drinks from kitchens close to you.', on: ['to food']),
        Stop('Pick one to begin', 'You can move between them any time.', icon: 'bag', end: 'OK'),
      ];
    case 'market':
      final item = store.pickItems((p) => !p.sold).firstOrNull ?? products.values.firstOrNull;
      return [
        const Stop('Welcome to the Marketplace', 'Take a minute to see where everything is, from finding something to having it at your door.', at: 'home', icon: 'shop'),
        if (item != null) ...[
          const Stop('Find anything', 'Type what you need here. It works even if the spelling isn’t perfect.', at: 'home', on: ['search']),
          const Stop('Browse', 'Shoes, clothes, bags, gadgets. Tap a picture to see only those.', at: 'home', on: ['kinds']),
          const Stop('Things for sale', 'They change every time you open the app. Tap one to see more of it.', at: 'home', on: ['items']),
          Stop('Look at every photo', 'Slide left and right for the other sides. Tap a photo to make it bigger.', at: 'product', args: [item.id], on: const ['photos']),
          Stop('Save it', 'Not buying today? Tap the heart, and it waits for you in Saved.', at: 'product', args: [item.id], on: const ['save']),
          Stop('Ask the seller', 'Want to know about the size, the colour or how old it is? Write to them here.', at: 'product', args: [item.id], on: const ['chat']),
          Stop('Add it to your cart', 'You can go on looking around after this, or go and pay.', at: 'product', args: [item.id], on: const ['add']),
        ] else ...[
          const Stop('Browse', 'Shoes, clothes, bags, gadgets and more, each in its own place.', at: 'categories', on: ['tab categories']),
          const Stop('Save what you like', 'Tap the heart on anything, and it waits for you here.', at: 'saved', on: ['tab saved']),
          const Stop('Ask the seller', 'Every item has a button to write to its shop. Ask about the size, the colour or how old it is.', icon: 'msg'),
        ],
        const Stop('Your cart', 'Everything you picked is in here, with the total. You can buy from a few shops at once.', at: 'cart', on: ['tab cart']),
        const Stop('Paying', 'Use your own bank app. Send the exact amount to the account you’re shown, then tap “I’ve sent the money”.', at: 'cart', icon: 'bank'),
        const Stop('On its way', 'The shop gets your order ready and a biker brings it. Your phone tells you each time something changes.', at: 'cart', icon: 'bike'),
        _door,
        if (w == null)
          const Stop('Your account', 'Looking around is open to everyone. Make an account when you want to buy or write to a shop.', at: 'account', on: ['join'])
        else ...[
          const Stop('Your orders', 'See where each one is, and everything you bought before.', at: 'account', on: ['orders']),
          const Stop('Your wallet', 'When an order is cancelled, the money comes here. Pay for something else with it, or send it to your bank.', at: 'account', on: ['wallet']),
        ],
        const Stop('Messages', 'When a shop writes to you, a number shows here.', at: 'home', on: ['msg']),
        const Stop('Updates', 'This bell keeps everything about your orders, in case you missed it on your phone.', at: 'home', on: ['bell']),
        const Stop('Hungry?', 'This takes you to Food. The same button there brings you back.', at: 'home', on: ['switch']),
        const Stop('You’re all set', 'You’ll find this tour in Settings if you want to see it again.', at: 'home', icon: 'chk', end: 'Start shopping'),
      ];
    case 'food':
      final dish = store.pickDishes((d) => !d.gone).firstOrNull;
      return [
        const Stop('Welcome to Food', 'Meals and drinks from kitchens around Malete, brought to where you are.', at: 'fhome', icon: 'pot'),
        const Stop('Where are you?', 'Put your address in first, so your food comes to the right door.', at: 'fhome', on: ['where']),
        if (dish != null) ...[
          const Stop('What do you feel like?', 'Rice, swallow, grills, drinks. Tap one, and the page shows only that.', at: 'fhome', on: ['kinds']),
          const Stop('Slide through', 'Tap a picture to see what’s in it, or tap Add if you’ve made up your mind.', at: 'fhome', on: ['wheel']),
          const Stop('Kitchens', 'Open one to see its whole menu and what people say about it.', at: 'fhome', on: ['kitchens']),
          Stop('Have it your way', 'Choose what goes with it and how many you want, then add it.', at: 'dish', args: [dish.id], on: const ['add']),
        ],
        const Stop('Your order', 'What you add shows at the bottom of the page. Tap that when you’re ready to pay. You can leave the kitchen a note too.', at: 'fhome', icon: 'bag'),
        const Stop('Paying', 'Use your own bank app. Send the exact amount to the account you’re shown, then tap “I’ve sent the money”.', at: 'fhome', icon: 'bank'),
        _door,
        const Stop('Follow your food', 'See when it’s cooking and when the biker is coming.', at: 'forders', on: ['tab forders']),
        const Stop('Back to shopping', 'This takes you to the Marketplace. Your food order waits until you’re back.', at: 'fhome', on: ['switch']),
        const Stop('Enjoy your meal', 'You’ll find this tour in Settings if you want to see it again.', at: 'fhome', icon: 'chk', end: 'Finish'),
      ];
    case 'shop':
      final d = store.desk!, food = d.food, what = food ? 'kitchen' : 'shop';
      return [
        Stop('Welcome, $first', 'This is where you run ${d.name}. Go through it once now, so you’re ready when the first order comes.', at: 'today', icon: food ? 'pot' : 'shop'),
        Stop('Open or closed', 'People can order while this is green. Need a break? Close your $what here, and open it again later.', at: 'today', on: const ['sign']),
        const Stop('What you’ve sold', 'Today is on the right. Tap another day to see how it went.', at: 'today', on: ['sold']),
        Stop('What’s waiting for you', food ? 'New orders, what to cook, and what’s on the way. Tap one to see those orders.' : 'New orders, what to record, and what’s on the way. Tap one to see those orders.', at: 'today', on: const ['tiles']),
        const Stop('All your orders', 'Every order starts in New and ends in Done. Slide this row to see the rest.', at: 'sales', on: ['stages']),
        const Stop('Answer within 1 hour', 'Your phone rings when someone buys. If an hour passes without an answer, the order is cancelled.', at: 'sales', icon: 'clock'),
        if (food) ...[
          const Stop('Accept, then cook', 'Check what they asked for, and any note they left. Start once you’ve accepted.', at: 'sales', icon: 'pot'),
          const Stop('Packed and hot?', 'Tap that it’s ready, and a biker comes for it.', at: 'sales', icon: 'bike'),
        ] else ...[
          const Stop('Record the item', 'Open the order and record it from every side, in good light. The app compares it with your photos and gives it a score.', at: 'sales', icon: 'cam'),
          const Stop('Then accept', 'Happy with the score? Accept, and a biker is called. If it’s low, try again with more light and a steadier hand.', at: 'sales', icon: 'chk'),
          const Stop('Don’t have it yet?', 'Pick the day you’ll have it, and we let the buyer know.', at: 'sales', icon: 'clock'),
          const Stop('When the biker comes', 'They check the item against your video before they take it, so give them the very same one.', at: 'sales', icon: 'bike'),
        ],
        Stop('Messages', food ? 'People ask what’s in a dish, or how spicy it is. A quick reply often gets you the order.' : 'People ask about size, colour and condition. A quick reply often gets you the sale.', at: 'messages', on: const ['tab messages']),
        if (d.json.has('points'))
          Stop('Points', 'You earn them when orders go well. Spend them to put your ${food ? 'dishes' : 'items'} in front of more people.', at: 'today', on: const ['points']),
        const Stop('Your money', 'See how much is coming to you. We send it 2 days after the buyer gets their order.', at: 'today', on: ['money']),
        Stop(food ? 'Your menu' : 'Your items', 'Add ${food ? 'dishes' : 'items'}, change prices and put in your bank account from here.', at: 'desk', on: const ['manage']),
        const Stop('Days and hours', 'Set the times you’re really there. People can only order in those hours.', at: 'desk', on: ['hours']),
        const Stop('Hear every order', 'Check here that your phone can ring for you, even when it’s locked.', at: 'desk', on: ['alerts']),
        const Stop('Need a hand?', 'Write to us here. We answer in the same place.', at: 'desk', on: ['help']),
        const Stop('Buying something?', 'You can shop with this account too.', at: 'desk', on: ['shopping']),
        Stop('You’re ready', 'You’ll find this tour in Settings if you want to see it again.', at: 'today', icon: 'chk', end: 'Go to my $what'),
      ];
    default:
      return [
        Stop('Welcome, $first', 'You’re approved. Here’s how a delivery goes, from start to finish.', at: 'rides', icon: 'bike'),
        const Stop('Start working', 'Turn this on when you’re ready to ride, and off when you’re done. Your phone only rings while it’s on.', at: 'rides', on: ['duty']),
        const Stop('Take a delivery', 'You see the shop, where it’s going and what you earn. The first biker to take it gets it.', at: 'rides', icon: 'bell'),
        const Stop('Get to the shop', 'The address and phone number are on the delivery. Tap “I’m at the shop” when you’re there.', at: 'rides', icon: 'pin'),
        const Stop('Is it the same one?', 'Watch the seller’s video with the item in your hand. If it matches, take it. If it doesn’t, tap “It’s different” and leave it.', at: 'rides', icon: 'cam'),
        const Stop('Hot food', 'There’s no video for food. Check that it’s packed well, then go straight there.', at: 'rides', icon: 'pot'),
        const Stop('At the door', 'Let the buyer look first. Then ask for their 4 digits and type them in. That finishes the delivery.', at: 'rides', icon: 'lock'),
        const Stop('If they don’t want it', 'Tap “They don’t want it” and pick the reason. Then take it back to the shop.', at: 'rides', icon: 'ret'),
        const Stop('What you’ve earned', 'Today, this week, and what’s still coming to you.', at: 'earned', on: ['earned']),
        const Stop('Your bank account', 'Make sure this is right. It’s where your money goes.', at: 'rider', on: ['bank']),
        const Stop('Hear every delivery', 'Check here that your phone can ring for you, even when it’s locked.', at: 'rider', on: ['alerts']),
        const Stop('Need a hand?', 'Write to us here. We answer in the same place.', at: 'rider', on: ['help']),
        const Stop('Ride safe', 'You’ll find this tour in Settings if you want to see it again.', at: 'rides', icon: 'chk', end: 'Finish'),
      ];
  }
}

extension Tours on Nav {
  /// Shows the tour of the side they're on, from the start.
  void takeTour() {
    store.tours.remove(side.name);
    store.keep();
    tab('home');
  }
}

/// Shows a tour to whoever hasn't seen it, over the page it's about. Closing the app half way
/// carries on from there the next time.
class TourHost extends StatefulWidget {
  const TourHost({super.key});
  @override
  State<TourHost> createState() => _TourHostState();
}

class _TourHostState extends State<TourHost> with TickerProviderStateMixin {
  String? _name;
  List<Stop> _stops = const [];
  int _i = 0;

  /// The part that's lit, where it was before, and whether this step has settled.
  Rect? _hole, _was;

  /// The whole of something round, even where it runs off the side.
  Rect? _round;
  bool _ready = false, _moved = false;
  int _tries = 0;
  Timer? _wait, _look;
  late Nav _nav;
  late Store _store;
  late final _slide = AnimationController(vsync: this, duration: const Duration(milliseconds: 300), value: 1);
  late final _appear = AnimationController(vsync: this, duration: const Duration(milliseconds: 220));

  Stop get _stop => _stops[_i];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _nav = context.nav;
    _store = context.store;
    _check();
  }

  @override
  void dispose() {
    _wait?.cancel();
    _look?.cancel();
    if (_name != null) _nav.guide = null;
    _slide.dispose();
    _appear.dispose();
    super.dispose();
  }

  /// The tour that belongs to this page, if they haven't seen it.
  String? _due() {
    if (!_store.started || _store.tooOld || _nav.crossing != null || _nav.sheetUp) return null;
    String? name;
    if (_nav.choosing) {
      name = 'start';
    } else if (_store.side case final side?) {
      if (_store.offline || _nav.stack.length > 1 || _nav.top.name != tabsOf(side).first.$1) return null;
      final here = switch (side) {
        Side.shop => _store.desk != null,
        Side.ride => _store.ride?.status == 'approved',
        _ => _store.stocked,
      };
      if (here) name = side.name;
    }
    return name == null || _store.tours[name] == _seen ? null : name;
  }

  void _check() {
    if (_name != null) {
      // Something else opened, such as an alert that was tapped. They come back to this later.
      final at = _stop.at;
      if (_name == 'start' ? !_nav.choosing : _store.side?.name != _name || at != null && _nav.top.name != at || _store.who == null && !_store.side!.buying) {
        _leave();
      }
      return;
    }
    final due = _due();
    if (due == null) {
      _wait?.cancel();
      _wait = null;
    } else {
      _wait ??= Timer(const Duration(milliseconds: 700), () {
        _wait = null;
        final name = _due();
        if (!mounted || name == null) return;
        _name = name;
        _stops = stopsOf(name, _store);
        _i = (_store.tours[name] ?? 0).clamp(0, _stops.length - 1);
        _nav.guide = _back;
        _appear.forward(from: 0);
        _open();
      });
    }
  }

  /// Goes to a step.
  void _open() {
    final s = _stop;
    _look?.cancel();
    setState(() {
      _ready = _moved = false;
      _tries = 0;
    });
    _store.tours[_name!] = _i;
    _store.keep();
    if (s.at != null) _nav.visit(s.at!, s.args);
    // Once the page is there.
    WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _measure() : null);
  }

  void _measure() {
    if (!mounted || _name == null) return;
    _look?.cancel();
    final s = _stop, c = s.on.isEmpty ? null : Spot.find(s.on), me = context.findRenderObject();
    if (me is! RenderBox || !me.hasSize) return;
    if (c == null && s.on.isNotEmpty && _tries++ < 12) {
      _look = Timer(const Duration(milliseconds: 80), _measure);
      return;
    }
    Rect? to, round;
    if (c != null) {
      final box = c.findRenderObject()! as RenderBox;
      Rect rect() => (box.localToGlobal(Offset.zero) - me.localToGlobal(Offset.zero)) & box.size;
      if (!_moved) {
        _moved = true;
        final r = rect(), h = me.size.height, holder = Scrollable.maybeOf(c, axis: Axis.vertical), scroll = holder?.position;
        // It goes near the top, so what's said about it fits under it.
        final body = holder?.context.findRenderObject(), start = body is RenderBox && body.hasSize ? body.localToGlobal(Offset.zero).dy - me.localToGlobal(Offset.zero).dy : 0.0;
        final want = math.max(start + 10, h < 640 ? 0.0 : h * .17);
        if (scroll != null && scroll.hasContentDimensions && (r.top < want || r.top + math.min(r.height, h * .4) > h * .5)) {
          scroll.jumpTo((scroll.pixels + r.top - want).clamp(scroll.minScrollExtent, scroll.maxScrollExtent));
          WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
          WidgetsBinding.instance.scheduleFrame();
          return;
        }
      }
      final all = Offset.zero & me.size, r = rect().inflate(6);
      if ((c.widget as Spot).round) round = r;
      to = r.intersect(all.deflate(5));
      if (to.width < 8 || to.height < 8) to = null;
    }
    if (!_ready || to != _hole) {
      final quick = calm(context);
      setState(() {
        if (!_ready) {
          _was = _hole;
          _ready = true;
          if (!quick) _slide.forward(from: 0);
        }
        _hole = to;
        _round = round;
      });
      if (quick) _slide.value = 1;
    }
    // Photos arrive and move things.
    _look = Timer(const Duration(milliseconds: 260), _measure);
  }

  void _next() => _i == _stops.length - 1 ? _finish() : _step(1);
  void _step(int by) {
    _i += by;
    _open();
  }

  /// Back on the phone goes back a step. From the first one it closes the tour.
  bool _back() {
    _i == 0 ? _finish() : _step(-1);
    return true;
  }

  /// They've seen it, or don't want to.
  void _finish() {
    _store.tours[_name!] = _seen;
    _store.keep();
    _leave(back: true);
  }

  void _leave({bool back = false}) {
    _look?.cancel();
    _nav.guide = null;
    _name = null;
    _hole = _was = null;
    _nav.endVisits(back: back);
    // This can be while the pages are being drawn.
    if (back) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (_name == null) return const SizedBox();
    return SkinScope(
      skin: Skin.market,
      child: BlockSemantics(
        child: FadeTransition(
          opacity: calm(context) ? const AlwaysStoppedAnimation(1) : _appear,
          child: LayoutBuilder(builder: (context, b) {
            final size = b.biggest, safe = MediaQuery.paddingOf(context);
            return AnimatedBuilder(
              animation: _slide,
              builder: (context, _) {
                final t = slideCurve.transform(_slide.value);
                return CustomMultiChildLayout(
                  delegate: _Beside(hole: _hole, safe: safe),
                  children: [
                    LayoutId(id: _Part.dim, child: _dim(size, t, safe)),
                    if (_ready)
                      LayoutId(
                        id: _Part.words,
                        child: Opacity(opacity: Curves.easeOut.transform(_slide.value), child: _words(size, safe)),
                      ),
                    if (_ready && _hole != null)
                      LayoutId(
                        id: _Part.tip,
                        child: Opacity(
                          opacity: Curves.easeOut.transform(_slide.value),
                          child: IgnorePointer(
                            child: Transform.rotate(angle: math.pi / 4, child: const ColoredBox(color: C.page)),
                          ),
                        ),
                      ),
                  ],
                );
              },
            );
          }),
        ),
      ),
    );
  }

  /// Everything is dark, except what this is about. Tapping that goes on too.
  Widget _dim(Size size, double t, EdgeInsets safe) {
    final to = _round ?? _hole, lit = to == null ? null : Rect.lerp(_round != null || _was == null ? to.inflate(26) : _was, to, t);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTapUp: (d) => (_hole?.contains(d.localPosition) ?? false) ? _next() : null,
      child: CustomPaint(size: Size.infinite, painter: _Dark(lit, round: _round != null)),
    );
  }

  Widget _words(Size size, EdgeInsets safe) {
    final s = _stop, last = _i == _stops.length - 1;
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: 'Tour',
      child: CustomPaint(
        painter: const _Card(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.35,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(spacing: 12, children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: rounded(2),
                    child: SizedBox(
                      height: 4,
                      child: ColoredBox(
                        color: C.wash,
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: (_i + 1) / _stops.length,
                          child: const ColoredBox(color: F.orange),
                        ),
                      ),
                    ),
                  ),
                ),
                tx('${_i + 1} of ${_stops.length}', 14, 550, C.mute),
              ]),
              const SizedBox(height: 14),
              Flexible(
                child: SingleChildScrollView(
                  key: ValueKey(_i),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if (_hole == null && s.icon != null) ...[
                      Container(
                        width: 58,
                        height: 58,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: C.sand, borderRadius: rounded(18)),
                        child: Ic(s.icon!, size: 30, color: C.link),
                      ),
                      const SizedBox(height: 14),
                    ],
                    Semantics(header: true, liveRegion: true, child: heading(s.title, 22, ls: -.6, lh: 1.15)),
                    const SizedBox(height: 6),
                    tx(s.text, 16.5, 400, C.soft, 0, 1.45),
                  ]),
                ),
              ),
              const SizedBox(height: 16),
              Row(children: [
                if (!last) ...[
                  Lk('Skip', size: 16, color: C.soft, pad: 4, label: 'Skip the tour', onTap: _finish),
                  const Spacer(),
                ],
                if (_i > 0) ...[
                  SizedBox(width: 84, child: Btn('Back', style: BtnStyle.soft, height: 46, size: 16, pad: 8, onTap: () => _step(-1))),
                  const SizedBox(width: 8),
                ],
                if (last)
                  Expanded(child: Btn(s.end, height: 46, size: 16, pad: 12, onTap: _next))
                else
                  SizedBox(width: 96, child: Btn(s.end, height: 46, size: 16, pad: 12, onTap: _next)),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

enum _Part { dim, words, tip }

/// Puts the words under what they're about, or above it when there's more room there.
class _Beside extends MultiChildLayoutDelegate {
  _Beside({required this.hole, required this.safe});
  final Rect? hole;
  final EdgeInsets safe;

  @override
  void performLayout(Size size) {
    layoutChild(_Part.dim, BoxConstraints.tight(size));
    positionChild(_Part.dim, Offset.zero);
    if (!hasChild(_Part.words)) return;
    final wide = math.min(size.width - 28, 400.0), top = safe.top + 10, floor = size.height - safe.bottom - 12;
    final h = hole, under = h == null ? 0.0 : floor - h.bottom - 16, over = h == null ? 0.0 : h.top - 16 - top;
    final words = layoutChild(_Part.words, BoxConstraints(minWidth: wide, maxWidth: wide, maxHeight: floor - top));
    final left = h == null ? (size.width - wide) / 2 : (h.center.dx - wide / 2).clamp(14.0, math.max(14.0, size.width - wide - 14)).toDouble();
    final double y;
    var tip = 0.0;
    if (h == null) {
      y = top + (floor - top - words.height) / 2;
    } else if (words.height <= under) {
      y = tip = h.bottom + 16;
    } else if (words.height <= over) {
      y = h.top - 16 - words.height;
      tip = h.top - 16;
    } else if (under >= over) {
      // Something tall. The words cover the end of it.
      y = tip = floor - words.height;
    } else {
      y = top;
      tip = top + words.height;
    }
    positionChild(_Part.words, Offset(left, y));
    if (!hasChild(_Part.tip)) return;
    layoutChild(_Part.tip, const BoxConstraints.tightFor(width: 17, height: 17));
    final x = h == null ? 0.0 : h.center.dx.clamp(left + 30, left + wide - 30).toDouble();
    positionChild(_Part.tip, Offset(x - 8.5, tip - 8.5));
  }

  @override
  bool shouldRelayout(_Beside o) => o.hole != hole || o.safe != safe;
}

class _Dark extends CustomPainter {
  const _Dark(this.lit, {this.round = false});
  final Rect? lit;
  final bool round;

  @override
  void paint(Canvas canvas, Size size) {
    final dark = Paint()..color = const Color(0xB31C0A0C), r = lit;
    if (r == null) return canvas.drawRect(Offset.zero & size, dark);
    final hole = RRect.fromRectAndRadius(r, Radius.circular(round ? r.shortestSide / 2 : math.min(20, r.shortestSide / 2)));
    canvas
      ..drawPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(Offset.zero & size)
          ..addRRect(hole),
        dark,
      )
      ..drawRRect(
        hole,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = F.orange,
      );
  }

  @override
  bool shouldRepaint(_Dark o) => o.lit != lit || o.round != round;
}

/// What the words are written on.
class _Card extends CustomPainter {
  const _Card();

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(24));
    canvas
      ..drawShadow(Path()..addRRect(r), const Color(0xFF000000), 10, false)
      ..drawRRect(r, Paint()..color = C.page);
  }

  @override
  bool shouldRepaint(_Card o) => false;
}
