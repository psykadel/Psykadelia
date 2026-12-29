// Shigure. Looking straight down through a shower onto a crossing.
// Two passing crowds find diagonal lanes. When the painted streets
// curl, those same lanes become counter-rotating rings of umbrellas.
const SG_STEP=0.199;
const SG_PITCH=0.111;
const SG_BEND=TAU/(16.*SG_STEP);
const SG_WET=vec3f(0.005,0.017,0.073);
const SG_DARK=vec3f(0.0019,0.0011,0.0071);
const SG_SCARLET=vec3f(1.773,0.041,0.023);
const SG_MARIGOLD=vec3f(1.927,0.537,0.021);
const SG_RICE=vec3f(1.751,1.393,0.819);
const SG_VIOLET=vec3f(0.279,0.071,1.009);
const SG_JADE=vec3f(0.017,0.837,0.917);
const SG_ICE=vec3f(0.739,1.193,1.911);
const SG_ROSE=vec3f(1.491,0.057,0.331);

struct SgCamera {
    size:vec2f,
    targetPoint:vec2f,
    yaw:f32,
    curl:f32,
    center:f32,
}

fn sgCamera()->SgCamera {
    let t=s.special.y;
    let depart=smoothstep(1.217,9.317,t);
    let bend=smoothstep(10.193,21.271,t);
    let end=smoothstep(20.771,25.993,t);
    let aspect=s.view.xy/min(s.view.x,s.view.y);
    let scale=(0.157+0.713*depart+0.281*bend-0.411*end)/max(1.,length(aspect)/2.23);
    let lead=0.183*(t-4.);
    let focus=vec2f(lead-0.5*SG_STEP,lead)*(1.-depart);
    let yaw=0.271+0.131*sin(0.471*t+0.137*s.special.z)-0.31*bend;
    return SgCamera(aspect*scale,focus,yaw,bend,smoothstep(0.26,1.,bend));
}

fn sgAttack(j:u32,lag:f32)->f32 {
    let dt=(s.marks[j*2u]-lag)*13.7;
    return dot(s.marks[2u*j+1u],1./(1.+dt*dt));
}

fn sgPaint(k:f32,lag:f32)->vec4f {
    let now=sampleHistory(k,0.);
    let old=sampleHistory(k,lag);
    let tone=sampleDetail(127.*k,0);
    return vec4f(now,old,now*tone.y,tone.z);
}

fn sgStripe(q:vec2f,aa:f32)->f32 {
    let lane=1.-smoothstep(1.127-aa,1.127+aa,abs(q.y));
    let bar=abs(fract(q.x*4.3)-0.5);
    let paint=1.-smoothstep(0.241-aa*4.,0.241+aa*4.,bar);
    let line=pin(abs(q.y)-1.151,0.013);
    return lane*paint+line;
}

