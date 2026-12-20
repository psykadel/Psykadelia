// The hinge is behind the row of lower teeth. A strong instrumental
// lead stirs the jaw slightly. Centered vowel energy opens it further.
fn vanitasPose()->vec3f{
    let a=0.319*s.orbit.x+0.733*edition(132.);
    return vec3f(0.109*sin(1.33*a)-0.099*s.poise.y,
                 0.839*sin(a)+0.193*s.diction.w,0.097*sin(a*0.711)+0.063*s.poise.w);
}
fn singMemento(input:Joint,key:vec3u)->Joint{
    var j=input;
    let vow=s.lead.z*(0.21+0.79*s.lead.w);
    if key.x==1u {
        let pivot=vec3f(0.,-0.169,-0.079);
        let lift=0.009+s.lead.y*(0.013+0.231*vow)+0.029*s.diction.y;
        j.p-=pivot;
        j=rotateJoint(j,vec3f(lift,0.,0.));
        j.p+=pivot;
    }
    j.glow=0.17*s.rhythm.x+0.411*vow+0.311*pitchLight(f32(key.y));
    j=rotateJoint(j,vanitasPose());
    j.p*=0.799+0.047*cos(0.237*s.orbit.x);
    j.p.y+=0.087+0.039*sin(0.731*s.orbit.x);
    return j;
}

fn vanitasDye(x:CarvedCorner,rim:f32,r:vec3f)->vec3f{
    let t=s.orbit.x;
    let p=x.local;
    let a=vec2f(abs(p.x),p.y);
    let gold=vec3f(1.577,0.61,0.13);
    let jade=vec3f(0.031,1.117,1.53);
    let amethyst=vec3f(0.41,0.021,0.717);
    let bone=vec3f(1.119,0.947,0.711);
    let coal=vec3f(0.017,0.007,0.051);
    let gleam=pin(r.y-0.391*r.x-0.417,0.17);
    let shift=0.5+0.5*cos(0.291*t+2.11*p.z+4.31*p.y);
    let cold=mix(jade,amethyst,shift);
    let flare=pin(r.z+0.319*r.x-0.717,0.13);
    let lit=satur(0.413*x.normal.x+0.63*x.normal.y+0.51*x.normal.z);
    let light=0.111+0.291*lit+0.37*rim+0.43*gleam;
    let glow=0.517*x.aura+0.271*flare;
    if x.finish==0u {return coal+cold*rim*0.131;}
    if x.finish==1u {
        if p.y< -0.291 {return mix(bone,cold,0.357)*(0.791*light+0.191*glow)+gold*0.19*gleam;}
        return gold*(light+glow)+bone*gleam*0.71;
    }
    if x.finish==3u {return jade*(light+glow)+bone*0.57*flare;}
    if x.finish==4u {
        let star=pin(p.y-0.117,0.009)*pin(a.x-0.249,0.031);
        return coal+mix(cold,gold,star)*(0.091+star+glow);
    }
    if x.finish==7u {return amethyst*light+jade*glow+bone*gleam;}
    if x.finish==8u {return coal+gold*light*0.31;}
    let eye=length((a-vec2f(0.251,0.109))*vec2f(5.1,5.71));
    let orbits=1.-smoothstep(0.531,1.117,eye);
    let nose=length((a-vec2f(0.,-0.143))*vec2f(9.17,5.13));
    let hollow=max(orbits,1.-smoothstep(0.47,1.07,nose))*smoothstep(0.21,0.337,p.z);
    let scroll=sin(19.73*a.x+13.11*p.z+2.31*sin(17.73*p.y+3.31*p.z));
    let vein=sin(37.71*p.y+3.719*scroll+0.447*t+7.17*p.z);
    let trace=pin(vein,0.177)*pin(scroll,0.317);
    let silk=mix(cold,bone,0.471+0.237*scroll);
    let filigree=gold*(trace*0.473+0.171*rim+0.27*gleam);
    let tone=silk*(light+0.091*glow)+filigree+0.211*flare*cold;
    let ring=pin(eye-0.61,0.053)*glow;
    return mix(tone,coal+0.09*cold*gleam+gold*ring,0.969*hollow);
}

fn mementoVeil(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let a=5.71*x-0.473*t+3.37*z;
    let u=x*(1.391-0.237*z)+0.119*sin(a)*x;
    let h=-0.671+0.791*x*x+0.119*sin(a)+0.091*cos(2.31*a)*x;
    let swell=0.291*abs(x)*s.lead.z;
    return vec2f(u+0.491*x*note,h+swell-z*0.259+0.531*note);
}
fn mementoFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(mementoVeil(x,z,note),0.913-0.37*z,1.293*x+4.11*z);
}
fn mementoOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return mementoVeil(2.*u-1.,0.719*k,0.319*note+scatter);
}

@fragment fn memento(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,127u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let air=vec2f(abs(p.x),p.y-0.111*t);
    let curl=weaveCloud(air*vec2f(3.17,1.891));
    let mist=weaveCloud(3.71*air+vec2f(curl,1.-curl)*2.117);
    let k=p-vec2f(0.,0.173);
    let d=length(k);
    let a=atan2(k.y,k.x)+0.071*t;
    let fan=sin(13.*a+2.131*d);
    let wing=pin(d-0.83-0.073*fan,0.193);
    let spun=pin(sin(31.*a+3.17*fan+2.73*mist),0.117);
    let wind=pin(mist+0.271*curl-0.631,0.079);
    let night=vec3f(0.013,0.007,0.053);
    let metal=vec3f(0.311,0.079,0.671);
    let ember=vec3f(1.731,0.279,0.079);
    let jewel=vec3f(0.041,0.719,0.871);
    var c=night+metal*(0.17*mist+0.11*wind);
    c+=mix(ember,metal,mist)*wing*(0.17+0.379*spun+0.137*wind);
    c+=jewel*sq(wind)*curl*0.31;
    c+=ember*dust(8.91*air+vec2f(curl,0.),t);
    c=inlay(p,127u,c);
    return expose(q,c/(1.+0.281*c));
}
