import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'licences.dart';
import 'logic/store.dart';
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
  runApp(MaleteApp(store: Store(prefs: prefs)));
}

class MaleteApp extends StatefulWidget {
  const MaleteApp({super.key, required this.store});
  final Store store;
  @override
  State<MaleteApp> createState() => MaleteAppState();
}

class MaleteAppState extends State<MaleteApp> {
  late final Nav nav = Nav(widget.store)
    ..askToSave = () => nav.sheet((_) => const SaveChangesSheet());

  @override
  void dispose() {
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
          colorScheme: ColorScheme.fromSeed(seedColor: C.violet, primary: C.link, brightness: Brightness.dark),
          scaffoldBackgroundColor: C.page,
          visualDensity: VisualDensity.standard,
          textSelectionTheme: const TextSelectionThemeData(
            cursorColor: C.link,
            selectionHandleColor: C.link,
            selectionColor: Color(0x668577D6),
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
