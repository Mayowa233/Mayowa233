"""Makes the item finder (U²-Net small, Apache 2.0) accept any size and give one answer. finder.py <u2netp.onnx> <finder.onnx>"""
import sys, onnx
m = onnx.load(sys.argv[1]); g = m.graph
while len(g.output) > 1: g.output.pop()
for side in (g.input[0], g.output[0]):
    for d, n in zip(side.type.tensor_type.shape.dim[2:], 'hw'): d.ClearField('dim_value'); d.dim_param = n
onnx.save(m, sys.argv[2])
