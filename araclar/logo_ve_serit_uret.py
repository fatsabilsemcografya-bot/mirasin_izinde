# YZ desteğiyle oluşturuldu (Claude, Anthropic).
#
# Oyunun logosunu (bronz madalyon), açılış resmini, kilim desenli yükleme şeridini, atlas zeminini ve
# duvar kâğıdını sıfırdan üretir. Dışarıdan görsel kullanmaz. Oyunun çalışması için gerekmez.
#   pip install bpy numpy pillow
#   python logo_ve_serit_uret.py kabartma   → logo_h.npy (yükseklik haritası)
#   python logo_ve_serit_uret.py madalyon   → logo.png (Blender Cycles)
#   python logo_ve_serit_uret.py gorseller  → assets/ui/*.png, *.jpg, icon.png ve export_presets.cfg içindeki şerit
#   python logo_ve_serit_uret.py kagit      → kagit.png (duvar kâğıdı dokusu)
import os,sys
KOK=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','')
SABLON="""<style>
/* Oyun inerken görünen tarihî yükleme şeridi. araclar/logo_ve_serit_uret.py yazar. */
#status {{ background-color: #17403e; --en: min(62vw, 620px); --boy: clamp(20px, 5vh, 34px); }}
#status-progress {{ -webkit-appearance: none; appearance: none; bottom: 11.5%; width: var(--en); height: var(--boy); border: 0;
 background: url({p}) 0 0 / auto 100% repeat-x; box-shadow: 0 3px 6px rgba(0,0,0,.4); }}
#status-progress::-webkit-progress-bar {{ background: transparent; }}
#status-progress::-webkit-progress-value {{ background: url({k}) 0 0 / auto 100% repeat-x; border-right: 3px solid #ffdfa0; }}
#status-progress::-moz-progress-bar {{ background: url({k}) 0 0 / auto 100% repeat-x; border-right: 3px solid #ffdfa0; }}
#status::before {{ content: ''; position: absolute; z-index: 1; pointer-events: none; left: calc(50% - var(--en) / 2 - var(--boy) * .3); width: calc(var(--en) + var(--boy) * .6);
 height: calc(var(--boy) * 1.52); bottom: calc(11.5% - var(--boy) * .26);
 background: url({u}) 0 0 / auto 100% no-repeat, url({u}) 100% 0 / auto 100% no-repeat; }}
#status::after {{ content: 'Oyun yükleniyor…'; position: absolute; left: 0; right: 0; bottom: calc(11.5% + var(--boy) * 1.35); text-align: center;
 color: #e8d7b6; font: clamp(13px, 2.6vh, 19px) Georgia, 'Times New Roman', serif; }}
#status:has(#status-notice[style*="block"])::before, #status:has(#status-notice[style*="block"])::after {{ display: none; }}
</style>"""


