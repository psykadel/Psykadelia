// Schlieren. Turn invisible pressure into colour, as in a
// photograph of the crossing wakes of two high-speed aircraft.
const SL_VOID=vec3f(0.003,0.007,0.021);
const SL_STEEL=vec3f(0.141,0.297,0.411);
const SL_FIRE=vec3f(1.73,0.153,0.039);
const SL_SUN=vec3f(1.79,0.911,0.173);
const SL_ICE=vec3f(0.071,1.151,1.57);
const SL_BLUE=vec3f(0.031,0.071,0.373);
const SL_IVORY=vec3f(1.53,1.413,1.271);

fn slPulse(i:u32)->f32 {
    let age=s.marks[i];
    let rise=smoothstep(vec4f(-0.017),vec4f(0.059),age);
    let d=8.73*(age-0.071);
    return dot(s.marks[i+1u],rise/(1.+d*d));
}

fn slMusic(k:f32)->vec4f {
    let live=sampleHistory(k,0.);
    let d=sampleDetail(127.*k,0);
    let pulse=live+0.391*d.z;
    let last=sampleHistory(k,19.+61.*k);
    let fade=sampleHistory(k,119.+93.*k);
    return vec4f(pulse,last,fade,(2.*d.x-1.)*live);
}

struct SlShot {
    span:vec2f,
    rise:f32,
    enter:f32,
    bank:f32,
    split:f32,
    sprint:f32,
    light:vec3f,
}

fn slTake()->SlShot {
    let t=s.special.y;
    let portrait=1.-smoothstep(0.73,1.13,s.view.x/s.view.y);
    let lift=smoothstep(15.53,23.417,t);
    let rise=0.137+1.311*portrait+(0.41-0.291*portrait)*lift;
    let span=s.view.xy/min(s.view.x,s.view.y);
    let enter=smoothstep(3.91,9.47,t);
    let bank=smoothstep(8.91,16.217,t);
    let split=smoothstep(13.59,19.31,t);
    let sprint=smoothstep(19.11,25.29,t);
    let kit=vec3f(slPulse(0u),slPulse(2u),slPulse(4u));
    return SlShot(span,rise,enter,bank,split,sprint,kit);
}
// Both the moving mesh and its density field use this transform.
// Each pilot banks towards the sound in their own channel.
struct SlJet {
    site:vec2f,
    size:f32,
    heading:f32,
    roll:f32,
    throttle:f32,
}

fn slJet(i:u32,c:SlShot)->SlJet {
    let t=s.special.y;
    let left=i==0u;
    let hand=select(1.,-1.,left);
    let glide=t*0.917+0.713*s.special.z+0.373*hand;
    let balance=0.5+0.5*hand*s.stereo.x;
    let steer=(balance-0.5)*0.197;
    let limit=min(1.,0.711*max(c.span.x,c.span.y));
    let loom=smoothstep(1.331,7.391,t);
    let leader=mix(0.567,0.29,loom);
    let size=limit*(select(0.257+0.021*c.enter,leader,left)-0.117*c.sprint);
    let cross=smoothstep(10.271,15.317,t);
    let y0=select(0.439,-0.391*loom,left);
    let y=mix(y0,-0.351*hand,cross);
    let height=y+0.037*sin(glide)-0.043*c.light.x+c.sprint*0.107;
    let off=-max(3.21,max(c.span.x,c.span.y)+0.731);
    let x0=select(mix(off,-0.097,c.enter),0.171+0.157*loom,left);
    let overtake=0.479*sin(PI*c.bank);
    let x=(x0+0.121*sin(0.619*glide))*mix(limit,1.,1.-c.enter)-hand*overtake*limit;
    let hold=0.031*sin(glide+1.3);
    let pitch=hand*(0.077*sin(0.719*t)+steer-0.151*sin(PI*cross));
    let angle=c.rise+hold+pitch;
    let pos=turn(vec2f(x,limit*height),c.rise);
    let roll=1.217+0.339*sin(0.69*glide)+steer+hand*TAU*c.bank;
    let throttle=0.51+0.713*balance+0.319*c.light.y;
    return SlJet(pos,size,angle,roll,throttle);
}

