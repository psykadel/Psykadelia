// Rill • a compound pleat in a nacreous skin. The spectrum shares the
// projection and elasticity of its near lip. Radius increases toward the edge.
fn rillAngles()->vec3f {
    let t=s.orbit.x;
    let e=edition(67.);
    let pitch=0.681+0.361*sin(0.417*t+2.13*e)+0.11*s.poise.y;
    let yaw=0.173*sin(0.364*t-1.73*e)+0.127*s.pose.x;
    let roll=0.251*cos(0.539*t+1.37*e)+0.109*s.diction.w;
    return vec3f(pitch,yaw,roll);
}
fn liftRill(q:Joint,key:vec3u)->Joint {
    let p=q.p;
    let t=s.orbit.x;
    let u=vec2f(2.91,1.79);
    let v=vec2f(-2.11,3.47);
    let a=dot(u,p.xz)-0.613*t;
    let b=dot(v,p.xz)+0.439*t;
    let r=length(p.xz);
    let body=0.114+0.074*s.pose.z;
    let surge=0.573*s.kit.x+0.731*s.rhythm.x;
    let c=0.731+0.21*s.lead.y+0.161*s.poise.z+0.273*surge;
    let motion=vec3f(1.02+0.071*s.stereo.y,c,0.91+0.087*surge);
    let shift=body*sin(a)+0.089*sin(b);
    let slope=body*u*cos(a)+0.089*v*cos(b);
    let n=q.n/motion;
    let normal=normalize(n-n.y*vec3f(slope.x,0.,slope.y)/motion);
    let pos=(p*motion+vec3f(0.,shift,0.))*(0.847-0.041*s.chapter.w-0.043*s.pose.w);
    let plume=0.57*radialWake(r)+0.27*s.tone.y;
    let breath=0.11+0.379*s.lead.z+0.311*s.kit.y;
    var j=rotateJoint(Joint(pos,normal,select(plume,breath,key.x==2u)),rillAngles());
    j.p.y-=0.063;
    return j;
}
fn rillLine(a:f32,z:f32,note:f32)->vec2f {
    let u=a+0.37+0.123*sin(3.*a-1.4);
    let r=1.031*(1.+0.101*sin(5.*a+0.68)+0.067*cos(9.*a));
    // Follow only the two broadest pleats, letting the live notes supply
    // the rest of the edge. Fold back under the rim as each note ages.
    let y=0.213+0.184*sin(2.*u-0.6)+0.211*sin(5.*u-1.96);
    let p=vec3f(1.15*r*cos(a),y,0.91*r*sin(a));
    let j=liftRill(Joint(p,vec3f(0.,1.,0.),0.),vec3u(2,0,0));
    let wave=0.81*note-0.377*z+0.093*sin(7.*a-3.*z+0.83*s.orbit.x);
    return (j.p.xy*(1.-0.171*z)+vec2f(0.,wave))/(1.-0.249*j.p.z);
}
fn rillFold(x:f32,z:f32,note:f32)->Fold {
    let a=PI*(0.5-0.431*x);
    return Fold(rillLine(a,z,note),0.61+0.31*sin(a),3.117*a+0.841*z);
}
fn rillOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    return rillLine(TAU*u,0.47*k,0.137*note+scatter);
}
@fragment fn rill(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,62u);
    if q.gain<=0.{return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let v=turn(p,0.241*t);
    let fog=weaveCloud(2.61*v+vec2f(1.73,t*0.051));
    let salt=weaveCloud(6.31*p+vec2f(0.,-0.073*t)+1.43*fog);
    let r=length(p*vec2f(0.861,1.121));
    let shell=pin(r+0.47*salt-1.081,0.219);
    let wine=vec3f(0.86,0.091,0.21);
    let air=vec3f(0.021,0.417,0.73);
    let color=mix(air,wine,0.5+0.487*sin(2.91*v.y+0.497*t+fog));
    let halo=pin(r,0.711)*(0.31+0.41*s.tone.y);
    let dusting=dust(p*21.4-vec2f(0.113*t,0.371*t),t);
    var f=vec3f(0.009,0.003,0.041)+air*0.31*sq(fog);
    f+=color*(0.113*sq(salt)+0.469*shell*sq(salt)+halo)+dusting;
    let lip=liftRill(Joint(vec3f(0.,-0.203,0.),vec3f(0.,1.,0.),0.),vec3u(1,0,0));
    let delta=p-lip.p.xy/(1.-0.249*lip.p.z);
    let d=length(delta);
    let a=atan2(delta.y,delta.x);
    let filament=pin(sin(2.*a+0.731*t+23.1*d+1.27*s.chord.y),0.151);
    let ruby=smoothstep(0.017,0.211,d);
    let throat=(0.71*wine+0.631*air*filament)*(0.319+1.31*s.kit.x);
    f=mix(throat*ruby,f,smoothstep(0.111,0.261,d));
    f=inlay(p,62u,f);
    return expose(q,f);
}
