// The oldest notes gather into long threads of algae behind a sea turtle.
// The foreflippers drive a full stroke around fixed shoulder sockets.
// Their tips feather on recovery, then cup the water on the downstroke.
fn minogameSide()->f32{
    return select(-1.,1.,fract(edition(102.)*0.618+0.783)>0.5);
}

fn paddleMino(input:Joint,key:vec3u)->Joint{
    var j=input;
    let t=s.orbit.x;
    let seed=edition(102.)*2.73;
    let cycle=1.717*t+0.33*sin(0.557*t+seed)+0.231*s.poise.y+seed;
    let glide=0.41*t+seed;
    let bank=0.619+0.337*cos(glide)+0.119*s.poise.w;
    let yaw=0.139+0.147*sin(0.631*t)+0.067*s.chord.z;
    let roll=0.117+0.173*sin(0.493*t+seed)+0.049*sin(cycle);
    let id=f32(key.y);
    let swell=front(0u,vec4f(0.49-0.37*j.p.x),0.273,0.591,0.);
    j.glow=0.107+0.391*swell;
    if key.x==1u {
        j.glow+=0.873*pitchLight(id);
    }else if key.x==2u {
        j.glow+=0.371*front(4u,vec4f(fract(id/12.)),0.217,0.49,j.p.y);
    }else if key.x==3u {
        let base=vec3f(0.479,0.,0.);
        j.p-=base;
        j=rotateJoint(j,vec3f(0.,0.123*s.poise.y-0.091*sin(cycle-0.37),0.231*sin(glide)));
        j.p+=base;
    }else if key.x==4u || key.x==5u {
        let fore=key.x==4u;
        let side=select(-1.,1.,key.z!=0u);
        let anchor=select(vec3f(-0.39,0.191*side,-0.081),vec3f(0.44,0.237*side,-0.061),fore);
        let angle=cycle+0.159*side*sin(glide)+select(1.91,0.,fore);
        let strength=smoothstep(0.19,select(0.41,0.93,fore),abs(j.p.y));
        let bend=select(0.26*sin(angle),0.57*sin(angle)-0.13+0.15*cos(angle)*strength,fore);
        let a=side*bend*smoothstep(0.18,select(0.31,0.379,fore),abs(j.p.y));
        let sweep=-side*select(0.095*sin(angle),strength*(0.23*cos(angle)+0.061),fore);
        j.p-=anchor;
        j=rotateJoint(j,vec3f(a,0.,sweep));
        j.p+=anchor;
    }else if key.x==6u {
        let trail=max(0.,-j.p.x-0.451);
        let sound=sampleHistory(0.109+id*0.109,trail*76.);
        let curl=1.43*t-5.61*trail+0.831*id;
        j.p.y+=trail*(0.181*sin(curl)+0.109*sin(cycle-2.617*trail)-0.051*sound);
        j.p.z+=trail*(0.191*cos(1.73*t-4.21*trail+id*0.37)+0.071*sound);
        j.glow+=0.537*sound+0.23*sq(sin(1.31*curl));
    }
    j=rotateJoint(j,vec3f(bank,yaw,roll));
    let scale=0.723+0.032*sin(glide-0.731)+0.027*s.feeling.z;
    let root=vec2f(0.271+0.089*cos(glide),0.091+0.071*cos(cycle)+0.079*sin(glide*0.791));
    j.p*=scale;
    j.p+=vec3f(root*(1.-0.249*j.p.z),0.);
    return j;
}

fn minoPatina(x:CarvedCorner,c:vec3f,rim:f32,r:vec3f)->vec3f{
    let p=x.local;
    let ice=vec3f(0.119,1.17,1.313);
    let gold=vec3f(1.613,0.597,0.113);
    if x.finish==0u {return 0.107*c+ice*rim*0.117;}
    if x.finish==1u {return 0.699*c+gold*(rim+0.219*x.aura);}
    if x.finish==3u {return ice*(0.311+0.873*x.aura)+0.319*c;}
    let film=sin(17.*p.x-31.*p.z+3.7*sin(21.*p.y+2.1*r.x));
    let light=pin(film+0.471,0.237);
    let limb=smoothstep(0.31,0.411,max(abs(p.y),p.x-0.259));
    var scale=0.;
    if limb>0. {
        let u=vec2f(14.*p.x+8.*p.z,11.*p.y-5.*p.x);
        let a=fract(u)-0.5;
        let b=fract(u+0.5)-0.5;
        scale=pin(min(dot(a,a),dot(b,b))-0.073,0.024);
    }
    let shade=mix(vec3f(0.021,0.067,0.341),vec3f(0.013,0.491,0.341),0.5+0.5*film);
    return c*0.431+shade*(0.49+x.aura)+ice*(rim+light*(0.143+0.37*x.aura))
        +limb*(gold*(0.127+scale*(0.427+0.379*x.aura)+0.479*rim)+ice*(0.043+0.117*film*film));
}

fn minogameStream(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let drift=0.181*sin(3.7*x+2.51*z+0.631*t);
    let fold=0.127*sin(9.1*x+2.71*z+0.931*t);
    let height=-0.671+0.217*x*x+drift+fold+0.421*z*(x*x-0.379);
    let veil=0.197*sin(t*0.541-3.1*z+3.43*x)*z;
    return vec2f((1.671*x+veil)*minogameSide(),height+note*(0.891+0.153*x));
}
fn minogameFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(minogameStream(x,z,note),0.939-0.291*z,2.37*x+3.19*z);
}
fn minogameOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return minogameStream(2.*u-1.,0.061+0.261*k,0.271*note+scatter);
}

@fragment fn minogame(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,97u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=q.p*vec2f(minogameSide(),1.);
    let seed=edition(102.)*4.91;
    let water=vec2f(p.x+0.131*t+seed,p.y);
    let light=vec2f(p.x-0.371*cos(0.241*t+seed),1.379-p.y);
    let axis=atan2(light.x,max(0.021,light.y));
    let halo=pin(length(light),1.113);
    let grain=noise2(vec2f(axis*33.,0.631*t));
    let rays=weaveCloud(vec2f(axis*13.7+0.49*grain,0.431*t));
    let surface=water*vec2f(2.131,4.371);
    let warp=noise2(surface*1.317-0.311*t);
    let glints=weaveCloud(surface+vec2f(warp,-0.171*t));
    let spark=pin(glints-0.511,0.061)*sq(warp);
    let swell=radialWake(length(light)*0.67);
    let green=vec3f(0.041,0.771,0.529);
    let blue=vec3f(0.113,0.271,0.981);
    let gold=vec3f(1.47,0.651,0.171);
    let moon=sq(halo)*(0.391+0.391*glints+0.19*s.poise.z);
    let veil=0.13+sq(rays)*(0.73+0.551*grain+0.421*swell);
    var c=blue*glints*(0.137+0.257*halo)+green*moon*(0.79+1.517*veil);
    c+=green*veil*halo+gold*0.41*sq(moon)*rays;
    c+=mix(blue,green,rays)*spark*(0.151+0.971*moon);
    c=inlay(p,97u,c);
    let shoal=water*7.1+vec2f(0.371*t,-0.571*t);
    let flecks=dust(shoal,t)+0.613*dust(shoal*1.671+vec2f(0.,-0.431*t),t+11.);
    c+=mix(green,gold,grain)*flecks*(1.091+1.173*s.kit.z);
    return expose(q,c/(1.+0.217*c));
}
