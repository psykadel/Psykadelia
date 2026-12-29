// Knossos. A mineral fresco comes forward out of the wall during the
// vault. The support hand and the back use the same moving landmark.
const KN_IVORY=vec3f(1.371,0.933,0.491);
const KN_LIME=vec3f(1.231,1.113,0.773);
const KN_COAL=vec3f(0.009,0.0031,0.013);
const KN_RUST=vec3f(0.639,0.053,0.019);
const KN_SEA=vec3f(0.013,0.293,0.31);
const KN_BLUE=vec3f(0.013,0.027,0.173);
const KN_SUN=vec3f(1.813,0.83,0.113);
const KN_FIRE=vec3f(1.57,0.093,0.031);
const KN_WAVE=vec3f(0.021,1.193,1.319);
const KN_PELVIS=vec2f(1.751,0.739);

fn knBeat(band:u32,delay:f32)->f32 {
    let a=9.71*(s.marks[band*2u]-delay);
    return dot(s.marks[band*2u+1u],1./(1.+a*a));
}

fn knUp(a:f32)->vec2f {
    return vec2f(-sin(a),cos(a));
}

struct KnStage {
    time:f32,
    zoom:f32,
    aspect:f32,
    center:vec2f,
    angle:f32,
    flat:f32,
    leap:f32,
    phase:f32,
    floatTime:f32,
    nod:f32,
    bob:f32,
    hit:vec3f,
}

fn knDay()->KnStage {
    let t=s.special.y;
    let aspect=s.view.x/s.view.y;
    let appear=smoothstep(0.19,5.931,t);
    let depart=smoothstep(17.531,23.931,t);
    let flat=1.-smoothstep(3.31,9.417,t)*(1.-depart);
    let leap=satur((t-7.19)/10.73);
    let upper=smoothstep(7.061,10.311,t)*(1.-smoothstep(14.617,18.291,t));
    let back=smoothstep(6.857,9.073,t)*(1.-smoothstep(14.971,18.291,t));
    let pause=smoothstep(8.97,11.71,t)*(1.-smoothstep(13.71,17.17,t));
    let close=1.-appear;
    let aspectFit=min(aspect*0.429,0.883);
    // Leave room on the takeoff side for the trailing foot in portrait.
    let takeoff=smoothstep(5.917,7.69,t)*(1.-smoothstep(8.937,11.29,t));
    let zoom=mix(aspectFit,min(0.499,aspect*(0.427-0.031*takeoff)),back)
        +close*min(aspect*1.73,1.17);
    let aim=0.79*close+appear*(0.419-0.797*leap)
        +0.211*takeoff*(1.-smoothstep(1.19,1.67,aspect));
    let center=vec2f(aim,0.739+0.111*close+0.797*upper);
    // One stride every two beats, including the delayed swung half.
    let phase=fract(0.5*s.wheel.y);
    let wind=s.special.z*0.451;
    let hit=vec3f(knBeat(0u,0.049),knBeat(1u,0.071),knBeat(2u,0.019));
    let angle=(0.497*cos(0.39*t+wind)+0.093*s.stereo.x)*(1.-flat)*(0.51+0.49*upper);
    let bob=0.237*pause+(1.-pause)*(-0.047+0.041*cos(TAU*phase)+0.013*cos(2.*TAU*phase));
    let nod=0.131*cos(TAU*phase+1.39)*(1.-0.79*pause)-0.079*hit.x+0.133*pause;
    return KnStage(t,zoom,aspect,center,angle,flat,leap,phase,pause,nod,bob,hit);
}

fn knCamera(p:vec3f,c:KnStage)->vec3f {
    let q=p.xy-c.center;
    let z=turn(vec2f(q.x,p.z),c.angle);
    let y=turn(vec2f(q.y,z.y),0.119*(1.-c.flat));
    return vec3f(z.x,y)*vec3f(1.,1.,1.-0.67*c.flat);
}

fn knLens(p:vec3f,c:KnStage)->vec3f {
    let d=1.-0.213*p.z;
    return vec3f(p.xy*vec2f(c.zoom/c.aspect,c.zoom)/d,d);
}

