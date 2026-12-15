// Plume • a moving family of affine contractions. Every particle keeps
// its address in the fractal. A new note opens existing fronds, so the
// painting can change completely without ever redrawing a random sample.
struct Plume { count:f32, angle:f32, spin:f32, cant:f32, spread:f32, wave:f32, tide:f32 }
fn fronds()->Plume{
    let t=s.orbit.x;
    let drift=TAU*fract(s.wheel.y/24.);
    let count=4.+floor(1.51+1.43*sin(2.74*edition(30.)));
    let angle=0.39*cos(0.27*t)+0.53*s.poise.x+0.156;
    let spin=0.113*t+drift;
    let cant=0.431*sin(0.54*t)+0.441*s.pose.y+0.281*s.melody.x;
    let spread=1.31-0.58*cos(0.29*t+1.741)+0.519*s.climate.y;
    let wave=0.177*cos(0.281*t)+0.187*s.poise.z;
    let tide=0.14*sin(0.361*t-0.31)+0.113*s.chapter.w;
    return Plume(count,angle,spin,cant,spread,wave,tide);
}
fn plumePlace(h:Plume,r:f32,theta:f32,u:f32)->vec3f{
    let t=s.orbit.x;
    let phi=theta+h.spin+r*h.spread+0.19*cos(4.*theta+0.71*t);
    let ray=vec2f(cos(phi),sin(phi));
    let depth=u+r*(0.301*cos(h.count*theta+2.7*r+0.281*t)+h.wave*sin(2.*phi));
    let p=pose(vec3f(r*ray,depth),h.cant,h.angle,0.);
    let lens=3.71/max(1.61,3.71-p.z);
    return vec3f(p.xy*lens*vec2f(1.151,1.),p.z);
}
fn plumeFold(x:f32,z:f32,note:f32)->Fold{
    let h=fronds();
    let t=s.orbit.x;
    let theta=PI*x;
    let petal=0.5+0.49*sin(h.count*theta-2.21*z+h.wave);
    let feather=0.517+0.119*cos(3.*h.count*theta-0.71*t+0.731*sin(3.*theta));
    let vein=0.216+0.571*petal+0.14*feather+h.tide*0.417+0.641*note;
    let r=vein*(1.-0.74*z);
    let arc=theta-0.91*z;
    let u=0.073*sin(4.*theta-2.*z+t*0.71);
    let p=plumePlace(h,r,arc,u);
    return Fold(p.xy,0.43+0.136*p.z+0.139*petal,theta+1.21*petal-2.731*z);
}
fn plumeOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let h=fronds();
    let theta=TAU*u;
    let r=0.219+0.241*k+0.161*cos(h.count*theta+k*2.7-h.spin)+0.136*note;
    return plumePlace(h,r,theta,scatter+0.117*k).xy;
}
fn plumeDust(v:u32,id:u32)->Gem{
    let t=s.orbit.x;
    let h=fronds();
    let a=random(id+7709u);
    let b=random(id+9321u);
    let c=random(id+3719u);
    let d=random(id+117031u);
    let e=random(id+472103u);
    let f=random(id+1712u);
    var code=(id+17u)*747796405u+2891336453u;
    var q=vec3f(a,b,c)-0.5;
    var hue=0.;
    let twist=0.143*h.spread+0.153*s.poise.x;
    let turnA=vec2f(cos(twist),sin(twist));
    let turnB=vec2f(cos(0.67+h.angle),sin(0.67+h.angle));
    let main=mat2x2f(turnA,vec2f(-turnA.y,turnA.x));
    let side=mat2x2f(turnB,vec2f(-turnB.y,turnB.x));
    // Ten base-eight digits visit three differently contracting maps.
    // The transverse wing curls over the spine, while a second wing
    // returns to the base. A small depth term separates the two.
    for(var j=0u;j<10u;j++){
        let digit=code&7u;
        code=code>>3u;
        let stem=vec3f(main*(q.xy*vec2f(0.817,0.761))+vec2f(0.196,0.031),0.59*q.z+0.097*q.y);
        let leaf=vec3f(side*(q.yx*vec2f(-0.359,0.719))+vec2f(0.527,0.171),0.51*q.z+0.117*q.x);
        let foot=vec3f(side*(q.yx*vec2f(0.481,-0.513))+vec2f(0.11,-0.167),-0.28*q.z-0.093*q.x);
        q=select(select(stem,leaf,digit>=4u),foot,digit>=6u);
        hue=0.58*hue+select(0.037,0.386,digit>=4u);
    }
    let branch=floor(e*h.count);
    let u=satur(q.x+0.47*q.y+0.131);
    let band=height(127.*u,0);
    let info=sampleDetail(127.*u,0);
    let energy=satur(0.79*band+0.616*info.z);
    let flash=radialWake(u);
    let wind=0.21*sin(0.43*t+2.41*branch)+0.197*s.poise.x;
    let theta=TAU*branch/h.count+0.141+q.y*(1.321+0.881*h.wave)+q.x*wind;
    let loose=pow(c,6.);
    let width=(0.004+0.069*loose+0.007*energy);
    let position=q.x+0.164*q.y;
    let lift=0.71+0.29*sin(1.31*branch+0.31*t+1.11);
    let center=0.131+position*(1.171+h.tide);
    let radius=center*(0.939+0.127*lift)+0.087*energy+width*(d-0.5)+0.117*flash;
    let z=q.z+width*cos(a*TAU+0.871*t)+h.wave*0.31;
    let p=plumePlace(h,radius,theta+width*(f-0.5),z);
    let violet=vec3f(0.263,0.017,1.379);
    let coral=vec3f(1.713,0.024,0.089);
    let amber=vec3f(1.761,0.773,0.037);
    let pool=vec3f(0.031,0.924,1.317);
    let dyestuff=mix(violet,coral,smoothstep(0.292,0.831,hue));
    let shift=0.5+0.5*sin(4.*radius+0.561*t+TAU*branch/h.count);
    let color=mix(dyestuff,mix(pool,amber,shift),smoothstep(0.06,0.73,u)*0.891);
    let haze=smoothstep(0.36,1.19,abs(p.z+0.07));
    let light=0.571+0.519*energy+0.556*flash+0.281*info.z;
    let glint=pow(a,15.);
    let energyScale=0.29+0.931*satur(abs(radius)*1.51);
    let gain=(0.213+0.417*glint+0.129*sin(27.*f+1.17*t))*light;
    let strength=gain*(1.-0.61*haze)*energyScale*worldWeight(30.);
    let size=3.331+2.973*glint+1.117*haze+0.413*energy;
    // At high pixel densities, focus the feathers into sharper points.
    // Keep a soft minimum footprint on small windows to prevent shimmer.
    let focus=1.-0.207*smoothstep(1210.,2048.,s.view.y)*(1.-0.33*glint);
    return cloudLight(v,p,color,size*focus,strength/sq(focus));
}
@fragment fn plume(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,25u);
    if q.gain<=0.{return vec4f(0.);}
    let h=fronds();
    let t=s.orbit.x;
    let p=q.p;
    let a=atan2(p.y,p.x);
    let r=length(p);
    let theta=a-h.spin-r*h.spread;
    let swirl=cos(h.count*theta+0.61*sin(theta*3.+0.38*t));
    let space=turn(p,0.93*r+0.217*sin(2.*a-0.171*t));
    let air=weaveCloud(3.9*space+vec2f(0.071*t,0.23*t));
    let plume=0.17+0.817*sq(0.5+0.5*swirl);
    let cloud=vec3f(0.097,0.037,0.283)*air*air*plume;
    let core=vec3f(0.347,0.013,0.279)*pin(r,0.357);
    let starlight=dust(15.3*space+vec2f(0.071*t,0.11*t),t);
    let lights=starlight*vec3f(0.5,0.314,0.819);
    let glow=0.231+0.711*air+0.269*q.band;
    return expose(q,cloud+core*glow+lights);
}
