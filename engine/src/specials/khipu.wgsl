// Khipu. A musical record in cords. Four strands play four adjacent
// bands, and the knots below each attachment bear its recent history.
// The design encodes only this sound, not historical khipu notation.
const KH_GOLD=vec3f(1.513,0.509,0.071);
const KH_RED=vec3f(0.891,0.017,0.091);
const KH_MINT=vec3f(0.009,0.671,0.619);
const KH_BLUE=vec3f(0.039,0.139,0.679);
const KH_PEARL=vec3f(1.217,0.949,0.71);
const KH_DARK=vec3f(0.011,0.019,0.036);

struct KhPlan {
    t:f32, sun:f32, near:f32, fit:f32, curve:f32, radius:f32,
    tilt:f32, base:f32, weight:f32, phase:f32,
}

fn khPlan()->KhPlan {
    let t=s.special.y;
    let aspect=s.view.x/s.view.y;
    let near=1.-smoothstep(1.13,8.91,t);
    let sun=smoothstep(9.731,16.81,t);
    // Close on the eye of the weave only after the whole wheel has
    // had time to turn in view, even in a narrow window.
    let fit=min(1.,aspect*1.023)*(1.+0.617*smoothstep(19.91,26.83,t));
    let phase=s.special.z*0.221;
    let curve=mix(0.231+0.079*cos(0.579*t+phase),PI,sun);
    let span=mix(aspect*(0.961+0.931*near),0.877*fit,sun);
    let radius=span/curve;
    let base=mix(0.607+0.223*near,-0.877*fit/PI,sun);
    let tilt=mix(0.081*cos(0.381*t+phase),0.213*(t-15.73),sun)+0.011*s.stereo.x;
    let weight=mix(min(1.,aspect*0.69)*(1.+near*0.971),0.71*fit,sun);
    return KhPlan(t,sun,near,fit,curve,radius,tilt,base,weight,phase);
}

fn khShade(id:u32)->vec3f {
    let section=(id/4u+u32(s.special.z))%8u;
    let slot=id%4u;
    let hue=(section+select(slot,0u,slot==3u))%6u;
    if hue==0u { return KH_RED; }
    if hue==1u { return KH_GOLD; }
    if hue==2u { return KH_PEARL; }
    if hue==3u { return KH_BLUE; }
    if hue==4u { return KH_MINT; }
    return vec3f(1.07,0.177,0.027);
}

struct KhPath {
    root:vec2f, across:vec2f, axis:vec2f, span:f32, swing:f32, phase:f32, key:f32,
}

fn khCut(u:f32,c:KhPlan)->vec2f {
    let a=c.curve*u;
    let pivot=vec2f(0.,c.base+c.radius);
    let p=pivot+c.radius*vec2f(sin(a),-cos(a));
    return turn(p,c.tilt)+vec2f(0.317*c.near*c.fit*sin(0.37*c.t+c.phase),0.);
}

fn khPath(i:u32,c:KhPlan)->KhPath {
    let slot=f32(i);
    let mode=f32(i%4u)-1.5;
    let u=(slot+0.5-0.103*mode)/16.-1.;
    let a=c.curve*u+c.tilt;
    let phase=c.phase+0.839*slot;
    let across=vec2f(cos(a),sin(a));
    let axis=vec2f(across.y,-across.x);
    let bow=cos(phase+1.17*c.t);
    let kick=(s.marks[0]-0.151*(1.+u))*9.473;
    let wave=min(1.,dot(s.marks[1],vec4f(1.)/(1.+kick*kick)));
    let scale=mix(1.213+0.629*c.near,0.497*c.fit,c.sun);
    let stagger=0.131*cos(PI*slot*0.5)+0.117*sin(4.71*slot+1.731);
    let shape=0.913+stagger*(1.-0.57*c.sun)+0.067*bow+0.093*wave+0.071*s.lead.z;
    let span=shape*scale;
    let swing=0.061*sin(0.281*slot+1.117*c.t)+0.027*s.stereo.x+0.029*s.gesture.y;
    return KhPath(khCut(u,c),across,axis,span,swing,phase,(slot*4.+1.5)/127.);
}

