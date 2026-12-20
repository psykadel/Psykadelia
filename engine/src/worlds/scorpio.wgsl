// Rotate every plate distal-first about its own articulated hinges.
// All pieces downstream of the joint share exactly the same transform.
fn scorpioPivot(input:Joint,at:vec3f,angle:f32)->Joint{
    let xy=turn(input.p.xy-at.xy,angle)+at.xy;
    let n=turn(input.n.xy,angle);
    return Joint(vec3f(xy,input.p.z),vec3f(n,input.n.z),input.glow);
}
fn sentinelBank()->f32{
    return 0.093*sin(0.347*s.orbit.x+edition(80.)*1.913)+0.073*s.pose.x;
}
fn sentinelSize()->f32{
    return 0.897+0.033*s.pose.z;
}
fn sting(input:Joint,key:vec3u)->Joint{
    let t=s.orbit.x;
    let pose0=edition(80.)*1.913;
    let surge=satur(0.831*s.rhythm.z+0.537*s.kit.x+0.263*s.pose.z);
    var j=input;
    let i=f32(key.y);
    j.glow=0.227+0.573*s.lead.y;
    if key.x==1u{
        let rise=0.131*sin(t*0.871+pose0)+0.217*s.lead.y;
        if key.y>=3u {
            j=scorpioPivot(j,vec3f(-0.794,0.633,0.),rise-0.223*surge);
        }
        j=scorpioPivot(j,vec3f(-0.511,-0.19,0.),0.073*cos(0.631*t)-0.119*surge);
        j.glow=0.139+0.48*surge+0.551*dot(fronts(0u,vec4f(i*0.107),0.263,0.491),vec4f(1.));
    }
    if key.x==2u {
        let phase=PI*(s.wheel.y+i+f32(key.z))+0.571*t;
        let hip=vec3f(0.274-0.137*i,-0.239,0.);
        j=scorpioPivot(j,hip,(0.047+0.041*s.kit.z)*sin(phase));
    }
    if key.x>=3u {
        let side=i*2.-1.;
        let gate=select(s.kit.y,s.kit.z,key.y==1u);
        if key.x==4u {
            j=scorpioPivot(j,vec3f(0.937,-0.113,0.),0.277+0.131*sin(1.771*t+side)-0.571*gate);
        }
        let reach=0.057-0.081*side+0.081*cos(0.831*t+2.213*side)+0.137*gate;
        j=scorpioPivot(j,vec3f(0.287,-0.206,0.),reach);
        j.glow=0.151+0.759*gate;
    }
    let tilt=0.353+0.157*cos(0.397*t+pose0);
    let yaw=0.413+0.227*sin(0.341*t+pose0)+0.091*s.diction.w;
    j=rotateJoint(j,vec3f(tilt,yaw,sentinelBank()));
    j.p=j.p*sentinelSize()+vec3f(-0.121,0.037+0.041*sin(t*0.727),0.);
    return j;
}
fn scorpioFloor(x:f32,z:f32,note:f32)->vec2f {
    let t=s.orbit.x;
    let height=0.471*x*x-0.681+0.171*z+note;
    let hill=0.047*sin(8.13*x-0.571*t+4.19*z);
    return turn(vec2f(1.401*x,height+hill),sentinelBank());
}
fn scorpioFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(scorpioFloor(x,z,note),0.413+0.117*cos(3.79*x),3.37*x+1.107*z);
}
fn scorpioOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return scorpioFloor(u*2.-1.,0.31*k,0.137*note+scatter);
}
@fragment fn scorpio(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,75u);
    if q.gain<=0.{return vec4f(0.);}
    let t=s.orbit.x;
    let p=turn(q.p,-sentinelBank());
    let steam=weaveCloud(2.391*p+vec2f(0.041,-0.081)*t);
    let wisp=weaveCloud(p*vec2f(3.131,9.741)+1.37*steam+0.127*t);
    let veil=p.y-0.341-0.131*p.x-0.379*(steam-0.5);
    let curtain=pin(veil,0.163)*(0.171+1.411*sq(wisp));
    let shock=radialWake(p.x+0.171);
    let gold=vec3f(1.51,0.617,0.063);
    let indigo=vec3f(0.071,0.173,0.437);
    let fire=mix(vec3f(0.991,0.031,0.213),gold,0.131+0.611*wisp);
    let stars=dust(p*13.371+0.021*t,t)+0.377*dust(p*37.131-0.047*t,t);
    let ground=pin(p.y+0.531-0.293*p.x*p.x,0.13);
    let f=vec3f(0.009,0.009,0.031)+indigo*sq(steam+0.13)+0.39*stars;
    let sky=f+fire*curtain*(0.429+0.477*shock)+indigo*ground*wisp;
    return expose(q,inlay(q.p,75u,sky));
}
