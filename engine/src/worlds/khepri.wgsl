// The first light. The sun and its corona share a single projected anchor.
// Articulate each primary about its socket before folding the whole fan.
fn khepriAngle()->vec3f{
    let t=s.orbit.x;
    let phi=edition(85.)*1.711;
    return vec3f(0.227+0.217*cos(0.463*t+phi),
                 0.378*sin(0.319*t+phi)+0.079*s.poise.w,
                 0.091*sin(0.237*t+phi)+0.057*s.poise.x);
}
fn khepriRest()->vec3f{
    return vec3f(0.079*cos(s.orbit.x*0.327),-0.013+0.059*s.poise.y+0.041*sin(0.64*s.orbit.x),0.);
}
fn khepriSize()->f32{
    return 0.879+0.051*s.feeling.z+0.047*sin(0.39*s.orbit.x+edition(85.));
}
fn khepriRise()->f32 {
    return 0.021*(1.+sin(0.73*s.orbit.x))+0.081*s.poise.z;
}
fn khepriSun()->vec2f{
    let a=khepriAngle();
    let center=vec3f(0.,0.545+khepriRise(),0.061);
    let p=pose(center,a.x,a.y,a.z)*khepriSize()+khepriRest();
    return p.xy/(1.-0.249*p.z);
}
fn dawnWings(input:Joint,key:vec3u)->Joint{
    var j=input;
    let t=s.orbit.x;
    let side=f32(key.z)*2.-1.;
    let touch=satur(0.71*s.rhythm.z+0.513*s.kit.x);
    j.glow=0.093+0.471*touch+0.187*s.lead.y;
    if key.x==1u {
        j.p.y+=khepriRise();
        j.glow=0.21+0.31*s.tone.y+0.39*s.chord.w+0.371*s.lead.y;
    }
    if key.x==2u {
        let leg=f32(key.y);
        let hip=vec3f(0.151*side,0.117-0.142*leg,-0.013);
        let sway=0.107*sin(0.937*t+1.731*leg)+0.057*s.pose.z;
        let reach=select(sway,0.21*khepriRise()-0.04,key.y==0u);
        j.p-=hip;
        j=rotateJoint(j,vec3f(0.,0.,side*reach));
        j.p+=hip;
    }
    if key.x>=3u {
        let k=f32(key.y)/13.;
        let tone=pitchLight(f32(key.y)+select(0.,7.,key.z==1u));
        let ripple=front(4u,vec4f(k*0.81),0.271,0.531,side);
        let phase=t*1.579+1.69*edition(85.);
        if key.x==4u {
            let root=vec3f(side*(0.235+0.63*k),0.091+0.31*k,-0.138);
            let flap=0.131*sin(phase-3.7*k)+0.101*ripple;
            let open=0.079*cos(phase-2.47*k)+0.067*tone+0.071*ripple;
            j.p-=root;
            j=rotateJoint(j,vec3f(flap,0.,side*open));
            j.p+=root;
            j.glow=0.049+0.571*tone+0.571*ripple+0.231*touch;
        }
        let shoulder=vec3f(side*0.153,0.074,-0.052);
        let sweep=0.197+0.349*cos(phase)+0.073*s.pose.x;
        let lift=0.167*sin(phase)-0.102+0.079*s.poise.z;
        j.p-=shoulder;
        j=rotateJoint(j,vec3f(0.,-side*sweep,side*lift));
        j.p+=shoulder;
    }
    j=rotateJoint(j,khepriAngle());
    j.p=j.p*khepriSize()+khepriRest();
    return j;
}

// Chased curls and angle-dependent colour follow the local surface even
// when the pectoral banks. A vein of fire moves inside the solar stone.
fn khepriInlay(x:CarvedCorner,c:vec3f,rim:f32,r:vec3f)->vec3f{
    let t=s.orbit.x;
    let q=x.local.xy;
    let gold=vec3f(1.71,0.68,0.071);
    let u=abs(q.x);
    if x.finish==4u && u<0.176 {
        let d=q-vec2f(0.,0.545);
        let a=atan2(d.y,d.x);
        let spiral=54.*length(d)+2.1*sin(5.*a+1.43*r.x+t*0.47)-t*0.97;
        let corona=pin(cos(spiral+0.29*cos(12.*a)),0.17);
        let lava=0.13+0.29*x.aura+0.57*corona;
        let hot=vec3f(1.37,0.073,0.01);
        let fire=mix(hot,gold,0.73*rim+0.23*corona);
        return fire*lava+hot*(0.29+0.27*cos(17.*length(d)))+gold*pin(length(d),0.041);
    }
    if x.finish!=8u && x.finish!=2u {return c;}
    let lune=length(vec2f(u-0.123,q.y+0.261));
    let depth=33.*lune+1.31*sin(23.*u-37.*q.y+0.437*t);
    let glint=0.5+0.5*sin(11.*lune-3.31*r.x+2.*r.y-0.71*t);
    let line=pin(sin(depth+3.7*r.y),0.17);
    let deep=mix(vec3f(0.051,0.11,0.61),vec3f(0.023,0.913,0.923),glint);
    let vein=deep*(0.157+0.419*rim+line*(0.079+0.93*x.aura));
    return c*0.61+vein+gold*x.aura*pin(cos(depth+0.29),0.071);
}

