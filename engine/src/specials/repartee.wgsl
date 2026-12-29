// Repartee. Two glass players over a rain-soaked jazz club.
// The lead goes back and forth between the two horns. A phrase
// flies from one bell to the other before it takes a double bow.
const RP_BLACK=vec3f(0.002,0.003,0.017);
const RP_BLUE=vec3f(0.043,0.073,1.69);
const RP_CYAN=vec3f(0.007,1.43,1.81);
const RP_RED=vec3f(1.719,0.019,0.083);
const RP_ROSE=vec3f(1.67,0.017,0.573);
const RP_PEACH=vec3f(1.917,0.593,0.057);
const RP_WHITE=vec3f(1.391,1.71,1.873);
const RP_HAZE=vec3f(0.319,0.037,0.597);

fn rpHue(i:u32)->vec3f {
    switch i {
        case 1u: {return RP_PEACH;}
        case 3u: {return RP_CYAN;}
        case 4u: {return RP_RED;}
        case 6u: {return RP_WHITE;}
        case 7u: {return RP_ROSE;}
        default: {return RP_BLUE;}
    }
}

fn rpStrike(i:u32,side:f32,delay:f32)->f32 {
    let a=(s.marks[i*2u]-delay)*12.31;
    return dot(s.marks[i*2u+1u]*(1.+0.53*s.side[i]*side),1./(1.+a*a));
}

fn rpDuet()->vec4f {
    let t=s.special.y;
    let sax=1.-smoothstep(5.79,10.07,t);
    let trumpet=smoothstep(4.71,9.71,t)*(1.-smoothstep(12.31,16.97,t));
    let together=smoothstep(11.31,17.71,t);
    let bow=smoothstep(19.81,22.73,t);
    return vec4f(sax,trumpet,together,bow);
}

fn rpFraming()->vec3f {
    let a=s.view.x/s.view.y;
    let tall=1.-smoothstep(0.737,1.291,a);
    let h=mix(max(1.051,1.861/a),max(1.951,1.071/a),tall);
    return vec3f(h*a,h,tall);
}

fn rpView()->mat3x3f {
    let a=rpDuet();
    let yaw=0.219*(a.x-a.y)+0.113*sin(0.419*s.special.y+0.193*s.special.z)+0.097*s.stereo.x;
    let pitch=0.119*cos(0.371*s.special.y)+0.139*(a.z-a.w);
    let x=vec3f(cos(yaw),0.,sin(yaw));
    let n=vec3f(-sin(yaw),0.,cos(yaw));
    return mat3x3f(x,vec3f(0.,cos(pitch),0.)+n*sin(pitch),n*cos(pitch)-vec3f(0.,sin(pitch),0.));
}

fn rpProject(p:vec3f)->vec4f {
    let a=rpDuet();
    let zoom=1.+(0.057-0.061*rpFraming().z)*(a.x+a.y)-0.031*a.w;
    let lens=rpFraming();
    let q=rpView()*p;
    let w=1.-q.z*0.183;
    let x=vec2f(0.113,0.)*(a.x-a.y)*(1.-lens.z);
    return vec4f((q.xy*zoom+x)/lens.xy,0.811*w-0.433,w);
}

struct RpGesture {
    origin:vec3f,
    side:f32,
    pivot:vec2f,
    tilt:f32,
    play:f32,
    pulse:f32,
    scale:f32,
    swing:f32,
}

fn rpSolo(hand:u32)->RpGesture {
    let act=rpDuet();
    let side=2.*f32(hand)-1.;
    let height=rpFraming().z;
    let level=act[hand];
    let ensemble=satur(level+act.z);
    // A bell starts to move at the attack and springs back after
    // the breath. There is no step when a new hit enters the ring.
    let age=s.marks[2u*hand];
    let velocity=s.marks[2u*hand+1u]*(1.+0.39*side*s.side[hand]);
    let a=clamp(age*13.719,vec4f(0.),vec4f(15.));
    let pulse=satur(dot(a*exp(1.-a),velocity));
    let echo=rpStrike(hand,side,0.247);
    let flick=satur(0.437*s.lead.y+0.419*s.spectrum.w+0.191*s.spectrum[hand]);
    let swing=-side*(0.173*pulse+0.113*flick-0.103*echo-0.061);
    let beat=TAU*fract(s.wheel.y/4.);
    let breath=0.591*sin(beat+0.819*side)+0.407*sin(2.13*s.special.y+side);
    let amplitude=0.711+0.281*ensemble+0.207*side*s.stereo.x;
    let lift=0.061*breath+0.061*pulse+0.039*s.lead.y;
    let tilt=-side*(0.127*(level-0.31)+lift-0.211*act.w);
    let pivot=vec2f(side*0.759,0.);
    let corner=4.*height*(1.-height);
    let heightBias=mix(-0.079+0.03*act.w,side*1.029,height)+0.437*side*corner;
    let x=side*(mix(0.807,0.039,height)+0.079*act.z*(1.-height)+0.36*corner);
    let origin=vec3f(x,heightBias+0.039*breath,0.171*level+0.031*pulse-0.093*act.w);
    let scale=0.911+0.091*ensemble-0.081*act.w-0.081*height-0.047*corner;
    return RpGesture(origin,side,pivot,tilt,amplitude,pulse,scale,swing);
}

