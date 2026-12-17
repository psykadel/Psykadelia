const BELL_FROST=vec3f(0.47,1.03,1.51);

// The transparent bell, the live spectrum along its rim, and the sparks
// share a frame. A contraction is followed by a smaller refill stroke.
struct Bell {
    origin:vec2f, tilt:f32, sway:f32, span:f32, height:f32,
    pulse:f32, stroke:f32, shape:f32, lobes:f32, curl:f32, phase:f32, distance:f32
}
// Side ranges from the left swimmer (-1) to the right (+1).
// The central bell leads the smaller ones by 42 ms.
fn bellPose(t:f32,side:f32)->Bell {
    let distance=abs(side);
    let age=s.marks[0]-vec4f(distance*0.042);
    let strength=s.marks[1]*s.marks[1]*s.transport.w;
    let close=smoothstep(vec4f(0.012),vec4f(0.098),age);
    let release=smoothstep(vec4f(0.107),vec4f(0.246),age);
    let recover=smoothstep(vec4f(0.247),vec4f(0.355),age);
    // Each member of the school responds to its own side of the mix.
    var effort=dot(close-1.29*release+0.29*recover,strength);
    if side!=0. {
        let drum=front(2u,vec4f(0.32),0.315,0.312,0.81*side);
        let flick=front(4u,vec4f(0.38),0.336,0.218,0.87*side);
        effort=0.53*effort+0.71*drum+0.29*flick;
    }
    let contraction=clamp(effort,-0.32,1.);
    let tag=2.39996*edition(3.)+2.*side;
    let shape=sin(tag+0.16*sin(t*0.61)+0.13*s.feeling.z);
    let curl=0.5-0.5*cos(tag*2.013+1.48);
    let pulse=0.5+0.5*sin(1.65*t+1.88*side+0.74*s.feeling.w);
    let axis=vec2f(0.16*sin(t*0.42),0.044+0.082*sin(t*0.74)+0.026*s.chapter.w+0.052*contraction-0.051*shape);
    let tilt=0.11*sin(0.29*t+2.*side)+0.069*s.stereo.x+0.221*shape;
    let sway=0.081*sin(t*0.83+2.*side);
    let span=0.65-0.081*shape+0.15*pulse-0.066*s.chapter.w-0.074*contraction;
    let height=0.59+0.081*shape-0.081*pulse+0.071*s.feeling.w+0.055*contraction;
    return Bell(axis,tilt,sway,span,height,pulse,contraction,shape,14.-5.*shape+2.*curl,curl,tag,distance);
}

// Sample the same near and far lip in the translucent surface, the
// live spectrum and the free particles. Depth changes sign on the back.
fn bellEdge(bell:Bell,t:f32,moon:f32,depth:f32)->f32 {
    let wave=(0.039-0.014*bell.shape)*sin(bell.lobes*moon+t*0.51);
    return 0.142*depth+wave*abs(depth)-0.054*(1.-bell.pulse);
}

// Invertible transverse profile. The bell opens above the live rim.
fn bellProfile(bell:Bell,y:f32)->f32 {
    let u=smoothstep(-0.048,0.95,y/bell.height);
    let wave=u*(1.-u);
    let frill=sin(2.82*PI*u+bell.pulse*2.);
    return 1.+bell.shape*(0.47*u+wave*mix(0.47,0.71*frill-0.81,bell.curl));
}
fn bellPoint(b:Bell,t:f32,q:vec2f)->vec2f {
    let d=b.sway*q.y+0.045*sin(2.*q.y+t*0.9);
    return (b.origin+turn(vec2f(q.x*bellProfile(b,q.y)+d,q.y),-b.tilt))/1.094;
}

// The centre rises with a sustained lead and opens on the vowel.
// Do not let a change of register dislodge the rim or the spectrum.
fn bellHeart(t:f32)->vec2f {
    return vec2f(0.066*sin(0.24*t)+0.071*s.poise.x+0.061*s.melody.y,0.32+0.117*s.melody.x+0.091*s.poise.z);
}

