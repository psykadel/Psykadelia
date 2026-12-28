// Remanence. A paper bed of iron filings follows two invisible bar
// magnets. A stroke gets its direction from the field and its length,
// lift and reflected light from the spectrum under it.
const LD_INK=vec3f(0.007,0.013,0.029);
const LD_SAND=vec3f(1.357,1.09,0.673);
const LD_RED=vec3f(1.17,0.037,0.009);
const LD_BLUE=vec3f(0.009,0.113,0.53);

fn ldAspect()->vec2f {
    let aspect=s.view.xy/min(s.view.x,s.view.y);
    return vec2f(max(aspect.x,aspect.y),1.);
}

fn ldPosition(p:vec2f)->vec4f {
    let q=p/ldAspect();
    return vec4f(select(q,vec2f(-q.y,q.x),s.view.x<s.view.y),0.,1.);
}

struct Remanence {
    a:vec2f, b:vec2f, c:vec2f, d:vec2f, tilt:f32, power:f32,
}

fn ldPoles()->Remanence {
    let t=s.special.y;
    let seed=s.special.z*1.731;
    let phase=smoothstep(2.7,11.7,t);
    let swingBack=smoothstep(11.7,21.7,t);
    let split=smoothstep(4.1,10.23,t)*(1.-smoothstep(15.27,21.73,t));
    let swing=0.173*sin(t*0.641+seed);
    let drum=s.marks[0]*11.9;
    let attack=dot(s.marks[1],drum/(1.+drum*drum));
    let orbit=PI*0.5*(phase+swingBack);
    let r=0.597+0.053*attack+0.097*cos(t*0.573+seed);
    let u=turn(vec2f(r,0.),swing+orbit);
    let v=turn(vec2f(0.,0.843-0.31*split),orbit-0.713*swing);
    let center=vec2f(0.027*s.stereo.x,0.091*sin(0.619*t+seed));
    let offset=vec2f(0.131*sin(0.447*t-seed),-0.09*cos(0.717*t+seed));
    let run=smoothstep(0.,3.1,t)*(1.-smoothstep(20.73,24.91,t));
    return Remanence(center-u,center+u,offset+v,offset-v,split,run);
}

fn ldCharge(d:vec2f)->vec2f {
    return d/(0.007+dot(d,d));
}

// The difference in bearing to two poles is constant along a line of
// this planar field. Use its circular harmonics without an angle seam.
fn ldBearing(a:vec2f,b:vec2f)->vec2f {
    let z=vec2f(dot(a,b),a.y*b.x-a.x*b.y);
    return z*inverseSqrt(max(0.000001,dot(z,z)));
}
fn ldBand(z:vec2f)->f32 {
    let y=2.*z.x*z.x-1.;
    let w=2.*y*y-1.;
    return w*(4.*w*w-3.);
}

@fragment fn remanencePaper(p:Pixel)->@location(0) vec4f {
    let q=(2.*p.uv-1.)*s.view.xy/min(s.view.x,s.view.y);
    let paper=vec3f(0.021,0.013,0.037)*(0.33+0.67*pin(q.x+q.y*0.7,1.81));
    let tooth=seedAt(floor(p.pos.xy));
    return vec4f(paper*(0.92+0.08*tooth),1.);
}

struct Filing {
    @builtin(position) pos:vec4f,
    @location(0) uv:vec2f,
    @location(1) @interpolate(flat) ink:vec3f,
    @location(2) @interpolate(flat) power:vec2f,
}

@vertex fn remanenceFiling(@builtin(vertex_index) k:u32,@builtin(instance_index) j:u32)->Filing {
    let t=s.special.y;
    let magnets=ldPoles();
    let noise=random(j+173u);
    let tilt=random(j+154921u);
    let jitter=vec2f(random(j+32749u),random(j+170071u));
    let grid=vec2f(f32(j%144u),f32(j/144u));
    let q=((grid+jitter)/vec2f(72.,48.)-1.)*(ldAspect()+0.079);
    let f0=ldCharge(q-magnets.a)-ldCharge(q-magnets.b);
    let f1=ldCharge(q-magnets.c)-ldCharge(q-magnets.d);
    let field=f0+f1*magnets.tilt;
    let first=ldBearing(q-magnets.a,q-magnets.b);
    let second=ldBearing(q-magnets.d,q-magnets.c);
    let lobe=ldBearing(first,second);
    let veins=mix(ldBand(first),ldBand(lobe),magnets.tilt);
    let b=length(field);
    let key=satur(0.5+0.467*q.y);
    let live=sampleDetail(127.*key,0);
    let age=2.+91.*abs(q.x/ldAspect().x);
    let old=detailHistory(key,age);
    let balance=clamp(2.7*q.x,-1.,1.);
    let gain=1.+0.879*balance*(live.x*2.-1.);
    let side=1.+0.871*balance*(old.x*2.-1.);
    let power=satur((sampleHistory(key,0.)+0.93*live.z)*gain);
    let trail=satur((sampleHistory(key,age)+0.53*old.z)*side);
    let strength=magnets.power*b/(b+0.341);
    let jitterAngle=(noise-0.5)*PI;
    let a=(1.-strength)*jitterAngle+0.161*live.y+0.091*power*sin(13.*q.y+2.7*t);
    let heading=turn(field/max(0.027,b),a);
    let normal=vec2f(-heading.y,heading.x);
    let corner=vec2f(f32(k&1u),f32(k/2u))*2.-1.;
    let halfWidth=0.0059+0.00125*tilt+0.0013*live.y;
    let halfLength=0.017+0.016*tilt+0.021*strength+0.009*power;
    let offset=heading*corner.x*halfLength+normal*corner.y*halfWidth;
    let shift=heading*0.011*trail+normal*(0.0071*(power-trail)*magnets.power);
    let reflect=pin(heading.y-0.37,0.179)+pin(heading.y+0.37,0.179);
    let glow=0.39+0.31*tilt+0.27*reflect+0.137*power;
    let cold=vec3f(0.053,0.339,0.571);
    let hot=vec3f(1.39,0.181,0.047);
    let flow=0.5+0.5*dot(heading,vec2f(-0.71,0.71));
    let ink=mix(cold,hot,flow);
    let hue=mix(vec3f(0.23,1.33,1.67),vec3f(2.11,1.39,0.179),flow);
    let gleam=pin(noise-0.7,0.023)+0.19*power*tilt;
    let shimmer=sq(veins*0.5+0.5)*strength;
    let glint=(0.19+0.43*reflect)*gleam+(0.19+0.33*trail)*shimmer;
    let color=mix(0.53*ink,0.79*hue,trail*tilt)*(0.717+0.509*veins)+glint*hue;
    return Filing(ldPosition(q+shift+offset),corner,color*glow,vec2f(strength,power));
}

