import { site, team, pic, tall, title, btn, media, face, people, phead, icon, map, waLink } from './site.mjs';

const steps = [
  ['Tell us what you need', 'Send the amount, what it is for and a number we can reach you on.'],
  ['We go through it with you', 'We call to understand your income or business and what you can comfortably repay.'],
  ['You read the offer', 'Amount, cost, dates and total to repay, in writing. Ask about anything before you sign.'],
  ['You get the funds and repay', 'You repay on the dates you agreed. If something changes, call us before the date.'],
];

// Amounts and terms: confirm with the client whenever they change.
export const products = [
  { id: 'business', min: 200000, max: 10000000, start: 1500000, m: [3, 12, 6], every: 'month', earn: ['monthly'], name: 'Business loan', amount: '₦200,000 to ₦10 million', time: '3 to 12 months', pay: 'Monthly', img: 'shopkeeper', alt: 'A shopkeeper in a fully stocked Nigerian grocery store', tall: true, pos: '50% 40%',
    short: 'Buy stock in bulk, take on a bigger order or open a second shop.', text: 'Working capital for shops, distributors, service providers and small manufacturers that want to buy in bulk, take a larger contract or open another outlet.', who: 'Businesses running for six months or more' },
  { id: 'trader', min: 50000, max: 1500000, start: 300000, m: [3, 6, 4], every: 'week', earn: ['daily', 'weekly'], name: 'Market trader loan', amount: '₦50,000 to ₦1.5 million', time: '3 to 6 months', pay: 'Daily or weekly', img: 'vendor', alt: 'A smiling trader selling fresh produce', tall: true, pos: '50% 30%',
    short: 'Restock before the busy season and repay in small amounts as you sell.', text: 'Quick money to restock, repaid in small daily or weekly amounts that follow your sales.', who: 'Traders with a fixed shop or stall' },
  { id: 'salary', min: 50000, max: 3000000, start: 250000, m: [1, 12, 5], every: 'month', earn: ['monthly'], name: 'Salary advance', amount: '₦50,000 to ₦3 million', time: '1 to 12 months', pay: 'Monthly, on payday', img: 'woman-laptop', alt: 'A woman smiling at her desk', tall: true, pos: '60% 30%',
    short: 'Rent, school fees or a hospital bill that cannot wait for payday.', text: 'For rent, school fees, medical bills and family needs that come before the end of the month. Repayments are timed to your salary date.', who: 'Confirmed staff paid into a Nigerian bank account' },
  { id: 'equipment', min: 300000, max: 10000000, start: 2000000, m: [6, 18, 12], every: 'month', earn: ['monthly'], name: 'Equipment finance', amount: '₦300,000 to ₦10 million', time: '6 to 18 months', pay: 'Monthly', img: 'sewing', alt: 'A tailor working at an industrial sewing machine', tall: true, pos: '50% 50%',
    short: 'Get the machine now and pay for it from what it earns.', text: 'Sewing machines, freezers, grinders, generators, POS terminals, delivery tricycles. Put the machine to work and pay for it from what it brings in.', who: 'Artisans, food processors, logistics and other small firms' },
  { id: 'farm', min: 100000, max: 5000000, start: 800000, m: [6, 12, 8], every: 'month', earn: ['season', 'monthly'], name: 'Farm and agro loan', amount: '₦100,000 to ₦5 million', time: '6 to 12 months', pay: 'By season, or monthly', img: 'farmer', alt: 'A farmer smiling at the edge of his field', tall: true, pos: '50% 30%',
    short: 'Seed, feed, labour and storage, repaid around the harvest.', text: 'Seed, fertiliser, feed, labour, storage and small-scale processing, with repayment set around planting and harvest.', who: 'Crop, poultry and fish farmers, aggregators and processors' },
  { id: 'group', min: 30000, max: 500000, start: 100000, m: [4, 6, 5], every: 'week', earn: ['weekly'], name: 'Group loan', amount: '₦30,000 to ₦500,000 each', time: '4 to 6 months', pay: 'Weekly', img: 'women-group', alt: 'Six women standing together', pos: '42% 40%',
    short: 'No collateral. Members of the group stand for one another.', text: 'Members of a cooperative, market association or women’s group each get a loan, and stand for one another in place of collateral.', who: 'Groups of 5 to 30 people who each run a business' },
];