// Use the same longitude for the lit surface and the moving glints.
fn ribBend(bell:Bell,y:f32,t:f32)->f32 {
    return 0.16*sin(3.2*y+0.62*t+bell.phase)+0.12*bell.stroke*y;
}
fn ribCount(bell:Bell)->f32 {
    return 16.+4.5*(1.-cos(bell.phase));
}

// A second spiral turns against the first on a sung phrase. A pitch
// change shifts the centre. The vowel controls the space between petals.
fn bellBloom(bell:Bell,t:f32,ro:f32,phi:f32,spoke:f32,yaw:f32,tide:f32)->vec4f {
    let phrase=smoothstep(0.104,0.64,0.56*s.gesture.z+0.31*s.lead.z+0.38*s.melody.z);
    let aperture=0.115+0.219*s.poise.z+0.068*s.melody.z+0.039*bell.stroke;
    if phrase<=0. { return vec4f(0.); }
    let count=spoke+1.+floor(1.99*bell.curl);
    let spiral=phi*count+0.84*yaw-18.*ro*(1.26-0.48*ro);
    let wake=cos(spiral+1.13*sin(21.*ro+0.56*t+0.49*yaw));
    let edge=ro-aperture*(1.21+0.18*tide+0.27*wake);
    let gate=1.-smoothstep(-0.043,0.137,edge);
    let curl=pin(wake-0.69,0.17);
    let tip=pin(wake+0.98,0.12)*sq(0.5+0.5*sin(63.*ro+t));
    let tones=mix(vec3f(0.011,1.19,1.51),vec3f(1.57,0.031,0.67),tide);
    let flower=(0.25+0.76*gate)*smoothstep(0.044,0.134,ro)*(1.-smoothstep(0.03,0.22,edge));
    let jewels=flower*(0.97*tones*curl+0.76*BELL_FROST*tip)+0.49*tones*pin(edge,0.021);
    let tint=mix(tones,BELL_FROST,0.31*tide);
    let centre=mix(BELL_FROST,tones,smoothstep(0.009,0.074,ro));
    let vortex=tint*pin(ro-aperture*0.42+0.013*wake,0.011)+1.52*pin(ro,0.021)*centre;
    return vec4f(jewels+vortex,0.96*gate)*phrase*(1.-smoothstep(0.54,0.69,ro));
}

