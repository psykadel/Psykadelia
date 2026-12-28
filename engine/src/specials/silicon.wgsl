// Silicon. A balanced H-tree on a planar die. A single impulse at the
// root can reach all 64 resonators at once, even after the circuit lifts.
const SI_GOLD=vec3f(1.119,0.507,0.093);
const SI_HOT=vec3f(1.671,1.317,0.813);
const SI_LAKE=vec3f(0.021,0.777,0.649);
const SI_ICE=vec3f(0.153,1.613,1.731);
const SI_IRIS=vec3f(0.411,0.151,1.473);
const SI_RED=vec3f(1.691,0.049,0.097);
const SI_BLACK=vec3f(0.007,0.011,0.023);

struct Silicon {
    tilt:f32, roll:f32, twist:f32, lift:f32, fold:f32, spread:f32,
    center:vec3f, height:f32, distance:f32, aspect:f32,
}

fn siCamera()->Silicon {
    let t=s.special.y;
    let id=s.special.z*0.167;
    let a=s.view.x/s.view.y;
    let rise=smoothstep(-0.573,7.379,t);
    let lift=smoothstep(9.717,14.731,t);
    let fold=smoothstep(11.57,17.97,t);
    let drift=smoothstep(16.71,23.57,t);
    let reach=smoothstep(18.19,25.91,t);
    let tilt=mix(0.913,0.177,rise)+0.951*lift-0.391*reach;
    let yaw=mix(-0.493,0.041,rise)+0.157*sin(t*0.317+id);
    let roll=0.07*cos(id+t*0.511);
    let height=1.813;
    let near=0.591+height*max(0.213,0.29/a);
    let view=0.461+height*max(1.905,1.925/a);
    let above=1.717+height*max(1.691,1.971/a);
    let close=1.317+height*max(0.737,1.081/a);
    let distance=mix(mix(near,view,rise),mix(above,close,reach),lift);
    let pan=(1.-rise)*vec2f(0.351*cos(id+t*0.49),0.289*sin(id+t*0.89));
    let center=vec3f(pan+vec2f(0.031*s.stereo.x,0.),0.053+0.613*lift+0.911*reach);
    let arc=yaw+(t-10.)*0.423*lift+0.537*drift;
    return Silicon(tilt,roll,arc,lift,fold,drift,center,height,distance,a);
}

fn siTurn(v:vec3f,c:Silicon)->vec3f {
    let a=turn(v.xy,c.twist);
    let b=turn(vec2f(a.y,v.z),-c.tilt);
    return vec3f(turn(vec2f(a.x,b.x),c.roll),b.y);
}

fn siPoint(v:vec3f,c:Silicon)->vec3f {
    return siTurn(v-c.center,c);
}

fn siClip(v:vec3f,c:Silicon)->vec4f {
    let z=c.distance-v.z;
    return vec4f(c.height*v.xy/vec2f(c.aspect,1.),z-0.129,z);
}

fn siHue(f:f32)->vec3f {
    let phase=0.671*f-0.031+0.037*sin(0.317*s.special.y+s.special.z);
    let offset=vec3f(0.,4.189,2.094);
    let prism=0.5+0.5*cos(offset+phase*TAU);
    let dye=0.017+prism*prism*1.47;
    let warm=mix(SI_RED,SI_GOLD,smoothstep(0.091,0.381,f));
    let blue=mix(SI_ICE,SI_IRIS,smoothstep(0.61,0.97,f));
    return mix(mix(warm,blue,smoothstep(0.33,0.621,f)),dye,0.237);
}

// Binary heap. 1 is the root, 64..127 are the leaves. Each bit chooses
// the sign of one displacement. Omit the lower bits of an interior node.
struct SiNode {
    planar:vec3f, raised:vec3f, key:f32, step:f32,
}
fn siAddress(node:u32)->SiNode {
    let depth=31u-countLeadingZeros(node);
    let delta=6u-depth;
    let slots=(node<<delta)&63u;
    let flags=vec3u(32u,8u,2u);
    let digitX=2.*vec3f((vec3u(slots)/flags)&vec3u(1u))-1.;
    let digitY=2.*vec3f((vec3u(2u*slots)/flags)&vec3u(1u))-1.;
    let left=vec3f(select(vec3u(0u),vec3u(1u),flags>=vec3u(1u<<delta)));
    let right=vec3f(select(vec3u(0u),vec3u(1u),flags>=vec3u(2u<<delta)));
    let x=digitX*left;
    let y=digitY*right;
    let units=vec3f(0.4,0.2,0.1);
    let p=vec3f(dot(units,x),dot(units,y),0.019);
    let q=vec3f(2.*x.x+x.z,2.*y.x+y.y,2.*x.y+y.z)*0.239;
    let key=0.5+0.625*(p.x+p.y*0.125);
    return SiNode(p,q,key,f32(depth));
}

