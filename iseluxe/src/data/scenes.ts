// Photos with a blank surface. `quad` is that surface's corners (TL, TR, BR, BL) in photo units.
type Pt = [number, number];
export interface Scene { photo?: string; w: number; h: number; art: [number, number]; quad: Pt[]; label: string; pad: number }

export const scenes: Record<string, Scene> = {
  billboard: { photo: 'billboard', w: 1000, h: 563, art: [480, 222], quad: [[523, 183], [1000, 114], [1000, 340], [523, 376]], label: 'Billboard', pad: 26 },
  van: { photo: 'van', w: 1000, h: 563, art: [352, 132], quad: [[284, 238], [636, 238], [636, 370], [284, 370]], label: 'Van', pad: 14 },
  poster: { photo: 'poster', w: 1000, h: 667, art: [235, 360], quad: [[516, 121], [751, 121], [751, 480], [516, 480]], label: 'Street poster', pad: 20 },
  tote: { photo: 'toteman', w: 1000, h: 1778, art: [440, 400], quad: [[130, 960], [612, 962], [580, 1370], [142, 1396]], label: 'Tote bag', pad: 10 },
  sign: { w: 1000, h: 563, art: [820, 250], quad: [[90, 120], [910, 120], [910, 370], [90, 370]], label: 'Shop sign', pad: 0 },
};

/** CSS matrix3d that maps a w×h box onto four corners. */
export function matrix(w: number, h: number, q: Pt[]) {
  const src: Pt[] = [[0, 0], [w, 0], [w, h], [0, h]];
  const A: number[][] = [];
  src.forEach(([x, y], i) => {
    const [u, v] = q[i];
    A.push([x, y, 1, 0, 0, 0, -u * x, -u * y, u], [0, 0, 0, x, y, 1, -v * x, -v * y, v]);
  });
  for (let i = 0; i < 8; i++) {
    let p = i;
    for (let r = i; r < 8; r++) if (Math.abs(A[r][i]) > Math.abs(A[p][i])) p = r;
    [A[i], A[p]] = [A[p], A[i]];
    for (let r = 0; r < 8; r++) if (r !== i) {
      const f = A[r][i] / A[i][i];
      for (let c = i; c < 9; c++) A[r][c] -= f * A[i][c];
    }
  }
  const [a, b, c, d, e, f, g, k] = A.map((row, i) => row[8] / row[i]);
  const n = (x: number) => +x.toFixed(8);
  return `matrix3d(${[a, d, 0, g, b, e, 0, k, 0, 0, 1, 0, c, f, 0, 1].map(n).join(',')})`;
}
