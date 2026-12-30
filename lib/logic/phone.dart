import 'dart:async';

import 'package:flutter/services.dart';

/// Who the phone should listen for when it's in a pocket.
enum Duty { none, buyer, seller, biker }

/// What the phone lets us do about alerts.
typedef AlertState = ({bool allowed, bool battery, String maker});

/// What only the phone itself can do: ring, call, open a map, and show our website inside the app.
/// Phone.kt is the other end. Where nobody answers, as in tests, nothing happens.
abstract final class Phone {
  static const channel = MethodChannel('malete/phone');

  static Future<T?> _ask<T>(String what, [Object? with_]) async {
    try {
      return await channel.invokeMethod<T>(what, with_);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// [onBell] hears that something happened. [onOpen] gets the page of an alert that was tapped.
  static void listen({required void Function() onBell, required void Function(String url) onOpen}) {
    channel.setMethodCallHandler((c) async {
      switch (c.method) {
        case 'bell':
          onBell();
        case 'open':
          onOpen('${c.arguments}');
      }
      return null;
    });
  }

  /// The page to start on, when the app was opened from an alert or a link.
  static Future<String?> first() => _ask<String>('first');

  /// Starts or stops listening for alerts. It goes on when the app is closed.
  static Future<void> duty(Duty d) => _ask('duty', d.name);

  /// The app is on screen, so it hears about everything at once.
  static Future<void> awake(bool on) => _ask('awake', on);

  /// Stops the ringing.
  static Future<void> hush() => _ask('hush');

  /// Plays an alert the way it will sound.
  static Future<void> tryOut(String kind) => _ask('try', kind);

  static Future<AlertState> alerts() async {
    final m = await _ask<Map<Object?, Object?>>('alerts');
    return (
      allowed: m?['allowed'] != false,
      battery: m?['battery'] != false,
      maker: '${m?['maker'] ?? ''}',
    );
  }

  /// Asks to be allowed to show alerts. True if they are now.
  static Future<bool> askAlerts() async => await _ask<bool>('askAlerts') ?? true;

  /// Asks the phone not to stop the app to save battery.
  static Future<void> askBattery() => _ask('askBattery');

  /// The phone maker's own list of apps that may start by themselves.
  static Future<bool> openAutostart() async => await _ask<bool>('autostart') ?? false;

  /// This app's page in the phone's settings.
  static Future<void> openSettings() => _ask('settings');

  static Future<void> call(String number) => _ask('call', number);
  /// False if there's no app for writing emails.
  static Future<bool> mail(String address, String subject) async => await _ask<bool>('mail', {'to': address, 'subject': subject}) ?? true;

  /// Opens a page in the browser.
  static Future<bool> web(String url) async => await _ask<bool>('web', url) ?? false;

  /// Which build of the app this is, and on what phone.
  static Future<({int build, String version, String phone})> about() async {
    final m = await _ask<Map<Object?, Object?>>('about');
    return (build: m?['build'] as int? ?? 0, version: '${m?['version'] ?? '1.0'}', phone: '${m?['phone'] ?? ''}');
  }
  static Future<void> map(String place) => _ask('map', place);

  /// Opens a page of our website, already logged in. Gives back who is logged in when it closes.
  static Future<({String? pass, String? go})> site(String path, {String? pass, String? title}) async {
    final m = await _ask<Map<Object?, Object?>>('site', {'path': path, 'pass': pass, 'title': title});
    return (pass: m?['pass'] as String?, go: m?['go'] as String?);
  }

  /// Puts a picture with the phone's photos, or lets them [share] it in another app with some [words]. False if it couldn't.
  static Future<bool> picture(Uint8List png, {required String name, required bool share, String words = ''}) async =>
      await _ask<bool>('picture', {'png': png, 'name': name, 'share': share, 'words': words}) ?? false;

  /// Still pictures from a recording, for the check.
  static Future<List<String>> frames(String path, int count) async =>
      (await _ask<List<Object?>>('frames', {'path': path, 'count': count}) ?? const []).cast<String>();
}
