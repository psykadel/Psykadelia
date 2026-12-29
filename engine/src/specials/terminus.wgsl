// Terminus. A moving railway lithograph printed inside its own
// headlamp. Each impression holds a different distance into the music.
// All marks are cut in the plate's coordinates, including the grain.
const TM_INK=vec3f(0.0031,0.0083,0.023);
struct TmStock {
    cream:vec3f, sun:vec3f, red:vec3f, dark:vec3f, sea:vec3f,
}
struct TmPlate {
    position:vec2f, time:f32, edition:f32, radius:f32, pixel:f32,
    now:f32, then:f32, strike:f32, key:f32, kick:f32, side:f32,
}

fn tmPaper(n:f32)->TmStock {
    var cream=vec3f(1.297,0.811,0.391);
    var sun=vec3f(1.419,0.397,0.043);
    var red=vec3f(0.931,0.049,0.017);
    var dark=vec3f(0.013,0.063,0.091);
    var sea=vec3f(0.019,0.307,0.363);
    if n==1. {
        cream=vec3f(0.849,1.419,1.141);
        sun=vec3f(0.021,0.891,0.957);
        red=vec3f(1.161,0.169,0.289);
        dark=vec3f(0.011,0.051,0.143);
        sea=vec3f(0.311,0.107,0.451);
    } else if n==2. {
        cream=vec3f(1.39,0.797,0.643);
        sun=vec3f(1.23,0.061,0.173);
        red=vec3f(0.941,0.267,0.047);
        dark=vec3f(0.073,0.016,0.151);
        sea=vec3f(0.179,0.079,0.557);
    } else if n>=3. {
        cream=vec3f(1.449,1.169,0.891);
        sun=vec3f(0.79,0.649,0.091);
        red=vec3f(0.021,0.531,0.413);
        dark=vec3f(0.017,0.081,0.083);
        sea=vec3f(0.157,0.361,0.139);
    }
    return TmStock(cream,sun,red,dark,sea);
}

fn tmCut(d:f32,aa:f32)->f32 {
    return 1.-smoothstep(-aa,aa,d);
}
fn tmRule(d:f32,r:f32,aa:f32)->f32 {
    return tmCut(abs(d)-r,aa)*min(1.,r/aa+0.21);
}
fn tmBox(p:vec2f,b:vec2f,r:f32)->f32 {
    let q=abs(p)-b+r;
    return length(max(q,vec2f(0.)))+min(max(q.x,q.y),0.)-r;
}
// Cut periodic hatching down to the last resolvable tooth.
fn tmRake(u:f32,width:f32,aa:f32)->f32 {
    let v=abs(fract(u)-0.5);
    return mix(tmCut(v-width,clamp(aa,0.003,0.291)),2.*width,smoothstep(0.141,0.469,aa));
}

