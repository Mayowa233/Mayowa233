import 'package:flutter/widgets.dart';

import '../logic/net.dart';
import '../nav.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/icons.dart';
import '../widgets/pic.dart';

/// Malete's shop with its lights off, and no signal.
class _LightsOff extends StatelessWidget {
  const _LightsOff({this.width = 288});
  final double width;

  @override
  Widget build(BuildContext context) {
    final skin = context.skin, h = width * .62;
    return ExcludeSemantics(
      child: Center(
        child: SizedBox(
          width: width,
          height: h + 40,
          child: Stack(alignment: Alignment.topCenter, children: [
            ClipRRect(
              borderRadius: rounded(26),
              child: ColorFiltered(
                colorFilter: const ColorFilter.mode(Color(0xB03A1216), BlendMode.srcATop),
                child: FillPic('s-shop', width: width, height: h),
              ),
            ),
            Positioned(
              bottom: 0,
              child: Container(
                width: 88,
                height: 88,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: skin.main,
                  shape: BoxShape.circle,
                  border: Border.all(color: skin.page, width: 7),
                ),
                child: Ic('wifi', size: 40, color: skin.on),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// The two buttons that help someone get their connection back.
class _GetBack extends StatefulWidget {
  const _GetBack();
  @override
  State<_GetBack> createState() => _GetBackState();
}

class _GetBackState extends PageState<_GetBack> {
  bool _trying = false, _still = false;

  Future<void> _try() async {
    setState(() => _trying = true);
    final (on, _) = await (
      Net.connected(),
      // Long enough to see that something is happening.
      Future<void>.delayed(const Duration(milliseconds: 600)),
    ).wait;
    if (!mounted) return;
    setState(() {
      _trying = false;
      _still = !on;
    });
    if (on) store.offline = false;
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Btn('Turn on data or Wi-Fi', onTap: Net.openSwitches),
      const SizedBox(height: 10),
      Btn(
        _trying ? 'Checking' : 'Try again',
        style: BtnStyle.soft,
        busy: _trying,
        onTap: _try,
      ),
      if (_still)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Semantics(
            liveRegion: true,
            child: small('Still no connection', align: TextAlign.center, c: C.red, w: 600),
          ),
        ),
    ],
  );
}

/// Fills the screen when the app is opened without a connection.
class NoInternetPage extends StatelessWidget {
  const NoInternetPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store, tall = MediaQuery.sizeOf(context).height;
    return SafeArea(
      child: LayoutBuilder(
        builder: (_, b) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 20, 28, 20),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: b.maxHeight - 40),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _LightsOff(width: tall < 640 ? 210 : 288),
                const SizedBox(height: 26),
                heading('No internet connection', 29, ls: -1, lh: 1.12, align: TextAlign.center),
                const SizedBox(height: 10),
                tx(
                  'Turn on your mobile data or Wi-Fi to see the shops. This page goes away by itself when you’re connected.',
                  16.5,
                  400,
                  C.mute,
                  0,
                  1.42,
                  TextAlign.center,
                ),
                const SizedBox(height: 24),
                const _GetBack(),
                const SizedBox(height: 6),
                Center(
                  child: Lk('Look around without it', pad: 12, onTap: () {
                    store
                      ..goOn = true
                      ..changed();
                  }),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// In place of a page that was opened without a connection. The page comes when the connection does.
class OfflinePage extends StatelessWidget {
  const OfflinePage(this.name, {super.key});
  final String name;

  @override
  Widget build(BuildContext context) => Pg(
    top: Bar(name),
    body: Scroll([
      Padding(
        padding: const EdgeInsets.fromLTRB(32, 26, 32, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const _LightsOff(width: 240),
          const SizedBox(height: 22),
          heading('You’re offline', 27, ls: -.9, lh: 1.15, align: TextAlign.center),
          const SizedBox(height: 8),
          tx(
            'This page opens when you’re connected again. Your cart and saved items are safe.',
            16,
            400,
            C.mute,
            0,
            1.42,
            TextAlign.center,
          ),
          const SizedBox(height: 22),
          const _GetBack(),
        ]),
      ),
    ]),
  );
}

/// Says so at the top of every page while there's no connection, and for a moment when it's back.
class NetBand extends StatelessWidget {
  const NetBand({super.key, required this.child});
  final Widget child;

  static const _h = 44.0;

  @override
  Widget build(BuildContext context) {
    final store = context.store, off = store.offline, mq = MediaQuery.of(context);
    final safe = mq.padding.top;
    return TweenAnimationBuilder(
      tween: Tween<double>(end: off || store.backOnline ? 1 : 0),
      duration: Duration(milliseconds: calm(context) ? 0 : 320),
      curve: slideCurve,
      child: child,
      builder: (context, t, child) => Column(children: [
        SizedBox(
          height: (safe + _h) * t,
          child: t == 0
              ? null
              : ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.bottomCenter,
                    maxHeight: safe + _h,
                    minHeight: safe + _h,
                    child: _band(context, off, safe),
                  ),
                ),
        ),
        Expanded(
          child: MediaQuery(
            data: mq.copyWith(
              padding: mq.padding.copyWith(top: safe * (1 - t)),
              size: Size(mq.size.width, mq.size.height - _h * t),
            ),
            child: child!,
          ),
        ),
      ]),
    );
  }

  Widget _band(BuildContext context, bool off, double safe) => ColoredBox(
    color: off ? C.ink : C.green,
    child: Padding(
      padding: EdgeInsets.fromLTRB(18, safe, 8, 0),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.1,
        child: Row(children: [
          Ic(off ? 'wifi' : 'chk', size: 20, color: C.on, width: 2.6),
          const SizedBox(width: 10),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: tx(off ? 'No internet connection' : 'You’re back online', 15.5, 600, C.on),
            ),
          ),
          if (off)
            Tap(
              onTap: Net.openSwitches,
              child: SizedBox(
                height: _h,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Center(child: tx('Turn it on', 15, 700, const Color(0xFFFFC593))),
                ),
              ),
            ),
        ]),
      ),
    ),
  );
}