struct SlPlane {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) local:vec3f,
    @location(1) @interpolate(perspective,centroid) n:vec3f,
    @location(2) @interpolate(perspective,centroid) note:vec4f,
    @location(3) @interpolate(flat) shade:vec4f,
    @location(4) @interpolate(flat) id:vec3u,
}

fn slAttitude(p:vec3f,jet:SlJet)->vec3f {
    let q=turn(p.yz,jet.roll);
    return vec3f(turn(vec2f(p.x,q.x),jet.heading),q.y);
}

@vertex fn slFly(@location(0) point:vec4i,@location(1) normal:vec4f,
                 @location(2) code:vec4u,@builtin(instance_index) i:u32)->SlPlane {
    let c=slTake();
    let jet=slJet(i,c);
    let home=vec3f(point.xyz)*(2./32767.);
    var p=home;
    var n=normal.xyz;
    if code.y==3u {
        let roll=0.53*(jet.throttle-0.71)+0.173*c.light.x;
        let sign=2.*f32(code.z)-1.;
        let hinge=vec2f(-1.003,0.01);
        p=vec3f(turn(p.xy-hinge,roll*sign)+hinge,p.z);
        n=vec3f(turn(n.xy,roll*sign),n.z);
    }
    let q=slAttitude(p,jet)*jet.size;
    let site=jet.site+q.xy;
    let pos=vec4f(site/c.span,0.5+0.19*(f32(i)-0.5)-q.z*0.231,1.);
    let k=satur(0.5+0.449*site.y/c.span.y);
    let ink=vec4f(jet.throttle,c.light.x,c.enter,c.split);
    return SlPlane(pos,home,slAttitude(n,jet),slMusic(k),ink,vec3u(code.xy,i));
}

fn slFine(d:f32,w:f32)->f32 {
    let aa=0.53*fwidth(d);
    let den=w*w+aa*aa;
    return w*sqrt(den)/(d*d+den);
}

@fragment fn slPaint(v:SlPlane)->@location(0) vec4f {
    let p=v.local;
    let n=v.n*inverseSqrt(max(1.e-6,dot(v.n,v.n)));
    let mat=v.id.x;
    let part=v.id.y;
    let right=v.id.z==1u;
    let jet=mix(SL_SUN,SL_FIRE,0.61);
    let heat=select(jet,SL_ICE,right);
    let panned=select(-v.note.w,v.note.w,right);
    let live=max(0.,v.note.x+0.719*panned)+0.711*v.note.y+0.457*v.note.z;
    // Alternating black and white schlieren silhouettes give way to
    // the colours of the metal when the two wings roll into the sun.
    let sun=satur(dot(n,vec3f(0.419,0.69,0.581)));
    let spec=pin(1.-dot(n,vec3f(-0.37,0.411,0.831)),0.019);
    let edge=sq(1.-satur(n.z));
    let chrome=slFine(n.y-0.071,0.147)+0.517*slFine(n.y+0.61,0.139);
    let horizon=mix(SL_BLUE,SL_SUN,smoothstep(-0.13,0.11,n.y));
    let sweep=slFine(sin(11.71*(abs(p.z)-p.x*0.211)),0.061);
    let tile=slFine(sin(18.71*p.x),0.079);
    let band=slFine(abs(p.z)-1.311,0.067);
    let disk=length(vec2f(p.x+0.533,abs(p.z)-0.879));
    let ring=slFine(disk-0.141,0.029);
    let iris=slFine(disk,0.079);
    var coat=SL_STEEL+SL_IVORY*sun*0.57;
    if mat==0u {coat=SL_VOID+horizon*chrome;}
    if mat==1u {coat=SL_SUN;}
    if mat==2u {coat=mix(SL_BLUE,SL_STEEL,sun);}
    if mat==7u || mat==3u {coat=heat;}
    if part==2u {
        let enamel=mix(coat,SL_BLUE,0.87*ring);
        let paint=mix(enamel,heat,max(iris,band));
        coat=paint*(1.-min(0.37,(tile+sweep)*0.517));
    }
    if part==6u {coat=SL_STEEL+heat*0.53*live;}
    let rim=heat*edge*(0.271+0.891*live);
    let lit=coat*(0.27+0.69*sun+0.19*live)+SL_IVORY*(0.51*spec+0.213*chrome)+rim;
    let trace=SL_VOID+heat*(0.019+0.21*edge+0.217*live);
    let wing=select(0.,1.,part==2u);
    let reflected=mix(lit,lit*vec3f(0.61,0.721,0.91)+heat*edge*0.39,v.shade.w);
    let film=mix(trace,reflected,0.139+0.861*v.shade.z);
    let pulse=heat*wing*band*(live+0.39*v.shade.y);
    let lamp=mat==4u || part==7u;
    return vec4f(select(film+pulse,heat*(1.391+live+v.shade.x),lamp),1.);
}

