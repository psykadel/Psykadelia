// A black seadevil. Lateral-line photophores are tuned from bass at
// the jaw to treble at the tail. The lure and the gold orbit share the
// moving end of the illicium; the jaw opens with a low drum stroke.
fn blackwaterHeading()->f32 {
    return select(1.,-1.,u32(edition(150.))%2u==1u);
}
fn blackwaterTilt()->f32 {
    return 0.13*sin(s.orbit.x*0.51)+0.071*s.poise.x;
}
fn blackwaterMap(p:vec2f)->vec2f {
    return turn(p,blackwaterTilt())*vec2f(blackwaterHeading(),1.);
}
fn blackwaterTail(x:f32)->f32 {
    let t=s.orbit.x;
    return -0.079+0.057*sin(0.73*t)+0.21*sq(min(x,0.))*sin(1.31*t+4.71*x);
}
fn blackwaterLure()->vec2f {
    let t=s.orbit.x;
    return vec2f(0.89+0.11*cos(0.61*t)+0.091*s.poise.x,0.29+0.097*sin(0.91*t)+0.13*s.poise.y);
}
fn blackwaterFold(x:f32,z:f32,note:f32)->Fold {
    let u=0.11-0.91*x-0.29*abs(x);
    let y=blackwaterTail(u)+0.47*pin(u,0.49)+0.57*note;
    let p=vec2f(u-0.31*z,y+z*(0.19+0.39*sin(4.*u-2.71*z-0.57*s.orbit.x)));
    return Fold(blackwaterMap(p),0.43-0.27*z,4.61*x+1.7*z);
}
fn blackwaterOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    let r=0.073+0.13*k+0.071*note+scatter;
    return blackwaterMap(blackwaterLure()+r*vec2f(cos(a),sin(a)));
}

