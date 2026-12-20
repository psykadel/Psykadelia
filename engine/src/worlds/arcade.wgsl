// One sculpted bay, drawn eight times along a logarithmic path. As a
// column passes the lens, a new pair emerges far away inside the mist.
fn archTravel(index:u32)->f32 {
    let travel=s.wheel.y*0.25+0.117*s.orbit.x;
    return 8.*fract((f32(index)-travel)*0.125);
}
fn passageBend()->vec2f{
    let t=s.orbit.x;
    return vec2f(0.147*sin(0.263*t+edition(55.)) + 0.079*s.pose.x,-0.117+0.051*s.poise.y)*select(1.,1.-s.flight.z,s.flight.x==3.);
}
fn stepThrough(q:Joint,key:vec3u,depth:f32)->Joint {
    let t=s.orbit.x;
    let ed=edition(55.);
    let sonority=pitchLight(f32(key.y)+12.);
    let breath=0.531*s.pose.w+0.431*s.feeling.w;
    let arc=sin(0.391*t-0.783*depth+ed);
    let tilt=arc*(0.089+0.119*breath)+0.077*sin(depth*1.19+0.361*t);
    let scale=4.81*exp(-0.513*depth);
    var j=rotateJoint(q,vec3f(0.,0.089*arc,tilt));
    let along=0.277*sin(t*0.273+depth*0.731+ed);
    let focus=passageBend()+vec2f(along*0.29,0.031*sin(depth+t*0.171));
    let z=1.41-depth*0.37+j.p.z*0.473;
    let roll=0.079*sin(s.orbit.x*0.243);
    let portal=vec2f(0.751*j.p.x,j.p.y)*(scale*(1.+0.067*q.p.z));
    j.p=vec3f((portal+focus+vec2f(roll,0.))* (1.-0.249*z),z);
    let wave=pin(depth-0.81-8.1*s.marks[0].x,0.479)*s.marks[1].x;
    let note=select(0.19*s.lead.y,0.831*sonority,key.x==2u);
    j.glow=note+0.69*wave+0.17*s.kit.z;
    return j;
}
fn arcadePath(x:f32,z:f32,note:f32)->vec2f {
    let t=s.orbit.x;
    let u=x*(1.-0.217*z);
    let r=1.-abs(u);
    let beam=sin(7.*u-0.513*t+0.663*z);
    let origin=passageBend();
    return origin+vec2f(1.59*u,-0.109-0.337*abs(u)+0.07*beam+0.031*r)
        +vec2f(x*0.061,-0.527)*z+vec2f(-0.173*x,-0.733)*note;
}
fn arcadeFold(x:f32,z:f32,note:f32)->Fold {
    return Fold(arcadePath(x,z,note),0.369+0.33*abs(x),0.763+3.31*x-0.91*z);
}
fn arcadeOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    return arcadePath(cos(a),0.293+0.303*sin(a),0.093*k+0.167*note+scatter);
}
@fragment fn arcade(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,50u);
    if q.gain<=0.{return vec4f(0.);}
    let t=s.orbit.x;
    let p=q.p;
    let h=passageBend();
    let shore=h.y-0.169;
    let groove=noise2(vec2f(11.*p.x-0.617*t,173.*p.y+1.413*t))-0.5;
    let rift=shore-p.y;
    let wet=rift>0.009*groove;
    var w=p;
    if wet {
        let wave=groove*(0.037+0.147*rift);
        w=vec2f(p.x+wave,shore+rift*0.831+wave);
    }
    let z=w-h;
    let beam=atan2(z.y,z.x);
    let r=length(z);
    let dusting=dust(w*21.-vec2f(0.,t*0.117),0.61*t);
    let smoke=weaveCloud(w*vec2f(1.37,3.17)+0.13*t);
    let umber=vec3f(0.039,0.019,0.097);
    let ultramarine=vec3f(0.071,0.161,0.719);
    let dawn=vec3f(1.517,0.471,0.089);
    let shafts=0.57+0.43*cos(31.*beam+0.37*t+5.11*smoke);
    var f=umber+ultramarine*sq(smoke)*(0.39+0.39*shafts);
    f+=dawn*pin(r,0.153)*(0.39+0.39*shafts);
    f+=dusting*vec3f(0.41,0.51,1.241);
    f=inlay(w*vec2f(0.743,1.),50u,f);
    let path=pin(r-0.063,0.019);
    let glow=pin(r-0.094,0.071);
    let dustRay=cos(7.*beam+0.217*t+11.3*r+2.13*smoke);
    f+=dawn*(0.44*path+0.479*glow)*(0.83+0.79*s.lead.y);
    f+=vec3f(0.19,0.416,0.713)*sq(dustRay)*pin(r,0.433)*0.143;
    f+=vec3f(0.637,0.19,0.017)*pin(r,0.029);
    f=mix(f,umber*0.171,0.833*(1.-smoothstep(0.031,0.063,r)));
    f+=ultramarine*pin(r-0.157,0.153)*shafts*0.527;
    if wet {
        f=f*(0.419+groove*0.467)+dawn*pin(z.x,0.117+0.271*rift)*sq(0.41+groove);
    }
    f+=vec3f(0.781,0.371,0.736)*pin(rift-0.011,0.017)*(0.29+smoke);
    return expose(q,f);
}
