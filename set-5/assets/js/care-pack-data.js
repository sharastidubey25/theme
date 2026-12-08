/* FixPapa · Set 5 · Care Pack packages (care-pack.html).
   ─────────────────────────────────────────────────────────────────────────────
   EDIT THIS FILE to add, remove, rename or re-price packs. No other code changes are needed.

   devices  – the devices packs are sold for (id, label, icon from the page's SVG sprite). With one device the page shows
              a "<label> only" pill instead of a device switch.
   note     – short line under the packs (e.g. Apple pricing). '' for none.
   packs    – shown left to right in this order. Per pack:
     id         unique slug, used in links (care-pack.html?buy=plus&device=laptop)
     name       pack name
     tagline    one short line under the name
     badge      optional ribbon text ('' for none)
     style      '' (white card) | 'featured' (orange border, highlighted) | 'dark' (navy premium card)
     months     validity in months (sets the expiry date)
     validity   optional text shown instead of "<months> months", e.g. '13 months (12 + 1 free)'
     visits     doorstep service visits included (shown on the bought pack as "visits left")
     remote     remote support sessions included
     prices     price per device id, in ₹. Leave a device out = pack not offered for it.
     mrp        optional "was" price per device id (shown struck through)
     gst        how GST applies to the price: 'included' (price already includes the GST % below, the bill shows the
                CGST / SGST inside it) | a number = fixed ₹ GST added on top | leave out = GST % added on top
     highlights 3 key lines with an icon
     features   tick list ('Everything in Plus' style lines are fine)
     active     false hides the pack without deleting it
   gst      – GST % (split equally into CGST + SGST).

   Live data: define window.FPCarePackApi.packs() (returns the same shape) before care-pack.js loads. */
window.FPCarePacks = {
  gst: 18,
  devices: [
    { id: 'laptop', label: 'Windows laptops', icon: 'i-laptop' },
  ],
  note: 'Care Pack is for Windows laptops. Apple MacBooks have separate pricing, call <a href="tel:+918696544448">+91 86965 44448</a> for a quote.',
  packs: [
    {
      id: 'essential', name: 'Essential', tagline: 'The basics, done right.', badge: '', style: '', months: 6,
      visits: 2, remote: 1, gst: 'included',
      prices: { laptop: 1499 },
      highlights: [
        { icon: 'i-wrench', text: '<b>2</b> service visits' },
        { icon: 'i-headset', text: '<b>1</b> remote support session' },
        { icon: 'i-calendar', text: 'Valid for <b>6 months</b>' },
      ],
      features: ['Deep cleaning and dust removal', 'Full health check with report', 'Software and driver tune-up'],
      active: true,
    },
    {
      id: 'plus', name: 'Plus', tagline: 'Everyday care for a laptop you rely on.', badge: 'Most popular', style: 'featured', months: 12,
      visits: 5, remote: 2, gst: 'included',
      prices: { laptop: 2499 },
      highlights: [
        { icon: 'i-wrench', text: '<b>5</b> service visits' },
        { icon: 'i-headset', text: '<b>2</b> remote support sessions' },
        { icon: 'i-calendar', text: 'Valid for <b>12 months</b>' },
      ],
      features: ['Everything in Essential', 'Free pickup and drop for repairs', 'No labour charge on repairs'],
      active: true,
    },
    {
      id: 'premium', name: 'Premium', tagline: 'Complete care, nothing to think about.', badge: '1 month free', style: 'dark', months: 13,
      validity: '13 months (12 + 1 free)', visits: 10, remote: 5, gst: 'included',
      prices: { laptop: 4999 },
      highlights: [
        { icon: 'i-wrench', text: '<b>10</b> service visits' },
        { icon: 'i-headset', text: '<b>5</b> remote support sessions' },
        { icon: 'i-calendar', text: 'Valid for <b>13 months</b> (12 + 1 free)' },
      ],
      features: ['Everything in Plus', 'Priority engineer visits', 'Data backup assistance'],
      active: true,
    },
  ],
};
