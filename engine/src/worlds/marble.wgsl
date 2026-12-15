// Chaotic standing wave. Curl a plane around opposing spectral eddies, then
// light the folded stratification from below like transparent marbled glass.
fn seaGlass(xy:vec2f,time:f32,band:f32)->vec3f{
    let t=time*0.374;
    let q=xy+vec2f(0.18*sin(t*0.54),-0.042);
    let wave=0.183*sin(2.8*q.x+0.81*t)+0.071*sin(4.1*q.x-1.09*t);

    let s0=vec2f(0.64+0.24*sin(0.33*t),wave*0.38+0.16);
    let s1=vec2f(-0.76+0.29*cos(0.49*t),-0.17+0.36*sin(0.31*t));
    let tide=vec2f(q.x,q.y-wave*0.54);
    let r=length(tide-s0);
    let r2=length(tide-s1);
    let theta=2.2*log(0.13+r)*(0.64+0.29*sin(t*0.31)+0.21*s.feeling.z);
    let spin=-2.4*log(0.17+r2)*(0.73-0.2*sin(t*0.37));
    let a=tide-s0;
    let b=tide-s1;
    let arc1=turn(a,theta)-a;
    let arc2=turn(b,spin)-b;
    let sea=tide+arc1*(1.-smoothstep(0.28,1.13,r))+arc2*(1.-smoothstep(0.33,1.23,r2));
    var v=sea*vec2f(1.3,2.19)+vec2f(2.3*sin(0.19*t),0.64*sin(0.28*t));
    var amount=0.41;
    var layer=0.;

    var energy=0.;
    var oil=0.;
    for(var i=0;i<6;i++){
        let j=f32(i);
        let bend=vec2f(sin(2.4*v.y+0.52*t+1.42*j),cos(v.x*2.45-0.36*t));
        v+=bend*0.273;
        let ridge=sin(1.31*v.x-0.67*v.y+0.94*bend.y+t*0.41);
        let f=cos(2.17*v.y+1.23*v.x+1.42*bend.x);
        layer+=amount*ridge;
        energy+=amount*abs(f);
        oil+=amount*bend.x;
        v=turn(v,1.81)*1.69+0.47;
        amount*=0.608;
    }
    let h=sea.y+0.41*layer+0.18*(energy-0.59);
    let v0=sin(17.4*h+3.67*layer-0.43*t);
    let w=1.7*layer+0.58*oil+0.42*v0+0.42*sin(1.43*t+2.91*h);
    let gloss=0.5+0.5*cos(14.1*w+3.42*h+0.67*oil);
    let thread=0.5+0.5*cos(76.*h+3.41*w+1.38*oil);
    let clear=pin(h,0.47);
    let frequency=sin(3.*q.x+3.57*layer+1.1*oil+t*0.47+s.style.y);
    let f=0.5+0.5*sin(0.34*t);
    let cold=mix(vec3f(0.031,1.16,1.28),vec3f(0.073,0.24,1.76),f);
    let plasma=mix(vec3f(1.33,0.031,0.053),vec3f(1.35,0.011,0.82),f);
    let violet=vec3f(0.245,0.007,0.681);
    let flame=vec3f(1.91,0.666,0.086);
    let dye=mix(mix(cold,violet,smoothstep(-0.89,-0.11,frequency)),plasma,smoothstep(-0.16,0.76,frequency));
    let contrast=pow(0.5+0.5*v0,3.);
    let bark=sq(gloss)*thread;
    let vein=pow(thread,7.)*contrast;
    let shape=0.52+0.48*cos(h*6.1+0.46*layer+0.29*t);
    let silk=0.09*gloss+0.51*shape*shape+0.39*contrast+0.35*vein;
    let light=mix(dye,flame,0.54*energy+0.21*band);
    let river=pin(h,0.011)+0.49*pin(h-0.09,0.006)+0.37*pin(h+0.08,0.005);
    let flash=pin(abs(v0)-0.77,0.119)*0.34*gloss*shape;
    let filigree=light*(0.29*bark+0.55*river+flash)+vec3f(1.37,0.97,0.69)*pin(h,0.032)*0.63;
    let hot=0.45+0.83*sq(0.5+0.5*cos(4.89*layer+3.7*oil+0.31*t));
    return (dye*silk*hot+filigree)*(clear*0.81+0.19);
}
