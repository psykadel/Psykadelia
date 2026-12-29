// ANURA. From a swimming comma to a poison-dart frog. Each
// stage hands the same call to a new part of the voxel figure.
const AN_INK=vec3f(0.003,0.009,0.023);
const AN_DARK=vec3f(0.007,0.061,0.117);
const AN_JADE=vec3f(0.011,0.417,0.291);
const AN_LIME=vec3f(0.671,1.371,0.171);
const AN_MINT=vec3f(0.039,1.311,0.817);
const AN_GLASS=vec3f(0.093,0.879,1.571);
const AN_INDIGO=vec3f(0.069,0.093,0.713);
const AN_GOLD=vec3f(1.739,1.031,0.017);
const AN_LAVA=vec3f(1.431,0.161,0.019);
const AN_DEW=vec3f(1.879,1.993,1.891);
const AN_PINK=vec3f(1.317,0.039,0.419);
const AN_FLOOR=-0.3705;

fn anMark(i:u32,lag:f32)->f32 {
    let age=s.marks[i];
    let d=(age-lag-0.073)*9.73;
    return dot(s.marks[i+1u],smoothstep(vec4f(-0.039),vec4f(0.103),age)/(1.+d*d));
}

fn anRoom(p:vec3f,a:vec3f)->vec3f {
    let q=turn(p.xz,a.x);
    let v=turn(vec2f(p.y,q.y),a.y);
    return vec3f(turn(vec2f(q.x,v.x),a.z),v.y);
}

fn anBend(p:vec3f,a:f32)->vec3f {
    return vec3f(p.x,turn(p.yz,a));
}

struct AnView {
    angles:vec3f,
    look:vec3f,
    origin:vec3f,
    lens:vec2f,
    growth:f32,
    launch:f32,
    jump:f32,
}

fn anView()->AnView {
    let t=s.special.y;
    let a=s.view.x/s.view.y;
    let growth=smoothstep(3.73,12.937,t);
    let land=smoothstep(11.91,15.733,t);
    let leap=satur((t-18.17)/3.413);
    let launch=smoothstep(0.,0.331,leap)*(1.-smoothstep(0.61,1.,leap));
    let jump=4.*leap*(1.-leap);
    let jumpZ=leap*2.793;
    let swim=1.-smoothstep(7.1,14.317,t);
    let z=-4.517*(1.-smoothstep(0.,14.317,t))+jumpZ;
    let y=0.137*swim*sin(t*1.773)+0.917*jump;
    let x=swim*(0.19*sin(t*1.117)+0.059*s.stereo.x);
    let paddle=smoothstep(5.1,8.61,t)*(1.-smoothstep(10.91,14.31,t));
    let sight=vec3f(0.61*x,0.141*jump+0.061-0.141*paddle,z-0.617*(1.-growth)-0.187*paddle);
    let side=smoothstep(14.91,18.017,t)*(1.-smoothstep(21.09,24.571,t));
    let yaw=mix(-1.417+0.331*sin(0.513*t),-0.449+0.391*sin(0.417*t),growth)-0.677*side;
    let pitch=mix(0.737+0.371*cos(0.731*t),0.439+0.279*cos(0.671*t),land);
    let roll=0.139*sin(t*0.591)*(1.-land)-0.097*jump;
    let height=mix(0.873,1.037,growth)+0.331*jump+0.327*paddle;
    let field=max(height,1.561/a);
    return AnView(vec3f(yaw,pitch,roll),sight,vec3f(x,y,z),vec2f(1./a,1.)/field,growth,launch,jump);
}

fn anClip(p:vec3f,c:AnView)->vec4f {
    let w=1.-0.231*p.z;
    return vec4f(p.xy*c.lens,w-0.291,w);
}

struct AnLimb {
    p:vec3f, angle:f32,
}