// Two curling tips pick up the ends of the two wings. A deep central
// trough keeps the inscribed case visible through a strong kick.
fn khepriBrace(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let arc=(2.119+0.213*sin(0.251*t+edition(85.)))*x;
    let wave=sin(z*6.3+7.3*x+0.579*t);
    let r=vec2f(1.311,0.568)+vec2f(0.179,0.217)*z+note*vec2f(0.327,0.61);
    let w=r*vec2f(sin(arc),-cos(arc));
    let tips=smoothstep(0.67,1.,abs(x));
    let drape=vec2f(sign(x)*0.167,0.133)*tips*wave;
    return turn(w+vec2f(0.,-0.041+0.141*tips)+drape,khepriAngle().z)+khepriRest().xy;
}
fn khepriFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(khepriBrace(x,z,note),0.841-0.21*z+0.13*x,4.*abs(x)+2.17*z);
}
fn khepriOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return khepriBrace(2.*u-1.,k*0.31,0.31*note+scatter);
}

@fragment fn khepri(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,80u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let d=p-khepriSun();
    let r=length(d);
    let a=atan2(d.y,d.x);
    let red=vec3f(1.41,0.101,0.041);
    let gold=vec3f(1.67,0.68,0.121);
    let turquoise=vec3f(0.011,0.871,0.937);
    let haze=weaveCloud(p*vec2f(1.43,3.71)+vec2f(0.057*t,0.811));
    let heat=0.57*haze+0.31*s.chord.w+0.27*s.tone.z;
    let spokes=a*29.+0.71*sin(11.*a+t*0.21+3.1*r);
    let plume=pin(sin(spokes+t*0.17),0.281);
    let grain=pin(cos(spokes*4.+1.97*haze),0.077);
    let disc=pin(r-0.21,0.047)+0.47*pin(r-0.291,0.009);
    let halo=pin(r-0.213,0.267);
    let eclipse=0.23+0.69*smoothstep(0.169,0.377,r);
    let wave=radialWake(r-0.19);
    let arc=pin(cos(23.*r+0.39*cos(18.*a)-0.71*t),0.123);
    let sky=vec3f(0.047,0.021,0.111)*sq(0.51+haze);
    var c=sky+red*pin(r,0.69)*(0.37+heat);
    let fire=disc*1.31+(plume+0.511*grain)*halo*(0.39+heat)+0.81*halo;
    c+=gold*fire+turquoise*arc*halo*(0.29+0.691*wave);
    c*=eclipse;
    // Twelve vaults turn behind the ascending jewel. Local cuts catch
    // fire when the corresponding pitch class sounds.
    let bearing=a+0.113*sin(t*0.219)+0.141*edition(85.);
    let sector=fract(12.*bearing/TAU+0.5)-0.5;
    let angle=sector*TAU/12.;
    let v=r*vec2f(cos(angle),sin(angle));
    let flutes=pin(abs(v.y)-0.219,0.009)+pin(abs(v.y)-0.251,0.004);
    let apex=length(v-vec2f(0.993,0.));
    let vault=pin(apex-0.219,0.012)+pin(apex-0.251,0.004);
    let arch=mix(flutes,vault,smoothstep(0.941,1.01,v.x));
    let ring=pin(r-1.323,0.009)+pin(r-1.37,0.017);
    let key=floor(12.*bearing/TAU+72.5);
    let tone=pitchLight(key);
    let iris=pin(apex-0.101,0.021)*(0.45+0.5*cos(16.*atan2(v.y,v.x-0.993)+0.373*t));
    let glass=arch*(0.73+0.27*cos(154.*v.x))+0.79*ring+iris*1.19;
    let light=(0.113+0.29*tone+0.371*wave)*smoothstep(0.54,1.07,r);
    c+=glass*light*mix(gold,turquoise,0.5+0.5*cos(11.*r+0.34*t));
    let night=pin(p.y+0.611,0.43)*sq(haze);
    c+=turquoise*night*0.77;
    c+=gold*dust(p*21.-vec2f(0.,0.79*t),t)*(0.391+0.481*heat);
    c+=turquoise*dust(p*39.-vec2f(0.,0.53*t),t+31.)*0.39;
    return expose(q,inlay(p,80u,c/(1.+0.411*c)));
}
