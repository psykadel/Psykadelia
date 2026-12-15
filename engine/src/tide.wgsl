// Spectral Tide. History is a 60 Hz ring, row zero is the live edge.
struct Scene {
    view: vec4f, spectrum: vec4f, transport: vec4f, style: vec4f,
    balance:vec4f, path:vec4f, timbre:vec4f, passage:vec4f
}
@group(0) @binding(0) var<uniform> s: Scene;
@group(0) @binding(1) var<storage, read> bands: array<f32>;
@group(0) @binding(2) var ink: texture_2d<f32>;
@group(0) @binding(3) var linearClamp: sampler;
@group(0) @binding(4) var glow: texture_2d<f32>;

fn row(age: i32) -> i32 {
    return select(1 + (i32(s.transport.x) + 240 - age) % 240,0,age==0);
}
fn amplitude(i:i32, r:i32) -> f32 {
    return bands[u32(r*128+clamp(i,0,127))];
}
fn height(x:f32, r:i32) -> f32 {
    let i=i32(floor(x));
    let a=amplitude(i-1,r);
    let b=amplitude(i,r);
    let c=amplitude(i+1,r);
    let d=amplitude(i+2,r);
    // C2 interpolation. Slightly broader bass crests give way to crisp highs.
    let t=fract(x);
    let l=1.-t;
    let cubic=(a*l*l*l+b*(4.-6.*t*t+3.*t*t*t)+
               c*(4.-6.*l*l+3.*l*l*l)+d*t*t*t)/6.;
    let bass=0.25*mix(a+2.*b+c,b+2.*c+d,t);
    return mix(bass,cubic,smoothstep(8.,58.,x));
}
fn sampleHistory(u:f32,age:f32)->f32{
    let x=u*127.;
    if age<=0. {return height(x,0);}
    let t=clamp(age+1.-s.transport.y,0.,238.);
    return mix(height(x,row(i32(t))),height(x,row(i32(t)+1)),fract(t));
}
const TAU = 6.28318530718;
const PI = 3.14159265359;
const SEA = 56u * 257u;
const CIRCLES = 40u*385u;
struct Point { pos:vec2f, width:f32, shimmer:f32, rgb:vec3f, pad:f32 }
@group(0) @binding(5) var<storage, read_write> nodes: array<Point>;
@group(0) @binding(6) var<storage, read> knots: array<Point>;