fn tmCountry(c:TmPlate,p:TmStock)->vec3f {
    let q=c.position;
    let x=abs(q.x);
    let y=q.y;
    let t=c.time;
    let aa=c.pixel;
    let r=max(c.radius,0.01);
    let angle=atan2(y,q.x+0.00001);
    let sun=length(q-vec2f(0.,0.143));
    let rays=tmRake(51.*angle/TAU,0.091+0.177*c.now,8.17*aa/r);
    let weather=mix(p.cream,p.sun,smoothstep(0.09,1.63,y+0.53*x));
    let lit=0.319*c.then+0.231*c.now+0.491*c.strike;
    var color=mix(weather*0.931,p.red,0.181*rays);
    color=mix(color,p.cream*(0.93+0.213*lit),tmCut(sun-0.63-0.029*c.then,aa));
    color+=rays*smoothstep(0.49,0.87,r)*p.cream*(0.143+lit);

    // Steam blooms behind the cab, with a warm edge on each cylinder.
    if y>0.091 {
        let swerve=0.073*sin(t*0.97)+0.051*s.stereo.x;
        let dust=vec2f((q.x+swerve*y)*4.13,y*6.57-1.13*t);
        let plume=noise2(dust)+0.431*noise2(dust*2.73)+0.171*noise2(dust*7.31);
        let cloud=plume-0.477-0.931*x+0.13*c.then+0.317*c.strike;
        let edge=smoothstep(0.119,0.63,y);
        color=mix(color,p.red,edge*0.57*tmCut(-cloud-0.049,0.019+aa));
        color=mix(color,p.cream*(0.811+0.247*lit),edge*tmCut(-cloud,0.019+aa));
    }
    // On the other side of each headlamp the journey has advanced.
    // Snow line, firs, lit towers and the last long bridge over the sea.
    for (var j=0u;j<2u;j++) {
        let k=f32(j);
        let speed=0.171+0.179*k;
        let pitch=select(2.31,5.73,c.edition==1.||c.edition==2.);
        let u=x*pitch-speed*t+3.39*c.edition+0.517*k;
        let peak=abs(fract(u)-0.5);
        let stone=seedAt(vec2f(floor(u),3.14*k+0.73+sign(q.x)));
        let ridge=mix(p.sea,p.dark,0.19+0.671*k);
        let music=0.129*c.then+0.071*c.now;
        let stripe=tmRake((y-0.31*q.x)*27.3,0.16,aa*28.1);
        var ink=ridge*(1.-0.39*stripe)+p.cream*0.117*lit;
        let top=0.21*x-0.121-0.17*k+music;
        var path=0.;
        var frost=0.;
        if c.edition==1. {
            let heightY=top+0.213*stone+0.119;
            let branch=heightY-y;
            let heightTree=0.551+0.121*stone;
            let ramp=clamp(4.*branch/heightTree,0.,3.999);
            let wedge=0.071*floor(ramp)+0.241*fract(ramp);
            let needle=peak-wedge;
            let body=max(y-heightY,max(needle*0.23,branch-heightTree));
            let wood=max(0.193*(peak-0.039),y-heightY+0.13);
            path=min(wood,body);
            frost=tmRule(needle,0.049,aa*4.31)*(1.-smoothstep(2.931,3.97,ramp));
        } else if c.edition==2. {
            let turret=0.39*stone+0.127;
            let tip=tmCut(peak-0.041,aa*5.73)*0.071;
            let roof=top+turret+tip+0.071*tmCut(peak-0.291,aa*5.73);
            path=max(y-roof,0.173*(peak-0.461));
            let front=tmRake(u*5.,0.173,aa*28.7)*tmRake((y-top)*29.,0.139,aa*29.);
            let lamp=seedAt(vec2f(floor(u*5.),floor((y-top)*29.)));
            let litWindow=smoothstep(0.37,0.411,lamp+0.431*c.then);
            ink+=front*(p.cream+p.sun)*(0.217+0.641*c.now)*litWindow;
            frost=0.531*tmRule(y-roof,0.006,aa);
        } else if c.edition>=3. {
            let h=top-0.039+0.181*k;
            let arch=length(vec2f(peak,h-y+0.463))-0.439;
            let deck=tmRule(y-h,0.033,aa);
            let pier=tmCut(y-h,aa)*tmCut(0.027-arch,aa*2.);
            let cable=tmRule(y-h-0.831*sq(peak)-0.091,0.011,aa*2.);
            let wires=tmRake(11.*u,0.079,aa*25.)*tmCut(peak-0.447,0.013)
                *tmCut(h-y,aa)*tmCut(y-h-0.831*sq(peak)-0.091,aa);
            let rail=tmCut(0.439-peak,aa*2.31)*tmCut(y-h-0.441,aa);
            let bridge=clamp(deck+pier+cable+wires+rail,0.,1.);
            path=aa*(1.-2.*bridge);
            frost=deck*0.791+rail*0.19;
        } else {
            let stoneLine=(0.219+0.263*stone)*(1.-2.*peak);
            let cap=top+stoneLine-0.061*abs(fract(3.17*u)-0.5);
            path=y-cap;
            frost=tmRule(path+0.013,0.023+0.021*sin(17.*u),aa);
        }
        let bank=mix(ink,p.cream,clamp(frost,0.,0.93));
        color=mix(color,bank,tmCut(path,aa*1.27));
    }
    // A pair of safety valves. Echo the last drum strokes as distinct
    // billows moving away from the running boards.
    if x>0.319 && y<0.491 {
        let left=select(2u,0u,q.x<0.);
        let age=s.marks[left];
        let steam=s.marks[left+1u];
        let power=steam*(vec4f(1.)-smoothstep(vec4f(0.087),vec4f(0.669),age));
        let wave=vec4f(x-0.511)-age*1.371;
        let rise=vec4f(y+0.231)-age*age*(1.139+0.311*c.side);
        let radius=0.047+age*(0.213+0.031*sin(x*91.+y*59.));
        let wall=sqrt(wave*wave+rise*rise)-radius;
        let white=dot(power,vec4f(1.)-smoothstep(vec4f(-aa),vec4f(aa),wall));
        color=mix(color,p.cream*(1.+0.41*lit),satur(white*1.19));
    }
    let h=max(0.037,-y-0.181);
    let horizon=tmCut(y+0.217,aa);
    let ray=x/h;
    let smear=tmRake(1.73*ray+0.091*c.side,0.103,aa*(1.+ray)*1.73/h);
    let trail=p.sea*(0.079+0.419*smear)+p.sun*smear*(lit+0.127);
    let rail=tmRule(x-0.719*h,0.049*h,aa)+tmRule(x-1.33*h,0.031*h,aa);
    let ties=tmRake(4.33/h+3.317*t,0.093,aa*4.33/(h*h))*tmCut(ray-1.47,aa/h);
    let grade=mix(trail,TM_INK+0.43*p.red*ties,tmCut(ray-1.423,aa/h));
    color=mix(color,grade+p.cream*rail*(0.379+lit+c.kick),horizon);
    return color;
}