fn rpPlace(p:vec3f,h:RpGesture)->vec3f {
    let q=turn(p.xy-h.pivot,h.tilt);
    return h.origin+h.scale*vec3f(q,p.z);
}

fn rpHorn(p:vec3f,h:RpGesture,gain:f32)->vec3f {
    let anchor=select(vec2f(-0.729,0.233),vec2f(0.691,0.201),h.side>0.);
    let q=anchor+turn(p.xy-anchor,h.swing*gain);
    return rpPlace(vec3f(q,p.z),h);
}

fn rpTone(k:f32,age:f32,side:f32)->vec4f {
    let live=sampleHistory(k,0.);
    let old=sampleHistory(k,age);
    let d=sampleDetail(127.*k,0);
    let pan=1.+0.73*side*(2.*d.x-1.);
    return vec4f(live*pan,old,live*d.y,d.z);
}

struct RpLight {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) normal:vec3f,
    @location(1) @interpolate(perspective,centroid) energy:vec4f,
    @location(2) @interpolate(flat) code:vec3u,
}

@vertex fn rpTube(@location(0) packed:vec4i,@location(1) n:vec4f,@location(2) code:vec4u,
                  @builtin(instance_index) back:u32)->RpLight {
    let hand=code.y%2u;
    let solo=rpSolo(hand);
    let u=f32(code.w)/255.;
    let local=vec3f(packed.xyz)*(2./32767.);
    let key=satur(0.5+0.327*local.x);
    let m=rpTone(key,7.+119.*u,solo.side);
    var q=local;
    let slot=(code.y-min(4u,code.y))/2u;
    let pad=code.y>=4u;
    var play=0.;
    if pad {
        let f=select(0.111+0.051*f32(slot),0.619+0.147*f32(slot),hand==1u);
        let pitch=sampleHistory(f,0.);
        play=satur(1.21*pitch+0.417*rpStrike(slot%3u,solo.side,0.039));
        let press=select(vec2f(0.019,-0.013),vec2f(0.,-0.039),hand==1u);
        q+=vec3f(press,-0.013)*play;
    }
    let bloom=0.37*m.x+0.561*m.y+0.47*m.z+0.793*m.w+0.53*play;
    let pulse=0.73*solo.pulse+0.27*rpStrike(2u,solo.side,0.171*u);
    let current=satur(rpDuet()[hand]+rpDuet().z);
    let spark=sin(8.71*u-TAU*fract(s.wheel.y/2.)+2.71*f32(code.y));
    let gas=(0.193+0.677*current+0.187*pulse+0.73*bloom)*solo.play;
    let heat=gas*(0.97+0.13*spark);
    // The cuffs follow the wrist through part of its travel.
    let arm=0.43*smoothstep(0.057,0.431,-local.y);
    let follow=select(arm,1.,code.y>=2u);
    let point=rpHorn(q,solo,follow);
    let shadow=point+vec3f(solo.side*0.031,-0.053,-0.209)+n.xyz*0.003;
    let world=select(point,shadow,back!=0u);
    let normal=rpView()*vec3f(turn(n.xy,solo.tilt+follow*solo.swing),n.z);
    return RpLight(rpProject(world),normal,vec4f(heat,bloom,pulse,play),vec3u(code.xy,back));
}

@fragment fn rpGlass(p:RpLight)->@location(0) vec4f {
    let e=p.energy;
    let n=p.normal*inverseSqrt(max(dot(p.normal,p.normal),0.00001));
    let hue=rpHue(p.code.x);
    if p.code.z!=0u {
        let edge=0.5+0.5*n.y;
        return vec4f(RP_BLACK+0.039*edge*RP_HAZE+0.027*hue*e.x,1.);
    }
    let hot=1.371*e.x+0.139;
    let glow=sq(satur(n.z));
    let core=glow*glow;
    let arc=0.421+1.039*glow;
    let white=RP_WHITE*(0.079+0.211*core+0.113*e.w);
    let flare=hue*(arc+0.269*e.y);
    return vec4f((flare+white)*hot,1.);
}