def kabartma():
    import numpy as np, math
    from PIL import Image,ImageDraw,ImageFont,ImageFilter
    N=2048;C=N/2
    yy,xx=np.mgrid[0:N,0:N].astype(np.float32);dx=xx-C;dy=yy-C;r=np.hypot(dx,dy)
    h=np.zeros((N,N),np.float32)
    def blur(a,s):return np.asarray(Image.fromarray((np.clip(a,0,1)*255).astype('uint8')).filter(ImageFilter.GaussianBlur(s)),np.float32)/255
    def ring(a,b,s=5):return blur(((r>a)&(r<b)).astype(np.float32),s)
    h+=.25
    h+=.55*ring(905,985,9)+.2*ring(640,655,3)+.2*ring(872,884,3)
    im=Image.new('L',(N,N));d=ImageDraw.Draw(im)
    for i in range(96):
        a=i*math.tau/96;x,y=C+math.cos(a)*894,C+math.sin(a)*894;d.ellipse((x-9,y-9,x+9,y+9),fill=255)
    # yazi
    f=ImageFont.truetype(KOK+'assets/fonts/CormorantGaramond-Semibold.ttf',190)
    t="MİRASIN İZİNDE";ws=[f.getlength(c)+14 for c in t];R=700;tot=sum(ws)/(R+45);a=-math.pi/2-tot/2
    for c,w in zip(t,ws):
        m=a+w/2/(R+45);g=Image.new('L',(400,400));gd=ImageDraw.Draw(g);gd.text((200,262),c,font=f,fill=255,anchor='ms',stroke_width=2,stroke_fill=255)
        g=g.rotate(-math.degrees(m+math.pi/2),Image.BICUBIC);px,py=C+math.cos(m)*(R+62),C+math.sin(m)*(R+62)
        im.paste(255,(int(px-200),int(py-200)),g);a+=w/(R+45)
    # defne
    def leaf(x,y,an,L,W):
        p=[]
        for k in range(21):
            u=k/20;p.append((u*L,W*math.sin(math.pi*u**.8)))
        p+= [(u,-v) for u,v in p[::-1]]
        d.polygon([(x+u*math.cos(an)-v*math.sin(an),y+u*math.sin(an)+v*math.cos(an)) for u,v in p],fill=235)
    for s in(-1,1):
        for i in range(11):
            a=math.pi/2-s*(.13+i*.105);x,y=C+math.cos(a)*762,C+math.sin(a)*762;tg=a-s*math.pi/2
            leaf(x,y,tg-.55,92,17);leaf(x,y,tg+.55,92,17)
        d.arc((C-762,C-762,C+762,C+762),*( (90-68,88) if s==1 else (92,90+68)),fill=255,width=9)
    d.ellipse((C-20,C+742,C+20,C+782),fill=255)
    m=np.asarray(im,np.float32)/255
    h+=.33*(blur(m,3)*.6+blur(m,8)*.4)
    # pusula gulu
    star=np.zeros((N,N),np.float32)
    for L,W,H,off in((500,88,.35,math.pi/4),(630,150,.55,0)):
        for k in range(4):
            a=off+k*math.pi/2;u=dx*math.cos(a)+dy*math.sin(a);v=np.abs(-dx*math.sin(a)+dy*math.cos(a))
            w=np.where(u<W,u,W*(L-u)/(L-W));s=np.where((u>0)&(w>0),np.clip(1-v/np.maximum(w,1e-3),0,1),0)
            star=np.maximum(star,np.where(s>0,H*(.35+.65*s),0))
    h+=star*(r>330)+.12*ring(470,480,3)*(star==0)
    # orta madalyon: tapinak
    h=np.where(r<330,.25,h);h+=.45*ring(300,335,6)
    im=Image.new('L',(N,N));d=ImageDraw.Draw(im)
    def rc(x0,y0,x1,y1,v=255):d.rectangle((C+x0,C+y0,C+x1,C+y1),fill=v)
    rc(-215,128,215,152,170);rc(-195,104,195,128,200);rc(-175,82,175,104,230)
    for i in range(6):
        x=-150+i*60;rc(x-15,-62,x+15,82,235);rc(x-21,-76,x+21,-62);rc(x-20,72,x+20,82)
    rc(-178,-104,178,-78)
    d.polygon([(C-196,C-108),(C+196,C-108),(C,C-205)],fill=255);d.polygon([(C-140,C-120),(C+140,C-120),(C,C-188)],fill=130)
    d.ellipse((C-16,C-154,C+16,C-122),fill=255)
    m=np.asarray(im,np.float32)/255;h+=.42*blur(m,3)
    rng=np.random.default_rng(3);h+=.02*(blur(rng.random((N,N)).astype(np.float32),10)-.5)*8
    h[r>990]=0
    np.save('logo_h.npy',h[::2,::2])
    Image.fromarray((np.clip(h/1.1,0,1)*255).astype('uint8')).resize((700,700)).save('logo_h.png')