// The driving wheels peek through two openings below the footboard.
fn tmDriver(q:vec2f,c:TmPlate,p:TmStock)->vec3f {
    let r=length(q);
    let a=atan2(q.y,q.x+0.00001)+2.73*c.time;
    let spoke=tmRake(a*12./TAU,0.071,c.pixel*2./max(0.01,r));
    let hub=tmCut(r-0.047,c.pixel);
    let wheel=tmRule(r-0.139,0.011,c.pixel);
    let rim=tmRule(r-0.163,0.005,c.pixel);
    let brass=tmRule(r-0.073,0.004,c.pixel);
    let paint=p.red*(0.319+0.681*spoke)+p.dark*0.571;
    return paint+p.cream*(hub+brass+0.51*wheel+0.71*rim)*(0.519+0.419*c.now);
}

fn tmMotor(c:TmPlate,p:TmStock,plate:vec3f)->vec3f {
    let q=c.position;
    let x=abs(q.x);
    let y=q.y;
    let aa=c.pixel;
    let key=c.key;
    let heat=0.429*c.now+0.51*c.then+0.471*c.strike;
    let sun=p.cream*(0.79+heat);
    let blue=p.sea*(0.517+0.471*heat);
    let scarlet=p.red*(0.81+0.591*key);
    var color=plate;
    if x>0.871+aa||abs(y)>0.861+aa {return color;}

    // Cab, stack, roof and split windshield.
    let back=tmBox(vec2f(q.x,y-0.141),vec2f(0.531-0.071*y,0.439),0.113);
    color=mix(color,TM_INK,tmCut(back,aa));
    color=mix(color,p.dark,tmCut(back+0.017,aa));
    let roof=tmBox(vec2f(q.x,y-0.587+0.141*x*x),vec2f(0.511,0.033),0.031);
    color=mix(color,TM_INK,tmCut(roof-0.013,aa));
    color=mix(color,scarlet,tmCut(roof,aa));
    color=mix(color,p.cream,tmCut(roof+0.017,aa)*tmCut(0.563-y,aa));
    let vent=tmBox(vec2f(q.x,y-0.591),vec2f(0.103+0.071*(y-0.39),0.117),0.017);
    let cap=tmBox(vec2f(q.x,y-0.707),vec2f(0.14,0.037),0.016);
    color=mix(color,TM_INK,tmCut(min(cap,vent),aa));
    color=mix(color,p.sea,tmCut(min(cap,vent)+0.013,aa));
    color=mix(color,sun,tmRule(y-0.719,0.007,aa)*tmCut(x-0.121,aa));
    let pane=tmBox(vec2f(x-0.281+0.157*(y-0.37),y-0.397+0.111*x*x),vec2f(0.139,0.107),0.027);
    let slat=tmCut(pane+0.019,aa);
    let window=mix(p.dark,p.sea*1.19,0.61+0.31*sign(q.x));
    color=mix(color,p.cream*0.79,tmCut(pane,aa));
    color=mix(color,window+heat*p.sun*1.731,slat);
    color=mix(color,sun,slat*tmRule(q.x-0.461*y+0.117*sign(q.x),0.011,aa));

    // Cylinders, headlights and running boards either side of the boiler.
    let axle=vec2f(x-0.471,y+0.447-0.019*c.kick);
    let wheel=length(axle*vec2f(1.019,1.));
    if wheel<0.213 {
        let steel=tmDriver(axle,c,p);
        color=mix(color,TM_INK,tmCut(wheel-0.191,aa));
        color=mix(color,steel,tmCut(wheel-0.181,aa));
    }
    let shoulder=tmBox(vec2f(x-0.503,y+0.129),vec2f(0.113,0.251),0.097);
    let ledge=tmBox(vec2f(q.x,y+0.277),vec2f(0.689,0.071),0.016);
    color=mix(color,TM_INK,tmCut(min(shoulder,ledge),aa));
    let plating=mix(blue,scarlet,tmCut(x-0.543,aa));
    color=mix(color,plating,tmCut(shoulder+0.019,aa));
    color=mix(color,p.red,tmCut(ledge+0.031,aa));
    let lamp=length(vec2f(x-0.521,y+0.157));
    color=mix(color,TM_INK,tmCut(lamp-0.069,aa));
    color=mix(color,p.sun,tmCut(lamp-0.053,aa));
    color=mix(color,sun*(1.17+c.strike),tmCut(lamp-0.041,aa));

    let nose=length(vec2f(q.x,y+0.01)*vec2f(1.,0.961));
    let cow=tmBox(vec2f(q.x,y+0.537+0.173*(0.517-x)),
        vec2f(0.559-0.471*(y+0.537),0.181),0.039);
    let grille=tmRake(q.x*14.13/(1.-0.671*(y+0.417)),0.311,aa*14.);
    color=mix(color,TM_INK,tmCut(cow,aa));
    color=mix(color,p.dark+0.371*scarlet,tmCut(cow+0.019,aa));
    color=mix(color,TM_INK+0.23*sun*c.then,grille*tmCut(cow+0.047,aa));
    let apron=y+0.501-0.283*x;
    let outline=tmCut(x-0.579,aa);
    color=mix(color,TM_INK,tmRule(apron,0.087,aa)*outline);
    color=mix(color,scarlet,tmRule(apron,0.061,aa)*outline);
    color=mix(color,sun,tmRule(apron-0.013,0.013,aa)*outline);

    // A fluted faceplate and three tapering wings. The bright horizontal
    // breaches run outwards on a snare attack.
    color=mix(color,TM_INK,tmCut(nose-0.451,aa));
    let bridge=tmRule(x-0.577+0.171*y,0.021,aa);
    let grip=tmRule(x-0.659+0.197*y,0.011,aa);
    let brass=tmRule(y-0.061,0.071,aa)*tmCut(abs(x-0.583)-0.021,aa);
    let hinge=tmRule(y-0.283,0.021,aa)*tmCut(abs(x-0.521)-0.129,aa);
    let throttle=tmCut(abs(y-0.151)-0.137,aa);
    color=mix(color,TM_INK,throttle*max(bridge,grip));
    color=mix(color,p.cream,throttle*tmRule(x-0.577+0.171*y,0.007,aa));
    color=mix(color,scarlet,max(brass,hinge));

    let painted=mix(scarlet,blue,tmCut(-q.x,aa));
    let scallop=tmRake(x*17.31,0.11,aa*17.31);
    let steel=painted*(0.391+0.281*scallop+0.27*c.now);
    color=mix(color,steel,tmCut(nose-0.413,aa));
    color=mix(color,p.cream,tmRule(nose-0.413,0.009,aa));
    color=mix(color,p.sun,tmRule(nose-0.451,0.007,aa));
    let arch=atan2(y,q.x+0.000013);
    let studs=tmRake(41.*arch/TAU,0.113,aa*15.47)*tmRule(nose-0.357,0.011,aa);
    color=mix(color,p.cream,studs);
    let nacelle=y+0.019-0.281*x*x;
    let fan=x+0.791*nacelle;
    let wing=tmBox(vec2f(fan,nacelle),vec2f(0.731+0.069*c.strike,0.097),0.031);
    color=mix(color,TM_INK,tmCut(wing,aa));
    let gill=tmRake((nacelle+0.027)*18.21,0.331,aa*19.);
    color=mix(color,mix(p.cream,p.sun,key)*(0.71+heat),gill*tmCut(wing+0.017,aa));
    let polished=tmRule(nacelle,0.009,aa)*tmCut(wing+0.021,aa);
    let shine=pin(x-0.417-0.217*heat,0.049)+pin(x-0.381,0.011);
    color+=p.cream*shine*polished;
    let handrail=tmRule(min(abs(x-0.531),abs(x-0.601)),0.007,aa)*tmCut(abs(y+0.369)-0.143,aa);
    let bolt=tmRake(21.*x,0.137,aa*21.)*tmRule(apron+0.031,0.007,aa)*outline;
    color+=p.cream*(0.433+heat)*(handrail+bolt);
    return color;
}