struct KnPart {
    xy:vec2f,
    angle:f32,
}

fn knHinge(p:vec2f,home:vec2f,root:vec2f,a:f32)->KnPart {
    return KnPart(root+turn(p-home,a),a);
}

// A and B are the endpoints of a two-link chain. Choose the sign
// explicitly so a lifted knee does not reverse as the foot passes under.
fn knJoint(a:vec2f,b:vec2f,upper:f32,lower:f32,bend:f32)->vec2f {
    let d=b-a;
    let l=max(0.0001,length(d));
    let along=(l*l+upper*upper-lower*lower)/(2.*l);
    let high=sqrt(max(0.,upper*upper-along*along));
    return a+(along*d+high*bend*vec2f(-d.y,d.x))/l;
}

fn knLink(p:vec2f,home:vec2f,a:vec2f,b:vec2f,rest:f32)->KnPart {
    let up=a-b;
    let q=(p-home)*vec2f(1.,length(up)/rest);
    let angle=atan2(-up.x,up.y);
    return KnPart(a+turn(q,angle),angle);
}

fn knHoof(p:vec2f,code:vec4u,c:KnStage)->KnPart {
    let front=code.z>=2u;
    let near=f32(code.z&1u);
    let side=select(-1.,1.,front);
    let x=select(-0.487,0.443,front);
    let hip=vec2f(x,0.873+c.bob);
    // Transverse gallop. Each hoof travels backwards at constant speed
    // during ground contact, then describes a loop under its own joint.
    let u=fract(c.phase-0.139*near-select(0.,0.411,front));
    let free=satur((u-0.249)/0.751);
    let run=0.287-2.303*u+2.303*smoothstep(0.,1.,free);
    let swing=sin(PI*free);
    let ankle=vec2f(x+run,0.083+(0.309+0.043*side)*swing*swing);
    let flight=vec2f(x+side*(0.709+0.11*near),0.619-0.071*side+0.117*near+0.043*c.hit.x);
    let hoof=mix(ankle,flight,c.floatTime);
    let offset=(-0.217-0.617*swing+0.317*c.floatTime)*side;
    let cannon=turn(normalize(hip-hoof),offset);
    let hock=hoof+0.237*cannon;
    let knee=knJoint(hip,hock,0.341,0.313,-side);
    if code.y==3u {return knLink(p,vec2f(x,0.873),hip,knee,0.316);}
    if code.y==4u {return knLink(p,vec2f(x,0.557),knee,hock,0.266);}
    if code.y==5u {return knLink(p,vec2f(x,0.291),hock,hoof,0.208);}
    let toe=mix(-0.73*swing+0.41*sin(TAU*free),side*0.87,c.floatTime);
    return knHinge(p,vec2f(x,0.083),hoof,toe);
}

fn knBull(p:vec2f,code:vec4u,c:KnStage)->KnPart {
    let rise=vec2f(0.,c.bob);
    if code.y==0u {return KnPart(p+rise,0.);}
    if code.y==1u {
        let neck=vec2f(0.573,0.943);
        return knHinge(p,neck,neck+rise,c.nod);
    }
    if code.y==2u {
        let brush=smoothstep(0.621,1.379,-p.x);
        let swing=-0.23+0.31*cos(TAU*c.phase-2.91*brush)+0.161*c.hit.z;
        let root=vec2f(-0.621,1.003);
        return knHinge(p,root,root+rise,swing*brush);
    }
    return knHoof(p,code,c);
}

// The wrist rests just above the withers. Solve the hip from the fixed
// support during inversion, then return to the free trajectory.
struct KnVault {
    hip:vec2f,
    shoulder:vec2f,
    pivot:vec2f,
    angle:f32,
    brace:f32,
    air:f32,
    spread:f32,
    salute:f32,
}