struct RpInk {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) uv:vec2f,
    @location(1) @interpolate(perspective,centroid) voice:vec4f,
}

// A curl of air shuttles between the bells. Preserve both moving
// endpoints while the five lines loop around a shared centre.
fn rpArc(u:f32,lane:f32,past:f32)->vec3f {
    let left=rpHorn(vec3f(-0.299,-0.244,0.133),rpSolo(0u),1.);
    let right=rpHorn(vec3f(-0.031,0.249,0.137),rpSolo(1u),1.);
    let t=s.special.y;
    let act=rpDuet();
    let tall=rpFraming().z;
    let a=TAU*u;
    let phase=TAU*fract(s.wheel.y/4.);
    let lift=0.089*past+0.039*sin(7.*a-phase);
    let inlet=u*(1.-u)*4.;
    let bob=0.31+0.081*sin(0.79*t)+0.119*s.stereo.y;
    let sway=0.211*sin(1.73*t+a)+0.073*sin(4.*a-phase);
    let first=mix(left,right,u)+vec3f(lane*0.029+sway,bob+lift,0.293)*inlet;
    let arrival=smoothstep(0.,0.197,u)*(1.-smoothstep(0.803,1.,u));
    let angle=TAU*satur((u-0.107)/0.786);
    let s0=sin(angle);
    let c0=cos(angle);
    let heart=vec2f(-s0*s0*s0,(-13.*c0-5.*cos(2.*angle)+2.*cos(3.*angle)-cos(4.*angle))/16.);
    let field=0.329+0.021*lane+0.021*past+0.031*s.chord.w-0.049*tall;
    let centre=vec3f(-0.163*(1.-tall),0.571-0.531*smoothstep(0.,0.481,tall),0.317);
    let vital=centre+vec3f(heart*field,0.073*sin(angle+t));
    let curl=sin(TAU*u);
    let bend=0.291*sin(TAU*u)+0.079*sin(17.*u-phase);
    let upright=mix(left,right,u)+vec3f(bend+0.037*lane,0.079*curl,0.033)*inlet;
    let out=mix(left,right,u)+vec3f(0.419*curl*tall,0.,0.);
    let end=mix(out,vital,arrival);
    return mix(mix(first,upright,tall),end,act.z);
}

