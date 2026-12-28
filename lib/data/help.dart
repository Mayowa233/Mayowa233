/// Help questions and answers for buyers.
library;

import 'models.dart';

const helpTopics = <HelpTopic>[
  HelpTopic('Orders and delivery', 'truck', [
    HelpItem(
      'Where is my order?',
      [
        'Open My orders and tap the order to see where it is.',
        'Once a biker has it, you’ll see their name and a button to call them.',
      ],
      link: 'See my orders',
      target: 'go:orders',
      keywords: 'track rider driver biker late arrive delay',
    ),
    HelpItem(
      'How much is delivery?',
      [
        '₦1,200 for each shop or kitchen you buy from. Several things from the same one come together, for one ₦1,200.',
        'Collecting it yourself is free.',
      ],
      link: '',
      target: '',
      keywords: 'fee cost price charge',
    ),
    HelpItem(
      'The shop is closed',
      [
        'Add what you want to your cart. You can order it when the shop opens.',
        'Tap Remind me in your cart, and we’ll tell you when they’re open. Things from other shops can be ordered now.',
      ],
      link: '',
      target: '',
      keywords: 'open opening hours time working days night sunday remind later',
    ),
    HelpItem(
      'What if it’s too big for a bike?',
      [
        'For things like chairs and fridges, you agree on delivery with the shop in your chat.',
        'If they bring it, you pay them for that when it arrives. You can also pick it up yourself.',
      ],
      link: '',
      target: '',
      keywords: 'large big heavy furniture sofa fridge bed chair truck car',
    ),
    HelpItem(
      'Can I collect it myself?',
      [
        'Yes, if the shop allows it. Choose Pick up at checkout, and we’ll tell you when it’s ready.',
        'Check your item at the shop, then give them your 4-digit code.',
      ],
      link: '',
      target: '',
      keywords: 'pickup pick up code shop',
    ),
    HelpItem(
      'When do I give my 4-digit code?',
      ['After you’ve checked your item, and never before. You’ll find the code on the order.'],
      link: 'See my orders',
      target: 'go:orders',
      keywords: 'code biker driver delivery check',
    ),
    HelpItem(
      'The shop will have it in a few days',
      [
        'You can wait for it or cancel. If you cancel, your money goes to your wallet.',
        'You can still change your mind until the shop accepts the order.',
      ],
      link: 'See my orders',
      target: 'go:orders',
      keywords: 'wait available days preorder restock',
    ),
    HelpItem(
      'How do I cancel an order?',
      [
        'Open the order and tap Cancel order. You can do this until the shop accepts it.',
        'After that, check it when it arrives. If it’s wrong or damaged, don’t give your code and don’t take it.',
      ],
      link: 'See my orders',
      target: 'go:orders',
      keywords: 'stop change mind refund',
    ),
  ]),
  HelpTopic('Paying', 'cardi', [
    HelpItem(
      'How can I pay?',
      [
        'By bank transfer from any bank app, or with the money in your wallet.',
        'The shop is paid 2 days after you get your order.',
      ],
      link: '',
      target: '',
      keywords: 'card transfer cash delivery bank safe wallet',
    ),
    HelpItem(
      'I sent the money but nothing happened',
      [
        'Some banks take up to 10 minutes. Please don’t send it again.',
        'If it still hasn’t arrived after that, send us the name on the account you paid from.',
      ],
      link: 'Message us',
      target: 'talk:help',
      keywords: 'transfer pending debit failed',
    ),
    HelpItem(
      'Can I pay the shop directly?',
      ['Please don’t. If you send money to a shop yourself, we can’t get it back for you.'],
      link: '',
      target: '',
      keywords: 'account number scam outside',
    ),
    HelpItem(
      'What can I do with my wallet?',
      [
        'Pay for anything in the Marketplace or in Food, or send the money to your bank.',
        'Money you send to your bank arrives within 1 working day.',
      ],
      link: 'See my wallet',
      target: 'go:wallet',
      keywords: 'withdraw cash out balance bank money food',
    ),
  ]),
  HelpTopic('Returns and refunds', 'ret', [
    HelpItem(
      'Something is wrong with my order',
      [
        'Check it before you give your 4-digit code. If it’s wrong or damaged, don’t give the code and don’t take it.',
        'If you find a problem later, you have 2 days. Open the order and tap Report a problem.',
      ],
      link: 'See my orders',
      target: 'go:orders',
      keywords: 'wrong broken size exchange return',
    ),
    HelpItem(
      'When do I get my money back?',
      [
        'As soon as an order is cancelled, the money is in your wallet.',
        'If you turned an item away only because you changed your mind, we keep the delivery fee.',
      ],
      link: 'See my wallet',
      target: 'go:wallet',
      keywords: 'refund return cancel',
    ),
  ]),
  HelpTopic('Shops and safety', 'shield', [
    HelpItem(
      'How do you check shops?',
      ['A shop with a tick beside its name is verified. We checked the owner’s ID and visited the shop.'],
      link: 'See shops in Malete',
      target: 'go:shops',
      keywords: 'verified tick trust fake',
    ),
    HelpItem(
      'A shop asked me to pay them',
      ['Don’t pay. Tap the three dots at the top of the chat and report the shop.'],
      link: '',
      target: '',
      keywords: 'scam account number fraud outside',
    ),
  ]),
  HelpTopic('Your account', 'me', [
    HelpItem(
      'I forgot my password',
      ['Enter your email and we’ll send you a code. Then you can choose a new password.'],
      link: 'Get a code',
      target: 'go:forgot',
      keywords: 'login log in code reset',
    ),
    HelpItem(
      'How do I change my phone number?',
      ['Go to Account, then Edit profile.'],
      link: 'Edit profile',
      target: 'go:edit',
      keywords: 'sim number',
    ),
    HelpItem(
      'How do I delete my account?',
      ['Go to Account, then Settings, then Delete account.'],
      link: 'Open settings',
      target: 'go:settings',
      keywords: 'remove close data',
    ),
  ]),
];
