// Quasar • the light behind the shadow climbs over it. The same
// deflection must bend the live spectrum and the incandescent gas.
struct Quasar {
    ring:f32,
    incline:f32,
    roll:f32,
    bend:f32,
}
fn quasarPose()->Quasar{
    let t=0.86*s.orbit.x;
    let alt=edition(2.)*2.399;
    let ring=0.343+0.061*cos(t*0.36+alt)+0.039*s.feeling.w+0.013*s.chapter.w;
    let incline=0.189+0.063*cos(0.43*t-alt)+0.029*s.feeling.z+0.053*s.melody.x;
    let roll=0.373*sin(0.39*t+alt)+0.171*cos(alt)+0.073*s.tone.x;
    return Quasar(ring,incline,roll,ring*(0.827-0.39*incline));
}
fn deflection(g:Quasar,v:f32)->f32{
    return g.bend*sq(max(0.,v));
}
// At disc radius R, projected radius b solves b*b=R*(b*scale+bend).
// Use the positive root for geometry and its inverse for the painting.
fn quasarPoint(g:Quasar,d:vec2f,r:f32)->vec2f{
    let plane=d*vec2f(1.,g.incline);
    let projected=max(0.0001,dot(plane,plane)*r);
    let factor=0.5+0.5*sqrt(1.+4.*deflection(g,d.y)/projected);
    return r*factor*plane;
}
fn quasarFold(x:f32,z:f32,note:f32)->Fold{
    let t=s.orbit.x;
    let g=quasarPose();
    let phase=PI*x-1.19+0.42*sin(t*0.2838)+1.51*z;
    let d=vec2f(cos(phase),sin(phase));
    let e=1.324-0.741*z+0.069*sin(3.*phase+0.33*t+0.42*z);
    let xy=quasarPoint(g,d,e+0.59*note);
    let flare=0.04*d.x*sin(2.35*d.x+0.61*t-2.7*z)*s.style.x;
    let pos=xy+vec2f(0.,flare+d.y*(0.029+0.49*note));
    let visible=mix(1.,smoothstep(g.ring-0.031,g.ring+0.079,length(pos)),smoothstep(-0.09,0.07,d.y));
    return Fold(turn(pos,-g.roll),(0.81-0.17*d.y)*visible,-0.7+2.8*abs(x)+1.79*z);
}
fn quasarOrbit(d:vec2f,k:f32,note:f32,scatter:f32)->vec2f{
    let g=quasarPose();
    let r=(0.58+0.74*k+scatter)*(0.95+0.166*note);
    let bend=smoothstep(0.,0.38,k);
    let circle=d*(g.ring+0.053*note+scatter);
    return turn(mix(circle,quasarPoint(g,d,r),bend),-g.roll);
}
fn nebula(st:vec2f,t:f32)->vec3f {
    // Refractive eddies in a continuously advected flow.
    var q=st;
    var w=1.;
    var intensity=0.;
    var tint=0.;
    var cloud=0.;
    for(var i=0;i<3;i++){
        let id=f32(i);
        let delta=0.38*sin(q*1.62+t*vec2f(0.35,-0.24)+id*0.45);
        q=turn(q,1.34)+delta;
        let wave=sin(q.x+1.4*sin(q.y+0.28*t)+0.25*t);
        let noise=sin(q.y+0.4*t+0.4*wave);
        intensity+=w*wave;
        tint+=w*noise;
        cloud+=w*abs(wave+0.81*noise);
        q=1.92*q+2.8;
        w*=0.59;
    }
    return vec3f(intensity,tint,cloud);
}
// Bright notes unwind as two opposed helices. Keep the first span live,
// then follow the pitch history as the light travels away from the disc.
fn quasarJets(xy:vec2f,g:Quasar,t:f32)->vec3f{
    let y=abs(xy.y)-0.88*g.ring;
    let border=0.17+0.37*y;
    if y<=0. || y>=1.54 || abs(xy.x)>border {return vec3f(0.);}
    let lag=34.*max(0.,y-0.091);
    let voice=phraseAt(lag);
    let power=smoothstep(0.117,0.71,voice.y);
    let fringe=1.-smoothstep(0.61*border,border,abs(xy.x));
    let gain=smoothstep(0.,0.076,y)*fringe*(1.-smoothstep(0.53,1.54,y))*power;
    let pitch=clamp(voice.x-0.371,-0.17,0.173);
    let x=sign(xy.y)*xy.x-y*(1.21*pitch+0.083*voice.z);
    let phase=(11.61+2.19*cos(edition(2.)*1.731))*y-3.27*t+1.11*voice.z;
    let waist=0.021+0.157*y;
    let twist=sin(phase);
    let fore=x+waist*twist;
    let aft=x-waist*twist;
    let pixel=fieldPixel();
    let crossing=sq(cos(phase));
    let knot=pin(x,0.017+0.131*waist);
    let edge=thread(abs(x)-waist*(1.117+0.221*twist),0.0023,pixel);
    let near=thread(fore,0.0067,pixel)+0.221*pin(fore,0.034);
    let far=thread(aft,0.0067,pixel)+0.221*pin(aft,0.034);
    let amber=vec3f(1.68,0.091,0.291);
    let ice=vec3f(0.041,0.57,1.69);
    let shade=0.51+0.32*cos(phase);
    let light=mix(ice*far,amber*near,shade);
    let plume=vec3f(1.14,0.793,0.461)*knot*(0.071+0.391*voice.w+0.611*sq(crossing));
    return (light+plume+ice*0.173*edge)*gain;
}
fn quasarWave(r:f32)->f32{
    let age=s.marks[0];
    let ring=(r-0.539-3.41*age)*7.91;
    let strikes=s.marks[1]*smoothstep(vec4f(0.),vec4f(0.021),age)*(1.-smoothstep(vec4f(0.17),vec4f(0.43),age));
    return min(1.,dot(strikes,vec4f(1.)/(1.+ring*ring)));
}
// Outside the projected disc, skip the three turbulent layers. Both
// ends of the interval fade to zero before the early return.
fn quasarGas(d:vec2f,u:vec2f,rad:f32,time:f32,sun:vec3f,cold:vec3f,lilac:vec3f)->vec4f{
    if rad<=0.421 || rad>=3.41 {return vec4f(0.);}
    let t=0.86*time;
    // sin(6*azimuth - 0.87*t), using the disc direction we already have.
    let spiral=turn(d,-0.145*t);
    let twice=2.*spiral.x*spiral.y;
    let six=twice*(3.-4.*twice*twice);
    let inflow=1.1*log(rad+0.22);
    let swirl=0.22*t-3.66*inflow;
    let polar=turn(d,swirl);
    let noisy=nebula(polar*(1.87+rad*1.5)+inflow*0.74,time*0.84);
    let grain=noise2(polar*(4.17+rad*3.7)+inflow+0.49*t);
    let wave=quasarWave(rad);
    let b=rad+0.059*noisy.x+0.019*noisy.y-0.047*wave+0.033*(grain-0.5);
    let gas=exp(-2.41*abs(b-0.839))*smoothstep(0.421,0.73,rad);
    let zone=0.09+0.91*smoothstep(-1.07,0.53,noisy.x*0.71+noisy.y*0.43);
    let streak=0.5+0.5*cos(91.*b+noisy.z*4.1+0.21*t);
    let flow=0.5+0.5*cos(25.*b+noisy.y*2.7+six);
    let strands=0.379*sq(streak)+0.67*sq(sq(flow));
    let shift=0.5+0.5*cos(0.13*t+3.86*u.x+noisy.x*1.27+1.71*b+s.style.y+0.69*s.chord.x);
    let heated=mix(mix(cold,lilac,smoothstep(0.04,0.55,shift)),sun,smoothstep(0.44,0.86,shift));
    let value=gas*zone*(1.-smoothstep(2.69,3.41,rad));
    return vec4f(heated*value*(0.087+strands+0.153*noisy.z+0.59*wave),value);
}

