// The lower drum forces the inner blades apart. The upper one answers
// along the opposing orbit. Each spoke holds the light of a pitch class.
fn coronation(t:f32,e:f32)->vec3f{
    return vec3f(0.297*sin(0.29*t+e)+0.133*s.pose.y,0.593*sin(0.197*t+0.6+e)+0.187*s.diction.w,0.171*sin(0.413*t));
}
fn cutOrbit(q:Joint, key:vec3u)->Joint {
    let t=s.orbit.x;
    let e=2.29*edition(64.);
    let a=coronation(t,e);
    let i=f32(key.y);
    let lane=select(0u,2u,key.x==3u);
    let elapsed=s.marks[lane].x;
    let attack=s.marks[lane+1u].x*(1.-smoothstep(0.,0.31,elapsed));
    let note=pitchLight(i+12.);
    let wave=sin(i*PI/3.-0.73*t+e);
    var j=q;
    j.glow=0.538*attack+0.769*note;
    switch key.x {
        case 1u: {
            j.glow=0.427*s.kit.y+0.61*s.lead.y;
            j=rotateJoint(j, vec3f(0.28*sin(t*0.317),t*0.273+e,0.121*s.pose.x));
        }
        case 2u,3u: {
            let front=key.x==2u;
            let direction=select(-1.,1.,front);
            let sweep=select(-0.103,0.16,front)*t;
            let lift=0.082*attack+0.038*note;
            j.p+=vec3f(normalize(j.p.xy)*lift, direction*(0.063*wave+0.077*attack));
            j=rotateJoint(j, vec3f(0.,0.,sweep+0.049*direction*attack));
        }
        case 4u: {j=rotateJoint(j, vec3f(0.,0.,-0.199*t));}
        case 5u: {
            let arc=0.091*note+0.041*s.kit.z;
            j.p+=vec3f(normalize(j.p.xy)*arc,0.);
            j=rotateJoint(j, vec3f(0.,0.,0.086*t));
        }
        default: {}
    }
    j.p*=0.882;
    return rotateJoint(j,a);
}
fn coronetPoint(a:f32,r:f32)->vec2f {
    let v=coronation(s.orbit.x,2.29*edition(64.));
    let p=0.882*pose(vec3f(r*cos(a),r*sin(a),-0.27),v.x,v.y,v.z);
    return p.xy/(1.-0.249*p.z);
}
fn reliquaryFold(x:f32,z:f32,note:f32)->Fold {
    let a=PI*x+0.09*s.orbit.x;
    let r=1.03+0.066*sin(8.*a+0.17*s.orbit.x)+0.97*note+z*0.18;
    return Fold(coronetPoint(a,r),0.51+0.17*cos(a+z),0.79+4.*a-2.37*z);
}
fn reliquaryOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    return coronetPoint(TAU*u+0.231*s.orbit.x,1.06+0.13*note+0.119*k+scatter);
}
@fragment fn reliquary(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,59u);
    if q.gain<=0.{return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let r=length(p);
    let a=atan2(p.y,p.x);
    let smoke=weaveCloud(turn(p*(2.17+0.33*sin(a*4.)),0.19*t)+0.119*t);
    let cyan=vec3f(0.097,0.574,0.749);
    let ray=pin(sin(12.*a+0.419*smoke-0.38*t),0.237);
    let shadow=pin(r-0.674,0.278);
    let ice=vec3f(0.089,0.37,0.78)*(0.29+ray*0.82);
    let halo=pin(r-0.847,0.157+0.17*smoke);
    var f=vec3f(0.018,0.009,0.053)+vec3f(0.201,0.037,0.173)*smoke*smoke;
    f+=halo*(0.174+0.816*smoke)*ice*(0.547+0.74*s.kit.x);
    f+=cyan*(1.-shadow)*0.51*pin(r,0.301)*smoke;
    f+=vec3f(1.25,0.781,0.291)*dust(27.*p-vec2f(0.,t*0.207),t);
    return expose(q,inlay(p,59u,f));
}
