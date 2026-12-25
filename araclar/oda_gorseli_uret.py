# YZ desteğiyle oluşturuldu (Claude, Anthropic).
#
# Hazırlık odasının arka plan resmini Blender (bpy, Cycles) ile üretir. Oyunun çalışması için gerekmez;
# yalnız oda değiştirilmek istenirse kullanılır.
#   pip install bpy numpy pillow
#   MODELLER=<klasör> python oda_gorseli_uret.py oda.png 1920 90          → assets/ui/oda.jpg
#   MODELLER=<klasör> python oda_gorseli_uret.py maske.png 960 6 maske    → assets/ui/oda_maske.png
#   MODELLER=<klasör> python oda_gorseli_uret.py dolap.png 420 48 nesne   → assets/ui/esya_*.png
# Modeller ve dokular Poly Haven'dan (CC0) indirilir: <klasör>/<model>/<model>.gltf (2k) ve
# <klasör>/tex/<doku>_{Diffuse,nor_gl,Rough}.jpg. Listesi: assets/KAYNAKLAR_VE_LISANSLAR.md
# Duvar kâğıdı (tex/kagit.png) logo_ve_serit_uret.py ile üretilir.
# Ölçek: 1 birim = 100 oyun pikseli; duvardaki eşyalar sahnedeki (home.tscn) piksel yerleriyle birebir aynıdır.
import bpy,sys,os,math
from mathutils import Vector
OUT,W,SMP,MASK=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),sys.argv[4:]==['maske']
MODEL=os.path.join(os.environ.get('MODELLER','modeller'),'')
T=MODEL+'tex/'; PRJ=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets','')
bpy.ops.wm.read_factory_settings(use_empty=True)
S=bpy.context.scene
def X(p):return (p-640)/100
def Z(p):return (360-p)/100
FL=Z(505)
def img(p,nc=False):
    i=bpy.data.images.load(p)
    if nc:i.colorspace_settings.name='Non-Color'
    return i
def mat(name,col=None,tex=None,scale=(1,1,1),rot=0,rough=.5,metal=0,nor=None,rtex=None,mul=None,emis=None,bump=1.0,sheen=0,coat=0):
    m=bpy.data.materials.new(name);m.use_nodes=True;n=m.node_tree;b=n.nodes.get('Principled BSDF')
    b.inputs['Roughness'].default_value=rough;b.inputs['Metallic'].default_value=metal
    if coat:b.inputs['Coat Weight'].default_value=coat
    if col:b.inputs['Base Color'].default_value=(*col,1)
    if tex or nor or rtex:
        tc=n.nodes.new('ShaderNodeTexCoord');mp=n.nodes.new('ShaderNodeMapping');mp.inputs['Scale'].default_value=scale;mp.inputs['Rotation'].default_value=(0,0,rot)
        n.links.new(tc.outputs['UV'],mp.inputs['Vector'])
        def t(p,nc=False):
            x=n.nodes.new('ShaderNodeTexImage');x.image=img(p,nc);n.links.new(mp.outputs[0],x.inputs[0]);return x
        if tex:
            o=t(tex).outputs[0]
            if mul:
                mx=n.nodes.new('ShaderNodeMix');mx.data_type='RGBA';mx.blend_type='MULTIPLY';mx.inputs[0].default_value=1
                n.links.new(o,mx.inputs[6]);mx.inputs[7].default_value=(*mul,1);o=mx.outputs[2]
            n.links.new(o,b.inputs['Base Color'])
        if nor:
            nm=n.nodes.new('ShaderNodeNormalMap');nm.inputs[0].default_value=bump;n.links.new(t(nor,True).outputs[0],nm.inputs[1]);n.links.new(nm.outputs[0],b.inputs['Normal'])
        if rtex:n.links.new(t(rtex,True).outputs[0],b.inputs['Roughness'])
    if emis:b.inputs['Emission Color'].default_value=(*emis[0],1);b.inputs['Emission Strength'].default_value=emis[1]
    return m
def ph(n,**k):
    f=lambda s:T+f'{n}_{s}.jpg'
    return mat(n+str(k.get('scale','')),tex=f('Diffuse'),nor=f('nor_gl'),rtex=f('Rough'),**k)
