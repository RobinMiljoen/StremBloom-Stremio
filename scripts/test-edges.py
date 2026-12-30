"""Static around a drawn cloud edge: the same picture 6 times with other noise, like video in motion.
Use: python3 scripts/test-edges.py shaders/anime-glow.glsl"""
import random,struct,subprocess,sys,statistics as st,time
W,H=640,360
def clean(x,y):
    e=320+20*((y//45)%2)
    return .72 if x<e else .95 if x<e+90 else .80
def frame(seed):
    r=random.Random(seed); b={}; o=[]
    for y in range(H):
        for x in range(W):
            k=(x//3,y//3)
            if k not in b: b[k]=r.gauss(0,1)
            e=320+20*((y//45)%2); d=min(abs(x-e),abs(x-e-90))
            amp=(4 if d<12 else 1)/255                 # compression noise sits around edges
            v=max(0,min(1,round((clean(x,y)+amp*b[k])*255)/255)); o.append(struct.pack('<4H',*[round(v*65535)]*3,65535))
    return b''.join(o)
F=[frame(i) for i in range(6)]
def run(sh,db=True):
    vf='format=rgba64le,setparams=range=pc:color_primaries=bt709:color_trc=iec61966-2-1:colorspace=gbr,libplacebo=colorspace=gbr:color_primaries=bt2020:color_trc=smpte2084:range=pc:format=rgba64le:dithering=none:peak_detect=0'+(':deband=1:deband_iterations=2:deband_threshold=16:deband_radius=16:deband_grain=0' if db else '')+(':custom_shader_path='+sh if sh else '')
    p=subprocess.run(['ffmpeg','-v','error','-init_hw_device','vulkan','-f','rawvideo','-pix_fmt','rgba64le','-s',f'{W}x{H}','-r','24','-i','-','-vf',vf,'-f','rawvideo','-pix_fmt','rgba64le','-'],input=b''.join(F),capture_output=True)
    if p.returncode: sys.exit(p.stderr.decode()[-1500:])
    n=W*H*4; a=struct.unpack(f'<{n*6}H',p.stdout); return lambda f,x,y:a[f*n+(y*W+x)*4]/655.35
def show(name,g):
    def static(xs): return st.mean(st.pstdev(g(f,x,y) for f in range(6)) for y in range(5,40,3) for x in xs)
    lev=lambda x:st.mean(g(f,x,y) for f in range(6) for y in range(5,40,3))
    print(f'{name:26} edge {static(range(309,331,2)):.2f}  cloud {static(range(345,390,4)):.2f}  sky {static(range(450,620,9)):.2f} | brightness {lev(200):.1f} {lev(365):.1f} {lev(550):.1f} | step {lev(326)-lev(313):.1f}')
if __name__=='__main__':
    show('no glow',run(None,False))
    for s in sys.argv[1:]: show(s.split('/')[-1],run(s))