// Brass headlight. A second copy of the *whole* ticket, including its
// perforations, is visible in this lens at one twelfth the size.
fn tmLens(c:TmPlate,p:TmStock,sheet:vec3f)->vec3f {
    let r=c.radius;
    let aa=c.pixel;
    let a=atan2(c.position.y,c.position.x+0.00001);
    let sun=0.5+0.5*sin(3.*a-0.371*c.time);
    let gleam=0.191+c.now+0.617*c.strike;
    let wall=tmRule(r-0.297,0.019,aa);
    let brass=mix(p.red,p.cream,0.29+0.69*sun);
    let cogs=tmRake(61.*a/TAU,0.203,aa*31.);
    // Each tooth of the lamp's focusing ring is a pressure gauge.
    let lift=0.007+0.033*satur(c.now+0.41*c.strike);
    let trim=tmRule(r-0.241-0.5*lift,0.5*lift,aa)*cogs;
    let dial=tmRule(r-0.237,0.004,aa)+tmRule(r-0.213,0.003,aa);
    let glint=tmRule(r-0.281,0.002,aa);
    let light=TM_INK+brass*(wall+trim*0.731+dial*0.513)*(0.617+gleam)
        +p.cream*(glint+dial*c.then);
    let gauge=tmRule(r-0.271-0.029*c.then,0.004,aa)*cogs;
    let held=tmRake(a*33./TAU,0.211,aa*19.3);
    let arc=tmRule(r-0.313-0.011*c.now,0.004+0.011*c.now,aa)*held;
    let scale=p.cream*(gauge+c.now*arc)*(1.371*c.then+0.817*c.strike+0.21);
    return mix(sheet,light+scale,tmCut(r-0.337,aa));
}

