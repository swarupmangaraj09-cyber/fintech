// News notes (sample). A note is shown only if enough listed outlets reported the event.
// Notes inform and explain. They never say buy, sell or hold.

class NewsNote {
  final String id, tag, title;
  final String? why;
  final List<String> mine; // what it touches in your own money
  final List<String> industries;
  final List<String> outlets, international;
  final List<String> touch, sector, options, steps;
  final String? optionsTitle;
  const NewsNote({
    required this.id,
    required this.tag,
    required this.title,
    required this.mine,
    required this.industries,
    required this.outlets,
    this.international = const [],
    this.touch = const [],
    this.sector = const [],
    this.options = const [],
    this.optionsTitle,
    this.steps = const [],
    this.why,
  });
}

const newsNotes = <NewsNote>[
  NewsNote(
    id: 'health',
    tag: 'Health insurance',
    title: 'Health insurance plans compared for 2027',
    why: 'Shown because your family floater renews on 25 Jan 2027.',
    mine: ['Your health insurance'],
    industries: ['Health insurers', 'Hospitals'],
    outlets: ['Mint', 'The Hindu BusinessLine', 'Business Standard', 'The Economic Times', 'Financial Express'],
    touch: [
      '<b>Family floater, ₹10,00,000 cover, renews 25 Jan 2027.</b> Premiums can change at renewal, and so can what the policy covers.',
      '<b>Parents’ policy, renews 9 Apr 2027.</b> Premiums usually rise as people get older.',
    ],
    optionsTitle: 'What reports compare for 2027',
    options: [
      'Premium changes at renewal, waiting periods for existing conditions, room rent limits, co-payment, and the hospital network.',
      'The app shows what those outlets compare. It does not rank insurers or sell a policy.',
    ],
    steps: [
      'Read your renewal notice for the new premium and any change in cover, before the due date.',
      'Compare cover, waiting periods, room rent limits and co-payment, not just the premium.',
      'If you think of switching, ask about porting. Ask how much waiting-period credit you keep, and port before the renewal date, not after.',
      'Pay by the due date or within the grace period so the policy does not lapse.',
    ],
  ),
  NewsNote(
    id: 'rates',
    tag: 'Interest rates',
    title: 'When the RBI changes its rate',
    mine: ['Your home loan', 'Your personal loan'],
    industries: ['Banks', 'Real estate'],
    outlets: ['Business Standard', 'The Hindu BusinessLine', 'Mint', 'The Economic Times', 'Financial Express'],
    touch: [
      '<b>Home loan, ₹24,10,000.</b> If the rate is floating, your EMI or the months left can change.',
      '<b>Personal loan, ₹1,45,000.</b> Check whether its rate is fixed or floating.',
    ],
    sector: [
      '<b>Sensitive to rates:</b> banks and lenders (HDFC Bank, SBI, Bajaj Finance), real estate (DLF, Godrej Properties), cars (Maruti Suzuki).',
    ],
    steps: [
      'Ask your bank to raise the EMI rather than lengthen the loan. A longer loan means more interest in total.',
      'Compare home loan rates at other lenders and ask your bank to match one. Add up switching fees before moving.',
      'If the rate falls, check that your bank has passed it on to your loan.',
    ],
  ),
  NewsNote(
    id: 'oil',
    tag: 'Fuel and prices',
    title: 'When crude oil prices swing',
    mine: ['Your transport', 'Your food'],
    industries: ['Airlines', 'Paints', 'Tyres', 'Oil producers'],
    outlets: ['The Economic Times', 'Business Standard', 'Mint', 'The Hindu BusinessLine', 'Financial Express'],
    international: ['Reuters', 'Bloomberg', 'Financial Times'],
    touch: ['<b>Transport ₹4,200 and food ₹9,800 this month.</b> Fuel costs reach everyday prices with a delay.'],
    sector: [
      '<b>Costs go up:</b> airlines (InterGlobe Aviation), paints (Asian Paints, Berger Paints), tyres (MRF, Apollo Tyres), fuel retailers (Indian Oil, BPCL, HPCL).',
      '<b>May gain:</b> oil and gas producers (ONGC, Oil India).',
    ],
    steps: [
      'Watch transport and food spending first. That is where higher fuel costs show up.',
      'Check how much of your monthly limit is left before bigger purchases.',
      'Keep a small buffer in the month for price rises in fuel and groceries.',
    ],
  ),
  NewsNote(
    id: 'budget',
    tag: 'Tax and policy',
    title: 'When the Budget changes tax rules',
    mine: ['Your salary', 'Your EPF'],
    industries: ['Tax-saving options'],
    outlets: ['The Hindu', 'Mint', 'The Economic Times', 'Business Standard', 'The Indian Express'],
    touch: [
      '<b>Salary.</b> Changes to tax slabs can change your take-home pay.',
      '<b>EPF, ₹4,20,000.</b> Contributions are one of the usual places people look for tax savings.',
    ],
    options: [
      'EPF and PPF, life and health insurance premiums, NPS, and home loan interest and principal.',
      'Which of these count depends on the tax regime you pick and that year’s rules.',
    ],
    steps: [
      'Compare both tax regimes using your own income and deductions. The better one can change from year to year.',
      'List the deductions you can still claim, and keep proof for each.',
      'Check your next payslip for the effect on take-home pay. A chartered accountant can confirm what applies to you.',
    ],
  ),
];

/// Which spending categories a news theme can push up.
const newsTouches = <String, ({List<String> cats, String why})>{
  'oil': (cats: ['transport', 'food'], why: 'Oil price swings may raise this.'),
};