// Rotate the links from the hip out, carrying each pivot to
// the next. Digits and palms share the last turn of the chain.
fn anLeg(q:vec3f,id:u32,side:f32,extension:f32,reach:f32,size:vec3f)->AnLimb {
    let hind=id<7u;
    let a=select(vec3f(0.271*side,0.017,0.247),vec3f(0.231*side,-0.013,-0.337),hind);
    let b=select(vec3f(0.487*side,-0.131,0.031),vec3f(0.579*side,-0.103,0.059),hind);
    let h=vec3f(0.507*side,-0.243,-0.573);
    let palm=select(vec3f(0.511*side,-0.327,0.387),vec3f(0.713*side,-0.327,-0.197),hind);
    let angle1=select(1.731,2.119,hind)*extension;
    let angle2=select(-0.317,0.177,hind)*extension;
    let angle3=1.931*extension;
    var offset=vec3f(0.);
    var start=a;
    var angle=angle1;
    if id!=3u && id!=7u {
        offset=anBend(b-a,angle1);
        start=b;
        angle=angle2;
    }
    if id==5u || id==6u {
        offset+=anBend(h-b,angle2);
        start=h;
        angle=angle3;
    }
    if id==6u || id==9u {
        offset+=anBend(palm-start,angle);
        start=palm;
        angle=select(-0.061,2.319,hind)*extension;
    }
    let p=size*a+reach*(offset+anBend(q-start,angle));
    return AnLimb(p,angle);
}

struct AnFigure {
    @builtin(position) clip:vec4f,
    @location(0) @interpolate(perspective,centroid) normal:vec3f,
    @location(1) @interpolate(perspective,centroid) eye:vec3f,
    @location(2) @interpolate(perspective,centroid) local:vec3f,
    @location(3) @interpolate(flat) code:vec2u,
    @location(4) music:vec4f,
    @location(5) growth:f32,
}

@vertex fn anChange(@location(0) raw:vec4i,@location(1) normal:vec4f,@location(2) code:vec4u)->AnFigure {
    let c=anView();
    let t=s.special.y;
    let q=vec3f(raw.xyz)*(2./32767.);
    let id=code.y;
    let side=select(-1.,1.,code.z>0u);
    let size=mix(vec3f(0.749,0.837,0.79),vec3f(1.),c.growth);
    let key=satur(0.5+0.331*anRoom(q,c.angles).x);
    let tone=sampleHistory(key,0.);
    let old=sampleHistory(key,7.+89.*satur(0.311+0.191*q.y-0.417*q.z));
    let detail=sampleDetail(key*127.,0);
    let attack=anMark(0u,0.);
    let call=tanh(0.731*attack+0.49*sampleHistory(0.117,0.)+0.237*anMark(2u,0.));
    let movement=1.-smoothstep(11.17,14.317,t);
    let beat=TAU*fract(0.5*s.wheel.y);
    var p=q*size;
    var n=normal.xyz;
    var hide=false;
    if id==0u {
        let breathe=smoothstep(-0.167,0.311,q.y);
        p.y+=breathe*(0.017*sin(3.17*t)+0.051*attack);
    } else if id==1u {
        let anchor=vec3f(0.,-0.071,0.349);
        let radius=(0.619+1.11*call)*c.growth;
        p=anchor*size+(q-anchor)*radius;
        p.z+=0.147*call*c.growth;
        hide=radius<0.217;
    } else if id==2u {
        let base=vec3f(0.,0.,-0.391);
        let fin=1.-smoothstep(6.17,12.419,t);
        let u=satur((-q.z-0.391)/1.51);
        let wind=sin(1.71*t+beat-5.391*u);
        let flick=wind*(0.341+0.311*old+0.291*anMark(0u,0.319*u));
        p=base*size+(q-base)*fin;
        p.x+=flick*u*fin;
        p.y+=0.137*u*fin*sin(beat+u*7.173);
        hide=fin<0.079;
    } else {
        let rear=id<7u;
        let reach=select(smoothstep(8.23,12.79,t),smoothstep(3.73,9.117,t),rear);
        let thrust=movement*(0.213+0.179*sin(beat+side*0.37)+0.171*call);
        let limb=anLeg(q,id,side,thrust+c.launch,reach,size);
        p=limb.p;
        n=anBend(n,limb.angle);
        hide=reach<0.017;
    }
    let yaw=0.191*sin(t*1.479)*movement;
    let swim=vec3f(yaw,-0.117*c.jump+0.097*movement*sin(t*1.13),0.);
    let model=anRoom(p,swim)+c.origin;
    let point=anRoom(model-c.look,c.angles);
    let face=anRoom(anRoom(n,swim),c.angles);
    let music=vec4f(tone,old,detail.z,detail.y*tone);
    let clip=select(anClip(point,c),vec4f(-2.,-2.,0.,1.),hide);
    return AnFigure(clip,face,vec3f(0.,0.,4.329)-point,q,code.xy,music,c.growth);
}

