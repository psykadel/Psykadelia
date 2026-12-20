// A weather system larger than Earth. The jet takes the spectrum around
// a soft hexagon. In its lee, individual storms turn against the current.
struct Cyclone {
    center:vec2f,
    stretch:vec2f,
    roll:f32,
    jet:f32,
}
fn polarStorm()->Cyclone{
    let t=s.orbit.x;
    let a=0.191*t+edition(110.)*2.111;
    let c=vec2f(0.471*sin(a)+0.071*s.pose.x,0.119*sin(1.661*a)+0.071*s.poise.y);
    let size=0.941+0.193*sin(1.291*a)+0.093*s.poise.z;
    let stretch=vec2f(size*1.119,size*(0.773+0.113*cos(a)));
    return Cyclone(c,stretch,0.217*cos(a-0.711),0.117*t+0.479*edition(110.));
}
fn tempestHex(v:vec2f)->f32{
    let d=abs(v);
    let b=0.5*d.x+0.8660254*d.y;
    // Soften the six joins without changing the apothem.
    return 0.5*(d.x+b+sqrt(0.001391+sq(b-d.x)));
}
fn tempestArc(x:f32,z:f32,note:f32)->vec2f{
    let wind=polarStorm();
    let a=PI*x-1.571+0.139*s.orbit.x+z*0.937;
    let v=vec2f(cos(a),sin(a));
    let squall=sin(7.*a-1.917*s.orbit.x);
    let edge=0.769+0.031*squall+0.091*z;
    let r=edge/tempestHex(v)+0.231*z+0.891*note;
    let pt=turn(v*r,wind.jet);
    return wind.center+turn(wind.stretch*pt,wind.roll);
}
fn tempestFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(tempestArc(x,z,note),0.91-0.197*z,3.29*x+1.93*z);
}
fn tempestOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return tempestArc(2.*u-1.,k*0.361,0.257*note+scatter);
}

// Compact vortices. The influence vanishes with zero slope before the
// next cell, so filaments can be carried through the eddies indefinitely.
fn tempestCell(p:vec2f,center:vec2f,size:f32)->vec2f{
    let d=p-center;
    let mixin=max(0.,1.-dot(d,d)/sq(size));
    return center+turn(d,3.81*sq(mixin));
}
fn tempestFlow(p:vec2f,time:f32)->vec2f{
    let a=0.31*time;
    var q=turn(p,-a);
    q=tempestCell(q,vec2f(0.591,0.121),0.371);
    q=tempestCell(q,vec2f(-0.071,0.639),0.241);
    q=tempestCell(q,vec2f(-0.749,-0.221),0.49);
    q=tempestCell(q,vec2f(0.243,-0.577),0.233);
    let r=length(q);
    let swirl=3.179*log(r+0.157)-0.221*time;
    return turn(q,swirl);
}
fn tempestAir(p:vec2f,seed:f32)->f32{
    let base=weaveCloud(p*2.471+seed);
    let streak=noise2(p*12.931+base);
    let anvil=weaveCloud(p*8.917+0.931*base+vec2f(streak,0.737));
    return 0.53*base+0.33*anvil+0.14*streak;
}

@fragment fn tempest(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,105u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let wind=polarStorm();
    let seed=edition(110.)*2.791;
    let p=turn(q.p-wind.center,-wind.roll)/wind.stretch;
    let v=turn(p,-wind.jet);
    let h=tempestHex(v);
    let rawR=length(p);
    let r=mix(rawR,h,smoothstep(0.183,0.613,rawR));
    let stream=tempestFlow(v,t);
    let rolls=turn(p,-0.31*t);
    let buds=weaveCloud(rolls*17.411+0.213*stream);
    let cloudTop=1.-smoothstep(0.691,1.271,r);
    let air=tempestAir(stream,seed)+(buds-0.357)*(0.071+0.131*cloudTop);
    let w=r+0.093*(air-0.491);
    let band=cos(39.71*w+1.71*air+0.653*t);
    let lid=0.169+0.021*sin(0.491*t+seed)+0.031*s.rhythm.x;
    let red=1.-smoothstep(0.21,0.491,w);
    let opening=smoothstep(lid-0.011,lid+0.051,w);
    let wall=pin(w-lid-0.113,0.091);
    let lane=pin(w-0.773,0.073);
    let lift=front(2u,vec4f(0.11+0.41*abs(w-0.631)),0.179,0.591,0.);
    let push=radialWake(1.313*r);
    let ridge=pin(w-lid-0.067-0.033*air,0.019);
    let spin=turn(p,0.37*t+seed);
    let sun=0.59+0.41*dot(vec2f(-0.8,0.6),p)/max(rawR,0.013);
    let high=tempestAir(stream+vec2f(-0.011,0.017),seed);
    let relief=clamp(0.331+4.79*(air-high),0.021,1.);
    let rays=sin(43.71*air+9.31*stream.x+0.457*t);
    let gust=pin(rays+0.211,0.371);
    let billows=pin(air-0.661,0.069)*pin(buds-0.517,0.211);
    let flecks=noise2(87.*rolls+air*3.711);
    let crest=0.091+0.111*band+1.21*sq(air);
    let billow=crest*(0.419+0.511*sun+0.143*flecks);
    let cloud=0.251+0.91*relief+0.153*sin(71.31*w+0.731*t);
    let teal=vec3f(0.041,0.223,0.573);
    let foam=vec3f(0.347,1.27,1.131);
    let garnet=vec3f(0.473,0.009,0.043);
    let glow=vec3f(1.713,0.131,0.057);
    let gold=vec3f(1.911,1.073,0.271);
    let warm=mix(garnet,glow,satur(1.53*air));
    let ramp=mix(teal,foam,smoothstep(0.391,0.721,air));
    let edge=mix(ramp,warm,red);
    var c=edge*cloud*billow*(1.11+0.73*wall+0.91*lane);
    let cap=mix(foam,gold,0.47*red);
    c+=cap*billows*(0.211+0.789*cloudTop)*(0.211+0.391*lift+0.291*sun)*cloud;
    c+=mix(gold,foam,1.-red)*gust*sq(billow)*(0.419+0.731*push);
    c+=edge*0.173+foam*sq(lane)*(0.119+0.311*s.lead.z+0.119*push);
    c+=mix(gold,foam,opening)*lift*sq(air)*0.713;
    c+=glow*wall*sun*(0.331+0.531*push)+gold*ridge*air*(0.73+push);
    let bottom=weaveCloud(spin*11.731+0.941*air);
    let inner=pin(w-0.69*lid,0.037);
    let funnel=pin(w-lid+0.181*sq(air),0.041);
    let sea=vec3f(0.009,0.011,0.047)+garnet*sq(bottom)+glow*inner*sq(funnel)*(0.87+0.93*push);
    c=mix(sea,c,opening);
    c+=glow*pin(w-lid,0.041)*(0.117+0.717*sun)*sq(air);
    c+=foam*dust(rolls*19.,t)*0.137;
    return expose(q,c/(1.+0.311*c));
}
