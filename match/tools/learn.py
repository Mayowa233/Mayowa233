"""Learns which differences between pictures matter: the same item from another side, or another item. Reads the pictures' numbers that train.py saved."""
import json, pickle, sys
import numpy as np
X = [v / np.linalg.norm(v, axis=-1, keepdims=True) for v in pickle.load(open(sys.argv[1], 'rb')).values()]
to, mix = int(sys.argv[3]) if len(sys.argv) > 3 else 64, .6
mean = np.concatenate(X).mean(0); W = np.concatenate([x - x.mean(0) for x in X]); within = W.T @ W / (len(W) - len(X))
C = np.array([x.mean(0) for x in X]) - mean; between = C.T @ C / len(C)
S = within * (1 - mix) + mix * np.eye(len(within)) * np.trace(within) / len(within)
e, U = np.linalg.eigh(S); H = U @ np.diag(e ** -.5) @ U.T
_, V = np.linalg.eigh(H @ between @ H); A = H @ V[:, ::-1][:, :to]
np.concatenate([A.ravel(), mean]).astype('<f4').tofile(sys.argv[2] + '.bin')
json.dump({'from': len(mean), 'to': to}, open(sys.argv[2] + '.json', 'w')); print(len(X), 'items', A.shape)