fn siLift(node:SiNode,c:Silicon)->vec3f {
    // Separate the four layers before closing the gaps between columns.
    let spring=smoothstep(0.389,0.97,c.fold);
    let a=mix(node.planar.xy,node.raised.xy,spring);
    let energy=sampleHistory(node.key,0.);
    let signal=sampleDetail(node.key*127.,0);
    let pan=signal.x*2.-1.;
    let press=satur(energy)*(0.37+0.13*pan)+0.631*signal.z;
    let wobble=sin(0.63*s.special.y+11.71*node.key);
    let expand=1.+(0.107*press+0.071*wobble)*c.spread;
    let carrier=0.059+0.089*c.lift+0.219*c.spread;
    let sound=press*carrier/(0.669+press)*select(0.11,1.,node.step>=6.);
    let z=node.planar.z+1.517*c.lift+node.raised.z*c.fold;
    let origin=vec3f(a*expand,z+sound+0.071*c.spread*wobble);
    return origin;
}

fn siTrack(bank:u32,lane:f32)->f32 {
    let f=(lane+0.5)*0.125;
    if bank==0u {return 0.801+0.191*f;}
    if bank==2u {return 0.193-0.187*f;}
    return 0.041+0.917*select(f,1.-f,bank==1u);
}

fn siPulse(level:f32)->f32 {
    let phase=fract(s.wheel.x*0.5-level/12.);
    let edge=min(phase,1.-phase);
    return pin(edge,0.077);
}

struct SiCarrier {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) surfacePoint:vec3f,
    @location(1) @interpolate(perspective,centroid) normal:vec3f,
    @location(2) @interpolate(perspective,centroid) local:vec3f,
    @location(3) @interpolate(flat) ids:vec4u,
    @location(4) @interpolate(flat) signal:vec4f,
    @location(5) @interpolate(flat) lens:vec4f,
}

@vertex fn siDie(@location(0) point:vec4i,@location(1) normal:vec4f,
                 @location(2) ids:vec4u)->SiCarrier {
    let c=siCamera();
    let tag=ids.y;
    let index=ids.z;
    let bind=vec3f(point.xyz)*(2./32767.);
    var p=bind;
    var local=bind;
    var key=satur(0.5+p.x*0.29);
    if tag>=3u {key=siTrack(index/8u,f32(index%8u));}
    if tag>=6u {
        let node=siAddress(index+64u);
        local=bind-node.planar;
        key=node.key;
        p=siLift(node,c)+local;
    }
    let attack=sampleDetail(127.*key,0);
    let live=sampleHistory(key,0.);
    let age=7.+f32(index%8u)*8.;
    let memory=sampleHistory(key,age);
    let stereo=live*(attack.x*2.-1.);
    if tag==5u {p.z+=smoothstep(-0.039,0.089,p.z)*(0.063*live+0.111*attack.z);}
    let v=siPoint(p,c);
    let n=siTurn(normal.xyz,c);
    let sound=vec4f(live,memory,stereo,attack.z);
    let lens=vec4f(c.distance,c.lift,key,live*attack.y);
    return SiCarrier(siClip(v,c),v,n,local,ids,sound,lens);
}

fn siChase(v:vec3f,n:vec3f,base:vec3f)->vec3f {
    let r=reflect(-v,n);
    let warm=pin(r.x+0.113*r.z,0.233);
    let cool=pin(r.y-0.319,0.201);
    let dark=pin(r.x-0.513,0.067);
    let key=pin(r.x+0.511*r.y-0.739,0.037);
    let rim=pin(r.x+r.y+0.57,0.031);
    let f=1.-satur(dot(v,n));
    let grain=0.37+0.517*warm+0.137*cool+0.391*dark;
    let light=0.659*grain+0.079*n.y+0.097*n.z;
    return base*max(0.073,light)+SI_HOT*(0.79*key+0.137*cool)+SI_ICE*(0.31*rim+0.17*f*f);
}