struct SlPressure {
    @builtin(position) pos:vec4f,
    @location(0) p:vec2f,
    @location(1) pitch:f32,
    @location(2) @interpolate(flat) a:vec4f,
    @location(3) @interpolate(flat) b:vec4f,
    @location(4) @interpolate(flat) wings:vec4f,
    @location(5) @interpolate(flat) kit:vec3f,
    @location(6) @interpolate(flat) act:vec4f,
}

@vertex fn slFlow(@builtin(vertex_index) v:u32)->SlPressure {
    // A single triangle keeps the derivative footprint of the
    // pressure gradient together along the entire wavefront.
    let u=f32(v&2u);
    let xy=vec2f(2.*f32(v&1u),u)*2.-1.;
    let c=slTake();
    let a=slJet(0u,c);
    let b=slJet(1u,c);
    let first=vec4f(a.site,a.size,a.heading);
    let second=vec4f(b.site,b.size,b.heading);
    let wings=vec4f(a.roll,a.throttle,b.roll,b.throttle);
    let act=vec4f(c.rise,c.enter,c.split,c.sprint);
    return SlPressure(vec4f(xy,1.,1.),xy*c.span,u,first,second,wings,c.light,act);
}

// Pairs of adjacent light and dark bands stand for opposite
// density gradients. Let the leading edge bend where a note lands.
fn slWave(d:f32,w:f32)->f32 {
    return slFine(d-w,w)-slFine(d+w,w);
}

fn slPressure(p:vec2f,jet:vec4f,wing:vec2f,tone:vec4f,hand:f32,kit:vec3f)->vec4f {
    let t=s.special.y;
    let q=turn(p-jet.xy,-jet.w)/jet.z;
    let inMix=max(0.,tone.x+0.713*hand*tone.w);
    let lift=inMix+0.617*tone.y+0.31*tone.z;
    let throttle=wing.y;
    let air=noise2(3.9*q+vec2f(t*2.71,0.31*t));
    let side=abs(q.y)+0.037*(air-0.5);
    let slope=1.37-0.23*s.stereo.y-0.097*throttle;
    let bend=(0.21*lift+0.071*kit.y)*smoothstep(0.,1.21,side);
    let arc=side*slope+bend+q.x;
    let bow=slWave(arc-1.891,0.047);
    let body=slWave(arc-0.991,0.023)+slWave(arc+1.537,0.037);
    let fan=slWave(arc-0.493+0.091*side,0.059)+slWave(arc-0.31,0.031);
    let d=abs(arc-0.719);
    let bands=slWave(sin(21.717*d+0.91*air),0.319)*pin(d-0.71,0.73);
    let density=(bow+0.419*body+0.871*fan+0.719*bands)*pin(side,2.31);
    let reach=1.-smoothstep(2.1,8.91,-q.x);
    let factor=1.-smoothstep(1.971,2.831,q.x);
    let pulse=0.291+1.23*lift+0.217*kit.x;
    let behind=max(0.,-q.x-1.659);
    let spread=0.081+0.047*behind;
    let y=q.y+0.057*cos(wing.x);
    let exits=abs(y)-0.347*abs(sin(wing.x));
    let tail=slFine(exits+0.077*(air-0.5)*behind,spread);
    let start=smoothstep(-1.79,-1.611,q.x);
    // Let one exhaust diamond pass the nozzles on each beat.
    let cycle=PI*fract(s.wheel.y);
    let shocks=slFine(sin(behind*10.11-cycle-0.719*lift),0.43);
    let white=tail*(0.317+0.47*shocks+0.73*lift+0.23*kit.z)*pin(behind,2.137);
    let shear=slFine(abs(exits)-spread,0.023)*0.79;
    let time=0.911*(vec4f(behind)-9.31*s.marks[0]);
    let thump=dot(s.marks[1],vec4f(1.)/(1.+time*time));
    let heat=white+shear*pin(behind,0.91)+0.713*thump*tail;
    let wake=(lift+0.43)*tail*pin(behind-3.,3.31)*(0.17+air);
    return vec4f(density*pulse,heat*(1.-start),wake*(1.-start),side)*reach*factor;
}

