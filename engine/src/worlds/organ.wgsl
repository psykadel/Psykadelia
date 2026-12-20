// One real register for the key and its speaking pipe. The spectral
// neighbourhood locates the octave. Chroma ties the harmonics together.
fn organVoice(n:f32)->f32{
    let pitch=36.+n;
    let u=((pitch-23.623683)*(128./109.62851)-0.5)/127.;
    let now=sampleHistory(u,0.);
    let held=sampleHistory(u,4.);
    let flute=pitchLight(pitch);
    // A cymbal lifts a whole bank of pipes. Let a note standing
    // above its neighbours travel farther than the surrounding wash.
    let bin=i32(round(127.*u));
    let bed=0.5*(amplitude(bin-3,0)+amplitude(bin+3,0));
    let peak=max(0.,now-bed);
    let note=now*(0.431+0.71*flute)+0.247*held+0.391*flute;
    return satur(note+0.793*peak);
}

fn organPose()->vec3f{
    let t=s.orbit.x;
    let a=0.239*t+3.93*edition(123.);
    return vec3f(0.319+0.149*sin(0.871*a)+0.119*s.poise.y,
                 0.383*cos(1.13*a)+0.13*s.poise.x,0.063*sin(a));
}
fn organBow(input:Joint,key:vec3u)->Joint{
    var j=input;
    if key.x==1u || key.x==2u {
        let voice=organVoice(f32(key.y));
        j.glow=voice;
        if key.x==2u {
            let pin=vec2f(-0.487,0.33);
            let y=pin+turn(j.p.yz-pin,0.051*voice);
            j.p=vec3f(j.p.x,y);
            j.n=vec3f(j.n.x,turn(j.n.yz,0.051*voice));
        }
    }else{
        j.glow=0.339*s.kit.x+0.439*s.lead.z+0.391*s.chord.w;
    }
    j.p.y-=0.263;
    j=rotateJoint(j,organPose());
    j.p*=0.591;
    return j;
}

fn organDye(x:CarvedCorner,rim:f32,r:vec3f)->vec3f{
    let p=x.local;
    let t=s.orbit.x;
    let deep=vec3f(0.029,0.011,0.061);
    let plum=vec3f(0.291,0.013,0.131);
    let ice=vec3f(0.057,0.637,1.491);
    let gold=vec3f(1.711,0.741,0.137);
    let ivory=vec3f(1.417,1.311,1.131);
    let blue=vec3f(0.057,0.039,0.317);
    let rose=vec3f(1.131,0.031,0.331);
    let offset=3.93*p.x+4.11*abs(p.x)-0.219*t;
    let gloss=pin(r.x-0.17*r.y-0.11,0.131);
    let sharp=pin(r.x+0.739*r.z-0.937,0.093);
    let key=x.aura;
    let hue=0.5+0.5*cos(offset+0.613*s.chord.y);
    let tint=mix(mix(rose,gold,hue),ice,0.41+0.41*sin(4.17*p.x+0.19*t));
    let metal=0.131+0.417*gloss+0.67*sharp+0.441*rim;
    if x.finish==6u {
        // The third local coordinate is height within this particular pipe.
        let y=satur(p.z);
        let d=vec4f(0.071+0.681*y);
        let rush=front(2u,d,0.237,0.539,p.x*0.49);
        let wave=front(0u,d,0.317,0.637,p.x*0.49);
        let puff=0.753*rush+0.679*wave;
        let stripe=pin(r.z+0.69*r.y-0.73,0.151);
        let downlight=mix(blue,ivory,0.17+0.531*y);
        let width=pin(y-0.209,0.131);
        let flute=0.5+0.5*sin(7.3*r.x+0.77*t+9.1*p.y+0.47*offset);
        let crest=pin(sin(7.71*r.x-5.31*y+0.311*t),0.19);
        let band=pin(y-0.953,0.009)+pin(y-0.279,0.011);
        let flue=mix(blue,downlight,0.711+0.271*flute)*metal;
        let streak=ice*crest*(0.073+0.41*puff)+gold*band*0.17+ivory*0.17*stripe;
        let chord=key*(0.173+0.613*width+1.237*sq(key));
        let gleam=(chord+puff)*(0.257+0.473*stripe+0.473*sq(y));
        return 0.691*flue+streak+tint*gleam;
    }
    if x.finish==7u {return ivory*(0.219+0.211*rim+0.133*gloss)+tint*key*1.339;}
    if x.finish==4u {return gold*(0.347+1.617*key+0.343*sharp);}
    if x.finish==1u {return gold*(metal+0.123*key)+ivory*0.17*sq(gloss);}
    if x.finish==3u {return ice*(0.511+0.93*key)+ivory*sq(gloss);}
    if x.finish==8u {
        let filigree=pin(sin(71.*p.y+3.1*sin(33.17*p.x)),0.33);
        return plum*(0.191+0.711*metal)+blue*filigree*(0.23+0.33*key);
    }
    return deep*(0.391+metal)+tint*(0.037*gloss+0.311*key*key);
}

