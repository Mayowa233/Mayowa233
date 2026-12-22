export type Kind = 'print' | 'supply' | 'visit' | 'event';
export interface Service {
  slug: string; name: string; short: string; group: 'print' | 'supply'; kind: Kind;
  line: string; intro: string; covers: string[]; tell: string[];
  photo: string; alt: string;
}

export const services: Service[] = [
  {
    slug: 'digital-printing', name: 'General and digital printing', short: 'Digital printing', group: 'print', kind: 'print',
    line: 'Business cards, flyers, letterheads, brochures, stickers and more.',
    intro: 'Tell us what it is for and how many you need, and we will match the paper and finish to the job.',
    covers: ['Business cards', 'Flyers and handbills', 'Brochures and booklets', 'Letterheads and envelopes', 'Receipts and invoices', 'Stickers and labels', 'Calendars and jotters', 'Programmes and invitations'],
    tell: ['Quantity', 'Finished size', 'One side or two', 'Whether your artwork is ready'],
    photo: 'plotter', alt: 'A wide-format printer in a print studio',
  },
  {
    slug: 'branding', name: 'Branding', short: 'Branding', group: 'print', kind: 'print',
    line: 'One consistent look across your shop, staff, vehicles and stationery.',
    intro: 'We take your logo and colours and apply them the same way everywhere, so your shop, your shirts and your van look like one company.',
    covers: ['Logo artwork and clean-up', 'Colour and lettering choices', 'Stationery sets', 'Staff uniforms', 'Shop and office branding', 'Packaging and carrier bags', 'Event and campaign branding', 'Product labels'],
    tell: ['What your business does', 'Your logo, if you have one', 'Brands you like the look of', 'Where people will see it first'],
    photo: 'samples', alt: 'Paper samples and colour cards on a designer’s desk',
  },
  {
    slug: 'signage', name: 'Signage', short: 'Signage', group: 'print', kind: 'print',
    line: 'Shopfront signs, office signs, lightboxes and lettering.',
    intro: 'Send us a photo of your shopfront and rough measurements, and we will advise on size, lettering and lighting.',
    covers: ['Shopfront signs', 'Lit and unlit lettering', 'Lightboxes', 'Office and reception signs', 'Door and window graphics', 'Direction and safety signs', 'Pull-up stands', 'Plaques and nameplates'],
    tell: ['A photo of the spot', 'Width and height', 'Indoors or outdoors', 'Lit or unlit'],
    photo: 'poster', alt: 'A blank street sign waiting for its poster',
  },
  {
    slug: 'vehicle-branding', name: 'Vehicle and car branding', short: 'Vehicle branding', group: 'print', kind: 'print',
    line: 'Wraps, logos and lettering for cars, vans, buses and trucks.',
    intro: 'From a door logo to a full wrap, we plan the layout around windows, handles and panel gaps so your name stays readable.',
    covers: ['Full wraps', 'Half and partial wraps', 'Door logos and lettering', 'Delivery vans and buses', 'Trucks and trailers', 'Fleet branding', 'Campaign vehicles', 'Removing old branding'],
    tell: ['Make, model and year', 'Photos of all four sides', 'How many vehicles', 'Full, half or lettering only'],
    photo: 'wrapedge', alt: 'Gloved hands pulling white vinyl tight over a car panel',
  },
  {
    slug: 'large-format', name: 'Large formats, billboards and banners', short: 'Billboards and banners', group: 'print', kind: 'print',
    line: 'Flex banners, vinyl, backdrops and billboard skins.',
    intro: 'Tell us where it will hang and we will help you choose what to print it on.',
    covers: ['Billboard skins', 'Flex banners', 'Backdrops and step-and-repeat', 'Roll-up banners', 'Wall and window vinyl', 'Construction and hoarding wraps', 'Posters', 'Flags and feather banners'],
    tell: ['Width and height', 'Where it will hang', 'How long it stays up', 'If you need it installed'],
    photo: 'gantry', alt: 'Two blank billboards against a blue sky',
  },
  {
    slug: 'monogramming', name: 'Monogramming', short: 'Monogramming', group: 'print', kind: 'print',
    line: 'Names and logos embroidered on uniforms, caps, towels and gifts.',
    intro: 'We embroider names, initials and logos on work wear, school wear and gifts, with thread matched to your colours.',
    covers: ['Polo shirts and shirts', 'Caps', 'Work and corporate uniforms', 'School wear', 'Towels and robes', 'Aprons and overalls', 'Bags', 'Native wear and gifts'],
    tell: ['The item and quantity', 'Your logo or the names', 'Where it goes: chest, sleeve or back', 'If you are bringing your own garments'],
    photo: 'embroiderer', alt: 'A multi-needle embroidery machine stitching a logo',
  },
  {
    slug: 'garment-printing', name: 'Screen, heat transfer, sublimation and DTF', short: 'Screen, sublimation and DTF', group: 'print', kind: 'print',
    line: 'T-shirts, jerseys, uniforms and bags, printed with the method that suits your fabric.',
    intro: 'The right method depends on the fabric, the number of colours and how many you need, so we put all four side by side below.',
    covers: ['Event and campaign T-shirts', 'Football and sports jerseys', 'Company and team wear', 'Hoodies and sweatshirts', 'Tote bags', 'Aprons', 'Face caps', 'Mugs and hard goods'],
    tell: ['Fabric and colour of the garment', 'Quantity and sizes', 'Number of colours in the design', 'Front, back or both'],
    photo: 'heatpress', alt: 'A printer lining up a T-shirt under a heat press',
  },
  {
    slug: 'corporate-souvenirs', name: 'Corporate souvenirs', short: 'Corporate souvenirs', group: 'print', kind: 'print',
    line: 'Branded gifts for staff, clients, conferences and celebrations.',
    intro: 'Give us a headcount and a budget per person, and we will suggest gifts that fit both.',
    covers: ['Mugs and flasks', 'Pens and notebooks', 'Tote and gift bags', 'Caps and shirts', 'Umbrellas', 'Key holders', 'Hampers and gift sets', 'Awards and plaques'],
    tell: ['How many people', 'Budget per person', 'The occasion', 'The date you need them in hand'],
    photo: 'notebook', alt: 'A black notebook and silver pen on grey cloth',
  },
  {
    slug: 'technology', name: 'Technology products, phones and gadgets', short: 'Phones, gadgets and tech', group: 'supply', kind: 'supply',
    line: 'Phones, laptops, accessories and office technology, supplied to order.',
    intro: 'Send us a list, or just describe what you need it to do. We source, supply and distribute technology for homes, offices, schools and resellers.',
    covers: ['Smartphones and tablets', 'Laptops and desktops', 'Printers and scanners', 'Chargers and power banks', 'Headphones and speakers', 'Smart watches', 'TVs and displays', 'Networking equipment'],
    tell: ['Brand and model, or the job it must do', 'Quantity', 'Brand new or open to alternatives', 'Delivery area'],
    photo: 'store', alt: 'A gadget store with phones and tablets on wooden tables',
  },
  {
    slug: 'appliances', name: 'Home and office appliances', short: 'Home and office appliances', group: 'supply', kind: 'supply',
    line: 'Fridges, cookers, washing machines, air conditioners and more.',
    intro: 'Fitting out a kitchen, an office or a short-let? Give us the list and the space it has to fit, and we will come back with options.',
    covers: ['Fridges and freezers', 'Cookers and microwaves', 'Washing machines', 'Air conditioners and fans', 'Water dispensers', 'Televisions', 'Blenders and small appliances', 'Inverters and stabilisers'],
    tell: ['What you need and how many', 'The space it must fit', 'Your power supply', 'If you want it installed'],
    photo: 'kitchen', alt: 'A bright kitchen with a stainless steel fridge, cooker and microwave',
  },
  {
    slug: 'furniture', name: 'Furniture and essentials', short: 'Furniture and essentials', group: 'supply', kind: 'supply',
    line: 'Desks, chairs, sofas and everyday essentials for homes and offices.',
    intro: 'For a new office, a waiting room or a home. Send a photo or a rough sketch of the room with measurements, and we will suggest pieces that suit it.',
    covers: ['Office desks and chairs', 'Reception and waiting areas', 'Meeting tables', 'Sofas and lounge seating', 'Beds and wardrobes', 'Dining sets', 'Shelving and storage', 'Household and office essentials'],
    tell: ['Room size', 'How many people use it', 'Colours and materials you like', 'Delivery floor and access'],
    photo: 'openoffice', alt: 'An open-plan office with blue chairs and light wood desks',
  },
  {
    slug: 'installations', name: 'Installations and maintenance', short: 'Installation and maintenance', group: 'supply', kind: 'visit',
    line: 'Fitting, repairs and routine maintenance for signs, appliances and equipment.',
    intro: 'Tell us what needs installing or repairing and where it is, and we will arrange a visit.',
    covers: ['Sign and banner installation', 'Appliance installation', 'Air conditioner fitting and servicing', 'Equipment set-up', 'Furniture assembly', 'Repairs', 'Routine maintenance', 'Removal and replacement'],
    tell: ['What it is, with a photo', 'What is wrong, or what needs fitting', 'Your address or area', 'Days that suit you'],
    photo: 'technician', alt: 'A technician in blue overalls working on equipment',
  },
  {
    slug: 'events', name: 'Corporate and social events', short: 'Event planning', group: 'supply', kind: 'event',
    line: 'Conferences, launches, weddings and birthdays, planned and branded.',
    intro: 'We plan the event and print everything on it, so the backdrop, programmes and souvenirs all match. Start with a date and a guest count.',
    covers: ['Conferences and seminars', 'Product launches', 'Staff parties and awards', 'Weddings and introductions', 'Birthdays and anniversaries', 'Backdrops and stage branding', 'Souvenirs and gift bags', 'Programmes and invitations'],
    tell: ['The date, or a range', 'Number of guests', 'Venue, if you have one', 'What you want us to handle'],
    photo: 'drapes', alt: 'An outdoor venue with white drapes and set tables',
  },
];

export const byGroup = (g: Service['group']) => services.filter((s) => s.group === g);
export const find = (slug: string) => services.find((s) => s.slug === slug)!;
