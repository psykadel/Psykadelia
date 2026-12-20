// A turn is exactly one length of the audio history. Each row of pins
// passes the comb once, then carries that chord upwards into the light.
fn combPosition()->vec3f{
    let t=s.orbit.x;
    let v=1.41*edition(114.);
    return vec3f(0.117+0.287*sin(0.311*t+v)+0.093*s.poise.z,
        0.811*sin(0.251*t+v)+0.179*s.poise.x,
        0.143*sin(0.211*t+v)+0.087*s.poise.w);
}

fn playComb(input:Joint,key:vec3u)->Joint{
    let hub=vec3f(0.,0.149,0.041);
    var j=input;
    if key.x==1u || key.x==2u {
        j.p-=hub;
        let cursor=s.transport.x+s.transport.y;
        if key.x==2u {
            let rowTime=5.*f32(key.y);
            let age=(cursor+240.-rowTime)%240.;
            let u=(round(j.p.x/0.067+11.5)+0.5)/24.;
            let strength=detailHistory(u,age);
            let chord=sampleHistory(u,age);
            let play=satur(0.739*chord+0.291*strength.w+0.739*strength.z);
            let gate=smoothstep(0.,2.491,age)*(1.-smoothstep(205.,237.,age));
            let load=play*gate;
            let a=2.732-rowTime*(TAU/240.);
            let radial=vec3f(0.,cos(a),sin(a));
            let height=max(0.,dot(j.p,radial)-0.334);
            j.p-=radial*(0.804*(1.-load)*height);
            j.glow=(0.11+1.31*load)*load;
        }
        j=rotateJoint(j,vec3f(-(TAU/240.)*cursor,0.,0.));
        j.p+=hub;
    }else if key.x==3u {
        let u=(f32(key.y)+0.5)/24.;
        let live=detailHistory(u,0.);
        let load=satur(sampleHistory(u,0.)+0.913*live.z+0.11*live.w);
        let h=satur((j.p.y+0.515)/0.308);
        j.p.z+=0.097*sq(h)*load;
        j.n=vec3f(j.n.x,turn(j.n.yz,0.571*h*load));
        j.glow=load;
    }else{
        j.glow=0.179+0.47*s.rhythm.z+0.271*s.lead.z;
    }
    j=rotateJoint(j,combPosition());
    j.p*=0.891+0.079*sin(0.397*s.orbit.x)+0.033*s.poise.y;
    return j;
}

fn musicBrass(x:CarvedCorner,c:vec3f,rim:f32,r:vec3f)->vec3f{
    let p=x.local;
    let gold=vec3f(1.841,0.761,0.169);
    let sun=vec3f(1.491,1.217,0.871);
    let blue=vec3f(0.063,0.691,1.071);
    let rose=vec3f(1.193,0.137,0.393);
    let brass=pin(r.y+0.31*r.x-0.33,0.137);
    let shine=pin(r.z+0.479*r.x-0.931,0.101);
    let band=0.5+0.5*sin(4.911*p.x+0.417*s.orbit.x+0.91*s.chord.y);
    let opal=vec3f(0.049,1.111,0.873);
    let garnet=mix(rose,vec3f(0.431,0.059,1.071),band);
    let hue=mix(mix(gold,garnet,band),opal,0.5+0.5*sin(7.73*p.x-0.341*s.orbit.x));
    if x.finish==3u {
        let stone=0.083+1.791*x.aura;
        return hue*stone+sun*(0.129*brass+0.093*rim+sq(x.aura)*0.373);
    }
    if x.finish==6u {
        let along=satur(3.39*(p.y+0.52));
        let ridge=pin(p.y+0.25+0.21*x.aura,0.023);
        let light=x.aura*(0.21+1.81*along);
        return c*0.39+blue*(0.11+0.31*brass)+0.419*sun*ridge+hue*light+0.361*sun*sq(x.aura)*along;
    }
    if x.finish==2u {
        let d=p.yz-vec2f(0.149,0.041);
        let wave=sin(47.*p.x+17.*d.x)*sin(61.*d.y+sin(27.*d.x-17.*p.x));
        let deep=vec3f(0.009,0.021,0.063);
        return deep+0.211*c+gold*(0.213*shine+0.061*wave*wave)+blue*(0.197*rim+0.093*brass);
    }
    if x.finish==1u {return 0.67*c+gold*brass+sun*(0.371*rim+0.33*shine)+garnet*rim*0.51;}
    return c+gold*(0.131*shine+0.179*rim);
}

fn musicboxStaff(x:f32,z:f32,note:f32)->vec2f{
    let angles=combPosition();
    let y=-0.731+0.161*z+0.097*x*x-0.73*note;
    let point=pose(vec3f(1.271*x,y,0.161-0.391*z),0.47*angles.x,0.67*angles.y,angles.z);
    return point.xy/(1.-0.173*point.z);
}
fn musicboxFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(musicboxStaff(x,z,note),0.839-0.181*z,2.731*x+1.33*z);
}
fn musicboxOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return musicboxStaff(2.*u-1.,0.31*k,note*0.43+scatter);
}

@fragment fn musicbox(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,109u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=q.p;
    let v=turn(p,0.043*t);
    let r=length(p);
    let clouds=weaveCloud(3.119*v+vec2f(0.051*t,-0.13*t));
    let grain=weaveCloud(6.137*p+2.31*clouds);
    let a=atan2(v.y,v.x);
    let gear=cos(19.*a+sin(7.*a)-0.719*t);
    let clock=sin(13.31*r-1.41*gear+0.31*clouds);
    let inner=pin(clock,0.273)*pin(r-0.913,0.173);
    let ray=pin(sin(59.*a),0.219)*pin(r-0.953,0.039);
    let flare=pin(r-0.853-0.117*gear+0.031*grain,0.027);
    let old=vec3f(1.317,0.539,0.127);
    let gas=vec3f(0.109,0.17,0.71);
    let magenta=vec3f(0.411,0.039,0.241);
    let vapor=grain*clouds;
    var sky=vec3f(0.011,0.009,0.047)+mix(magenta,gas,clouds)*vapor;
    sky+=old*(0.209+0.371*s.lead.z)*sq(grain+0.13)*(inner+ray+flare);
    sky+=old*vapor*(0.117+0.31*radialWake(r))*pin(p.y-0.31,0.491);
    sky+=gas*sq(clouds)*pin(r-0.611,0.261);
    sky+=dust(12.7*v,t)*old*0.91;
    var c=inlay(p,109u,sky);
    let fleck=dust(p*9.31-vec2f(0.11*t,0.593*t),t*1.71);
    c+=old*(0.39+1.31*s.kit.z)*fleck;
    return expose(q,c/(1.+0.23*c));
}