fn center()->vec2f{
    return vec2f(0.22*s.path.x+0.078*(s.balance.x-0.4),0.172+0.051*s.path.y);
}
fn gem(p:f32, refraction:f32) -> vec3f{
    let l=0.5+0.5*sin(p+s.style.y);
    let amber=s.passage.y;
    let cyan=mix(vec3f(0.009,0.77,1.65),vec3f(0.035,1.42,0.95),amber);
    let amethyst=mix(vec3f(0.30,0.043,1.45),vec3f(0.071,0.089,1.12),amber);
    let ruby=mix(vec3f(1.59,0.014,0.58),vec3f(1.61,0.15,0.063),amber);
    let sun=mix(vec3f(1.93,0.49,0.19),vec3f(1.86,1.05,0.21),amber);
    let shadow=mix(cyan,amethyst,smoothstep(0.09,0.44,l));
    let hot=mix(ruby,sun,smoothstep(0.69,1.,l)*smoothstep(0.35,1.,refraction));
    return mix(shadow,hot,smoothstep(0.42,0.75,l));
}
fn safeEdges(p:vec2f)->vec2f{
    let excess=max(abs(p)-vec2f(0.858,0.747),vec2f(0.));
    return p-sign(p)*(excess-excess/(1.+excess*vec2f(7.6,4.26)));
}
fn ribbon(u:f32,z:f32) -> Point {
    let t=s.view.z;
    let aspect=s.view.x/s.view.y;
    let x=u*2.-1.;
    let side=abs(x);
    let a=sampleHistory(u,z*232.*s.style.w);
    let ends=smoothstep(0.,0.06,u)*smoothstep(0.,0.06,1.-u);
    let gate=s.style.x*s.path.z;
    let crest=s.path.w*s.style.x;
    let wing=s.passage.x*s.style.x;
    let onset=s.passage.z;
    let open=smoothstep(0.041,0.468,z);
    let distance=z*2.7/(1.+1.7*z);
    let edge=select(0.,1.,z==0.);
    let arch=sin(PI*z);
    let fullness=s.balance.w;
    let rhythm=sin(4.1*x-5.3*z+0.38*t);
    let wave=0.062*rhythm+0.041*sin(9.23*x-8.*z-t*0.28);
    let lift=s.view.w*a*ends*(0.56-0.29*distance);
    let pleat=cos(3.*PI*x+0.6*sin(t*0.15)+4.8*z);
    let ruffle=0.57*cos(2.*PI*x+0.81*sin(t*0.32)+1.57*z)+0.43*pleat;
    let edgeRoll=arch*crest*side*side;
    let spread=0.944-0.45*distance+0.25*arch*crest;
    let base=vec2f(x*spread+0.12*arch*rhythm,
        -0.72+0.93*distance+lift+wave+0.11*x*x);
    let drape=vec2f(-edgeRoll*0.16*sin(5.*x+3.6*z),edgeRoll*0.45+arch*crest*(0.176+0.33*ruffle));
    let wingPhase=5.15*side-4.97*z+0.25*t;
    let flare=sin(PI*side)*arch;
    let delta=vec2f(0.30*x*cos(wingPhase)*arch-0.09*x*arch,0.185*flare*pleat+0.148*arch*sin(6.1*x+2.14*z+0.29*t));
    let fan=vec2f(x*(0.81-0.46*distance+0.38*arch),
        -0.72+0.81*distance+0.69*flare*(0.86+0.32*cos(wingPhase))+0.215*side+lift*(1.-0.48*arch)+wave);
    let land=mix(base+drape,fan+delta,wing*smoothstep(0.,0.36,z));
    let sweep=(0.5+0.5*cos(0.57*t+2.98+1.8*s.timbre.y))*crest;
    let scallop=3.34*x-5.1*z+0.57*t;
    let ribbonFlow=vec2f(-0.38*x+0.42*cos(scallop+PI*z),0.4*sin(scallop+0.67*x)-0.11*side);
    let sea=land+sweep*arch*(1.-0.74*wing)*ribbonFlow;

    // Portal. At full curl each edge of the ribbon arrives at the same point.
    let q=clamp((z-0.17)/0.83,0.,1.);
    let spin=0.34*sin(t*0.29)+0.085*t+0.36*s.timbre.z;
    let phase=PI*x;
    let section=7.*phase+9.4*q+0.31*t+1.17*s.timbre.y;
    let flute=cos(11.*phase-6.2*q-0.29*t);
    let rib=mix(cos(section),flute,0.79*s.timbre.z);
    let shell=sin(5.*phase+4.7*q+0.21*t);
    let lobe=mix(sin(4.*phase-5.1*q-0.19*t),shell,s.timbre.x);
    let twist=1.91*q+0.21*sin(4.1*q+0.28*t)+0.11*lobe;

    let angle=phase+spin+twist+0.058*rib;
    let rim=1.-0.21*max(0.,cos(angle));
    let radius=0.045+1.01*(1.-q)*rim*(1.+0.176*rib+0.116*lobe+0.155*a*ends);
    let width=1.32+0.23*sin(2.2*q+0.19*t);
    let ring=vec2f(sin(angle)*width/aspect,-cos(angle))*radius*min(1.,aspect*0.76);
    // A second, braided fold appears as the polar face rotates away.
    let theta=angle+0.21*sin(4.7*q+0.28*t);
    let braid=vec2f(1.48*sin(theta)/aspect,0.74*sin(theta*2.+0.47*q)+0.11*cos(3.*theta-q));
    let arc=center()+mix(ring,braid*radius*min(1.,aspect*0.76),s.passage.w);
    // The outside bands close toward one periodic polar coordinate
    // before the middle completes its turn. Each endpoint arrives by
    // itself, so there is never a chord across the open end.
    let progress=gate*open;
    let join=smoothstep(0.57,1.,side);
    let roll=smoothstep(0.38,0.818,progress);
    let bend=mix(progress,max(progress,roll),join);
    let xy=safeEdges(mix(sea,arc,bend));

    // Moving ridges of specular light are anchored to each fold.
    let depth=0.5+0.5*sin(1.38*phase-6.*z+0.4*t);
    let ridge=0.5+0.5*cos(3.*phase+6.*q+0.33*t);
    let facing=mix(0.19+0.74*depth,0.4+0.34*rib+0.25*ridge,bend);
    let glancing=sin(11.3*z+phase*(1.22-0.22*bend)+0.59*t+0.49*pleat);
    let spec=pow(max(0.,glancing),12.)*(0.09+0.91*fullness);
    let shimmer=pow(max(0.,1.-abs(0.5*pleat+0.44*rhythm-0.06)),5.);
    let brilliance=(0.120+0.32*facing+0.46*a*ends+0.22*spec)*(0.41+0.58*fullness);
    let visible=mix(1.-smoothstep(0.47,0.95,z),1.-smoothstep(0.86,1.05,z),gate);
    let longitude=4.21+3.2*u+1.66*z+1.27*s.path.y+1.1*wing;
    let radial=1.28*sin(phase*3.+q*5.+0.18*t)+1.28*sin(twist+spin)+6.5*q;
    let contour=pow(max(0.,sin(17.*phase+q*34.+2.1*sin(4.*phase+3.6*q)+0.62*t)),8.);
    let pearl=pow(max(0.,cos(12.*phase+6.2*q+0.36*t)),6.);
    let nacre=pearl*(0.16+0.84*contour);
    let albedo=mix(gem(longitude+0.33*rhythm,depth),gem(radial,ridge),bend);
    let thread=pow(max(0.,sin(20.1*z+7.4*x+1.56*ruffle+0.93*t)),18.);
    let lace=0.095*thread*smoothstep(0.35,0.91,fullness)*mix(1.,1.34,bend);
    let glow=0.64*nacre*bend*vec3f(0.86,1.03,1.22);
    let echo=sin(TAU*u*6.+6.*z+0.43*t);
    let silk=pow(max(0.,cos(15.6*z-4.1*echo+0.61*t)),14.);
    let inlay=glow+silk*vec3f(0.92,0.51,0.65)*0.21*crest*(1.-bend);
    let prismatic=vec3f(0.41,0.59,0.83)*(spec*0.67+0.17*shimmer*fullness)+lace*albedo.gbr+inlay;
    let strike=a*a*(0.18+0.25*onset);
    let lit=albedo*(brilliance+edge*1.37)+prismatic+edge*(0.30+strike);
    let softness=0.505+0.155*spec+0.1*a*ends+edge*1.15;
    let vortex=1.-0.34*bend*s.passage.w*max(0.,1.-abs(sin(theta))*2.);
    let shade=1.-smoothstep(0.12,0.34,z)*(1.-smoothstep(0.35,0.6,z))*bend*0.32;
    let seal=smoothstep(0.884,1.,bend);
    let tapered=mix(0.008+0.992*smoothstep(0.,0.215,1.-side),1.,max(edge,seal));
    let attenuation=(1.-0.26*bend*smoothstep(0.69,1.,z))*
        (1.-0.16*bend*(1.-smoothstep(-0.36,0.08,xy.y)));
    let rgb=lit*visible*tapered*vortex*shade*attenuation;
    return Point(xy,softness,shimmer,rgb,a*ends);
}
@compute @workgroup_size(64)
fn weave(@builtin(global_invocation_id) tid:vec3u) {
    let id=tid.x;
    if id<SEA {
        nodes[id]=ribbon(f32(id%257u)/256.,0.415*f32(id/257u)/55.);
    } else if id<SEA+CIRCLES {
        let i=id-SEA;
        nodes[id]=ribbon(f32(i%385u)/384.,0.415+0.585*f32(1u+i/385u)/40.);
    }
}
// Pearl film between neighboring strands. The Jacobian of the local
// projection describes the grazing angle of the folded surface.
struct Film { @builtin(position) pos:vec4f, @location(0) rgb:vec3f }
fn at(rowId:u32,col:u32)->Point{
    if rowId<56u {return knots[rowId*257u+col*2u];}
    return knots[SEA+(rowId-56u)*385u+col*3u];
}
@vertex fn membrane(@builtin(vertex_index) v:u32,@builtin(instance_index) r:u32)->Film{
    let rowId=r+1u+(v&1u);
    let col=v/2u;
    let k=at(rowId,col);
    let du=(at(rowId,min(128u,col+1u)).pos-at(rowId,max(1u,col)-1u).pos)*vec2f(1.7,1.);
    let dz=at(min(95u,rowId+1u),col).pos-at(rowId-1u,col).pos;
    let inv=inverseSqrt((dot(du,du)+0.000039)*(dot(dz,dz)+0.00018));
    let caustic=1.-min(1.,abs(du.x*dz.y-du.y*dz.x)*inv);
    let fresnel=caustic*caustic;
    let p=f32(col)/128.;
    let z=f32(rowId)/95.;
    let t=s.view.z;
    let a=0.5+0.5*sin(17.*p+11.*z+0.61*t+1.21*sin(27.*p-7.5*z+0.39*t));
    let oils=mix(k.rgb.brg,k.rgb.gbr,a*a);
    let pearl=mix(k.rgb,oils,0.36+0.14*caustic);
    let flare=vec3f(0.74,0.82,1.25)*pow(a,7.)*fresnel*k.shimmer;
    let amount=(0.16+0.84*s.balance.w)*smoothstep(0.,0.09,z);
    let color=(pearl*(0.039+0.119*fresnel+0.048*a)+0.18*flare)*amount;
    return Film(vec4f(k.pos,0.,1.),color);
}
@fragment fn thinfilm(w:Film)->@location(0) vec4f{
    return vec4f(w.rgb,0.);
}

