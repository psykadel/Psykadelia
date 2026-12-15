// Draco • an illuminated river guardian. One channel runs down the crest,
// the other spirals off the snout. The breath gathers around a floating pearl.
struct Wyrm { roll:f32, yaw:f32, rise:f32, flex:f32, tail:f32, head:vec2f, jewel:vec2f }
fn riverDragon()->Wyrm{
    let t=s.orbit.x;
    let pulse=TAU*fract(s.wheel.y/8.);
    let poseY=0.065*sin(pulse)+0.043*s.poise.y;
    let yaw=0.11*sin(0.741*t)+0.107*s.poise.x+0.079*s.pose.y;
    let rise=0.059*cos(0.47*t)+0.074*s.chapter.w;
    let flex=0.084*sin(pulse+2.67)+0.041*s.pose.z;
    let tail=0.124*cos(pulse-1.52)+0.093*sin(0.717*t);
    let tilt=0.081*cos(0.37*t)+0.046*s.pose.x;
    let head=vec2f(-0.067+0.047*sin(0.47*t),0.147+poseY);
    let jewel=vec2f(0.954+0.053*cos(0.52*t),0.178+0.153*sin(0.713*t)+0.097*s.poise.z);
    return Wyrm(tilt,yaw,rise,flex,tail,head,jewel);
}
fn serpent(u:f32,f:Wyrm)->vec2f{
    let high=vec2f(-0.983+0.47*f.flex,0.263+f.rise);
    let deep=vec2f(-0.371,-0.384+f.flex);
    let back=vec2f(0.695,-0.616+0.76*f.tail);
    let k=u*4.;
    if k<1.{
        return bezierTrail(f.head,f.head+vec2f(-0.337,0.183),high+vec2f(0.21,0.381),high,k);
    }
    if k<2.{
        return bezierTrail(high,high-vec2f(0.21,0.381),deep-vec2f(0.39,0.08),deep,k-1.);
    }
    if k<3.{
        return bezierTrail(deep,deep+vec2f(0.39,0.08),back-vec2f(0.317,-0.021),back,k-2.);
    }
    return bezierTrail(back,back+vec2f(0.317,-0.021),vec2f(1.331,-0.41),vec2f(1.423,0.171+f.tail),k-3.);
}
fn dracoWidth(u:f32)->f32{
    return max(0.007,0.193*(1.-pow(u,1.63))+0.029*sin(PI*u));
}
fn dracoFold(x:f32,z:f32,note:f32)->Fold{
    let f=riverDragon();
    let t=s.orbit.x;
    let u=abs(x);
    let k=cos(15.67*u+2.11*z-0.79*t);
    let origin=f.head+vec2f(0.,dracoWidth(0.));
    var p=origin;
    if x<0.{
        let tangent=normalize(serpent(u+0.001,f)-serpent(u-0.001,f));
        let n=vec2f(tangent.y,-tangent.x);
        let ridge=dracoWidth(u)*(1.04+0.106*k)+0.517*note;
        let arc=serpent(u,f)+n*(ridge+0.081*z+0.227*z*z);
        p=mix(origin,arc,smoothstep(0.,0.061,u));
    }else{
        let phi=PI*0.82-6.81*(u-0.421)+1.81*z;
        let r=0.181+0.221*(1.-u)+0.119*z*k+0.49*note;
        let loopback=f.jewel+vec2f(cos(phi),sin(phi))*r;
        let breath=origin+turn(vec2f(1.23*u,0.19*sin(7.23*u)+(0.51*note+0.301*z)*smoothstep(0.,0.061,u)),f.yaw);
        p=mix(breath,loopback,smoothstep(0.261,0.563,u));
    }
    let weight=smoothstep(0.,0.061,u);
    p.y+=(1.-weight)*(0.461*note+0.301*z);
    return Fold(turn(p,f.roll),0.573+0.196*k+0.21*s.melody.z,2.19*x+4.41*z+1.037*k);
}
fn dracoOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let f=riverDragon();
    let a=TAU*u+0.71*s.orbit.x;
    let r=0.142+0.143*k+0.066*note+0.037*sin(3.*a+1.91*k);
    let point=f.jewel+vec2f(cos(a),sin(a))*r+vec2f(0.014*scatter,0.);
    return turn(point,f.roll);
}
struct Plumage { jade:vec3f, deep:vec3f, gilt:vec3f, fire:vec3f }
fn jadeStone()->Plumage{
    let v=0.5-0.5*cos(2.17*edition(28.));
    let jade=mix(vec3f(0.004,0.719,0.706),vec3f(0.217,0.431,1.436),v);
    let deep=mix(vec3f(0.002,0.011,0.063),vec3f(0.093,0.018,0.196),v);
    let gilt=mix(vec3f(1.434,0.341,0.029),vec3f(1.061,0.201,0.437),v);
    let fire=vec3f(1.669,0.913,0.296);
    return Plumage(jade,deep,gilt,fire);
}
fn dragonSkin(p:vec2f,band:f32,l:Plumage)->vec3f{
    let row=floor(p.y);
    let offset=fract(row*0.5);
    let tile=fract(vec2f(p.x+offset,p.y));
    let edge=tile.x-0.18-0.291*sq(tile.y*2.-1.);
    let lip=pin(edge,0.083);
    let pearl=pin(edge-0.101,0.158)*sin(tile.y*PI);
    let body=0.061+0.126*sq(cos(0.61*p.y+0.29*p.x));
    let grain=seedAt(vec2f(floor(p.x+offset),row));
    return l.deep+body*l.jade*(0.41+grain)+l.jade*pearl*(0.213+band)+l.gilt*lip*0.271;
}
fn dracoBody(p:vec2f,w:Wyrm,l:Plumage,under:vec3f)->vec3f{
    var a=w.head;
    var closest=99.;
    var across=0.;
    var u=0.;
    // Project first onto a coarse chord and then onto the spline itself.
    // The refinement keeps the scale rows smooth across the joints.
    for(var i=1;i<=20;i++){
        let b=serpent(f32(i)*0.05,w);
        let v=b-a;
        let h=satur(dot(p-a,v)/dot(v,v));
        let d=p-a-v*h;
        let d2=dot(d,d);
        if d2<closest{
            closest=d2;
            across=sign(d.x*v.y-d.y*v.x);
            u=(f32(i-1)+h)*0.05;
        }
        a=b;
    }
    // Max body radius is 0.222, halo 0.14. The outer 0.10
    // leaves ample room for curvature between the coarse chords.
    if closest>0.47*0.47 {return under;}
    for(var j=0;j<2;j++){
        let spline=serpent(u,w);
        let tangent=500.*(serpent(u+0.001,w)-serpent(u-0.001,w));
        let step=dot(p-spline,tangent)/max(0.001,dot(tangent,tangent));
        u=satur(u+clamp(step,-0.018,0.018));
        across=sign((p.x-spline.x)*tangent.y-(p.y-spline.y)*tangent.x);
    }
    let delta=p-serpent(u,w);
    closest=dot(delta,delta);
    let radius=dracoWidth(u);
    let dist=sqrt(closest);
    let rim=dist-radius;
    if rim>0.14{return under;}
    let h=dist*across/radius;
    let rib=fract(u*42.);
    let crest=pow(max(0.,sin(PI*rib)),1.21)*satur(h)*radius*0.386;
    let flame=pin(rim-crest,0.006)*l.fire*satur(h)+pin(rim,0.027)*l.gilt;
    let near=mix(under,l.gilt*0.211,0.786*(1.-smoothstep(crest,crest+0.009,rim)));
    let tendril=pin(rim-0.51*crest,0.0041)*l.gilt*satur(h);
    let outColor=near+0.349*flame+0.349*tendril;
    if rim>=0.004 {return outColor+0.41*pin(rim,0.004)*l.gilt;}
    let band=height(127.*u,0);
    let scale=vec2f(61.*u-0.417*s.orbit.x,h*4.67+0.521*sin(39.*u));
    let armour=dragonSkin(scale,band,l);
    let lighting=0.094+0.851*sqrt(max(0.,1.-h*h));
    let iridescence=mix(l.jade,l.gilt,0.267+0.257*sin(18.*u+7.*h-0.76*s.orbit.x));
    let skin=armour*lighting+iridescence*(0.311+band)*pin(h-0.38,0.119);
    let ribs=l.fire*0.381*pin(h+0.763,0.119)*(0.49+0.51*sin(421.*u));
    let v=1.-smoothstep(-0.011,0.004,rim);
    return mix(outColor,skin+ribs,v)+0.41*pin(rim,0.004)*l.gilt;
}
fn dracoHead(p:vec2f,l:Plumage,under:vec3f)->vec3f{
    if p.x< -0.781 || p.x>0.81 || abs(p.y)>0.731{return under;}
    let t=s.orbit.x;
    let delta=vec2f(-0.123,0.041);
    let mane=p-delta;
    let theta=atan2(mane.y,-mane.x);
    let locks=cos(21.*theta+14.61*length(mane)-0.683*t);
    let hair=0.353+0.079*locks+0.061*sin(9.*theta-0.437*t);
    let radius=length(mane*vec2f(0.839,1.219));
    let fire=0.053*pin(radius-hair,0.017)+0.251*pin(locks-0.536,0.117);
    let curls=cos(73.*theta+27.*length(mane)+3.1*locks-1.1*t);
    let colour=l.deep+l.gilt*(0.033+fire+0.163*pin(curls+0.76,0.143))+l.jade*(0.219+0.201*locks);
    var rgb=mix(under,colour,smoothstep(-0.037,0.14,-mane.x)*(1.-smoothstep(hair-0.013,hair,radius)));
    let base=vec2f(0.033,0.182);
    let horn=taperedStroke(p,base,vec2f(-0.27,0.413),0.076,0.034);
    let tine=taperedStroke(p,vec2f(-0.27,0.413),vec2f(-0.473,0.671),0.038,0.002);
    let spike=taperedStroke(p,vec2f(-0.248,0.391),vec2f(-0.582,0.513),0.031,0.002);
    let tip=taperedStroke(p,vec2f(-0.106,0.289),vec2f(-0.172,0.518),0.041,0.001);
    let antler=min(roundJoin(tine,horn,0.027),min(spike,tip));
    let gold=l.gilt*(0.39+0.21*cos(p.y*161.))+l.fire*0.629*pin(antler,0.011);
    rgb=mix(rgb,gold,1.-smoothstep(-0.009,0.003,antler));
    let skull=oval(turn(p,0.19),vec2f(0.305,0.239));
    let snout=taperedStroke(p,vec2f(0.2,0.017),vec2f(0.551,0.039),0.133,0.083);
    let nostril=oval(p-vec2f(0.56,0.098),vec2f(0.112,0.09));
    let open=0.127+0.427*s.poise.z+0.126*s.diction.y*s.lead.z+0.036*s.gesture.z;
    let jaw=turn(p-vec2f(0.133,-0.103),open);
    let lower=taperedStroke(jaw,vec2f(0.),vec2f(0.437,0.),0.089,0.041);
    let mouth=roundJoin(skull,lower,0.043);
    let head=roundJoin(roundJoin(mouth,snout,0.063),nostril,0.039);
    let fang=min(taperedStroke(p,vec2f(0.517,-0.014),vec2f(0.502,-0.108),0.029,0.002),
                 taperedStroke(p,vec2f(0.418,-0.016),vec2f(0.412,-0.087),0.019,0.001));
    rgb=mix(rgb,0.743*l.fire,1.-smoothstep(-0.008,0.002,fang));
    let cheek=dragonSkin(p*vec2f(-13.,16.)+vec2f(0.,p.x*3.61),0.1,l);
    let brow=pin(head,0.021);
    let fold=0.061*pin(sin(74.*head+7.*p.x),0.164);
    let snarl=0.21*pin(p.y+0.015+0.091*sin(p.x*11.41),0.006);
    let face=cheek*0.417+l.deep+l.jade*(0.083+0.086*sin(31.*p.y+8.*p.x)+fold)+l.gilt*(brow*0.513+snarl);
    rgb=mix(rgb,face,1.-smoothstep(-0.006,0.003,head));
    let nose=oval(turn(p-vec2f(0.607,0.107),-0.501),vec2f(0.037,0.019));
    rgb=mix(rgb,l.deep*0.09,1.-smoothstep(-0.006,0.005,nose))+0.47*l.gilt*pin(nose,0.007);
    let eye=turn(p-vec2f(0.113,0.066),0.213);
    let d=length(eye);
    let pupil=oval(eye-vec2f(0.012+0.006*s.poise.w,0.009*s.poise.y),vec2f(0.013+0.007*s.melody.z,0.049));
    let sparkle=pin(length(eye-vec2f(0.024,0.021)),0.009);
    let iris=l.gilt*(0.917+0.23*cos(21.*atan2(eye.y,eye.x)))+l.fire*pin(d-0.046,0.012);
    let gaze=mix(l.deep*0.043,iris,smoothstep(0.,0.006,pupil)*(1.-smoothstep(0.054,0.061,d)));
    let release=0.023*s.melody.w+0.006*sin(t);
    let lid=max(oval(eye,vec2f(0.123,0.072)),eye.y+0.47*eye.x-0.056+release);
    rgb=mix(rgb,gaze,1.-smoothstep(-0.011,0.003,lid));
    rgb+=l.gilt*pin(lid,0.006)+sparkle*vec3f(2.);
    let ridge=taperedStroke(p,vec2f(-0.137,0.236),vec2f(0.231,0.111),0.033,0.012);
    let whisker=abs(p.y+0.187+0.139*sin(5.76*p.x-0.71*t));
    let barb=1.-smoothstep(-0.006,0.003,ridge);
    let bristle=smoothstep(0.01,0.33,-p.x)*(1.-smoothstep(0.631,0.757,-p.x));
    let curl=abs(p.y+0.178+0.297*sin(6.01*p.x-0.71*t+0.611));
    let whiskers=0.437*pin(whisker,0.006)+0.234*pin(curl,0.0037);
    return rgb+l.fire*(barb*0.371+whiskers*bristle);
}
@fragment fn draco(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,23u);
    if q.gain<=0.{return vec4f(0.);}
    let w=riverDragon();
    let l=jadeStone();
    let t=s.orbit.x;
    let p=turn(q.p,-w.roll);
    let delta=p-w.jewel;
    let r=length(delta);
    let mist=weaveCloud(p*vec2f(2.07,5.11)+vec2f(0.134*t,sin(p.x*3.33+0.41*t)));
    let sky=vec3f(0.041,0.027,0.196)*sq(mist+0.13)+vec3f(0.371,0.077,0.217)*pin(p.y+0.017,0.731)*mist;
    let embers=dust(p*19.+vec2f(-0.13,0.34)*t,t)*l.fire;
    var rgb=dracoBody(p,w,l,sky+embers);
    let head=turn(p-w.head,-w.yaw);
    let nose=w.head+turn(vec2f(0.579,-0.071),w.yaw);
    let toward=w.jewel-nose;
    let space=length(toward);
    let air=turn(p-nose,-atan2(toward.y,toward.x));
    let v=satur(air.x/max(0.01,space));
    let strength=satur(0.737*s.gesture.z+0.36*s.melody.z+0.217*s.diction.y);
    let width=0.021+strength*0.038;
    let wave=sin(11.21*v-2.481*t+s.gesture.x);
    let plume=air.y-wave*(0.043+0.057*s.poise.z)*sin(PI*v);
    let spark=pin(plume,width)*sin(PI*v);
    rgb+=l.gilt*spark*strength+0.49*l.fire*pin(plume,0.006)*strength*sin(PI*v);
    rgb=dracoHead(head,l,rgb);
    let whisker=head-vec2f(0.616,0.113);
    let u=satur(whisker.x/0.713);
    let hook=whisker.y-0.193*sin(5.67*u+0.117)-0.151*sin(0.73*t+2.71*u)*u;
    let hairs=pin(hook,0.004)+0.61*pin(hook-0.037*u,0.004);
    rgb+=l.fire*hairs*smoothstep(0.,0.097,u)*(1.-smoothstep(0.43,0.91,u));
    let heart=0.101+0.023*s.poise.z+0.019*s.chapter.w;
    let glow=0.163+0.197*s.melody.z+0.289*s.kit.x+0.091*s.diction.z;
    let a=atan2(delta.y,delta.x);
    let twist=cos(6.*a-41.*r+0.91*t);
    let ball=l.fire*sq(pin(r,heart))+l.gilt*pin(r-heart-0.013*twist,0.007);
    let flare=pin(delta.y,0.009)*pin(delta.x,0.391);
    rgb+=ball+glow*(l.gilt*sq(pin(r,0.237))+l.fire*flare);
    return expose(q,rgb);
}