fn blackwaterTeeth(p:vec2f,lengthJaw:f32,side:f32,aa:f32)->f32 {
    let u=p.x/lengthJaw;
    let index=floor(13.*u+2.91*p.y);
    let seed=seedAt(vec2f(index,side));
    let h=0.029+u*(0.061+0.17*seed);
    let v=p.y/h;
    let x=abs(fract(13.*u+2.91*p.y)-0.5)*lengthJaw/13.;
    let d=max(x-0.0081*(1.-v),max(-p.y,p.y-h));
    return (1.-smoothstep(-aa,aa,d))*smoothstep(0.07,0.29,u)*(1.-smoothstep(0.87,1.,u));
}
@fragment fn blackwater(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,145u);
    if q.gain<=0. {return vec4f(0.);}
    let p=turn(q.p*vec2f(blackwaterHeading(),1.),-blackwaterTilt());
    let t=s.orbit.x;
    let aa=fieldPixel();
    let dark=vec3f(0.007,0.009,0.049);
    let blue=vec3f(0.027,0.31,0.97);
    let cyan=vec3f(0.053,1.13,1.27);
    let ice=vec3f(0.73,1.41,1.53);
    let ember=vec3f(1.73,0.37,0.021);
    let lure=blackwaterLure();
    let dist=length(p-lure);
    let fog=weaveCloud(p*2.11+vec2f(-0.23*t,0.17*t));
    let mist=weaveCloud(p*4.7+fog);
    let shafts=noise2(vec2f(9.31*(p.x+0.51*p.y)+0.37*t,0.41*p.y));
    let pool=pin(dist,0.47);
    var c=dark+blue*(0.057+0.31*pool)*sq(fog);
    c+=cyan*sq(shafts)*sq(mist)*smoothstep(-0.71,1.21,p.y);
    let motes=p*vec2f(13.,11.)+vec2f(0.41,-0.47)*t+fog;
    c+=ice*(0.21+pool)*dust(motes,t);
    let v=p-vec2f(0.,blackwaterTail(p.x));
    let body=oval(v+vec2f(0.039,0.),vec2f(0.57,0.43));
    let tail=taperedStroke(v,vec2f(-0.27,0.039),vec2f(-0.97,0.),0.24,0.041);
    let fin=v+vec2f(0.81,0.);
    let angle=atan2(fin.y,-fin.x);
    let tip=0.41+0.017*cos(angle*29.)+0.049*sin(angle*4.+1.17*t);
    let fluke=max(abs(angle)*0.37-0.19,length(fin)-tip);
    let dorsal=v.y-0.34+0.39*sq(v.x*1.49);
    let rib=0.5+0.5*cos(73.*v.x+27.*v.y+0.71*sin(19.*v.x));
    let spine=max(abs(v.x+0.37)-0.34,dorsal-0.119-(0.093+0.043*sin(21.*v.x))*sq(rib));
    let crown=max(spine,-v.y);
    let skin=min(min(fluke,crown),roundJoin(body,tail,0.16));
    let bite=0.039*s.kit.x+0.073*s.lead.w+0.029*sin(1.37*t);
    let jaw=v-vec2f(0.037,-0.13);
    let upper=turn(jaw,-0.57);
    let lower=turn(jaw,0.33+bite);
    let cavity=min(-upper.y,lower.y);
    let chin=taperedStroke(lower,vec2f(0.),vec2f(0.69,0.),0.141,0.041);
    let edge=min(max(skin,cavity),chin);
    let light=front(0u,vec4f(0.29+abs(v.x)*0.43),0.31,0.47,0.);
    let scales=weaveCloud(v*23.+1.31*mist);
    let stripe=pin(sin(47.*v.x+17.*v.y+5.*scales),0.31);
    let hide=dark+blue*sq(scales)*(0.19+0.31*stripe+pool);
    let membrane=cyan*sq(0.53+0.47*cos(angle*29.))*(0.13+0.21*scales);
    let fins=mix(membrane+dark,hide,smoothstep(-0.073,0.013,fluke));
    let lit=mix(fins,cyan*(0.11+0.21*rib)*scales,smoothstep(-0.037,0.013,dorsal));
    let glow=pin(edge,0.007)*(0.13+0.71*scales+0.31*light);
    c=mix(lit,c,smoothstep(-aa,aa,edge))+cyan*glow;
    let throat=pin(cavity,0.11)*pin(jaw.x-0.21,0.23);
    c+=ember*throat*(0.19+0.57*light);
    let fangs=blackwaterTeeth(vec2f(upper.x,-upper.y),0.55,1.,aa)
             +blackwaterTeeth(lower-vec2f(0.,0.051),0.69,-1.,aa);
    c+=ice*fangs*(0.53+0.47*scales);
    // Fanned fin rays and three gill openings. The ribs pivot at the
    // shoulder and leave the scales visible through the membrane.
    let g=v+vec2f(0.091,0.079);
    let gill=length(g*vec2f(1.,0.57)-vec2f(0.23,0.021));
    let slit=pin(gill-0.21,0.007)+pin(gill-0.243,0.005)+pin(gill-0.28,0.003);
    c+=cyan*slit*0.41*pin(g.y,0.131)*(1.-smoothstep(-0.047,0.139,g.x));
    let web=turn(g,-0.47-0.21*sin(t*1.73));
    let theta=atan2(web.y,-web.x);
    let ribbing=0.5+0.5*cos(41.*theta-4.71*length(web));
    let flap=0.31+0.051*sin(3.71*theta)+0.019*ribbing;
    let edgeFin=max(length(web)-flap,0.29*(abs(theta)-0.47));
    let finInk=blue*0.19+cyan*(0.31*sq(ribbing)+0.47*pin(edgeFin,0.004));
    c=mix(c,finInk+0.29*c,(1.-smoothstep(-aa,aa,edgeFin))*smoothstep(0.,0.06,length(web)));
    let iris=v-vec2f(0.201,0.193);
    let pupil=length(iris);
    let fire=0.57+0.47*cos(29.*atan2(iris.y,iris.x)+1.39*t);
    c=mix(dark,c,smoothstep(0.079,0.097,pupil));
    c+=ember*pin(pupil-0.061,0.007)*(0.29+fire+light);
    c=mix(dark,c,smoothstep(0.041,0.049,pupil));
    c+=ice*pin(length(iris-vec2f(0.031,0.031)),0.009);
    let u=satur(-v.x/0.91);
    let node=length(vec2f((fract(13.*u)-0.5)*0.071,v.y-0.031-0.033*sin(u*7.)));
    let band=height(127.*u,0);
    c+=cyan*pin(node,0.009)*(0.69+1.71*band)*smoothstep(0.,0.11,u)*(1.-smoothstep(0.91,1.,u));
    let k=satur((p.x-0.057)/(lure.x-0.057));
    let hook=mix(blackwaterTail(0.)+0.37,lure.y,k)+1.47*k*(1.-k);
    let rod=max(abs(p.y-hook)*0.57,max(0.057-p.x,p.x-lure.x));
    c+=cyan*pin(rod,0.007)*(0.19+0.81*k);
    let flash=front(4u,vec4f(0.89*dist),0.19,0.23,0.);
    let shine=pin(dist,0.081)*(0.67+0.71*s.lead.z+0.47*flash);
    c+=cyan*shine+ice*pin(dist,0.041)*(1.+flash)+ember*pin(dist-0.051,0.011);
    return expose(q,c);
}
