// Brine changes hue as it flows from pool to pool. Follow one raised
// levee from end to end, with the live spectrum breaking over its edge.
fn salinasSlope()->f32 {
    return -0.43+0.23*cos(0.17*s.orbit.x+2.31*edition(172.))+0.071*s.poise.x;
}
fn salinasBend(x:f32)->f32 {
    let a=1.91*x-0.19*s.orbit.x;
    return 0.289*sin(a)+0.093*sin(2.31*a+0.39*s.orbit.x);
}
fn salinasFold(x:f32,z:f32,note:f32)->Fold {
    let u=2.17*x+0.071*sin(7.*z+0.31*s.orbit.x);
    let y=salinasBend(u)+0.39*note+z*(0.87+0.19*sin(3.*u+0.21*s.orbit.x));
    return Fold(turn(vec2f(u,y),salinasSlope()),0.57-0.37*z,5.17*x-2.19*z);
}
fn salinasOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let x=(u-0.5)*3.91;
    let y=salinasBend(x)-0.27-0.17*k-0.31*note+scatter;
    return turn(vec2f(x,y),salinasSlope());
}

@fragment fn salinas(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,167u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=turn(q.p,-salinasSlope());
    let earth=vec3f(0.137,0.011,0.043);
    let oxide=vec3f(0.63,0.169,0.061);
    let peach=vec3f(1.19,0.473,0.27);
    let salt=vec3f(1.47,1.27,0.91);
    let foam=vec3f(0.47,1.41,1.37);
    let absolute=vec3f(0.013,0.073,0.19);
    let teal=vec3f(0.003,0.63,0.61);
    let red=vec3f(1.19,0.13,0.29);
    let berry=vec3f(0.39,0.011,0.21);
    let x=p.x-0.093*t;
    let arc=p.y-salinasBend(p.x);
    let basin=vec2f(x,arc);
    let warp=weaveCloud(basin*vec2f(1.37,2.53));
    let stone=weaveCloud(basin*vec2f(6.31,17.31)+warp);
    let grit=noise2(basin*119.);
    let ridge=arc*(1.13+0.049*sin(4.71*x+arc)+0.21*(warp-0.5));
    let level=ridge*3.03+0.31*(warp-0.5)+0.091*(stone-0.5);
    // Stagger the cuts so that only the long, flowing risers run
    // unbroken across the plain. Round the inside of each salt pan.
    let row=floor(level);
    let cut=seedAt(vec2f(51.3,row));
    let along=x*(0.73+0.61*cut)+0.67*arc+0.27*warp+0.37*cut;
    let cell=vec2f(along,level);
    let key=seedAt(floor(cell));
    let local=fract(cell)-0.5;
    let near=vec2f(0.5)-abs(local);
    let end=near.x/(0.73+0.61*cut);
    let sill=near.y*0.31;
    let d=roundJoin(end,sill,0.13+0.093*key);
    let aa=fieldPixel();
    let grain=weaveCloud(19.*basin+0.53*stone);
    let edge=d-0.013-0.009*stone;
    let slip=smoothstep(-aa,aa,edge);
    let sea=0.51+0.43*cos(1.37*row+2.61*key+0.31*t+s.chord.x);
    let index=0.5+0.47*sin(1.71*key+1.91*row);
    let note=sampleHistory(index,73.*satur(abs(arc)));
    let kick=front(0u,vec4f(0.27*abs(x+0.093*t)+0.47*abs(arc)),0.23,0.31,tanh(p.x));
    let glimmer=front(4u,vec4f(0.37*abs(arc)),0.21,0.47,tanh(p.x));
    let crust=pin(edge,0.013);
    let bloom=pin(edge-0.031,0.029)*sq(stone);
    let wash=0.23+0.47*grain+0.21*warp;
    let v=vec2f(13.*x-0.47*t+2.7*warp,37.*arc+3.71*stone);
    let ripple=weaveCloud(v);
    let caustic=pin(ripple-0.61,0.073);
    let water=wash*(0.41+0.47*key+0.37*note+0.31*kick);
    let tide=mix(absolute,teal,water)+foam*bloom;
    let blush=mix(berry,red,water)+peach*(bloom+0.27*sq(ripple));
    var pool=mix(tide,blush,smoothstep(0.19,0.73,sea));
    pool+=salt*(0.073*caustic+pin(edge-0.067,0.004)*0.083)*sq(grain);
    pool*=1.-0.57*pin(edge,0.021)*smoothstep(-0.27,0.31,local.y);
    let terrace=mix(earth,oxide,sq(grain))+peach*pin(near.y,0.03)*grit;
    let rock=mix(peach,salt,stone)*(0.31+0.87*grit+0.39*kick);
    var c=mix(terrace,pool,slip)+rock*crust;
    c+=salt*pin(edge-0.011,0.003)*(0.27+glimmer)*sq(grit);
    c+=foam*sq(sq(caustic))*sq(sq(grit))*(0.23+glimmer)*slip;
    c+=peach*pin(arc,0.011)*(0.29+0.67*note);
    return expose(q,c);
}
