// Looking out from a flooded limestone cave. A moving shaft connects the
// skylight and the live rim on the pool. Reflection uses the same skylight
// with a shorter vertical scale and a progressively rougher normal.
fn cenoteEye()->vec2f {
    let t=s.orbit.x;
    return vec2f(0.31*sin(0.24*t+2.39*edition(139.))-0.17,0.59+0.07*s.poise.y+0.054*cos(0.43*t));
}
fn cenoteRay(y:f32)->f32 {
    let eye=cenoteEye();
    return eye.x+(eye.y-y)*(0.29+0.22*sin(0.23*s.orbit.x)+0.11*s.melody.y);
}
fn cenotePool()->f32 {return -0.34+0.05*s.pose.y;}
fn cenoteFold(x:f32,z:f32,note:f32)->Fold {
    let a=PI*x;
    let t=s.orbit.x;
    let r=0.71+0.39*z+0.07*cos(a*5.-t)+0.31*note;
    let level=cenotePool();
    let p=vec2f(cenoteRay(level)*(1.-0.37*z)+r*sin(a),level+0.24*r*cos(a)+0.84*note-0.47*z);
    return Fold(p,0.73+0.19*cos(a)-0.29*z,2.7*x+z*4.1);
}
fn cenoteOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    let r=0.47+0.19*k+scatter+0.17*note;
    return cenoteEye()+vec2f(cos(a),0.32*sin(a))*r;
}

fn cenoteCavern(p:vec2f,t:f32)->vec3f {
    let eye=cenoteEye();
    let h=eye.y-p.y;
    let d=vec2f(p.x-eye.x,3.16*h);
    let rough=weaveCloud(p*vec2f(7.,4.)+vec2f(0.06*t,0.));
    let cal=weaveCloud(p*vec2f(31.,14.)+1.9*rough);
    let dist=length(d)-0.51+0.17*(rough-0.5)+0.067*(cal-0.5);
    let u=(p.x-cenoteRay(p.y))/(1.+0.46*max(h,0.));
    let gate=pin(u,0.42);
    let cyan=vec3f(0.051,1.14,1.31);
    let moss=vec3f(0.31,0.89,0.088);
    let gold=vec3f(1.41,1.16,0.39);
    let sky=vec3f(1.41,1.74,1.63);
    let far=vec3f(0.027,0.026,0.143);
    let ripple=0.07*cos(p.y*10.+1.3*rough)+0.09*rough;
    let stone=dist+0.37*cal+0.58*rough;
    let rim=pin(fract(stone*3.7)-0.5,0.082);
    var c=far*(0.19+0.79*cal)+cyan*(0.077*rim+0.13*rough)*pin(dist,0.79);
    c+=moss*pin(dist,0.26)*sq(rough+0.19*cal)*(0.41+rim);
    c+=sky*pin(dist,0.081)*sq(cal);
    let trees=smoothstep(0.39,0.81,cal+0.12*rough)*pin(dist,0.29);
    let opening=mix(sky*(0.71+0.21*s.lead.z),moss,trees);
    c=mix(opening,c,smoothstep(-0.013,0.021,dist));
    // Stalactites and leaf clusters hang in front of the opening.
    let ledge=abs(p.x+0.071*sin(4.71*p.y)+0.09*s.pose.x);
    let flute=noise2(vec2f(61.*p.x+0.57*rough,1.6*p.y));
    let column=ledge+0.13*cal+0.23*rough+0.19*flute;
    let wall=column-1.43+0.54*p.y+0.17*sin(4.3*p.y+ripple);
    let shade=vec3f(0.009,0.011,0.046)*(0.29+cal);
    let mossy=mix(moss,cyan,flute)*pin(wall,0.089)*(0.07+0.27*sq(cal));
    c=mix(c,shade+mossy,smoothstep(-0.011,0.008,wall));
    let vineX=p.x+0.009*sin(6.*h+t*0.71)+0.027*sin(14.*p.x+2.*h);
    let key=floor(27.*vineX);
    let vine=seedAt(vec2f(key,4.));
    let rope=abs(fract(27.*vineX)-0.5);
    let span=0.24+0.89*sq(vine)+0.24*rough;
    let curtain=smoothstep(0.82-span,0.87-span,p.y)*smoothstep(0.32,0.59,abs(d.x));
    let leaf=pin(sin(51.*h-13.*vine+sign(fract(vineX*27.)-0.5)*0.9),0.41);
    let creeper=curtain*stroke(rope,0.016+0.28*leaf,0.117);
    c=mix(c,shade+0.21*leaf*moss*sq(cal),creeper);
    let shafts=noise2(vec2f(21.*u-0.43*t,0.37*h))+0.41*noise2(vec2f(63.*u,0.36*t));
    let chime=front(2u,vec4f(0.51*max(h,0.)),0.27,0.45,0.49*u);
    let pitch=height(127.*satur(0.53+0.97*u),0);
    let fog=weaveCloud(vec2f(p.x*3.1-0.37*t,p.y*5.3+0.22*t));
    let veil=gate*gate*smoothstep(-0.31,0.17,h)*(1.-0.86*smoothstep(0.,0.29,wall));
    let beam=mix(cyan,gold,0.24+0.23*cos(8.*u+0.37*t));
    c+=0.77*veil*(cyan*(0.17+sq(fog)*0.63)+beam*sq(shafts)*(0.29+pitch+0.53*chime));
    let spores=dust(13.*p+vec2f(0.19*t+rough,0.73*t),t);
    c+=gold*spores*(0.43+2.1*gate+1.31*s.kit.z);
    return c;
}

@fragment fn cenote(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,134u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let h=cenotePool()-p.y;
    if h<0. {return expose(q,cenoteCavern(p,t));}
    let st=vec2f(p.x,4.2*h);
    let r=length(st-vec2f(cenoteRay(cenotePool()),0.));
    let wash=front(0u,vec4f(r*0.49),0.17,0.51,0.);
    let pond=weaveCloud(vec2f(p.x*13.,135.*h-1.4*t));
    let ring=sin(r*33.-3.7*t+2.9*pond);
    let normal=(pond-0.5+0.19*ring)*(0.71+wash)*smoothstep(0.,0.18,h);
    let reflected=cenoteCavern(p+vec2f(0.19*normal,2.67*h+0.34*normal),t);
    let light=vec3f(0.017,0.67,0.83);
    let ripples=pin(ring-0.91,0.11)*(sq(pond)+wash);
    let c=reflected*(0.76+0.31*normal)+light*(0.11*pond+0.41*ripples+0.33*pin(h,0.009));
    return expose(q,c);
}
