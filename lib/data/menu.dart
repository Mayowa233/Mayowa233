import 'dart:ui' show Color;

import 'times.dart';

/// Somewhere that cooks. Real ones come from the server.
class Kitchen {
  const Kitchen({
    required this.id,
    required this.name,
    required this.kind,
    required this.glow,
    required this._rating,
    required this._count,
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
  final double _rating;
  final int _count;

  /// Nobody has eaten from a sample, so it has no reviews.
  double get rating => sample ? 0 : _rating;
  int get count => sample ? 0 : _count;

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

  /// One of ours, to show what it will look like.
  bool get sample => int.tryParse(id) == null;
  String? get cover => sample ? 'c-$id' : photo;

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

  bool get sample => int.tryParse(id) == null;

  /// Its photo, or our drawing if it has none.
  String get picture => sample ? 'f-${photo ?? id}' : photo ?? _drawing;
  String get _drawing {
    final d = '/img/dish-${section.toLowerCase()}.webp';
    return dishDrawings.containsKey(d) ? d : dishDrawings.keys.first;
  }

  bool get hasPhoto => sample || photo != null;

  /// Something has to be chosen before it can be cooked.
  bool get mustChoose => asks.any((a) => a.must);
}

const _swallow = Ask('Which swallow?', [
  ('Eba', 0),
  ('Semo', 0),
  ('Fufu', 0),
  ('Pounded yam', 300),
], must: true);
const _meat = Ask('Add some meat', [
  ('Beef', 500),
  ('Fried fish', 800),
  ('Chicken', 1000),
  ('Boiled egg', 300),
]);
const _withRice = Ask('Add to it', [
  ('Dodo', 400),
  ('Chicken', 1000),
  ('Boiled egg', 300),
  ('Coleslaw', 300),
]);
const _cup = Ask('Which size?', [('Small', 0), ('Large', 400)], must: true);

/// The circles at the top of the home page: name, and the dish that stands for it.
const foodKinds = [
  ('Popular', 'jollof'),
  ('Rice', 'friedrice'),
  ('Swallow', 'egusi'),
  ('Grills', 'suya'),
  ('Snacks', 'burger'),
  ('Breakfast', 'akara'),
  ('Drinks', 'zobo'),
];

final kitchens = <String, Kitchen>{};
final dishes = <String, Dish>{};

const sampleKitchens = <String, Kitchen>{
  'iya': Kitchen(
    id: 'iya',
    name: 'Iya Moji Kitchen',
    kind: 'Rice, soups and swallow',
    glow: Color(0xFFB5482F),
    rating: 4.8,
    count: 312,
    minutes: 25,
    area: 'Near the school gate',
    hours: 'Every day, 10 am to 9 pm',
    known: 'jollof',
  ),
  'suya': Kitchen(
    id: 'suya',
    name: 'Suya Junction',
    kind: 'Suya, fish and chicken off the fire',
    glow: Color(0xFF1F7D78),
    rating: 4.7,
    count: 186,
    minutes: 30,
    area: 'Main market road',
    hours: 'Every day, 9 am to 11 pm',
    known: 'suya',
  ),
  'crunch': Kitchen(
    id: 'crunch',
    name: 'Crunch Corner',
    kind: 'Burgers, shawarma and chicken',
    glow: Color(0xFFC4851A),
    rating: 4.6,
    count: 241,
    minutes: 20,
    area: 'Behind the market',
    hours: 'Every day, 9 am to 10 pm',
    known: 'burger',
  ),
  'akara': Kitchen(
    id: 'akara',
    name: 'Morning Akara',
    kind: 'Akara, noodles and pancakes',
    glow: Color(0xFF4A7A4B),
    rating: 4.9,
    count: 97,
    minutes: 15,
    area: 'Near the school gate',
    hours: 'Every day, 6 am to 2 pm',
    known: 'akara',
  ),
  'sip': Kitchen(
    id: 'sip',
    name: 'Sip Sip',
    kind: 'Cold drinks and parfait',
    glow: Color(0xFF8E3560),
    rating: 4.8,
    count: 128,
    minutes: 15,
    area: 'Main market road',
    hours: 'Every day, 8 am to 8 pm',
    known: 'zobo',
  ),
  'oven': Kitchen(
    id: 'oven',
    name: 'Oven Door',
    kind: 'Pizza, pies and doughnuts',
    glow: Color(0xFF9A5530),
    rating: 4.5,
    count: 73,
    minutes: 35,
    area: 'Behind the market',
    hours: 'Tuesday to Sunday, 11 am to 9 pm',
    known: 'pizza',
    opens: 'Opens tomorrow at 11 am',
  ),
};

/// In the order each kitchen shows them.
final Map<String, Dish> sampleDishes = {for (final d in _dishes) d.id: d};

const _dishes = [
  Dish(
    id: 'jollof',
    name: 'Smoky jollof rice',
    price: 2500,
    kitchen: 'iya',
    section: 'Rice',
    kinds: ['Popular', 'Rice'],
    about: 'Party jollof with beef, smoky from the bottom of the pot.',
    asks: [_withRice],
    hot: true,
    words: 'beef firewood',
  ),
  Dish(
    id: 'friedrice',
    name: 'Fried rice',
    price: 2700,
    kitchen: 'iya',
    section: 'Rice',
    kinds: ['Rice'],
    about: 'With sweetcorn, spring onion and a dark, sweet sauce.',
    asks: [_withRice],
    words: 'corn',
  ),
  Dish(
    id: 'ricestew',
    name: 'White rice and stew',
    price: 1800,
    kitchen: 'iya',
    section: 'Rice',
    kinds: ['Rice'],
    about: 'Soft white rice with thick pepper stew on top.',
    asks: [_withRice],
    hot: true,
    words: 'ata dindin',
  ),
  Dish(
    id: 'ricebeans',
    name: 'Rice and beans',
    price: 1500,
    kitchen: 'iya',
    section: 'Rice',
    kinds: ['Rice'],
    about: 'Cooked together in one pot, the way it’s done at home.',
    asks: [_withRice],
    hot: true,
    words: 'waakye brown',
  ),
  Dish(
    id: 'spaghetti',
    name: 'Spaghetti and tomato',
    price: 1600,
    kitchen: 'iya',
    section: 'Rice',
    kinds: ['Rice'],
    about: 'Tossed in fresh tomato sauce with scent leaf.',
    asks: [_withRice],
    hot: true,
    words: 'pasta',
  ),
  Dish(
    id: 'egusi',
    name: 'Egusi and swallow',
    price: 2500,
    kitchen: 'iya',
    section: 'Soup and swallow',
    kinds: ['Popular', 'Swallow'],
    about: 'Ground melon seed soup with plenty of leaf.',
    asks: [_swallow, _meat],
    hot: true,
    words: 'eba fufu semo pounded yam soup',
  ),
  Dish(
    id: 'amala',
    name: 'Amala, ewedu and gbegiri',
    price: 2200,
    kitchen: 'iya',
    section: 'Soup and swallow',
    kinds: ['Popular', 'Swallow'],
    about: 'Soft amala, both soups and a piece of stewed meat.',
    asks: [_meat],
    hot: true,
    words: 'abula swallow soup',
  ),
  Dish(
    id: 'dodo',
    name: 'Dodo',
    price: 700,
    kitchen: 'iya',
    section: 'On the side',
    kinds: ['Snacks'],
    about: 'Ripe plantain, fried until the edges go dark.',
    words: 'plantain',
    small: true,
  ),
  Dish(
    id: 'zobo2',
    photo: 'zobo',
    name: 'Cold zobo',
    price: 600,
    kitchen: 'iya',
    section: 'On the side',
    kinds: [],
    about: 'Hibiscus with ginger and clove.',
    small: true,
  ),
  Dish(
    id: 'suya',
    name: 'Beef suya',
    price: 2000,
    kitchen: 'suya',
    section: 'Off the fire',
    kinds: ['Popular', 'Grills'],
    about: 'Beef in yaji, off the charcoal, with onions and cabbage.',
    asks: [
      Ask('How many sticks?', [('4 sticks', 0), ('8 sticks', 1800)], must: true),
      Ask('Add to it', [('Extra yaji', 0), ('Bread', 300)]),
    ],
    hot: true,
    words: 'meat stick yaji',
    small: true,
  ),
  Dish(
    id: 'fish',
    name: 'Grilled fish',
    price: 4500,
    kitchen: 'suya',
    section: 'Off the fire',
    kinds: ['Grills'],
    about: 'A whole fish with peppers and herbs, enough for two.',
    asks: [
      Ask('Add to it', [('Chips', 800), ('Dodo', 400)]),
    ],
    hot: true,
    words: 'point and kill tilapia barbecue bbq',
  ),
  Dish(
    id: 'chickenrice',
    name: 'Grilled chicken and rice',
    price: 3200,
    kitchen: 'suya',
    section: 'Off the fire',
    kinds: ['Popular', 'Grills', 'Rice'],
    about: 'Half a chicken with yellow rice and vegetables.',
    asks: [
      Ask('Add to it', [('Dodo', 400), ('Coleslaw', 300)]),
    ],
    hot: true,
    words: 'bbq barbecue curry',
  ),
  Dish(
    id: 'burger',
    name: 'Beef burger',
    price: 3500,
    kitchen: 'crunch',
    section: 'Burgers and wraps',
    kinds: ['Popular', 'Snacks'],
    about: 'Beef, melted cheese and lettuce in a toasted bun.',
    asks: [
      Ask('Add to it', [('Extra beef', 1200), ('Cheese', 300), ('Chips', 800)]),
    ],
    hot: true,
    words: 'cheeseburger',
  ),
  Dish(
    id: 'bbq',
    name: 'Crispy chicken burger',
    price: 4200,
    kitchen: 'crunch',
    section: 'Burgers and wraps',
    kinds: ['Snacks'],
    about: 'Fried chicken, barbecue sauce, cheese and tomato.',
    asks: [
      Ask('Add to it', [('Cheese', 300), ('Chips', 800)]),
    ],
    hot: true,
    words: 'bbq barbecue',
  ),
  Dish(
    id: 'shawarma',
    name: 'Chicken shawarma',
    price: 3000,
    kitchen: 'crunch',
    section: 'Burgers and wraps',
    kinds: ['Popular', 'Snacks'],
    about: 'Rolled tight, toasted, and cut in half.',
    asks: [
      Ask('Add to it', [('One sausage', 300), ('Two sausages', 600), ('Extra chicken', 900)]),
    ],
    hot: true,
    words: 'sharwama shawama wrap',
  ),
  Dish(
    id: 'crispy',
    name: 'Crispy chicken',
    price: 2800,
    kitchen: 'crunch',
    section: 'Chicken and chips',
    kinds: ['Snacks'],
    about: 'Six pieces, fried twice so they stay crunchy.',
    asks: [
      Ask('Add to it', [('Chips', 800), ('Coleslaw', 300)]),
    ],
    hot: true,
    words: 'fried wings strips',
    small: true,
  ),
  Dish(
    id: 'fries',
    name: 'Chips and ketchup',
    price: 1500,
    kitchen: 'crunch',
    section: 'Chicken and chips',
    kinds: ['Snacks'],
    about: 'Cut thin and salted while they’re hot.',
    words: 'fries potato',
    small: true,
  ),
  Dish(
    id: 'akara',
    name: 'Akara',
    price: 800,
    kitchen: 'akara',
    section: 'Hot and quick',
    kinds: ['Breakfast'],
    about: 'Eight bean cakes, fried when you order.',
    asks: [
      Ask('Add to it', [('Bread', 300), ('Pap', 400)]),
    ],
    words: 'bean cake koose ogi',
    small: true,
  ),
  Dish(
    id: 'eggrice',
    name: 'Fried noodles and egg',
    price: 1700,
    kitchen: 'akara',
    section: 'Hot and quick',
    kinds: ['Popular', 'Breakfast'],
    about: 'Noodles fried with vegetables, and an egg on top.',
    asks: [
      Ask('Add to it', [('Another egg', 300), ('Sausage', 300)]),
    ],
    hot: true,
    words: 'indomie stir fry',
  ),
  Dish(
    id: 'noodles',
    name: 'Noodles, egg and greens',
    price: 1500,
    kitchen: 'akara',
    section: 'Hot and quick',
    kinds: ['Breakfast'],
    about: 'A full bowl with a fried egg and crackers.',
    asks: [
      Ask('Add to it', [('Another egg', 300), ('Sausage', 300)]),
    ],
    hot: true,
    words: 'indomie',
  ),
  Dish(
    id: 'beans',
    name: 'Stewed beans',
    price: 1000,
    kitchen: 'akara',
    section: 'Hot and quick',
    kinds: ['Breakfast'],
    about: 'Slow cooked and soft, with palm oil.',
    asks: [
      Ask('Add to it', [('Bread', 300), ('Dodo', 400)]),
    ],
    hot: true,
    words: 'ewa agoyin',
  ),
  Dish(
    id: 'pancakes',
    name: 'Banana pancakes',
    price: 1500,
    kitchen: 'akara',
    section: 'Something sweet',
    kinds: ['Breakfast'],
    about: 'A tall pile with sliced banana.',
  ),
  Dish(
    id: 'puff',
    name: 'Puff puff',
    price: 500,
    kitchen: 'akara',
    section: 'Something sweet',
    kinds: ['Snacks', 'Breakfast'],
    about: 'Warm, round and a little sweet.',
    asks: [
      Ask('How many?', [('10 pieces', 0), ('20 pieces', 450)], must: true),
    ],
    small: true,
  ),
  Dish(
    id: 'zobo',
    name: 'Zobo and ginger',
    price: 600,
    kitchen: 'sip',
    section: 'Drinks',
    kinds: ['Drinks'],
    about: 'Hibiscus, ginger and clove over ice.',
    asks: [_cup],
    words: 'hibiscus sobo',
    small: true,
  ),
  Dish(
    id: 'mango',
    name: 'Mango juice',
    price: 1200,
    kitchen: 'sip',
    section: 'Drinks',
    kinds: ['Drinks'],
    about: 'Only ripe mango, blended when you order.',
    asks: [_cup],
    words: 'smoothie',
    small: true,
  ),
  Dish(
    id: 'orange',
    name: 'Orange juice',
    price: 1000,
    kitchen: 'sip',
    section: 'Drinks',
    kinds: ['Drinks'],
    about: 'Pressed this morning. No sugar added.',
    asks: [_cup],
    gone: true,
    small: true,
  ),
  Dish(
    id: 'parfait',
    name: 'Strawberry parfait',
    price: 2000,
    kitchen: 'sip',
    section: 'With a spoon',
    kinds: ['Popular', 'Breakfast', 'Drinks'],
    about: 'Yoghurt, strawberry and crunchy oats in layers.',
    words: 'yogurt granola',
    small: true,
  ),
  Dish(
    id: 'pizza',
    name: 'Pepperoni pizza',
    price: 6500,
    kitchen: 'oven',
    section: 'From the oven',
    kinds: ['Snacks'],
    about: 'Thin crust with pepperoni and green pepper.',
    asks: [
      Ask('Which size?', [('Medium', 0), ('Large', 2500)], must: true),
    ],
    hot: true,
  ),
  Dish(
    id: 'pie',
    name: 'Meat pie',
    price: 900,
    kitchen: 'oven',
    section: 'From the oven',
    kinds: ['Snacks'],
    about: 'Beef and potato in a flaky crust.',
    words: 'meatpie',
    small: true,
  ),
  Dish(
    id: 'doughnut',
    name: 'Chocolate doughnut',
    price: 700,
    kitchen: 'oven',
    section: 'Something sweet',
    kinds: ['Snacks'],
    about: 'Dark chocolate and sprinkles.',
    words: 'donut',
    small: true,
  ),
];
