import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'licences.dart';
import 'logic/api.dart';
import 'logic/kept.dart';
import 'logic/live.dart';
import 'logic/net.dart';
import 'logic/phone.dart';
import 'logic/store.dart';
import 'logic/version.dart';
import 'nav.dart';
import 'sheets.dart';
import 'shell.dart';
import 'theme.dart';
import 'widgets/pic.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  addLicences();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  SharedPreferences? prefs;
  try {
    prefs = await SharedPreferences.getInstance();
  } catch (e) {
    // The app still works, it only forgets when closed.
    debugPrint('Nothing will be saved: $e');
  }
  // Another server, for testing.
  const at = String.fromEnvironment('SITE', defaultValue: siteUrl);
  final me = await Phone.about();
  final api = HttpApi(at: at, version: '${me.build}');
  if (kReleaseMode) {
    Slips(api, me.build, me.phone).listen();
    // One part that breaks doesn't fill the page with grey.
    ErrorWidget.builder = (_) => const SizedBox();
  }
  final store = Store(prefs: prefs, api: api)..build = me.build;
  // Known before the first page is drawn, so the right one opens.
  await Net.watch(store);
  runApp(MaleteApp(store: store, live: true));
  NetPhoto.tidy().ignore();
}

class MaleteApp extends StatefulWidget {
  const MaleteApp({super.key, required this.store, this.live = false});
  final Store store;

  /// Keeps asking the server for news.
  final bool live;
  @override
  State<MaleteApp> createState() => MaleteAppState();
}

class MaleteAppState extends State<MaleteApp> {
  late final Nav nav = Nav(widget.store)
    ..askToSave = () => nav.sheet((_) => const SaveChangesSheet());

  late final Live _live = Live(widget.store, nav);

  @override
  void initState() {
    super.initState();
    loadPhoto = widget.store.api.file;
    widget.store.onChange = widget.store.sendKept;
    if (widget.live) _live.start();
  }

  @override
  void dispose() {
    if (widget.live) _live.stop();
    nav.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Malete Marketplace',
        debugShowCheckedModeBanner: false,
        navigatorKey: nav.root,
        theme: ThemeData(
          fontFamily: 'Figtree',
          fontFamilyFallback: const ['Naira'],
          colorScheme: ColorScheme.fromSeed(seedColor: C.main, primary: C.link, brightness: Brightness.light),
          scaffoldBackgroundColor: C.page,
          visualDensity: VisualDensity.standard,
          textSelectionTheme: const TextSelectionThemeData(
            cursorColor: C.link,
            selectionHandleColor: C.link,
            selectionColor: Color(0x558A2A30),
          ),
        ),
        builder: (context, child) => AppScope(
          store: widget.store,
          nav: nav,
          child: MediaQuery.withClampedTextScaling(
            // Larger than this and prices stop fitting beside each other.
            maxScaleFactor: 1.3,
            child: Builder(
              builder: (context) => LiteMode(on: context.store.lite, child: child!),
            ),
          ),
        ),
        home: const Shell(),
      );
}