fn tmSize()->vec2f {
    let aspect=s.view.x/s.view.y;
    return vec2f(mix(0.947,1.417,smoothstep(0.761,1.557,aspect)),
        mix(1.493,0.921,smoothstep(0.56,1.193,aspect)));
}

fn tmFare(c:TmPlate,p:TmStock,sheet:vec3f)->vec3f {
    let q=c.position;
    let aa=c.pixel;
    let x=abs(q.x);
    let y=abs(q.y);
    let size=tmSize();
    let margin=tmBox(q,size,0.061);
    let crown=tmRule(margin+0.037,0.005,aa)+tmRule(margin+0.067,0.003,aa);
    let holes=length(vec2f(x-size.x-0.008,0.143*(fract(q.y/0.143)-0.5)));
    let ticket=tmCut(max(margin,0.039-holes),aa);
    let a=atan2(q.y,q.x+0.00001);
    let rays=tmRake(41.*a/TAU,0.031+0.057*c.now,3.19*aa);
    let beam=(0.071+0.313*c.then)*rays*pin(c.radius-1.711,0.471);
    let spark=0.5+0.5*cos(a*17.+0.731*c.time);
    let barrel=tmRake(log(max(0.21,c.radius))*8.317-c.time*0.439,0.073,aa*6.73);
    let rail=tmRake(73.*a/TAU,0.127,5.31*aa);
    let tunnel=beam+0.5*pin(c.radius-2.13,0.399)*barrel;
    let light=p.sun*(0.019+0.21*c.then)+p.cream*0.23*c.now;
    let black=TM_INK+p.dark*(0.19+tunnel)
        +light*(0.039+0.271*spark+0.39*rail*tunnel+0.43*barrel);
    let seal=abs(q)-size+0.189;
    let d=length(seal);
    let phase=atan2(seal.y,seal.x+0.0001);
    let lobe=0.013*cos(11.*phase);
    let rimLine=tmRule(d+0.29*lobe-0.086,0.006,aa);
    let scroll=tmRule(d+lobe-0.059,0.006,aa)+tmRule(d-lobe-0.049,0.004,aa);
    let corner=clamp(rimLine+scroll+tmCut(d-0.017,aa),0.,1.);
    let rim=p.cream*(0.719+0.417*c.then);
    var ink=mix(rim,p.dark,crown);
    ink=mix(ink,sheet,tmCut(margin+0.091,aa));
    let divider=max(abs(y-size.y+0.047)-0.021,x-size.x+0.141);
    let teeth=tmRake(q.x*33.31,0.081,aa*33.31);
    ink=mix(ink,p.dark,tmCut(divider,aa)*teeth*(0.37+0.61*c.then));
    ink=mix(ink,p.dark,tmCut(d-0.097,aa));
    ink=mix(ink,rim,0.891*corner);
    return mix(black,ink,ticket);
}

