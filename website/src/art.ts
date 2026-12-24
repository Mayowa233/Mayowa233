/** Drawings shared by the front page and the seller app. All of them are decoration. */

const TYRE = '#5D5775', LEGS = '#4B4569', VIOLET = '#6F60B5', SKIN = '#8A5636';

const logo = (x: number, y: number, k: number, front: string, back: string) =>
  `<g transform="translate(${x} ${y}) scale(${k})" fill="none" stroke-width="16.5">` +
  `<path stroke="${back}" d="M50 86V39a16.400 16.400 0 0 1 32.800 0V86"/>` +
  `<path stroke="${front}" d="M17.200 86V39a16.400 16.400 0 0 1 32.800 0V86"/></g>`;

const wheel = (x: number) =>
  `<g transform="translate(${x} 86)"><g class="wheel"><circle r="14" fill="#211E2C" stroke="${TYRE}" stroke-width="6"/>` +
  `<path d="M0-9V9M-9 0H9" stroke="#8A85A0" stroke-width="2" stroke-linecap="round"/></g></g>`;

/** The rider from the app, with turning wheels and the headlamp on. */
export const rider =
  `<svg class="rider" viewBox="0 0 118 104" fill="none" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">` +
  `<defs><linearGradient id="beam"><stop stop-color="#F7DFA6" stop-opacity=".42"/><stop offset="1" stop-color="#F7DFA6" stop-opacity="0"/></linearGradient></defs>` +
  `<path d="M92 47L190 58v36L92 53z" fill="url(#beam)"/>` + wheel(25) + wheel(97) +
  `<g class="bob"><path d="M97 86L85 50M25 86l17-13h22l14-16" stroke="#8A85A0" stroke-width="5"/>` +
  `<path d="M44 80h24" stroke="${TYRE}" stroke-width="9"/>` +
  `<path d="M58 61c4-9 22-11 28-4l3 8c-8 1-14 8-22 9H46l-6-9z" fill="#8F81D2"/>` +
  `<path d="M34 62h26" stroke="${TYRE}" stroke-width="8"/><path d="M85 50l-8-3" stroke="${TYRE}" stroke-width="5"/><circle cx="90" cy="50" r="4.500" fill="#F7DFA6"/>` +
  `<rect x="3" y="24" width="35" height="36" rx="5" fill="${VIOLET}"/><path d="M3 33h35" stroke="#5546A0" stroke-width="2.500"/>` +
  logo(10.5, 36, .2, '#EAE4FB', '#EAE4FB') +
  `<path d="M51 60l15 6-3 15h7" stroke="${LEGS}" stroke-width="8"/><path d="M50 57l6-24" stroke="#CF9A42" stroke-width="17"/>` +
  `<path d="M58 35l8 13h11" stroke="#B98431" stroke-width="7"/><circle cx="78" cy="48" r="3.600" fill="${SKIN}"/>` +
  `<path d="M62 21c0 5-3 7-7 7" stroke="${SKIN}" stroke-width="6"/>` +
  `<path d="M49 19a11.500 11.500 0 0 1 23-1l-1 5H56c-4 0-7-1-7-4z" fill="#DCD6EC"/><path d="M62 15h9.500l.500 5.500h-9z" fill="#5546A0"/></g></svg>`;

/** A packed order. */
export const packedBag =
  `<svg viewBox="0 0 56 64" fill="none" aria-hidden="true"><path d="M19 20v-6a9 9 0 0 1 18 0v6" stroke="#A98B5B" stroke-width="3"/>` +
  `<path d="M5 18h46l3 46H2z" fill="#F0E0C0"/><path d="M43 18h8l3 46h-8z" fill="#DCC697"/>${logo(11.5, 27, .26, VIOLET, '#3A3550')}</svg>`;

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