fn knJump(c:KnStage)->KnVault {
    let u=c.leap;
    let t=c.time;
    let up=smoothstep(7.19,8.413,t)*(1.-smoothstep(16.931,17.92,t));
    let flight=satur(4.*u*(1.-u));
    let brace=smoothstep(0.271,0.411,u)*(1.-smoothstep(0.583,0.747,u));
    let salute=smoothstep(18.431,21.617,t);
    let prep=smoothstep(5.317,7.131,t)*(1.-smoothstep(7.217,8.71,t));
    let land=smoothstep(17.471,17.973,t)*(1.-smoothstep(18.09,19.539,t));
    let angle=TAU*u-0.259*sin(2.*TAU*u)+0.457*(prep+land);
    let lean=angle+(1.-up)*(0.117-0.271*salute+0.071*c.hit.x);
    let approach=2.13*(1.-smoothstep(3.913,6.73,t));
    let x=mix(2.231,-1.839,u-0.063*sin(TAU*u))+approach;
    let push=0.207*sq(sin(PI*satur((t-7.19)/3.89)));
    let y=0.73+1.747*flight-0.217*prep-0.171*land+push;
    // Mean height on the baked hide at both palm centers (z = ±0.113),
    // plus the thickness of the palm. The back rises towards the horns.
    let pivot=vec2f(0.137,1.14+c.bob);
    let support=pivot+knUp(0.39*(angle-PI))*(0.433-0.027*c.hit.y);
    let shoulder=mix(vec2f(x,y)+0.37*knUp(lean),support,brace);
    let pelvis=shoulder-0.37*knUp(lean);
    let spread=0.231+0.173*cos(2.*TAU*u)+0.117*c.hit.z;
    return KnVault(pelvis,shoulder,pivot,lean,brace,up,spread,salute);
}

fn knArm(p:vec2f,part:u32,side:f32,c:KnStage,v:KnVault)->KnPart {
    // Drive a cast upwards from the shoulders, plant both palms and
    // open the tips of the gold bracelets to the high percussion.
    let u=c.leap;
    let rise=smoothstep(5.71,8.47,c.time)*(1.-smoothstep(0.719,0.96,u));
    let angle=mix(-0.391-0.31*side,v.angle-PI,rise)
        +v.salute*(-2.671-0.291*side+0.119*c.hit.z);
    let free=-knUp(angle+side*0.231*v.air)*(0.417+0.033*v.air);
    let targetHand=v.pivot-side*vec2f(0.073,0.018);
    let hand=mix(v.shoulder+free,targetHand,v.brace);
    let elbow=knJoint(v.shoulder,hand,0.237,0.224,1.);
    let root=KN_PELVIS+vec2f(0.,0.37);
    if part==13u {return knLink(p,root,v.shoulder,elbow,0.237);}
    if part==14u {return knLink(p,root-vec2f(0.,0.237),elbow,hand,0.224);}
    let a=hand-elbow;
    let palm=atan2(a.x,-a.y);
    let tilt=mix(palm,-1.267-0.021*side,v.brace);
    return knHinge(p,root-vec2f(0.,0.461),hand,tilt);
}

fn knLeg(p:vec2f,part:u32,side:f32,c:KnStage,v:KnVault)->KnPart {
    let u=c.leap;
    let up=knUp(v.angle+side*v.spread);
    let run=(1.-smoothstep(5.431,6.873,c.time))*(1.-v.air);
    let step=TAU*c.phase+side*PI*0.5;
    let reach=0.671-0.131*sq(sin(TAU*u));
    let flex=0.291*sin(TAU*u+side*0.77);
    let jump=v.hip-reach*turn(up,flex);
    let stance=vec2f(v.hip.x+0.097*side+0.331*run*cos(step),
        0.071+0.239*run*max(0.,sin(step)));
    let ankle=mix(stance,jump,v.air);
    let knee=knJoint(v.hip,ankle,0.339,0.329,-1.);
    if part==16u {return knLink(p,KN_PELVIS,v.hip,knee,0.339);}
    if part==17u {return knLink(p,KN_PELVIS-vec2f(0.,0.339),knee,ankle,0.329);}
    let point=TAU*u-0.259*sin(2.*TAU*u)+v.air*(PI*0.427+side*0.11);
    return knHinge(p,KN_PELVIS-vec2f(0.,0.668),ankle,point);
}