// An interference colour changes with view angle and film thickness.
// The orthogonal bus, wells and fine fingers use the same die coordinates.
fn siMask(p:SiCarrier,v:vec3f,n:vec3f)->vec3f {
    let local=p.local.xy/0.091;
    let uv=abs(local);
    let id=f32(p.ids.z);
    let f=p.lens.z;
    let k=p.signal;
    let d=dot(v,n);
    let grid=pin(uv.x-0.857,0.029)+pin(uv.y-0.857,0.029);
    let trunk=pin(local.x-0.071*k.z,0.037);
    let bridge=pin(uv.y-0.631,0.041);
    let stripe=0.51+0.491*cos(31.41*uv.x+0.713*id);
    let metal=0.637+0.363*cos(27.1*uv.y+0.711*id);
    let pad=length((uv-vec2f(0.49,0.389))*vec2f(1.,1.47));
    let well=1.-smoothstep(0.257,0.291,pad);
    let fingers=well*stripe*metal;
    let wire=0.711*grid+0.637*bridge+0.311*trunk;
    let hue=siHue(f);
    let angle=TAU*(1.93*d+id*0.113+0.13*k.x+well*0.37);
    let oxide=0.5+0.5*cos(angle+vec3f(0.,4.19,2.09));
    let bank=SI_BLACK+oxide*(0.11+0.037*stripe+fingers*0.53);
    let voltage=0.107+0.683*k.x+1.273*k.w;
    let links=SI_GOLD*wire*(0.131+0.7*k.y);
    let rays=hue*(0.157+well*0.61+wire)*voltage;
    let shift=SI_ICE*p.lens.w*(0.091+0.369*stripe);
    return bank+links+rays+shift;
}

// Each island leaves a slowly decaying copy of its voltage on the
// exposed bed. The four sides of the ring look back to different times.
fn siMemory(p:SiCarrier)->vec3f {
    let q=p.local.xy;
    let uv=q*5.;
    let id=clamp(floor(uv),vec2f(-4.),vec2f(3.));
    let d=uv-id-0.5;
    let key=0.5+0.125*(id.x+0.5+(id.y+0.5)*0.125);
    let r=length(d);
    let lag=17.+157.*r;
    let memory=sampleHistory(key,lag);
    let detail=sampleDetail(key*127.,0);
    let edge=sampleHistory(key,0.);
    let width=clamp(0.419*5.*p.lens.x/s.view.y,0.019,0.103);
    let sqr=max(abs(d.x),abs(d.y));
    let rim=pin(sqr-0.411,0.021+width);
    let film=1.-smoothstep(0.39,0.49,sqr);
    let gate=pin(sqr-0.151-0.137*memory,0.031+width);
    let lead=pin(min(abs(q.x),abs(q.y)),0.033);
    let pulse=fract(1.57*length(q)-fract(s.wheel.x*0.5));
    let ray=pin(pulse-0.5,0.077);
    let lamp=pin(r,0.079+0.151*edge)*(0.171+0.731*edge+0.53*detail.z);
    let facet=film*(0.091+0.87*gate)*memory;
    let current=0.057+rim*(0.103+0.113*edge)+lamp+facet;
    return siHue(key)*current+SI_ICE*lead*(0.137+0.61*ray)+SI_GOLD*ray*0.519*memory;
}

@fragment fn siPlate(p:SiCarrier)->@location(0) vec4f {
    let tag=p.ids.y;
    let finish=p.ids.x;
    let k=p.signal;
    let v=normalize(vec3f(0.,0.,p.lens.x)-p.surfacePoint);
    let n=normalize(p.normal);
    let key=p.lens.z;
    let hue=siHue(key);
    let level=k.x+1.39*k.w;
    var paint=vec3f(0.017,0.041,0.057);
    if finish==0u {paint=SI_BLACK;}
    if finish==1u {paint=SI_GOLD*(0.711+0.289*noise3(p.local*113.));}
    if finish==6u {paint=vec3f(0.417,0.519,0.571);}
    var col=siChase(v,n,paint);
    if tag==1u {
        if finish==3u {col=SI_ICE*(0.39+1.27*level);}
        if finish==0u || finish==2u {
            col=col*0.619+paint*(0.481+0.371*noise3(p.local*131.));
        }
    } else if tag==2u {
        col=col*0.153+siMemory(p)*p.lens.y;
    } else if tag<6u {
        let bias=0.597+0.313*k.z;
        let bus=pin(abs(p.local.z+0.149),0.047);
        col+=hue*(level*bias+0.31*k.y)*(0.217+bus);
        if tag==5u {col+=hue*1.37*level+SI_HOT*0.217;}
        if tag==3u {col+=hue*1.47*level*pin(p.local.z+0.381,0.057);}
    } else if tag==6u {
        col=0.31*col+hue*(0.157+0.91*k.y+0.439*level);
    } else if tag==7u {
        col=siMask(p,v,n);
    } else {
        col=SI_HOT*(0.33+1.93*level+siPulse(6.)*1.21)+0.43*col;
    }
    return vec4f(col,1.);
}

