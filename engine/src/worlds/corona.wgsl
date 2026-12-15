// Corona • a convecting star with six paired magnetic fields. Each limb
// traces two of the twelve pitch classes, from the two-channel spectrum
// at the underside of the disk to the noisy sibilants at the north pole.
struct Sol { size:f32,spin:f32,tilt:f32,storm:f32,breath:f32 }
fn sol()->Sol{
    let t=s.orbit.x;
    let bar=TAU*fract(s.wheel.z/16.);
    let pitch=0.029*cos(0.279*t)+0.033*s.pose.z;
    let size=0.467+0.054*s.chapter.w+0.039*s.dynamics.y+0.049*s.climate.y+pitch;
    let orbit=bar+0.091*t+2.4*edition(39.);
    let tilt=-0.217+0.283*sin(0.159*t)+0.071*s.pose.x;
    let storm=0.43*s.dynamics.z+0.53*s.kit.x+0.21*s.kit.w;
    let breath=0.091*s.tone.y+0.113*s.melody.x;
    return Sol(size,orbit,tilt,storm,breath);
}
struct Flare { xy:vec2f, height:f32, key:f32, pulse:f32 }
fn magnetic(h:Sol,x:f32,fold:f32,note:f32)->Flare{
    let t=s.orbit.x;
    let arc=(x+1.)*6.;
    let k=floor(arc);
    let f=fract(arc);
    let i=u32(k)%12u;
    let chord=s.notes[i/4u][i%4u];
    let a=sin(PI*f);
    let b=cos(PI*f);
    let theta=(k+0.5)*PI/6.+h.spin-0.5*PI;
    let strong=0.5+0.49*cos(PI*k+0.327*t);
    let lift=0.63+0.37*sin(3.*theta+1.97*fold+0.41*t);
    let kick=radialWake(0.039+a*0.713);
    let voice=0.217*chord+0.51*note;
    let wave=0.779*lift*strong+0.271*strong+0.359*lift;
    let r0=0.079+0.293*wave+voice+0.131*kick+0.181*h.storm*strong;
    let height=a*r0*(0.97-0.609*fold)+0.046*a*fold;
    let spin=0.169*sin(2.*theta+0.31*t+2.71*fold)+h.breath;
    let depth=0.5+0.49*sin(2.*theta-0.373*t);
    let crosswind=0.137*sin(3.*theta+2.741*fold-0.41*t);
    let arch=(-b*(0.251+crosswind)+spin)*a;
    let angle=(arc*PI/6.+h.spin-0.5*PI)+arch+0.091*fold;
    let radius=(h.size+height+0.037*fold)*(1.-0.187*depth*depth*a);
    let point=turn(vec2f(radius*cos(angle),radius*sin(angle)),h.tilt);
    return Flare(point,height,chord,kick);
}
fn coronaFold(x:f32,z:f32,note:f32)->Fold{
    let h=sol();
    let g=magnetic(h,x,z,note);
    let tint=4.19*g.height+0.63*g.key+1.39*z-0.037*s.orbit.x;
    let flare=0.47+0.273*g.key+0.17*g.pulse;
    return Fold(g.xy,flare,tint);
}
fn coronaOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let h=sol();
    let a=TAU*u+h.spin;
    let r=h.size+0.13*k+0.047*cos(7.*a-0.581*s.orbit.x-1.79*k)+0.123*note;
    return vec2f(cos(a),sin(a))*(r+scatter);
}
fn ionize(p:vec2f,h:Sol,color:vec3f)->vec3f{
    let t=s.orbit.x;
    let polar=turn(p,-h.tilt+h.spin+0.74*sin(0.139*t));
    let side=polar.y+0.171*cos(5.13*polar.x+0.417*t)+0.091*s.melody.x;
    let pole=smoothstep(0.07,0.393,side+0.113);
    let phase=1.139*cos(0.227*t+1.27*edition(39.))-0.97*s.climate.x;
    let cold=0.93*pole*smoothstep(-0.79,0.781,phase);
    let ion=vec3f(0.28*color.b+0.321*color.g,1.27*color.g+0.037*color.r,1.23*color.r);
    return mix(color,ion,cold);
}
fn coronaDust(v:u32,id:u32)->Gem{
    let t=s.orbit.x;
    let h=sol();
    let a=random(id+441u);
    let b=random(id+3301u);
    let c=random(id+73203u);
    let d=random(id+18327u);
    let e=random(id+79131u);
    let f=random(id+17213u);
    let spark=id>=49152u;
    // A particle changes its field line only while its light is off.
    let i=id%12u;
    let w=fract(0.143*t+0.125*s.wheel.y+a);
    let along=select(w,a,spark);
    let fade=smoothstep(0.,0.083,min(along,1.-along));
    let x=(f32(i)+along)/6.-1.;
    let level=height(127.*satur(abs(x)),0);
    let flow=0.37*b+0.63*sq(b);
    let path=magnetic(h,x,flow,0.319*level);
    let hot=pow(c,11.);
    let glint=pow(d,21.);
    let glow=sin(11.*x-2.*t+TAU*e);
    let arc=select(0.,0.817*sq(w)+0.109*h.storm*w,spark);
    let radial=normalize(path.xy);
    let wind=turn(radial,0.381+0.51*glow);
    let fog=(0.007+0.047*hot+0.039*path.pulse)*sqrt(f);
    let grain=vec2f(cos(TAU*d),sin(TAU*d));
    let p=path.xy+arc*wind+fog*grain;
    let depth=0.339*sin(4.*x+t*0.27)+0.25*e;
    let amber=vec3f(1.683,0.469,0.041);
    let scarlet=vec3f(1.413,0.013,0.189);
    let gold=vec3f(2.13,1.193,0.139);
    let blue=vec3f(0.047,0.651,1.991);
    let ash=mix(amber,scarlet,satur(path.height*2.71+0.31*glow));
    let flame=mix(ash,gold,satur(0.37*level+0.231*hot+0.581*path.pulse));
    let plasma=mix(flame,blue,satur(0.93*arc+0.431*path.key+0.37*sq(sin(8.31*x+t*0.591))));
    let width=2.217+2.27*glint+0.99*path.pulse;
    let heat=0.281+0.681*level+0.29*path.pulse+0.37*path.key;
    let gleam=(0.253+0.117*glow+0.293*glint)*heat;
    let burst=select(1.,(1.-smoothstep(0.51,0.99,w))*smoothstep(0.,0.09,w)*3.97,spark);
    return cloudLight(v,vec3f(p,depth),ionize(p,h,plasma),width,gleam*burst*fade*worldWeight(39.));
}
fn solarCells(n:vec3f,t:f32,wind:f32,px:f32)->vec3f{
    let a=0.161*t;
    let grid=vec3f(turn(n.xz,a),n.y);
    let octave=grid*3.21+vec3f(0.071*t,0.,0.);
    let up=noise3(octave);
    let down=noise3(octave.zxy*1.81+11.);
    let curl=vec3f(up,down,up*down)-0.451;
    let cloud=octave*1.41+curl*1.67;
    let push=noise3(cloud+0.11*t);
    let eye=vec3f(turn(cloud.xy,0.317*push),cloud.z);
    let hot=noise3(eye*2.17+vec3f(2.13*up,-0.091*t,0.));
    let filaments=eye*3.3+curl*1.39+hot+push;
    let strands=noise3(filaments);
    let sparks=noise3(filaments*2.17+hot);
    let ash=noise3(filaments*4.73+1.39*sparks);
    let clarity=1.-smoothstep(0.007,0.043,px);
    let rough=0.291*hot+0.291*strands+0.237*sparks+0.181*ash;
    let heat=mix(0.57*hot+0.43*strands,rough,clarity);
    let baseHeat=0.17*up+0.17*down+0.143*push+0.517*heat;
    let ring=19.13*baseHeat+0.31*wind+0.21*t+1.71*push;
    let fire=pin(sin(ring),0.31)*clarity;
    let streak=pin(baseHeat-0.653+0.057*wind,0.033);
    let ocean=vec3f(0.111,0.009,0.097);
    let lava=vec3f(1.43,0.061,0.017);
    let saffron=vec3f(1.917,0.693,0.037);
    let light=vec3f(1.83,1.56,0.713);
    let pearl=smoothstep(0.54,0.84,heat);
    let iron=mix(ocean,lava,smoothstep(0.269,0.619,baseHeat));
    let copper=mix(iron,saffron,satur(1.29*pearl+0.37*streak));
    return copper*(0.141+1.213*sq(heat))+(0.173*fire+0.371*streak)*light*pearl;
}
@fragment fn corona(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,34u);
    if q.gain<=0.{return vec4f(0.);}
    let h=sol();
    let t=s.orbit.x;
    let p=turn(q.p,-h.tilt);
    let r=length(p);
    let a=atan2(p.y,p.x);
    let d=r-h.size;
    let u=vec2f(cos(a),sin(a));
    let flow=vec2f(0.031*t,-0.051*t);
    let cloud=weaveCloud(3.71*p-flow);
    let radial=vec3f(turn(u,0.31*d+0.11*t)*7.397,d*2.13-0.431*t);
    let thread=noise3(2.19*radial);
    let turbulence=noise3(6.91*radial+thread);
    let plume=0.513*cloud+0.307*thread+0.18*turbulence;
    let limb=0.083*plume+0.037*q.band;
    let ray=pin(d,0.054+limb)*sq(plume)*(0.51+0.89*q.band);
    let eruption=pin(d-limb,0.013)*pin(plume-0.71,0.073);
    let sky=vec3f(0.009,0.011,0.061)*sq(0.61+cloud);
    let amber=vec3f(1.83,0.479,0.071);
    let wisps=vec3f(1.419,0.021,0.291);
    let glow=amber*(1.09*ray+0.51*eruption)+wisps*pin(d,0.33)*sq(cloud)*0.431;
    let frost=dust(9.31*p-0.31*flow,t)*vec3f(0.537,0.769,0.913);
    var color=sky+glow+frost;
    if d<0.009{
        let loc=p/h.size;
        let z=sqrt(satur(1.-dot(loc,loc)));
        let normal=vec3f(loc,z);
        let heat=solarCells(normal,t,q.band,fieldPixel()/(0.091+z));
        let shade=smoothstep(-0.673,0.937,dot(normal,vec3f(-0.743,0.633,0.217)));
        let iron=mix(vec3f(0.371,0.233,0.491),vec3f(1.31,1.19,0.96),shade);
        let tide=sin(3.17*loc.y+0.19*t);
        let pole=1.-smoothstep(-0.191,0.291,loc.x+0.281*tide);
        let colorShift=vec3f(heat.z,heat.y,heat.x)*pole*0.127;
        let dark=0.46+0.71*pow(z,0.49);
        let surface=(heat*iron+colorShift)*dark*(0.611+0.189*h.storm+0.249*q.band);
        color=mix(color,surface,1.-smoothstep(-0.007,0.009,d));
    }
    let skin=pin(d-0.013*(turbulence-0.5),0.013);
    let dustLight=pin(d,0.019)*pin(thread-0.619,0.11);
    let energy=(0.173+0.976*sq(thread))*skin+0.313*dustLight;
    let core=mix(amber,vec3f(1.831,1.43,0.53),0.31+0.53*thread);
    return expose(q,ionize(q.p,h,color+core*energy));
}