wood=ph('dark_wood',scale=(1,1,1),mul=(.58,.55,.48))
woodv=ph('dark_wood',scale=(1,1,1),rot=math.pi/2,mul=(.58,.55,.48))
brass=mat('pirinc',col=(.72,.49,.2),metal=1,rough=.28)
paper=mat('kagit',col=(.83,.73,.55),rough=.9)
def box(x0,x1,y0,y1,z0,z1,m,bev=.012,uv=1.0,tag=None):
    bpy.ops.mesh.primitive_cube_add(size=1);o=bpy.context.object
    o.scale=(x1-x0,y1-y0,z1-z0);o.location=((x0+x1)/2,(y0+y1)/2,(z0+z1)/2)
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    me=o.data;u=me.uv_layers.active.data
    for p in me.polygons:
        a=max(range(3),key=lambda i:abs(p.normal[i]))
        for l in p.loop_indices:
            v=me.vertices[me.loops[l].vertex_index].co+o.location
            q=[(v.y,v.z),(v.x,v.z),(v.x,v.y)][a];u[l].uv=(q[0]*uv*.4,q[1]*uv*.4)
    if bev:
        b=o.modifiers.new('b','BEVEL');b.width=bev;b.segments=3
        for p in me.polygons:p.use_smooth=True
        o.modifiers.new('w','WEIGHTED_NORMAL')
    me.materials.append(m)
    if tag:o['tag']=tag
    return o
def imp(n,loc,s,rz=0,tag=None,only=None,rx=0):
    old=set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=f'{MODEL}{n}/{n}.gltf')
    new=[o for o in bpy.data.objects if o not in old]
    if only:
        for o in list(new):
            if o.type=='MESH' and not only(o.name):
                new.remove(o);bpy.data.objects.remove(o)
    e=bpy.data.objects.new(n,None);S.collection.objects.link(e)
    for o in new:
        if o.parent is None:o.parent=e
        if tag:o['tag']=tag
    e.location=loc;e.scale=(s,s,s);e.rotation_euler=(rx,0,rz);return e,new
def nesne():
    NE=OUT
    if 'dolap' in NE:
        imp('GothicCabinet_01',(0,0,0),1.0);C=(0,-.1,1.18);cam=(2.6,-7,2.4);L=88
    else:
        imp('vintage_suitcase',(0,0,0),1.0,only=lambda n:'_02_' in n);C=(-.455,0,.29);cam=(.55,-3.2,1.0);L=95 if 0 else 118
    def area(loc,rot,size,p,c):
        l=bpy.data.lights.new('a','AREA');l.energy=p;l.color=c;l.size=size;o=bpy.data.objects.new('a',l);S.collection.objects.link(o);o.location=loc
        o.rotation_euler=(Vector(rot)-Vector(loc)).to_track_quat('-Z','Y').to_euler()
    k=1 if 'dolap' in NE else .22
    area((-3,-5,4),C,2,900*k,(1,.86,.68));area((4,-4,2),C,2,350*k,(.8,.9,1))
    w=bpy.data.worlds.new('w');S.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[1].default_value=.35
    c=bpy.data.cameras.new('c');co=bpy.data.objects.new('c',c);S.collection.objects.link(co);S.camera=co;co.location=cam;c.lens=L
    co.rotation_euler=(Vector(C)-Vector(cam)).to_track_quat('-Z','Y').to_euler()
    S.render.engine='CYCLES';S.cycles.samples=SMP;S.cycles.use_denoising=True;S.render.film_transparent=True
    S.render.resolution_x=W;S.render.resolution_y=W;S.render.filepath=OUT;S.view_settings.view_transform='AgX';S.view_settings.look='AgX - Medium High Contrast';S.view_settings.exposure=.5
    bpy.ops.render.render(write_still=True)
    sys.exit()