@fragment fn remanenceIron(p:Filing)->@location(0) vec4f {
    let r=abs(p.uv);
    let coverage=(1.-smoothstep(0.31,1.,r.y))*(1.-smoothstep(0.57,1.,r.x));
    let opacity=coverage*(0.29+0.71*p.power.x);
    let glint=pin(p.uv.x-0.59,0.149);
    let tip=LD_SAND*(p.power.y*glint*0.57);
    return vec4f((p.ink+tip)*opacity,opacity);
}

struct Lode {
    @builtin(position) pos:vec4f,
    @location(0) uv:vec2f,
    @location(1) @interpolate(flat) face:vec4f,
}

@vertex fn remanencePole(@builtin(vertex_index) k:u32,@builtin(instance_index) pole:u32)->Lode {
    let h=ldPoles();
    let positive=pole%2u==0u;
    let center=select(select(h.d,h.c,positive),select(h.b,h.a,positive),pole<2u);
    let rim=select(h.tilt*0.107,0.137,pole<2u)*h.power;
    let channel=(0.5+f32(pole))*0.25;
    let charge=sampleHistory(channel,0.);
    let radius=rim*(1.+0.111*charge);
    let xy=vec2f(f32(k&1u),f32(k/2u))*2.-1.;
    let local=xy*1.69;
    let ink=select(LD_BLUE,LD_RED,positive);
    return Lode(ldPosition(center+local*radius),local,vec4f(ink,select(0.,1.,positive)));
}

@fragment fn remanenceCap(p:Lode)->@location(0) vec4f {
    let r=length(p.uv);
    let z=sqrt(satur(1.-r*r));
    let n=vec3f(p.uv,z);
    let light=satur(dot(n,vec3f(-0.47,0.71,0.531)));
    let reflection=satur(dot(n,vec3f(-0.39,0.391,0.83)));
    let spoke=turn(p.uv,s.special.y*mix(-0.37,0.37,p.face.w));
    let xy=abs(spoke);
    let ray=min(xy.x,xy.y)+0.233*max(xy.x,xy.y);
    let short=abs(turn(spoke,PI*0.25));
    let feather=min(short.x,short.y)+0.173*max(short.x,short.y);
    let dial=min(ray,feather*1.93);
    let enamel=p.face.rgb*(0.21+0.63*light+0.491*z*z)+vec3f(0.013,0.007,0.003);
    let highlight=pow(reflection,93.)*2.19+0.39*pin(r-0.559,0.016);
    let marker=LD_SAND*(0.61+0.71*light+0.79*pin(xy.x-xy.y,0.073));
    let label=mix(enamel,marker,1.-smoothstep(0.099,0.117,dial));
    let angle=atan2(spoke.y,spoke.x+0.00001)/TAU;
    let key=u32(round(fract(angle)*12.))%12u;
    let note=s.notes[key/4u][key%4u];
    let delta=vec2f(r-0.673,(fract(angle*12.+0.5)-0.5)*0.371);
    let dotSize=0.039+0.047*note;
    let gem=1.-smoothstep(dotSize-0.013,dotSize+0.011,length(delta));
    let metal=LD_SAND*(0.59+0.43*cos(6.71*p.uv.x+1.173*p.uv.y));
    let lip=(0.91+0.081*cos(angle*TAU*31.))*pin(r-0.879,0.071);
    let cabochon=label+LD_SAND*(highlight+gem*(0.339+1.77*note));
    let coin=mix(cabochon,metal*lip*1.7,smoothstep(0.781,0.823,r));
    let rim=coin*(1.-0.87*pin(r-0.801,0.031));
    let shadow=length(p.uv-vec2f(0.193,-0.27));
    let alpha=1.-smoothstep(0.949,0.993,r);
    let shade=(1.-smoothstep(0.717,1.37,shadow))*0.61;
    return vec4f(rim*alpha,alpha+(1.-alpha)*shade);
}
