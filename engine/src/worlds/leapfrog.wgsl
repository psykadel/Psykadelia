// A pair of coaxial vortex rings take turns slipping through one
// another. Bass feeds the vermilion threads, treble the turquoise.
struct DyeRing {
    axis:f32, reach:f32, curl:f32, bank:f32, tilt:f32, pulse:f32
}
fn inkCycle()->f32{
    return TAU*fract(s.wheel.z*0.25)+1.139*edition(119.);
}
fn dyeFlow(side:f32)->DyeRing {
    let t=s.orbit.x;
    let phase=inkCycle();
    let slot=sin(phase);
    let curl=0.611*side*cos(phase);
    let distance=0.797*side*slot;
    let tide=select(s.rhythm.x,s.diction.x,side>0.);
    let radius=0.531-0.311*curl+0.061*tide+0.047*s.poise.y;
    let tilt=0.631+0.419*cos(0.231*t+phase)+0.071*s.poise.w;
    let bank=0.391*sin(0.241*t+0.79*edition(119.))+0.141*s.poise.x;
    return DyeRing(distance,radius,curl,bank,tilt,pin(slot,0.47));
}
fn dyeCamera(p:vec3f,ring:DyeRing)->vec3f{
    let v=pose(p,0.,ring.tilt,ring.bank);
    return vec3f(v.x*1.11,v.y,v.z);
}

fn leapfrogTrace(u:f32,track:u32)->Stroke{
    let t=s.orbit.x;
    let side=select(-1.,1.,track>=24u);
    let ring=dyeFlow(side);
    let k=f32(track%24u);
    let band=(k+0.5)/24.;
    let pitch=0.043+0.463*band+select(0.,0.441,side>0.);
    let phase=TAU*band;
    // A spiral of three revolutions with continuously varying radius.
    let a=3.*TAU*u+0.311*t*side+phase;
    let age=111.*u;
    let note=sampleHistory(pitch,age);
    let hit=detailHistory(pitch,age).z;
    let energy=0.57*note+0.71*hit;
    let curl=phase+5.31*u-0.719*t+0.631*ring.curl;
    let wave=sin(7.*a+0.591*phase+1.73*t);
    let pinch=sin(4.*a+0.71*wave-0.57*t);
    let wrinkle=0.731*pinch+0.271*wave;
    let run=0.083+0.091*u;
    let lobe=0.137*ring.pulse+0.057*energy;
    let radius=ring.reach+run*cos(curl)+lobe*wrinkle+0.041*note;
    let x=ring.axis+run*sin(curl)-side*u*0.173+0.231*ring.curl*wave;
    let p=dyeCamera(vec3f(x,radius*cos(a),radius*sin(a)),ring);
    let dw=7.*cos(7.*a+0.591*phase+1.73*t);
    let dp=cos(4.*a+0.71*wave-0.57*t)*(4.+0.71*dw);
    let dr=lobe*(0.731*dp+0.271*dw);
    let dx=0.231*ring.curl*dw;
    let tangent=dyeCamera(vec3f(dx,dr*cos(a)-radius*sin(a),dr*sin(a)+radius*cos(a)),ring);
    let warm=vec3f(1.719,0.093,0.017);
    let cool=vec3f(0.019,0.927,1.231);
    let sun=vec3f(1.539,1.111,0.479);
    let raw=select(warm,cool,side>0.);
    let dye=mix(raw,sun,satur(0.431*energy+0.331*sq(0.5+0.5*wrinkle)));
    let shimmer=pin(sin(3.71*curl+4.73*u),0.191);
    let depth=0.39+0.611*smoothstep(-0.417,0.729,p.z);
    let fade=smoothstep(0.,0.047,u)*(1.-smoothstep(0.691,1.,u));
    let strength=0.071+0.177*energy+0.093*shimmer+0.029*ring.pulse;
    return Stroke(p.xy,tangent.xy,dye*strength*fade*depth,1.691+1.871*energy+1.031*shimmer);
}

fn leapfrogRibbon(x:f32,z:f32,note:f32)->vec2f{
    let phase=inkCycle();
    let swell=sin(4.511*x-2.*phase+2.171*z+0.131*s.orbit.x);
    let y=0.147*swell+0.111*cos(phase)*x+0.731*note-0.071*z;
    let bank=0.391*sin(0.241*s.orbit.x+0.79*edition(119.))+0.141*s.poise.x;
    return turn(vec2f(1.33*x,y),bank);
}
fn leapfrogFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(leapfrogRibbon(x,z,note),0.837-0.209*z,2.39*x-1.719*z);
}
fn leapfrogOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return leapfrogRibbon(2.*u-1.,0.711*k,note*0.41+scatter);
}

fn dyeMist(p:vec2f,side:f32)->vec3f{
    let ring=dyeFlow(side);
    let v=turn(p/vec2f(1.11,1.),-ring.bank);
    let width=sin(ring.tilt);
    let q=vec2f((v.x-ring.axis*cos(ring.tilt))/max(width,0.13),v.y);
    let a=atan2(q.y,q.x);
    let t=s.orbit.x;
    let wave=sin(7.*a*side+0.711*t+0.31*ring.axis);
    let distance=length(q)-ring.reach;
    let swirl=turn(q,side*(0.31*sin(9.*distance+2.11*wave)+0.21*t));
    let f=0.39*weaveCloud(swirl*5.311+0.113*t);
    let smoke=weaveCloud(q*8.+2.191*f+vec2f(0.19*t,0.));
    let curl=7.19*f+1.39*smoke+0.31*sin(13.9*distance+0.33*t);
    let grain=noise2(swirl*17.3+curl*0.61);
    let floss=pin(sin(curl+0.741*grain+1.311*wave),0.21);
    let veil=sq(0.13+smoke)*(0.391+floss);
    let d=distance+0.057*wave+0.151*(f-0.319);
    let sheet=pin(d,0.197+0.139*ring.pulse);
    let dusting=pin(d+0.31*smoke,0.179);
    let glow=sheet*sq(0.311+f+0.31*smoke)+0.391*dusting*smoke;
    let thread=pin(d+0.061*curl-0.191,0.119);
    let coat=vec3f(1.19,0.571,0.349)*floss*sq(grain)*0.291*thread;
    let warm=vec3f(0.893,0.081,0.031);
    let cool=vec3f(0.011,0.371,0.713);
    let shade=select(warm,cool,side>0.);
    let hold=0.617+0.211*ring.pulse+0.17*s.chord.y;
    return shade*hold*(glow+1.071*veil*thread)+coat;
}

@fragment fn leapfrog(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,114u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let fog=weaveCloud(p*vec2f(2.43,4.73)+vec2f(-0.093*t,0.117*t));
    let sky=vec3f(0.031,0.019,0.071)*sq(0.437+fog);
    let flare=dust(13.37*p-vec2f(t*0.137,0.),t);
    var c=sky+vec3f(0.719,0.49,0.217)*flare;
    c+=dyeMist(p,-1.)+dyeMist(p,1.);
    c+=recordedLight(p,114u);
    return expose(q,c/(1.+0.33*c));
}
