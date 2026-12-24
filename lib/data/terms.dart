/// What buyers agree to, and what we keep about them. The full pages, with the
/// parts for shops and drivers, are on the website. Change both together.
library;

typedef Section = ({String title, List<String> points});

const website = 'maletemarketplace.tech';

const terms = <Section>[
  (
    title: 'The short version',
    points: [
      'You pay us, not the shop. We keep the money until 2 days after you have your item.',
      'Prices already include our 12% fee. Delivery by bike is ₦1,200 for each shop you buy from.',
      'Check the item before you give your 4-digit code. If it’s wrong or damaged, you get everything back.',
    ],
  ),
  (
    title: 'Who you’re buying from',
    points: [
      'When you buy something, your agreement to buy it is with the shop. We’re the go-between: we hold the money and settle problems the way this page says.',
      'You need to be 18 or older to have an account, or have a parent or guardian who agrees to these terms for you.',
      'Use your real name and number, and keep your password and codes to yourself.',
    ],
  ),
  (
    title: 'Paying and prices',
    points: [
      'Pay only in the app, into the account it shows you. If you pay a shop or a driver yourself, we can’t return that money.',
      'You see the whole price, with delivery, before you pay. We don’t add any other fee.',
      'Collecting an item from the shop is free. Come for it within 7 days of the shop saying it’s ready. After that we may cancel the order and return your money.',
    ],
  ),
  (
    title: 'Getting your order',
    points: [
      'The shop films your item within 24 hours of you paying, and the driver compares the item with the video. If the shop doesn’t film it in time, we cancel the order and return your money.',
      'Give an address we can find and a number you answer. If the driver waits 15 minutes and can’t reach you, the item goes back to the shop. You get back what you paid for it, but not the ₦1,200 for delivery.',
      'Look at the item, try it on or switch it on if you can. Your code says “I have it, and it’s what I ordered”, so never give it before the item is in your hands.',
      'If it isn’t right, don’t give the code. Give the item back and say why.',
    ],
  ),
  (
    title: 'Items too big for a bike',
    points: [
      'Our drivers don’t carry these, so we don’t charge for delivery and we don’t handle it.',
      'When you’ve paid, your chat with the shop opens with a message that asks if they can deliver it. Agree there on who brings it, when, and what it costs.',
      'If the shop delivers it, pay them the delivery fee when it arrives. That fee is between the two of you. We don’t hold it, and we can’t return it.',
      'If you can’t agree on delivery, either of you can end the order before you give your code, and we return what you paid us.',
    ],
  ),
  (
    title: 'Returns and refunds',
    points: [
      'You can cancel and get everything back until the shop has filmed your order.',
      'If the item is wrong or damaged at the door, you get everything back.',
      'If you change your mind at the door, you get back the price of the item, but not the ₦1,200 for delivery.',
      'After you give your code, you have 2 days to report something you couldn’t see at the door. If we agree, you get your money back once the item is back with the shop.',
      'Damage counts only if the listing didn’t mention it. Food and drinks that were fine when they arrived, and underwear and earrings that were worn, can’t be returned.',
      'We send refunds within 24 hours of cancelling or deciding, to the account you paid from. Your bank can take longer.',
    ],
  ),
  (
    title: 'When people disagree',
    points: [
      'Report it from the order within 2 days, with photos, and don’t use the item any more. We hold the money, and the shop has 2 days to answer.',
      'We compare the listing, the shop’s video, the chat, the driver’s report and your photos. What’s written in the app counts for more than what someone says was agreed on a call.',
      'We decide within 5 working days of hearing from you both, and tell you why. If you think we got it wrong, reply within 3 days with anything new, and we look at it again.',
      'Our decision settles what happens to the money we’re holding. It doesn’t stop you from going to the Federal Competition and Consumer Protection Commission or to court.',
    ],
  ),
  (
    title: 'Our AI',
    points: [
      'An AI looks at new items and at the videos shops film, and points out things that look wrong. It only gives advice, and it can be wrong. A person makes every decision.',
    ],
  ),
  (
    title: 'Everything else',
    points: [
      'No threats, insults, fake orders, fake reviews or tricks. We may read a chat when there’s a problem with an order or when it looks like fraud.',
      'We can pause or close an account that breaks these terms or puts people at risk. We tell you why, unless the law stops us, and orders already paid for are finished or refunded.',
      'We’re responsible for the money we hold and for doing our part with care. We’re not responsible for things we couldn’t control. For any order, the most we pay is what you paid for it, unless the law says it has to be more.',
      'Your rights under the Federal Competition and Consumer Protection Act stay as they are.',
      'If we change something that matters, we tell you at least 14 days before and ask you to agree again. The law of the Federal Republic of Nigeria applies.',
    ],
  ),
];

const privacy = <Section>[
  (
    title: 'What we keep',
    points: [
      'Your name, phone number, email and addresses.',
      'Your orders, payments and messages with shops, and the bank account we send a refund to.',
    ],
  ),
  (
    title: 'Who sees it',
    points: [
      'The shop sees your name and what you bought. If the item is too big for a bike, they also get your number and address, so they can deliver it.',
      'The driver gets your name, number and address when they accept your delivery.',
      'The Malete team sees your orders, and may read a chat when there’s a problem or when it looks like fraud.',
      'Our AI, made by Anthropic in the United States, sees item photos and descriptions and a few pictures from the shop’s video. It doesn’t get your name, number, address or chats.',
      'We don’t sell your information to anyone.',
    ],
  ),
  (
    title: 'How long we keep it',
    points: [
      'Your account stays until you delete it.',
      'Records of orders and payments stay for 6 years, in case of a tax question or a court case.',
    ],
  ),
  (
    title: 'Your choices',
    points: [
      'You can see, correct or delete what we have. Email info@maletemarketplace.tech, and we answer within 30 days.',
      'If you think we’ve handled your information badly, tell us first. You can also complain to the Nigeria Data Protection Commission.',
    ],
  ),
];
