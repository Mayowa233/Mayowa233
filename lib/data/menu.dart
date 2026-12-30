import 'dart:ui' show Color;

import 'shelf.dart';
import 'times.dart';

/// Somewhere that cooks. Real ones come from the server.
class Kitchen {
  const Kitchen({
    required this.id,
    required this.name,
    required this.kind,
    required this.glow,
    required this.rating,
    required this.count,
    required this.minutes,
    required this.area,
    required this.hours,
    required this.known,
    this._opens,
    this.shut = false,
    this.opensAt,
    this.photo,
    this.until = '',
    this.pickup = true,
    this.verified = false,
    this.about = '',
  });

  final String id, name, kind, area, hours, about;

  /// Its own picture, if it has one.
  final String? photo;

  /// When it closes: 9 pm.
  final String until;

  /// [pickup]: buyers can come for their food. [verified]: we've been there.
  final bool pickup, verified;

  /// The light behind its dishes.
  final Color glow;
  final double rating;
  final int count;

  /// The least a delivery takes, or 0 if we don't know.
  final int minutes;

  /// The dish it's known for.
  final String known;

  final String? _opens;

  /// Closed, and when it opens if the seller has said.
  final bool shut;
  final DateTime? opensAt;

  bool get open => !shut && _opens == null;

  /// Set while it's closed: when it opens again.
  String? get opens => open ? null : _opens ?? opensText(opensAt);

  /// How long until it arrives, until when it's open, or when it opens again.
  String get time => opens ?? (minutes > 0 ? '$minutes–${minutes + 10} min' : 'Open until $until');
}

/// Something to decide about a dish.
class Ask {
  const Ask(this.title, this.options, {this.must = false});
  final String title;

  /// Each one's name, and what it adds to the price.
  final List<(String, int)> options;

  /// Exactly one has to be chosen. Otherwise any number can be, or none.
  final bool must;
}

/// What stands for a dish without a photo: a drawing for each part of a menu. The server sends
/// their addresses, and the app has its own copies.
const dishDrawings = {
  '/img/dish-rice.webp': 'dish-rice',
  '/img/dish-swallow.webp': 'dish-swallow',
  '/img/dish-grills.webp': 'dish-grills',
  '/img/dish-snacks.webp': 'dish-snacks',
  '/img/dish-breakfast.webp': 'dish-breakfast',
  '/img/dish-drinks.webp': 'dish-drinks',
};

class Dish {
  const Dish({
    required this.id,
    required this.name,
    required this.price,
    required this.kitchen,
    required this.section,
    required this.kinds,
    required this.about,
    this.photo,
    this.asks = const [],
    this.hot = false,
    this.gone = false,
    this.small = false,
    this.words = '',
    this.left,
    this.label = '',
    this.rating = 0,
    this.count = 0,
    this.boost = 0,
  });

  final String id, name, kitchen, section, about, words;
  final String? photo;
  final int price;

  /// Which of [foodKinds] it's found under.
  final List<String> kinds;
  final List<Ask> asks;

  /// [hot] dishes can have more or less pepper. [gone] ones are finished for today.
  final bool hot, gone;

  /// The points a day the kitchen puts into having it seen more.
  final int boost;

  /// A side, a snack or a drink, so it can be suggested next to a meal.
  final bool small;

  /// How many can still be ordered.
  final int? left;

  /// The size it comes in, when there's only one and it has a name.
  final String label;
  final double rating;
  final int count;

  /// Its photo, or our drawing if it has none.
  String get picture => photo ?? _drawing;
  String get _drawing {
    final d = '/img/dish-${section.toLowerCase()}.webp';
    return dishDrawings.containsKey(d) ? d : dishDrawings.keys.first;
  }

  bool get hasPhoto => photo != null;
  bool get drink => kinds.contains('Drinks');

  /// Something has to be chosen before it can be cooked.
  bool get mustChoose => asks.any((a) => a.must);
}

/// The circles at the top of the home page: name, and its picture.
const foodKinds = [
  ('Popular', 'f-jollof'),
  ('Rice', 'f-friedrice'),
  ('Swallow', 'f-egusi'),
  ('Grills', 'f-suya'),
  ('Snacks', 'f-burger'),
  ('Breakfast', 'f-akara'),
  ('Drinks', 'f-zobo'),
];

final kitchens = Shelf<Kitchen>();
final dishes = Shelf<Dish>();