fn khDrop(p:KhPath,t:f32,c:KhPlan)->vec2f {
    let twist=sin(c.t*1.193+0.297*p.phase+4.11*t);
    let drift=p.swing*t+twist*t*t*(0.081+0.223*c.sun);
    return p.root+p.span*(p.axis*t+p.across*drift);
}

struct KhYarn {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) color:vec3f,
    @location(1) @interpolate(perspective,centroid) normal:vec3f,
    @location(2) @interpolate(perspective,centroid) fiber:vec4f,
}

fn khCord(pos:vec2f,z:f32,color:vec3f,n:vec2f,gauge:f32,thread:f32,note:f32,lag:f32)->KhYarn {
    let place=vec4f(pos.x*s.view.y/s.view.x,pos.y,z,1.);
    return KhYarn(place,color,vec3f(n*gauge,0.),vec4f(thread,note,lag,gauge));
}

@vertex fn khPly(@builtin(vertex_index) v:u32,@builtin(instance_index) id:u32)->KhYarn {
    let c=khPlan();
    let i=id/4u;
    let lane=id%4u;
    let path=khPath(i,c);
    let u=f32(v/2u)/96.;
    let side=2.*f32(v%2u)-1.;
    let key=f32(id)/127.;
    let level=sampleHistory(key,0.);
    let lag=sampleHistory(key,204.*u);
    let detail=sampleDetail(f32(id),0);
    let ink=khShade(i);
    let dye=select(ink,mix(ink,KH_PEARL,0.71),lane==1u);
    let phase=0.5*PI*f32(lane)+u*(59.47-12.19*c.sun)-c.t*0.911+path.phase;
    let lay=0.0079+0.006*level+0.0057*lag+0.003*detail.z;
    let thickness=(0.0059+0.003*lag)*c.weight;
    let shift=lay*c.weight*(cos(phase)+0.317*(detail.x-0.5)*level+0.571*detail.y*cos(0.49*phase));
    let pixel=khDrop(path,u,c)+path.across*(shift+thickness*side);
    let z=0.479-0.027*sin(phase);
    return khCord(pixel,z,dye,path.across,side,71.*u+0.31*f32(lane),level+0.331*detail.z,lag);
}

@vertex fn khHeader(@builtin(vertex_index) v:u32,@builtin(instance_index) id:u32)->KhYarn {
    let c=khPlan();
    let f=f32(v/2u)/512.;
    let side=2.*f32(v%2u)-1.;
    let u=(2.*f-1.)*(1.137-0.137*c.sun);
    let x=f32(id);
    let a=c.curve*u+c.tilt;
    let n=vec2f(sin(a),-cos(a));
    let key=satur(0.5+0.5*u);
    let level=sampleHistory(key,0.);
    let lag=sampleHistory(key,31.);
    let spin=TAU*(24.*f+x/5.)+0.931*sin(0.997*c.t);
    let strand=0.023+0.007*level;
    let bead=0.016+0.003*lag;
    let pos=khCut(u,c)+n*(strand*cos(spin)+bead*side)*c.weight;
    let dye=select(KH_GOLD,KH_RED,id==1u || id==4u);
    return khCord(pos,0.381-0.029*sin(spin),dye,n,side,171.*f+x,level,lag);
}

@vertex fn khTassel(@builtin(vertex_index) v:u32,@builtin(instance_index) id:u32)->KhYarn {
    let c=khPlan();
    let u=f32(v/2u)/16.;
    let side=2.*f32(v%2u)-1.;
    let i=id/9u;
    let lane=0.25*f32(id%9u)-1.;
    let seed=seedAt(vec2f(f32(id),s.special.z));
    let path=khPath(i,c);
    let level=sampleHistory(path.key,0.);
    let old=sampleHistory(path.key,211.+21.*seed);
    let spread=lane*(0.009+u*(0.024+0.051*old+0.029*s.stereo.y));
    let fray=0.009*u*sin(3.73*u+c.t*2.13+7.33*seed);
    let wind=u*0.143*path.swing;
    let dash=(0.093+0.119*seed+0.101*level)*u;
    let push=spread+fray+wind+(0.0037-0.0023*u)*side;
    let pos=khDrop(path,1.,c)+c.weight*(path.across*push+path.axis*dash);
    let dye=mix(khShade(i),KH_PEARL,0.59*sq(lane));
    return khCord(pos,0.47+0.021*lane,dye,path.across,side,11.*u,level,old);
}