fn knAthlete(p:vec2f,code:vec4u,c:KnStage)->KnPart {
    let side=2.*f32(code.z)-1.;
    let v=knJump(c);
    if code.y==10u {return knHinge(p,KN_PELVIS,v.hip,v.angle);}
    if code.y<=12u {
        let neck=KN_PELVIS+vec2f(0.,0.409);
        let nod=-0.371*v.air+0.131*c.hit.y-0.17*v.salute;
        var q=p;
        if code.y==12u {
            let knot=KN_PELVIS+vec2f(0.071,0.531);
            let wave=2.31*c.time+7.31*p.y+0.413*f32(code.z);
            let curl=0.239+0.111*sin(wave)+0.231*c.hit.z;
            q=knot+turn(p-knot,curl+1.417*v.air);
        }
        return knHinge(q,neck,v.shoulder+0.039*knUp(v.angle),v.angle+nod);
    }
    if code.y<=15u {return knArm(p,code.y,side,c,v);}
    return knLeg(p,code.y,side,c,v);
}

struct KnFigure {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) p:vec3f,
    @location(1) @interpolate(perspective,centroid) n:vec3f,
    @location(2) sound:vec4f,
    @location(3) @interpolate(flat) code:vec4u,
    @location(4) @interpolate(flat) stage:vec3f,
}

fn knNote(k:f32)->vec4f {
    let tone=sampleHistory(k,0.);
    let last=sampleHistory(k,13.+83.*k);
    let echo=sampleHistory(k,107.+73.*k);
    let a=sampleDetail(127.*k,0);
    let band=tone+0.533*a.z+0.437*tone*a.y;
    return vec4f(band,last,echo,tone*(2.*a.x-1.));
}

@vertex fn knVault(@location(0) point:vec4i,@location(1) normal:vec4f,
                  @location(2) code:vec4u)->KnFigure {
    let c=knDay();
    let home=vec3f(point.xyz)*(2./32767.);
    var part:KnPart;
    if code.y<10u {part=knBull(home.xy,code,c);}
    else {part=knAthlete(home.xy,code,c);}
    let p=vec3f(part.xy,home.z);
    let v=knLens(knCamera(p,c),c);
    let k=satur(0.5+0.5*v.x);
    let note=knNote(k);
    let chart=vec3f(turn(normal.xy,part.angle),normal.z);
    let yaw=turn(chart.xz,c.angle);
    let n=vec3f(yaw.x,turn(vec2f(chart.y,yaw.y),0.119*(1.-c.flat)));
    let clip=vec4f(v.xy*v.z,0.811*v.z-0.39,v.z);
    let stage=vec3f(c.flat,c.hit.x,c.hit.z);
    return KnFigure(clip,home,n,note,code,stage);
}

fn knFleck(x:vec2f)->vec3f {
    let a=noise2(3.31*x+1.319);
    let b=noise2(11.7*x);
    let c=noise2(133.7*x);
    let grain=0.371*a+0.39*b+0.239*c;
    let crack=pin(a-0.391+0.091*b+0.021*c,0.0037);
    let salt=pin(grain-0.761,0.019);
    return vec3f(grain,crack,salt);
}

