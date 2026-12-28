/// The shops and what they sell. They come from the server. See stock.dart.
library;

import 'models.dart';
import 'shelf.dart';

final shops = Shelf<Shop>();
final products = Shelf<Product>();

const categories = <Category>[
  Category('Shoes', 'white', 74, 'Sneakers, slip-ons, lace-ups', [
    'Slip-ons',
    'Lace-ups',
    'Running',
  ]),
  Category('Clothes', 'redtee', 60, 'Tees, polos, hoodies', [
    'Tees',
    'Polos',
    'Hoodies',
  ]),
  Category('Bags', 'pink-purse', 62, 'Backpacks, handbags, purses', [
    'Backpacks',
    'Handbags',
    'Purses',
  ]),
  Category('Gadgets', 'green-earbuds', 62, 'Audio, phone cases, gaming', [
    'Audio',
    'Phone cases',
    'Gaming',
  ]),
  Category('Drinks', 'carrot', 26, 'Fresh juice', []),
  Category('Home', 'cushion', 58, 'Pillows, mugs, room items', ['Pillows', 'Kitchen', 'Furniture']),
  Category('Accessories', 'sunglasses', 62, 'Glasses, hats, watches', [
    'Glasses',
    'Hats',
    'Watches',
  ]),
];

/// What an item in each part of a category is called.
final subWords = {
  for (final (name, words) in const [
    ('Slip-ons', 'slip.?ons?|slippers?|slides?|sandals?|crocs|loafers?|palms?'),
    ('Lace-ups', 'lace|sneakers?|canvas|boots?|oxfords?|jordans?|air force'),
    ('Running', 'runn(ing|ers?)|trainers?|sports?|gym'),
    ('Tees', 't.?shirts?|tees?|round necks?|tops?|jerseys?'),
    ('Polos', 'polos?'),
    ('Hoodies', 'hood(ie|y)s?|sweaters?|sweat.?shirts?|jackets?|cardigans?'),
    ('Backpacks', 'back.?packs?|school.?bags?|laptop.?bags?|rucksacks?'),
    ('Handbags', 'hand.?bags?|totes?|shoulder.?bags?'),
    ('Purses', 'purses?|wallets?|clutch(es)?|card holders?'),
    ('Audio', 'ear.?(buds?|pods?|phones?|pieces?)|air.?pods?|head.?(phones?|sets?)|speakers?|bluetooth|mics?|microphones?'),
    ('Phone cases', 'cases?|pouch(es)?|covers?|screen guards?|protectors?'),
    ('Gaming', 'gam(es?|ing)|controllers?|pads?|consoles?|ps ?[345]|xbox'),
    ('Pillows', 'pillows?|cushions?|bed.?sheets?|duvets?|mattress(es)?|blankets?'),
    ('Kitchen', 'kitchen|mugs?|cups?|plates?|pots?|pans?|spoons?|bottles?|flasks?|blenders?|kettles?|cookers?|stoves?'),
    ('Furniture', 'furniture|chairs?|tables?|beds?|wardrobes?|shel(f|ves)|racks?|stools?|desks?|sofas?'),
    ('Glasses', '(sun.?)?glasses|shades|specs'),
    ('Hats', 'hats?|caps?|beanies?'),
    ('Watches', 'watch(es)?'),
  ])
    name: RegExp('\\b($words)\\b'),
};
