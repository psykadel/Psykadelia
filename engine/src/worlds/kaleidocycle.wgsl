// A ring of eight regular tetrahedra. The joining edges of each pair
// stay coincident as the opposite hinges turn through the centre.
fn kaleidocyclePhase()->f32 {
    return TAU*s.wheel.y/24.+0.17*s.lead.x+0.71*edition(223.);
}
fn kaleidocycleFold(x:f32,z:f32,note:f32)->Fold {
    let phase=kaleidocyclePhase();
    let a=PI*(0.91*x-0.5)+0.19*sin(phase);
    let edge=0.073*cos(4.*a-2.*phase);
    let r=1.03+0.61*z+edge+0.31*note;
    return Fold(vec2f(1.19*cos(a),sin(a))*r,0.41+0.43*z,2.97*x+1.73*z);
}
fn kaleidocycleOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u+0.5*kaleidocyclePhase();
    let r=0.93+0.17*k+0.21*note+scatter;
    return vec2f(cos(a),sin(a))*r;
}

fn kaleidocycleTurn(j:Joint,i:u32)->Joint {
    // Construct one quadrant. Two successive axes are perpendicular
    // and their common normal has unit length. Rotating by 90 degrees
    // after every second cell closes the chain without iterative IK.
    let phase=kaleidocyclePhase();
    let first=vec3f(cos(phase),0.,sin(phase));
    let middle=normalize(vec3f(-first.z,-first.z,first.x));
    let step1=cross(middle,first);
    let radius=step1.y-step1.x;
    let ring=vec3f(radius,0.,-0.5*step1.z);
    let joint=vec3f(step1.y,step1.y,-ring.z);
    let odd=i%2u==1u;
    let a=select(ring,joint,odd);
    let b=select(joint,ring.yxz,odd);
    let x=select(first,middle,odd);
    let y=b-a;
    let basis=mat3x3f(x,y,cross(x,y));
    let t=s.orbit.x;
    let twist=0.5*PI*f32(i/2u)+0.191*t+0.19*s.pose.x;
    let pitch=0.39*cos(0.37*t+1.71);
    let yaw=0.43*sin(0.27*t+0.79*edition(223.));
    let u=(f32(i)+0.5)/8.;
    let bass=front(0u,vec4f(0.39*u),0.29,0.47,2.*u-1.);
    let level=height(127.*u,0);
    var v=j;
    let size=0.493+0.029*s.view.w;
    v.p=size*(0.5*(a+b)+basis*j.p);
    v.n=basis*j.n;
    v.glow=0.47*bass+0.57*level;
    return rotateJoint(rotateJoint(v,vec3f(0.,0.,twist)),vec3f(pitch,yaw,0.));
}
fn kaleidocycleColor(x:CarvedCorner,n:vec3f,r:vec3f,rim:f32)->vec3f {
    let dark=vec3f(0.004,0.007,0.019);
    let gold=vec3f(1.57,0.79,0.117);
    let ivory=vec3f(1.49,1.39,1.21);
    let opal=vec3f(0.037,0.791,0.731);
    let coral=vec3f(1.17,0.047,0.081);
    let violet=vec3f(0.47,0.071,1.13);
    let blue=vec3f(0.039,0.19,1.13);
    let t=s.orbit.x;
    let strip=pin(r.y+0.53*r.x-0.31,0.087);
    let low=pin(r.y+0.59,0.181);
    let glint=pin(r.x+0.173*r.y+0.43,0.051);
    let strip2=pin(abs(r.x)-0.89,0.073);
    let key=satur(dot(n,vec3f(-0.37,0.57,0.51))+0.391);
    let light=ivory*(0.91*strip+0.71*glint)+opal*strip2+coral*low;
    let sky=0.5+0.5*r.y;
    let chrome=light+ivory*(0.17*key+0.39*sq(sky))+0.43*blue*rim;
    if x.finish==0u {return dark+0.19*chrome;}
    if x.finish==6u {return chrome+0.37*ivory*x.aura;}
    if x.finish==1u {return (0.093+0.37*key+0.57*chrome)*gold;}
    let p=x.local;
    let a=select(vec2f(p.x,0.8165*p.y+0.57735*abs(p.z)),
                 vec2f(p.z,-0.8165*p.y+0.57735*abs(p.x)),abs(p.x)>abs(p.z)-1.414214*p.y);
    let peak=length(a);
    let edge=max(-a.y,0.866025*abs(a.x)+0.5*a.y);
    let frequency=13.71+1.79*cos(0.39*t+x.air);
    let layer=edge*frequency-2.*s.wheel.y/12.-0.17*x.air;
    let d=abs(fract(layer)-0.5);
    let softness=length(vec2f(dpdx(layer),dpdy(layer)));
    let strokeWidth=0.061+0.41*softness;
    let line=pin(d,strokeWidth)*0.061/strokeWidth;
    let aura=x.aura;
    let luster=0.5+0.5*cos(31.71*peak+5.37*r.z+1.77*t);
    let fire=select(violet,opal,x.finish==3u);
    let tint=select(select(fire,blue,x.finish==8u),coral,x.finish==7u);
    let shine=pin(edge-0.29,0.019)+pin(edge-0.131,0.037);
    let base=mix(tint,opal,0.27*luster)*(0.031+0.073*key+0.21*sq(sky));
    let rays=(tint+0.37*ivory)*line*(0.57+0.49*aura+0.17*shine);
    let spark=pin(peak,0.057)*(1.+aura+0.79*s.kit.z);
    return dark+base+rays+0.17*light+0.23*rim*tint+spark*ivory;
}

@fragment fn kaleidocycle(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,218u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let pan=tanh(p.x);
    let d=length(p);
    let hit=front(0u,vec4f(0.53*d),0.29,0.39,pan);
    let clap=front(2u,vec4f(0.41*abs(p.x)),0.33,0.39,pan);
    let wash=front(4u,vec4f(0.31*abs(p.y)),0.27,0.311,pan);
    let key=height(127.*(0.5+0.43*pan),0);
    let ink=vec3f(0.003,0.007,0.021);
    let lilac=vec3f(0.39,0.031,0.71);
    let rose=vec3f(1.27,0.071,0.183);
    let green=vec3f(0.037,1.19,0.691);
    let pale=vec3f(1.57,1.47,1.19);
    let v=abs(turn(p,0.173*t+0.13*s.pose.z));
    let st=vec2f(max(v.x,v.y),min(v.x,v.y));
    let warp=weaveCloud(3.71*st-0.173*t);
    let beam=pin(st.y+0.057*warp-0.291*st.x,0.093+0.11*d);
    let velvet=weaveCloud(vec2f(4.73,11.71)*st+2.71*warp+0.31*t);
    let fringe=pin(velvet-0.67,0.037);
    let air=0.029+0.29*sq(velvet)+0.19*fringe;
    let power=0.61+0.41*hit+0.27*clap+0.41*key;
    var c=ink+mix(lilac,rose,warp)*air*power;
    c+=green*beam*(0.31*air+0.23*hit)*pin(d-0.97,0.47);
    let star=pin(d,0.127+0.107*hit);
    c+=green*star*(0.47+0.31*clap)+pale*sq(star);
    c+=pale*(0.51+0.57*wash)*dust(13.71*p+0.17*t,t);
    return expose(q,inlay(p,218u,c));
}
