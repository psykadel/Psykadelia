// Synapse • a pair of nerve cells exchanges impulses through a living
// braid. The left and right arbors conduct their own percussion arrivals.
struct Nerve { l:vec2f, r:vec2f, swing:f32, tilt:f32, arc:f32, spin:f32 }
fn nervePair()->Nerve{
    let t=s.orbit.x;
    let bias=2.39996*edition(41.);
    let swing=TAU*fract(s.wheel.z/4.)+bias;
    let spin=TAU*fract(s.wheel.x/32.);
    let tilt=0.37*sin(0.29*t+bias)+0.171*sin(swing)+0.11*s.pose.z;
    let radius=0.691+0.13*cos(0.419*t)+0.077*s.chapter.w;
    // The shared camera already pans with the stereo field. Let
    // lateral energy travel through the branches without dragging
    // the whole particle field across the listener a second time.
    let offset=0.011*s.stereo.x;
    let l=turn(vec2f(-radius+offset,0.089*cos(swing)),tilt);
    let r=turn(vec2f(radius+offset,0.117*sin(swing+0.49)),tilt);
    let curve=0.187+0.091*sin(swing+2.71)+0.056*s.poise.z;
    return Nerve(l,r,swing,tilt,curve,spin);
}
fn nerveAlong(h:Nerve,x:f32,z:f32,note:f32)->vec3f{
    let u=0.5+0.5*x;
    let t=s.orbit.x;
    let axis=h.r-h.l;
    let up=normalize(vec2f(-axis.y,axis.x));
    let home=h.l+axis*u;
    let curve=sin(PI*u);
    let core=cos(3.3*x+h.swing);
    let swell=sin(6.7*x-0.73*t+2.71*z);
    let sense=cos(4.3*x+h.spin+1.19*z);
    let twist=sin(8.31*x-0.813*t+3.19*z+core);
    let bend=0.117*sin(3.74*x+0.3*t)+0.431*note*twist;
    let ripple=0.073*note*sin(21.*x+0.917*t);
    let arc=h.arc*swell+0.29*note*sense+0.21*z*twist;
    let radial=curve*(arc+bend+ripple);
    let along=0.087*twist*curve+0.037*z+0.139*note*curve*core;
    let pulse=radialWake(abs(x)*0.711);
    let point=home+up*radial*(1.+0.51*pulse+0.121*s.kit.x)+axis*along;
    return vec3f(point,curve*core);
}
fn synapseFold(x:f32,z:f32,note:f32)->Fold{
    let h=nervePair();
    let p=nerveAlong(h,x,z,note);
    let hue=3.13*x+4.09*z-h.spin+0.13*s.orbit.x;
    let gain=(0.681+0.39*smoothstep(-1.,1.,p.z))*(1.-smoothstep(0.84,0.999,abs(x)));
    return Fold(p.xy,gain,hue);
}
fn synapseOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let h=nervePair();
    let a=TAU*u;
    let cell=mix(h.l,h.r,0.5-0.5*cos(a));
    let r=0.079+0.517*k+0.091*note+scatter;
    let spirit=vec2f(-cos(a),sin(a)+0.291*cos(7.*a+2.*k+h.spin));
    return cell+turn(spirit,h.tilt)*r;
}
fn nervePulse(side:f32,channel:u32,x:f32)->f32{
    let age=s.marks[channel*2u];
    let power=s.marks[channel*2u+1u];
    let pan=s.side[channel];
    let flight=0.419-0.061*f32(channel);
    let reach=age/flight;
    let pulse=vec4f(1.)/(1.+161.*(reach-x)*(reach-x));
    let fade=1.-smoothstep(vec4f(0.86),vec4f(1.19),reach);
    return dot(pulse*power*fade,vec4f(1.)+side*0.831*pan);
}
fn nerveTint(side:f32)->vec3f{
    return select(vec3f(0.019,0.747,1.413),vec3f(1.611,0.063,0.279),side>0.);
}
fn axonDust(v:u32,id:u32)->Gem{
    let t=s.orbit.x;
    let h=nervePair();
    let side=select(-1.,1.,id%2u!=0u);
    let origin=select(h.l,h.r,side>0.);
    let a=random(id+51u);
    let b=random(id+1043u);
    let c=random(id+22071u);
    let d=random(id+34039u);
    let e=random(id+13241u);
    let f=random(id+531437u);
    let branch=(id/2u)%9u;
    let k=f32(branch);
    let drift=0.21*sin(0.381*t+side*2.419+k*3.1);
    let theta=(k-4.)*0.463+h.tilt*side+drift;
    let lane=floor(13.*b);
    let wave=fract(a+0.13*t+0.061*s.pose.y);
    let tip=id>54109u;
    let cable=id<10752u;
    let u=select(0.13+0.91*a,0.371+0.629*wave,tip);
    let frequency=127.*(0.043+0.911*k/8.);
    let strength=height(frequency,0);
    let pulse=nervePulse(side,branch%3u,u);
    let amp=0.21+0.37*cos(4.713*k+0.471*t);
    let bend=0.23*sin(8.341*u-0.491*t+1.71*k);
    let curl=0.061*sin(19.*u+t*0.531+1.371*k);
    let r=u*(1.079+amp*0.33)+0.027*pulse;
    let air=sin(2.173*lane+1.473*k);
    let stub=0.37+0.177*air;
    let fork=smoothstep(stub,stub+0.287,u)*air;
    let impulse=0.137*fork+0.051*sin(8.7*u+t+0.817*lane)*u;
    let bud=theta+bend+curl+impulse+0.231*fork;
    let ray=vec2f(side*cos(bud),sin(bud));
    let local=vec2f(cos(TAU*c),sin(TAU*c));
    let haze=0.003+0.009*sq(d)+0.017*pulse;
    let scatter=local*sqrt(e)*haze+ray*0.073*air*u;
    let pos=origin+ray*r+scatter;
    let shade=cos(k*3.13+2.71*e+0.73*t);
    let z=r*shade;
    let selectColor=nerveTint(side);
    let secondary=vec3f(0.379,0.047,1.69);
    let gold=vec3f(1.971,0.593,0.053);
    let star=pow(f,11.);
    let shine=pow(e,31.);
    let tone=mix(secondary,selectColor,satur(0.61+0.31*shade+0.191*strength));
    let fire=mix(tone,gold,satur(pulse*0.541+0.13*shine+0.19*star));
    let balance=1.+0.37*side*s.stereo.x;
    let light=balance*(0.143+0.239*strength+0.531*pulse+0.33*shine)*(0.61+0.37*star);
    let size=2.731+2.391*shine+0.71*star+0.691*pulse;
    let fade=(1.-smoothstep(0.849,1.073,u))*smoothstep(0.117,0.331,u)*(0.93+1.491*smoothstep(0.281,0.651,u));
    if cable{
        let x=(1.-wave)*side;
        let bridge=nerveAlong(h,x,b,0.217*height(abs(x)*127.,0));
        let bead=nervePulse(side,branch%3u,wave);
        let halo=0.037+0.071*star;
        let point=bridge+vec3f(scatter+local*halo*d,0.);
        let gain=0.71+3.71*bead;
        let release=smoothstep(0.,0.091,wave)*(1.-smoothstep(0.79,1.,wave));
        return cloudLight(v,point,fire,size*1.13,light*gain*release*worldWeight(41.));
    }
    let timeFade=select(1.,smoothstep(0.,0.11,wave)*(1.-smoothstep(0.871,1.,wave)),tip);
    return cloudLight(v,vec3f(pos,z),fire,size,light*fade*timeFade*worldWeight(41.));
}
fn soma(p:vec2f,side:f32,t:f32,band:f32,base:vec3f)->vec3f{
    let r=length(p);
    if r>0.719{return base;}
    let a=atan2(p.y,p.x);
    let flow=vec2f(-t*0.137,t*0.119);
    let haze=weaveCloud(p*8.71+flow);
    let surface=noise2(22.19*p-haze+1.31*flow);
    let energy=nervePulse(side,0u,0.09)+0.41*nervePulse(side,1u,0.111);
    let size=0.173+0.029*s.chapter.w+0.029*energy;
    let rays=sin(2.*a+0.171*t+1.71*haze+0.917*side);
    let current=sin(7.*a+0.317*t+2.691*haze+1.31*side);
    let pulse=0.37*surface+0.63*haze;
    let flange=0.157*pin(rays,0.31)+0.069*pin(current,0.19);
    let wall=size*(0.51+0.873*pulse)+flange;
    let d=r-wall;
    let ring=pin(d,0.0071)+0.37*pin(d+0.027,0.0037);
    let halo=pin(d,0.131);
    let frost=pin(abs(rays)+0.21*surface,0.19)*pin(d-0.091,0.141);
    let lace=pin(sin(27.*pulse+7.91*d-0.49*t),0.127);
    let deep=nerveTint(side);
    let gold=vec3f(1.913,0.741,0.131);
    let ivory=vec3f(1.53,1.27,1.01);
    let dye=mix(deep,vec3f(0.319,0.017,1.177),pulse);
    let detail=dye*(0.031+0.17*sq(pulse)+0.37*lace+0.131*frost);
    let n=turn(p,0.24*t*side)+vec2f(0.031,-0.011);
    let curl=atan2(n.y,n.x);
    let v=length(n)+0.005*sin(curl*5.+t*0.371)+0.024*(haze-0.5);
    let skin=pin(v-0.079,0.0029)+0.391*pin(v-0.093,0.0047);
    let disk=pin(v-0.068,0.012);
    let cell=pin(v,size*0.143);
    let fire=gold*(skin*0.53+disk*0.117+cell*(0.761+0.413*energy+0.71*band))+ivory*sq(cell)*0.73;
    let vein=gold*0.17*ring+deep*(0.31*ring+0.431*frost+0.087*halo);
    let border=1.-smoothstep(0.391,0.713,r);
    let enamel=mix(base,detail,1.-smoothstep(-0.017,0.039,d));
    return enamel+border*(fire+vein)*(1.+0.317*side*s.stereo.x);
}
fn nerveDepth(q:vec2f,t:f32)->vec3f{
    let id=floor(q);
    let k=seedAt(id);
    let p=fract(q)-0.5+0.21*(fract(k*vec2f(11.379,19.147))-0.5);
    let n=p+0.091*vec2f(cos(17.7*k+0.31*t),sin(2.971*k-0.31*t));
    let r=length(n);
    let a=atan2(n.y,n.x);
    let d=r-(0.017+0.047*k)-0.017*sin(3.*a+0.21*t);
    let glow=pin(r,0.177);
    let tendril=pin(cos(7.*a+3.*r+0.71*k),0.219);
    let ion=0.31*glow+0.21*tendril*glow+0.49*pin(d,0.041);
    let border=1.-smoothstep(0.193,0.311,r);
    let color=mix(vec3f(0.013,0.71,1.317),vec3f(1.23,0.013,0.317),k);
    return color*border*ion*(0.217+0.581*k);
}
@fragment fn synapse(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,36u);
    if q.gain<=0.{return vec4f(0.);}
    let h=nervePair();
    let t=s.orbit.x;
    let p=q.p;
    let shift=t*vec2f(0.041,0.089);
    let cloud=weaveCloud(p*2.17+shift);
    let flow=vec2f(0.093*t,-0.071*t);
    let web=vec2f(noise2(p*2.91+flow),noise2(p*3.11+11.97-flow));
    let plane=p*1.71+0.431*web-0.19;
    let leaf=noise2(3.1*plane+2.31*cloud);
    let knot=abs(fract(2.*plane+shift)-0.5);
    let paths=min(knot.x,knot.y);
    let tissue=0.63*pin(paths,0.021)+0.119*pin(paths-0.071,0.013);
    let field=nerveDepth(1.31*plane+shift,t);
    let neons=mix(vec3f(0.017,0.497,1.417),vec3f(1.391,0.061,0.113),0.5+0.471*sin(2.*p.x+0.37*t));
    let net=neons*(0.13*tissue*sq(leaf)+0.041*pin(leaf-0.51,0.077)*tissue);
    let dots=dust(9.1*p+shift,t);
    let mist=vec3f(0.041,0.013,0.151)*sq(0.27+cloud);
    let sky=mist+net+0.183*field+vec3f(0.743,0.371,1.31)*dots;
    let l=soma(p-h.l,-1.,t,q.band,sky);
    return expose(q,soma(p-h.r,1.,t,q.band,l));
}