if sys.argv[4:]==['nesne']:nesne()
# --- kabuk
wall=mat('duvar',tex=T+'kagit.png',scale=(1.55,1.55,1),rough=.8)
box(-9,9,0,.2,-1.5,6,wall,0)
fl=ph('herringbone_parquet',scale=(.9,.9,1),mul=(.5,.4,.32),bump=.7)
box(-9,9,-15,.2,FL-.1,FL,fl,0)
# lambri
top=Z(388)
box(-9,9,-.05,0,FL,top,wood,0)
box(-9,9,-.13,0,top-.05,top+.03,wood,.02);box(-9,9,-.1,0,top-.11,top-.05,wood,.015)
box(-9,9,-.12,0,FL,FL+.17,wood,.02)
x=-6.9
while x<7:
    box(x,x+.12,-.09,0,FL+.17,top-.11,woodv,.012)
    box(x+.24,x+1.06,-.075,0,FL+.29,top-.22,woodv,.03);x+=1.18
# karnis
box(-9,9,-.2,0,Z(26),Z(4),wood,.03);box(-9,9,-.1,0,Z(36),Z(26),wood,.02)
# --- kapi
imp('large_castle_door',(X(154),-.17,FL),1.0,tag='kapi')
# --- harita cercevesi
def cerceve(x0,x1,y0,y1,t,tag,d=.13):
    a,b,c,e=X(x0),X(x1),Z(y1),Z(y0)
    for q in((a-t,b+t,c-t,c),(a-t,b+t,e,e+t)):box(q[0],q[1],-d,0,q[2],q[3],wood,.03,tag=tag)
    for q in((a-t,a),(b,b+t)):box(q[0],q[1],-d,0,c,e,woodv,.03,tag=tag)
    g=.025
    for q in((a-g,b+g,c-g,c),(a-g,b+g,e,e+g),(a-g,a,c,e),(b,b+g,c,e)):box(q[0],q[1],-d-.012,0,q[2],q[3],brass,.008,tag=tag)
cerceve(306,754,90,330,.17,'harita')
box(X(306),X(754),-.04,0,Z(330),Z(90),paper,0,tag='harita')
for xx in(306,754):
    for yy in(90,330):
        sx=-1 if xx==306 else 1;sz=1 if yy==90 else -1
        bpy.ops.mesh.primitive_uv_sphere_add(radius=.045,location=(X(xx)+sx*.095,-.135,Z(yy)+sz*.095));bpy.context.object.data.materials.append(brass);bpy.ops.object.shade_smooth();bpy.context.object['tag']='harita'
# --- takvim
box(X(812),X(966),-.07,0,Z(258),Z(70),woodv,.03,tag='takvim')
box(X(821),X(957),-.12,-.07,Z(249),Z(92),paper,.004,tag='takvim')
for i in range(4):box(X(821)+i*.006,X(957)-i*.006,-.122-.002*i,-.12,Z(249)+.01*i,Z(92),paper,0,tag='takvim')
box(X(818),X(960),-.15,-.06,Z(96),Z(79),brass,.012,tag='takvim')
for i in range(7):
    bpy.ops.mesh.primitive_torus_add(major_radius=.04,minor_radius=.009,location=(X(833)+i*(X(945)-X(833))/6,-.13,Z(95)),rotation=(0,math.pi/2,0));bpy.context.object.data.materials.append(brass);bpy.ops.object.shade_smooth();bpy.context.object['tag']='takvim'
