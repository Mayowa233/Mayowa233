"""Finds how much each number says about whether two pictures show the same item, and where on the scale of 1 to 99 it belongs.
weigh.py <pairs> <out head.json> [numbers.json ...]: the numbers are what reader.js says about every test picture, so what's tuned here is what runs."""
import json, sys
import numpy as np
from scipy.optimize import minimize

def rows(N, kind):
    names = {p: i for i, p in enumerate(N)}
    return names, np.array([N[p][kind] if N[p][kind] is not None else np.full(len(next(v[kind] for v in N.values() if v[kind])), np.nan) for p in N], np.float32)

def main(pairs, head, *files):
    N = {}
    for f in files: N.update(json.load(open(f)))
    names, alone = rows(N, 'alone'); _, crop = rows(N, 'crop'); _, colour = rows(N, 'colours')
    def numbers(listed, frames):
        a = names.get(f'{listed}_l'); f = [names[x] for x in frames if x in names]
        if a is None or not f: return None
        c = colour[f] @ colour[a]; return np.c_[alone[f] @ alone[a], crop[f] @ crop[a], np.where(np.isnan(c), .8, c)]
    P = json.load(open(pairs)); D = [(k, kind, numbers(k, fr)) for k, kind, fr in P]; D = [d for d in D if d[2] is not None]
    part = {'right': 1, 'same': .5, 'other': 1, 'colour': 3}
    def best(w, x): return (x @ w[:3] - w[3]).max()
    def fit(keys):
        U = [(x, 1 if t == 'right' else -1, part[t]) for k, t, x in D if k in keys]
        def loss(w): return sum(c * np.logaddexp(0, -y * best(w, x)) for x, y, c in U) / len(U) + 2e-4 * (w[:3] ** 2).sum()
        return minimize(loss, [3, 2, 3, 5], method='Nelder-Mead', options=dict(maxiter=500, xatol=.01, fatol=1e-5)).x
    keys = sorted({k for k, *_ in D}); np.random.RandomState(1).shuffle(keys); S = {t: [] for t in part}
    for h in (0, 1):  # Tuned on one half, tried on the other.
        w = fit(set(keys[h::2])); [S[t].append(best(w, x)) for k, t, x in D if k not in set(keys[h::2])]
    S = {t: np.array(v) for t, v in S.items()}; w = fit(set(keys))
    low, mid = np.quantile(S['right'], .05), np.median(S['right']); wide = (mid - low) / np.log(.9 / .1)
    print({t: len(v) for t, v in S.items()}, 'weights', w.round(2), 'scale', round(low, 2), round(wide, 2))
    score = lambda x: 100 / (1 + np.exp(-(x - low) / wide))
    for t, v in S.items(): print(f'{t:7s} median {np.median(score(v)):3.0f}   75 or more {np.mean(score(v) >= 75):4.0%}   50 to 74 {np.mean((score(v) < 75) & (score(v) >= 50)):4.0%}   under 50 {np.mean(score(v) < 50):4.0%}')
    H = json.load(open(head)); H.update(weights=[round(float(x), 3) for x in w], scale=[round(float(low), 3), round(float(wide), 3)]); json.dump(H, open(head, 'w')); print(H)

if __name__ == '__main__': main(*sys.argv[1:])
