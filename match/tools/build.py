"""Makes the picture reader (SigLIP 2 B/32, 256 px, Apache 2.0) from Google's published weights.
build.py <siglip2_b32_256.npz> <whole.onnx> <reader.onnx>"""
import numpy as np, onnx, sys
from onnx import helper as h, numpy_helper as nh, TensorProto as T
z=np.load(sys.argv[1]); g=lambda k:z['params/img/'+k]
nodes=[];inits=[];n=[0]
def C(a,name=None):
    n[0]+=1; name=name or f'c{n[0]}'; inits.append(nh.from_array(np.ascontiguousarray(a),name)); return name
def N(op,i,o=1,**k):
    n[0]+=1; outs=[f'{op}_{n[0]}_{j}' for j in range(o)]; nodes.append(h.make_node(op,i,outs,name=f'{op}_{n[0]}',**k)); return outs[0] if o==1 else outs
I=lambda *a:C(np.array(a,np.int64))
def ln(x,b,s): return N('LayerNormalization',[x,C(s),C(b)],axis=-1,epsilon=1e-6)
def dense(x,k,b): return N('Add',[N('MatMul',[x,C(k)]),C(b)])
def split(x,L=None): return N('Transpose',[N('Reshape',[x,I(0,-1,12,64)])],perm=[0,2,1,3])
def att(q,kv,p):
    r=lambda k:p(k+'/kernel').reshape(768,768)
    Q=split(dense(q,r('query'),p('query/bias').ravel())); K=split(dense(kv,r('key'),p('key/bias').ravel())); V=split(dense(kv,r('value'),p('value/bias').ravel()))
    w=N('Softmax',[N('Mul',[N('MatMul',[Q,N('Transpose',[K],perm=[0,1,3,2])]),C(np.float32(1/8))])],axis=-1)
    y=N('Reshape',[N('Transpose',[N('MatMul',[w,V])],perm=[0,2,1,3]),I(0,-1,768)])
    return dense(y,p('out/kernel').reshape(768,768),p('out/bias').ravel())
def mlp(x,p): return dense(N('Gelu',[dense(x,p('Dense_0/kernel'),p('Dense_0/bias'))],approximate='tanh'),p('Dense_1/kernel'),p('Dense_1/bias'))
x=N('Conv',['x',C(g('embedding/kernel').transpose(3,2,0,1)),C(g('embedding/bias'))],strides=[32,32],kernel_shape=[32,32])
x=N('Transpose',[N('Reshape',[x,I(0,768,-1)])],perm=[0,2,1]); x=N('Add',[x,C(g('pos_embedding'))])
E='Transformer/encoderblock/'
for b in range(12):
    p=lambda k,b=b:g(E+k)[b]
    y=ln(x,p('LayerNorm_0/bias'),p('LayerNorm_0/scale')); x=N('Add',[x,att(y,y,lambda k:p('MultiHeadDotProductAttention_0/'+k))])
    x=N('Add',[x,mlp(ln(x,p('LayerNorm_1/bias'),p('LayerNorm_1/scale')),lambda k:p('MlpBlock_0/'+k))])
x=ln(x,g('Transformer/encoder_norm/bias'),g('Transformer/encoder_norm/scale'))
nodes.append(h.make_node('Identity',[x],['tokens']))
M='MAPHead_0/'
bs=N('Shape',['x'],start=0,end=1); pr=N('Expand',[C(g(M+'probe')),N('Concat',[bs,I(1,768)],axis=0)])
y=att(pr,x,lambda k:g(M+'MultiHeadDotProductAttention_0/'+k))
y=N('Add',[y,mlp(ln(y,g(M+'LayerNorm_0/bias'),g(M+'LayerNorm_0/scale')),lambda k:g(M+'MlpBlock_0/'+k))])
nodes.append(h.make_node('Squeeze',[y,I(1)],['v']))
G=h.make_graph(nodes,'reader',[h.make_tensor_value_info('x',T.FLOAT,['n',3,256,256])],[h.make_tensor_value_info('v',T.FLOAT,['n',768]),h.make_tensor_value_info('tokens',T.FLOAT,['n',64,768])],inits)
m=h.make_model(G,opset_imports=[h.make_opsetid('',20)]); m.ir_version=9
onnx.checker.check_model(m); onnx.save(m,sys.argv[2])
from onnxruntime.quantization import quantize_dynamic,QuantType
quantize_dynamic(sys.argv[2],sys.argv[3],weight_type=QuantType.QInt8,per_channel=True,op_types_to_quantize=['MatMul'])