# --- sifonyer ve ustundekiler
cs=1.03;ch=1.212*cs;cx=X(892)
imp('GothicCommode_01',(cx,-.36,FL),cs)
zt=FL+ch
imp('mantel_clock_01',(cx-.02,-.36,zt),1.45,rz=0)
imp('vintage_oil_lamp',(cx-.45,-.34,zt),1.0)
b,_=imp('book_encyclopedia_set_01',(cx+.29,-.36,zt),1.2,only=lambda n:int(n[-2:])<=8)
# --- dolap
ds=1.24
imp('GothicCabinet_01',(X(1114),-.60,FL),ds,tag='dolap')
imp('antique_ceramic_vase_01',(X(1056),-.6,FL+2.36*ds),.85)
imp('brass_vase_01',(X(1166),-.6,FL+2.36*ds),.55)
# --- koltuk ve bitki
imp('ArmChair_01',(X(352),-.95,FL),1.28,rz=math.radians(24))
imp('potted_plant_02',(X(268),-.45,FL),1.0,rz=1.2)
# --- kilim
bpy.ops.mesh.primitive_plane_add(size=1);r=bpy.context.object;r.scale=(5.6,3.9,1);r.location=(.35,-3.7,FL+.012)
rug=mat('kilim',tex=PRJ+'ui/oda_kilimi.jpg',rough=1);r.data.materials.append(rug)
so=r.modifiers.new('s','SOLIDIFY');so.thickness=.02
# --- bavul
sx,sy,ss=.36,-4.0,1.62
imp('vintage_suitcase',(sx+.455*ss*1.12,sy-.05,FL+.03),ss*1.12,rz=math.radians(-7),tag='bavul',only=lambda n:'_02_' in n)
bpy.context.view_layer.update()
imp('book_encyclopedia_set_01',(sx-.95,sy+.02,FL+.03),1.0,rz=.5,only=lambda n:n[-2:] in('01','02','03'))
# --- isik
def area(loc,rot,size,p,c,sp=None):
    l=bpy.data.lights.new('a','AREA');l.energy=p;l.color=c;l.size=size;l.shape='DISK'
    if sp:l.spread=sp
    o=bpy.data.objects.new('a',l);S.collection.objects.link(o);o.location=loc
    o.rotation_euler=(Vector(rot)-Vector(loc)).to_track_quat('-Z','Y').to_euler();o.visible_glossy=False;return o
area((-7,-10,6.5),(1,0,0),2.2,1700,(1,.80,.56))
area((6.5,-9,4.5),(0,0,-.5),4.5,520,(.66,.80,1))
area((0,-6,6.5),(0,-2,-1.4),4,300,(1,.86,.68))
p=bpy.data.lights.new('l','POINT');p.energy=26;p.color=(1,.62,.28);p.shadow_soft_size=.06;o=bpy.data.objects.new('l',p);o.visible_glossy=False;S.collection.objects.link(o);o.location=(cx-.45,-.62,zt+.62)
w=bpy.data.worlds.new('w');S.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(1,.88,.74,1);w.node_tree.nodes['Background'].inputs[1].default_value=.16
# --- kamera
c=bpy.data.cameras.new('c');co=bpy.data.objects.new('c',c);S.collection.objects.link(co);S.camera=co
HZ=1.3;D=14;co.location=(0,-D,HZ);co.rotation_euler=(math.pi/2,0,0);c.sensor_width=36;c.lens=36*D/12.8;c.shift_y=-HZ/12.8
S.render.engine='CYCLES';S.cycles.samples=SMP;S.cycles.use_denoising=True;S.cycles.device='CPU';S.cycles.max_bounces=6
S.render.resolution_x=W;S.render.resolution_y=W*9//16;S.render.filepath=OUT
S.view_settings.view_transform='AgX';S.view_settings.look='AgX - Medium High Contrast';S.view_settings.exposure=.35
if MASK:
    R={'kapi':(1,0,0),'dolap':(0,1,0),'bavul':(0,0,1),'harita':(1,1,0),'takvim':(0,1,1)}
    ms={}
    for k,v in list(R.items())+[(None,(0,0,0))]:
        m=bpy.data.materials.new('m'+str(k));m.use_nodes=True;n=m.node_tree;n.nodes.clear();e=n.nodes.new('ShaderNodeEmission');e.inputs[0].default_value=(*v,1);q=n.nodes.new('ShaderNodeOutputMaterial');n.links.new(e.outputs[0],q.inputs[0]);ms[k]=m
    for o in bpy.data.objects:
        if o.type=='MESH':
            t=o.get('tag');t=t if t in R else None
            o.data=o.data.copy();o.data.materials.clear();o.data.materials.append(ms[t])
            for pl in o.data.polygons:pl.material_index=0
    w.node_tree.nodes['Background'].inputs[1].default_value=0
    for o in list(bpy.data.objects):
        if o.type=='LIGHT':bpy.data.objects.remove(o)
    S.cycles.use_denoising=False;S.view_settings.view_transform='Raw';S.view_settings.look='None';S.view_settings.exposure=0;S.display_settings.display_device='sRGB'
bpy.ops.render.render(write_still=True)
