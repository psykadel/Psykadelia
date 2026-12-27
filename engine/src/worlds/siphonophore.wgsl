// A colony of translucent swimming bells seen in dark water. Paired
// chambers contract on the low notes, in a wave along the shared stem.
// Bright lures drift on the far ends of the feeding threads.
fn siphonophoreDrift()->f32 {
    return -0.59+0.31*cos(0.23*s.orbit.x+2.41*edition(158.))+0.13*s.pose.x;
}
fn siphonophoreStem(y:f32)->f32 {
    let t=s.orbit.x;
    return 0.27*sin(3.71*y-0.49*t)+0.13*cos(2.71*y+0.71*t)+0.079*s.poise.x;
}
fn siphonophoreFold(x:f32,z:f32,note:f32)->Fold {
    let y=x*1.71-z*0.39;
    let v=siphonophoreStem(y)+(0.17+0.39*z+note)*sin(17.71*y+2.71*z);
    return Fold(turn(vec2f(v,y),siphonophoreDrift()),0.59-0.29*z,4.71*x+0.91*z);
}
fn siphonophoreOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    let y=1.57*sin(a);
    let x=siphonophoreStem(y)+(0.29+0.13*k+note*0.31+scatter)*cos(a);
    return turn(vec2f(x,y),siphonophoreDrift());
}

fn siphonophoreBells(p:vec2f,t:f32,aa:f32)->vec3f {
    let axis=p.x-siphonophoreStem(p.y);
    let x=abs(axis);
    let side=sign(axis);
    let u=p.y+0.051*side+0.11*sin(0.51*t);
    let arc=u+0.31*x+0.13*x*sin(9.71*x-0.79*t);
    let joint=round(arc*5.3);
    let id=seedAt(vec2f(joint,side));
    let band=height(127.*id,0);
    let kick=front(0u,vec4f(0.39*abs(joint/7.)),0.21,0.47,0.);
    let breath=0.5+0.47*sin(joint*0.61-1.31*t);
    let span=0.29+0.13*id+0.053*breath-0.049*kick;
    let local=x/span;
    let h=arc-joint/5.3;
    let y=abs(h);
    let bell=oval(vec2f(local-0.53,h),vec2f(0.51,0.079-0.029*breath));
    let bowl=pin(bell,0.011);
    let ridges=cos(127.*h+4.71*local);
    let pods=satur(1.-abs(local-0.5)*2.);
    let muscle=0.31+0.37*sq(ridges)+0.23*sin(17.*local+1.71*breath);
    let veil=(1.-smoothstep(-aa,aa,bell))*muscle*pods;
    let cord=y-0.013*cos(17.31*x+id*7.31-t)*smoothstep(0.,0.39,x);
    let end=span+0.37+0.53*id;
    let thread=pin(cord,0.003+0.31*aa)*(1.-smoothstep(end,end+0.013,x));
    let bead=pin(length(vec2f(x-end,cord)),0.017);
    let pearl=pin(length(vec2f(x-span*0.19,h)),0.029);
    let cyan=vec3f(0.013,0.59,1.37);
    let violet=vec3f(0.41,0.027,0.93);
    let lime=vec3f(0.47,1.31,0.013);
    let glass=vec3f(0.31,1.17,1.21);
    let tint=mix(cyan,violet,id);
    let pulse=front(2u,vec4f(0.49*x),0.21,0.47,side);
    // The snare pulls outwards. A high strike starts at the luminous
    // tips and races back up the strands to the central colony.
    let returnWave=front(4u,vec4f(0.69*abs(x-end)/end),0.21,0.23,0.73*side);
    let light=(0.39+0.47*band+0.57*kick)*(0.39+0.61*breath);
    let energy=0.41+1.31*band+pulse;
    var c=tint*(0.29*veil+0.27*thread+0.13*bowl);
    c+=tint*light*(veil+bowl*0.73);
    c+=mix(lime,glass,id)*(bead+0.21*thread)*energy;
    c+=mix(lime,cyan,id)*(0.61*thread+1.41*bead)*returnWave;
    c+=glass*pin(bell,0.004)*light*pods;
    c+=vec3f(1.37,0.17,0.019)*pearl*energy;
    let spine=pin(x,0.017)*(0.57+0.37*cos(39.*u+1.71*t));
    let gut=pin(x,0.051)*(0.37+0.61*sq(sin(17.*p.y-1.37*t)));
    return c+glass*spine+violet*gut;
}
@fragment fn siphonophore(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,153u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=turn(q.p,-siphonophoreDrift());
    let deep=vec3f(0.003,0.011,0.041);
    let light=vec3f(0.027,0.31,0.43);
    let current=vec2f(q.p.x*7.71+q.p.y*2.1,0.73*q.p.y);
    let ray=weaveCloud(current+vec2f(0.31*t,0.));
    let haze=weaveCloud(2.73*p-vec2f(0.,0.13*t));
    let shadow=pin(p.x-siphonophoreStem(p.y),0.73);
    var c=deep+light*(0.19+0.71*haze)*sq(ray)*(1.-0.73*shadow);
    c+=vec3f(0.13,0.91,1.61)*dust(p*11.+vec2f(0.21*t,0.47*t),t);
    c+=siphonophoreBells(p,t,fieldPixel());
    return expose(q,c);
}
