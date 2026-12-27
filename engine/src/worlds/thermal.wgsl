// Looking down into a warm column of air. Gliders turn in the same
// sense at different radii above the crests of a dune field.
fn thermalFold(x:f32,z:f32,note:f32)->Fold {
    let u=x*(1.81+0.39*z);
    let ridge=0.11*cos(3.171*u+0.19*s.orbit.x-1.731*z);
    let y=-0.691+0.17*x+ridge-0.61*z+0.39*note;
    return Fold(vec2f(u,y),0.391+0.31*z,2.11*x+1.71*z);
}
fn thermalOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*(u+s.wheel.z/32.);
    let r=0.971+0.23*k+0.17*note+scatter;
    return vec2f(1.23*cos(a),sin(a))*r;
}

fn thermalBank(j:Joint,i:u32,part:u32)->Joint {
    var v=j;
    let t=s.orbit.x;
    let world=edition(226.);
    let theta=0.17*t+0.91*world;
    let u=satur(0.5+0.4359*j.p.x);
    let lift=height(127.*u,0);
    let thrust=front(0u,vec4f(0.47*abs(j.p.x)),0.27,0.43,j.p.x*0.81);
    let clap=front(2u,vec4f(0.39*u),0.33,0.41,j.p.x*0.81);
    v.glow=0.39*thrust+0.49*lift+0.39*clap;
    // Ease both wing tips up with the air. Stretch the lines between
    // the flexible wing and the pilot's fixed attachment points.
    let edge=sq(j.p.x);
    let rise=0.067*sin(2.71*j.p.x+t)+0.117*s.view.w;
    let twist=0.093*cos(0.713*t+f32(i)*3.71)+0.071*s.pose.x;
    v.p.y+=edge*rise+j.p.z*twist*j.p.x*smoothstep(-0.37,0.17,j.p.y);
    if part==0u {v.n.x-=(2.*j.p.x*rise+j.p.z*twist)*v.n.y;}
    let phase=theta+0.337*t;
    let wide=smoothstep(0.91,1.47,s.view.x/s.view.y);
    if i==0u {
        let bank=0.319*sin(phase)+0.11*s.pose.z;
        let pitch=0.631+0.19*cos(0.41*t+0.73*world);
        let yaw=0.689*cos(theta+0.97)+0.091*s.pose.x;
        let drift=vec3f(mix(0.043,0.17,wide)*sin(phase),-0.063+0.093*cos(theta),0.119*cos(phase));
        v=rotateJoint(v,vec3f(0.,yaw,bank));
        v=rotateJoint(v,vec3f(pitch,0.,0.));
        v.p=v.p*mix(0.597,0.793,wide)+drift;
    } else {
        let a=select(theta+0.11*t,theta+0.091*t+PI,i==2u);
        let radius=select(1.331,1.39,i==2u);
        let pos=vec3f(radius*mix(0.679,1.,wide)*cos(a),mix(1.049,0.911,wide)*sin(a),-0.971-0.23*sin(a));
        v=rotateJoint(v,vec3f(0.,a+0.37,0.31));
        v=rotateJoint(v,vec3f(0.791,0.,0.));
        v.p=v.p*select(0.303,0.251,i==2u)+pos;
    }
    return v;
}
fn thermalSilk(x:CarvedCorner,n:vec3f,r:vec3f,rim:f32)->vec3f {
    let ink=vec3f(0.003,0.009,0.017);
    let blue=vec3f(0.009,0.081,0.51);
    let teal=vec3f(0.013,0.831,0.67);
    let yellow=vec3f(1.61,0.851,0.017);
    let scarlet=vec3f(1.53,0.039,0.013);
    let pearl=vec3f(1.33,1.37,1.13);
    let light=satur(0.59+dot(n,vec3f(-0.53,0.57,0.31)));
    let shine=pin(r.y-0.37,0.137);
    let glow=x.aura;
    let air=x.air;
    if x.finish!=3u {
        if x.finish==4u {return scarlet*(0.271+light)+0.113*yellow;}
        if x.finish==6u {
            let silk=pearl*(0.37+0.39*light+0.41*glow)+teal*shine;
            return silk;
        }
        if x.finish==1u {return yellow*(0.39+light+glow);}
        return ink+blue*rim*0.19+pearl*sq(shine)*0.17;
    }
    let p=x.local;
    let u=p.x/1.147;
    let span=sqrt(max(0.031,1.-0.961*sq(u)));
    let chord=0.629*(0.17+0.83*span);
    let v=(0.367-0.517*sq(u)-p.z)/chord;
    let seam=pin(sin(20.*PI*u),0.31);
    let scallop=cos(40.*PI*u);
    let id=floor(20.*u+20.);
    let note=height(127.*((id+0.5)/40.),0);
    let wave=0.39+0.191*cos(4.71*u-0.27*s.orbit.x)+0.117*abs(u);
    let edge=0.619-0.479*sq(u);
    let stripe=smoothstep(-0.017,0.017,v-edge);
    let border=pin(v-edge,0.039)+0.53*pin(v-edge+0.117,0.017);
    let leading=pin(v-0.137,0.161);
    let mark=0.37*pin(v-wave,0.053);
    let sail=select(select(teal,scarlet,air==1.),yellow,air==2.);
    let accent=select(select(blue,yellow,air==1.),scarlet,air==2.);
    let dye=mix(sail,accent,stripe);
    let sheen=0.193+0.47*light+0.19*glow-0.113*scallop;
    let pattern=mix(dye,pearl,0.73*border+0.27*mark);
    let plume=(0.037+0.23*note)*leading;
    return ink+pattern*sheen*(1.-0.49*seam)+pearl*(plume+0.131*shine+0.057*rim);
}