@fragment fn knGild(v:KnFigure)->@location(0) vec4f {
    let p=v.p;
    let tone=v.sound;
    let flat=v.stage.x;
    let live=tone.x+0.47*tone.y+0.19*tone.z;
    let n=v.n*inverseSqrt(max(0.0001,dot(v.n,v.n)));
    let light=satur(dot(n,vec3f(-0.471,0.719,0.511)));
    let warm=satur(dot(n,vec3f(0.879,0.417,0.231)));
    let edge=sq(1.-satur(abs(n.z)));
    let flare=pin(1.-dot(n,vec3f(-0.203,0.397,0.894)),0.017);
    let rust=knFleck(p.xy*1.59+p.z*0.331);
    let ivory=mix(KN_IVORY,KN_LIME,0.49);
    var ink=ivory;
    var seam=0.;
    let hide=v.code.x==4u;
    let gold=v.code.x==1u;
    let dark=v.code.x==0u;
    if hide {
        let twist=0.917*p.x+0.131*sin(7.1*p.y);
        let a=0.77*noise3(p*3.31)+0.23*noise3(p*11.13);
        let blaze=0.113*cos(twist*7.13)-0.061*(p.y-0.83);
        let dapples=smoothstep(0.551,0.583,a+blaze);
        seam=pin(a+blaze-0.567,0.015);
        let ochre=mix(KN_RUST,KN_FIRE,0.137+0.171*live);
        ink=mix(ochre,ivory,dapples);
    } else if dark {
        ink=KN_COAL;
    } else if gold {
        ink=KN_SUN;
    } else if v.code.x==2u {
        ink=KN_SEA;
    } else if v.code.x==8u {
        ink=KN_BLUE;
    } else if v.code.x==3u {
        ink=KN_WAVE;
    }
    let amount=0.613+0.217*live+0.37*rust.x;
    let clear=ink*amount;
    let silhouette=1.-smoothstep(0.091,0.291,abs(n.z));
    let wall=mix(clear,KN_COAL,silhouette*0.931);
    let polished=ink*(0.143+0.69*light+0.39*warm+0.121*live);
    let inlay=select(ivory,KN_SUN,gold);
    let sheen=inlay*flare*(0.371+0.53*live)*select(0.57,1.713,gold);
    let sunrise=mix(KN_FIRE,KN_WAVE,0.5+0.47*n.x);
    // A gold vein follows the edge of every patch of ivory as the
    // flat colours lift out of the wall. Pitch and attacks travel along it.
    let wire=seam*(0.113+1.71*tone.x+0.53*tone.y);
    let tint=mix(KN_WAVE,KN_SUN,0.53+0.47*sin(8.17*p.x-2.71*p.y));
    let carved=polished+sheen+sunrise*edge*(0.31+0.513*live)+wire*tint;
    let glint=KN_SUN*select(0.,0.239+0.417*live,gold);
    let base=mix(carved,wall,flat)+glint;
    let faded=mix(base,KN_LIME,rust.z*0.213*flat);
    return vec4f(faded*(1.-0.271*rust.y*flat),1.);
}

struct KnWall {
    @builtin(position) pos:vec4f,
    @location(0) p:vec2f,
    @location(1) uv:vec2f,
    @location(2) tone:vec4f,
    @location(3) act:vec4f,
    @location(4) footing:vec2f,
}

@vertex fn knFrieze(@builtin(vertex_index) v:u32)->KnWall {
    let k=f32(v/2u)/127.;
    let c=knDay();
    let xy=2.*vec2f(k,f32(v&1u))-1.;
    let p=c.center+xy*vec2f(c.aspect,1.)/c.zoom;
    let tone=knNote(k);
    let act=vec4f(c.flat,TAU*c.phase,c.leap,c.floatTime);
    // Intersect the oblique camera with the footing of the mural
    // at z = 0. The near and far hooves straddle this line.
    let pitch=0.119*(1.-c.flat);
    let scale=0.213*(1.-0.67*c.flat);
    let depth=(p.x-c.center.x)*tan(c.angle);
    let ratio=(1.+scale*cos(pitch)*depth)/(1.+scale*sin(pitch)*c.center.y);
    let ground=c.center.y*(cos(pitch)*ratio-1.)+sin(pitch)*depth;
    let courtX=c.center.x+(p.x-c.center.x)/max(0.11,ratio*cos(c.angle));
    return KnWall(vec4f(xy,1.,1.),p,xy,tone,act,vec2f(courtX,p.y+ground));
}

fn knBand(x:f32,w:f32)->f32 {
    let u=0.57*fwidth(x);
    let den=w*w+u*u;
    return w*sqrt(den)/(x*x+den);
}