def madalyon():
    import bpy,numpy as np,sys,math
    from mathutils import Vector
    OUT,W,SMP=os.path.abspath('logo.png'),1024,40
    h=np.load('logo_h.npy');n=h.shape[0]
    bpy.ops.wm.read_factory_settings(use_empty=True);S=bpy.context.scene
    g=np.linspace(-1,1,n);X,Y=np.meshgrid(g,-g);R=np.hypot(X,Y)
    v=np.stack([X,Y,h*.075],-1).reshape(-1,3).astype(np.float32)
    i=np.arange((n-1)*n).reshape(n-1,n)[:,:-1];ok=(R[:-1,:-1]<.966)
    i=i[ok];f=np.stack([i,i+n,i+n+1,i+1],-1).astype(np.int32)
    me=bpy.data.meshes.new('m');me.vertices.add(len(v));me.vertices.foreach_set('co',v.ravel())
    me.loops.add(f.size);me.loops.foreach_set('vertex_index',f.ravel());me.polygons.add(len(f));me.polygons.foreach_set('loop_start',np.arange(0,f.size,4,dtype=np.int32));me.polygons.foreach_set('loop_total',np.full(len(f),4,np.int32));me.polygons.foreach_set('use_smooth',np.ones(len(f),bool))
    me.update(calc_edges=True);me.validate()
    o=bpy.data.objects.new('m',me);S.collection.objects.link(o)
    m=bpy.data.materials.new('b');m.use_nodes=True;N=m.node_tree;b=N.nodes['Principled BSDF']
    geo=N.nodes.new('ShaderNodeNewGeometry');sp=N.nodes.new('ShaderNodeSeparateXYZ');N.links.new(geo.outputs['Position'],sp.inputs[0])
    ns=N.nodes.new('ShaderNodeTexNoise');ns.inputs['Scale'].default_value=9;ns.inputs['Detail'].default_value=8
    ma=N.nodes.new('ShaderNodeMath');ma.operation='MULTIPLY_ADD';N.links.new(ns.outputs[0],ma.inputs[0]);ma.inputs[1].default_value=.012;N.links.new(sp.outputs['Z'],ma.inputs[2])
    cr=N.nodes.new('ShaderNodeValToRGB');e=cr.color_ramp.elements;e[0].position=.021;e[0].color=(.02,.075,.062,1);e[1].position=.05;e[1].color=(.86,.55,.2,1)
    q=e.new(.030);q.color=(.17,.10,.035,1)
    N.links.new(ma.outputs[0],cr.inputs[0]);N.links.new(cr.outputs[0],b.inputs['Base Color'])
    mt=N.nodes.new('ShaderNodeMapRange');mt.inputs[1].default_value=.022;mt.inputs[2].default_value=.036;mt.inputs[3].default_value=.35;mt.inputs[4].default_value=1;N.links.new(ma.outputs[0],mt.inputs[0]);N.links.new(mt.outputs[0],b.inputs['Metallic'])
    rr=N.nodes.new('ShaderNodeMapRange');rr.inputs[1].default_value=.022;rr.inputs[2].default_value=.06;rr.inputs[3].default_value=.62;rr.inputs[4].default_value=.3;N.links.new(ma.outputs[0],rr.inputs[0]);N.links.new(rr.outputs[0],b.inputs['Roughness'])
    me.materials.append(m)
    def area(loc,size,p,c):
        l=bpy.data.lights.new('a','AREA');l.energy=p;l.color=c;l.size=size;q=bpy.data.objects.new('a',l);S.collection.objects.link(q);q.location=loc;q.rotation_euler=(-Vector(loc)).to_track_quat('-Z','Y').to_euler()
    area((-2.4,2.6,2.0),1.6,110,(1,.88,.68));area((2.6,-1.6,2.6),2,28,(.75,.9,1));area((0,.6,5),3,60,(1,.93,.8))
    w=bpy.data.worlds.new('w');S.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(1,.86,.66,1);w.node_tree.nodes['Background'].inputs[1].default_value=.35
    c=bpy.data.cameras.new('c');co=bpy.data.objects.new('c',c);S.collection.objects.link(co);S.camera=co;co.location=(0,0,8);c.type='ORTHO';c.ortho_scale=1.98
    S.render.engine='CYCLES';S.cycles.samples=SMP;S.cycles.use_denoising=True;S.render.film_transparent=True
    S.render.resolution_x=S.render.resolution_y=W;S.render.filepath=OUT;S.view_settings.view_transform='AgX';S.view_settings.look='AgX - High Contrast';S.view_settings.exposure=.25
    bpy.ops.render.render(write_still=True)


