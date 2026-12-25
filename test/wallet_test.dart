import 'robot.dart';

void main() {
  buyer('what went in and out, and sending it to a bank', member: true, (r) async {
    r.server
      ..give(16200, 'Money back for MM-20031')
      ..give(-4000, 'Paid for MM-20077');
    await r.news();
    await r.tab('Account');
    r.has(['₦12,200']);
    await r.tap('Wallet');
    r.has(['You have', '₦12,200', 'Money back for MM-20031', '+₦16,200', '−₦4,000']);

    await r.tap('Send to my bank');
    await r.fill('sum', '50000');
    await r.fill('number', '01234');
    await r.tap('Send');
    r.has(['You have ₦12,200', 'Which bank is it?', 'Enter the 10 digits of your account number']);
    await r.fill('sum', '5000');
    await r.fill('bank', 'GTBank');
    await r.fill('number', '0123456789');
    await r.tap('Send');
    expect(r.page, 'wallet');
    expect(r.toast, '₦5,000 is on its way to your bank');
    r.has(['₦7,200', '₦5,000 is on its way', 'To GTBank, 0123456789']);
    expect(r.server.wallet, 7200);
  });

  buyer('sent, or sent back', member: true, (r) async {
    r.server
      ..give(9000, 'Money back for MM-20031')
      ..cashouts.addAll([
        {'id': 1, 'sum': 3000, 'status': 'sent', 'note': '', 'at': now, 'done': now, 'bank': {'bank': 'Opay', 'number': '8030000000', 'name': 'AISHA'}},
        {'id': 2, 'sum': 2000, 'status': 'back', 'note': 'The account number is wrong.', 'at': now, 'done': now, 'bank': {'bank': 'Opay', 'number': '8030000001', 'name': 'AISHA'}},
      ]);
    await r.news();
    await r.go('wallet');
    r.has(['₦2,000 came back', 'The account number is wrong.']);
  });

  buyer('an empty wallet can’t be sent', member: true, (r) async {
    await r.go('wallet');
    r.has(['₦0', 'Nothing yet']);
    expect(r.enabled('Send to my bank'), isFalse);
  });

  buyer('the same wallet on both sides', side: Side.food, member: true, (r) async {
    r.server.give(9000, 'Money back for MM-20031');
    await r.news();
    await r.tab('Account');
    await r.tap('Wallet');
    r.has(['₦9,000']);
    await r.back();
    await r.tap('Switch to Marketplace');
    await r.tab('Account');
    r.has(['₦9,000']);
  });
}
