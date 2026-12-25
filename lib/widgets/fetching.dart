import 'package:flutter/widgets.dart';

import '../logic/server.dart';
import '../nav.dart';
import 'cards.dart';
import 'common.dart';

/// Stands in for something this phone hasn't heard of yet, such as an order opened from an alert.
class Fetching extends StatefulWidget {
  const Fetching(this.title, {super.key});
  final String title;
  @override
  State<Fetching> createState() => _FetchingState();
}

class _FetchingState extends State<Fetching> {
  bool _asked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await context.store.pull();
      if (mounted) setState(() => _asked = true);
    });
  }

  @override
  Widget build(BuildContext context) => Pg(
        top: Bar(widget.title),
        body: _asked
            ? Scroll([
                Empty(
                  title: 'This has moved on',
                  buttons: [Btn('Go back', onTap: context.nav.back)],
                ),
              ])
            : const Center(child: Spinner()),
      );
}