const json = (o) => JSON.stringify(o).replace(/"/g, '&quot;');
const rows = (l) => `<ul class="rows">${l.map((x) => `<li class="rv">${x}</li>`).join('')}</ul>`;
const seg = (name, items, label) => `<div class="seg" role="radiogroup" aria-label="${label}"><i aria-hidden="true"></i>${items.map(([v, t], i) => `<label><input type="radio" name="${name}" value="${v}"${i ? '' : ' checked'}><span>${t}</span></label>`).join('')}</div>`;

const loanCard = () => `<div class="lc" data-lc="${json(products.map(({ id, name, min, max, start, m, every }) => ({ id, name, min, max, start, m, every })))}">
<div class="lc-pic">${products.map((u, i) => pic(u.img, '', { cls: i ? '' : 'on', lazy: !!i, sizes: '420px', ...(u.tall ? tall : {}), pos: u.pos })).join('')}
<div class="lc-tabs" aria-label="Choose a loan" role="group">${products.map((u, i) => `<button type="button" aria-pressed="${!i}" aria-label="${u.name}"><i></i></button>`).join('')}</div><p class="lc-name">${products[0].name}</p></div>
<div class="lc-b"><label><span>You borrow</span><output data-k="amt">₦1,500,000</output><input type="range" min="0" max="100" value="13" aria-label="Loan amount"></label>
<div class="lc-r"><div><span>You repay about</span><strong><b data-k="pay">₦295,526</b> <small data-k="every">a month</small></strong></div><a class="round" href="/apply/?for=business" aria-label="Apply for this loan">${icon.go}</a></div>
<p class="fine"><span data-k="m">6 months</span>, example at 5% a month. Your offer shows your real rate.</p></div></div>`;

const earn = [['daily', 'Daily'], ['weekly', 'Weekly'], ['monthly', 'Monthly'], ['season', 'By season']];
const rhythm = () => `<div class="rh" data-rh><div class="rh-l">${seg('earn', earn, 'How often you earn')}
<div class="rh-say" aria-live="polite">${[['daily', 'You sell every day, so you repay a little every trading day.'], ['weekly', 'You count your money at the end of the week, so you repay once a week.'], ['monthly', 'Your salary or your customers pay monthly, so you repay monthly.'], ['season', 'Your money comes at harvest, so most of the repayment waits for it.']].map(([k, t], i) => `<div data-for="${k}"${i ? ' hidden' : ''}><p>${t}</p><div class="chips">${products.filter((u) => u.earn.includes(k)).map((u) => `<a href="/loans/#${u.id}">${u.name}${icon.go}</a>`).join('')}</div></div>`).join('')}</div></div>
<div class="cal" aria-hidden="true">${Array.from({ length: 7 * 24 }, () => '<i></i>').join('')}</div></div>`;

const loanTile = (u, c) => `<a class="tile ${c} rv" href="/loans/#${u.id}">${pic(u.img, u.alt, { sizes: '(min-width:900px) 50vw, 100vw', ...(u.tall ? tall : {}), pos: u.pos })}<span class="round">${icon.go}</span><div><h3>${u.name}</h3><p>${u.amount}</p></div></a>`;

const screens = [
  `<div class="sc chat"><p class="me">Hello Regom Finance, I would like to apply for a market trader loan.</p><p class="me">₦300,000 to restock before December. I can repay weekly for 4 months.</p><p class="you">Thank you, Ada. When is a good time to call you today?</p><p class="me">After 2pm please.</p></div>`,
  `<div class="sc list"><h4>Your documents</h4>${['Valid ID', 'Utility bill', 'Bank statement', 'Proof of business'].map((t, i) => `<p style="--i:${i}"><i>${icon.tick}</i>${t}</p>`).join('')}<p class="all">All four received</p></div>`,
  `<div class="sc off"><h4>Your offer</h4><strong>₦300,000</strong><dl><div><dt>Interest</dt><dd>₦38,414</dd></div><div><dt>Other fees</dt><dd>₦0</dd></div><div><dt>Time</dt><dd>4 months</dd></div><div><dt>Total to repay</dt><dd>₦338,414</dd></div></dl><span class="sign">Sign your offer</span></div>`,
  `<div class="sc paid"><i class="ok">${icon.tick}</i><h4>Paid to your bank</h4><strong>₦300,000</strong><div class="prog"><span>Week 5 of 17</span><b><i></i></b></div></div>`,
];
const journey = (h) => `<section class="jr"><div class="wrap jr-in"><div class="jr-l">${title(h)}<ol>${steps.map(([t, p], i) => `<li${i ? '' : ' class="on"'}><h3>${t}</h3><p>${p}</p><div class="inl" aria-hidden="true">${screens[i]}</div></li>`).join('')}</ol><p class="fine">The screens show a made-up example.</p></div>
<div class="jr-r" aria-hidden="true"><div class="ph1"><div class="ph1-in">${screens.map((x, i) => `<div class="pg${i ? '' : ' on'}">${x}</div>`).join('')}</div></div></div></div></section>`;

export const calc = () => `<form class="calc" data-calc onsubmit="return false"><div class="calc-in">
<label class="rng"><span>You borrow</span><output data-o="amount">₦500,000</output><input type="range" name="amount" min="50000" max="10000000" step="50000" value="500000"></label>
<label class="rng"><span>You repay over</span><output data-o="months">6 months</output><input type="range" name="months" min="1" max="18" step="1" value="6"></label>
<label class="rng"><span>Interest each month</span><output data-o="rate">5%</output><input type="range" name="rate" min="0" max="15" step="0.25" value="5"></label>
<div class="kind"><span>Interest is charged on</span>${seg('kind', [['reducing', 'What you still owe'], ['flat', 'The full amount']], 'How interest is charged')}</div></div>
<div class="calc-out" aria-live="polite"><p>Each month you repay</p><strong data-o="monthly">₦98,509</strong><div class="split" aria-hidden="true"><i data-bar="principal"></i><i data-bar="interest"></i></div>
<dl><div><dt>You borrow</dt><dd data-o="p">₦500,000</dd></div><div><dt>Interest</dt><dd data-o="i">₦91,052</dd></div><div><dt>Total to repay</dt><dd data-o="t">₦591,052</dd></div></dl>
<p class="fine">5% is only an example to start from, not our price. Your written offer shows your real rate and any fees.</p></div></form>`;

const areas = [
  ['A plan you can follow', 'Decide where the business is going this year, what it will take and who does what.', 'A short written plan'],
  ['Cash flow and budgets', 'See what comes in, what goes out and when, so a good month is not followed by an empty account.', 'A budget you can update yourself'],
  ['Records and accounts', 'Put sales, expenses and debts in order with help from our accountant.', 'Books another person can read'],
  ['Getting ready for funding', 'Work out how much you need, what it will return and whether a loan is the right way to pay for it.', 'A clear yes or no on borrowing'],
  ['Management decisions', 'Pricing, hiring, suppliers, a second branch. Talk it through with people outside the business.', 'A decision, and the reasons for it'],
];

const home = {
  path: '/', home: true, silk: true, title: 'Regom Finance | Loans and business support in Lagos',
  desc: 'Loans for businesses, traders, farmers and salary earners in Lagos, and hands-on management support for companies. Call 0916 468 5169.',
  body: `<section class="hero"><canvas class="silk" data-silk="0" aria-hidden="true"></canvas><div class="wrap hero-in"><div class="hero-t">${title('A loan that fits how you earn.', 'h1')}
<p class="lead rv">Regom Finance lends to traders, businesses, farmers and salary earners in Lagos, and helps companies run better.</p>
<div class="acts rv">${btn('/apply/', 'Apply for a loan')}${btn('/loans/', 'See the loans', 'soft')}</div></div>${loanCard()}</div></section>

<section class="sec"><div class="wrap"><div class="sh">${title('Repay the way you get paid.')}<p class="rv">Choose how money reaches you. The calendar shows when it would go out.</p></div>${rhythm()}</div></section>

<section class="sec"><div class="wrap"><div class="sh">${title('Six loans to choose from.')}<a class="tl rv" href="/loans/">Compare them${icon.go}</a></div>
<div class="tiles">${products.map((u, i) => loanTile(u, 'k' + i)).join('')}</div></div></section>

${journey('From a message to money in your account.')}

<section class="sup"><div class="sup-in"><div class="sup-t">${title('We also help companies run better.')}<p class="rv">Strategic management support for owners who want a plan, tidy numbers and someone to think with. You do not need a loan to use it.</p><div class="rv">${btn('/business-support/', 'See business support', 'white')}</div></div><div class="sup-p">${pic('planning', 'Two women going over plans at a table', { sizes: '(min-width:900px) 55vw, 100vw' })}</div></div></section>

<section class="sec"><div class="wrap"><div class="sh">${title('The people you will deal with.')}<a class="tl rv" href="/team/">Our people${icon.go}</a></div>${people()}</div></section>`,
};

const docs = [
  ['Valid ID', 'NIN, voter’s card, driver’s licence or passport', 'Everyone'],
  ['BVN', 'Given to your loan officer, never in a message', 'Everyone'],
  ['Passport photograph', 'A recent one', 'Everyone'],
  ['Utility bill', 'Not older than three months', 'Everyone. Optional for groups'],
  ['Bank statement', 'The last six months', 'Everyone except groups'],
  ['Proof of business', 'CAC certificate, shop receipt or association card', 'Business, trader, equipment and farm loans'],
  ['Employment letter or staff ID', 'With your last three payslips', 'Salary advance'],
  ['Association letter', 'From your cooperative or market group', 'Group loans'],
  ['Guarantor', 'We tell you early if one is needed', 'Larger loans'],
];
const docTable = () => `<div class="tbl"><table><thead><tr><th scope="col">Document</th><th scope="col">Details</th><th scope="col">Who needs it</th></tr></thead><tbody>${docs.map(([x, y, z]) => `<tr><th scope="row">${x}</th><td>${y}</td><td>${z}</td></tr>`).join('')}</tbody></table></div>`;
const fit = ['You live in Nigeria and are between 18 and 65', 'You have a BVN and an active bank account', 'You have run a business for about six months, or have a confirmed job with a regular salary', 'We can verify your home and business address', 'You have no serious unpaid loan with another lender'];

const loans = {
  path: '/loans/', title: 'Loans for businesses, traders, farmers and salary earners',
  desc: 'Six loans from Regom Finance in Lagos, from ₦30,000 to ₦10 million. See amounts, repayment periods, who qualifies and what to bring.',
  body: phead('Six loans, built around how you earn.', 'You may be paid daily, monthly or at harvest. Start with the one that matches. If you are unsure, we will help you choose.')
  + `<section class="wrap ll" data-filter>${seg('show', [['all', 'All'], ...earn], 'Show loans by how you earn')}
<div class="ll-g">${products.map((u) => `<article id="${u.id}" data-earn="${u.earn.join(' ')}"><div class="ll-p">${pic(u.img, u.alt, { sizes: '(min-width:900px) 30vw, 100vw', ...(u.tall ? tall : {}), pos: u.pos })}</div><div class="ll-t"><h2>${u.name}</h2><p>${u.text}</p><p class="who">${u.who}</p></div><div class="ll-f"><p class="big">${u.amount}</p><dl><div><dt>Time to repay</dt><dd>${u.time}</dd></div><div><dt>You repay</dt><dd>${u.pay}</dd></div></dl>${btn(`/apply/?for=${u.id}`, 'Apply')}</div></article>`).join('')}</div>
<p class="fine">Your amount, period and cost depend on our assessment. Your written offer shows the exact figures.</p></section>
<section class="sec"><div class="wrap two"><div>${title('Who can apply')}<p class="rv">Missing one of these? Call us before you rule yourself out.</p></div>${rows(fit)}</div></section>
<section class="sec tight"><div class="wrap"><div class="panel two"><div>${title('What your offer will show')}<p class="rv">Read it slowly. Take it home if you want to. Nothing starts until you sign.</p><a class="tl rv" href="/responsible-borrowing/">Borrowing safely${icon.go}</a></div>
<dl class="sheet">${[['Amount', 'What you will actually receive'], ['Interest', 'The rate and how it is worked out'], ['Fees', 'Every charge, named, with its amount'], ['Dates', 'When each repayment is due'], ['Total', 'Everything you will have repaid at the end'], ['Late payment', 'What happens and what it costs']].map(([a, b]) => `<div class="rv"><dt>${a}</dt><dd>${b}</dd></div>`).join('')}</dl></div></div></section>`,
};

const support = {
  path: '/business-support/', title: 'Company support and strategic management',
  desc: 'Strategic management support for Lagos businesses: planning, cash flow, record keeping and getting ready for funding.',
  body: phead('Run the company you set out to build.', 'We sit with owners and managers to set a direction, get the numbers straight and decide what to do next.', media(pic('consulting', 'Two men discussing charts across a desk', { lazy: false })))
  + `<section class="sec"><div class="wrap"><div class="sh">${title('Where we can help')}</div><div class="acc">${areas.map(([h, p, o], i) => `<details name="areas"${i ? '' : ' open'}><summary><h3>${h}</h3><i>${icon.plus}</i></summary><div><p>${p}</p><p class="who">You leave with: ${o.toLowerCase()}</p></div></details>`).join('')}</div></div></section>
<section class="sup"><div class="sup-in"><div class="sup-t">${title('You do not need a loan to work with us.')}<p class="rv">Some companies come for money and find they need a plan first. Some only ever need the plan.</p><div class="rv">${btn(waLink('Hello Regom Finance, I would like to talk about support for my business.'), 'Message us on WhatsApp', 'white', 'rel="noopener"')}</div></div><div class="sup-p">${pic('conversation', 'Two women talking over coffee', { pos: '50% 30%', sizes: '(min-width:900px) 55vw, 100vw' })}</div></div></section>`,
};

const how = {
  path: '/how-it-works/', title: 'How a loan works', desc: 'The four steps of a Regom Finance loan, from your first message to your last repayment.',
  body: phead('Four steps, start to finish.', 'You can ask questions at each one, take your time, or stop.')
  + journey('What happens, and when.')
  + `<section class="sec"><div class="wrap"><div class="sh">${title('The detail')}</div><div class="acc">${[
    [steps[0][0], ['Use the application form, call, or visit the office. We ask for the amount, the purpose, and a name and phone number.', 'Do not send your BVN, PIN, card details or any one-time code in a message. Your loan officer will ask for your BVN later, in person or on a call you can verify.'], 'You need: two minutes'],
    [steps[1][0], ['We call you. We ask about your income or sales, your other debts and when money usually comes in, then tell you which documents to bring. For a business loan, we may visit your shop.', 'If the amount looks too heavy for you, we will say so and suggest a smaller one.'], 'You need: your documents, listed below'],
    [steps[2][0], ['If we can lend, you get a written offer with the amount, interest, every fee, each repayment date and the total you will repay.', 'Compare it with the calculator. Show it to someone you trust. If you do not like it, you can walk away.'], 'You need: time to read it'],
    [steps[3][0], ['Once you have signed, the money goes to your bank account. You repay by direct debit, or by transfer to the company account named in your offer. Never pay into a personal account.', 'If you can see that a repayment will be late, call before the date. There is more we can do early than late.'], 'You need: to keep our number'],
    ].map(([h, ps, n], i) => `<details${i ? '' : ' open'}><summary><h3>${h}</h3><i>${icon.plus}</i></summary><div>${ps.map((p) => `<p>${p}</p>`).join('')}<p class="who">${n}</p></div></details>`).join('')}</div></div></section>
<section class="sec tight"><div class="wrap"><div class="panel"><div class="sh">${title('What to bring')}<p class="rv">Your loan officer confirms the exact list for your loan.</p></div>${docTable()}</div></div></section>`,
};

const calculator = {
  path: '/calculator/', title: 'Loan repayment calculator', desc: 'Work out the monthly repayment and total cost of a loan before you apply.',
  body: phead('What would it cost each month?', 'Set the amount, the time and a rate. Use it to check any offer, from us or from anyone else.', calc())
  + `<section class="sec"><div class="wrap two"><div>${title('The same rate can cost very different amounts.')}<p class="rv">So always ask which way the interest is charged.</p></div><dl class="sheet"><div class="rv"><dt>On what you still owe</dt><dd>Interest falls as you repay, because each month it is charged on a smaller balance.</dd></div><div class="rv"><dt>On the full amount (flat)</dt><dd>Interest is charged on everything you borrowed, every month, even after you have repaid part of it. At the same rate, this costs more.</dd></div></dl></div></section>`,
};

const about = {
  path: '/about/', title: 'About us', desc: 'Regom Finance is a Lagos finance company offering loans and strategic management support to people and businesses.',
  body: phead('Your financial partner for a better tomorrow.', 'Regom Finance is a Lagos company with two jobs: lending money, and helping companies manage what they have.', media(pic('lagos-bridge', 'Lagos at dusk, with the lagoon and bridge', { lazy: false, dim: [1600, 1200], pos: '50% 60%' })))
  + `<section class="sec"><div class="wrap"><p class="say" data-say>Money alone rarely fixes a problem. A loan without a plan becomes a second problem. So we ask what you are trying to do first, and we stay reachable after the money has gone out.</p></div></section>
<section class="wrap vals">${[['Trust', 'You see the whole cost in writing before you agree to it.', 'a'], ['Support', 'You have a number to call and a person who knows your file.', 'c'], ['Growth', 'We would rather lend the amount that helps you than the most you will accept.', 'b'], ['Prosperity', 'We have done our job when you need us less.', 'd']].map(([h, p, t]) => `<div class="rv t-${t}"><h2>${h}</h2><p>${p}</p></div>`).join('')}</section>
<section class="sec"><div class="wrap"><div class="sh">${title('Who runs Regom Finance')}<a class="tl rv" href="/team/">Our people${icon.go}</a></div>${people()}</div></section>`,
};

const peoplePage = {
  path: '/team/', title: 'Our people', desc: 'Meet the directors, board member and accountant behind Regom Finance.',
  body: phead('The people you will deal with.', 'The directors, board member and accountant who run Regom Finance.')
  + `<section class="wrap boss"><div class="boss-p">${face(team[0], false)}</div><div class="boss-t"><h2>${team[0].name}</h2><p>${team[0].role}</p></div></section><section class="wrap rest">${people(team.slice(1), 'h2')}</section>`,
};

const qa = [
  ['Applying', [
    ['Who can apply?', 'Anyone living in Nigeria aged 18 to 65 with a BVN, an active bank account and a regular income, from a business or a confirmed job. The <a href="/loans/">loans page</a> has the full list.'],
    ['How do I apply?', 'Fill in the <a href="/apply/">application form</a>, call either of our numbers, or visit the office. The form sends your details to us on WhatsApp.'],
    ['How long does a decision take?', 'Usually 24 to 72 hours after we have all your documents. Larger loans that need a visit can take longer.'],
    ['Do I need collateral?', 'Not always. Group loans and many salary advances need none. For larger business and equipment loans we may ask for a guarantor, the equipment itself or other security.'],
    ['Does sending the form commit me to a loan?', 'No. It only starts a conversation. Nothing is agreed until you have read and signed a written offer.'],
    ['What documents will I need?', 'Usually a valid ID, your BVN, a passport photograph, a recent utility bill, six months of bank statements and proof of your business or job. See <a href="/how-it-works/">what to bring</a>.']]],
  ['Cost and repayment', [
    ['How much can I borrow?', 'From ₦30,000 per person in a group loan, or ₦50,000 on your own, up to ₦10 million for business and equipment loans. Your amount depends on your income, your business and what you already owe.'],
    ['What is the interest rate?', 'Your rate is set out in your written offer, with every fee and the total you will repay. You can try different rates in the <a href="/calculator/">calculator</a> to see what they mean each month.'],
    ['Can I repay early?', 'Yes. Ask your loan officer how it affects the interest, and check what your offer says about it.'],
    ['What if I cannot pay on time?', 'Call us before the date. The earlier we know, the more options there are. Your offer says what a late payment costs.']]],
  ['Company support', [
    ['Do you only help companies that borrow?', 'No. You can work with us on planning, budgets, records or management decisions without taking a loan.'],
    ['What size of business do you work with?', 'From one-person businesses to registered companies with staff. Tell us what you are dealing with and we will say if we can help.']]],
  ['Staying safe', [
    ['How do I know it is really Regom Finance?', `Our numbers are ${site.phones.map((p) => `<a href="tel:${p.tel}">${p.show}</a>`).join(' and ')}. If someone else contacts you in our name, call one of these to check.`],
    ['Will you ask me to pay before I get the loan?', 'No. Any fee is written in your offer. If someone asks you to pay first, or to send money to a personal account, do not pay, and call us.'],
    ['What should I never send?', 'Your ATM PIN, full card details, internet banking password or any one-time code (OTP). No lender needs them to give you a loan.']]],
];
const faqs = {
  path: '/faqs/', title: 'Questions people ask', desc: 'Answers about applying, costs, repayment, company support and staying safe when you borrow.',
  body: phead('Questions people ask us.', `Not here? Call <a href="tel:${site.phones[0].tel}">${site.phones[0].show}</a>.`)
  + `<section class="wrap faq">${qa.map(([g, l]) => `<div class="faq-g"><h2>${g}</h2><div class="acc">${l.map(([q, a]) => `<details><summary><h3>${q}</h3><i>${icon.plus}</i></summary><div><p>${a}</p></div></details>`).join('')}</div></div>`).join('')}</section>`,
};

const contact = {
  path: '/contact/', title: 'Contact', desc: 'Call Regom Finance on 0916 468 5169 or 0901 998 8801, or visit us at Plot 12, Ademakun Street, Dalemo Estate, Lagos.', close: false,
  body: phead('Call, message or come in.', `We are open ${site.hours}.`)
  + `<section class="wrap ct"><a class="ct-a rv" href="tel:${site.phones[0].tel}"><span>Call</span><b>${site.phones[0].show}</b><i class="round">${icon.go}</i></a><a class="ct-a rv" href="tel:${site.phones[1].tel}"><span>Call</span><b>${site.phones[1].show}</b><i class="round">${icon.go}</i></a>
<a class="ct-a blue rv" href="${waLink('Hello Regom Finance, ')}" rel="noopener"><span>Message</span><b>WhatsApp us</b><i class="round">${icon.go}</i></a>
<a class="ct-a wide rv" href="${map}" rel="noopener">${pic('lagoon', '', { dim: [1600, 1190], pos: '50% 40%' })}<span>Visit</span><b>${site.address.join('<br>')}</b><i class="round">${icon.go}</i></a></section>`,
};

const apply = {
  path: '/apply/', title: 'Apply for a loan', desc: 'Send Regom Finance the amount you need, what it is for and how to reach you. It takes about two minutes.', close: false,
  body: `<section class="app"><div class="wrap app-in"><div class="app-t">${title('Tell us what you need.', 'h1')}<p class="lead rv">Three short steps. At the end, WhatsApp opens with your answers written out, and you press send.</p><p class="warn rv">Never send your BVN, PIN, card details or a one-time code in a message.</p></div>
<form class="steps" data-apply novalidate><div class="meter" aria-hidden="true"><i class="on"></i><i></i><i></i></div>
<fieldset class="on"><legend tabindex="-1">Which loan do you want?</legend><div class="pick">${products.map((u, i) => `<label><input type="radio" name="for" value="${u.name}" data-id="${u.id}" data-range="${u.amount}"${i ? '' : ' required'}><span><b>${u.name}</b>${u.amount}</span></label>`).join('')}<label class="w"><input type="radio" name="for" value="Company support" data-id="support"><span><b>Company support</b>No loan for now</span></label></div><p class="err" role="alert"></p><div class="acts"><button type="button" class="btn" data-next>Continue</button></div></fieldset>
<fieldset><legend tabindex="-1">How much, and what for?</legend><div data-loan><label class="f">Amount in naira<span class="naira"><input name="amount" inputmode="numeric" autocomplete="off" placeholder="250,000"></span><small data-range></small></label><label class="f">How long to repay<select name="time"><option>Not sure yet</option><option>1 to 3 months</option><option>4 to 6 months</option><option>7 to 12 months</option><option>13 to 18 months</option></select></label></div><label class="f">What is it for?<textarea name="purpose" rows="3" required></textarea></label><p class="err" role="alert"></p><div class="acts"><button type="button" class="btn" data-next>Continue</button><button type="button" class="btn soft" data-back>Back</button></div></fieldset>
<fieldset><legend tabindex="-1">How do we reach you?</legend><label class="f">Full name<input name="name" autocomplete="name" required></label><label class="f">Phone number<input name="phone" type="tel" inputmode="tel" autocomplete="tel" required></label><label class="f">Area you live or trade in (optional)<input name="area" autocomplete="address-level2"></label><p class="err" role="alert"></p><div class="acts"><button type="submit" class="btn">Continue on WhatsApp</button><button type="button" class="btn soft" data-back>Back</button></div><p class="fine">This website does not keep your answers. See our <a href="/privacy/">privacy page</a>.</p></fieldset>
<div class="done" tabindex="-1" hidden><h2>Press send in WhatsApp.</h2><p>Your message is ready there. If WhatsApp did not open, <a data-wa href="#" rel="noopener">open it here</a> or call ${site.phones.map((p) => `<a href="tel:${p.tel}">${p.show}</a>`).join(' or ')}.</p></div>
<noscript><p>This form needs JavaScript. Please call <a href="tel:${site.phones[0].tel}">${site.phones[0].show}</a>.</p></noscript></form></div></section>`,
};

const doc = (path, t, desc, h1, intro, parts) => ({ path, title: t, desc, close: false, body: phead(h1, intro) + `<section class="wrap doc">${parts.map(([h, ...b]) => `<div><h2>${h}</h2><div>${b.map((x) => (Array.isArray(x) ? `<ul>${x.map((y) => `<li>${y}</li>`).join('')}</ul>` : `<p>${x}</p>`)).join('')}</div></div>`).join('')}</section>` });
const call = `Call <a href="tel:${site.phones[0].tel}">${site.phones[0].show}</a>`;

const safe = doc('/responsible-borrowing/', 'Responsible borrowing', 'How to borrow safely, questions to ask any lender and what to do if you are struggling to repay.', 'Borrow safely.', 'A loan should leave you better off. These checks apply to any lender, including us.', [
  ['Before you borrow', ['Work out the repayment with the <a href="/calculator/">calculator</a> and compare it with what you have left each month.', 'Borrow for the cost you have, not the most you are offered.', 'Do not take a new loan only to pay an old one without speaking to both lenders.']],
  ['Ask every lender', ['How much will I receive in my hand?', 'How much will I have repaid in total at the end?', 'Is the interest flat, or on what I still owe?', 'What does a late payment cost?', 'Can I repay early, and do I save money if I do?']],
  ['If repayment gets hard', `${call} before the date and tell us what has changed. Waiting makes it more expensive and leaves fewer choices.`],
  ['Protect yourself', 'Keep your PIN, card details, passwords and one-time codes to yourself. If someone uses our name and asks for them, end the call and ring us on a number from this website.'],
]);
const privacy = doc('/privacy/', 'Privacy', 'What information Regom Finance collects through this website and how it is used.', 'Privacy', 'This page explains what happens to your information when you use this website and when you contact us about a loan. Nigeria’s data protection law gives you rights over it.', [
  ['What this website collects', 'The application form does not save your answers on this website. When you finish, it opens WhatsApp on your own device with the answers written out, and they reach us only if you press send. WhatsApp’s own privacy policy covers how it carries the message.', 'The calculator works inside your browser and sends nothing to us. The website has no advertising or tracking cookies. Our web host keeps ordinary server records, such as IP addresses and the time of a visit, to keep the site running and secure.'],
  ['What you give us when you apply', 'If you go ahead with an application, we ask for information to identify you and decide whether we can lend, such as your ID, address, income, bank statements and business records.'],
  ['How we use it', ['To answer you and assess your request', 'To prepare, run and collect a loan you have agreed to', 'To provide company support you have asked for', 'To meet our legal duties and prevent fraud']],
  ['Who sees it', 'People at Regom Finance who need it for the work above, and others only where the law allows or requires it, or where you have agreed.'],
  ['Your rights', `You can ask to see the information we hold about you, have it corrected, object to how it is used or ask for it to be deleted where the law allows. ${call} or visit the office. You can also complain to the Nigeria Data Protection Commission.`],
]);
const terms = doc('/terms/', 'Website terms', 'The terms for using the Regom Finance website.', 'Website terms', 'These terms cover this website. A loan or a support engagement has its own written agreement, and that agreement always comes first.', [
  ['Information, not an offer', 'What you read here describes our services in general. It is not an offer to lend, and sending an application does not mean it will be approved.'],
  ['The calculator', 'Results are estimates based on the numbers you enter. They leave out fees. The rate shown when the page opens is an example and not a price.'],
  ['Using the site', 'Give accurate information, do not apply in another person’s name without their permission, and do not try to disrupt or misuse the site.'],
  ['Links', 'Some links open other services, such as WhatsApp and Google Maps. They have their own terms.'],
  ['Pictures', 'Apart from the portraits of our own people, photographs on this site are illustrative. The people in them are not customers of Regom Finance.'],
  ['Law', 'These terms follow the laws of the Federal Republic of Nigeria.'],
  ['Questions', `${call} or visit us at ${site.address.join(', ')}.`],
]);
const lost = { path: '/404.html', title: 'Page not found', desc: 'This page does not exist.', noindex: true, close: false, body: phead('This page is not here.', 'The address may be wrong, or the page has moved.', `<div class="acts">${btn('/', 'Go to the home page')}${btn('/contact/', 'Contact us', 'soft')}</div>`) };

export const pages = [home, loans, support, how, calculator, about, peoplePage, faqs, contact, apply, safe, privacy, terms, lost];
