// An endless enlargement of Cantor dust. Travel down the address
// +, -, +, - ... in both directions. A factor of three makes a child
// its own parent. The two possible foci are a quarter tile off centre.
fn cantorSpin()->f32 {
    return 0.47+0.19*sin(0.23*s.orbit.x+edition(196.))+0.11*s.pose.x;
}
fn cantorFold(x:f32,z:f32,note:f32)->Fold {
    let u=2.*x;
    let wall=max(abs(u)-0.5,0.);
    let h=0.39*cos(PI*clamp(u,-1.,1.));
    let p=vec2f(0.79*u,h+0.31*wall-0.71*z+0.47*note);
    return Fold(turn(p,cantorSpin()),0.53-0.31*z,4.31*x-1.39*z);
}
fn cantorOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=u*TAU;
    let d=vec2f(sin(a),cos(a));
    let r=0.71+0.19*k+0.31*note+scatter;
    return turn(d*r/max(abs(d.x),abs(d.y)),cantorSpin());
}

fn cantorPlane(p:vec2f,clock:f32,phase:f32,hit:vec3f,aa:f32)->vec3f {
    let focus=select(-0.25,0.25,fract(clock*0.5)<0.5);
    let zoom=fract(clock);
    let span=0.071*pow(3.,-zoom);
    var v=p*span+focus;
    var px=aa*span;
    var c=vec3f(0.);
    var coverage=1.;
    for(var i=0;i<9;i++) {
        let age=f32(i)-zoom;
        let uv=abs(v);
        let m=max(uv.x,uv.y);
        let n=min(uv.x,uv.y);
        let d=m-0.5;
        let crossbar=0.1666667-n;
        let band=smoothstep(0.,0.91,age)*(1.-smoothstep(6.17,7.97,age));
        let strength=coverage*band;
        let angle=1.31*age+phase;
        let pigment=0.53+0.47*cos(vec3f(0.,2.13,4.31)+angle);
        let rim=pin(d,0.017+px)*0.017/(0.017+px);
        let line=pin(d+0.039,0.007+px)*0.007/(0.007+px);
        let edge=pin(crossbar,0.017+px)*0.017/(0.017+px);
        let pen=pin(n,0.0031+px)*0.0031/(0.0031+px);
        let frame=pin(m-0.113,0.011+px)*0.011/(0.011+px);
        let radiance=pin(d,0.11);
        let beacon=pin(length(mix(uv,uv.yx,0.31)-0.361),0.051);
        let channel=0.5+0.49*sin(phase*1.37+age);
        let energy=0.31+0.39*hit.x+0.57*hit.y+0.37*hit.z;
        c+=pigment*strength*(rim+line+0.23*radiance+edge*0.31)*energy;
        c+=pigment.brg*strength*(0.37*beacon+0.19*pen+frame*channel)*(0.49+hit.y);
        coverage*=1.-smoothstep(-px,px,crossbar);
        if coverage<0.013 || px>0.17 {break;}
        v=3.*v-sign(v);
        px*=3.;
    }
    return c;
}

@fragment fn cantor(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,191u);
    if q.gain<=0. {return vec4f(0.);}
    let aa=fieldPixel();
    let t=s.orbit.x;
    let p=turn(q.p,-cantorSpin());
    let pan=tanh(q.p.x);
    let kick=front(0u,vec4f(0.47*abs(p.x)),0.31,0.43,pan);
    let high=front(4u,vec4f(0.57*abs(p.y)),0.23,0.23,pan);
    let tap=front(2u,vec4f(0.61*min(abs(p.x),abs(p.y))),0.23,0.33,pan);
    let phase=0.39*t+1.37*edition(196.);
    let body=height(127.*satur(0.73*abs(p.x)),0);
    let treble=height(127.*satur(0.73*abs(p.y)),0);
    let atm=weaveCloud(3.71*p+vec2f(0.,-0.13*t));
    let clock=0.211*t+0.071*edition(196.);
    let pulse=vec3f(kick,high,tap);
    let near=cantorPlane(p,clock,phase,pulse,aa);
    let distant=turn(p,0.71+0.13*sin(phase))+vec2f(0.41*sin(phase),0.53);
    let far=cantorPlane(distant,0.31-clock*0.71,phase+2.31,pulse.zxy,aa);
    let night=vec3f(0.003,0.009,0.031);
    let cold=vec3f(0.011,0.13,0.47);
    let hot=vec3f(1.39,0.39,0.091);
    var c=night+cold*sq(atm)*0.47;
    c+=near*(0.71+0.57*body)+far*sq(atm)*(0.47+0.61*treble);
    c+=hot*dust(17.71*p,t)*(0.31+0.71*high+0.57*body);
    return expose(q,c);
}
