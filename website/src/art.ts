/** Drawings shared by the front page and the seller app. All of them are decoration. */

const INK = '#22202B', VIOLET = '#594C99', DOOR = '#8073BC', SKIN = '#7A4A2E';

const logo = (x: number, y: number, k: number, front: string, back: string) =>
  `<g transform="translate(${x} ${y}) scale(${k})" fill="none" stroke-width="16.5">` +
  `<path stroke="${back}" d="M50 86V39a16.400 16.400 0 0 1 32.800 0V86"/>` +
  `<path stroke="${front}" d="M17.200 86V39a16.400 16.400 0 0 1 32.800 0V86"/></g>`;

const wheel = (x: number) =>
  `<g transform="translate(${x} 86)"><g class="wheel"><circle r="14" fill="#fff" stroke="${INK}" stroke-width="6"/>` +
  `<path d="M0-9V9M-9 0H9" stroke="#A9A6B5" stroke-width="2" stroke-linecap="round"/></g></g>`;

/** The rider from the app, with turning wheels. */
export const rider =
  `<svg class="rider" viewBox="0 0 118 104" fill="none" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">` +
  wheel(25) + wheel(97) +
  `<g class="bob"><path d="M97 86L85 50M25 86l17-13h22l14-16" stroke="#66636F" stroke-width="5"/>` +
  `<path d="M44 80h24" stroke="${INK}" stroke-width="9"/>` +
  `<path d="M58 61c4-9 22-11 28-4l3 8c-8 1-14 8-22 9H46l-6-9z" fill="${DOOR}"/>` +
  `<path d="M34 62h26" stroke="${INK}" stroke-width="8"/><path d="M85 50l-8-3" stroke="${INK}" stroke-width="5"/>` +
  `<rect x="3" y="24" width="35" height="36" rx="5" fill="${VIOLET}"/><path d="M3 33h35" stroke="#473B82" stroke-width="2.500"/>` +
  logo(10.5, 36, .2, '#fff', '#fff') +
  `<path d="M51 60l15 6-3 15h7" stroke="${INK}" stroke-width="8"/><path d="M50 57l6-24" stroke="#D9A441" stroke-width="17"/>` +
  `<path d="M58 35l8 13h11" stroke="#C48F2F" stroke-width="7"/><circle cx="78" cy="48" r="3.600" fill="${SKIN}"/>` +
  `<path d="M62 21c0 5-3 7-7 7" stroke="${SKIN}" stroke-width="6"/>` +
  `<path d="M49 19a11.500 11.500 0 0 1 23-1l-1 5H56c-4 0-7-1-7-4z" fill="${INK}"/><path d="M62 15h9.500l.500 5.500h-9z" fill="#C9C1EC"/></g></svg>`;

/** A packed order. */
export const packedBag =
  `<svg viewBox="0 0 56 64" fill="none" aria-hidden="true"><path d="M19 20v-6a9 9 0 0 1 18 0v6" stroke="#A98B5B" stroke-width="3"/>` +
  `<path d="M5 18h46l3 46H2z" fill="#E9D3A9"/><path d="M43 18h8l3 46h-8z" fill="#D9BF8E"/>${logo(11.5, 27, .26, VIOLET, INK)}</svg>`;

/** What stands in the doorway for each kind of shop: the door, then the window. */
export const goods: Record<string, [string, string, string]> = {
  Shoes: ['slip-y3', 'runner', 'navy'],
  Clothes: ['hood-o', 'redtee', 'tealtee'],
  Bags: ['backpack', 'pink-purse', 'shoulderbag'],
  Gadgets: ['headphones', 'yellow-earbuds', 'game-controller'],
  Drinks: ['orange', 'carrot', 'greens'],
  Home: ['cushion', 'mug', 'cushion-w'],
  Accessories: ['hat', 'sunglasses', 'watch'],
};
export const kinds = Object.keys(goods);
