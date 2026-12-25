/// Help questions and answers from the design.
library;

import 'models.dart';

const helpTopics = <HelpTopic>[
  HelpTopic('Orders and delivery', 'truck', [
    HelpItem(
      'Where is my order?',
      [
        'Open My orders and tap the order. You’ll see what stage it’s at and when it should arrive.',
        'When the driver sets off, you’ll also see their name and a button to call them.',
      ],
      link: 'See my orders',
      target: 'go:orders',
      keywords: 'track rider driver late arrive',
    ),
    HelpItem(
      'My order is late',
      [
        'We change the arrival time on the order as soon as we know, and we tell you.',
        'You can cancel a late order from its page, even if the shop has it ready. Your money goes back within 24 hours.',
      ],
      link: 'See my orders',
      target: 'go:orders',
      keywords: 'delay waiting rider driver',
    ),
    HelpItem(
      'How much is delivery?',
      [
        '₦1,200 for each shop you buy from, anywhere in Malete.',
        'Collecting it yourself is free.',
      ],
      link: '',
      target: '',
      keywords: 'fee cost price charge',
    ),
    HelpItem(
      'What if it’s too big for a bike?',
      [
        'Some things, like chairs and fridges, don’t fit on our bikes. You don’t pay us for delivery on those, and the item’s page says so before you buy.',
        'When you’ve paid, your chat with the shop opens and asks if they can deliver it. Agree there on the fee, or pick it up yourself. If they bring it, you pay them when it arrives.',
      ],
      link: '',
      target: '',
      keywords: 'large big heavy furniture sofa fridge bed chair truck car',
    ),
    HelpItem(
      'Can I collect it myself?',
      [
        'Yes. Choose Pick up at checkout, and we’ll tell you when it’s ready.',
        'You’ll get a 4-digit code. Check your item at the shop, then give them the code.',
      ],
      link: '',
      target: '',
      keywords: 'pickup pick up code shop',
    ),
    HelpItem(
      'When do I give my 4-digit code?',
      [
        'After you’ve checked your item, and never before. The code is on the order.',
        'The driver can’t finish the delivery without it, so nobody can ask for it before you’ve looked.',
      ],
      link: 'See my orders',
      target: 'go:orders',
      keywords: 'code driver delivery check',
    ),
    HelpItem(
      'How do I cancel an order?',
      [
        'Open the order and tap Cancel order. You can do this until the shop films it.',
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
        'By bank transfer, from any bank app. You don’t need a card.',
        'We make an account number just for that order, and keep the money until 2 days after you get it.',
      ],
      link: '',
      target: '',
      keywords: 'card transfer cash delivery bank safe',
    ),
    HelpItem(
      'I sent the money but nothing happened',
      [
        'Some banks take up to 10 minutes. Please don’t send it again.',
        'If it still hasn’t arrived after that, chat with us and send a photo of your receipt.',
      ],
      link: 'Chat with us',
      target: 'talk:help',
      keywords: 'transfer pending debit failed',
    ),
    HelpItem(
      'Can I pay the shop directly?',
      [
        'Please don’t. If you send money straight to someone’s account, we can’t help you get it back.',
        'Always pay on the checkout page. We hold the money, and the shop is paid 2 days after you get your order.',
      ],
      link: '',
      target: '',
      keywords: 'account number scam outside',
    ),
  ]),
  HelpTopic('Returns and refunds', 'ret', [
    HelpItem(
      'Something is wrong with my order',
      [
        'Check it before you give your 4-digit code. If it’s wrong or damaged, don’t give the code and don’t take it.',
        'If you find a problem later, you have 2 days. Open the order and tap Report a problem. We won’t pay the shop until it’s sorted out.',
      ],
      link: 'See my orders',
      target: 'go:orders',
      keywords: 'wrong broken size exchange return',
    ),
    HelpItem(
      'When do I get my money back?',
      [
        'Within 24 hours of cancelling, into the account you paid from.',
        'If you turned an item away only because you changed your mind, we keep the delivery fee.',
      ],
      link: '',
      target: '',
      keywords: 'refund return cancel',
    ),
  ]),
  HelpTopic('Shops and safety', 'shield', [
    HelpItem(
      'How do you check shops?',
      [
        'A shop with a tick beside its name is verified. We checked the owner’s ID and visited the shop.',
        'Whichever shop you buy from, we keep your money until 2 days after you get your order.',
      ],
      link: 'See shops in Malete',
      target: 'go:shops',
      keywords: 'verified tick trust fake',
    ),
    HelpItem(
      'A shop asked me to pay outside the app',
      [
        'Don’t pay. Tap the three dots at the top of the chat and report the shop.',
        'We hide account numbers in chats to keep you safe.',
      ],
      link: '',
      target: '',
      keywords: 'scam account number fraud',
    ),
  ]),
  HelpTopic('Your account', 'me', [
    HelpItem(
      'I forgot my password',
      ['Enter your phone number and we’ll text you a code. Then you can choose a new password.'],
      link: 'Reset my password',
      target: 'go:reset',
      keywords: 'login log in code',
    ),
    HelpItem(
      'How do I change my phone number?',
      [
        'Go to Account, then Edit profile, and tap Change beside your number.',
        'We’ll text a code to the new number to check it’s yours.',
      ],
      link: 'Edit profile',
      target: 'go:edit',
      keywords: 'sim number',
    ),
    HelpItem(
      'How do I delete my account?',
      ['Go to Account, then Settings, then Delete account. It’s at the bottom.'],
      link: 'Open settings',
      target: 'go:settings',
      keywords: 'remove close data',
    ),
  ]),
];
