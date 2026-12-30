"""How much of a soft drawn line is left (100 = all), next to how much static is left, per filter.
The reason for the standard sliders: static 30, skies 0."""
import pathlib,tempfile,random,struct,subprocess,sys,statistics as st
P=pathlib.Path(__file__).resolve().parent.parent/'shaders/anime-glow.glsl'; T=tempfile.mkdtemp(); W,H=640,240
L=[.01,.02,.03,.05,.08]                       # how much darker than its surroundings
def src(bg,noise):
    r=random.Random(3); o=[]
    for y in range(H):
        for x in range(W):
            i=x//128; v=bg-(L[i] if x%16 in(0,1) and x%128>15 else 0)
            v=round(max(0,min(1,v+(r.gauss(0,1/255) if noise else 0)))*255)/255
            o.append(struct.pack('<4H',*[round(v*65535)]*3,65535))
    return b''.join(o)
def run(d,clean,sky):
    s=open(P).read().replace("//!MAXIMUM 0.1\n0.0072\n","//!MAXIMUM 0.1\n%s\n"%clean); f='%s/t%s.glsl'%(T,clean); open(f,'w').write(s)
    vf='format=rgba64le,setparams=range=pc:color_primaries=bt709:color_trc=iec61966-2-1:colorspace=gbr,libplacebo=colorspace=gbr:color_primaries=bt2020:color_trc=smpte2084:range=pc:format=rgba64le:dithering=none:peak_detect=0'+(f':deband=1:deband_iterations=2:deband_threshold={sky}:deband_radius=16:deband_grain=0' if sky else '')+':custom_shader_path='+f
    p=subprocess.run(['ffmpeg','-v','error','-init_hw_device','vulkan','-f','rawvideo','-pix_fmt','rgba64le','-s',f'{W}x{H}','-i','-','-vf',vf,'-f','rawvideo','-pix_fmt','rgba64le','-'],input=d,capture_output=True)
    if p.returncode: sys.exit(p.stderr.decode()[-600:])
    return memoryview(p.stdout).cast('H')
def lines(a):
    m=lambda i,k:st.mean(a[(y*W+i*128+x+k)*4] for y in range(20,220,7) for x in range(32,112,16))
    return [m(i,8)-m(i,0) for i in range(5)]
def noise(a): return st.pstdev(a[(y*W+x)*4] for y in range(20,220,3) for x in range(W) if 5<x%16<12)
for bg,n in ((.8,'bright'),(.3,'dark')):
    c,d=src(bg,False),src(bg,True); a0=lines(run(c,0.0,0)); n0=noise(run(d,0.0,0)); print(n,'| line left % (soft to strong) | static left %')
    for name,cl,sk in (('static 50 + skies 50',.012,16),('static 50',.012,0),('static 30',.0072,0),('static 20',.0048,0),('skies 50',0.0,16)):
        print('  %-21s'%name,*['%4.0f'%(100*x/y) for x,y in zip(lines(run(c,cl,sk)),a0)],'  | %3.0f'%(100*noise(run(d,cl,sk))/n0))
