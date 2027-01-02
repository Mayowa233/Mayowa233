import { site, team, pic, tall, rise, teamRow, heroArt, arc, phead, icon, map, waLink } from './site.mjs';

const steps = [
  ['Tell us what you need', 'Send the amount, what it is for and a number we can reach you on.'],
  ['We go through it with you', 'We call to understand your income or business and what you can comfortably repay.'],
  ['You read the offer', 'Amount, cost, dates and total to repay, in writing. Ask about anything before you sign.'],
  ['You get the funds and repay', 'You repay on the dates you agreed. If something changes, call us before the date.'],
];

// Amounts and terms: confirm with the client whenever they change.
export const products = [
  { id: 'business', name: 'Business loan', amount: '₦200,000 to ₦10 million', time: '3 to 12 months', pay: 'Monthly', img: 'shopkeeper', alt: 'A shopkeeper in a fully stocked Nigerian grocery store', tall: true, pos: '50% 40%',
    short: 'Buy stock in bulk, take on a bigger order or open a second shop.', text: 'Working capital for shops, distributors, service providers and small manufacturers that want to buy in bulk, take a larger contract or open another outlet.', who: 'Businesses running for six months or more' },
  { id: 'trader', name: 'Market trader loan', amount: '₦50,000 to ₦1.5 million', time: '3 to 6 months', pay: 'Daily or weekly', img: 'vendor', alt: 'A smiling trader selling fresh produce', tall: true, pos: '50% 30%',
    short: 'Restock before the busy season and repay in small amounts as you sell.', text: 'Quick money to restock, repaid in small daily or weekly amounts that follow your sales.', who: 'Traders with a fixed shop or stall' },
  { id: 'salary', name: 'Salary advance', amount: '₦50,000 to ₦3 million', time: '1 to 12 months', pay: 'Monthly, on payday', img: 'woman-laptop', alt: 'A woman smiling at her desk', tall: true, pos: '60% 30%',
    short: 'Rent, school fees or a hospital bill that cannot wait for payday.', text: 'For rent, school fees, medical bills and family needs that come before the end of the month. Repayments are timed to your salary date.', who: 'Confirmed staff paid into a Nigerian bank account' },
  { id: 'equipment', name: 'Equipment finance', amount: '₦300,000 to ₦10 million', time: '6 to 18 months', pay: 'Monthly', img: 'sewing', alt: 'A tailor working at an industrial sewing machine', tall: true, pos: '50% 50%',
    short: 'Get the machine now and pay for it from what it earns.', text: 'Sewing machines, freezers, grinders, generators, POS terminals, delivery tricycles. Put the machine to work and pay for it from what it brings in.', who: 'Artisans, food processors, logistics and other small firms' },
  { id: 'farm', name: 'Farm and agro loan', amount: '₦100,000 to ₦5 million', time: '6 to 12 months', pay: 'By season, or monthly', img: 'farmer', alt: 'A farmer smiling at the edge of his field', tall: true, pos: '50% 30%',
    short: 'Seed, feed, labour and storage, repaid around the harvest.', text: 'Seed, fertiliser, feed, labour, storage and small-scale processing, with repayment set around planting and harvest.', who: 'Crop, poultry and fish farmers, aggregators and processors' },
  { id: 'group', name: 'Group loan', amount: '₦30,000 to ₦500,000 each', time: '4 to 6 months', pay: 'Weekly', img: 'women-group', alt: 'Six women standing together', pos: '45% 50%',
    short: 'No collateral. Members of the group stand for one another.', text: 'Members of a cooperative, market association or women’s group each get a loan, and stand for one another in place of collateral.', who: 'Groups of 5 to 30 people who each run a business' },
];

