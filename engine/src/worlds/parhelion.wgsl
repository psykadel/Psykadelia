// Through the two sides of a sixty-degree ice prism. Start with the
// minimum-deviation angle, then let the chord pull its colors apart.
fn parhelionSun()->vec2f{
    let a=0.143*s.orbit.x+edition(129.)*TAU;
    return vec2f(0.163*sin(a),0.073+0.121*sin(a*1.37)+0.091*s.poise.y);
}
fn parhelionRadius()->f32{
    return 0.513+0.081*s.chord.w+0.069*sin(s.orbit.x*0.317);
}
fn parhelionTilt()->f32{
    return 0.147*sin(0.191*s.orbit.x)+0.073*s.poise.w;
}

fn parhelionTrace(u:f32,track:u32)->Stroke{
    let group=track/12u;
    let note=f32(track%12u);
    let k=note/11.;
    let t=s.orbit.x;
    let index=1.307+0.013*k;
    let minimum=2.*asin(0.5*index)-PI/3.;
    let base=parhelionRadius();
    let radius=base+(minimum-0.381)*(4.91+4.31*s.chord.y+2.73*s.lead.z);
    let pitch=pitchLight(note);
    let a=TAU*u;
    let angle=a-0.213*t;
    let partial=sampleHistory(0.051+0.891*k,51.*(1.-cos(a)));
    let opening=0.317+0.273*sin(0.193*t)+0.33*s.poise.y;
    let swing=0.067*partial+0.079*opening;
    var p=vec2f(0.);
    var tangent=vec2f(0.);
    var weight=1.;
    let x=u*2.-1.;
    if group==0u || group==3u {
        let sunward=group==0u;
        let wave=sin(6.*angle+3.31*k);
        let d=radius+select(0.191+wave*swing,0.011*wave+0.041*partial,sunward);
        let v=vec2f(cos(a),sin(a));
        p=d*v;
        tangent=vec2f(-v.y,v.x);
        if !sunward {
            let stretch=0.81+0.39*sin(t*0.211)+0.217*s.chord.x;
            p*=vec2f(1.293,stretch);
            tangent*=vec2f(1.293,stretch);
            weight=0.63;
        }
    }else if group==1u {
        // Upper tangent arc opens into two richly colored wings.
        let w=x*1.417;
        let d=w/radius;
        let reach=0.391+0.29*sin(t*0.371)+0.21*pitch;
        let k2=d*d;
        let edge=exp(-k2);
        let h=radius+reach*k2*edge-0.231*w*w+0.107*partial;
        p=vec2f(w,h);
        tangent=vec2f(1.,2.*reach*d*edge*(1.-k2)/radius-0.462*w);
        weight=1.-smoothstep(0.611,0.997,abs(x));
    }else{
        // A second halo crosses the first at the two mock suns.
        let w=x*1.419;
        let h=0.311*sin(t*0.237)+0.13*opening;
        let bend=(abs(w)-radius)*h;
        let thread=sin(4.79*w+0.331*t+3.91*k);
        p=vec2f(w,bend+0.611*(radius-base)+thread*swing);
        tangent=vec2f(1.,sign(w)*h);
        weight=0.81*(1.-smoothstep(0.631,0.99,abs(x)));
    }
    let pulse=front(0u,vec4f(abs(p.x)*0.611),0.19,0.717,p.x);
    let sparkle=front(4u,vec4f(k*0.591),0.163,0.41,p.x);
    let rain=0.5+0.5*cos(TAU*k*0.817-vec3f(0.,2.09,4.19));
    let light=vec3f(0.017)+rain*rain*vec3f(0.98,0.813,1.731);
    let line=0.263+0.881*partial+0.391*pitch+0.47*pulse;
    let hot=0.039+0.193*sparkle;
    let width=1.217+0.411*pitch+1.173*partial+1.791*sparkle;
    let tilt=parhelionTilt();
    return Stroke(turn(p,tilt)+parhelionSun(),turn(tangent,tilt),
                  mix(light,vec3f(1.),hot)*line*weight,width);
}