@vertex fn khTie(@location(0) point:vec4i,@location(1) normal:vec4f,
                 @location(2) codes:vec4u,@builtin(instance_index) id:u32)->KhYarn {
    let c=khPlan();
    let i=id/5u;
    let j=id%5u;
    let p=khPath(i,c);
    let delay=f32(j)*45.;
    let slot=f32(j);
    let u=0.041+0.223*slot+0.033*sin(p.phase+2.139*slot);
    let raw=vec3f(point.xyz)*(2./32767.);
    let h=sampleHistory(p.key,delay);
    let lane=detailHistory(p.key,delay);
    let wave=sampleHistory(p.key,0.);
    let size=min(1.+0.417*u*c.sun,1.43)*(0.026+0.041*h+0.017*lane.z)*c.weight;
    let roll=0.49*sin(c.t+p.phase+3.11*slot)+0.79*(lane.x-0.5)*h;
    let spin=p.phase+slot+0.371*sin(1.13*c.t+slot)+0.73*lane.y;
    let start=khRotate(raw,roll,spin,p);
    let n=khRotate(normal.xyz,roll,spin,p);
    let pos=khDrop(p,u,c)+size*start.xy;
    let xyz=vec4f(pos.x*s.view.y/s.view.x,pos.y,0.29-start.z*0.077,1.);
    let dye=select(mix(khShade(i),KH_GOLD,0.23),KH_PEARL,j==0u || j==4u);
    return KhYarn(xyz,dye,n,vec4f(17.*raw.x+7.*raw.y,wave,h+0.59*lane.z,2.));
}

fn khRotate(q:vec3f,roll:f32,spin:f32,p:KhPath)->vec3f {
    let a=turn(q.xz,roll);
    let b=turn(vec2f(a.x,q.y),spin);
    return vec3f(p.across*b.x-p.axis*b.y,a.y);
}

@fragment fn khFiber(p:KhYarn)->@location(0) vec4f {
    let yarn=p.fiber.w<1.71;
    let arc=sqrt(satur(1.-sq(p.fiber.w)));
    let n=normalize(p.normal+vec3f(0.,0.,select(0.001,arc,yarn)));
    let light=satur(dot(n,vec3f(-0.43+0.337*s.stereo.x,0.571,0.681)));
    let back=satur(dot(n,vec3f(0.891,-0.33,-0.29)));
    let grain=noise2(p.pos.xy*0.591);
    let thread=p.fiber.x+0.377*p.fiber.w;
    let wool=cos(TAU*thread)*(1.-smoothstep(0.27,0.71,fwidth(thread)));
    let pulse=0.419*p.fiber.y+0.831*p.fiber.z;
    let fuzz=(0.89+0.171*grain+0.119*wool);
    let dye=p.color*(0.071+0.617*light+0.289*back);
    let fire=mix(KH_GOLD,p.color,0.739)*pulse*(0.29+0.719*light);
    let glint=KH_PEARL*sq(sq(light))*(0.093+0.357*pulse);
    let aura=KH_MINT*back*0.219*(0.53+s.stereo.y);
    return vec4f((dye+fire+glint+aura)*fuzz,1.);
}