export const calc = () => `<form class="calc" data-calc onsubmit="return false">
<div class="calc-in">
<label class="rng"><span>How much would you borrow?</span><output data-o="amount">₦500,000</output><input type="range" name="amount" min="50000" max="10000000" step="50000" value="500000"></label>
<label class="rng"><span>Over how many months?</span><output data-o="months">6 months</output><input type="range" name="months" min="1" max="18" step="1" value="6"></label>
<label class="rng"><span>Monthly interest rate</span><output data-o="rate">5%</output><input type="range" name="rate" min="0" max="15" step="0.25" value="5"></label>
<fieldset><legend>How is the interest worked out?</legend>
<label><input type="radio" name="kind" value="reducing" checked><span>On what you still owe</span></label><label><input type="radio" name="kind" value="flat"><span>On the full amount (flat)</span></label></fieldset>
</div>
<div class="calc-out" aria-live="polite"><p>You would repay each month</p><strong data-o="monthly">₦98,509</strong>
<div class="split" aria-hidden="true"><i data-bar="principal"></i><i data-bar="interest"></i></div>
<dl><div><dt>You borrow</dt><dd data-o="p">₦500,000</dd></div><div><dt>Interest</dt><dd data-o="i">₦91,052</dd></div><div><dt>Total to repay</dt><dd data-o="t">₦591,052</dd></div></dl>
<p class="note">The 5% is only an example to start from. It is not our price. Your written offer shows your real rate and any fees.</p></div></form>`;

