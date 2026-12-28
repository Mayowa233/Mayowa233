import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/account.dart';
import '../logic/api.dart';
import '../logic/text.dart';
import '../nav.dart';
import '../theme.dart';
import 'common.dart';
import 'icons.dart';

/// Puts spaces in a phone number while it is typed: 0803 000 0000.
class PhoneFormat extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue old, TextEditingValue now) {
    final t = now.text;
    if (t.startsWith('+') || now.selection.baseOffset != t.length) return now;
    final text = phoneText(t);
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}

enum FieldKind { text, name, phone, email, password, newPassword, address, digits, plain }

/// Text boxes, their errors, and moving from one to the next.
///
/// Typing clears an error. When a form is sent with mistakes, the first one is shown and focused.
mixin Fields<T extends StatefulWidget> on PageState<T> {
  final _text = <String, TextEditingController>{};
  final _focus = <String, FocusNode>{};
  final _anchor = <String, GlobalKey>{};
  final _shown = <String>{};
  final errors = <String, String>{};
  bool busy = false;

  /// The boxes on the page now, from top to bottom.
  List<String> get fieldOrder;

  /// Called for Done or Go on the last box.
  void submit();

  TextEditingController text(String k, [String start = '']) =>
      _text.putIfAbsent(k, () => TextEditingController(text: start));
  FocusNode focusOf(String k) => _focus.putIfAbsent(k, FocusNode.new);
  String value(String k) => _text[k]?.text.trim() ?? '';

  @override
  void dispose() {
    for (final c in _text.values) {
      c.dispose();
    }
    for (final f in _focus.values) {
      f.dispose();
    }
    super.dispose();
  }

  /// Shows these errors. True if there are none.
  bool check(Map<String, String?> found) {
    setState(() {
      errors.clear();
      for (final e in found.entries) {
        if (e.value != null) errors[e.key] = e.value!;
      }
    });
    if (errors.isEmpty) return true;
    final first = fieldOrder.where(errors.containsKey).firstOrNull;
    if (first != null) focusField(first);
    return false;
  }

  void focusField(String k) {
    focusOf(k).requestFocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = _anchor[k]?.currentContext;
      if (c == null || !c.mounted) return;
      Scrollable.ensureVisible(
        c,
        alignment: .4,
        duration: Duration(milliseconds: calm(c) ? 0 : 200),
      );
    });
  }

  /// Does something on the server, with a spinner on the button. What the server says is wrong with a box
  /// is shown under it, and the rest near the bottom. True if it worked.
  Future<bool> attempt(Future<void> Function() job) async {
    if (busy) return false;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => busy = true);
    try {
      await nav.wait(job);
      return true;
    } on Problem catch (p) {
      if (!mounted) return false;
      // The website calls the email box "login".
      final mine = {
        for (final e in p.fields.entries)
          if ((e.key == 'login' ? 'email' : e.key) case final k when fieldOrder.contains(k)) k: e.value,
      };
      if (mine.isEmpty) {
        nav.toast(p.message);
      } else {
        check(mine);
      }
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget field(
    String k,
    String label, {
    FieldKind kind = FieldKind.text,
    String start = '',
    String? hint,
    String? tag,
    String? placeholder,
    int? max,
    ValueChanged<String>? onChanged,
    bool strength = false,
  }) {
    final secret = kind == FieldKind.password || kind == FieldKind.newPassword;
    final hidden = secret && !_shown.contains(k);
    final error = errors[k];
    final c = text(k, start);
    Widget? below;
    if (error != null) {
      below = Semantics(liveRegion: true, child: tx(error, 14.5, 550, C.red, 0, 1.35));
    } else if (strength) {
      below = _strength(c.text, hint!);
    } else if (hint != null) {
      below = tx(hint, 14.5, 400, C.mute, 0, 1.35);
    }
    final at = fieldOrder.indexOf(k), last = at == fieldOrder.length - 1;
    OutlineInputBorder border(Color color, double w) => OutlineInputBorder(
          borderRadius: rounded(14),
          borderSide: BorderSide(color: color, width: w),
        );
    return Padding(
      key: _anchor.putIfAbsent(k, GlobalKey.new),
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ExcludeSemantics(
          child: Says(TextSpan(children: [
            TextSpan(text: label, style: ts(15.5, w: 600)),
            if (tag != null)
              TextSpan(text: '  $tag', style: ts(14, c: C.mute)),
          ])),
        ),
        const SizedBox(height: 6),
        Semantics(
          label: [label, ?tag].join(', '),
          hint: error ?? hint,
          child: Stack(alignment: Alignment.centerRight, children: [
            // The board at the bottom covers a part of the page. A box being typed in stays clear of it.
            Builder(
              builder: (context) => TextField(
                key: ValueKey('field-$k'),
                controller: c,
                focusNode: focusOf(k),
                scrollPadding: EdgeInsets.fromLTRB(
                  20,
                  20,
                  20,
                  20 + MediaQuery.paddingOf(context).bottom,
                ),
                obscureText: hidden,
                autocorrect: false,
                enableSuggestions: !secret,
                maxLength: max,
                keyboardType: switch (kind) {
                  FieldKind.phone => TextInputType.phone,
                  FieldKind.digits => TextInputType.number,
                  FieldKind.email => TextInputType.emailAddress,
                  FieldKind.address => TextInputType.streetAddress,
                  FieldKind.name => TextInputType.name,
                  _ => hidden || !secret ? TextInputType.text : TextInputType.visiblePassword,
                },
                textCapitalization: switch (kind) {
                  FieldKind.name => TextCapitalization.words,
                  FieldKind.address || FieldKind.text => TextCapitalization.sentences,
                  _ => TextCapitalization.none,
                },
                autofillHints: switch (kind) {
                  FieldKind.name => const [AutofillHints.name],
                  FieldKind.phone => const [AutofillHints.telephoneNumber],
                  FieldKind.email => const [AutofillHints.email],
                  FieldKind.address => const [AutofillHints.fullStreetAddress],
                  FieldKind.password => const [AutofillHints.password],
                  FieldKind.newPassword => const [AutofillHints.newPassword],
                  _ => null,
                },
                inputFormatters: [if (kind == FieldKind.phone) PhoneFormat()],
                textInputAction: last ? TextInputAction.done : TextInputAction.next,
                onSubmitted: (_) =>
                    last ? submit() : focusOf(fieldOrder[at + 1]).requestFocus(),
                onChanged: (v) => setState(() {
                  errors.remove(k);
                  onChanged?.call(v);
                }),
                style: ts(17, c: context.skin.tint(C.ink), lh: 1.25),
                cursorColor: context.skin.link,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: context.skin.card,
                  hoverColor: context.skin.card,
                  hintText: placeholder,
                  hintStyle: ts(17, c: context.skin.tint(C.mute), lh: 1.25),
                  counterText: '',
                  isDense: true,
                  contentPadding: EdgeInsets.fromLTRB(15, 15, secret ? 76 : 15, 15),
                  enabledBorder: border(error != null ? context.skin.tint(C.red) : context.skin.outline, 1.5),
                  focusedBorder: border(error != null ? context.skin.tint(C.red) : context.skin.link, 2),
                ),
              ),
            ),
            if (secret)
              Positioned(
                right: 4,
                child: Lk(
                  hidden ? 'Show' : 'Hide',
                  pad: 12,
                  label: hidden ? 'Show password' : 'Hide password',
                  onTap: () => setState(() => _shown.remove(k) || _shown.add(k)),
                ),
              ),
          ]),
        ),
        if (below != null) Padding(padding: const EdgeInsets.only(top: 6), child: below),
      ]),
    );
  }

  Widget _strength(String v, String hint) {
    if (v.isEmpty) return tx(hint, 14.5, 400, C.mute, 0, 1.35);
    if (v.length < 8) {
      return tx(plural(8 - v.length, 'more character'), 14.5, 400, C.mute, 0, 1.35);
    }
    if (easyToGuess(v, phone: passwordPhone, name: passwordName)) {
      return tx(easyMessage, 14.5, 550, C.amber, 0, 1.35);
    }
    return Row(spacing: 6, children: [
      const Ic('chk', size: 17, width: 3, color: C.green),
      Expanded(child: tx('Good password', 14.5, 600, C.green, 0, 1.35)),
    ]);
  }

  /// A password must not be the buyer's own number or name.
  String? get passwordPhone => null;
  String? get passwordName => null;
}

/// Page heading with a sentence under it.
class Intro extends StatelessWidget {
  const Intro(this.title, {super.key, this.text, this.top = 20, this.bottom = 14, this.size = 28});
  final String title;
  final Widget? text;
  final double top, bottom, size;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(20, top, 20, bottom),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          heading(title, size, ls: -.8, lh: 1.12),
          if (text != null) ...[const SizedBox(height: 6), text!],
        ]),
      );
}

const formPad = EdgeInsets.symmetric(horizontal: 20);
