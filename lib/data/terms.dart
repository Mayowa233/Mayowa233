/// What buyers and bikers agree to, and what we keep about people. The full pages,
/// with the part for shops, are on the website. Change both together.
library;

typedef Section = ({String title, List<String> points});

/// What a seller has to know before opening, in a few words. The website has the same ones in src/words.ts.
List<(String icon, String text)> sellerTerms({required bool food}) => [
  const ('tag', 'You get your full price. We add 12%.'),
  const ('clock', 'Answer each order within 1 hour.'),
  food ? const ('pot', 'Cook it fresh, and say what’s in it.') : const ('cam', 'Record the item, and send that same one.'),
  const ('ret', 'Wrong or damaged? You pay the return.'),
  const ('bank', 'We pay you 1 day after the buyer gets it.'),
  const ('lock', 'Only take payment through the app.'),
];

const terms = <Section>[
  (
    title: 'The short version',
    points: [
      'You pay us, not the shop. We keep the money until 1 day after you have your item.',
      'Prices already include our 12% fee. Delivery is ₦1,200 for each shop you buy from, and ₦1,000 for each kitchen.',
      'You can cancel until the shop accepts your order, and not after.',
      'Check the item before you give your 4-digit code. If it’s wrong or damaged, you get everything back.',
      'Money from a cancelled order goes to your wallet. Spend it, or send it to your bank.',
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
      'Pay only into the account shown on your order. If you pay a shop or a biker yourself, we can’t return that money.',
      'Send the exact amount within 1 hour. If your money comes later, we put it in your wallet.',
      'You see the whole price, with delivery, before you pay. We don’t add any other fee.',
      'Collecting an item from the shop is free. Come for it within 7 days of the shop saying it’s ready. After that we may cancel the order and return your money.',
    ],
  ),
  (
    title: 'Getting your order',
    points: [
      'You can order while a shop is open. The shop answers within 1 hour of you paying. If a Marketplace shop closes before that, it answers when it opens again. For a Marketplace item, they can also say they’ll have it in 1 to 7 days, and you can wait or cancel. Without an answer, we cancel the order and return your money.',
      'For a Marketplace item, the shop records it before accepting, and the biker compares it with the video.',
      'Give an address we can find and a number you answer. If the biker waits 15 minutes and can’t reach you, the item goes back to the shop. You get back what you paid for it, but not the delivery fee.',
      'Look at the item, try it on or switch it on if you can. Your code says “I have it, and it’s what I ordered”, so never give it before the item is in your hands.',
      'If it isn’t right, don’t give the code. Give the item back and say why.',
    ],
  ),
  (
    title: 'Items too big for a bike',
    points: [
      'Our bikers don’t carry these, so we don’t charge for delivery and we don’t handle it.',
      'When you’ve paid, your chat with the shop opens with a message that asks if they can deliver it. Agree there on who brings it, when, and what it costs.',
      'If the shop delivers it, pay them the delivery fee when it arrives. That fee is between the two of you. We don’t hold it, and we can’t return it.',
      'If you can’t agree on delivery, either of you can end the order before you give your code, and we return what you paid us.',
    ],
  ),
  (
    title: 'Returns and refunds',
    points: [
      'You can cancel and get everything back until the shop accepts your order. That includes the days you’re waiting for them to have it.',
      'If the item is wrong or damaged at the door, you get everything back.',
      'If you change your mind at the door, you get back the price of the item, but not the delivery fee.',
      'After you give your code, you have 1 day to report something you couldn’t see at the door. If we agree, you get your money back once the item is back with the shop.',
      'Damage counts only if the listing didn’t mention it. Food and drinks that were fine when they arrived, and underwear and earrings that were worn, can’t be returned.',
      'What you get back goes to your wallet as soon as the order is cancelled or we’ve decided.',
    ],
  ),
  (
    title: 'Your wallet',
    points: [
      'Use the money in it for your next order, or ask us to send it to your bank account. We send it within 1 working day, and it’s free.',
      'You can’t put money into it yourself, and it earns no interest. The money in it stays yours.',
    ],
  ),
  (
    title: 'When people disagree',
    points: [
      'Report it from the order within 1 day, with photos, and don’t use the item any more. We hold the money, and the shop has 2 days to answer.',
      'We compare the listing, the shop’s video, the chat, the biker’s report and your photos. What’s written in your chat counts for more than what someone says was agreed on a call.',
      'We decide within 5 working days of hearing from you both, and tell you why. If you think we got it wrong, reply within 3 days with anything new, and we look at it again.',
      'Our decision settles what happens to the money we’re holding. It doesn’t stop you from going to the Federal Competition and Consumer Protection Commission or to court.',
    ],
  ),
  (
    title: 'How we check items',
    points: [
      'A program of ours compares the shop’s video with the listing and gives it a score. The score is only advice, and it can be wrong. A person makes every decision.',
    ],
  ),
  (
    title: 'Everything else',
    points: [
      'No threats, insults, fake orders, fake reviews or tricks. We may read a chat when there’s a problem with an order or when it looks like fraud.',
      'Shops and items are mixed. Sellers can use points to have an item shown more often and higher up.',
      'We can hide a review that’s rude, false or not about the order.',
      'We can pause or close an account that breaks these terms or puts people at risk. We tell you why, unless the law stops us, and orders already paid for are finished or refunded.',
      'We’re responsible for the money we hold and for doing our part with care. We’re not responsible for things we couldn’t control. For any order, the most we pay is what you paid for it, unless the law says it has to be more.',
      'Your rights under the Federal Competition and Consumer Protection Act stay as they are.',
      'If we change something that matters, we tell you at least 14 days before and ask you to agree again. The law of the Federal Republic of Nigeria applies.',
    ],
  ),
];