// Trailing silk carried by alternating currents under the bell.
fn bellSilk(bell:Bell,t:f32,x:f32,y:f32,hi:f32,paint:vec3f,sun:vec3f,pearl:vec3f)->vec3f {
    let kind=bell.phase;
    let seed=0.5-0.5*cos(kind);
    let a=x/bell.span;
    let v=max(0.,-y);
    let drag=smoothstep(0.,0.98,v);
    let down=smoothstep(-0.011,0.11,hi-y);
    let run=front(0u,vec4f(0.16+0.52*v+0.072*bell.distance),0.181,0.403,0.43*clamp(a,-1.,1.));
    let snap=front(2u,vec4f(0.145+0.53*v),0.146,0.316,0.67*clamp(a,-1.,1.));
    let current=0.121*sin(4.7*v-0.84*t+kind)+0.067*sin(7.2*v+0.98*t+kind)+0.127*s.tone.y;
    let h=fieldPixel()*select(1.094,2.73,bell.distance!=0.);
    let right=4.35*v+0.83*t+kind;
    let flow=3.82*v+1.04*t+kind;
    let lift=0.118+0.073*run;
    let phaseV=49.*v-1.49*t;
    let twistV=(5.47+1.37*seed)*v+1.04*t+0.68*run;
    let thick=min(0.126,0.033+8.7*h);
    var stream=vec3f(0.);
    for(var i=0;i<4;i++){
        let j=f32(i);
        let sway=sin(right+1.64*j);
        let contact=(0.183+0.239*j+0.056*sway)*bell.span;
        let free=lift+0.217*j+0.119*sway;
        let centre=mix(contact,free,drag);
        let side=x+drag*current+v*0.113*sin(flow+1.16*j);
        let offset=abs(side)-centre;
        let u=offset/(0.032+0.007*j+0.017*drag);
        if abs(u)>3.7 { continue; }
        let twist=twistV+1.64*j+0.798*sway;
        let ribbon=0.34+0.74*sq(cos(1.34*twist));
        let line=u-0.83*sin(twist)-0.35*sin(3.7*twist+0.56*t);
        let phase=phaseV+2.2*line+2.17*sway;
        let edge=abs(line)-0.74*ribbon;
        let grain=0.5+0.5*sin(8.*line+0.9*sin(phase));
        let depth=0.39+0.61*sq(0.5+0.5*cos(twist));
        let fill=pin(line,ribbon*0.67)*(0.23+0.7*grain);
        let bead=0.5+0.5*sin(phase*1.86+1.92*cos(2.7*twist));
        let outline=pin(edge,thick);
        let spine=pin(line,1.3*thick);
        let beadLight=sq(sq(bead))*pin(edge,0.19);
        let pen=0.23*outline+0.42*spine+0.47*fill+0.45*beadLight;
        let fade=1.-smoothstep(0.48+0.19*sin(j),1.37+0.24*cos(j*1.3),v);
        let fall=1.-smoothstep(2.,3.7,abs(u));
        let tint=mix(paint,sun,0.42+0.41*sin(1.34*j+4.2*v+0.82*t));
        stream+=depth*fade*fall*(tint*(pen+0.14*fill)+BELL_FROST*(0.22*spine+0.13*beadLight)
            +run*mix(sun,pearl,0.77)*(1.49*pen+0.24*fill)
            +snap*BELL_FROST*(0.62*beadLight+0.28*outline));
    }
    return stream*down;
}

