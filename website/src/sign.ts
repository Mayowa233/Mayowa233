/** Makes the letters on a shop's sign as large as the board allows. */
export function fitSign(board: HTMLElement) {
  const text = board.firstElementChild as HTMLElement, size = board.clientHeight * .5;
  if (!size) return;
  board.style.fontSize = `${size}px`;
  const room = board.clientWidth * .94, wide = text.scrollWidth;
  if (wide > room) board.style.fontSize = `${size * (room / wide) * .98}px`;
}