fn parhelionIce(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let u=(1.711-0.273*z)*x;
    let curl=0.117*sin(5.31*x+2.*z-0.527*t)+0.061*sin(13.7*x-3.1*z+0.49*t);
    let y=-0.451-0.43*z+curl+0.369*x*x;
    return vec2f(u+0.13*curl,y+0.891*note);
}
fn parhelionFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(parhelionIce(x,z,note),0.931-0.291*z,2.17*x+3.17*z);
}
fn parhelionOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return parhelionIce(2.*u-1.,k,0.391*note+scatter);
}

@fragment fn parhelion(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,124u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let h=p.y+0.331;
    let lake=max(0.,-h);
    let grain=noise2(p*vec2f(13.,147.)+vec2f(t,0.31*t));
    let shore=abs(h)+lake*(0.37*grain-0.13);
    let v=vec2f(p.x+lake*0.071*(grain-0.5),shore-0.331);
    let cloud=weaveCloud(v*vec2f(2.719,5.11)+vec2f(0.131,0.027)*t);
    let sun=parhelionSun();
    let d=turn(v-sun,-parhelionTilt());
    let radius=parhelionRadius();
    let r=length(d);
    let ring=pin(r-radius-0.047,0.073);
    let arc=pin(abs(d.x)-radius-0.031,0.107);
    let halo=pin(d.y,0.031);
    let cold=vec3f(0.039,0.131,0.393);
    let hot=vec3f(1.711,0.549,0.129);
    let rose=vec3f(0.731,0.037,0.271);
    let beam=vec3f(1.317,1.337,1.71);
    let gold=vec3f(1.41,0.591,0.279);
    let rim=0.137+0.319*pin(d.y,0.219);
    let sunset=mix(rose,gold,smoothstep(0.73,1.13,1.219-shore));
    var c=cold*(0.091+cloud*0.431)+sunset*rim*(0.171+sq(cloud));
    let spark=pin(d.x,0.037)*pin(d.y,0.73);
    let lights=pin(d.y,0.131)*arc;
    let pillar=0.67*spark+0.17*ring+0.31*halo+lights;
    let flash=0.271*s.rhythm.x+0.171*s.lead.y;
    c+=hot*(pillar*(0.731+flash)+0.81*pin(r,0.273));
    let disk=1.-smoothstep(0.106,0.119,r);
    let a=atan2(d.y,d.x)+0.137*t;
    let fan=sin(17.*a+5.97*r);
    let feathers=pin(sin(53.*a+19.31*r+1.71*fan),0.39);
    let corona=pin(r-0.211-0.057*fan,0.079);
    let flare=halo*lights;
    c+=beam*(0.971*disk+0.891*pin(r,0.079)+1.117*flare);
    c+=gold*corona*(0.079+0.27*feathers)*(1.+flash);
    c+=recordedLight(v,124u)*(0.611+0.817*cloud);
    let x=v.x+0.071*t;
    let slope=weaveCloud(vec2f(x*2.79,7.371))+0.13*noise2(vec2f(x*61.71,17.));
    let ridge=slope*(0.097+0.29*smoothstep(0.27,1.79,abs(p.x)));
    let peak=shore-ridge;
    let mountains=vec3f(0.017,0.011,0.061)+cold*grain*0.079;
    c=mix(mountains+rose*0.191*pin(peak,0.039),c,smoothstep(-0.009,0.003,peak));
    c+=hot*0.37*pin(peak,0.011)*pin(d.x,0.59);
    if h<0. {
        let mirror=pin(d.x,0.217+0.431*lake);
        c=c*(0.143+0.477*grain)+cold*0.13+gold*mirror*grain*0.379;
    }
    return expose(q,c/(1.+0.391*c));
}
