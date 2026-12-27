// Look into a turbofan. Only the rotor and spinner advance with
// the musical clock. The vanes glow through the gaps behind them.
fn turboSpin()->f32 {
    let turns=17.+2.*f32(u32(edition(229.))%4u);
    return TAU*s.wheel.y*turns/384.;
}
fn turbofanFold(x:f32,z:f32,note:f32)->Fold {
    let a=PI*x+0.37*cos(0.191*s.orbit.x)-0.391*z;
    let r=1.097+0.47*z+0.23*note;
    return Fold(vec2f(cos(a),sin(a))*r,0.53-0.17*z,x*3.91+1.39*z);
}
fn turbofanOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u+turboSpin()-0.47*k;
    return vec2f(cos(a),sin(a))*(1.01+0.113*k+0.23*note+scatter);
}

fn turboTurn(input:Joint,key:vec3u)->Joint {
    var j=input;
    let t=s.orbit.x;
    let v=edition(229.);
    let blade=key.x==1u;
    let moving=key.x!=0u;
    let a=select(0.,turboSpin(),moving);
    let u=select(f32(key.y)/43.,f32(key.y)/21.,blade);
    let side=cos(TAU*u+a);
    let tone=height(127.*u,0);
    let hit=front(0u,vec4f(0.37*u),0.31,0.41,side);
    let clash=front(4u,vec4f(0.41*(1.-u)),0.29,0.39,side);
    j.glow=0.57*tone+0.51*hit+0.47*clash;
    j.p=vec3f(turn(j.p.xy,a),j.p.z)*0.817;
    j.n=vec3f(turn(j.n.xy,a),j.n.z);
    let pitch=0.173*cos(0.391*t+0.93*v)+0.073*s.pose.z;
    let yaw=0.691*sin(0.279*t+0.87*v)+0.071*s.pose.x;
    return rotateJoint(j,vec3f(pitch,yaw,0.117*sin(0.273*t)));
}

fn turboFinish(x:CarvedCorner,n:vec3f,r:vec3f,rim:f32)->vec3f {
    let p=x.local;
    let radius=length(p.xy);
    let t=s.orbit.x;
    let heat=x.aura;
    let steel=vec3f(0.31,0.69,1.17);
    let black=vec3f(0.007,0.013,0.037);
    let white=vec3f(1.61,1.91,2.31);
    let blue=vec3f(0.017,0.19,1.37);
    let red=vec3f(1.51,0.091,0.031);
    let ember=vec3f(1.71,0.39,0.047);
    let lamp=pin(r.y+0.47+0.17*r.x,0.071)+0.63*pin(r.y-0.671,0.133);
    let panel=pin(r.x-0.71,0.117)+pin(r.x+0.57,0.119);
    let ceiling=smoothstep(-0.19,0.71,r.y);
    let polish=white*lamp+steel*panel*(0.31+0.71*ceiling);
    let fresnel=satur(rim);
    let metal=black+steel*(0.059+0.39*ceiling+0.49*fresnel)+0.51*polish;
    let angle=atan2(p.y,p.x);
    if x.air==2. {
        // An ivory spiral winding up the cone keeps its rotation
        // readable even when several blades pass behind one pixel.
        if x.finish==6u {return metal;}
        let stroke=radius*sin(0.5*angle-23.*radius);
        let ring=1.-smoothstep(0.027,0.037,abs(stroke));
        let paint=mix(white,ember,0.41*s.rhythm.x);
        let mask=ring*(1.-smoothstep(0.187,0.197,radius));
        return 0.29*metal+paint*mask*(0.57+0.39*heat);
    }
    if x.air==1. {
        let u=satur((radius-0.199)/0.659);
        let film=0.5+0.5*sin(4.91*r.y+1.37*u+0.53*t);
        let color=mix(blue,red,film);
        let glow=pin(u-0.87+0.47*heat,0.051);
        let carbon=black+color*(0.037+0.27*ceiling+0.31*heat);
        let blade=carbon+polish*(0.17+0.41*fresnel)+steel*glow*(0.19+0.53*heat);
        let trim=metal+white*(0.113+0.39*heat)+color*0.47;
        return select(blade,trim,x.finish==6u);
    }
    if x.finish==1u {
        return ember*(0.113+0.69*heat)+red*ceiling+polish*0.19;
    }
    if x.finish==3u {return blue+white*(0.31+0.59*s.kit.z);}
    if x.finish==0u {return black+0.091*metal;}
    let reflection=0.29+0.71*sq(cos(11.*angle-0.29*t));
    return metal*(0.61+0.41*reflection)+red*panel*0.29;
}

@fragment fn turbofan(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,224u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=q.p;
    let pan=tanh(1.31*p.x);
    let d=length(p);
    let a=atan2(p.y,p.x);
    let kick=front(0u,vec4f(0.39*d),0.31,0.41,pan);
    let snap=front(2u,vec4f(0.41*abs(p.x)),0.29,0.39,pan);
    let hat=front(4u,vec4f(0.31*abs(p.y)),0.271,0.39,pan);
    let level=height(127.*(0.5+0.49*pan),0);
    let blue=vec3f(0.009,0.141,0.79);
    let red=vec3f(1.37,0.041,0.013);
    let gold=vec3f(1.71,0.53,0.29);
    let frost=vec3f(0.51,1.19,1.47);
    let ink=vec3f(0.003,0.007,0.029);
    let speed=1.39/(d+0.17)-1.39*t;
    let curl=0.43/(d+0.317)+0.071*sin(3.17*d-0.71*t);
    let ray=turn(p,curl-0.071*t);
    let uv=vec2f(2.17*speed,17.*ray.x/max(0.23,d));
    let cloud=weaveCloud(uv*vec2f(0.19,1.31));
    let vapour=weaveCloud(ray*3.17+0.41*cloud+0.079*t);
    let trail=pin(sin(47.*(a+curl)-0.17*t+3.71*vapour),0.19);
    let flare=pin(d-0.71,0.17+0.31*vapour);
    let flow=0.53+0.61*s.rhythm.x+0.41*s.chord.y;
    let exhaust=mix(blue,red,0.5+0.49*cos(a+0.37*t));
    var c=ink+exhaust*flare*sq(cloud)*(flow+0.71*kick);
    c+=gold*trail*sq(sq(vapour))*(0.37+0.57*snap+0.39*level);
    c+=frost*dust(ray*23.71,t)*(0.39+0.51*hat+0.41*s.lead.z);
    let core=pin(d,0.61)*(0.31+0.49*level+0.41*kick);
    c+=gold*core;
    return expose(q,inlay(p,224u,c));
}
