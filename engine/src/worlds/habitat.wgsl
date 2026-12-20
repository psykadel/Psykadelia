// Two independently bearing cities. The light travels down the spokes
// from the fixed hub and lands on the sectors tuned to the chord.
fn swingHabitat(input:Joint,key:vec3u)->Joint{
    var j=input;
    let t=s.orbit.x;
    let v=edition(126.);
    let trip=0.119*t+TAU*v;
    if key.x>0u {
        let spin=select(0.169,-0.293,key.x==2u);
        let a=spin*t+0.17*sin(3.17*trip)+v;
        j=rotateJoint(j,vec3f(0.,0.,a));
        let d=length(j.p.xy);
        let wash=front(0u,vec4f(0.071+d*0.519),0.271,0.591,j.p.x);
        j.glow=0.73*wash+pitchLight(f32(key.y))*smoothstep(0.43,0.637,d);
    }else{
        j.glow=0.33*s.lead.z+front(4u,vec4f(0.09+0.61*abs(j.p.z)),0.277,0.381,j.p.x);
    }
    let yaw=0.931+0.47*cos(trip);
    let tilt=0.419*sin(1.79*trip)-0.213;
    let roll=0.491*sin(0.781*trip)+0.273+0.117*s.poise.w;
    j=rotateJoint(j,vec3f(tilt,yaw,roll));
    j.p*=0.683+0.113*sin(1.41*trip)+0.029*s.poise.y;
    return j;
}

fn habitatDye(x:CarvedCorner,rim:f32,r:vec3f)->vec3f{
    let ice=vec3f(0.313,0.911,1.731);
    let sun=vec3f(1.87,0.73,0.159);
    let moon=vec3f(0.893,0.981,1.179);
    let dark=vec3f(0.013,0.021,0.071);
    let blue=vec3f(0.023,0.111,0.393);
    let edge=pin(r.y+0.371*r.x+0.491,0.183);
    let star=pin(r.x-0.871,0.137);
    let litSide=smoothstep(-0.55,0.73,x.pos.x-0.611*x.pos.y+0.17*r.x);
    let silver=(0.133+0.579*rim+0.71*edge+0.271*r.z*r.z)*(0.37+0.83*litSide);
    let peach=smoothstep(-0.7,0.7,x.pos.x-0.491*x.pos.y);
    let lit=mix(ice,sun,peach);
    let wake=x.aura;
    if x.finish==2u {return ice*(0.213+2.171*wake+0.419*edge)+moon*0.371*star;}
    if x.finish==6u {return mix(moon,lit,0.617)*silver+sun*star*litSide;}
    if x.finish==1u {return sun*(silver+0.571*wake)+moon*star*0.41;}
    if x.finish==4u {return vec3f(2.11,0.127,0.013)*(0.817+1.33*wake);}
    if x.finish==3u {return sun*(0.943+1.23*wake);}
    if x.finish==8u {
        let plate=pin(sin(157.*dot(x.local.xy,vec2f(1.,1.))),0.181);
        return blue*(0.137+edge+0.43*wake)+ice*(0.177*plate+0.17*rim);
    }
    return dark+blue*silver+lit*(0.319*rim+0.173*star);
}

fn habitatLimb(x:f32)->f32{
    return -0.331+0.233*x-0.171*x*x+0.079*sin(0.119*s.orbit.x+TAU*edition(126.));
}
fn habitatAirglow(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let u=x*(1.657-0.371*z)+0.041*sin(3.77*z+0.23*t);
    let a=4.87*u-0.277*t+2.37*z;
    let h=habitatLimb(u)-0.281*z+0.149*sin(a)+0.059*cos(2.31*a-0.131*t);
    return vec2f(u,h+note*0.711);
}
fn habitatFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(habitatAirglow(x,z,note),0.951-0.311*z,1.73*x+3.31*z);
}
fn habitatOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return habitatAirglow(2.*u-1.,k,0.43*note+scatter);
}

@fragment fn habitat(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,121u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let trip=0.119*t+TAU*edition(126.);
    let d=p.y-habitatLimb(p.x);
    let ice=vec3f(0.117,0.731,1.391);
    let sun=vec3f(1.797,0.611,0.137);
    let sky=vec3f(0.031,0.071,0.279);
    let pale=vec3f(1.19,1.317,1.731);
    var c=vec3f(0.009,0.007,0.049);
    if d>0. {
        let v=p-vec2f(0.013,0.007)*t;
        let nebula=weaveCloud(2.37*v);
        let river=pin(v.y+0.53*p.x+0.49*nebula-0.913+0.007*t,0.279);
        c+=mix(sky,vec3f(0.241,0.037,0.391),nebula)*river*sq(nebula);
        c+=pale*(dust(11.71*v,0.73*t)+0.471*dust(23.37*v,t));
    }else{
        let v=vec2f(p.x-0.031*t,sqrt(-d+0.021)*2.371+0.073*t);
        let soil=weaveCloud(3.93*v);
        let air=weaveCloud(8.37*v+3.1*soil);
        let roads=pin(air-0.57,0.031);
        let grit=noise2(137.*v+0.71*air);
        let cluster=0.31*noise2(31.*v)+0.491*grit+0.219*roads;
        let city=smoothstep(0.411,0.671,soil)*smoothstep(0.47,0.791,cluster);
        let lights=city*(0.591+1.39*pin(air-0.549,0.17))*smoothstep(0.007,0.117,-d);
        c+=sky*(0.133+0.619*soil)+ice*0.411*sq(sq(air));
        c+=sun*lights*(0.711+0.731*s.rhythm.y);
    }
    let dawn=0.917+0.281*cos(1.71*trip);
    let x=p.x-dawn;
    let dist=length(vec2f(x,p.y-habitatLimb(dawn)));
    let rays=pin(d,0.027)+0.419*pin(d-0.041,0.009);
    c+=ice*(rays*0.671+0.391*pin(d,0.117));
    c+=sun*(pin(dist,0.213)+0.511*pin(d,0.051)*pin(x,0.73));
    c+=pale*(1.53*pin(dist,0.047)+0.57*pin(d,0.007)*pin(x,0.431));
    let center=vec2f(-0.301+0.243*cos(trip),0.117+0.113*sin(trip));
    c=inlay((p-center)*0.93,121u,c);
    return expose(q,c/(1.+0.217*c));
}
