"""Turns the names of common things into numbers, once, so the program never needs the words part of the model. Uses Google's published weights."""
import json, os, sys
from multiprocessing import Pool
os.environ['OPENBLAS_NUM_THREADS'] = '1'
import numpy as np, sentencepiece
from things import OTHER, THINGS

weights, spelling, out = sys.argv[1:4]
z = np.load(weights); g = lambda k: z['params/txt/' + k]
sp = sentencepiece.SentencePieceProcessor(model_file=spelling)
E, P = g('Embed_0/embedding'), g('pos_embedding')
B = {k: g('Encoder_0/encoderblock/' + k) for k in ['LayerNorm_0/scale', 'LayerNorm_0/bias', 'LayerNorm_1/scale', 'LayerNorm_1/bias', 'MlpBlock_0/Dense_0/kernel', 'MlpBlock_0/Dense_0/bias', 'MlpBlock_0/Dense_1/kernel', 'MlpBlock_0/Dense_1/bias', *[f'MultiHeadDotProductAttention_0/{p}/{q}' for p in ('query', 'key', 'value', 'out') for q in ('kernel', 'bias')]]}

END = {k: g(k) for k in ('Encoder_0/encoder_norm/scale', 'Encoder_0/encoder_norm/bias', 'head/kernel', 'head/bias')}

def norm(x, s, b): return (x - x.mean(-1, keepdims=True)) / np.sqrt(x.var(-1, keepdims=True) + 1e-6) * s + b
def gelu(x): return .5 * x * (1 + np.tanh(np.sqrt(2 / np.pi) * (x + .044715 * x * x * x)))
def read(texts):
    ids = np.zeros((len(texts), 64), int)
    for n, t in enumerate(texts):
        t = sp.encode(t.lower())[:63] + [sp.eos_id()]; ids[n, :len(t)] = t
    x = E[ids] + P
    for n in range(12):
        b = lambda k: B[k][n]
        y = norm(x, b('LayerNorm_0/scale'), b('LayerNorm_0/bias')); A = 'MultiHeadDotProductAttention_0/'
        q, k, v = ((y @ b(f'{A}{p}/kernel').reshape(768, 768) + b(f'{A}{p}/bias').ravel()).reshape(len(y), 64, 12, 64).transpose(0, 2, 1, 3) for p in ('query', 'key', 'value'))
        w = q @ k.transpose(0, 1, 3, 2) / 8; w = np.exp(w - w.max(-1, keepdims=True)); w /= w.sum(-1, keepdims=True)
        x = x + (w @ v).transpose(0, 2, 1, 3).reshape(len(y), 64, 768) @ b(f'{A}out/kernel').reshape(768, 768) + b(f'{A}out/bias')
        y = norm(x, b('LayerNorm_1/scale'), b('LayerNorm_1/bias'))
        x = x + gelu(y @ b('MlpBlock_0/Dense_0/kernel') + b('MlpBlock_0/Dense_0/bias')) @ b('MlpBlock_0/Dense_1/kernel') + b('MlpBlock_0/Dense_1/bias')
    x = norm(x, END['Encoder_0/encoder_norm/scale'], END['Encoder_0/encoder_norm/bias'])[:, -1]
    x = x @ END['head/kernel'] + END['head/bias']
    return x / np.linalg.norm(x, axis=-1, keepdims=True)

def one(say, words):
    texts = [f'a photo of {say}', f'{say} for sale', *[f'a photo of {w}' for w in words[:6]]]
    v = read([t.replace('’', "'") for t in texts]).mean(0); return v / np.linalg.norm(v)
with Pool(4) as pool: rows = pool.starmap(one, [(t['say'], t['words']) for t in THINGS] + [(o, []) for o in OTHER], chunksize=4)
v = np.array(rows, np.float32)
json.dump(dict(scale=float(np.exp(z['params/t'][0])), bias=float(z['params/b'][0]), things=THINGS, others=len(OTHER), size=v.shape[1]), open(out + '.json', 'w'), ensure_ascii=False)
v.astype('<f4').tofile(out + '.bin'); print(v.shape)
