// In projection the highest step and the lowest step are one landing.
// Keep the join exact as the staircase breathes and the glass ball climbs.
fn ascentNow()->f32{
    return 32.*fract(s.wheel.x/16.+0.125*edition(130.));
}
fn ascentPath(clock:f32)->vec2f{
    let start=vec2f(0.309,-0.221);
    let a=vec2f(0.103,0.057);
    let b=vec2f(-0.103,0.057);
    let u=clamp(vec4f(clock)-vec4f(0.,5.,10.,21.),vec4f(0.),vec4f(5.,5.,11.,11.));
    let n=vec4f(3.,3.,9.,9.);
    let steps=clamp(u-1.,vec4f(0.),n);
    let pads=clamp(u,vec4f(0.),vec4f(1.))+max(vec4f(0.),u-n-1.);
    let travel=steps+1.095*pads;
    let height=dot(steps,vec4f(0.0285));
    return start+(travel.x-travel.z)*a+(travel.y-travel.w)*b+vec2f(0.,height);
}
fn ascentBall(clock:f32)->vec2f{
    let hop=0.043*sq(sin(PI*clock))+0.027*s.rhythm.z;
    return ascentPath(clock)+vec2f(0.,0.081+hop);
}
fn ascentView(p:vec2f)->vec2f{
    let t=s.orbit.x;
    let a=0.177*t+1.317*edition(130.);
    let shear=0.211*sin(a);
    let tilt=0.093*cos(1.371*a)+0.051*s.poise.w;
    let q=vec2f(p.x+shear*p.y,p.y*(1.+0.129*sin(a*1.71)));
    return turn(q,tilt)*(1.+0.043*s.chord.w)+vec2f(0.,0.061+0.081*sin(t*0.311));
}

fn climbAscent(input:Joint,key:vec3u)->Joint{
    var j=input;
    let clock=ascentNow();
    let at=f32(key.y)*0.5;
    let near=abs(clock-at);
    let distance=min(near,32.-near);
    let v=sampleHistory(0.091+at*0.027,2.7*distance);
    j.glow=pin(distance,0.973)+0.37*v+0.17*pitchLight(at);
    if key.x==1u {
        j.p-=vec3f(0.309,-0.142,1.423);
        j=rotateJoint(j,vec3f(0.47*cos(0.59*s.orbit.x),0.,0.717*s.orbit.x));
        j.p+=vec3f(ascentBall(clock),1.79);
        j.glow=1.37+s.rhythm.z;
    }
    let z=j.p.z*0.59;
    j.p=vec3f(ascentView(j.p.xy)*(1.-0.249*z),z);
    return j;
}
fn ascentDye(x:CarvedCorner,rim:f32,r:vec3f)->vec3f{
    let fire=vec3f(1.731,0.573,0.071);
    let river=vec3f(0.031,0.711,1.471);
    let rose=vec3f(1.39,0.031,0.59);
    let smoke=vec3f(0.091,0.019,0.213);
    let white=vec3f(1.417,1.57,1.731);
    let d=x.aura;
    let shift=0.5+0.5*sin(0.37*s.orbit.x+4.1*x.local.x-1.31*x.local.y+0.137*x.air);
    let shade=mix(river,rose,shift);
    let strip=pin(r.y+0.57*r.x-0.431,0.31);
    let side=smoothstep(-0.71,0.91,x.normal.x);
    let h=0.123+0.419*strip+0.211*side+0.19*rim;
    if x.finish==0u {return smoke*h;}
    if x.finish==8u {return smoke*(0.33+0.43*side)+river*0.031*h;}
    if x.finish==1u {return fire*(0.071+h+0.79*d)+white*0.19*rim;}
    if x.finish==2u {
        let alternate=step(0.5,fract(x.air*0.5));
        let tile=mix(shade,white,0.063+0.213*alternate);
        let grain=sin(71.1*x.local.y+19.3*x.local.x+sin(71.3*x.local.x));
        let surface=0.101+0.31*h+0.079*alternate+0.039*grain;
        return tile*surface+d*(white+0.317*shade);
    }
    if x.finish==6u {return mix(white,shade,0.441)*(0.117+0.37*h+0.79*d);}
    if x.finish==7u {return mix(rose,fire,shift)*(0.071+1.179*d)+white*0.117*strip;}
    if x.finish==5u {return mix(river,rose,side)*(0.21*h+0.411*d)+fire*0.17*strip;}
    if x.air<0. {
        return mix(fire,white,0.13+0.67*satur(r.z))*d+rose*0.71*rim;
    }
    return shade*(0.131+0.137*side+0.771*d)+white*0.27*d;
}

fn ascentRibbon(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let a=PI*x+0.39*t-z*1.171;
    let w=1.241-0.191*z+0.197*sin(3.*a-0.619*t);
    let y=-0.591+0.179*sin(a)+0.103*cos(5.07*x+3.7*z-0.611*t);
    return vec2f(cos(a)*(w+note),y-0.211*z+note*0.737);
}
fn ascentFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(ascentRibbon(x,z,note),0.94-0.39*z,2.719*x+3.71*z);
}
fn ascentOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return ascentRibbon(2.*u-1.,k,0.437*note+scatter);
}

@fragment fn ascent(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,125u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let blue=vec3f(0.071,0.137,0.529);
    let violet=vec3f(0.391,0.019,0.531);
    let fire=vec3f(1.739,0.691,0.171);
    let disk=vec2f(0.,0.191);
    let u=turn(p-disk,0.11*sin(0.41*t));
    let d=abs(u.x)*0.61+abs(u.y);
    let v=weaveCloud(2.171*p+0.13*t);
    let z=log2(0.179+d);
    let jamb=pin(sin(13.7*z-0.619*t+0.717*v),0.179);
    let stitch=pin(sin(43.*u.x+31.*u.y+3.17*v),0.27);
    let hall=pin(sin(7.17*z-0.311*t),0.37);
    var c=vec3f(0.017,0.011,0.057)+mix(blue,violet,v)*sq(v)*(0.29+0.591*hall);
    c+=blue*jamb*(0.079+0.217*stitch);
    c+=fire*dust(8.13*p+vec2f(0.,0.177*t),t);
    // Echo the projected staircase far beneath the main path.
    let far=turn(p-disk,-0.171*t);
    c=inlay(far*3.671+disk,125u,c*2.31)*0.37;
    c=inlay(p,125u,c);
    let ball=ascentView(ascentBall(ascentNow()));
    let light=pin(length(p-ball),0.103);
    c+=fire*light*(0.319+0.731*s.rhythm.z);
    return expose(q,c/(1.+0.33*c));
}
