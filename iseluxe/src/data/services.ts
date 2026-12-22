export type Kind = 'print' | 'supply' | 'visit' | 'event';
export interface Service {
  slug: string; name: string; short: string; group: 'print' | 'supply'; kind: Kind;
  line: string; intro: string; covers: string[]; tell: string[];
  tips: { t: string; d: string }[];
  photo: string; alt: string; photo2: string; alt2: string;
  scene?: 'billboard' | 'van' | 'poster' | 'tote' | 'sign';
}

export const services: Service[] = [
  {
    slug: 'digital-printing', name: 'General and digital printing', short: 'Digital printing', group: 'print', kind: 'print',
    line: 'Cards, flyers, letterheads, brochures and the paper your business runs on.',
    intro: 'The everyday print that has to look right in someone’s hand. Tell us what it is for and how many you need, and we will match the paper and finish to the job.',
    covers: ['Business cards', 'Flyers and handbills', 'Brochures and booklets', 'Letterheads and envelopes', 'Receipts and invoices', 'Stickers and labels', 'Calendars and jotters', 'Programmes and invitations'],
    tell: ['Quantity', 'Finished size', 'One side or two', 'Whether your artwork is ready'],
    tips: [
      { t: 'Send the PDF, not a screenshot', d: 'WhatsApp squeezes pictures. Attach artwork as a document so it reaches us at full quality.' },
      { t: 'Leave 3 mm around the edge', d: 'If colour runs to the edge of the page, extend it 3 mm past the cut line so trimming never leaves a white sliver.' },
      { t: 'Check the phone number twice', d: 'It is the most common mistake on printed cards. Read it aloud from the proof before you approve.' },
    ],
    photo: 'press', alt: 'A digital press laying down a sheet of colourful illustrated posters', photo2: 'swatches', alt2: 'Fanned colour swatches used to match printed colour',
  },
  {
    slug: 'branding', name: 'Branding', short: 'Branding', group: 'print', kind: 'print',
    line: 'One look carried across your shop, staff, vehicles and paper.',
    intro: 'Branding is what people recognise before they read your name. We take your logo and colours and apply them the same way everywhere, so your shop, your shirts and your van look like one company.',
    covers: ['Logo artwork and clean-up', 'Colour and lettering choices', 'Stationery sets', 'Staff uniforms', 'Shop and office branding', 'Packaging and carrier bags', 'Event and campaign branding', 'Product labels'],
    tell: ['What your business does', 'Your logo, if you have one', 'Brands you like the look of', 'Where people will see it first'],
    tips: [
      { t: 'Start with where you are seen', d: 'If customers meet you on the road, put the money into the vehicle first. If they walk in, start with the sign.' },
      { t: 'Two colours go far', d: 'Two strong colours are easier to remember, and easier to repeat on cloth, vinyl and paper.' },
      { t: 'Keep the original file', d: 'A logo saved as AI, EPS, SVG or PDF can grow to billboard size. A JPEG from a chat usually cannot.' },
    ],
    photo: 'stationery', alt: 'Black notebook, white pen and paper clips laid out on an orange desk', photo2: 'samples', alt2: 'Paper samples and colour cards spread across a designer’s desk', scene: 'tote',
  },
  {
    slug: 'signage', name: 'Signage', short: 'Signage', group: 'print', kind: 'print',
    line: 'Shopfronts, office signs and lettering people can read from the road.',
    intro: 'A good sign answers one question from across the street: is this the place? Send us a photo of your shopfront and rough measurements, and we will advise on size, lettering and lighting.',
    covers: ['Shopfront signs', 'Lit and unlit lettering', 'Lightboxes', 'Office and reception signs', 'Door and window graphics', 'Direction and safety signs', 'Pull-up stands', 'Plaques and nameplates'],
    tell: ['A photo of the spot', 'Width and height', 'Indoors or outdoors', 'Lit or unlit'],
    tips: [
      { t: 'Letter height decides distance', d: 'As a rough guide, every 10 cm of letter height gives about 30 metres of comfortable reading.' },
      { t: 'Short names win', d: 'Put the name first and large. Services and phone numbers can go smaller underneath.' },
      { t: 'Ask about permits early', d: 'Outdoor signs in Lagos can need approval from the state signage agency. Factor that into your opening date.' },
    ],
    photo: 'computervillage', alt: 'A busy Lagos street lined with shop signs and umbrellas', photo2: 'poster', alt2: 'A blank street poster stand on a sunny pavement', scene: 'sign',
  },
  {
    slug: 'vehicle-branding', name: 'Vehicle and car branding', short: 'Vehicle branding', group: 'print', kind: 'print',
    line: 'Cars, vans, buses and trucks that advertise in every go-slow.',
    intro: 'A branded vehicle is seen by everyone stuck beside it. From a door logo to a full wrap, we plan the layout around windows, handles and panel gaps so your name stays readable.',
    covers: ['Full wraps', 'Half and partial wraps', 'Door logos and lettering', 'Delivery vans and buses', 'Trucks and trailers', 'Fleet branding', 'Campaign vehicles', 'Removing old branding'],
    tell: ['Make, model and year', 'Photos of all four sides', 'How many vehicles', 'Full, half or lettering only'],
    tips: [
      { t: 'The back sells hardest', d: 'Drivers behind you read for longest. Put your phone number there, large.' },
      { t: 'Bring it in clean', d: 'Vinyl needs a clean, dry, wax-free surface to hold at the edges.' },
      { t: 'Vinyl is not permanent', d: 'A wrap can come off when you sell or rebrand, so it suits leased and company vehicles.' },
    ],
    photo: 'wrap', alt: 'A technician smoothing white vinyl over the bonnet of a car', photo2: 'wrapedge', alt2: 'Gloved hands pulling vinyl tight over the edge of a car panel', scene: 'van',
  },
  {
    slug: 'large-format', name: 'Large formats, billboards and banners', short: 'Billboards and banners', group: 'print', kind: 'print',
    line: 'Flex, vinyl and billboard skins, from a shop banner to a gantry.',
    intro: 'Big print has different rules: fewer words, larger letters and material that survives sun and rain. Tell us where it will hang and we will help you choose what to print it on.',
    covers: ['Billboard skins', 'Flex banners', 'Backdrops and step-and-repeat', 'Roll-up banners', 'Wall and window vinyl', 'Construction and hoarding wraps', 'Posters', 'Flags and feather banners'],
    tell: ['Width and height', 'Where it will hang', 'How long it stays up', 'If you need it installed'],
    tips: [
      { t: 'Seven words or fewer', d: 'A driver has a few seconds. One message, one picture and one way to reach you is enough.' },
      { t: 'Big does not need 300 dpi', d: 'A billboard seen from 30 metres prints well at far lower resolution than a flyer. Our artwork checker will tell you.' },
      { t: 'Mind the eyelets', d: 'Keep words at least 10 cm from the edge, where ropes and rings go.' },
    ],
    photo: 'roll', alt: 'A large roll of red printed vinyl coming off a wide-format printer', photo2: 'plotter', alt2: 'A wide-format printer in a print studio', scene: 'billboard',
  },
  {
    slug: 'monogramming', name: 'Monogramming', short: 'Monogramming', group: 'print', kind: 'print',
    line: 'Names and logos stitched into uniforms, caps, towels and gifts.',
    intro: 'Stitching outlasts the wash. We embroider names, initials and logos on work wear, school wear and gifts, with thread matched to your colours.',
    covers: ['Polo shirts and shirts', 'Caps', 'Work and corporate uniforms', 'School wear', 'Towels and robes', 'Aprons and overalls', 'Bags', 'Native wear and gifts'],
    tell: ['The item and quantity', 'Your logo or the names', 'Where it goes: chest, sleeve or back', 'If you are bringing your own garments'],
    tips: [
      { t: 'Small letters fill in', d: 'Lettering under about 5 mm tall loses its shape in thread. Go bigger or drop the small print.' },
      { t: 'Names need a list', d: 'For individual names, type them in one message with the size beside each. It prevents mix-ups.' },
      { t: 'Heavier cloth holds better', d: 'Piqué, twill and cotton drill take dense logos well. Very thin fabric can pucker.' },
    ],
    photo: 'embroidery', alt: 'A multi-needle embroidery machine stitching in a workshop', photo2: 'threads', alt2: 'Rows of coloured thread spools on an embroidery machine',
  },
  {
    slug: 'garment-printing', name: 'Screen, heat transfer, sublimation and DTF', short: 'Screen, sublimation and DTF', group: 'print', kind: 'print',
    line: 'Four ways to print on cloth, and honest advice on which fits yours.',
    intro: 'T-shirts, jerseys, aprons and bags, from a single shirt to a full campaign. The right method depends on the fabric, the number of colours and how many you need, so we put all four side by side below.',
    covers: ['Event and campaign T-shirts', 'Football and sports jerseys', 'Company and team wear', 'Hoodies and sweatshirts', 'Tote bags', 'Aprons', 'Face caps', 'Mugs and hard goods'],
    tell: ['Fabric and colour of the garment', 'Quantity and sizes', 'Number of colours in the design', 'Front, back or both'],
    tips: [
      { t: 'Fabric first', d: 'Sublimation only works on light polyester. For cotton, choose screen, heat transfer or DTF.' },
      { t: 'Wash inside out', d: 'Cold wash, inside out, and never iron straight onto the print. It will last far longer.' },
      { t: 'Send sizes as a count', d: 'For example: M 20, L 35, XL 15. It saves a round of questions.' },
    ],
    photo: 'screen', alt: 'A printer pulling yellow ink across a screen-printing frame', photo2: 'heatpress', alt2: 'A printer lining up a T-shirt under a heat press', scene: 'tote',
  },
  {
    slug: 'corporate-souvenirs', name: 'Corporate souvenirs', short: 'Corporate souvenirs', group: 'print', kind: 'print',
    line: 'Branded gifts people keep on the desk instead of in the drawer.',
    intro: 'For staff, clients, conferences, weddings and end of year. Give us a headcount and a budget per person, and we will suggest gifts that fit both.',
    covers: ['Mugs and flasks', 'Pens and notebooks', 'Tote and gift bags', 'Caps and shirts', 'Umbrellas', 'Key holders', 'Hampers and gift sets', 'Awards and plaques'],
    tell: ['How many people', 'Budget per person', 'The occasion', 'The date you need them in hand'],
    tips: [
      { t: 'Useful beats fancy', d: 'An umbrella in July or a flask that keeps water cold gets used, and gets seen.' },
      { t: 'December fills early', d: 'End-of-year gifts are everyone’s deadline at once. Start the conversation as soon as you have a headcount.' },
      { t: 'Keep the logo modest', d: 'People use gifts that look like gifts. A small, well-placed logo travels further.' },
    ],
    photo: 'notebook', alt: 'A black notebook and silver pen on grey cloth', photo2: 'toteman', alt2: 'A man holding up a plain canvas tote bag', scene: 'tote',
  },
  {
    slug: 'technology', name: 'Technology products, phones and gadgets', short: 'Phones, gadgets and tech', group: 'supply', kind: 'supply',
    line: 'Phones, laptops, accessories and office technology, supplied to order.',
    intro: 'Send us a list, or just describe what you need it to do. We source, supply and distribute technology for homes, offices, schools and resellers.',
    covers: ['Smartphones and tablets', 'Laptops and desktops', 'Printers and scanners', 'Chargers and power banks', 'Headphones and speakers', 'Smart watches', 'TVs and displays', 'Networking equipment'],
    tell: ['Brand and model, or the job it must do', 'Quantity', 'Brand new or open to alternatives', 'Delivery area'],
    tips: [
      { t: 'Give us the model number', d: 'Two phones with the same name can differ in storage, RAM and network bands.' },
      { t: 'Ask about warranty', d: 'Cover differs by brand and seller. Ask for the terms in writing with your quote.' },
      { t: 'Buying for staff?', d: 'Send one list for everyone. A single order is easier to price, deliver and track.' },
    ],
    photo: 'phone', alt: 'A smartphone on a charging stand', photo2: 'store', alt2: 'A gadget store with phones and tablets displayed on wooden tables',
  },
  {
    slug: 'appliances', name: 'Home and office appliances', short: 'Home and office appliances', group: 'supply', kind: 'supply',
    line: 'Fridges, cookers, washing machines, air conditioners and more.',
    intro: 'Fitting out a kitchen, an office or a short-let? Give us the list and the space it has to fit, and we will come back with options.',
    covers: ['Fridges and freezers', 'Cookers and microwaves', 'Washing machines', 'Air conditioners and fans', 'Water dispensers', 'Televisions', 'Blenders and small appliances', 'Inverters and stabilisers'],
    tell: ['What you need and how many', 'The space it must fit', 'Your power supply', 'If you want it installed'],
    tips: [
      { t: 'Measure the door too', d: 'A fridge that fits the kitchen still has to pass the entrance and the staircase.' },
      { t: 'Plan for the generator', d: 'Tell us what you run on. Inverter models draw less and start more gently.' },
      { t: 'Let the fridge stand', d: 'After delivery, leave it upright for a few hours before you switch it on.' },
    ],
    photo: 'kitchen', alt: 'A bright kitchen with a stainless steel fridge, cooker and microwave', photo2: 'fridge', alt2: 'A steel fridge at the edge of an open-plan kitchen',
  },
  {
    slug: 'furniture', name: 'Furniture and essentials', short: 'Furniture and essentials', group: 'supply', kind: 'supply',
    line: 'Desks, chairs, sofas and the everyday things that finish a room.',
    intro: 'For a new office, a waiting room or a home. Send a photo or a rough sketch of the room with measurements, and we will suggest pieces that suit it.',
    covers: ['Office desks and chairs', 'Reception and waiting areas', 'Meeting tables', 'Sofas and lounge seating', 'Beds and wardrobes', 'Dining sets', 'Shelving and storage', 'Household and office essentials'],
    tell: ['Room size', 'How many people use it', 'Colours and materials you like', 'Delivery floor and access'],
    tips: [
      { t: 'Leave room to push back', d: 'Allow about 90 cm behind a desk chair so people can stand up and walk past.' },
      { t: 'Spend on the chair', d: 'Staff sit for hours. A better chair matters more than a bigger desk.' },
      { t: 'Match your brand', d: 'We print and brand too, so your wall, reception desk and signage can share a colour.' },
    ],
    photo: 'office', alt: 'A small office with orange leather chairs and a wooden desk', photo2: 'openoffice', alt2: 'An open-plan office with blue chairs and light wood desks',
  },
  {
    slug: 'installations', name: 'Installations and maintenance', short: 'Installation and maintenance', group: 'supply', kind: 'visit',
    line: 'We put it in, keep it running and come back when it needs care.',
    intro: 'Signs, appliances and equipment only earn their keep when they are fitted properly. Tell us what needs installing or repairing and where it is, and we will arrange a visit.',
    covers: ['Sign and banner installation', 'Appliance installation', 'Air conditioner fitting and servicing', 'Equipment set-up', 'Furniture assembly', 'Repairs', 'Routine maintenance', 'Removal and replacement'],
    tell: ['What it is, with a photo', 'What is wrong, or what needs fitting', 'Your address or area', 'Days that suit you'],
    tips: [
      { t: 'Send a short video', d: 'Ten seconds of the noise, leak or error light tells a technician more than a paragraph.' },
      { t: 'Service before the heat', d: 'Clean air conditioner filters and coils cool faster and use less power.' },
      { t: 'Clear the space', d: 'Move furniture and make sure there is power nearby before the visit. It shortens the job.' },
    ],
    photo: 'technician', alt: 'A technician in blue overalls working on equipment', photo2: 'acrepair', alt2: 'Hands repairing the coil of an air conditioner',
  },
  {
    slug: 'events', name: 'Corporate and social events', short: 'Event planning', group: 'supply', kind: 'event',
    line: 'Conferences, launches, weddings and birthdays, planned and branded.',
    intro: 'We plan the event and print everything on it, so the backdrop, programmes and souvenirs match without you chasing five vendors. Start with a date and a guest count.',
    covers: ['Conferences and seminars', 'Product launches', 'Staff parties and awards', 'Weddings and introductions', 'Birthdays and anniversaries', 'Backdrops and stage branding', 'Souvenirs and gift bags', 'Programmes and invitations'],
    tell: ['The date, or a range', 'Number of guests', 'Venue, if you have one', 'What you want us to handle'],
    tips: [
      { t: 'Fix the guest count first', d: 'Venue, seating, food and souvenirs all follow from that one number.' },
      { t: 'Print last, design first', d: 'Agree the look early and hold final printing until names and times are confirmed.' },
      { t: 'Name one decision maker', d: 'One person who can say yes keeps every vendor moving on the day.' },
    ],
    photo: 'candles', alt: 'A candlelit reception table with flowers in Lagos', photo2: 'conference', alt2: 'Guests listening to a speaker at a conference',
  },
];

export const byGroup = (g: Service['group']) => services.filter((s) => s.group === g);
export const find = (slug: string) => services.find((s) => s.slug === slug)!;