/// The same as biker-terms.html on the website, and the short version is in src/words.ts there.
const bikerTerms = <Section>[
  (
    title: 'The short version',
    points: [
      'You see the pay before you accept.',
      'Match it with the shop’s video first.',
      'Code only after the buyer checks it.',
      'Turned away? Take it back to the shop.',
      'Careless with it? You may have to pay.',
      'Keep numbers and addresses private.',
    ],
  ),
  (
    title: 'Joining',
    points: [
      'You need to be 18 or older.',
      'Send your own photo, ID and papers, and give us someone who knows you and has agreed to speak for you. False papers end your application or your account.',
      'You can take deliveries once we’ve approved you.',
      'Only you can use your account. Don’t send someone else in your place, and tell us before you change your vehicle or plate number.',
    ],
  ),
  (
    title: 'Working for yourself',
    points: [
      'You work for yourself and choose when to work. You’re not our employee.',
      'You don’t have to accept a delivery. Once you have, go for it straight away. If you can’t, give it up before you collect it, so another biker can go.',
      'You can have up to 3 deliveries at the same time.',
      'Keep your licence, papers and insurance up to date, and follow the road laws. Never ride after drinking, and never use your phone while you’re moving.',
    ],
  ),
  (
    title: 'Your pay',
    points: [
      'You see what a delivery pays before you accept it. That amount doesn’t change afterwards.',
      'It’s yours when the buyer has given you their code. If a buyer turns the item away or can’t be reached, you’re paid once it’s back with the shop.',
      'There’s no pay for an item you didn’t collect.',
      'Choose to be paid daily, weekly or monthly. When that day, week or month ends, you can request what you earned in it.',
      'We send your pay to the bank account in your details. Check the number, because we can’t always get a wrong transfer back.',
      'The buyer has already paid us. Don’t ask them or the shop for money.',
      'You look after your own taxes on what you earn.',
    ],
  ),
  (
    title: 'At the shop',
    points: [
      'Compare a Marketplace item with the shop’s video before you take it. If it’s different or damaged, leave it at the shop and tell us.',
      'For food, check that the pack is closed, and never open it.',
      'If an item is too big to carry safely, leave it and tell us.',
      'Once you say it matches, you’re responsible for it until the buyer gives you their code or you hand it back to the shop.',
    ],
  ),
  (
    title: 'At the buyer’s door',
    points: [
      'Let the buyer check the item first, then ask for their code. Never ask for it before they have the item.',
      'If they don’t want it, take it back to the shop.',
      'If you can’t reach them, wait 15 minutes, then tell us. We’ll tell you to take it back.',
      'Be polite, even when they aren’t. If you don’t feel safe, leave and tell us.',
    ],
  ),
  (
    title: 'If something is lost, stolen or damaged',
    points: [
      'Tell us straight away, and keep any photos or police report.',
      'If it happened because you were careless or dishonest, you may have to pay for it. We look at what everyone says before we decide, and tell you why.',
      'If you have an accident, get help first. The delivery can wait.',
    ],
  ),
  (
    title: 'Other people’s information',
    points: [
      'Use names, numbers and addresses only for that delivery. Don’t save them, share them or contact anyone afterwards.',
      'The shop and the buyer see your name, photo, number, vehicle and plate. Only the Malete team sees your ID and papers.',
    ],
  ),
  (
    title: 'Pausing and leaving',
    points: [
      'You can stop at any time. Finish or hand back what you’re carrying first.',
      'We can pause or close an account that breaks these terms or puts people at risk. We tell you why, unless the law stops us.',
      'Either way, you still get what you’re owed, less anything you owe us for an item.',
    ],
  ),
  (
    title: 'If you disagree with us',
    points: [
      'Write to us, or email info@maletemarketplace.tech. We decide within 5 working days of hearing from everyone, and tell you why. That doesn’t stop you from going to court.',
      'If we change something that matters, we email you at least 14 days before and ask you to agree again. Deliveries you’ve already accepted keep the terms they were made under.',
      'The general terms count for you too. Where the two differ on deliveries, this page counts.',
      'The law of the Federal Republic of Nigeria applies.',
    ],
  ),
];

const privacy = <Section>[
  (
    title: 'What we keep',
    points: [
      'Your name, phone number, email and addresses.',
      'Your orders, payments, wallet and messages with shops, and the bank account you ask us to send money to.',
    ],
  ),
  (
    title: 'Who sees it',
    points: [
      'The shop sees your name and what you bought. If they’re the one bringing it, they also get your number and address.',
      'The biker gets your name, number and address when they accept your delivery.',
      'The Malete team sees your orders, and may read a chat when there’s a problem or when it looks like fraud.',
      'We check item photos and videos ourselves. They don’t go to another company.',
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