struct SiBranch {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) uv:vec2f,
    @location(1) @interpolate(flat) voltage:vec4f,
    @location(2) @interpolate(flat) hue:vec3f,
}

@vertex fn siConductor(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->SiBranch {
    let c=siCamera();
    let node=i+1u;
    let a=siAddress(max(node/2u,1u));
    let b=siAddress(node);
    let u=f32(v/2u)/12.;
    let side=select(1.,-1.,v%2u==0u);
    let key=b.key;
    let signal=sampleDetail(key*127.,0);
    let wave=sampleHistory(key,0.);
    let past=sampleHistory(key,9.*b.step+3.);
    let ground=vec3f(0.,0.,-0.071);
    let start=select(siLift(a,c),ground,i==0u);
    let end=siLift(b,c);
    let x=siPoint(start,c);
    let y=siPoint(end,c);
    let t=y.xy*(c.distance-x.z)-x.xy*(c.distance-y.z);
    let n=vec2f(-t.y,t.x)*inverseSqrt(max(0.000001,dot(t,t)));
    let width=0.013-0.0013*b.step+0.008*wave+0.007*signal.z;
    let z=0.103*wave*u*(1.-u);
    let local=mix(start,end,u)+vec3f(0.,0.,z);
    let pos=siPoint(local,c)+vec3f(n*width*side,0.);
    let voltage=vec4f(wave,signal.z,past,signal.x*2.-1.);
    return SiBranch(siClip(pos,c),vec2f(side,b.step-1.+u),voltage,siHue(key));
}

@fragment fn siCharge(p:SiBranch)->@location(0) vec4f {
    let k=p.voltage;
    let core=pin(p.uv.x-k.w*0.193,0.441);
    let pulse=siPulse(p.uv.y);
    let intensity=0.191+1.313*k.x+0.413*k.z+1.691*k.y;
    let jacket=SI_GOLD*(0.27+0.51*core);
    let current=p.hue*intensity*(0.391+core);
    let heat=SI_HOT*(0.17+core)*pulse*(0.513+intensity);
    return vec4f(jacket+current+heat,1.);
}

struct SiSpark {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) st:vec2f,
    @location(1) @interpolate(flat) hue:vec3f,
    @location(2) @interpolate(flat) watts:f32,
}