fn starfire(p:vec2f,time:f32,band:f32)->vec3f{
    let t=0.86*time;
    let g=quasarPose();
    let lens=g.ring;
    let xy=turn(p,g.roll);
    let r=max(length(xy),0.0001);
    let u=xy/r;
    let a=atan2(xy.y,xy.x);
    let warp=(r-lens)/lens;
    let plane=vec2f(u.x,u.y/g.incline);
    let scale=inverseSqrt(max(0.00001,dot(plane,plane)));
    let d=plane*scale;
    let rad=r*r/max(0.0001,r*scale+deflection(g,d.y));
    let tide=0.5+0.5*cos(0.14*t+s.style.y);
    let sun=mix(vec3f(1.95,0.34,0.061),vec3f(1.56,0.043,0.261),tide);
    let cold=mix(vec3f(0.047,0.65,1.71),vec3f(0.058,1.14,0.92),tide);
    let lilac=vec3f(0.37,0.035,0.88);
    let gas=quasarGas(d,u,rad,time,sun,cold,lilac);
    // Light from the underside is squeezed into progressively finer arcs.
    let lensPixel=fieldPixel()/lens;
    let spin=turn(u,warp*1.61+0.47*t);
    let swirlA=noise2(spin*3.17+0.47*t);
    let swirlB=noise2(spin*7.71+3.7*swirlA-0.37*t);
    let haze=0.67*swirlA+0.33*swirlB;
    let v=warp+0.039*(haze-0.5);
    let glint=thread(warp,0.013,lensPixel)+0.37*thread(warp-0.053,0.0047,lensPixel);
    let aureole=0.461*pin(v,0.083)+0.17*pin(v-0.13,0.023);
    let side=satur(-u.y);
    let wide=side*0.34+0.047;
    let echo=v-wide*(0.77+0.51*haze+0.171*band);
    let twisted=0.5+0.5*sin(63.*v-5.*a+t*0.59+7.74*haze);
    let second=0.41*thread(echo,0.014,lensPixel)+0.237*pin(echo,wide*0.31)*(0.57+twisted);
    let halo=exp(-abs(v)*2.53)*smoothstep(-0.23,-0.016,v)*(0.113+0.57*sq(twisted));
    let flare=0.5+0.5*cos(5.*a+t*0.81+5.*log(r)+1.43*sin(a*4.-t*0.35));
    let atlas=mix(cold,sun,0.5+0.5*sin(a+0.22*t+1.04*swirlB));
    let field=atlas*exp(-0.86*abs(v))*haze*(0.057+0.149*sq(flare)+0.14*sq(twisted))*smoothstep(0.27,1.,r/lens);
    // Deflect a slow, sparse field of background stars. The innermost
    // images stretch into arcs. The disc crosses in front of them.
    let distance=max(0.,r-lens*lens/r);
    let sky=turn(u*distance,0.031*t+0.41/(1.+distance));
    let wind=sky*2.1+spin*0.31+0.041*t;
    let vapourA=noise2(wind);
    let vapourB=noise2(wind*2.31+vapourA*1.47);
    let cloud=0.63*vapourA+0.37*vapourB;
    let aurora=mix(cold,lilac,0.51+0.49*cos(1.47*distance+5.36*cloud-0.137*t));
    let cirrus=pin(cloud-0.59-0.083*sin(a*4.+r*7.3+0.39*t),0.127);
    let stars=dust(sky*14.27,t);
    let skyMask=smoothstep(0.03,0.68,warp)*(1.-0.74*gas.a);
    let dustLight=vec3f(0.83,0.97,1.41)*(0.41+1.73*s.kit.z)*stars;
    let night=(aurora*sq(cloud)*(0.039+0.121*cirrus)+dustLight)*skyMask;
    let fire=(0.67+0.81*band+0.27*s.rhythm.z)*(0.41+0.91*haze);
    let core=atlas*(halo*haze+aureole)*fire+vec3f(1.93,0.91,0.33)*glint;
    let reflection=mix(cold,vec3f(1.41,0.81,0.16),haze)*second*side;
    let front=1.-smoothstep(-0.193,0.,xy.y);
    let veil=mix(front,1.,smoothstep(-0.03,0.36,warp));
    let beam=quasarJets(xy,g,t);
    return (0.851-0.45*u.x)*gas.rgb*veil+core+field+reflection+beam+night;
}