def serit():
    # Yukleme seridi, ikon ve acilis gorselleri (kendi cizimimiz)
    import numpy as np,os,base64,io
    from PIL import Image,ImageDraw,ImageFont,ImageFilter
    R=KOK+'assets/ui/';F=KOK+'assets/fonts/'
    rng=np.random.default_rng(5)
    # --- kilim deseni: 24x16 dugumluk tekrar eden motif (kancali baklava + kocboynuzu), dugum 8 px
    K={'r':(142,46,38),'g':(30,84,78),'k':(232,205,150),'s':(208,146,58),'d':(54,30,26)}
    W,H=28,16
    g=[['r']*W for _ in range(H)]
    for x in range(W):
        g[0][x]=g[H-1][x]='d';g[1][x]=g[H-2][x]='s' if x%4<2 else 'k'
        g[2][x]=g[H-3][x]='d'
    for y in range(3,H-3):
        for x in range(W):
            dx=abs(x-13.5);dy=abs(y-7.5);m=dx+dy*1.5
            c='g' if m>12.6 else 'r'
            if 11<m<=12.6:c='k'
            if m<=8.2:c='s'
            if m<=6.4:c='g'
            if m<=3.6:c='k'
            if m<=1.8:c='r'
            g[y][x]=c
    for (x,y) in((0,7),(0,8),(27,7),(27,8),(1,7),(1,8),(26,7),(26,8),(0,5),(27,5),(0,10),(27,10)):g[y][x]='s'
    P=8;a=np.zeros((H*P,W*P,3),np.float32)
    for y in range(H):
        for x in range(W):a[y*P:y*P+P,x*P:x*P+P]=K[g[y][x]]
    yy,xx=np.mgrid[0:H*P,0:W*P]
    dok=1+.13*np.sin((yy+((xx//4)%2)*2)*np.pi/2)-.10*((xx%4)==0)
    dok*=1+rng.normal(0,.05,(H*P,W*P))
    silindir=1.0+.16*np.cos((yy/(H*P)-.35)*np.pi*1.5)-.10
    kil=Image.fromarray(np.clip(a*dok[...,None]*silindir[...,None],0,255).astype('uint8'));pass
    kil.save(R+'serit_kilim.png')
    # --- parsomen (dolmamis) : ayni desen cok soluk
    q=np.asarray(Image.effect_noise((W*P,H*P),40),np.float32)
    b=np.array((233,212,168),np.float32)*np.ones_like(a);L=a.mean(-1)
    n=np.asarray(Image.fromarray(q.astype('uint8')).filter(ImageFilter.GaussianBlur(3)),np.float32)-128
    b=b+(L[...,None]-110)*.10+n[...,None]*.5
    par=Image.fromarray(np.clip(b*(silindir[...,None]*.98),0,255).astype('uint8'));par.save(R+'serit_parsomen.png')
    # --- rulo ucu (sag). 60x184 -> sol icin aynala
    h=184;w=64;S=4
    im=Image.new('RGBA',(w*S,h*S));d=ImageDraw.Draw(im)
    def sil(x0,x1,y0,y1,c0,c1):
        for x in range(int(x0*S),int(x1*S)):
            u=(x/S-x0)/(x1-x0);t=max(0,1-abs(u-.33)/.62)**1.2
            d.line((x,y0*S,x,y1*S),fill=tuple(int(c0[i]+(c1[i]-c0[i])*t) for i in range(3))+(255,))
    A,B=(74,40,20),(236,186,104)
    sil(12,52,22,h-22,(150,112,66),(250,234,198))
    for y0,y1,x0,x1 in((14,26,6,58),(h-26,h-14,6,58),(8,15,16,48),(h-15,h-8,16,48)):sil(x0,x1,y0,y1,A,B)
    for cy in(6,h-6):
        d.ellipse((24*S,(cy-6)*S,40*S,(cy+6)*S),fill=(196,142,70,255));d.ellipse((27*S,(cy-4)*S,33*S,(cy)*S),fill=(255,228,170,255))
    im=im.resize((w,h),Image.LANCZOS);im.save(R+'serit_ucu.png')
    # --- acilis
    logo=Image.open('logo.png')
    X,Y=1280,720
    yy,xx=np.mgrid[0:Y,0:X].astype(np.float32)
    r=np.hypot((xx-640)/900,(yy-300)/620)
    c0=np.array((44,104,98.));c1=np.array((18,54,52.))
    z=c0+(c1-c0)*np.clip(r,0,1)[...,None]**1.1
    z+=rng.normal(0,1.6,(Y,X,1))
    zem=Image.fromarray(np.clip(z,0,255).astype('uint8')).convert('RGBA')
    # kenarda silik kilim bordur
    bd=kil.resize((56,32),Image.LANCZOS)
    for y in(0,Y-32):
        for x in range(-24,X,56):zem.paste(bd,(x,y))
    d=ImageDraw.Draw(zem)
    for y in(32,Y-35):d.rectangle((0,y,X,y+2),fill=(201,164,110,255))
    zem.convert('RGB').save(R+'acilis_zemin.jpg',quality=90)
    def golge(im,x,y,s=14,o=9):
        a=im.getchannel('A').point(lambda v:v*150//255);g=Image.new('RGBA',(X,Y));k=Image.new('RGBA',im.size,(0,12,12,255));k.putalpha(a);g.paste(k,(x,y+o));return g.filter(ImageFilter.GaussianBlur(s))
    sp=zem.copy();L=logo.resize((340,340),Image.LANCZOS);x,y=470,66
    sp.alpha_composite(golge(L,x,y));sp.alpha_composite(L,(x,y))
    def yazi(t,f,cy,c):
        l=Image.new('RGBA',(X,Y));ImageDraw.Draw(l).text((X/2,cy),t,font=f,fill=c,anchor='mm');return l
    f=ImageFont.truetype(F+'CormorantGaramond-Semibold.ttf',86)
    t=yazi('Mirasın İzinde',f,464,(255,223,160,255));sp.alpha_composite(golge(t,0,0,4,4));sp.alpha_composite(t)
    sp.alpha_composite(yazi('Dünya kültürel mirasına yolculuk',ImageFont.truetype(F+'Alegreya-Regular.ttf',27),526,(232,215,182,255)))
    sp.convert('RGB').save(R+'acilis.png')
    logo.resize((512,512),Image.LANCZOS).save(R+'logo_madalyon.png')
    logo.resize((256,256),Image.LANCZOS).save(KOK+'icon.png')


def atlas():
    import numpy as np
    from PIL import Image,ImageDraw,ImageFilter
    R=KOK+'assets/ui/';X,Y=1280,720;rng=np.random.default_rng(8)
    def n(s,b):
        a=Image.fromarray((rng.random((Y//s+2,X//s+2))*255).astype('uint8')).resize((X,Y),Image.BICUBIC).filter(ImageFilter.GaussianBlur(b));return np.asarray(a,np.float32)/255-.5
    yy,xx=np.mgrid[0:Y,0:X].astype(np.float32)
    k=np.minimum.reduce([xx,yy,X-1-xx,Y-1-yy]);ken=np.exp(-(k+n(40,8)*50)/34)
    c=np.array((240,224,190),np.float32)*(1+.10*n(160,30)+.07*n(30,6)+.05*n(2,.6))[...,None]
    c=c*(1-ken[...,None]*np.array((.24,.33,.46),np.float32))
    im=Image.fromarray(np.clip(c,0,255).astype('uint8'));d=ImageDraw.Draw(im,'RGBA')
    d.rectangle((9,9,X-10,Y-10),outline=(130,84,44,150),width=2);d.rectangle((14,14,X-15,Y-15),outline=(130,84,44,90),width=1)
    im.save(R+'atlas_zemin.jpg',quality=88)


def web_seridi():
    import base64,io,re
    from PIL import Image
    R=KOK+'assets/ui/'
    def uri(n,h,l=False):
        im=Image.open(R+n).convert('RGBA' if l else 'RGB');im=im.resize((round(im.width*h/im.height),h),Image.LANCZOS)
        b=io.BytesIO();im.save(b,'WEBP',quality=80);return 'data:image/webp;base64,'+base64.b64encode(b.getvalue()).decode()
    k,p,u=uri('serit_kilim.png',64),uri('serit_parsomen.png',64),uri('serit_ucu.png',104,True)
    css=SABLON.format(k=k,p=p,u=u)
    f=KOK+'export_presets.cfg';s=open(f).read()
    s=re.sub(r'html/head_include=".*?(?<!\\)"\n',lambda m:'html/head_include="'+css.replace('"','\\"')+'"\n',s,count=1,flags=re.S);open(f,'w').write(s);print(len(css))


def kagit():
    # duvar kagidi (rumi/ogee), CC0 kendi uretimimiz
    from PIL import Image,ImageDraw,ImageFilter
    import math,random
    S=1024;im=Image.new('L',(S,S),0);d=ImageDraw.Draw(im)
    def ogee(cx,cy,w,h,k,wd):
        p=[]
        for s in(1,-1):
            for i in range(61):
                t=i/60; y=cy-h/2+h*t if s==1 else cy+h/2-h*t
                u=t if s==1 else 1-t
                p.append((cx+s*w/2*(0.5-0.5*math.cos(2*math.pi*u))**.85,y))
        d.line(p+[p[0]],fill=k,width=wd,joint='curve')
    def yaprak(cx,cy,a,l,w,k):
        p=[]
        for s in(1,-1):
            for i in range(21):
                t=i/20 if s==1 else 1-i/20
                r=w*math.sin(math.pi*t)**1.2*(1-.35*t)*s
                x=l*t;p.append((cx+x*math.cos(a)-r*math.sin(a),cy+x*math.sin(a)+r*math.cos(a)))
        d.polygon(p,fill=k)
    def motif(cx,cy):
        ogee(cx,cy,500,1010,150,9);ogee(cx,cy,440,900,90,4)
        for i in range(16): yaprak(cx,cy,i*math.pi/8,150 if i%2==0 else 105,24,190 if i%2==0 else 130)
        d.ellipse((cx-30,cy-30,cx+30,cy+30),fill=230)
        for s in(1,-1):
            for a,l in((90,190),(60,150),(120,150),(38,105),(142,105)):
                yaprak(cx,cy+s*170,math.radians(a*s),l,30,170)
            for m in(1,-1): yaprak(cx+m*20,cy+s*365,math.radians(90*s+m*28*s),75,14,120)
    for x in(0,512,1024):
        for y in((0,1024) if x==512 else (512,)): motif(x,y)
    im=im.filter(ImageFilter.GaussianBlur(1.6))
    a=Image.new('RGB',(S,S),(38,74,66));b=Image.new('RGB',(S,S),(84,121,98))
    Image.composite(b,a,im).save('kagit.png')


if __name__=='__main__':
    is_=sys.argv[1] if len(sys.argv)>1 else ''
    if is_=='gorseller':
        serit();atlas();web_seridi()
    else:
        {'kabartma':kabartma,'madalyon':madalyon,'kagit':kagit}[is_]()