fn organLoft(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let e=abs(x);
    let y=-0.239+0.491*x*x+0.097*sin(8.*x+0.53*t+4.119*z);
    let rise=note*(0.631+0.911*e);
    return vec2f(1.711*x*(1.-0.137*z),y+rise-0.119*z);
}
fn organFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(organLoft(x,z,note),0.931-0.271*z,2.93*abs(x)+2.611*z);
}
fn organOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return organLoft(2.*u-1.,k*0.713,note*0.411+scatter);
}

// Radial lead lines divide the panes of the window into twelve lights.
fn organRose(p:vec2f,t:f32)->vec3f{
    let d=length(p);
    let fall=1.-smoothstep(0.547,0.711,d);
    if fall<=0. {return vec3f(0.);}
    let a=atan2(p.y,p.x)+0.037*t;
    let phi=6.*a;
    let spoke=abs(cos(phi));
    let gap=abs(sin(phi))*d;
    let flute=abs(length(vec2f(spoke*d-0.31,gap*2.11))-0.147);
    let petal=abs(d-0.291-0.081*spoke);
    let cut=abs(fract(16.*d+2.17*spoke)-0.5);
    let glass=pin(cut,0.041)*smoothstep(0.11,0.23,d);
    let ray=pin(min(min(flute,gap),petal),0.019);
    let ring=pin(d-0.473,0.017)+pin(d-0.511,0.007);
    let blue=vec3f(0.013,0.139,1.091);
    let gold=vec3f(1.941,0.731,0.117);
    let red=vec3f(1.191,0.011,0.091);
    let pearl=vec3f(0.037,1.073,1.471);
    let cells=weaveCloud(p*vec2f(11.31,7.73)+0.071*t);
    let hue=0.5+0.5*cos(3.*a+7.13*d+t*0.41);
    let pane=mix(mix(blue,pearl,hue),red,smoothstep(0.437,0.613,cells));
    let changing=0.5+0.5*cos(4.*a-1.31*t+4.91*spoke);
    let chamber=mix(pane,pane.brg,0.611*changing);
    let lit=pitchLight(12.+a*(12./TAU));
    let light=chamber*(1.-0.977*ray)*(0.131+1.39*lit+0.317*cells+0.311*glass);
    let sun=pin(d,0.067)*(0.719+0.61*s.lead.y);
    let edge=1.-smoothstep(0.447,0.491,d);
    return fall*(light*edge+gold*(0.411*ring+sun+0.033*edge*ray));
}

@fragment fn organ(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,118u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=q.p;
    let pose=organPose();
    let d=p-vec2f(0.39*pose.y,0.467+0.11*pose.x);
    let dark=vec3f(0.029,0.017,0.083);
    let teal=vec3f(0.031,0.591,0.791);
    let brass=vec3f(1.47,0.591,0.139);
    let stone=vec3f(0.27,0.051,0.183);
    let fog=weaveCloud(p*vec2f(3.79,7.117)+0.131*t);
    let ribs=length(vec2f(abs(d.x)+0.693,max(0.,d.y+0.281)));
    let column=pin(sin(17.31*ribs),0.137);
    let haze=noise2(vec2f(13.73*d.x+1.41*d.y,0.139*t));
    var c=dark+stone*column*(0.117+fog)+teal*haze*fog*0.191;
    c+=organRose(d,t);
    c=inlay(p*0.749+vec2f(0.,-0.027),118u,c);
    let shaft=pin(d.x+0.217*d.y,0.313)*haze*sq(fog);
    c+=brass*(0.21+0.317*s.lead.y)*shaft+teal*0.081*pin(length(d),0.491);
    c+=brass*dust(11.93*p+vec2f(0.171,-0.291)*t,t);
    // Echo the arch of the console in the shadow below the window.
    let shade=pin(p.y+0.117-0.153*p.x*p.x,0.319);
    return expose(q,c*(1.-0.317*shade)/(1.+0.419*c));
}