// The warp and weft stay fixed while the pendants travel over them.
@fragment fn khIndigo(p:Pixel)->@location(0) vec4f {
    let c=khPlan();
    let q=(p.uv-0.5)*vec2f(2.*s.view.x/s.view.y,-2.);
    let r=length(q)/c.fit;
    let weave=(q.x+q.y)*139.;
    let linen=0.731+0.311*noise2(q*193.)+0.071*sin(weave)*cos(209.*q.x);
    let w=turn(q,PI*0.25);
    let tile=abs(fract(w*2.319)-0.5);
    let diamond=pin(max(tile.x,tile.y)-0.317,0.029);
    let heart=0.067+0.011*s.rhythm.x;
    let ember=0.211*pin(r-0.23,0.157)+0.981*pin(r-heart,0.011);
    let azimuth=atan2(q.y,q.x+0.00001);
    let a=azimuth+0.471*c.t+0.137*s.gesture.y;
    let glint=sq(cos(8.*a+7.*r));
    let beams=sq(sq(glint));
    let spark=smoothstep(0.031,0.067,r)*pin(r-0.101,0.031+0.043*glint);
    let center=(KH_PEARL+KH_GOLD)*(0.61+0.39*s.lead.z)*spark*beams;
    let halo=pin(r-0.991-0.061*sin(8.*a+3.91*r),0.291)*sq(glint);
    let shade=mix(KH_DARK,vec3f(0.063,0.019,0.141),smoothstep(0.07,0.77,r));
    let ink=mix(KH_BLUE,KH_RED,c.sun);
    let storm=pin(q.y+0.63,0.39)*0.087;
    let wake=(s.marks[0]-0.611*max(0.,r-0.29))*7.03;
    let roll=dot(s.marks[1],vec4f(1.)/(1.+wake*wake));
    let colors=mix(KH_RED,KH_BLUE,0.53+0.27*sin(8.31*r-0.77*c.t));
    let breath=0.21+0.271*roll+0.137*s.stereo.y;
    let edge=pin(r-1.133+0.109*glint,0.041);
    let curtain=colors*breath*(0.71*halo+0.19*edge+0.241*pin(r-1.,0.43));
    let glow=smoothstep(0.707,0.977,c.sun)*(KH_GOLD*ember+center)+c.sun*curtain;
    return vec4f((shade+ink*(0.021*diamond+storm)+glow)*linen,1.);
}

// Subsidiary threads start behind the longer pendants. The outer pairs
// catch adjacent tassels as the header bends. Two inner ranks make a
// moving wheel of crossed threads inside it when the ends finally meet.
@vertex fn khLink(@builtin(vertex_index) v:u32,@builtin(instance_index) id:u32)->KhYarn {
    let c=khPlan();
    let i=id/4u;
    let lane=id%4u;
    let f=f32(lane);
    let inner=lane<2u;
    let t=f32(v/2u)/48.;
    let side=2.*f32(v%2u)-1.;
    let path=khPath(i,c);
    let k=f32(id)/127.;
    let now=sampleHistory(k,0.);
    let lag=sampleHistory(k,27.+137.*t);
    let u=0.26+f*0.139;
    let hinge=smoothstep(0.061,0.911,c.sun);
    let tie=khDrop(path,mix(u,select(0.791,0.,inner),hinge),c);
    let extend=khDrop(path,1.+0.117*cos(path.phase+f),c);
    let pendant=extend+path.across*c.weight*(0.093*sin(f*3.381+path.phase+c.t));
    let span=select(5u,11u,inner);
    let step=select(span,32u-span,(lane%2u)==0u);
    let next=khPath((i+step)%32u,c);
    let outside=khDrop(next,select(0.847,0.,inner),c);
    let end=mix(pendant,outside,hinge);
    let bias=select(-0.129,0.13,lane%2u==0u);
    let open=bias*(1.-hinge)+0.071*(0.5+now)*cos(path.phase);
    let bow=path.across*open+path.axis*hinge*select(0.059,0.017,inner);
    let line=mix(tie,end,t)+bow*4.*t*(1.-t);
    let tangent=end-tie+4.*bow*(1.-2.*t);
    let n=normalize(vec2f(-tangent.y,tangent.x)+vec2f(0.0001,0.));
    let width=(0.0023+0.0017*lag+0.0011*now)*c.weight;
    let shade=mix(khShade(i),select(KH_BLUE,KH_GOLD,inner),0.571*hinge);
    let strength=0.211+0.493*hinge+0.161*lag;
    return khCord(line+n*width*side,0.611+0.01*f,shade*strength,n,side,t*53.,0.411*now,lag*0.43);
}
