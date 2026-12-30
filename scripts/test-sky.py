"""Noise in a plain sky and sharpness of drawn lines after the glow, for several smoothing strengths.
In Stremio this is "Smooth skies": 16 x2 is 50 on the slider (deband-threshold 262 in mpv), the standard is 0."""
import pathlib,random,struct,subprocess,sys,statistics as st
random.seed(1); W,H=640,360
sh=str(pathlib.Path(__file__).resolve().parent.parent/'shaders/anime-glow.glsl')
def px(x,y):
    if x>=320 and x%20 in(0,1): return .45            # strong drawn line
    if x>=320 and x%20 in(10,11): return .74          # soft line, 6% darker than the sky
    return .80
blk={}
def noise(x,y,s):                                     # compression noise: soft 4x4 blobs and fine grain
    k=(x//4,y//4)
    if k not in blk: blk[k]=random.gauss(0,s)
    return blk[k]+random.gauss(0,s/2)
def src(s): return b''.join(struct.pack('<4H',*[round(max(0,min(1,round((px(x,y)+noise(x,y,s))*255)/255))*65535)]*3,65535) for y in range(H) for x in range(W))
def run(data,extra,glow=True):
    vf='format=rgba64le,setparams=range=pc:color_primaries=bt709:color_trc=iec61966-2-1:colorspace=gbr,libplacebo=colorspace=gbr:color_primaries=bt2020:color_trc=smpte2084:range=pc:format=rgba64le:dithering=none:peak_detect=0'+extra+(':custom_shader_path='+sh if glow else '')
    p=subprocess.run(['ffmpeg','-v','error','-init_hw_device','vulkan','-f','rawvideo','-pix_fmt','rgba64le','-s',f'{W}x{H}','-i','-','-vf',vf,'-f','rawvideo','-pix_fmt','rgba64le','-'],input=data,capture_output=True)
    if p.returncode: sys.exit(p.stderr.decode()[-800:])
    o=struct.unpack(f'<{W*H*4}H',p.stdout); g=lambda x,y:o[(y*W+x)*4]/65535*100
    sky=[g(x,y) for y in range(40,320,3) for x in range(40,280,3)]
    col=lambda m:st.mean(g(x+m,y) for y in range(40,320,5) for x in range(340,620,20))
    base=col(5)
    return st.pstdev(sky),base-col(0),base-col(10)
for s in (1/255,2/255):
    blk.clear(); d=src(s); print(f'noise {s*255:.0f}/255:   sky noise, strong line, soft line')
    print('  no glow            ',*['%.2f'%v for v in run(d,'',False)])
    for name,e in [('glow, no smoothing ','')]+[(f'glow, smoothing {t:>2} x{i}',f':deband=1:deband_iterations={i}:deband_threshold={t}:deband_radius=16:deband_grain=0') for t,i in ((3,1),(8,2),(16,2),(16,3),(30,2))]:
        print(' ',name,*['%.2f'%v for v in run(d,e)])
