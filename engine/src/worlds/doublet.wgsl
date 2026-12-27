// A plate of Iceland spar turns over a compass card. In the crystal
// the ordinary image remains stationary. Its extraordinary twin
// walks around it as the plate turns. Polarisation exchanges the
// brightness of the two images without rotating the card itself.
fn doubletAngle()->f32 {
    return 0.31*s.orbit.x+0.91*edition(215.)+0.071*s.pose.x;
}
fn doubletFacet(v:vec2f)->vec2f {
    return vec2f(v.x+0.31*v.y,v.y);
}
fn doubletCorner(a:f32)->vec2f {
    let d=vec2f(cos(a),sin(a));
    return doubletFacet(d/max(abs(d.x),abs(d.y))*vec2f(0.79,0.61));
}
fn doubletFold(x:f32,z:f32,note:f32)->Fold {
    let v=doubletCorner(PI*x);
    let r=1.+0.31*note+0.63*z;
    return Fold(turn(r*v,doubletAngle()),0.61-0.41*z,2.41*x+3.71*z);
}
fn doubletOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    let r=0.87+0.31*k+0.23*note+scatter;
    return doubletCorner(a)*r;
}

fn doubletCard(p:vec2f,t:f32,aa:f32,accent:f32)->vec3f {
    let ink=vec3f(0.001,0.004,0.017);
    let indigo=vec3f(0.019,0.061,0.131);
    let steel=vec3f(0.091,0.49,0.81);
    let red=vec3f(1.31,0.073,0.041);
    let copper=vec3f(1.31,0.49,0.091);
    let brass=vec3f(1.49,1.09,0.49);
    let r=length(p);
    let a=atan2(p.y,p.x);
    let star=(a+PI*0.5)*16./TAU;
    let ray=floor(star+0.5);
    let angle=(fract(star+0.5)-0.5)*TAU/16.;
    let v=r*vec2f(cos(angle),sin(angle));
    let major=fract(ray*0.5)<0.29;
    let cardinal=fract(ray*0.25)<0.19;
    let aim=0.291+0.119*f32(major)+0.083*f32(cardinal);
    let starWidth=select(0.037,0.071,major);
    let width=starWidth*(1.-v.x/aim);
    let edge=abs(v.y)-width;
    let needle=pin(edge,0.003+aa*0.43);
    let side=0.5+0.5*sin(3.*a);
    let light=mix(copper,brass,side);
    let enamel=select(steel,red,cardinal);
    let fill=mix(enamel,brass,smoothstep(-aa,aa,v.y));
    let rift=pin(v.y,0.009);
    let center=pin(r,0.029)+pin(r-0.071,0.013);
    let dial=pin(r-0.531,0.007)+pin(r-0.619,0.011)+pin(r-0.773,0.005);
    let mark=abs(fract(144.*a/TAU)-0.5);
    let height=0.011+0.023*sq(0.5+0.5*cos(16.*a));
    let tick=stroke(r-0.571,height,0.009)*stroke(mark,0.047,0.057+aa*17.);
    let tip=max(abs(v.x-0.691)*0.71+abs(v.y)-0.033,0.657-r);
    let jewel=1.-smoothstep(-aa,aa,tip);
    let roll=pin(r-0.689,0.047);
    let flare=pin(sin(8.*a)*r,0.003)*smoothstep(0.79,0.87,r);
    let veins=pin(sin(24.*a)*r,0.009)*roll;
    let onyx=ink+indigo*(0.31+0.093*cos(23.31*r));
    var c=onyx+light*(0.37*dial+tick+0.29*veins+0.17*flare);
    c+=enamel*jewel*(0.31+accent);
    if r<0.519 {
        let point=fill*(0.29+0.21*rift+0.31*accent);
        c=mix(point,c,smoothstep(-aa,aa,edge));
        c+=brass*needle*0.37;
        let axis=ink+brass*center*(0.51+accent);
        c=mix(axis,c,smoothstep(0.073,0.083,r));
    }
    let wind=turn(p,0.11*sin(0.31*t));
    let arc=pin(length(wind-vec2f(0.47,0.31))-1.41,0.004);
    c+=steel*arc*(0.29+0.23*accent);
    return c;
}

@fragment fn doublet(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,210u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let aa=fieldPixel();
    let t=s.orbit.x;
    let a=doubletAngle();
    let cyan=vec3f(0.053,0.71,1.13);
    let pearl=vec3f(1.71,1.71,1.43);
    let lilac=vec3f(0.491,0.173,1.13);
    let ink=vec3f(0.003,0.019,0.039);
    let pan=tanh(p.x*1.57);
    let hit=front(0u,vec4f(0.57*length(p)),0.29,0.43,pan);
    let snap=front(2u,vec4f(0.63*abs(p.y)),0.23,0.31,pan);
    let high=front(4u,vec4f(0.59*abs(p.x)),0.19,0.29,pan);
    let note=height(127.*satur(0.11+0.57*length(p)),0);
    let weight=0.51*hit+0.37*high+0.31*note;
    let plain=doubletCard(p,t,aa,weight);
    let v=turn(p,-a);
    let u=vec2f(v.x-0.31*v.y,v.y);
    let span=vec2f(0.79,0.61);
    let d=abs(u)-span;
    let top=max(d.x,d.y);
    let offset=vec2f(0.093,-0.127);
    let z=abs(u-offset)-span;
    let foot=max(z.x,z.y);
    let both=min(top,foot);
    let wall=pin(top,0.073);
    let colour=mix(cyan,lilac,0.5+0.5*cos(1.31*t+4.71*v.x));
    let stone=weaveCloud(13.71*u);
    let film=weaveCloud(vec2f(7.13*u.x,79.*u.y)+stone*0.47);
    var c=plain*(0.31+0.71*stone);
    let shadow=pin(foot,0.131)*(0.61-0.31*s.pose.x);
    c*=1.-shadow;
    if both<aa {
        let shear=turn(vec2f(0.191+0.043*s.pose.z,0.027),a);
        let shift=doubletCard(p-shear,t,aa,0.57*snap+0.47*note);
        let glow=0.49+0.31*cos(2.*a);
        let ordinary=plain*vec3f(0.39,1.17,1.61);
        let other=shift*vec3f(2.17,0.61,1.31);
        let split=mix(ordinary,other,glow);
        let fleck=smoothstep(0.59,0.89,film)*stone;
        let stria=0.13*film+0.51*fleck+0.27*wall;
        let beam=pin(u.x-0.21*u.y-0.59*sin(a),0.113);
        let face=split+colour*stria*(0.41+high)+pearl*beam*0.13;
        let extra=pin(top-0.041,0.011)+pin(foot+0.017,0.007);
        let flank=ink+colour*(stria+0.27*extra)*(0.51+snap);
        let crystal=mix(face,flank,smoothstep(-aa,aa,top));
        c=mix(crystal,c,smoothstep(-aa,aa,both));
    }
    let glint=pin(top,0.007)+0.31*pin(foot,0.004);
    c+=pearl*glint*sq(stone)*(0.73+0.67*high);
    c+=colour*wall*film*(0.23+0.47*snap);
    return expose(q,c);
}
