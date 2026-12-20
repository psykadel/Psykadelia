// Contrails in a liquid detector. A note spreads along a curling path.
// Bright knots in the track are real peaks in that frequency's history.
fn cascadeTilt()->f32 {
    return 0.307*sin(0.237*s.orbit.x+edition(91.))+0.091*s.pose.x;
}
fn cascadeBeam(x:f32)->vec2f {
    let t=s.orbit.x;
    let drift=0.217*sin(2.73*x+0.481*t+edition(91.));
    let curl=0.18*cos(x*4.17-0.329*t+1.37*s.poise.y);
    return turn(vec2f(1.539*x,drift+curl),cascadeTilt());
}
fn cascadeTrace(u:f32,track:u32)->Stroke {
    let t=s.orbit.x;
    let group=track/12u;
    let id=f32(track);
    let k=fract(0.618034*id+0.237*edition(91.));
    let seed=fract(0.391*id+0.287*edition(91.));
    let side=select(1.,-1.,track%2u==1u);
    let source=(f32(group)-1.5)*0.463+0.107*sin(t*0.579+2.227*f32(group));
    let root=cascadeBeam(source);
    let bulk=select(0.,1.,track%4u==0u);
    let bend=side*mix(8.93+15.41*seed,1.57,bulk);
    let loss=mix(1.891+0.513*k,0.371,bulk);
    let spread=0.273+0.081*s.chord.y+0.083*cos(t*0.371+0.711*id);
    let width=mix(0.091+(0.141+spread)*sq(k),1.033,bulk);
    let heading=cascadeTilt()+TAU*seed+t*(0.119+0.093*k)+s.poise.x*0.391;
    let arc=u*bend;
    let roll=turn(vec2f(1.,0.),arc)*exp(-loss*u);
    let tangent=bend*vec2f(-roll.y,roll.x)-loss*roll;
    let p=root+turn(roll-vec2f(1.,0.),heading)*width;
    let lag=u*(141.+39.*k);
    let band=0.064+0.883*fract(id*0.339+0.171);
    let energy=sampleHistory(band,lag);
    let hit=max(energy-sampleHistory(band,lag+4.73),0.);
    let pitch=pitchLight(id);
    let beat=front(4u,vec4f(u*0.83),0.191,0.531,source);
    let fringe=pin(sin(u*137.+seed),0.317);
    let bead=0.741*beat+1.73*hit+0.379*fringe;
    // Space for the loudest tracks. Quieter groups leave a finer thread.
    let intensity=0.5+0.5*cos(t*0.71+1.71*f32(group)+1.13*side);
    let heat=(0.197+1.37*energy+0.51*pitch)*(0.617+0.57*intensity);
    let spark=pin(u-0.967,0.021)*pitch;
    let opacity=heat*(0.271+0.521*sq(1.-u)+0.717*bead);
    let cyan=vec3f(0.047,0.891,1.319);
    let rose=vec3f(1.39,0.049,0.347);
    let blue=vec3f(0.073,0.351,1.49);
    let gold=vec3f(1.39,0.787,0.101);
    let hue=mix(mix(cyan,blue,k),mix(rose,gold,k),smoothstep(-0.3,0.3,side+0.81*sin(0.557*t)));
    let light=hue*opacity+vec3f(0.87,0.91,1.)*(0.31*hit+0.47*spark);
    return Stroke(p,turn(tangent,heading),light,
        1.071+1.31*energy+bead+2.69*spark);
}

// A slit of light follows the same flight path as the four collisions.
fn cascadePath(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let p=cascadeBeam(x);
    let a=4.31*x+0.61*t+3.73*z;
    let spread=0.139+0.19*abs(x);
    let warp=vec2f(cos(a),sin(a))*(spread*z+0.73*note);
    return p+turn(warp,cascadeTilt());
}
fn cascadeFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(cascadePath(x,z,note),0.811+0.13*x-0.111*z,5.37*x+1.7*z);
}
fn cascadeOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return cascadePath(2.*u-1.,0.031+0.71*k,0.431*note+scatter);
}

@fragment fn cascade(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,86u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let r=length(p);
    let angle=atan2(p.y,p.x);
    let dye=recordedLight(p,86u);
    let grain=weaveCloud(1.43*p+vec2f(0.141*t,edition(91.)));
    let field=p+0.113*turn(p,2.137+1.71*grain)+vec2f(0.137*sin(0.379*t),0.);
    let u=turn(field,-cascadeTilt());
    let depth=smoothstep(0.71,1.71,r);
    let ring=sin(17.*length(u*vec2f(0.771,1.01))+0.713*sin(7.*angle+0.53*t)+2.31*grain);
    let bubbles=pin(sin(43.*angle+0.277*t),0.157)*pin(ring,0.139);
    let blue=vec3f(0.027,0.207,0.879);
    let red=vec3f(0.681,0.027,0.237);
    let glow=mix(blue,red,0.5+0.5*sin(2.*angle+1.19*r-0.213*t));
    let mist=glow*(0.053+0.227*sq(grain))*pin(r-0.721,0.621);
    let waves=radialWake(r);
    var c=mist+glow*(0.113*depth*sq(ring)+0.53*bubbles)*(0.61+waves);
    c+=glow*dust(field*31.,t)*0.71;
    // Off-axis glints of the liquid cell. Rings are strongest on the
    // side opposite the light and separate each miniature vortex.
    let cell=length(u*vec2f(0.71,1.));
    let boundary=pin(cell-0.976,0.019)+0.53*pin(cell-1.017,0.007);
    let glass=pow(abs(sin(2.*angle+0.341*t)),6.);
    c+=glow*(0.197+0.511*glass)*boundary;
    let hue=mix(vec3f(0.071,0.719,1.),vec3f(1.37,0.291,0.031),0.5+0.5*cos(angle*3.+t*0.479));
    c+=hue*(0.51+0.191*s.tone.z)*glass*pin(cell-1.117,0.113);
    c+=dye*(1.17+0.437*grain);
    return expose(q,c/(1.+0.23*c));
}
