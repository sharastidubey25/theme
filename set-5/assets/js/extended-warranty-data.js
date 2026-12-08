/* FixPapa · Set 5 · Extended Hardware Warranty plans (extended-warranty.html).
   ─────────────────────────────────────────────────────────────────────────────
   EDIT THIS FILE to change, add, remove or re-price plans. No other code changes are needed.

   devices    – the devices plans are sold for (id, label, icon from the page's SVG sprite). With one device the page
                shows a "<label> only" pill instead of a device switch.
   note       – short line under the plans (e.g. Apple pricing). '' for none.
   diagnosis  – the paid check every laptop needs before a plan can be bought:
                price (₹), gst ('included' | fixed ₹ number | leave out = GST % on top), name, text.
   plans      – shown left to right in this order. Per plan:
     id          unique slug, used in links (extended-warranty.html?buy=12m&device=laptop)
     name        plan name shown on the card, e.g. '12 Months'
     months      warranty length in months (sets the "covered till" date)
     covers      number of hardware covers (claims) in the plan
     tagline     one short line under the name
     badge       optional ribbon text ('' for none)
     style       '' (white card) | 'featured' (orange border) | 'dark' (navy premium card)
     prices      price per device id, in ₹. Leave a device out = plan not offered for it.
     mrp         optional "was" price per device id (struck through, % off is worked out)
     gst         'included' (price already includes the GST % below) | a number = fixed ₹ GST added on top |
                 leave out = GST % added on top
     highlights  3 key lines with an icon (short HTML allowed, e.g. <b>)
     covered     what the plan covers (tick list)
     notCovered  what it doesn't cover (cross list, keep short)
     active      false hides the plan without deleting it
   gst          – GST % (split equally into CGST + SGST).
   eligibility  – the "Who can buy" lines on the page.

   Live data: define window.FPWarrantyApi.plans() (returns the same shape) before extended-warranty.js loads. */
window.FPWarrantyPlans = {
  gst: 18,
  devices: [
    { id: 'laptop', label: 'Windows laptops', icon: 'i-laptop' },
  ],
  note: 'Extended warranty is for Windows laptops. Apple MacBooks have separate warranty pricing, call <a href="tel:+918696544448">+91 86965 44448</a> for a quote.',
  diagnosis: {
    name: 'Laptop diagnosis', price: 499, gst: 'included',
    text: 'A FixPapa engineer checks your laptop before cover can start. Laptops that pass can buy a plan.',
  },
  plans: [
    {
      id: '6m', name: '6 Months', months: 6, covers: 1, tagline: 'Half a year of hardware cover.', badge: '', style: '',
      prices: { laptop: 1499 }, gst: 'included',
      highlights: [
        { icon: 'i-shield', text: '<b>1</b> hardware cover' },
        { icon: 'i-calendar', text: '<b>6 months</b> of cover' },
        { icon: 'i-truck', text: 'Doorstep pickup and drop' },
      ],
      covered: ['Motherboard, RAM and storage failures', 'Display and keyboard failures', 'Power supply and charging faults', 'Genuine or certified parts'],
      notCovered: ['Laptop breakage or physical damage', 'Burn or liquid damage', 'Software issues and viruses'],
      active: true,
    },
    {
      id: '12m', name: '12 Months', months: 12, covers: 2, tagline: 'A full year of cover with the best value.', badge: 'Best value', style: 'dark',
      prices: { laptop: 2899 }, gst: 100,
      highlights: [
        { icon: 'i-shield', text: '<b>2</b> hardware covers' },
        { icon: 'i-calendar', text: '<b>12 months</b> of cover' },
        { icon: 'i-truck', text: 'Doorstep pickup and drop' },
      ],
      covered: ['Everything in 6 Months', 'Battery and charging port faults', 'Priority claim support'],
      notCovered: ['Laptop breakage or physical damage', 'Burn or liquid damage', 'Software issues and viruses'],
      active: true,
    },
  ],
  eligibility: [
    'Windows laptop (Apple MacBooks have separate pricing)',
    'Passes the ₹499 FixPapa diagnosis before you buy',
    'In working condition, with no known faults',
    'No breakage, burn or liquid damage',
  ],
};
