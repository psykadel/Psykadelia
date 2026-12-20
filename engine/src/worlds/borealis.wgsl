// Each curtain has its own undulating footprint and altitude profile.
// Filaments converge on a point beyond the frame. A bass stroke runs
// along the lower hem while the vocal spectrum climbs the same rays.
fn polarDrift()->f32 {
    return 0.146*s.pose.x+0.194*sin(0.291*s.orbit.x+1.619*edition(66.));
}
fn polarHem(x:f32,k:f32)->f32 {
    let t=s.orbit.x;
    let a=2.719*x-0.282*t+1.17*k+1.27*edition(66.);
    let folds=sin(2.51*a+0.617*t+0.711*sin(1.41*x+0.277*t));
    return -0.391+0.227*k+0.301*sin(a)+0.098*folds+0.239*s.poise.y+0.093*radialWake(x);
}
fn polarBend(x:f32,z:f32,note:f32)->vec2f{
    let u=1.567*x;
    let y=polarHem(u,0.)+0.59*z+0.179*sin(3.4*u-0.413*s.orbit.x+z)*z+note;
    return turn(vec2f(u*(1.-0.31*y),y),polarDrift());
}
fn borealisFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(polarBend(x,z,note),0.729+0.178*cos(1.63*x),4.13*x-2.17*z);
}
fn borealisOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    return polarBend(2.*u-1.,0.087+0.471*k,0.137*note+scatter);
}
fn northernCurtain(p:vec2f,k:f32)->vec3f {
    let t=s.orbit.x;
    let x=p.x/max(0.391,1.-0.31*p.y);
    let drift=x+0.123*sin(2.421*x+0.413*t+2.419*k);
    let a=drift+0.063*sin(5.17*x+0.61*k-0.53*t);
    let u=a*(11.47+4.391*k)+23.1*k+0.671*t;
    let cloud=noise2(vec2f(u,1.71*k-0.229*t));
    let curl=sin(9.41*a+3.17*k-0.491*t);
    let y=p.y-polarHem(x,k)-0.107*(cloud-0.5);
    let detail=noise2(vec2f(4.17*u,3.11*k+0.237*t));
    let fine=noise2(vec2f(8.49*u+k,0.071*t));
    let energy=0.137+0.537*cloud+0.347*detail+0.193*fine;
    let d=0.173+0.067*k+0.139*curl+0.473*cloud+0.307*detail+0.27*s.lead.y;
    let beam=smoothstep(-0.081,0.013,y)*sq(pin(y,d));
    let tone=0.5+0.5*sin(2.71*x+0.231*t+2.117*k+1.83*s.chord.x);
    let red=vec3f(1.631,0.051,0.381);
    let mint=vec3f(0.027,1.289,0.691);
    let core=mix(vec3f(0.041,0.38,1.49),mint,tone);
    let glow=mix(core,red,smoothstep(0.083,0.971,y+0.251*curl));
    let streak=0.134+sq(energy)*(0.781+1.19*sq(cloud));
    let silk=0.47+0.31*curl+0.38*s.tone.z;
    let flare=pin(y-0.059,0.013+0.046*cloud)*(0.271+0.217*s.kit.y);
    return ((glow*beam+core*flare)*streak*silk+red*0.139*pin(y,0.034))*(0.679-0.149*k);
}
@fragment fn borealis(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,61u);
    if q.gain<=0.{return vec4f(0.);}
    let p=turn(q.p,-polarDrift());
    let t=s.orbit.x;
    let cloud=weaveCloud(2.07*p+vec2f(t*0.017,5.9));
    var f=vec3f(0.003,0.008,0.036)+vec3f(0.106,0.013,0.236)*cloud*cloud;
    let stars=dust(p*24.91+0.043*t,t)+0.713*dust(p*39.1,t+2.17);
    f+=vec3f(0.69,0.91,1.49)*stars;
    f+=northernCurtain(p,2.)+northernCurtain(p,1.)+northernCurtain(p,0.);
    let veil=weaveCloud(p*vec2f(2.719,4.81)+vec2f(3.59,-0.073*t));
    let mirror=turn(vec2f(-p.x,-p.y-0.739+0.217*veil),0.089);
    if p.y<0.09 {
        f+=northernCurtain(mirror,1.47)*vec3f(0.863,0.431,0.87)*smoothstep(-0.09,0.69,-p.y);
    }
    return expose(q,f/(1.+0.239*f));
}