// Running spirals and a row of rosettes enclose the field of action.
fn knBorder(q:vec2f,note:vec4f,phase:f32)->vec3f {
    let x=q.x;
    let u=vec2f(fract(x)-0.5,q.y);
    let r=length(u);
    let angle=atan2(u.y,u.x+1e-7);
    let line=sin(21.31*r-angle+phase);
    let thread=knBand(line,0.239)*smoothstep(0.051,0.167,r)*(1.-smoothstep(0.37,0.431,r));
    let petal=cos(8.*angle+phase);
    let bloom=knBand(r-0.237-0.059*petal-0.039*note.x,0.039);
    let edge=knBand(abs(q.y)-0.373,0.023);
    let plate=knBand(abs(q.y)-0.469,0.033);
    let button=pin(r,0.081);
    let blue=KN_BLUE*(0.571+0.91*note.y);
    // Integrate the hard change between adjacent tiles over one
    // pixel of the moving frame to avoid a glint at the join.
    let span=max(fwidth(x),0.00001);
    let cover=satur((1.-2.*abs(u.x))/span);
    let parity=select(-1.,1.,(i32(floor(x))&1)==0);
    let clay=mix(blue,KN_RUST,0.53+0.47*parity*cover);
    let base=mix(clay,KN_LIME,max(0.49*thread,bloom));
    let gilded=KN_SUN*(0.43+0.63*note.x+0.47*note.y);
    return base+gilded*(0.67*plate+button)+KN_COAL*edge;
}

@fragment fn knPlaster(v:KnWall)->@location(0) vec4f {
    let tone=v.tone;
    let t=s.special.y;
    let flat=v.act.x;
    let phase=v.act.y;
    let relief=1.-flat;
    let drift=t*0.173+0.21*s.special.z;
    let p=v.p;
    let xy=v.uv;
    let dust=knFleck(p+vec2f(drift,0.));
    let r=length(p-vec2f(0.13,1.411));
    let a=atan2(p.y-1.411,p.x-0.13);
    let force=tone.x*0.83+0.53*tone.y+0.317*tone.z+0.131*tone.w;
    let rings=knBand(sin(19.31*r+3.*a+phase),0.233);
    let ray=knBand(cos(17.*a+0.371*t),0.097);
    let sun=knBand(r-0.93-0.071*cos(15.*a-1.1*t),0.031);
    let palace=mix(KN_BLUE,KN_SEA,0.5+0.489*sin(1.31*p.y+0.19*t));
    let blue=mix(palace,KN_SEA*1.613,flat);
    let cool=blue*(0.671+0.41*dust.x+0.317*force);
    let golden=KN_SUN*(0.059+0.231*force);
    let corona=golden*(sun+0.237*ray+0.411*rings)*smoothstep(0.31,0.713,r);
    let wall=cool+relief*corona+KN_WAVE*(0.093*force+0.019*rings);
    // Each hoof leaves a short brush mark in the clay.
    // Follow the same backwards travel as knHoof for the whole stance.
    let age=fract(phase/TAU-vec4f(0.,0.139,0.411,0.55));
    let strike=vec4f(-0.487,-0.487,0.443,0.443)+0.287-2.303*age;
    let gap=(v.footing.x-strike)/0.083;
    let settle=smoothstep(vec4f(0.),vec4f(0.053),age)
        *(1.-smoothstep(vec4f(0.21),vec4f(0.61),age));
    let stain=dot(settle,1./(1.+gap*gap))*(1.-v.act.w);
    let scratch=pin(v.footing.y-0.013,0.023);
    let sand=KN_RUST*(0.731+0.31*force)+golden*0.43+0.071*KN_IVORY*dust.y;
    let court=mix(sand,wall,smoothstep(-0.009,0.009,v.footing.y));
    let hoofLight=KN_SUN*(0.691+force)*stain*pin(v.footing.y+0.021,0.039);
    let horizon=mix(court,KN_LIME,scratch*0.57)+hoofLight;
    let rim=1.-abs(xy.y);
    let band=knBorder(vec2f(6.71*xy.x*s.view.x/s.view.y+drift,rim*6.71-0.5),tone,phase);
    let border=mix(band,horizon,smoothstep(0.141,0.152,rim));
    let fleck=KN_LIME*dust.z*(0.19+0.39*flat);
    let parchment=border*(0.71+0.39*dust.x-0.31*dust.y)+fleck;
    let light=1.-0.29*dot(xy,xy);
    return vec4f(parchment*light,1.);
}