// A pinprick advances to the next fork every sixth of a beat. Taper
// the hand-off on both sides of the fork, keeping one pinprick at rest.
@vertex fn siElectron(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->SiSpark {
    let node=i+1u;
    let b=siAddress(node);
    let phase=fract(s.wheel.x*0.5)*12.;
    let u=phase-12.*floor((phase-b.step+7.)/12.)+1.-b.step;
    let glow=smoothstep(-0.37,0.13,u)*(1.-smoothstep(0.87,1.37,u));
    var out:SiSpark;
    if glow<0.001 {
        out.pos=vec4f(0.,0.,-1.,1.);
        return out;
    }
    let c=siCamera();
    let wave=sampleHistory(b.key,0.);
    let strike=sampleDetail(127.*b.key,0);
    let a=siAddress(max(node/2u,1u));
    let start=select(siLift(a,c),vec3f(0.,0.,-0.071),i==0u);
    let end=siLift(b,c);
    let progress=satur(u);
    let z=0.103*wave*progress*(1.-progress);
    let local=mix(start,end,progress)+vec3f(0.,0.,z);
    let center=siPoint(local,c);
    let theta=f32(v/2u)*PI/8.;
    let side=select(1.,-1.,v%2u==0u);
    let st=vec2f(cos(theta),side*sin(theta));
    let spark=0.39*wave+0.619*strike.z;
    let size=glow*(0.037-0.002*b.step+0.013*spark+0.007*c.lift);
    let xyz=center+size*vec3f(st,0.73);
    return SiSpark(siClip(xyz,c),st,siHue(b.key),1.+spark);
}

@fragment fn siSpark(p:SiSpark)->@location(0) vec4f {
    let r=satur(1.-dot(p.st,p.st));
    let hue=mix(p.hue,SI_HOT,r);
    let glint=0.391+0.711*r+1.69*r*r;
    return vec4f(hue*glint*p.watts,1.);
}

fn siInverse(p:vec3f,c:Silicon)->vec3f {
    let a=turn(p.xy,-c.roll);
    let b=turn(vec2f(a.y,p.z),c.tilt);
    return vec3f(turn(vec2f(a.x,b.x),-c.twist),b.y);
}

// The feet of the package land on a larger printed circuit. Route each
// signal through a dogleg and a plated hole into an outer pair of buses.
fn siBoard(ray:vec3f,c:Silicon,background:vec3f)->vec3f {
    let eye=c.center+siInverse(vec3f(0.,0.,c.distance),c);
    let r=siInverse(ray,c);
    let dist=-(eye.z+0.405)/min(-0.017,r.z);
    let p=eye.xy+dist*r.xy;
    let f=length(p);
    let visible=1.-smoothstep(3.117,9.71,f);
    let w=0.971*dist/(s.view.y*c.height);
    let vertical=abs(p.y)>abs(p.x);
    let row=select(p.y,-p.x,vertical);
    let forward=select(p.x,p.y,vertical);
    let bank=select(0u,1u,vertical)+select(0u,2u,forward<0.);
    let y=sign(forward)*row;
    let x=abs(forward)-1.493;
    let width=0.283+0.047*clamp(x,0.,2.);
    let address=y/width+3.5;
    let index=clamp(floor(address+0.5),0.,7.);
    let hint=seedAt(vec2f(index,f32(bank)));
    let key=siTrack(bank,index);
    let at=0.743+0.739*hint;
    let axis=(address-index)*width;
    let elbow=x-at;
    let radius=length(vec2f(elbow,axis));
    let via=pin(radius-0.069,0.019+w);
    let path=pin(axis,0.016+w);
    let partner=pin(abs(axis)-0.107,0.007+w);
    let foot=max(abs(x-0.089)*0.61,abs(axis));
    let contact=1.-smoothstep(0.071-w,0.081+w,foot);
    let hole=1.-smoothstep(0.023,0.057+w,radius);
    let end=1.-smoothstep(1.971,2.41,x);
    let start=smoothstep(-0.271,-0.059,x);
    let strength=end*start*0.021/(w+0.021);
    let trace=strength*(1.-hole)*(path+0.311*partner+0.857*via);
    let creep=sampleHistory(key,1.+min(231.,max(0.,x)*53.));
    let edge=sampleHistory(key,0.);
    let wave=sampleDetail(key*127.,0);
    let hue=siHue(key);
    let light=0.49*edge+0.71*wave.z+0.071;
    let copper=SI_GOLD*(0.073*trace+0.313*contact);
    let silk=sin(53.*p.x)*sin(53.*p.y)*(1.-smoothstep(0.021,0.057,w));
    let fine=0.31*noise2(p*27.)+0.037*silk;
    let mask=vec3f(0.007,0.039,0.047)*(0.719+fine);
    let ghost=pin(axis,0.097+w)*strength;
    let curve=0.411*creep+0.311*light+0.031;
    let line=hue*(trace*curve+0.231*ghost*light);
    let wafer=mix(SI_BLACK,SI_LAKE,0.057);
    let grid=abs(fract(p*3.57)-0.5);
    let pad=pin(max(grid.x,grid.y)-0.257,0.031+1.9*w);
    let puncture=pin(length(grid)-0.117,0.019+1.91*w);
    let edgeMask=(1.-smoothstep(0.017,0.091,w))*satur(abs(address-3.5)-3.89);
    let stamp=edgeMask*wafer*(0.213+0.613*pad+1.317*puncture);
    let front=mask+stamp+copper+line+via*end*SI_HOT*creep*0.19;
    let film=1.-0.31*c.lift;
    return mix(background,front,visible*film);
}

@fragment fn siLab(p:Pixel)->@location(0) vec4f {
    let q=(p.uv*2.-1.)*vec2f(s.view.x/s.view.y,1.);
    let t=s.special.y;
    let h=0.23+0.097*t;
    let turntable=turn(q,0.31*h);
    let key=satur(p.uv.x);
    let veil=weaveCloud(1.217*turntable+vec2f(1.1,h));
    let x=turntable.x+0.137*sin(0.31*t);
    let mist=pin(x-turntable.y*0.63,0.451);
    let shade=0.013+0.097*veil+0.067*mist;
    let center=pin(length(q),1.37);
    let star=dust(turntable*27.,0.63*t);
    let power=sampleHistory(key,2.+78.*p.uv.y);
    let col=mix(SI_IRIS,SI_LAKE,smoothstep(-0.49,0.66,x));
    let film=col*shade*(0.53+0.531*center);
    let c=siCamera();
    let background=SI_BLACK+film+siHue(key)*star*(0.37+0.731*power);
    let ray=vec3f(q.x,-q.y,-c.height)/c.height;
    return vec4f(siBoard(ray,c,background),1.);
}
