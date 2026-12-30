"""Do equally bright colours next to each other mix in the glow? Exit code 1 if more than 1%.
Use: python3 scripts/test-colours.py shaders/anime-glow.glsl"""
import struct,subprocess,sys
W=64;H=64
P=[(1,0,1),(0,1,1),(1,0,0),(1,1,0),(0,1,0),(0,0,1),(.9,.7,.6),(.6,.7,.9)]
w=W*len(P)
src=b''.join(struct.pack('<4H',*[round(c*65535) for c in p],65535)*W for p in P)*H
def run(extra):
    vf='format=rgba64le,setparams=range=pc:color_primaries=bt709:color_trc=iec61966-2-1:colorspace=gbr,libplacebo=colorspace=gbr:color_primaries=bt2020:color_trc=smpte2084:range=pc:format=rgba64le:dithering=none:peak_detect=0'+extra
    p=subprocess.run(['ffmpeg','-v','error','-init_hw_device','vulkan','-f','rawvideo','-pix_fmt','rgba64le','-s',f'{w}x{H}','-i','-','-vf',vf,'-f','rawvideo','-pix_fmt','rgba64le','-'],input=src,capture_output=True)
    if p.returncode: sys.exit(p.stderr.decode()[-900:])
    o=p.stdout; return lambda x:struct.unpack('<3H',o[(32*w+x)*8:(32*w+x)*8+6])
bad=False
for sh in sys.argv[1:]:
    g=run(':custom_shader_path='+sh); worst=0
    for b in range(1,len(P)):
        for d in range(-6,6):
            x=b*W+d; ref=g(b*W+(30 if d>=0 else -30)); worst=max(worst,max(abs(m-n) for m,n in zip(g(x),ref)))
    print('%-20s colours mix at most %.2f%%'%(sh.split('/')[-1],worst/655.35))
    bad=bad or worst/655.35>1
sys.exit(bad)
