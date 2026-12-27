// Tension prises the two colours apart, then reverses which one joins
// across the saddle. Neighbouring islands share a single cut edge.
fn counterphaseAngle()->f32 {
    return 0.57*sin(0.19*s.orbit.x+2.1*edition(163.))+0.11*s.poise.x;
}
fn counterphaseBow(v:f32)->f32 {
    let t=s.orbit.x;
    return 0.43*sin(2.81*v-0.23*t)+0.11*sin(5.7*v+0.43*t);
}
fn counterphaseFold(x:f32,z:f32,note:f32)->Fold {
    let y=1.33*x+0.19*z*sin(TAU*x);
    let swing=cos(3.73*y-1.77*z+0.29*s.orbit.x);
    let u=counterphaseBow(y)+z*(0.59*swing-0.31)+note*0.87;
    return Fold(turn(vec2f(u,y),counterphaseAngle()),0.59+0.23*swing,5.31*x-3.51*z);
}
fn counterphaseOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let v=1.31*(2.*u-1.);
    let x=counterphaseBow(v)+0.39+0.43*k-0.39*note+scatter;
    return turn(vec2f(x,v),counterphaseAngle());
}

@fragment fn counterphase(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,158u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=turn(q.p,-counterphaseAngle());
    let tongue=p.x-counterphaseBow(p.y);
    let shadow=pin(tongue,0.31);
    let drum=front(0u,vec4f(0.59*abs(tongue)),0.27,0.47,tanh(p.x));
    let snare=front(2u,vec4f(0.57*abs(p.y)),0.23,0.37,tanh(p.x));
    let opening=0.64+0.11*sin(0.39*t)+0.11*s.poise.z;
    let axis=vec2f(opening,0.39*sin(0.29*t));
    let south=p+axis;
    let north=p-axis;
    let a=exp(-1.47*dot(south,south));
    let b=exp(-1.47*dot(north,north));
    let field=0.97*(a-b)+0.37*s.melody.x;
    let pitch=height(63.5*(1.-cos(2.93*p.y-0.27*t)),0);
    // A wide convex lens compresses the pattern between two wells.
    let v=p-0.81*(a*south+b*north);
    let twist=vec2f(-v.y,v.x)*(0.57*field+0.091*snare);
    let uv=3.13*(v+twist)+vec2f(0.21*t,0.67*sin(0.37*t));
    let teeth=sin(PI*uv);
    let tiles=cos(PI*uv);
    let hinge=sin(2.41*p.x+1.99*p.y+0.37*t);
    let crest=sin(0.49*t+2.13*field+1.1*s.chord.x);
    let cut=tiles.x*tiles.y+0.51*teeth.x*teeth.y*hinge;
    let jet=0.23*(1.-tiles.x*tiles.x)*sin(TAU*uv.y+0.49*t);
    let d=cut+jet+0.34*crest+0.073*drum;
    let foot=max(fwidth(d),0.002);
    let island=smoothstep(-0.53*foot,0.53*foot,d);
    let jetty=abs(d);
    let seam=pin(d,0.031+foot*0.47)*0.031/(0.031+foot*0.47);
    let rail=pin(jetty-0.17,0.021+0.57*foot);
    let echo=cos(79.*d+2.7*crest+1.7*t);
    let lpi=1.-smoothstep(0.013,0.061,foot);
    let dotprint=cos(PI*uv.x*9.)*cos(PI*uv.y*9.);
    let shade=1.-smoothstep(0.21,0.79,jetty);
    let hatch=0.47+0.27*lpi*echo+0.19*lpi*dotprint;
    let night=vec3f(0.023,0.009,0.051);
    let black=vec3f(0.003,0.006,0.024);
    let cream=vec3f(1.21,1.09,0.73);
    let lilac=vec3f(0.47,0.41,1.13);
    let mint=vec3f(0.057,1.37,1.19);
    let coral=vec3f(1.57,0.091,0.071);
    let porcelain=mix(lilac,cream,smoothstep(-0.57,0.51,field+0.39*hinge));
    let colour=mix(mint,coral,smoothstep(-0.31,0.31,p.x-0.21*sin(t*0.39)));
    let paper=porcelain*(0.491+0.29*sq(1.-shade)+0.21*hatch);
    let ink=mix(black,night,hatch)+lilac*0.13*sq(shade)*hatch;
    var c=mix(ink,paper,island);
    c*=1.-rail*0.61;
    c+=colour*(0.27*rail+seam*(0.57+snare+1.17*pitch));
    c+=colour*sq(pin(jetty-0.81,0.11))*(0.17+0.61*drum);
    c*=1.-0.77*shadow;
    c+=night*shadow+mint*0.091*pin(tongue+0.113,0.013);
    return expose(q,0.69*c);
}
