// A procession below a sky-sized crescent. The ridge, the embroidered
// contour and the feet move through one wind-carved coordinate system.
fn caravanDune(x:f32)->f32 {
    let u=x+0.041*s.orbit.x;
    return -0.31+0.093*sin(u*2.13+0.47)+0.061*sin(u*3.91)+0.047*s.poise.y;
}
fn caravanMoon()->vec2f {
    return vec2f(0.33*sin(0.21*s.orbit.x+2.4*edition(151.)),0.31+0.061*s.poise.y);
}
fn caravanFold(x:f32,z:f32,note:f32)->Fold {
    let u=x*1.73;
    let y=caravanDune(u)-0.039-0.57*note-0.61*z;
    return Fold(vec2f(u,y+0.13*z*sin(5.*u-0.71*s.orbit.x)),0.69-0.31*z,3.91*x+2.39*z);
}
fn caravanOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    return caravanMoon()+(0.53+0.17*k+0.13*note+scatter)*vec2f(cos(a),sin(a));
}

fn caravanSilhouette(p:vec2f,phase:f32,band:f32,behind:vec3f,aa:f32)->vec3f {
    let bob=0.007*sin(2.*phase);
    let v=p-vec2f(0.,0.209+bob);
    let torso=oval(v,vec2f(0.167,0.068));
    let hump=oval(v-vec2f(-0.019,0.067),vec2f(0.073,0.091));
    let chest=oval(v-vec2f(0.107,-0.023),vec2f(0.049,0.071));
    let body=roundJoin(roundJoin(torso,hump,0.057),chest,0.021);
    let bend=vec2f(0.187,-0.014);
    let head=vec2f(0.239+0.017*sin(phase),0.159+0.017*cos(phase));
    let neck=roundJoin(taperedStroke(v,vec2f(0.091,-0.017),bend,0.059,0.031),
                       taperedStroke(v,bend,head,0.041,0.019),0.057);
    let nose=taperedStroke(v,head,head+vec2f(0.071,-0.013),0.029,0.016);
    let ear=taperedStroke(v,head,head+vec2f(-0.021,0.049),0.013,0.003);
    let tail=taperedStroke(v,vec2f(-0.131,0.023),vec2f(-0.203+0.019*sin(phase),-0.103),0.009,0.004);
    var d=min(min(body,neck),min(tail,min(nose,ear)));
    for(var i=0;i<4;i++) {
        let side=select(-1.,1.,i>=2);
        let a=phase+0.47*side+PI*f32(i%2);
        let step=0.047*cos(a);
        let hip=vec2f(0.111*side,-0.021);
        let hoof=vec2f(0.119*side+step,0.027*max(0.,-sin(a))-0.21-bob);
        let knee=mix(hip,hoof,0.53)+vec2f(0.017*side-0.011+0.019*sin(a),0.);
        let shin=taperedStroke(v,knee,hoof,0.011,0.007);
        let thigh=taperedStroke(v,hip,knee,0.041,0.011);
        let foot=oval(v-hoof-vec2f(0.009,0.),vec2f(0.019,0.009));
        d=min(d,min(thigh,min(shin,foot)));
    }
    let ink=vec3f(0.013,0.007,0.053);
    let amber=vec3f(1.73,0.57,0.091);
    let dye=vec3f(0.69,0.037,0.17);
    let drape=abs(v.x+0.023);
    let zigzag=cos(v.x*51.)*0.013;
    let warp=pin(v.y+0.031-zigzag,0.004)+0.71*pin(v.y-0.039+zigzag,0.003);
    let cloth=stroke(drape,0.077,aa)*smoothstep(-0.061,-0.037,v.y);
    let fringe=pin(v.y+0.029,0.021)*sq(cos(191.*v.x));
    let pack=(amber*(0.17+0.37*band)*(0.51*warp+fringe)+0.17*dye)*cloth;
    let rim=amber*0.19*pin(d,0.003);
    let bell=length(v-bend-vec2f(0.,-0.061));
    return mix(ink+pack,behind,smoothstep(-aa,aa,d))+rim+amber*(0.39+band)*pin(bell,0.009);
}
@fragment fn caravan(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,146u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let moon=p-caravanMoon();
    let r=length(moon);
    let angle=atan2(moon.y,moon.x);
    let n=vec2f(1.37*p.x+0.071*t,4.3*p.y);
    let haze=weaveCloud(n);
    let cloud=weaveCloud(n*3.7+1.7*haze);
    let gold=vec3f(1.81,0.93,0.21);
    let flame=vec3f(1.51,0.21,0.017);
    let purple=vec3f(0.29,0.019,0.31);
    let ink=vec3f(0.013,0.007,0.059);
    let light=front(0u,vec4f(0.47*r),0.23,0.57,0.);
    let sunset=pin(p.y+0.13,0.31);
    let stars=dust(21.*turn(moon,0.031*t),t);
    var c=mix(ink,purple,0.27+sq(haze))+flame*sunset*(0.23+0.43*cloud);
    c+=gold*stars*(1.17+0.79*s.kit.z)+flame*(0.13+haze)*pin(r-0.49,0.19);
    let shift=vec2f(0.21*sin(0.31*t)-0.091,0.17+0.071*s.poise.z);
    let occult=length(moon-shift)-0.47;
    let crescent=max(r-0.51,-occult);
    let ray=0.5+0.5*cos(51.*angle-0.47*t);
    let halo=pin(r-0.57,0.009)*ray+0.31*pin(r-0.631,0.004);
    let pearl=vec3f(1.79,1.43,0.71);
    let day=mix(gold,pearl,sq(haze)+0.19*cloud);
    c=mix(c,day,smoothstep(-0.006,0.003,-crescent));
    c+=gold*(0.31+0.31*light)*halo+pearl*pin(crescent,0.011);
    for(var i=0;i<3;i++) {
        let z=f32(i);
        let u=p.x+t*(0.021+0.007*z)+z*4.31;
        let h=-0.079-0.093*z+0.13*sin(1.91*u)+0.053*cos(4.77*u+z);
        let d=p.y-h;
        let color=mix(purple,flame,(0.11+0.31*cloud)*(1.-0.31*z));
        let bank=color+flame*pin(d,0.049)*(0.31+0.17*haze);
        c=mix(bank,c,smoothstep(-0.006,0.003,d));
    }
    let level=p.y-caravanDune(p.x);
    if level> -0.037 && level<0.41 {
        let lane=(p.x-0.061*t)/0.537;
        let id=floor(lane);
        let key=seedAt(vec2f(id,41.));
        let size=0.51+0.17*key;
        let along=0.537*(fract(lane)-0.5)-0.071*(key-0.27);
        // The back stays almost level. Only the feet conform to the slope.
        let slope=caravanDune(p.x-along)-caravanDune(p.x);
        let up=level-0.57*slope*smoothstep(0.,0.137,level);
        let uv=vec2f(along,up)/size;
        let step=2.91*t+0.41*sin(TAU*fract(s.wheel.y/4.))+13.7*key;
        let band=height(key*127.,0);
        c=caravanSilhouette(uv,step,band,c,fieldPixel()/size);
    }
    let wind=vec2f(p.x+0.17*t,p.y+0.139*sin(2.1*p.x+0.37*t));
    let grit=weaveCloud(wind*vec2f(5.1,41.7));
    let sand=pin(level,0.071)*sq(grit);
    let ridge=ink+purple*(0.11+0.17*haze)+flame*sand*0.51;
    let edge=gold*pin(level,0.006)*(0.39+0.27*light);
    c=mix(ridge,c,smoothstep(-0.006,0.003,level))+edge;
    let near=p.y+0.77+0.31*cos(2.47*p.x-0.27*t)-0.047*grit;
    let close=ink*(0.31+0.71*grit)+flame*pin(near,0.013)*(0.11+0.37*grit);
    c=mix(close,c,smoothstep(-0.009,0.003,near));
    c+=gold*pin(level-0.039,0.17)*dust(wind*21.,t);
    return expose(q,c);
}