@fragment fn anGlaze(p:AnFigure)->@location(0) vec4f {
    let n=normalize(p.normal);
    let v=normalize(p.eye);
    let rim=1.-satur(dot(n,v));
    let r=reflect(-v,n);
    let a=satur(dot(n,vec3f(-0.417,0.691,0.59)));
    let b=satur(dot(n,vec3f(0.719,0.613,-0.323)));
    let light=pin(r.x+0.461,0.137)*pin(r.y-0.617,0.379);
    let cell=floor(p.local/0.039+0.51);
    let rough=0.731+0.269*seedAt(cell.xy+cell.z*41.17);
    let level=dot(p.music.xyz,vec3f(0.819,0.51,0.331));
    let fire=0.317*level+p.music.w;
    var skin=AN_DARK*0.239;
    var gloss=0.139;
    switch p.code.x {
        case 1u: {skin=mix(mix(AN_JADE,AN_MINT,0.37+0.31*fire),mix(AN_GOLD,AN_LIME,0.341*fire),p.growth);gloss=0.439;}
        case 2u: {skin=mix(AN_DARK,AN_JADE,0.791+0.39*level);gloss=0.339;}
        case 3u: {skin=mix(AN_GLASS,AN_MINT,0.517);gloss=0.579;}
        case 4u: {skin=AN_LAVA*(1.51+0.79*level)+AN_GOLD*0.317;gloss=0.431;}
        case 6u: {return vec4f(AN_DEW*(1.139+level*0.53),1.);}
        case 8u: {skin=mix(AN_INDIGO,AN_GLASS,0.183+0.417*fire);gloss=0.457;}
        default: {}
    }
    let shade=0.239+0.631*a+0.457*b+0.331*level;
    let sky=AN_GLASS*sq(rim)*(0.191+0.131*level+0.451*(1.-p.growth));
    let sheen=AN_DEW*gloss*(light+0.247*pin(r.y+0.451,0.137));
    return vec4f(skin*shade*rough+sky+sheen,1.);
}

struct AnLeaf {
    @builtin(position) clip:vec4f,
    @location(0) @interpolate(perspective,centroid) local:vec2f,
    @location(1) @interpolate(perspective,centroid) bearing:vec3f,
    @location(2) @interpolate(flat) angle:f32,
}

@vertex fn anPad(@builtin(vertex_index) i:u32,@builtin(instance_index) leaf:u32)->AnLeaf {
    let c=anView();
    let centers=array(vec2f(0.),vec2f(0.,2.793),vec2f(1.73,1.491),
                      vec2f(-1.697,-1.37),vec2f(1.647,-2.73),vec2f(-1.417,3.931));
    let radius=array<f32,6>(1.181,1.181,0.869,0.51,0.93,0.43)[leaf];
    let origin=centers[leaf];
    let q=vec2f(f32(i%2u),f32(i/2u))*2.-1.;
    let axis=origin+q*radius;
    let p=anRoom(vec3f(axis.x,AN_FLOOR,axis.y)-c.look,c.angles);
    let angle=f32(leaf)*1.913+0.53;
    return AnLeaf(anClip(p,c),q,vec3f(axis-c.origin.xz,c.origin.y),angle);
}

@fragment fn anLily(p:AnLeaf)->@location(0) vec4f {
    let cell=round(p.local*31.)/31.;
    let d=length(cell);
    let a=atan2(cell.y,cell.x+0.00001)+p.angle;
    let edge=d-0.971-0.021*cos(13.*a);
    if edge>0. || (sin(a)>0.989 && d>0.43) {discard;}
    let k=satur(0.51+0.451*p.local.x);
    let live=sampleHistory(k,0.);
    let previous=sampleHistory(k,9.+79.*d);
    let warp=0.39*sin(d*7.391)+0.179*live;
    let vein=pow(satur(0.5+0.5*cos(a*17.+warp)),11.);
    let spot=seedAt(cell);
    let pad=mix(AN_DARK,AN_JADE,0.137+0.331*spot+0.291*live);
    let jade=pad+AN_MINT*vein*(0.097+0.239*previous);
    let rim=AN_LIME*pin(edge,0.047)*(0.091+0.191*live);
    let shadow=pin(length(p.bearing.xy*vec2f(1.,0.719)),0.51)/(1.+4.*abs(p.bearing.z));
    return vec4f((jade+rim)*(1.-0.919*shadow),1.);
}