struct Wire { @builtin(position) pos:vec4f, @location(0) rgb:vec3f, @location(1) offset:f32, @location(2) width:f32, @location(3) halo:f32 }
// One triangle strip per strand gives adjacent segments the same end points.
// The two mesh densities share 32 longitudinal paths between their rows.
fn column(r:u32, c:u32)->u32{
    return select(SEA+(r-56u)*385u+c*12u+6u,r*257u+c*8u+4u,r<56u);
}
@vertex fn strand(@builtin(vertex_index) v:u32,@builtin(instance_index) instance:u32) -> Wire {
    let k=v>>1u;
    var i:u32;
    var a:u32;
    var b:u32;
    var alpha=1.;
    if instance<95u {
        let rowId=95u-instance;
        let count=select(256u,384u,rowId>=56u);
        let start=select(rowId*257u,SEA+(rowId-56u)*385u,rowId>=56u);
        i=start+k;
        a=start+max(1u,k)-1u;
        b=start+min(k+1u,count);
    } else {
        let col=instance-95u;
        i=column(k,col);
        a=column(max(1u,k)-1u,col);
        b=column(min(95u,k+1u),col);
        alpha=mix(0.34,0.08+0.29*s.path.z*s.style.x,smoothstep(48.,65.,f32(k)));
    }
    let p=knots[i];
    let before=(p.pos-knots[a].pos)*s.view.xy;
    let after=(knots[b].pos-p.pos)*s.view.xy;
    let u=before*inverseSqrt(max(dot(before,before),1e-6));
    let w=after*inverseSqrt(max(dot(after,after),1e-6));
    // Cap miter extension at tight corners of the projected surface.
    let tangent=(u+w)/max(0.5,1.+dot(u,w));
    let width=p.width*clamp(s.view.y/1140.,0.79,2.1);
    let off=select(-1.,1.,(v&1u)==1u)*(width+0.81);
    let xy=p.pos+2.*vec2f(-tangent.y,tangent.x)*off/s.view.xy;
    return Wire(vec4f(xy,0.,1.),p.rgb*alpha,off,width,0.);
}
// Cubic position and derivative give a stable, continuous foreground strip
// even at steep harmonic peaks. In-between vertices are spatial only.
@vertex fn trace(@builtin(vertex_index) vertex:u32,@builtin(instance_index) layer:u32)->Wire{
    let sample=vertex>>1u;
    let i=min(sample>>2u,255u);
    let x=f32(sample-4u*i)*0.25;
    let p=knots[i];
    let q=knots[i+1u];
    let a=knots[max(1u,i)-1u].pos;
    let b=p.pos;
    let c=q.pos;
    let d=knots[min(i+2u,256u)].pos;
    let u=0.5*(c-a);
    let v=0.5*(2.*a-5.*b+4.*c-d);
    let w=0.5*(3.*(b-c)+d-a);
    let pos=b+x*(u+x*(v+x*w));
    let velocity=(u+x*(2.*v+3.*x*w))*s.view.xy;
    let normal=normalize(vec2f(-velocity.y,velocity.x));
    let width=mix(p.width,q.width,x)*clamp(s.view.y/1130.,0.79,2.1);
    // Draw all soft shadows before any of the core. At a sharp peak
    // the broad silhouettes can cross without cutting into the trace.
    let core=layer==1u;
    let off=select(-1.,1.,(vertex&1u)==1u)*select(6.3*width,width+0.81,core);
    let xy=pos+2.*off*normal/s.view.xy;
    let color=select(vec3f(0.),mix(p.rgb,q.rgb,x),core);
    return Wire(vec4f(xy,0.,1.),color,off,width,select(1.,0.,core));
}

