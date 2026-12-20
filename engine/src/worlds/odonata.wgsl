// A hover in extreme slow motion. Fore and hind wings counterstroke,
// then catch up to each other as the skimmer accelerates across the pond.
fn odoCurrent()->f32{
    return 0.511*s.orbit.x+2.39996*edition(108.)+0.211*sin(s.orbit.x*0.731);
}
fn odoSkim()->vec2f{
    let phase=odoCurrent();
    let dash=tanh(2.271*sin(phase));
    let arc=cos(1.39*phase+0.31);
    return vec2f(0.173+0.419*dash+0.093*s.pose.x,0.061+0.053*arc+0.057*s.poise.y);
}
fn flyOdo(input:Joint,key:vec3u)->Joint{
    let t=s.orbit.x;
    let phase=odoCurrent();
    let speed=1.-sq(tanh(2.271*sin(phase)));
    var j=input;
    let side=select(-1.,1.,key.z!=0u);
    let fore=key.x==1u;
    if fore || key.x==2u {
        let socket=vec3f(select(0.013,0.139,fore),side*0.049,0.067);
        let beat=3.93*t+0.411*sin(t*1.27)+0.311*s.poise.w;
        let offset=select(PI*(1.-speed),0.,fore);
        let lift=sin(beat+offset);
        let flap=side*(0.071+(0.461+0.1*satur(s.lead.z+speed))*lift);
        j.p-=socket;
        j=rotateJoint(j,vec3f(flap,0.,0.));
        j.p+=socket;
        let reach=abs(input.p.y);
        let light=front(4u,vec4f(reach*0.531),0.183,0.391,side);
        j.glow=0.09+0.113*lift+0.731*light+0.091*s.kit.z;
    }else if key.x==3u {
        let tip=max(0.,-input.p.x-0.173);
        let curve=vec2f(0.123*sin(1.33*phase),0.081*sin(1.31*t)+0.049*s.poise.y);
        j.p+=vec3f(0.,curve*sq(tip));
        let note=pitchLight(f32(key.y)+s.feeling.x);
        j.glow=0.171+0.81*note+front(0u,vec4f(tip*0.581),0.261,0.71,0.);
    }else{
        j.glow=0.171+0.51*s.lead.y;
    }
    let bank=0.571+0.351*cos(phase)+0.081*s.poise.z;
    let tilt=0.047+0.311*sin(0.69*phase)+0.173*speed;
    let turnAngle=0.471*sin(1.147*phase)+0.157+0.071*s.pose.y;
    j=rotateJoint(j,vec3f(bank,tilt,turnAngle));
    j.p*=0.579+0.039*sin(0.87*phase);
    return j;
}

fn odoWings(x:CarvedCorner,c:vec3f,rim:f32,r:vec3f)->vec3f{
    let p=x.local;
    let teal=vec3f(0.037,1.071,0.731);
    let brass=vec3f(1.551,0.681,0.119);
    let ink=vec3f(0.017,0.019,0.059);
    if x.finish==5u {
        let span=abs(p.y);
        let film=11.3*span+23.7*p.x+5.73*r.z+0.61*s.orbit.x;
        let oil=0.523+0.487*cos(film+vec3f(0.,2.093,4.19));
        let cell=p.xy*vec2f(133.1,109.3);
        let screen=sin(cell.y+0.43*sin(cell.x))+sin(cell.x+0.47*sin(cell.y));
        let wall=pin(screen+0.23,0.271);
        let facet=pin(0.3+r.x-0.311*r.z,0.187);
        let shine=0.291+0.653*wall+0.571*rim+1.41*facet;
        let nacre=vec3f(0.551,0.789,1.01)*pin(r.x+0.173*r.y,0.147);
        return oil*shine*1.279+nacre+teal*0.139+(brass+teal)*(0.091+0.31*wall+0.737*x.aura);
    }
    if x.finish==6u {
        let cell=p.xyz*217.;
        let lattice=sin(cell.x+0.5*cell.y)+sin(cell.y-0.5*cell.z)+sin(cell.z+0.5*cell.x);
        let gleam=pin(r.x+0.47*r.y,0.267);
        let hue=mix(brass,teal,smoothstep(0.019,0.157,p.z));
        return ink+hue*(0.39+0.871*gleam+0.089*lattice+0.731*rim);
    }
    if x.finish==1u {return 0.739*c+brass*(0.493+0.399*rim+0.779*x.aura);}
    if x.finish==3u {return teal*(0.911+1.671*x.aura)+brass*0.31*rim;}
    if x.finish==2u {return ink+0.229*c+teal*(0.091+0.23*rim);}
    if x.finish==4u {return vec3f(1.143,0.089,0.131);}
    return ink+0.111*c;
}