struct AnBead {
    @builtin(position) clip:vec4f,
    @location(0) @interpolate(perspective,centroid) local:vec2f,
    @location(1) @interpolate(flat) glow:vec4f,
}

// Beads of spawn below the surface. A travelling ring crosses
// the water on takeoff and on landing.
@vertex fn anPearl(@builtin(vertex_index) i:u32,@builtin(instance_index) index:u32)->AnBead {
    let c=anView();
    let t=s.special.y;
    let k=(f32(index%47u)+0.5)/47.;
    let h=f32(index/47u);
    let seed=seedAt(vec2f(f32(index),s.special.z));
    let note=sampleHistory(k,0.);
    let echo=sampleHistory(k,7.+h*13.);
    let edge=sampleDetail(k*127.,0);
    let glow=note+0.391*echo+0.239*edge.z;
    let rise=fract(h/9.+t*0.063+seed*0.17);
    let age=smoothstep(0.,0.091,rise)*(1.-smoothstep(0.819,1.,rise));
    let lane=vec2f(1.119*(2.*k-1.),(2.*rise-1.)*1.131);
    let curve=0.039*sin(t+seed*31.+h*1.13);
    let point=lane+vec2f(curve-0.037*s.stereo.x,0.);
    let z=0.977-0.091*seed;
    let r=(0.0061+0.023*seed*seed)*(0.71+0.771*glow)*age;
    let q=vec2f(f32(i%2u),f32(i/2u))*2.-1.;
    let pose=point+turn(q,rise*3.13+seed)*r*c.lens;
    let palette=mix(AN_GLASS,AN_PINK,seed*0.739+0.239*edge.y);
    let light=palette*(0.119+0.391*glow+0.137*seed);
    return AnBead(vec4f(pose,z,1.),q,vec4f(light,seed));
}

@fragment fn anBubble(p:AnBead)->@location(0) vec4f {
    let d=length(p.local);
    if d>1.047 {discard;}
    let glint=pin(length(p.local+vec2f(0.41,-0.379)),0.27);
    let tint=p.glow.rgb*(0.317+0.771*pin(d-0.831,0.169));
    return vec4f(tint+AN_DEW*glint*p.glow.w*0.293,1.);
}

@fragment fn anPool(p:Pixel)->@location(0) vec4f {
    let t=s.special.y;
    let q=(p.uv-0.5)*s.view.xy*2./min(s.view.x,s.view.y);
    let k=p.uv.x;
    let note=sampleHistory(k,0.);
    let echo=sampleHistory(k,p.uv.y*113.+7.);
    let wide=sampleDetail(k*127.,0).y;
    let light=note+0.51*echo+0.517*note*wide;
    let v=q+0.031*vec2f(s.stereo.x,s.stereo.y);
    let wind=vec2f(t*0.271,0.39*sin(t*0.391));
    let fog=noise2(1.619*v+wind);
    let current=noise2(3.713*v+vec2f(1.391*fog,0.11*t));
    let arc=pin(current-0.49+0.079*note,0.039);
    let deep=mix(AN_DARK*0.519,AN_INDIGO*0.31,0.537+0.391*sin(t*0.397));
    let lake=AN_INK+deep*(0.27+fog*0.79+0.31*light);
    let rays=AN_MINT*arc*(0.023+light*0.137);
    let d=length(q*vec2f(0.57,1.)-vec2f(0.,0.317));
    let age=select(t-18.17,t-21.583,t>21.583);
    let wave=pin(d-0.719*age,0.111)*smoothstep(0.,0.51,age)*(1.-smoothstep(1.53,3.1,age));
    let ripple=AN_GLASS*wave*(0.27+0.131*note)*pin(fract(17.*d-1.91*t)-0.5,0.13);
    return vec4f(lake+rays+ripple,1.);
}