// Use the inverse of the walker's map so the changing curvature
// carries the crossing with the feet. At the inner fold, painted
// bars dissolve in the reflected light before the seam reaches them.
@fragment fn sgPavement(p:Pixel)->@location(0) vec4f {
    let c=sgCamera();
    let q=turn(c.size*(p.uv-0.5)*vec2f(2.,-2.),-c.yaw)+c.targetPoint;
    let b=max(0.001,c.curl*SG_BEND);
    let ray=q+vec2f(0.,(1.-c.center)/b);
    let r=length(ray);
    let strip=vec2f(atan2(ray.x,ray.y)/b,r-1./b);
    let road=turn(strip,0.78539816);
    let aa=1.43*c.size.y/s.view.y;
    let key=p.uv.x;
    let t=s.special.y;
    let m=sgPaint(key,7.+137.*p.uv.y);
    let grain=noise2(q*193.);
    let wash=noise2(q*21.+vec2f(0.,0.31*t));
    let ripple=noise2(vec2f(9.3,113.)*q+vec2f(0.,0.91*t));
    let rough=wash*0.31+grain*0.13+0.56*ripple;
    let hit=sgAttack(0u,0.279*length(q));
    let world=road+0.017*(rough-0.5);
    let clear=1.-smoothstep(0.31,0.93,c.curl);
    let nw=sgStripe(world,aa);
    let se=sgStripe(world.yx,aa);
    let zebra=mix(se,nw,smoothstep(1.14,1.173,abs(world.x)));
    let light=0.239+0.961*m.x+1.19*m.y+1.91*m.z+0.619*m.w;
    let print=SG_ICE*(0.111+0.251*grain)*zebra*clear;
    let neon=mix(SG_ROSE,SG_JADE,0.5+0.5*sin(t*0.317-q.x*4.31));
    let pool=pin(q.x+0.119*(rough-0.51)-0.79*sin(0.677*t+q.y*0.419),0.147);
    let smear=pin(q.y-0.137*(rough-0.43)+0.63*cos(0.571*t+q.x*0.31),0.09);
    let alley=neon*pool+SG_MARIGOLD*smear;
    let heading=atan2(q.y,q.x);
    let drum=length(q);
    let wave=0.5+0.5*cos(59.*drum-2.71*t+3.*rough);
    let spoke=pin(sin(24.*heading+t*1.097)*drum,0.027);
    let silk=(wave*0.51+spoke)*mix(SG_ROSE,SG_VIOLET,rough)*c.center;
    let cool=mix(SG_WET,SG_VIOLET,0.051*wash);
    let glow=print+(alley+silk)*(0.073+0.307*rough);
    return vec4f(cool*(0.57+rough)+glow*(light+0.19*hit)+neon*m.y*0.39,1.);
}

struct SgGroup {
    @builtin(position) pos:vec4f,
    @location(0) delta:vec2f,
    @location(1) @interpolate(flat) pace:vec4f,
    @location(2) @interpolate(flat) rib:vec4f,
    @location(3) @interpolate(flat) pole:vec4f,
    @location(4) @interpolate(flat) song:vec4f,
    @location(5) @interpolate(flat) cloth:vec4f,
}

fn sgCrown(v:u32)->SgGroup {
    let c=sgCamera();
    let t=s.special.y;
    let rise=smoothstep(16.091,22.391,t);
    let flash=sgAttack(0u,0.);
    let radius=rise*(0.449+0.017*flash);
    let bearing=0.073*s.special.z+0.357*t+0.061*s.stereo.x;
    let delta=radius*1.193*(2.*vec2f(f32(v&1u),f32(v/2u))-1.);
    let axis=turn(vec2f(0.,(c.center-1.)/max(0.01,c.curl*SG_BEND)),c.yaw);
    let clip=vec4f((delta+axis)/c.size,0.,1.);
    let pace=vec4f(0.,0.,0.,1.213*c.size.y/s.view.y);
    let rib=vec4f(max(0.001,radius),bearing,0.217,flash);
    return SgGroup(clip,delta,pace,rib,vec4f(0.,0.,flash,0.61),
        vec4f(0.),vec4f(1.,0.5,-2.,smoothstep(0.,0.23,rise)));
}