// The newest wave forms under the abdomen. Old circles expand across
// the surface and steadily lose contact with the animal's position.
fn odoDrop()->vec2f{
    return odoSkim()-vec2f(0.221,0.613+0.029*sin(1.37*odoCurrent()));
}
fn odoWave(x:f32,z:f32,note:f32)->vec2f{
    let a=PI*x-1.713+0.29*sin(odoCurrent());
    let n=vec2f(cos(a),sin(a));
    let wave=sin(7.*a+0.891*s.orbit.x-11.*z);
    let radius=0.683+0.891*z+0.039*wave+0.391*note;
    let drop=odoDrop()*vec2f(1.-0.49*z,1.);
    let ripple=n*radius*vec2f(1.27,0.237+0.021*wave);
    let crest=vec2f(-0.147*x,0.913-0.391*n.y)*note;
    return drop+turn(ripple,0.059*cos(odoCurrent()))+crest;
}
fn odonataFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(odoWave(x,z,note),0.94-0.311*z,4.33*x+0.713*z);
}
fn odonataOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return odoWave(2.*u-1.,k*0.531,0.249*note+scatter);
}

fn odoRain(p:vec2f,seed:f32)->f32{
    let bin=floor(p);
    let id=seedAt(bin+seed);
    let phase=fract(id*11.31+s.orbit.x*0.613);
    let edge=fract(p)-0.5;
    let pos=edge+(fract(vec2f(49.11,7.13)*id)-0.5)*0.291;
    let r=length(pos);
    let rim=pin(r-0.381*phase,0.009)+0.39*pin(r-0.291*phase,0.019);
    let fall=smoothstep(0.,0.113,phase)*(1.-smoothstep(0.277,0.979,phase));
    let light=front(4u,vec4f(0.091+0.511*id),0.211,0.491,0.);
    return smoothstep(0.611,0.891,id)*fall*rim*(0.21+0.471*light);
}

@fragment fn odonata(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,103u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let seed=edition(108.);
    let d=p-odoSkim();
    let water=(p-odoDrop())*vec2f(0.751,2.691);
    let radius=length(water);
    let wake=radialWake(radius);
    let tide=sin(33.1*radius-3.13*t);
    let pool=vec2f(p.x-0.137*t+seed,p.y*3.71);
    let eddy=weaveCloud(pool*1.691);
    let small=noise2(3.171*pool+vec2f(t*0.491,eddy));
    let bright=vec3f(0.331,1.137,0.953);
    let hot=vec3f(1.611,0.671,0.117);
    let ink=vec3f(0.031,0.037,0.131);
    let tideLight=0.25*(tide+wake)*pin(radius-0.61,0.49);
    let waves=eddy+0.373*small+0.141*tideLight;
    let field=vec2f(1.71*p.x+seed+0.511*waves,1.931*p.y+0.973*waves);
    let swirls=weaveCloud(field+vec2f(0.031*t,0.13*waves));
    let glint=pin(swirls-0.561,0.039);
    let shine=pin(d.x+0.313*waves+0.631*d.y-0.49,0.471);
    let poolColor=mix(vec3f(0.007,0.121,0.147),ink,small);
    var c=poolColor*(0.491+waves+0.811*sq(eddy));
    c+=mix(bright,hot,glint)*sq(shine)*sq(eddy)*(0.511+0.63*glint+0.211*wake);
    c+=bright*sq(swirls)*glint*(0.39+0.53*sq(waves));
    let rings=odoRain(p*vec2f(1.431,3.931)+0.017*eddy,seed);
    c+=bright*(0.161+wake)*tideLight*tideLight+hot*rings;
    let shadow=(d+vec2f(0.191,0.471))*vec2f(1.21,2.311)+0.073*(waves-0.5);
    if all(abs(shadow)<PLATE) {
        let uv=shadow*vec2f(0.5,-0.5)/PLATE+0.5;
        c*=1.-0.691*projectedSample(uv,103u).a;
    }
    c*=1.-0.491*pin(length(d),0.449);
    c=inlay(d,103u,c);
    let mote=p*7.61+vec2f(-t*0.31,0.411*sin(1.91*p.x+0.573*t));
    c+=hot*dust(mote,t)*(1.057+1.391*s.rhythm2.y);
    return expose(q,c/(1.+0.247*c));
}