fn medusa(pt:vec2f,t:f32,band:f32,bell:Bell)->vec3f {
    let p=turn(pt,bell.tilt);
    let y=p.y;
    if y>1.087*bell.height || y< -1.62 { return vec3f(0.); }
    let x=(p.x-bell.sway*y-0.045*sin(2.*y+t*0.9))/bellProfile(bell,y);
    let a=x/bell.span;
    let b=y/bell.height;
    let r2=a*a+b*b;
    if r2>=1.181 && y>0.21 { return vec3f(0.); }
    // One tight test for the cap, one for the lower fringe. Long
    // ribbons can skip the curved lip and all its inverse trigonometry.
    var hi=0.;
    var lo=0.;
    var moon=0.;
    if y> -0.38 {
        let rem=sqrt(max(0.,1.-a*a));
        moon=asin(clamp(a,-1.,1.));
        lo=bellEdge(bell,t,moon,-rem);
        hi=bellEdge(bell,t,moon,rem);
    }
    let kind=bell.phase;
    let seed=0.5-0.5*cos(kind);
    let sun=mix(vec3f(1.61,0.061,0.24),vec3f(1.83,0.54,0.09),0.67+0.31*sin(t*0.26+kind+s.chord.x));
    let iris=0.5+0.5*sin(t*0.39+kind+0.96*s.chord.x);
    let col=mix(vec3f(0.007,0.48,1.02),vec3f(0.193,0.009,1.31),iris);
    let pearl=mix(vec3f(0.011,1.27,1.72),vec3f(1.54,0.063,0.74),0.5+0.5*sin(0.4*t+4.1*b+kind));
    let paint=mix(pearl,col,0.29+0.24*cos(a*4.9+0.31*t+6.1*b));
    var c=vec3f(0.);
    if y>lo-0.125 && r2<1.181 {
        let distance=sqrt(r2);
        let z=sqrt(max(0.,1.-r2));
        let ray=atan2(a,z+0.17*max(0.,b)+0.001);
        let height=asin(clamp(b,-1.,1.));
        let roll=ribBend(bell,b,t);
        let heading=ray+roll;
        let lane=ribCount(bell)*heading+t*0.57;
        let back=(23.-7.*seed)*(ray-roll)-t*0.48-3.9*b;
        let channel=cos(lane);
        let sway=sin(3.1*ray+3.*b+0.39*t);
        let clear=1.-smoothstep(0.992,1.008,distance);
        let cap=smoothstep(lo-0.01,lo+0.01,y)*clear;
        let edge=pin(distance-0.995,0.005)*smoothstep(-0.09,0.17,y);
        let rim=(pin(y-lo,0.005)+0.13*pin(y-hi,0.008))*(1.-smoothstep(0.974,1.02,abs(a)));
        let caustic=pin(y-lo,0.076)*clear;
        // Light from the far side through a gently fluted dome.
        let net=cos(back+1.6*sin(13.*b+0.95*t+ray*3.)-0.51*channel);
        let az=0.5+0.5*sin(27.*b+1.9*t+0.61*net);
        let lens=pin(net-0.93,0.14)*sq(az);
        let matter=sq(1.-z)*(0.46+0.22*cos(12.*ray+0.62*t));
        c+=cap*col*(0.015+0.036*az+0.24*lens+0.82*matter);
        // Internal tendrils spiral toward a translucent core.
        let organ=(vec2f(a,b)-bellHeart(t))*vec2f(1.,0.87);
        let ro=length(organ);
        var shade=0.;
        var blossom=vec4f(0.);
        if ro<0.69 {
            let phi=atan2(organ.y,organ.x+0.0001);
            let spoke=5.+floor(4.99*seed);
            let yaw=0.83*t+1.13*s.poise.x+0.49*s.melody.y;
            let tide=0.5+0.5*cos(phi*3.+ro*9.+0.48*t);
            let twist=phi*spoke-yaw+2.1*kind-10.2*ro+0.86*s.feeling.w;
            let nerve=cos(twist+0.94*sin(26.*ro+0.9*t+0.71*sin(twist)));
            let wave=0.5+0.5*cos(39.*ro-1.61*t+2.9*nerve);
            let area=smoothstep(0.065,0.142,ro)*(1.-smoothstep(0.27+0.061*nerve,0.49+0.16*nerve,ro));
            let strands=pin(nerve-0.62,0.18)*(0.081+0.48*sq(wave));
            let cilia=pin(nerve+0.88,0.093)*(0.18+0.82*sq(wave)*wave);
            let life=mix(pearl,sun,0.39+0.38*tide);
            let corona=pin(ro-0.112-0.017*nerve-0.039*bell.stroke,0.014);
            let core=pin(ro,0.036+0.023*s.lead.y);
            c+=cap*area*(life*(strands+0.033*wave+0.88*cilia)+col*(0.023+0.063*band));
            c+=cap*(sun*(0.22+0.67*wave)*corona+BELL_FROST*core*(0.26+0.83*s.melody.z+0.6*bell.stroke));
            shade=abs(nerve)*area;
            blossom=cap*bellBloom(bell,t,ro,phi,spoke,yaw,tide);
        }
        // Small refracting combs. Colour races along each rib while the
        // darker channels and glints travel with the shell's curvature.
        let comb=height*(55.-13.*seed)+5.3*t+1.8*sway+1.7*channel;
        let combLight=0.5+0.5*cos(comb);
        let flap=0.5+0.5*sin(9.2*height+2.15*heading-1.75*t-1.9*bell.stroke);
        let chroma=5.7*height+0.67*t-2.1*s.melody.x+1.4*s.chord.x+1.36*sway+0.54*sin(lane);
        let glaze=0.5+0.5*cos(vec3f(chroma)+vec3f(0.,2.08,4.19));
        let opal=vec3f(0.013)+1.53*glaze*glaze*glaze;
        let curlLight=cos(comb*0.32+0.42*lane);
        let rib=pin(channel-0.992,0.066);
        let ridge=pin(channel-0.44-0.48*curlLight,0.122);
        let rivulet=pin(channel+0.47+0.36*cos(comb*0.23-0.3*lane),0.124);
        let lights=sq(sq(combLight))*combLight*(rib+0.27*ridge);
        let dip=0.5+0.5*sin(3.21*height+0.62*t-0.89*s.gesture.z);
        let streamer=opal*(0.19+0.79*sq(flap));
        c+=cap*(streamer*(0.33*rib+0.28*ridge)+BELL_FROST*0.072*ridge*flap);
        c+=cap*lights*(0.23*BELL_FROST+opal)*(0.89+0.51*s.rhythm2.y);
        c+=cap*mix(paint,BELL_FROST,0.51)*(0.09+0.21*dip)*rivulet*sq(combLight);
        let reflection=0.71*b+0.67*z+0.021*channel+0.066*a+0.04*sin(t*0.61);
        let sheen=pin(reflection-0.946,0.016)*(0.16+0.81*sq(az));
        let glint=sq(sq(0.5+0.5*cos(ray*7.+t+0.41*net)));
        c+=cap*BELL_FROST*sheen*(0.24+0.65*glint);
        c+=edge*mix(pearl,BELL_FROST,0.72)*(0.42+1.10*glint);
        let beads=sq(0.5+0.5*cos(moon*58.+3.2*t));
        let pearls=beads*beads*beads;
        c+=rim*(0.31*pearl+0.39*sun+BELL_FROST*(0.17+1.21*pearls))+caustic*(paint*0.057+sun*0.053);
        // A pressure impulse starts at the margin on the struck side.
        // The distant combs light later as it spreads across the dome.
        let across=abs(vec4f(moon*0.61)-0.58*s.side[0]);
        let reach=0.081+0.24*across+0.21*height+0.066*bell.distance;
        let impulse=front(0u,reach,0.16,0.401,0.43*a)*s.transport.w;
        let streak=front(4u,0.49*abs(vec4f(a)-s.side[2])+0.22*height,0.21,0.211,0.4*a);
        let edgeColour=mix(BELL_FROST,sun,satur(0.53+0.39*sin(5.*heading+1.64*t)));
        c+=cap*impulse*(0.59*opal+0.38*sun)*(0.047+0.14*shade+1.47*rib+0.63*ridge);
        c+=rim*impulse*(1.13*edgeColour+0.72*opal);
        c+=cap*streak*(0.47*edgeColour+0.79*opal)*lights*1.85;
        c=c*(1.-blossom.a)+blossom.rgb;
    }
    if y>hi+0.011 { return c; }
    let silk=bellSilk(bell,t,x,y,hi,paint,sun,pearl);
    return c+silk*(0.84+0.31*band);
}

