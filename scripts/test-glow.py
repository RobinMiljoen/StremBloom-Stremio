"""Shows how bright test patches are, in nits, without and with shaders/anime-glow.glsl.
Needs ffmpeg with libplacebo and a Vulkan graphics card. Opens no window.
Exit code 1 if dark tones or colours change, white does not get brighter,
or small differences (grain) get more than 2 times stronger."""
import math
import pathlib
import struct
import subprocess
import sys

sh = str(pathlib.Path(__file__).resolve().parent.parent / 'shaders/anime-glow.glsl')
cols=[(g,g,g) for g in(0,.25,.5,.55,.6,.65,.7,.75,.8,.85,.9,.95,1)]+[(1,0,0),(0,1,0),(0,0,1),(1,.5,0),(1,.8,.6),(.2,.4,1),(.5,0,0),(0,0,.5)]
W=64
row=b''.join(struct.pack('<4H',*[round(c*65535) for c in x],65535)*W for x in cols)
src=row*64; w=W*len(cols)
def run(extra):
    vf='format=rgba64le,setparams=range=pc:color_primaries=bt709:color_trc=iec61966-2-1:colorspace=gbr,libplacebo=colorspace=gbr:color_primaries=bt2020:color_trc=smpte2084:range=pc:format=rgba64le:dithering=none:peak_detect=0'+extra
    p=subprocess.run(['ffmpeg','-v','warning','-init_hw_device','vulkan','-f','rawvideo','-pix_fmt','rgba64le','-s',f'{w}x64','-i','-','-vf',vf,'-f','rawvideo','-pix_fmt','rgba64le','-'],input=src,capture_output=True)
    if p.returncode or p.stderr: sys.exit(p.stderr.decode()[-1500:])
    o=p.stdout; r=[]
    for i in range(len(cols)):
        off=(32*w+i*W+32)*8; r.append([pq(v/65535) for v in struct.unpack('<3H',o[off:off+6])])
    return r
def pq(e):
    q=e**(32/2523); return 10000*(max(q-.8359375,0)/(18.8515625-18.6875*q))**(16384/2610)
a=run(''); b=run(':custom_shader_path='+sh)
ok = True
for c, x, y in zip(cols, a, b):
    share = lambda t: [v / max(max(t), 1e-9) for v in t]
    kept = all(abs(p - q) < .01 for p, q in zip(share(x), share(y)))
    dark = max(x) <= 60  # 30% of normal white, where the glow starts
    good = kept and (abs(max(x) - max(y)) < .5 if dark else max(y) >= max(x) - .5)
    ok = ok and good
    print(c, 'before', [round(v, 1) for v in x], 'after', [round(v, 1) for v in y], 'good' if good else 'WRONG')
grays = [(max(x), max(y)) for c, x, y in zip(cols, a, b) if c[0] == c[1] == c[2] and c[0]]
grain = max(math.log(r[1] / q[1]) / math.log(r[0] / q[0]) for q, r in zip(grays, grays[1:]))
print('small differences at most', round(grain, 2), 'times stronger')
ok = ok and grain < 2
for c in [(1, 0, 0), (0, 1, 0), (0, 0, 1)]:  # a full colour glows as much as white
    i = cols.index(c)
    gain = max(b[i]) / max(a[i])
    print(c, 'gets', round(gain, 2), 'times brighter')
    ok = ok and abs(gain - 400 / 203) < .05
white = max(b[cols.index((1, 1, 1))])
ok = ok and 390 < white < 410
print('white:', round(white), 'nits,', 'all good' if ok else 'something is WRONG')
sys.exit(not ok)