@vertex fn sgWalk(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->SgGroup {
    if i==960u {return sgCrown(v);}
    let t=s.special.y;
    let c=sgCamera();
    let line=i/16u;
    let across=f32(i%16u)-7.5;
    let who=vec2f(f32(i),s.special.z);
    let spice=seedAt(who);
    let ink=seedAt(who+137.);
    let first=line==30u && i%16u==8u;
    let signum=select(1.,-1.,(line&1u)==1u);
    let stepTime=t-4.;
    let travel=stepTime*0.183;
    let depth=fract((f32(line)+travel/SG_PITCH)/60.)-0.5;
    let d=depth*(60.*SG_PITCH);
    // Across each lane all walkers have the same normal velocity.
    // On its two sides they have opposite tangential velocity. At
    // maximum curl sixteen steps close the entire circumference.
    let gait=TAU*(fract(0.5*s.wheel.y)+0.199*spice+0.331*ink);
    let sway=sin(gait);
    let along=signum*(d-across*SG_STEP)+0.023*(ink-0.5)+0.007*sway;
    let normal=d+0.009*(spice-0.5)-0.003*sway;
    let b=max(0.001,SG_BEND*c.curl);
    let angle=along*b;
    let r=normal+1./b;
    let pos=turn(vec2f(0.,r),-angle)-vec2f(0.,(1.-c.center)/b);
    let center=turn(pos-c.targetPoint,c.yaw)/c.size;
    let key=satur(0.5+center.x*0.491);
    let song=sgPaint(key,11.+ink*117.);
    let flash=sgAttack(u32(key*2.999),0.31*ink);
    let blaze=0.691*song.x+0.39*song.y+0.77*song.z+0.53*song.w;
    let entrance=smoothstep(0.01,2.071,t-spice*3.17-0.77*ink);
    let stream=select(entrance*smoothstep(0.113,0.227,spice),1.,first);
    let fade=stream*smoothstep(0.117,0.317,r);
    let size=select(0.046+0.013*ink,0.091-0.023*smoothstep(2.,6.,t),first);
    let spread=size*(0.817+0.217*blaze+0.179*flash)*min(1.,r*b*1.46);
    let tilt=c.yaw-angle;
    let direction=turn(normalize(vec2f(signum*r*b,1.)),tilt);
    let radius=max(0.001,spread*(0.517+0.483*fade));
    let side=vec2f(-direction.y,direction.x);
    let pole=(0.027+0.021*(1.-smoothstep(1.,5.,t)))*direction+
        side*(0.013*sway+0.009*s.stereo.x);
    let spin=tilt+TAU*spice+signum*(0.37*t+0.493*c.curl)+0.131*sway;
    let extent=select(0.137,0.243,first);
    let halfSize=select(extent,0.,fade<0.0001 || any(abs(center)>1.+vec2f(extent)/c.size));
    let delta=halfSize*(2.*vec2f(f32(v&1u),f32(v/2u))-1.);
    let clip=vec4f(center+delta/c.size,0.,1.);
    let pace=vec4f(direction,gait,1.213*c.size.y/s.view.y);
    let rib=vec4f(radius,spin,ink,flash);
    let bias=0.53+0.47*sin(1.1*spice+0.27*t+signum*1.49);
    let cloth=vec4f(signum,spice,select(bias,-1.,first),fade);
    return SgGroup(clip,delta,pace,rib,vec4f(pole,flash,blaze),song,cloth);
}

fn sgFill(d:f32,aa:f32)->f32 {
    return 1.-smoothstep(-aa,aa,d);
}

@fragment fn sgFeet(p:SgGroup)->@location(0) vec4f {
    let e=p.pace.xy;
    let w=p.pace.w;
    let splay=0.017+0.003*sin(p.pace.z);
    let advance=0.053*cos(p.pace.z);
    let q=vec2f(dot(e,p.delta),dot(vec2f(-e.y,e.x),p.delta));
    let step=abs(q*select(-1.,1.,q.y>0.)-vec2f(advance,splay));
    let shoe=sgFill(length(step*vec2f(0.49,1.))-0.009,w);
    let shoulder=sgFill(length(vec2f(q.x,q.y*0.597))-0.024,w);
    let shadow=pin(length((q+vec2f(0.057,0.019))*vec2f(0.73,1.11)),0.051);
    let lamp=pin(length(q-vec2f(0.017,0.)),0.079);
    let age=fract(p.pace.z/PI+0.25);
    let ring=length(q+vec2f(0.119*age-0.011,0.));
    let crest=pin(ring-0.053*age,0.0019+w)*sq(1.-age);
    let sleeve=sgFill(length(q+vec2f(0.019,0.))*0.87-0.033,w);
    let opacity=satur(shadow*0.831+max(max(shoulder,shoe),sleeve));
    let white=SG_ICE*(0.39+p.pole.w);
    let rgb=SG_DARK*opacity+white*(0.043*shoe+crest+lamp*0.057*p.song.y);
    return vec4f(rgb,opacity)*p.cloth.w;
}

// Egrets printed around one canopy. Each white wing flexes with
// pitch, revealing the dark tips of the flight feathers beneath it.
fn sgBird(base:vec3f,local:vec2f,aa:f32,gold:vec3f,stroke:f32)->vec3f {
    let p=vec2f(local.y,0.541-local.x);
    let head=vec2f(0.177,0.027);
    let bell=length(p-head)-0.023;
    let bill=taperedStroke(p,head,vec2f(0.279,0.021),0.013,0.002);
    let body=oval(p,vec2f(0.113,0.043));
    let neck=taperedStroke(p,vec2f(0.051,0.003),head,0.017,0.01);
    let legs=taperedStroke(vec2f(p.x,abs(p.y)),vec2f(-0.071,0.019),vec2f(-0.247,0.013),0.007,0.005);
    let y=abs(p.y)/(0.207+0.081*satur(stroke));
    let u=min(y,1.);
    let x=p.x+0.097*sq(u)-0.031*sin(PI*u);
    let edge=0.009*sin(55.*u+13.*x);
    let spread=(0.053+0.023*sin(PI*u))*(1.-0.61*u);
    let train=0.091+0.059*sin(PI*u)-0.063*u+edge;
    let wing=max(max(x-spread,-x-train),0.237*(y-1.));
    let tips=smoothstep(0.31,0.961,y);
    let primaries=max(wing+0.027*tips,-x-0.077-0.5*edge+0.051*tips);
    let black=min(min(legs,bill),wing);
    let cream=min(min(body,neck),min(bell,primaries));
    let ink=mix(base,SG_DARK,sgFill(black,aa));
    let white=mix(gold,SG_RICE,0.43+0.53*satur(0.5+5.*x));
    let plumage=mix(ink,white,sgFill(cream,aa));
    return mix(plumage,SG_DARK,sgFill(length(p-head-vec2f(0.009,0.003))-0.006,aa));
}

@fragment fn sgUmbrella(p:SgGroup)->@location(0) vec4f {
    let radius=p.rib.x;
    let aa=p.pace.w/radius;
    let cloth=p.cloth;
    let angle=p.rib.y;
    let t=s.special.y;
    let q=(p.delta-p.pole.xy)/radius;
    let r=length(q);
    if r>1.11+aa {return vec4f(0.);}
    let head=turn(q,-angle);
    let phi=atan2(head.y,head.x);
    let veil=1.-smoothstep(0.031,0.131,aa);
    let crimson=cloth.z<0.;
    let ribs=select(16.,24.,p.rib.z<0.39 || crimson);
    let spoke=sin(phi*ribs);
    let fold=0.5+0.5*cos(2.*phi*ribs);
    let seam=pin(spoke*r,0.047+aa*9.)*0.047/(0.047+aa*3.);
    let edge=0.97+veil*0.031*fold;
    let silhouette=sgFill(r-edge,aa);
    let gold=SG_RICE*0.63+SG_MARIGOLD*0.37;
    let line=pin(r-edge+0.047,0.023+0.73*aa);
    let cap=sgFill(r-0.123,aa);
    let stripe=pin(r-0.731,0.039+aa);
    let double=pin(r-0.817,0.017+aa);
    let lotus=pin(r-(0.47+0.131*sin(phi*8.)),0.027+aa);
    let paper=noise2(53.*head);
    let tint=select(mix(SG_VIOLET,SG_JADE,cloth.z),mix(SG_SCARLET,SG_MARIGOLD,cloth.z),cloth.x>0.);
    let mixInk=select(tint,mix(SG_ROSE,SG_ICE,0.59),p.rib.z>0.839);
    let dye=select(mixInk,SG_SCARLET,cloth.z<0.);
    let beam=satur(0.53+dot(q,vec2f(-0.439,0.591))+0.107*s.stereo.x);
    let shine=pin(q.y-0.261*q.x+0.33*sin(t+cloth.y*5.1),0.089);
    let light=(0.251+0.687*beam+0.231*paper*veil+0.117*fold*veil)*(1.231-0.43*r);
    let dyed=dye*light*(0.571+0.917*p.pole.w+0.291*p.pole.z);
    let pattern=select(stripe+0.411*double,lotus*veil+0.417*stripe,p.rib.z>0.63);
    let pale=SG_RICE*(0.611+0.139*cloth.y+0.517*p.song.y);
    let fabric=mix(dyed,pale,satur(pattern)*(0.471+0.319*beam));
    let cord=mix(fabric,SG_DARK,0.9*seam);
    let water=SG_ICE*(0.037+0.089*p.song.z+0.173*p.song.w)*shine;
    let ferrule=SG_DARK+gold*(pin(r-0.093,0.013+aa)*0.37+pin(r,0.041));
    let rim=mix(SG_DARK,pale,beam);
    var rgb=mix(mix(cord+water,rim,0.831*line),ferrule,cap);
    if crimson {
        let tilt=floor(6.*phi/TAU+0.5);
        let local=turn(head,-tilt*TAU/6.);
        let note=sgPaint(p.pos.x/s.view.x,11.+93.*r);
        let power=0.739*note.x+0.513*note.y+0.31*note.z+0.871*note.w;
        let paperRed=SG_SCARLET*(0.199+0.43*beam+0.549*power);
        let crimsonBand=pin(r-0.871,0.013+aa)+pin(r-0.201,0.017+aa);
        let arc=gold*crimsonBand*(0.779+power);
        let paint=sgBird(paperRed,local,aa,gold,0.43+power);
        let foldLight=0.687+veil*(0.271*fold+0.217*paper-0.93*seam);
        let glaze=mix(rgb,(paint+arc)*foldLight+water,1.-cap);
        rgb=mix(rgb,glaze,smoothstep(0.451,0.91,veil));
    }
    let smoke=dye*p.pole.w*pin(r-1.,0.09)*0.139;
    return vec4f(rgb*silhouette+smoke,silhouette)*cloth.w;
}

struct SgDrip {
    @builtin(position) pos:vec4f,
    @location(0) uv:vec2f,
    @location(1) @interpolate(flat) light:vec3f,
}

@vertex fn sgDrop(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->SgDrip {
    let id=vec2f(f32(i),s.special.z);
    let seed=seedAt(id);
    let t=s.special.y;
    let speed=0.379+0.69*seed;
    let wind=0.29+0.079*sin(t*0.319);
    let drift=vec2f(wind,-1.)*speed;
    let start=vec2f(seedAt(id+51.),seedAt(id+119.));
    let path=vec2f(0.29*t-0.247649*cos(0.319*t),-t);
    let center=2.4*(fract(start+speed*path)-0.5);
    let key=satur(0.5*center.x+0.5);
    let note=sampleHistory(key,0.);
    let height=0.021+0.049*seed;
    let slope=normalize(drift);
    let uv=2.*vec2f(f32(v&1u),f32(v/2u))-1.;
    let pos=center+uv.y*slope*height+uv.x*vec2f(1.,wind)*(3.1/s.view.xy);
    let brightness=(0.021+0.087*seed+0.111*note+0.107*sgAttack(2u,0.173*seed));
    return SgDrip(vec4f(pos,0.,1.),uv,SG_ICE*brightness);
}

@fragment fn sgRain(p:SgDrip)->@location(0) vec4f {
    let light=sq(1.-abs(p.uv.x))*(1.-sq(p.uv.y))*(0.51+0.47*p.uv.y);
    return vec4f(light*p.light,0.);
}