// The lee face of a dune is short and steep. Allow smaller ridges to
// die out between their neighbours as the valley narrows.
@fragment fn thermal(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,221u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let e=edition(226.);
    let bank=0.17*cos(0.31*t)+0.07*s.pose.x;
    let view=turn(p,bank);
    let pan=tanh(p.x);
    let kick=front(0u,vec4f(0.47*abs(p.x)),0.31,0.39,pan);
    let clap=front(2u,vec4f(0.41*abs(p.y)),0.31,0.41,pan);
    let hat=front(4u,vec4f(0.27*length(p)),0.31,0.37,pan);
    let level=height(127.*(0.51+0.43*pan),0);
    let ink=vec3f(0.016,0.009,0.037);
    let indigo=vec3f(0.081,0.017,0.151);
    let earth=vec3f(0.47,0.071,0.027);
    let amber=vec3f(1.39,0.431,0.041);
    let straw=vec3f(1.39,1.07,0.47);
    let haze=vec3f(0.071,0.191,0.491);
    let pos=view/max(0.33,1.13-0.29*view.y);
    let v=turn(pos,-0.71+0.11*cos(t*0.137));
    let drift=vec2f(0.039,0.137)*t+e*5.71;
    let sand=v+drift;
    let gust=weaveCloud(sand*1.71);
    let wind=weaveCloud(sand*vec2f(0.91,1.731)+vec2f(3.17*gust,1.71));
    let ridge=1.43*sand.y+0.173*sin(3.17*sand.x)+0.71*gust+0.19*wind;
    let phase=fract(ridge);
    let d=fract(ridge+0.5)-0.5;
    let fade=0.19+0.671*smoothstep(0.11,0.91,gust);
    let leeward=0.17+0.29*wind;
    let side=smoothstep(-0.017,0.017,d)*(1.-smoothstep(leeward-0.071,leeward+0.131,phase));
    let high=abs(phase-leeward)/select(1.-leeward,leeward,phase<leeward);
    let heightDune=1.-smoothstep(0.,0.53,abs(d));
    let ripple=sin(391.*sand.y+89.31*gust+19.37*wind);
    let pixels=fieldPixel()*93./max(0.291,1.13-0.291*view.y);
    let grain=(1.-smoothstep(0.39,0.771,pixels))*ripple;
    let streak=pin(d,0.029);
    let dustCloud=weaveCloud(sand*vec2f(3.17,9.19)-0.291*t+0.71*wind);
    let sunlight=0.47+0.391*kick+0.33*clap+0.21*level;
    let slope=mix(earth,amber,0.23+0.791*high);
    let slopeLight=(0.39+0.039*grain+0.27*gust)*sunlight;
    var c=mix(slope*slopeLight,indigo*(0.43+0.71*dustCloud),side);
    c+=straw*streak*sq(fade)*(0.11+0.29*hat+0.21*level);
    c+=amber*sq(dustCloud)*0.17;
    let shimmer=dust(21.71*sand+0.33*t,t)*sq(high);
    c+=straw*shimmer*(0.29+0.51*hat);
    let air=smoothstep(-1.71,1.73,view.y);
    c=mix(c,haze*(0.271+0.37*wind),sq(air)*0.79);
    // Bend a copy of the projected silhouette over the ground. The
    // displacement contracts where the dunes rise towards the viewer.
    let offset=vec2f(0.39,-0.57)*(1.-0.33*heightDune);
    let uv=(p-offset)*vec2f(0.57,-0.57)/PLATE+0.5;
    let pad=max(abs(uv.x-0.5),abs(uv.y-0.5));
    if pad<0.49 {
        let shadow=projectedSample(uv,221u).a;
        c*=1.-0.59*shadow*(1.-smoothstep(0.41,0.49,pad));
    }
    return expose(q,inlay(p,221u,c+ink));
}