const home = {
  path: '/', home: true, title: 'Regom Finance | Loans and business support in Lagos',
  desc: 'Regom Finance gives loans to people and businesses in Lagos, and helps companies plan, manage money and grow. Call 0916 468 5169.',
  body: `<section class="hero"><div class="wrap hero-in"><div class="hero-t">
<h1>Loans for people on the way up.</h1>
<p>Regom Finance lends to individuals and businesses, and works beside companies that want to be better run.</p>
<div class="acts"><a class="btn" href="/apply/">Apply for a loan</a><a class="btn btn-line" href="tel:${site.phones[0].tel}">${icon.phone}${site.phones[0].show}</a></div>
</div><div class="hero-a">${heroArt()}</div></div></section>

<section class="two" aria-label="What we do">
<a class="two-p" href="/loans/">${pic('tailor-workshop', 'A tailor laughing beside his sewing machine', { sizes: '(min-width:800px) 60vw, 100vw', ...tall })}<div><h2>Loans</h2><p>Money for your household or your business, with the full cost in writing before you sign.</p><span class="go">See our loans</span></div></a>
<a class="two-p" href="/business-support/">${pic('planning', 'Two women going over plans at a table', { sizes: '(min-width:800px) 60vw, 100vw' })}<div><h2>Company support</h2><p>Strategic management help for owners: a clear plan, tidy numbers and someone to think with.</p><span class="go">See how we help</span></div></a>
</section>

<section class="uses"><div class="wrap uses-in"><div><h2>Which one sounds like you?</h2>
<div class="uses-l" role="tablist" aria-label="Our loans">${products.map((u, i) => `<button role="tab" id="ut${i}" aria-controls="up${i}" aria-selected="${!i}"${i ? ' tabindex="-1"' : ''}><b>${u.name}</b></button>`).join('')}</div></div>
<div class="uses-v">${products.map((u, i) => `<div class="uses-p${i ? '' : ' on'}" role="tabpanel" id="up${i}" aria-labelledby="ut${i}">${pic(u.img, u.alt, { sizes: '(min-width:900px) 40vw, 100vw', ...(u.tall ? tall : {}), pos: u.pos })}<div><p class="amt">${u.amount}</p><p>${u.short}</p><a class="more" href="/loans/#${u.id}">Read more</a></div></div>`).join('')}</div></div></section>

<section class="climb" aria-labelledby="climb-h"><div class="climb-pin"><div class="wrap climb-in">
<div class="climb-t"><h2 id="climb-h">Four steps, and you always know which one you are on.</h2><a class="more" href="/how-it-works/">How it works in full</a></div>
<ol>${steps.map(([h, p]) => `<li><div><h3>${h}</h3><p>${p}</p></div></li>`).join('')}</ol>
<svg class="climb-line" aria-hidden="true"><defs><linearGradient id="cg" x1="0" y1="1" x2="1" y2="0"><stop offset="0" stop-color="#d97601"/><stop offset=".5" stop-color="#ffd21f"/><stop offset="1" stop-color="#ffb800"/></linearGradient></defs><path fill="none" stroke="#f5a800" stroke-width="12"/><g><path d="M-16 -32L42 0L-16 32L-6 0Z" fill="#f5a800"/></g></svg>
</div></div></section>

<section class="est"><div class="wrap"><div class="sec-h"><h2>Know the number before you ask.</h2><p>Move the sliders to see what a loan could cost each month.</p></div>${calc()}</div></section>

<section class="folk"><div class="wrap"><div class="sec-h"><h2>The people behind the decision</h2><p>You are dealing with named people, and you can meet them in Dalemo Estate.</p></div>${teamRow()}</div></section>`,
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
const docTable = () => `<div class="tbl" tabindex="0" role="region" aria-label="Documents for each loan"><table><thead><tr><th scope="col">Document</th><th scope="col">Details</th><th scope="col">Who needs it</th></tr></thead><tbody>${docs.map(([x, y, z]) => `<tr><th scope="row">${x}</th><td>${y}</td><td>${z}</td></tr>`).join('')}</tbody></table></div>`;
const fit = ['You live in Nigeria and are between 18 and 65', 'You have a BVN and an active bank account', 'You have run a business for about six months, or have a confirmed job with a regular salary', 'We can verify your home and business address', 'You have no serious unpaid loan with another lender'];

const loans = {
  path: '/loans/', title: 'Loans for businesses, traders, farmers and salary earners',
  desc: 'Six loans from Regom Finance in Lagos, from ₦30,000 to ₦10 million. See amounts, repayment periods, who qualifies and what to bring.',
  body: phead('Six loans, built around how you earn.', 'You may be paid daily, monthly or at harvest. Start with the one that matches, and we will help if you are unsure.', rise(pic('trader', 'A trader at her market stall', { lazy: false, sizes: '(min-width:900px) 45vw, 100vw', pos: '70% 50%' })))
  + `<section class="prods"><div class="wrap">${products.map((u) => `<article id="${u.id}">${rise(pic(u.img, u.alt, { sizes: '(min-width:900px) 26vw, 100vw', ...(u.tall ? tall : {}), pos: u.pos }))}<div><h2>${u.name}</h2><p>${u.text}</p><p class="get">${u.who}</p></div><div><dl><div><dt>Amount</dt><dd>${u.amount}</dd></div><div><dt>Time to repay</dt><dd>${u.time}</dd></div><div><dt>You repay</dt><dd>${u.pay}</dd></div></dl><a class="btn" href="/apply/?for=${u.id}">Apply</a></div></article>`).join('')}<p class="foot-note">Your amount, period and cost depend on our assessment. Your written offer shows the exact figures.</p></div></section>
<section class="ready"><div class="wrap ready-in"><div><h2>Who can apply</h2><p>If you miss one of these, call us before you rule yourself out.</p></div><ul class="lines">${fit.map((n) => `<li>${n}</li>`).join('')}</ul></div></section>
<section class="offer"><div class="wrap offer-in"><div><h2>What your offer will show</h2><p>Read it slowly. Take it home if you want to. Nothing starts until you sign.</p><a class="more" href="/responsible-borrowing/">Borrowing safely</a></div>
<dl class="sheet"><div><dt>Amount</dt><dd>What you will actually receive</dd></div><div><dt>Interest</dt><dd>The rate and how it is worked out</dd></div><div><dt>Fees</dt><dd>Every charge, named, with its amount</dd></div><div><dt>Dates</dt><dd>When each repayment is due</dd></div><div><dt>Total</dt><dd>Everything you will have repaid at the end</dd></div><div><dt>Late payment</dt><dd>What happens and what it costs</dd></div></dl></div></section>`,
};

const support = {
  path: '/business-support/', title: 'Company support and strategic management',
  desc: 'Strategic management support for Lagos businesses: planning, cash flow, record keeping and getting ready for funding.',
  body: phead('Run the company you set out to build.', 'We sit with owners and managers to set a direction, get the numbers straight and decide what to do next.', rise(pic('consulting', 'Two men discussing charts across a desk', { lazy: false, sizes: '(min-width:900px) 45vw, 100vw' })), 'dark')
  + `<section class="help"><div class="wrap"><h2>Where we can help</h2>
${[['A plan you can follow', 'Decide where the business is going this year, what it will take, and who is responsible for each part.', 'You leave with a short written plan'],
   ['Cash flow and budgets', 'See what comes in, what goes out and when, so a good month is not followed by an empty account.', 'You leave with a budget you can update yourself'],
   ['Records and accounts', 'Put sales, expenses and debts in order with help from our accountant.', 'You leave with books another person can read'],
   ['Getting ready for funding', 'Work out how much you need, what it will return and whether a loan is the right way to pay for it.', 'You leave knowing if you should borrow'],
   ['Management decisions', 'Pricing, hiring, suppliers, a second branch. Talk a big decision through with people outside the business.', 'You leave with a decision and the reasons for it']].map(([h, p, o]) => `<div class="help-r"><h3>${h}</h3><p>${p}</p><p class="get">${o}</p></div>`).join('')}</div></section>
<section class="band">${pic('conversation', 'Two women talking over coffee', { pos: '50% 30%' })}<div class="band-t"><h2>You do not need a loan to work with us.</h2><p>Some companies come for money and find they need a plan first. Some only ever need the plan.</p><a class="btn" href="${waLink('Hello Regom Finance, I would like to talk about support for my business.')}" rel="noopener">Message us on WhatsApp</a></div></section>`,
};

const how = {
  path: '/how-it-works/', title: 'How a loan works',
  desc: 'The four steps of a Regom Finance loan, from your first message to your last repayment.',
  body: phead('From first message to last repayment.', 'Four steps. At each one you can ask questions, take your time or stop.', rise(pic('paperwork', 'A document being handed across a desk', { lazy: false, sizes: '(min-width:900px) 45vw, 100vw' })))
  + `<section class="walk"><div class="wrap"><ol>${[
    [steps[0][0], ['Use the application form, call, or visit the office. We ask for the amount, the purpose, and a name and phone number.', 'Do not send your BVN, PIN, card details or any one-time code in a message. Your loan officer will ask for your BVN later, in person or on a call you can verify.'], 'You need: two minutes'],
    [steps[1][0], ['We call you. We ask about your income or sales, your other debts and when money usually comes in, then tell you which documents to bring. For a business loan, we may visit your shop.', 'If the amount looks too heavy for you, we will say so and suggest a smaller one.'], 'You need: your documents, listed below'],
    [steps[2][0], ['If we can lend, you get a written offer with the amount, interest, every fee, each repayment date and the total you will repay.', 'Compare it with the calculator. Show it to someone you trust. If you do not like it, you can walk away.'], 'You need: time to read it'],
    [steps[3][0], ['Once you have signed, the money goes to your bank account. You repay by direct debit, or by transfer to the company account named in your offer. Never pay into a personal account.', 'If you can see that a repayment will be late, call before the date. There is more we can do early than late.'], 'You need: to keep our number'],
  ].map(([h, ps, n]) => `<li><h2>${h}</h2><div>${ps.map((p) => `<p>${p}</p>`).join('')}<p class="get">${n}</p></div></li>`).join('')}</ol></div></section>
<section class="ready"><div class="wrap"><div class="sec-h"><h2>What to bring</h2><p>Your loan officer confirms the exact list for your loan.</p></div>${docTable()}</div></section>`,
};

const calculator = {
  path: '/calculator/', title: 'Loan repayment calculator',
  desc: 'Work out the monthly repayment and total cost of a loan before you apply.',
  body: `<section class="calcpage"><div class="wrap"><div class="sec-h"><h1>What would it cost each month?</h1><p>Set the amount, the time and a rate. Use it to check any offer, from us or from anyone else.</p></div>${calc()}</div></section>
<section class="ready"><div class="wrap ready-in"><div><h2>The two ways interest is charged</h2><p>The same rate can cost very different amounts, so always ask which one applies.</p></div><dl class="sheet"><div><dt>On what you still owe</dt><dd>Interest falls as you repay, because each month it is charged on a smaller balance.</dd></div><div><dt>Flat</dt><dd>Interest is charged on the full amount every month, even after you have repaid part of it. At the same rate, this costs more.</dd></div></dl></div></section>`,
};

const about = {
  path: '/about/', title: 'About us',
  desc: 'Regom Finance is a Lagos finance company offering loans and strategic management support to people and businesses.',
  body: phead('A partner, before a lender.', 'Regom Finance is a Lagos company with two jobs: lending money, and helping companies manage what they have.', rise(pic('lagos-avenue', 'A tree-lined avenue running through Lagos', { lazy: false, sizes: '(min-width:900px) 45vw, 100vw', dim: [1600, 1200] })))
  + `<section class="say"><div class="wrap"><p>Money alone rarely fixes a problem. A loan without a plan becomes a second problem. So we ask what you are trying to do first, and we stay reachable after the money has gone out.</p></div></section>
<section class="four"><div class="wrap"><h2 class="sr">What we stand for</h2>${[['Trust', 'You see the whole cost in writing before you agree to it.'], ['Support', 'You have a number to call and a person who knows your file.'], ['Growth', 'We would rather lend the amount that helps you than the most you will accept.'], ['Prosperity', 'We have done our job when you need us less.']].map(([h, p]) => `<div class="four-r"><h3>${h}</h3><p>${p}</p></div>`).join('')}</div></section>
<section class="folk"><div class="wrap"><div class="sec-h"><h2>Who runs Regom Finance</h2><a class="more" href="/team/">Meet our people</a></div>${teamRow()}</div></section>`,
};

const people = {
  path: '/team/', title: 'Our people', desc: 'Meet the directors, board member and accountant behind Regom Finance.',
  body: `<section class="lead-p"><div class="wrap lead-in"><div class="lead-t"><h1>The people you will deal with.</h1><p class="lead">These are the names behind every decision at Regom Finance.</p>${arc()}</div>${rise(`<img src="/assets/img/${team[0].img}.webp" alt="${team[0].name}" width="800" height="1000" fetchpriority="high">`, 'portrait')}<div class="lead-n"><h2>${team[0].name}</h2><p>${team[0].role}</p></div></div></section>
<section class="rest"><div class="wrap"><ul class="people three">${team.slice(1).map((p) => `<li>${rise(`<img src="/assets/img/${p.img}.webp" alt="${p.name}, ${p.role}" width="${p.w}" height="${p.h}" loading="lazy" style="object-position:${p.pos}">`, 'portrait')}<h2>${p.name}</h2><p>${p.role}</p></li>`).join('')}</ul></div></section>`,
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
  body: `<section class="faq"><div class="wrap faq-in"><div class="faq-h"><h1>Questions people ask us.</h1><p class="lead">Not here? Call <a href="tel:${site.phones[0].tel}">${site.phones[0].show}</a>.</p>${arc()}</div><div>${qa.map(([g, l]) => `<h2>${g}</h2>${l.map(([q, a]) => `<details><summary>${q}</summary><div><p>${a}</p></div></details>`).join('')}`).join('')}</div></div></section>`,
};

const contact = {
  path: '/contact/', title: 'Contact', desc: 'Call Regom Finance on 0916 468 5169 or 0901 998 8801, or visit us at Plot 12, Ademakun Street, Dalemo Estate, Lagos.', close: false,
  body: `<section class="cont"><div class="wrap"><h1>Call, message or come in.</h1><div class="cont-n">${site.phones.map((p) => `<a href="tel:${p.tel}">${p.show}</a>`).join('')}</div>
<div class="cont-g"><div><h2>Message</h2><p>Write to us on WhatsApp and say what it is about.</p><a class="btn" href="${waLink('Hello Regom Finance, ')}" rel="noopener">Open WhatsApp</a></div>
<div><h2>Visit</h2><address>${site.address.join('<br>')}</address><p>${site.hours}</p><a class="more" href="${map}" rel="noopener">Get directions</a></div>
<div><h2>Apply</h2><p>Ready to ask for a loan? The form takes about two minutes.</p><a class="more" href="/apply/">Start an application</a></div></div></div></section>
<section class="band band-sky">${pic('lagoon', 'The Lagos lagoon with a boat passing the waterfront', { dim: [1600, 1190] })}</section>`,
};

const apply = {
  path: '/apply/', title: 'Apply for a loan', desc: 'Send Regom Finance the amount you need, what it is for and how to reach you. It takes about two minutes.', close: false,
  body: `<section class="app"><div class="wrap app-in"><div class="app-t"><h1>Tell us what you need.</h1><p class="lead">Three short steps. At the end, WhatsApp opens with your answers written out, and you press send.</p>
<div class="meter" aria-hidden="true"><i class="on"></i><i></i><i></i></div>
<p class="warn">Never send your BVN, PIN, card details or a one-time code in a message.</p></div>
<form class="steps" data-apply novalidate>
<fieldset class="on"><legend tabindex="-1">Which loan do you want?</legend><div class="pick">${products.map((u, i) => `<label><input type="radio" name="for" value="${u.name}" data-id="${u.id}" data-range="${u.amount}"${i ? '' : ' required'}><span><b>${u.name}</b>${u.amount}</span></label>`).join('')}<label><input type="radio" name="for" value="Company support" data-id="support"><span><b>Company support</b>No loan for now</span></label></div><p class="err" role="alert"></p><div class="acts"><button type="button" class="btn" data-next>Continue</button></div></fieldset>
<fieldset><legend tabindex="-1">How much, and what for?</legend><div data-loan><label class="f">Amount in naira<span class="naira"><input name="amount" inputmode="numeric" autocomplete="off" placeholder="250,000"></span><small data-range></small></label><label class="f">How long to repay<select name="time"><option>Not sure yet</option><option>1 to 3 months</option><option>4 to 6 months</option><option>7 to 12 months</option><option>13 to 18 months</option></select></label></div><label class="f">What is it for?<textarea name="purpose" rows="3" required></textarea></label><p class="err" role="alert"></p><div class="acts"><button type="button" class="btn" data-next>Continue</button><button type="button" class="more" data-back>Back</button></div></fieldset>
<fieldset><legend tabindex="-1">How do we reach you?</legend><label class="f">Full name<input name="name" autocomplete="name" required></label><label class="f">Phone number<input name="phone" type="tel" inputmode="tel" autocomplete="tel" required></label><label class="f">Area you live or trade in<input name="area" autocomplete="address-level2"></label><p class="err" role="alert"></p><div class="acts"><button type="submit" class="btn">Continue on WhatsApp</button><button type="button" class="more" data-back>Back</button></div><p class="note">This website does not keep your answers. See our <a href="/privacy/">privacy page</a>.</p></fieldset>
<div class="done" tabindex="-1" hidden><h2>Press send in WhatsApp.</h2><p>Your message is ready there. If WhatsApp did not open, <a data-wa href="#" rel="noopener">open it here</a> or call ${site.phones.map((p) => `<a href="tel:${p.tel}">${p.show}</a>`).join(' or ')}.</p></div>
<noscript><p>This form needs JavaScript. Please call <a href="tel:${site.phones[0].tel}">${site.phones[0].show}</a>.</p></noscript>
</form></div></section>`,
};

const doc = (path, title, desc, h1, intro, parts) => ({ path, title, desc, close: false, body: `<section class="doc"><div class="wrap doc-in"><h1>${h1}</h1><div><p class="lead">${intro}</p>${parts.map(([h, ...b]) => `<h2>${h}</h2>${b.map((x) => (Array.isArray(x) ? `<ul>${x.map((y) => `<li>${y}</li>`).join('')}</ul>` : `<p>${x}</p>`)).join('')}`).join('')}</div></div></section>` });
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
const lost = { path: '/404.html', title: 'Page not found', desc: 'This page does not exist.', noindex: true, close: false, body: `<section class="lost"><div class="wrap"><h1>This page is not here.</h1><p class="lead">The address may be wrong, or the page has moved.</p><div class="acts"><a class="btn" href="/">Go to the home page</a><a class="more" href="/contact/">Contact us</a></div>${arc()}</div></section>` };

export const pages = [home, loans, support, how, calculator, about, people, faqs, contact, apply, safe, privacy, terms, lost];