// A distant shaft of caustic light crosses the bell more slowly than the
// glass. Put the surface above the viewport, even in a tall window.
fn seaLight(p:vec2f,t:f32,tag:f32)->vec3f {
    let height=clamp(s.view.x/s.view.y,0.24,1.);
    let q=turn(p*vec2f(1.,height),0.081*sin(0.287*t+tag));
    let top=smoothstep(-0.19,1.42,q.y);
    let ray=q.x/max(0.39,2.21-q.y)+0.068*sin(0.23*t)+0.026*s.stereo.x;
    let glare=pin(ray-0.027-0.096*sin(0.23*t+tag),0.25);
    var raylight=vec3f(0.);
    if top>0. {
        let beams=ray*16.+1.88*cos(ray*9.1+0.52*t+tag);
        let bend=sin(ray*39.+0.47*t+0.14*q.y)+0.72*cos(ray*57.-0.38*t+tag);
        let shaft=0.5+0.5*cos(beams+0.64*bend);
        let fine=0.5+0.5*cos(4.1*beams+1.71*bend+0.14*t);
        let rays=sq(shaft)*(0.48+0.52*sq(fine))+0.28*sq(fine);
        let glint=0.57+0.19*s.chord.w+0.22*s.lead.z;
        let tint=mix(vec3f(0.029,0.17,0.42),vec3f(0.003,0.331,0.426),0.5+0.48*sin(tag+0.142*t));
        raylight=tint*glint*(0.24+0.76*glare)*top*(0.32+0.86*rays);
    }
    let haze=0.15*vec3f(0.037,0.16,0.67)*pin(length(p-vec2f(0.,0.15)),0.94);
    return raylight+haze;
}
fn drift(xy:vec2f,time:f32,band:f32)->vec3f{
    let t=time*0.82;
    let bell=bellPose(t,0.);
    let uv=xy*1.094-bell.origin;
    let tag=2.39996*edition(3.);
    var c=seaLight(xy,t,tag);
    if abs(uv.x)<1.098{
        c+=medusa(uv,t,band,bell)*0.75*(1.-smoothstep(0.974,1.098,abs(uv.x)));
    }
    // Stage the smaller swimmers against the unused edges of the window.
    // They sit behind the soloist and pass more slowly across the frame.
    let aspect=s.view.x/s.view.y;
    let portrait=1.-smoothstep(0.65,1.13,aspect);
    let spread=smoothstep(1.,1.79,aspect);
    let view=vec2f(aspect,1.)/lensScale();
    let lane=xy+focus()*view*0.621;
    let side=select(-1.,1.,lane.x>=0.);
    let phase=0.39*t+1.37*side+tag;
    let centre=mix(0.852+0.359*spread,0.581,portrait);
    let rise=mix(0.48-0.21*spread,min(2.71,0.63*view.y),portrait);
    let spacing=0.052*sin(phase*0.71)+0.32*max(aspect-1.8,0.);
    let at=vec2f(side*(centre+spacing),side*rise+0.204*sin(phase+0.58*side));
    let small=0.239+0.126*spread+0.13*portrait;
    let size=small*(0.958+0.187*cos(phase*0.81)-0.042*side);
    let q=(lane-at)/size;
    let shadow=smoothstep(0.63,0.89,length(uv*vec2f(1.,0.71)));
    if abs(q.x)<1.21 && q.y<1.08 && q.y> -2.02 && shadow>0. {
        let local=t+1.3*side+0.64*sin(phase);
        let dancer=bellPose(local,side);
        let shift=vec2f(0.04*dancer.sway,0.26*dancer.origin.y+0.086*dancer.stroke);
        let fade=1.-smoothstep(0.92,1.205,abs(q.x));
        let distance=0.24+0.111*spread+0.081*portrait;
        c+=medusa(q-shift,local,band,dancer)*(distance*shadow*fade);
    }
    return c;
}