@fragment fn slShadow(v:SlPressure)->@location(0) vec4f {
    let t=s.special.y;
    let note=slMusic(v.pitch);
    let power=note.x+0.617*note.y+0.371*note.z;
    let p=v.p;
    let a=slPressure(p,v.a,v.wings.xy,note,-1.,v.kit);
    let b=slPressure(p,v.b,v.wings.zw,note,1.,v.kit);
    let q=turn(p,-v.act.x);
    let light=sin(0.19*t+1.67*q.y);
    let field=vec2f(q.x*0.371+t*1.311,q.y*1.713);
    let grain=weaveCloud(field*2.31);
    let stream=noise2(field*vec2f(3.71,31.91));
    let cold=SL_BLUE+SL_STEEL*grain;
    let warm=mix(SL_FIRE,SL_SUN,0.51+0.39*light);
    let ripple=0.411+0.171*grain+0.19*stream+0.317*power;
    let negative=mix(cold,warm,0.719+0.211*light)*ripple;
    let dark=mix(SL_VOID,cold*0.39,sq(grain));
    let plate=mix(negative,dark,v.act.y);
    let deflect=a.x+b.x;
    let grad=mix(SL_VOID,plate,satur(1.+deflect));
    let rim=SL_IVORY*max(0.,deflect);
    let trails=SL_FIRE*a.z+SL_BLUE*b.z;
    let glow=SL_SUN*a.y+SL_ICE*b.y;
    let front=SL_SUN*abs(a.x)+SL_ICE*abs(b.x);
    let shade=grad+mix(rim,front,v.act.y);
    let flare=SL_IVORY*min(2.,abs(a.x*b.x))*0.39;
    let wake=glow+trails+flare;
    let veil=0.43+0.57*pin(length(p),1.63);
    var sky=shade;
    if t>13.59 {
        // Pull the pressure image back into the thin upper edge of
        // the atmosphere. Shift the night lights faster than the stars.
        let arc=p.y+0.093*p.x*p.x+0.141*p.x-0.119+0.477*v.act.w;
        let shore=turn(vec2f(p.x,arc),-0.13);
        let ground=vec2f(shore.x,shore.y*2.43)+vec2f(0.173*t,0.137*t);
        let land=weaveCloud(ground*3.137);
        let fog=weaveCloud(ground*6.711+0.031*t);
        let streets=dust(ground*27.31,0.37*t)*smoothstep(0.451,0.53,land);
        let lights=streets*SL_SUN*(1.53+1.311*power);
        let air=smoothstep(-0.331,0.,arc);
        let ocean=mix(SL_VOID,SL_BLUE,0.73*air+0.171*land);
        let bank=sq(smoothstep(0.43,0.87,fog))*SL_STEEL;
        let stars=dust((p+vec2f(0.037,0.011)*t)*13.19,t);
        let vault=SL_IVORY*stars*(0.371+0.53*power);
        let dawn=SL_ICE*slFine(arc,0.013)+SL_BLUE*pin(arc-0.017,0.061);
        let earth=mix(ocean+lights+bank,vault,smoothstep(-0.019,0.041,arc));
        sky+=v.act.z*(dawn*(0.471+0.317*power)+earth);
    }
    return vec4f((sky+wake)*veil,1.);
}
