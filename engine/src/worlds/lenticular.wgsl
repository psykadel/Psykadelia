// A moving lenticular print. When the ribs of the two screens approach
// alignment they exchange warm and cool images. No narrow temporal beats:
// the apparent waves come from a difference of spatial frequencies.
fn lenticularTilt()->f32 {
    return -0.39+0.31*sin(0.17*s.orbit.x+2.37*edition(143.))+0.17*s.pose.x;
}
fn lenticularWave(x:f32)->f32 {
    let t=s.orbit.x;
    let tune=0.49*s.chord.x+0.31*s.poise.y;
    return (0.31+0.079*s.tone.x)*sin(2.89*x-0.49*t+tune)+0.099*cos(4.97*x+0.27*t);
}
fn lenticularFold(x:f32,z:f32,note:f32)->Fold {
    let u=1.67*x;
    let a=4.7*z+2.9*x-0.41*s.orbit.x;
    let y=lenticularWave(u)+0.37*z*sin(a)+0.77*note;
    return Fold(turn(vec2f(u,y),lenticularTilt()),0.73-0.31*z,3.9*x+4.71*z);
}
fn lenticularOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    let x=1.83*cos(a);
    let y=lenticularWave(x)+(0.31+0.19*k+0.27*note)*sin(a)+scatter;
    return turn(vec2f(x,y),lenticularTilt());
}
@fragment fn lenticular(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,138u);
    if q.gain<=0. {return vec4f(0.);}
    let p=turn(q.p,-lenticularTilt());
    let t=s.orbit.x;
    let band=height(127.*satur(0.59*abs(p.x)),0);
    let y=p.y-lenticularWave(p.x);
    let lane=y+0.197*sin(2.7*p.x+1.91*y-0.38*t)*sin(3.1*y);
    let u=lane*1.41;
    let cell=floor(u+0.5);
    let h=fract(u+0.5)-0.5;
    let side=cos(PI*cell);
    let w=fieldPixel();
    let turnPage=sin(0.51*t+1.97*p.x-1.71*cell);
    let bow=0.39*turnPage+0.17*s.melody.y;
    let arc=sqrt(max(0.0001,1.-4.*h*h));
    let x=p.x+bow*arc;
    let phase=x*57.+1.71*t+4.1*sin(2.3*x-0.41*t)+side*(6.*h+1.7*arc);
    let shift=0.79*sin(3.7*x+6.7*h+0.41*t)+0.37*cos(4.91*x-0.27*t)+0.31*s.pose.y;
    let ripple=front(0u,vec4f(0.47*abs(p.x)+0.31*abs(h)),0.23,0.51,0.41*p.x);
    let angle=shift*6.71+1.37*s.chord.y+1.7*band;
    let pane=cos(phase);
    let through=cos(phase+angle);
    let aperture=0.51+0.49*cos(angle);
    // Fade the gratings into their shared average at a grazing edge.
    let blur=clamp(w*(59.+191.*abs(h)/arc),0.07,1.37);
    let sharp=1.-smoothstep(0.41,1.37,blur);
    let frontInk=mix(0.5,smoothstep(-blur,blur,pane),sharp);
    let backInk=mix(0.5,smoothstep(-blur,blur,through),sharp);
    let magenta=vec3f(1.47,0.012,0.31);
    let ice=vec3f(0.013,0.93,1.37);
    let ivory=vec3f(1.49,1.31,0.91);
    let shadow=vec3f(0.031,0.011,0.091);
    let pigment=mix(ice,magenta,0.5+0.49*side);
    let dye=mix(pigment,ivory,aperture);
    let pattern=mix(shadow,pigment*0.53,backInk);
    var c=mix(pattern,dye*(0.39+0.67*backInk),frontInk);
    let spec=pin(h-0.19*turnPage,0.039);
    let gloss=0.09+0.41*arc*arc+0.31*spec+0.16*ripple;
    c*=gloss*(0.43+0.71*aperture);
    let iridescence=pin(sin(0.5*angle),0.29)*arc;
    c+=pigment*(0.27+ripple+band)*iridescence*frontInk;
    c+=ivory*pin(abs(h)-0.43,0.008)*(0.31+backInk)*arc;
    c=mix(shadow*0.23,c,smoothstep(0.,0.24,arc));
    c+=ice*pin(y,0.037)*(0.27+band);
    return expose(q,c);
}
