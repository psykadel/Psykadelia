// Open reel tape. The supply and take-up packs have constant combined
// area. Their angular velocities are in inverse proportion to their
// radii, so the strip has the same speed at both ends.
fn azimuthBank()->f32 {
    return 0.079*cos(0.37*s.orbit.x+1.37*edition(177.))+0.091*s.pose.x;
}
fn azimuthPhase()->f32 {
    return TAU*s.wheel.x/64.+1.13*edition(177.);
}
fn azimuthFold(x:f32,z:f32,note:f32)->Fold {
    let w=1.37*x;
    let part=0.23*smoothstep(0.73,1.37,abs(w));
    let y=-0.611+part+0.39*note-z*(0.69+0.21*cos(5.3*w+0.51*s.orbit.x));
    return Fold(turn(vec2f(w,y),azimuthBank()),0.53-0.21*z,w*4.17+3.71*z);
}
fn azimuthOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let phi=TAU*u;
    let r=0.63+0.17*k+0.17*note+scatter;
    let p=vec2f(sin(2.*phi),sin(phi))*r+vec2f(0.,0.21);
    return turn(p,azimuthBank());
}

fn azimuthReel(v:vec2f,radius:f32,spin:f32,mass:f32,flash:f32,aa:f32,base:vec3f)->vec3f {
    let ink=vec3f(0.011,0.007,0.031);
    let steel=vec3f(0.11,0.31,0.61);
    let rust=vec3f(0.57,0.071,0.021);
    let brass=vec3f(1.31,0.57,0.073);
    let chrome=vec3f(0.91,1.27,1.47);
    let r=length(v);
    if r>0.637 {return base;}
    let a=atan2(v.y,v.x);
    let angle=a-spin;
    let w=PI/3.;
    let u=fract(0.5+angle/(2.*w))-0.5;
    let vane=vec2f(cos(2.*w*u),sin(2.*w*u))*r;
    let hole=max(r-0.503,0.217-r);
    let window=-roundJoin(-hole,0.57*vane.x-abs(vane.y),0.079);
    let bolt=length(vane-vec2f(0.123,0.));
    let stud=pin(bolt-0.021,0.004);
    let score=pin(r-0.163,0.007)+pin(r-0.543,0.004)+pin(r-0.581,0.007);
    let grain=0.47+0.47*cos(613.*r+0.39*cos(3.*angle));
    let strip=1.31*sin(3.*a+0.37*sin(0.31*s.orbit.x));
    let gloss=pin(strip,0.29)+0.31*pin(strip+0.69,0.17);
    let nickel=mix(steel,chrome,satur(0.11+gloss));
    let halo=0.5+0.5*cos(2.*a-0.37*s.orbit.x);
    let turned=nickel*(0.19+0.17*grain+0.17*mass)+brass*(0.11+0.27*halo);
    let pitch=height(123.*satur(abs(2.*u)),0);
    let pack=ink+rust*(0.27+0.31*grain)+brass*0.23*gloss;
    var under=mix(pack,base,smoothstep(radius-aa,radius+aa,r));
    under+=brass*pin(r-radius,0.006)*(0.37+flash);
    let shadow=1.-0.73*pin(window,0.039);
    var c=mix(under*shadow,turned,smoothstep(-aa,aa,window));
    c+=chrome*pin(window,0.004)*(0.17+gloss+0.61*pitch);
    c+=brass*score*(0.37+mass)+ink*0.11;
    c=mix(ink+steel*0.27*gloss,c,smoothstep(0.137-aa,0.137+aa,r));
    c+=chrome*stud*(0.27+gloss)+brass*pin(r-0.101,0.007);
    let hub=length(vane-vec2f(0.021,0.));
    c=mix(nickel,c,smoothstep(0.037-aa,0.037+aa,hub));
    let marks=pin(sin(43.*angle),0.27)*pin(r-0.559,0.009);
    c+=chrome*(0.13+pitch+flash)*marks;
    return mix(c,base,smoothstep(0.593-aa,0.593+aa,r))+chrome*pin(r-0.593,0.007)*0.31;
}

@fragment fn azimuth(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,172u);
    if q.gain<=0. {return vec4f(0.);}
    let aa=fieldPixel();
    let p=turn(q.p,-azimuthBank());
    let side=sign(p.x);
    let v=vec2f(abs(p.x),p.y);
    let t=s.orbit.x;
    let ink=vec3f(0.013,0.007,0.037);
    let steel=vec3f(0.021,0.19,0.37);
    let copper=vec3f(1.13,0.31,0.031);
    let lamp=vec3f(0.23,1.39,1.13);
    let gold=vec3f(1.47,0.83,0.19);
    let flash=front(4u,vec4f(0.59*abs(v.x-0.67)),0.23,0.27,side*0.73);
    let kick=front(0u,vec4f(0.37*v.x),0.27,0.41,side*0.73);
    let grain=weaveCloud(p*vec2f(5.31,127.));
    let groove=pin(fract(v.y*17.)-0.5,0.19);
    let shade=pin(v.x-0.61,0.71);
    var c=ink+steel*sq(grain)*(0.27+0.31*groove)+copper*0.093*shade;
    let a=azimuthPhase();
    let turnRate=0.27*sin(a);
    let radius=0.391*(1.-side*turnRate)/sqrt(1.+sq(turnRate));
    let spin=10.*(side*a-0.27*cos(a));
    let wheel=vec2f(0.659,0.223);
    let guide=vec2f(0.839,-0.53);
    let arm=guide-wheel;
    let tangent=normalize(arm);
    let sine=(radius-0.081)/length(arm);
    let normal=vec2f(-tangent.y,tangent.x)*sqrt(1.-sq(sine))+tangent*sine;
    let strip=taperedStroke(v,wheel+normal*radius,guide+normal*0.081,0.006,0.006);
    let lower=max(abs(v.y+0.611)-0.006,v.x-guide.x);
    let tape=min(lower,strip);
    c=mix(copper,c,smoothstep(-aa,aa,tape))+gold*pin(tape,0.003)*(0.29+flash);
    let reel=v-wheel;
    c=azimuthReel(reel,radius,spin,kick,flash,aa,c);
    let roller=length(v-guide);
    let rim=pin(roller-0.081,0.007);
    c=mix(ink+steel*grain,c,smoothstep(0.081-aa,0.081+aa,roller));
    c+=gold*rim+lamp*pin(roller,0.023)*(0.31+flash);
    // Two banks of peak lamps, driven from opposite channels.
    let led=v-vec2f(0.39,-0.431);
    let row=led.x*21.;
    let freq=satur(v.x*1.39);
    let detail=sampleDetail(127.*freq,0);
    let signal=height(127.*freq,0)*(1.+side*(2.*detail.x-1.));
    let bar=step(abs(row),6.5)*pin(fract(row+0.5)-0.5,0.23)*pin(led.y,0.029);
    c+=mix(lamp,copper,freq)*bar*(0.19+1.13*signal+flash);
    let head=max(abs(v.x-0.13)-0.081,abs(v.y+0.551)-0.041);
    c+=gold*pin(head,0.003)*(0.23+kick)+lamp*pin(head,0.021)*0.23;
    return expose(q,c);
}