// Pinpoint, native-resolution light rides the slower glass and folds.
// Every emitter has a persistent seed. It wraps only while invisible.
fn medusaDust(v:u32,id:u32)->Gem {
    // 2048 drifting motes, 6144 rib glints and a 4096-point spiral.
    let a=random(id+211u);
    let b=random(id+4777u);
    let c=random(id+9281u);
    let d=random(id+32111u);
    let e=random(id+73919u);
    let f=random(id+92753u);
    let t=s.orbit.x*0.82;
    let fade=smoothstep(0.17,0.93,worldWeight(3.))*s.transport.w;
    let frost=vec3f(0.36,1.14,1.73);
    let rose=vec3f(1.73,0.132,0.524);
    let amber=vec3f(1.81,0.65,0.146);
    var point=vec2f(0.);
    var size=1.;
    var light=0.;
    var hue=vec3f(0.);
    if id<2048u {
        // Slow parallax. A high strike can light a patch of plankton.
        let layer=0.23+0.77*sq(c);
        let rate=0.027+0.032*layer;
        let k=fract(a+t*rate);
        let y=(k-0.5)*3.7;
        let x=(b-0.5)*5.2+0.18*sin(2.3*y+0.56*t+TAU*e)+0.074*cos(t*0.39+7.*k);
        point=vec2f(x,y)+focus()*vec2f(s.view.x/s.view.y,1.)*(0.67-layer);
        let tilt=clamp(x,-1.,1.);
        let shimmer=0.5+0.5*sin(t*(0.53+0.98*f)+b*27.+TAU*c);
        let ping=front(4u,abs(s.glint-f)*2.+0.27*abs(x),0.211,0.218,0.65*tilt);
        let flare=sq(sq(d));
        size=1.46+4.1*layer+5.1*flare;
        let near=smoothstep(0.5,1.03,length(point));
        light=(0.21+0.79*near)*(0.031+0.13*flare)*sq(sin(PI*k))*(0.18+0.82*shimmer+1.24*ping);
        hue=mix(frost,rose,0.26+0.25*tilt);
    } else {
        let bell=bellPose(t,0.);
        let strand=id%12u;
        let key=s.notes[strand/4u][strand%4u]*s.tonality.z;
        let pressure=bell.stroke;
        let shine=sq(sq(d));
        var q=vec2f(0.);
        if id<8192u {
            // Invert the shell's longitude at this latitude to find the rib.
            let kind=bell.phase;
            let u=fract(a-0.061*t-s.wheel.y/24.);
            let phi=1.47*u;
            let y=sin(phi);
            let roll=ribBend(bell,y,t);
            let line=fract(f32(id%16u)/16.-t*0.57/(TAU*16.)+0.5)-0.5;
            let glint=sin(51.*phi+4.1*t+TAU*line+13.*b);
            let wave=0.04+0.42*shine+0.17*key;
            let view=(line*TAU*16.+(c-0.5)*wave)/ribCount(bell)-roll;
            let arc=sin(view);
            let z=0.17*y;
            let r2=max(0.,1.-y*y-sq(z*arc));
            let x=arc*(sqrt(r2)+z*cos(view));
            let visible=1.-smoothstep(0.96,1.44,abs(view)+0.67*y*y);
            let flare=front(4u,0.51*abs(s.side[2]-x)+0.27*y,0.183,0.212,0.58*x);
            q=vec2f(x*bell.span,y*bell.height);
            let energy=0.5+0.5*cos(9.3*phi+0.97*t+0.62*glint);
            let path=smoothstep(0.,0.085,min(u,1.-u));
            light=visible*path*(0.041+0.29*shine+0.17*key)*(0.086+1.19*sq(energy)+0.72*flare);
            size=1.51+1.17*e+1.13*shine+0.62*flare;
            hue=mix(frost,amber,0.5+0.47*sin(4.36*view+6.*y+0.72*t+kind));
        } else {
            // A small spiral of notes, seen through the combs.
            let k=fract(a-0.064*t-s.wheel.y/24.);
            let branch=f32(strand);
            let r=0.091+0.419*sq(k)+0.087*key+0.041*pressure+0.115*s.poise.z;
            let spin=TAU*branch/12.+7.8*r+0.39*t+bell.phase+0.33*s.poise.x;
            let angle=spin+0.16*sin(14.*r-1.37*t)+0.16*(b-0.5);
            let centre=bellHeart(t);
            let x=r*cos(angle)+centre.x;
            let y=r*sin(angle)/0.87+centre.y;
            q=vec2f(x*bell.span,y*bell.height);
            let quiet=1.-smoothstep(0.7,1.,length(vec2f(x,y)));
            let flow=smoothstep(0.,0.23,min(k,1.-k))*quiet*smoothstep(-0.12,0.04,y);
            let pulse=0.5+0.5*sin(angle*3.-0.89*t-5.2*r);
            light=flow*(0.033+0.094*key+0.061*shine)*(0.183+0.96*sq(pulse)+0.4*pressure);
            size=1.4+1.15*d+0.77*key;
            hue=mix(rose,amber,0.53+0.42*cos(branch+1.7*t));
        }
        point=bellPoint(bell,t,q);
    }
    return cloudLight(v,vec3f(point,c),hue,size,light*fade);
}