@vertex fn rpAir(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->RpInk {
    let u=f32(v/2u)/128.;
    let edge=2.*f32(v%2u)-1.;
    let lane=f32(i)-2.;
    let call=rpDuet();
    let lag=mix(u,1.-u,call.y);
    let k=satur(0.091+0.817*u+0.031*lane);
    let m=rpTone(k,9.+103.*lag,2.*u-1.);
    let q=rpArc(u,lane,m.y);
    let delta=rpArc(u+0.003,lane,m.y)-rpArc(u-0.003,lane,m.y);
    let side=vec2f(-delta.y,delta.x)*inverseSqrt(max(0.000001,dot(delta.xy,delta.xy)));
    let pulse=rpStrike(i%3u,sign(lane),0.61*lag);
    let thickness=0.0037+0.0071*m.y+0.0049*pulse+0.003*call.z;
    let p=q+vec3f(side*edge*thickness,0.007*lane);
    let energy=0.139+0.57*m.x+0.919*m.y+0.531*m.w+0.53*pulse+0.31*call.z;
    let hue=mix(mix(RP_CYAN,RP_ROSE,0.5+lane*0.25),RP_PEACH,call.z*0.237);
    return RpInk(rpProject(p),vec2f(edge,u),vec4f(hue,energy));
}

@fragment fn rpRibbon(p:RpInk)->@location(0) vec4f {
    let core=pin(p.uv.x,0.337);
    return vec4f((p.voice.rgb+RP_WHITE*core*0.319)*p.voice.w,1.);
}

@vertex fn rpSpark(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->RpInk {
    let id=i%16u;
    let kit=id%3u;
    let slot=i/16u;
    let age=s.marks[2u*kit][slot];
    let velocity=s.marks[2u*kit+1u][slot];
    let pan=s.side[kit][slot];
    let seed=seedAt(vec2f(f32(id),s.special.z));
    let hand=id%2u;
    let side=2.*f32(hand)-1.;
    let first=select(vec3f(-0.299,-0.244,0.157),vec3f(-0.031,0.249,0.173),hand==1u);
    let bell=rpHorn(first,rpSolo(hand),1.);
    let rise=satur(age*(0.67+0.47*seed));
    let life=max(0.,sin(PI*rise))*velocity;
    let heading=TAU*(0.129+0.219*fract(0.131*seed+f32(id)*0.419));
    let drift=vec2f(1.137*cos(heading)+0.39*pan,1.139*sin(heading)-0.073*side);
    let q=bell+vec3f(drift*rise,-0.351*rise);
    var box=array<vec2f,6>(vec2f(-1.,-1.),vec2f(1.,-1.),vec2f(-1.,1.),
                            vec2f(1.,-1.),vec2f(-1.,1.),vec2f(1.,1.));
    let uv=box[v];
    let size=life*(0.047+0.049*seed);
    let swing=turn(uv,0.671*sin(4.*age+TAU*seed));
    return RpInk(rpProject(q+vec3f(swing*size,0.)),uv,
                 vec4f(mix(RP_PEACH,RP_CYAN,seed),f32(kit)));
}

@fragment fn rpNote(p:RpInk)->@location(0) vec4f {
    let q=p.uv;
    var d=abs(q.x)+abs(q.y)+3.731*abs(q.x*q.y)-0.831;
    if p.voice.w<1.5 {
        let round=length(turn(q+vec2f(0.239,0.457),-0.579)*vec2f(0.73,1.17))-0.299;
        let stem=taperedStroke(q,vec2f(0.069,-0.399),vec2f(0.149,0.831),0.109,0.099);
        let flag=taperedStroke(q,vec2f(0.153,0.831),vec2f(0.637,0.337),0.117,0.061);
        d=min(round,min(stem,flag));
    }
    if d>0. {discard;}
    return vec4f(p.voice.rgb*2.31,1.);
}

// A few storeys at a time behind the wet glass. Some panes
// carry the live track and others remember its answer.
@fragment fn rpStreet(p:Pixel)->@location(0) vec4f {
    let t=s.special.y;
    let q=(p.uv-0.5)*rpFraming().xy*vec2f(2.,-2.);
    let act=rpDuet();
    let screen=(q+vec2f(0.113*(act.y-act.x),0.))*(1.-0.047*act.x-0.047*act.y);
    let windows=screen*vec2f(9.,6.);
    let pane=floor(windows);
    let seed=seedAt(pane+0.137*s.special.z);
    let size=abs(fract(windows)-0.5);
    let distance=length(size*vec2f(1.37,1.));
    let light=(1.-smoothstep(0.139,0.619,distance))*smoothstep(0.71,0.91,seed);
    let m=rpTone(p.uv.x,7.+139.*p.uv.y,2.*p.uv.x-1.);
    let tracks=m.x+0.71*m.y+0.619*m.z+0.293*m.w;
    let hue=mix(RP_BLUE,RP_RED,seed);
    let shade=pin(screen.x+0.733,0.461)*RP_CYAN+pin(screen.x-0.817,0.517)*RP_RED;
    let window=RP_BLACK+RP_HAZE*(0.019+0.039*tracks)+hue*light*(0.041+0.217*tracks);
    let enamel=window+shade*(0.013+tracks*0.031)*pin(q.y,0.719);
    // Two illuminated rails, cut around a row of chasing lamps.
    let lens=rpFraming();
    let h=abs(q)/lens.xy;
    let run=abs(abs(h.y)-0.873);
    let along=q.x*11.;
    let sparkle=pin(fract(along+0.5)-0.5,0.167)*pin(run,0.013);
    let fade=1.-smoothstep(0.779,0.997,h.x);
    let laneLight=sq(0.5+0.5*cos(0.671*floor(along+0.5)-TAU*fract(s.wheel.y/4.)));
    let chase=sparkle*(0.073+0.731*laneLight+0.391*m.x);
    let arch=pin(run-0.039,0.0037);
    let border=mix(RP_ROSE,RP_BLUE,smoothstep(-1.,1.,q.x));
    let watts=mix(0.341,0.23,lens.z);
    let glow=(border*arch*(0.379+0.531*m.y)+RP_PEACH*chase)*fade*watts;
    let drop=vec2f(43.*q.x+0.293*q.y,3.19*q.y);
    let lane=seedAt(vec2f(floor(drop.x),127.));
    let rain=vec2f(drop.x,drop.y+lane*57.+t*(0.97+lane*1.139));
    let uv=fract(rain)-0.5;
    let streak=pin(uv.x,0.043)*pin(uv.y,0.091);
    let head=pin(uv.x,0.093)*pin(uv.y+0.133,0.0093);
    let reflected=(streak+head)*(0.11+0.291*tracks)*lane;
    return vec4f(enamel+glow+(0.103*RP_WHITE+shade)*reflected,1.);
}
