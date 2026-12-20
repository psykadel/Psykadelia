// A sphere suspended from the swung clock. The bowl stays level as the
// outer cage rocks, and its light trails across the prior path of the arc.
fn censerArc(offset:f32)->f32{
    let wheel=TAU*((s.wheel.y-offset)*0.25);
    let e=edition(53.)*2.73;
    let w=sin(wheel+e);
    return (0.274+0.162*s.wheel.w+0.09*s.climate.y)*w+0.073*sin(s.orbit.x*0.329);
}
fn censerCenter(a:f32)->vec2f{
    return vec2f(1.21*sin(a),1.063-1.21*cos(a));
}
fn swingCenser(q:Joint,key:vec3u)->Joint{
    let swing=censerArc(0.);
    let t=s.orbit.x;
    var j=q;
    if key.x==1u {
        j=rotateJoint(q,vec3f(0.,0.43*sin(0.391*t),swing));
        j.glow=0.77*pitchLight(f32(key.y))+0.481*s.kit.y;
    } else if key.x==3u {
        let wick=satur((j.p.y+0.11)*2.071);
        let dance=0.071*sin(0.81*t+11.3*j.p.y)+0.037*s.pose.x;
        j.p.x+=wick*wick*dance;
        j.p.y+=wick*(0.127*s.lead.y+0.107*s.kit.x-0.096);
        j.glow=0.31+0.83*s.kit.x+0.43*s.diction.y;
    } else {
        j.glow=0.27+0.53*s.rhythm.x;
    }
    j.p=j.p*(1.21/1.43)+vec3f(censerCenter(swing),0.);
    return j;
}
fn censerSmoke(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let phase=censerArc(0.29*z);
    let u=x+0.131*z*sin(2.17*x+0.351*t);
    let y=0.913-1.49*cos(0.793*u);
    let roll=0.129*sin(6.21*x-0.831*t-0.69*z);
    let p=vec2f(1.36*u+0.276*phase,y+roll-z*0.301);
    return p+vec2f(-0.437*x,-1.)*note;
}
fn pendulumFold(x:f32,z:f32,note:f32)->Fold{
    let p=censerSmoke(x,z,note);
    return Fold(p,0.52+0.17*sin(4.37*x+3.5*z),0.41+3.34*x-1.78*z);
}
fn pendulumOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    return censerSmoke(cos(a),0.37-0.31*sin(a),0.13*note+scatter)+vec2f(0.,0.061*k);
}
@fragment fn pendulum(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,48u);
    if q.gain<=0.{return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let b=censerCenter(censerArc(0.));
    let d=p-b;
    let w=length(d);
    let flame=vec3f(1.591,0.337,0.029);
    let brass=vec3f(1.53,0.791,0.243);
    let opal=vec3f(0.016,0.537,0.614);
    let ink=vec3f(0.018,0.006,0.053);
    let path=p-vec2f(0.,1.063);
    let a=atan2(path.x,-path.y);
    let r=length(path);
    let memory=censerCenter(censerArc(clamp(0.53*d.y,0.,0.83)));
    let flow=p-memory;
    let field=vec2f(flow.x*3.17,p.y*2.17-0.241*t);
    let glow=pin(r-1.21,0.173);
    let smoke=weaveCloud(field+2.031*noise2(field*0.491));
    let curl=weaveCloud(p*2.31+vec2f(1.19*smoke+0.039*t,-0.273*t));
    let fume=pin(flow.x+0.273*(curl-0.5)+0.317*(smoke-0.5),0.173+0.29*abs(flow.y));
    let glass=0.23+0.77*sq(sin(4.*a+0.127*t));
    var f=ink+opal*glass*sq(curl)*0.423;
    f+=flame*(0.411+0.717*smoke)*pin(w,0.431);
    f+=mix(opal,brass,smoke)*fume*sq(curl)*(0.73+0.451*s.lead.z)*smoothstep(0.031,0.48,flow.y);
    let wake=pin(a-censerArc(0.179),0.491);
    let lace=pin(sin(23.1*r+3.71*smoke+0.29*t),0.191);
    f+=brass*(0.187*pin(r-1.891,0.007)+0.09*lace*wake);
    f+=opal*pin(r-1.647+0.091*curl,0.041)*(0.131+0.381*glass);
    f+=brass*(0.31+0.831*glow)*dust(23.31*p-vec2f(0.,0.169*t),t);
    f=inlay(p,48u,f);
    let spark=pin(length(d-vec2f(0.,0.079)),0.121);
    f+=flame*spark*(0.213+0.37*s.kit.x+0.31*s.lead.y);
    return expose(q,f);
}