@fragment fn tmPrint(p:Pixel)->@location(0) vec4f {
    let t=s.special.y;
    let aspect=s.view.x/s.view.y;
    let edition=0.317*s.special.z;
    let stamp=smoothstep(22.731,25.831,t);
    // Travel in logarithmic scale, never relabelling a visible layer.
    let motion=smoothstep(1.37,8.43,t)+smoothstep(9.47,15.67,t)
        +smoothstep(16.719,22.93,t);
    let lean=0.041*sin(0.71*t+edition)+0.033*s.stereo.x;
    let size=tmSize();
    let fit=min(1./(size.y+0.117*size.x),aspect/(size.x+0.131*size.y));
    let screen=vec2f((2.*p.uv.x-1.)*aspect,1.-2.*p.uv.y);
    let radial=max(0.000013,length(screen)/fit);
    let impression=clamp(ceil(motion+log2(0.21/radial)/log2(12.)),0.,7.);
    let scale=exp2(log2(12.)*(impression-motion))/fit;
    let radius=radial*scale*fit;
    let bank=0.081*sin(1.61*impression)-0.037;
    let q=turn(screen,lean+bank)*scale;
    let aa=min(0.171,1.13*scale/s.view.y+0.00039);
    let key=satur(0.5+0.491*q.x/max(radius,0.213));
    let edge=sampleDetail(127.*key,0);
    let live=sampleHistory(key,0.);
    let travel=9.+38.*impression+49.*satur(radius*0.79);
    let history=sampleHistory(key,min(237.,travel));
    let wake=s.marks[0]-0.173*satur(radius);
    let kick=dot(s.marks[1],vec4f(1.)/(1.+wake*wake*129.));
    let punch=edge.z+0.479*edge.y+0.391*s.rhythm.w;
    let side=2.*edge.x-1.;
    let plate=TmPlate(q,t,impression,radius,aa,live,history,punch,key,kick,side);
    let stock=tmPaper(impression);
    var color=tmCountry(plate,stock);
    color=tmMotor(plate,stock,color);
    color=tmLens(plate,stock,color);
    color=tmFare(plate,stock,color);
    // Feather the paper's screen as the dots fall below a pixel.
    let grain=tmRake(54.31*(q.y+0.21*q.x),0.169,55.*aa);
    color*=0.931+0.093*grain;
    let iris=length(screen)-stamp*(1.+aspect);
    // The conductor's punch takes out a star. Light comes through
    // the hole from the tracks still rushing past the far side.
    if stamp>0. {
        let a=atan2(screen.y,screen.x+0.00001);
        let dist=length(screen);
        let phase=0.5+0.5*cos(9.*a+1.31*stamp);
        let star=iris+0.19*stamp*phase;
        let step=tmRule(star,0.016,0.009);
        let key2=satur(0.5+0.49*screen.x/max(0.131,dist));
        let mass=height(127.*key2,0);
        let w=2./s.view.y;
        let rush=tmRake(log(max(0.091,dist))*5.41-1.73*t,0.097,w*4.71/max(dist,0.07));
        let cars=tmRake(a*48./TAU,0.123+0.099*mass,w*8.41/max(dist,0.07));
        let punchInk=stock.dark*0.71+stock.red*(0.049+0.319*mass)*phase;
        let trail=stock.cream*(cars+0.219*rush)*dist*(0.17+0.391*mass);
        color=mix(color,punchInk+trail,tmCut(star,w*2.1))+stock.cream*step*0.811;
    }
    return vec4f(color,1.);
}
