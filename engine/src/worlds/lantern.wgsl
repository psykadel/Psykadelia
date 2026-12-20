// Slow reversal of relief. A parabolic shear preserves the thickness of each
// octagon as the dome changes from a hollow sky to a swelling glass canopy.
fn raiseVault(q:Joint,key:vec3u)->Joint {
    let t=s.orbit.x;
    let seed=edition(73.);
    let a=0.241*t+2.41*seed;
    let lean=0.329*sin(a+0.41)+0.173*s.pose.x;
    let yaw=0.381*cos(1.139*a-0.711)+0.213*s.diction.w;
    let roll=0.153*t+0.071*s.poise.x+1.64*seed;
    let f=0.203+0.311*sin(1.647*a)+0.173*s.pose.z;
    let p=q.p;
    let radius=length(p.xy);
    let curve=vec3f(p.xy,p.z+f*(1.61-dot(p.xy,p.xy)));
    let n=vec3f(q.n.xy+2.*f*p.xy*q.n.z,q.n.z);
    let xy=vec3f(0.697,0.563,0.787);
    let note=pitchLight(f32(key.y));
    let wave=radialWake(0.647*radius);
    let stair=sin(3.491*radius-TAU*fract(s.wheel.y*0.25));
    let swell=0.051*stair+0.671*wave+0.161*s.lead.y;
    var glow=0.11+swell;
    if key.x==2u {glow=0.017+1.27*sq(note)+0.713*wave;}
    if key.x==3u {glow=0.331*s.lead.y+0.441*s.kit.y;}
    return rotateJoint(Joint(xy*curve,normalize(n/xy),glow),vec3f(lean,yaw,roll));
}
fn lanternArch(a:f32,z:f32,note:f32)->vec2f {
    let w=max(0.117,0.471+0.211*z+0.437*note);
    let d=w*(1.+0.067*cos(12.*a+1.77*z+0.413*s.orbit.x));
    let p=vec3f(d*cos(a),d*sin(a),0.516*pow(d,1.62)-0.741);
    let j=raiseVault(Joint(p,vec3f(0.,0.,1.),0.),vec3u(0,0,0));
    return j.p.xy/((1.-0.249*j.p.z)*0.739);
}
fn lanternFold(x:f32,z:f32,note:f32)->Fold {
    let a=PI*x+0.311;
    return Fold(lanternArch(a,z,note),0.51+0.29*cos(a),1.97*a+z*1.51);
}
fn lanternOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    return lanternArch(TAU*u,1.69*k+1.4,0.141*note+scatter);
}
@fragment fn lantern(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,68u);
    if q.gain<=0.{return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let eye=raiseVault(Joint(vec3f(0.,0.,-0.673),vec3f(0.,0.,1.),0.),vec3u(3,0,0));
    let center=eye.p.xy/(1.-0.249*eye.p.z);
    let u=p*0.739-center;
    let r=length(u);
    let a=atan2(u.y,u.x);
    let slow=turn(u,0.147*t);
    let fog=weaveCloud(3.61*slow+vec2f(0.131*t,0.));
    let rays=sin(19.*a+0.171*t+5.13*fog+0.59*sin(9.*a-3.41*r));
    let plume=pin(rays,0.13)*smoothstep(0.039,0.091,r);
    let sunset=vec3f(1.427,0.314,0.087);
    let sky=vec3f(0.141,0.041,0.416);
    let cloud=mix(sky,sunset,sq(fog));
    let spark=dust(32.1*slow-vec2f(0.,0.23*t),t);
    let opening=pin(r,0.135);
    let veil=pin(r,0.279)*(0.71+0.853*plume);
    var f=sky*0.19+cloud*(0.19+0.47*fog+0.349*plume);
    f+=spark+sunset*0.531*veil;
    f+=vec3f(1.711,1.073,0.429)*opening*(0.53+0.771*s.tone.y);
    // Glance through the same vault in the far distance. A moving sky
    // separates the two scales, and the central light stays unobstructed.
    let far=turn(u,0.173-0.317*t)*1.51+center;
    let nave=inlay(far,68u,f)*vec3f(0.17,0.25,0.413);
    let air=smoothstep(0.109,0.237,r);
    f=mix(f,nave+0.171*sky+0.171*plume*sunset,0.919*air);
    f=inlay(p*0.739,68u,f);
    let arc=pin(r-0.071-0.053*s.lead.y,0.007);
    f+=vec3f(0.711,0.441,0.341)*arc+sunset*0.277*veil;
    f*=0.741+0.213*opening+0.387*fog;
    return expose(q,f/(1.+0.143*f));
}