@fragment fn filament(w:Wire) -> @location(0) vec4f {
    let d=abs(w.offset);
    let coverage=1.-smoothstep(w.width-0.8,w.width+0.8,d);
    // Premultiplied core and soft ink outline for the direct spectrum.
    // The far lines are emitted first. Near strands absorb a little light.
    let shadow=w.halo*(1.-smoothstep(0.,w.width*6.23,d));
    return vec4f(w.rgb*coverage,max(shadow,0.093*coverage));
}
struct Gem {
    @builtin(position) pos:vec4f, @location(0) rgb:vec3f, @location(1) uv:vec2f
}
fn random(index:u32)->f32{
    let x=index*747796405u+2891336453u;
    let v=((x>>((x>>28u)+4u))^x)*277803737u;
    return f32((v>>22u)^v)/4294967296.;
}
// Attach tiny highlights to specific spectral ridges. Every particle reads
// the same row as the surface beneath it; no delayed feedback texture.
@vertex fn spark(@builtin(vertex_index) v:u32,@builtin(instance_index) id:u32)->Gem{
    let a=random(id+17u);
    let b=random(id+1031u);
    let c=random(id+3001u);
    let u=1u+u32(253.*b);
    let z=select(u32(55.*a*a),u32(39.*a),id>=880u);
    let index=select(z*257u+u,SEA+z*385u+u*3u/2u,id>=880u);
    let p=knots[index];
    let age=fract(c+s.view.z*(0.21+0.13*b));
    let depth=sin(PI*age);
    let power=smoothstep(0.02,0.58,p.pad);
    let excitation=smoothstep(0.015,0.57,s.balance.w);
    let far=0.5+0.5*sign(b-0.5)*s.balance.z;
    let glint=(0.068+0.64*power+0.19*p.shimmer)*(0.86+0.34*far);
    let gain=excitation*depth*depth*glint*(0.44+0.57*s.passage.z)*s.transport.w;
    let span=age*age*s.transport.w*(0.69+0.26*s.timbre.w);
    let offset=vec2f(0.051*sin(c*TAU+s.view.z+age*2.1),0.36+0.82*a)*span;
    let radial=p.pos-center();
    let rise=mix(offset,radial*0.91*span,s.path.z*s.style.x);
    let centerPt=p.pos+rise;
    let radius=(1.12+3.8*power+1.08*c)*clamp(s.view.y/1080.,0.82,2.);
    let uv=vec2f(f32(v&1u),f32(v>>1u))*2.-1.;
    let xy=centerPt+2.*uv*radius/s.view.xy;
    let fade=1.-smoothstep(0.89,0.988,max(abs(xy.x),abs(xy.y)));
    let color=mix(p.rgb,vec3f(0.44,0.84,1.32),0.29)*gain*1.94*fade;
    return Gem(vec4f(xy,0.,1.),color,uv);
}
@fragment fn point_light(p:Gem)->@location(0) vec4f{
    let r=dot(p.uv,p.uv);
    let a=max(0.,1.-r);
    return vec4f(p.rgb*(a*a*0.29+exp(-23.*r)),0.);
}
struct Pixel { @builtin(position) pos:vec4f,@location(0) uv:vec2f }
@vertex fn screen(@builtin(vertex_index) i:u32)->Pixel{
    let uv=vec2f(f32((i<<1u)&2u),f32(i&2u));
    return Pixel(vec4f(uv*vec2f(2.,-2.)+vec2f(-1.,1.),0.,1.),uv);
}
@fragment fn down(p:Pixel)->@location(0) vec4f{
    let e=1./vec2f(textureDimensions(ink));
    let f=vec2f(e.x,-e.y);
    let avg=textureSample(ink,linearClamp,p.uv+e)+textureSample(ink,linearClamp,p.uv-e)
            +textureSample(ink,linearClamp,p.uv+f)+textureSample(ink,linearClamp,p.uv-f);
    return avg*0.25;
}
@group(0) @binding(7) var mist:texture_2d<f32>;
fn quad(uv:vec2f,d:vec2f)->vec3f {
    let f=vec2f(d.x,-d.y);
    return 0.25*(textureSample(glow,linearClamp,uv+d).rgb+textureSample(glow,linearClamp,uv-d).rgb+
            textureSample(glow,linearClamp,uv+f).rgb+textureSample(glow,linearClamp,uv-f).rgb);
}
@fragment fn diffuse(p:Pixel)->@location(0) vec4f {
    let e=1./vec2f(textureDimensions(glow));
    let near=quad(p.uv,e*1.36);
    let mid=quad(p.uv,e*vec2f(3.85,1.42))+quad(p.uv,e*vec2f(1.73,3.49));
    let far=quad(p.uv,e*vec2f(7.61,5.49))+quad(p.uv,e*vec2f(4.49,7.85));
    let glowColor=near*0.51+mid*0.216+far*0.085;
    let xy=(p.uv-0.5)*vec2f(2.,-2.);
    let haze=exp(-dot(xy*xy,vec2f(1.6,1.83)));
    let point=xy-center();
    let aura=exp(-dot(point*point,vec2f(2.6,3.4)));
    let skylight=mix(vec3f(0.023,0.047,0.091),vec3f(0.072,0.025,0.039),s.passage.y);
    let sky=vec3f(0.007,0.005,0.026)+vec3f(0.032,0.016,0.092)*haze+
            skylight*(aura*s.balance.w*0.79);
    return vec4f(glowColor*s.style.z+sky,1.);
}
@fragment fn finish(p:Pixel)->@location(0) vec4f {
    let wire=textureLoad(ink,vec2i(p.pos.xy),0).rgb;
    let light=textureSample(glow,linearClamp,p.uv).rgb;
    let veil=textureSample(mist,linearClamp,p.uv).rgb;
    let output=1.-exp(-(1.53*wire+0.626*light*s.style.z+veil));
    return vec4f(output,1.);
}
