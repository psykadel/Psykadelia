// Jacquard in motion. Each crossing chooses a top thread with a twill
// weave, so the bass can travel across the warp while a voice pulls the
// other way. The three large folds use the same bias as the spectrum.
fn moiraiAngle()->f32 {
    return 0.63+0.27*sin(0.29*s.orbit.x+edition(156.)*2.3)+0.081*s.poise.x;
}
fn moiraiFall(x:f32)->f32 {
    let t=s.orbit.x;
    return 0.19*sin(3.17*x+0.47*t)+0.073*sin(6.31*x-0.37*t);
}
fn moiraiFold(x:f32,z:f32,note:f32)->Fold {
    let r=1.79*x;
    let h=moiraiFall(r)+z*0.97+note-0.53;
    return Fold(turn(vec2f(r,h),moiraiAngle()),0.61-0.31*z,5.31*x+0.93*z);
}
fn moiraiOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    let r=1.93*cos(a);
    let h=moiraiFall(r)+sin(a)*(0.37+0.21*k+0.21*note+scatter);
    return turn(vec2f(r,h),moiraiAngle());
}

fn moiraiSilk(p:vec2f,aa:f32,under:f32,shine:f32)->vec2f {
    let edge=abs(p.x);
    let body=1.-smoothstep(0.34-aa,0.34+aa,edge);
    let shade=0.5+0.5*cos(TAU*p.y);
    let light=0.17+0.83*sq(cos(3.71*p.x+0.41));
    let fiber=1.+0.37*cos(TAU*(p.x*4.+0.31*p.y))*(1.-smoothstep(0.041,0.19,aa));
    let gloss=pin(p.x+0.13-0.11*shine,0.079);
    let shadow=1.-under*shade;
    let value=light*fiber*body*mix(0.71,1.31,shade)*shadow;
    return vec2f(value,(0.31+shine)*body*gloss*shade*shadow);
}
@fragment fn moirai(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,151u);
    if q.gain<=0. {return vec4f(0.);}
    let p=turn(q.p,-moiraiAngle());
    let t=s.orbit.x;
    let y=p.y-moiraiFall(p.x);
    let x=p.x+0.11*cos(4.17*y+0.31*t)+0.21*s.stereo.x;
    let u=vec2f(x+0.039*t,y-0.049*t);
    let swell=0.41*cos(4.17*x-0.41*t)+0.39*sin(y*3.13+1.31*x+0.31*t);
    let fabric=u*vec2f(12.,15.)+vec2f(1.3,0.71)*swell;
    let ix=round(fabric);
    let d=fabric-ix;
    let knot=cos(TAU*(ix.x+ix.y)/3.);
    let lattice=cos(ix.x*0.41)*cos(ix.y*0.31)+0.47*cos(ix.x*0.89-ix.y*0.57);
    let jacquard=smoothstep(-0.13,0.13,lattice);
    let under=select(jacquard,1.-jacquard,knot>0.);
    let band=height(127.*fract(ix.x/31.),0);
    let pulse=front(0u,vec4f(0.39*abs(y)),0.21,0.47,0.);
    let voice=front(2u,vec4f(0.43*abs(x)),0.21,0.47,0.);
    let aa=fieldPixel()*15.;
    let warp=moiraiSilk(d,aa,under,pulse+band);
    let weft=moiraiSilk(d.yx,aa,1.-under,voice);
    let green=vec3f(0.013,0.71,0.43);
    let blue=vec3f(0.039,0.11,0.73);
    let red=vec3f(1.13,0.021,0.11);
    let gold=vec3f(1.47,0.79,0.071);
    let amber=mix(red,gold,0.5+0.49*sin(ix.x*0.39));
    let peacock=mix(green,blue,0.5+0.49*sin(ix.y*0.43));
    let width=0.37+0.29*swell;
    let spectral=0.27+1.31*band+0.79*pulse;
    var c=vec3f(0.017,0.003,0.039)+amber*warp.x*spectral;
    c+=peacock*weft.x*(0.57+1.13*voice+0.71*s.lead.z);
    c+=vec3f(0.69,0.61,0.31)*(warp.y+weft.y);
    c*=width+sq(width);
    c+=0.21*gold*pin(swell-0.51,0.13)*(0.37+band);
    return expose(q,c);
}
