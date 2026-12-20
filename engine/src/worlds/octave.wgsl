// A twist travels along each arm at a slightly different rate. The cups
// carry the same arc coordinate as the cross-section they grow out of.
fn octaveYaw()->vec3f {
    let t=s.orbit.x;
    let seed=edition(87.)*1.713;
    let tilt=0.239*sin(0.371*t-0.731*seed)+0.091*s.poise.y;
    let roll=0.231*sin(0.317*t+seed)+0.087*s.poise.x;
    return vec3f(tilt,0.471*cos(0.267*t+seed)+0.061*s.diction.w,roll);
}
fn octaveRest()->vec3f {
    let t=s.orbit.x;
    return vec3f(0.143*sin(0.317*t)+0.061*s.poise.x,0.079+0.057*cos(0.53*t),0.);
}
fn swimOctave(input:Joint,key:vec3u)->Joint {
    var j=input;
    let t=s.orbit.x;
    let base=vec3f(-0.067,0.073,0.019);
    j.glow=0.193*satur((0.811-input.p.y)*1.319);
    if key.x==1u {
        let i=f32(key.y);
        let u=f32(key.z)/255.;
        let side=select(-1.,1.,i>3.5);
        let phase=1.131*t+1.617*i+edition(87.);
        let k=smoothstep(0.,0.631,u);
        let reach=front(0u,vec4f(0.097+0.531*u),0.261,0.593,side);
        let motion=0.39+s.transport.w*0.61;
        let sway=0.117*sin(phase-4.9*u)+0.113*cos(0.83*phase-1.39*u);
        let curl=0.063*reach+0.077*cos(0.49*phase-4.19*u)*s.poise.z;
        let bank=(sway+curl)*k*motion;
        let roll=0.391*k*sin(0.819*phase-3.171*u)*motion;
        let bend=0.151*k*sin(phase-2.797*u);
        j.p-=base;
        j=rotateJoint(j,vec3f(roll,bend,bank));
        j.p+=base;
        // The last coil is free to drift even when the upper arm pauses.
        let tip=smoothstep(0.417,1.,u);
        j.p+=vec3f(0.131*cos(phase+4.573*u),0.119*sin(0.779*phase+2.97*u),0.)*tip;
        j.glow=0.193+0.781*u;
    }
    j=rotateJoint(j,octaveYaw());
    let size=0.817+0.049*cos(0.239*t)+0.051*s.feeling.x;
    j.p=j.p*size+octaveRest();
    // Fold the highest part of a reach back into the water. Start with
    // unit slope so the arm, the web and the cups never part at this lip.
    let w=1.-0.249*j.p.z;
    let rise=max(0.,j.p.y/w-0.511);
    j.p.y-=w*rise*(1.-inverseSqrt(1.+sq(rise/0.439)));
    return j;
}

// A dark cloud with a bright margin runs from mantle to arm tips on low
// strokes. The smaller iridescent rings stay fixed in the skin.
fn octopusSkin(x:CarvedCorner,n:vec3f,r:vec3f,rim:f32)->vec3f {
    let p=x.local;
    let t=s.orbit.x;
    let d=x.aura;
    let travel=front(0u,vec4f(0.651*d),0.179,0.617,0.);
    let leading=front(0u,vec4f(0.651*d-0.093),0.123,0.617,0.);
    let flash=front(4u,vec4f(0.651*d),0.183,0.517,0.);
    let gold=vec3f(1.83,0.817,0.121);
    let cyan=vec3f(0.139,1.047,1.43);
    let iris=dot(n,vec3f(0.361,0.83,0.437));
    let key=max(0.,iris);
    let glimmer=pin(r.y+0.119*r.x-0.711,0.093);
    let caustic=0.19+0.61*sq(key)+0.37*glimmer;
    if x.finish==0u {return vec3f(0.011,0.007,0.027)+cyan*glimmer*0.117;}
    if x.finish==1u {return gold*(0.671+0.79*caustic)+vec3f(1.27,0.27,0.051)*s.lead.y;}
    if x.finish==3u {return cyan*(0.79+1.23*glimmer+0.417*s.lead.y);}
    let veins=cos(14.17*p.x+18.3*p.y+11.191*p.z+0.619*sin(17.*p.y-9.*p.z));
    if x.finish==2u {
        let cup=0.163+rim*1.97+0.611*glimmer+0.83*flash;
        return mix(cyan,gold,0.27+0.241*veins)*cup*(0.71+0.351*key+0.73*leading);
    }
    let cells=sin(67.7*p.x+34.31*p.z+1.19*veins);
    let ripple=sin(57.81*p.y+33.71*p.z+1.739*veins);
    let dots=sq(cells)+sq(ripple);
    let ocellus=pin(dots-0.349,0.163);
    let pore=pin(dots,0.182);
    let passing=sin(7.81*p.y+3.71*p.x+1.417*veins-0.53*t+1.83*s.chord.x);
    let shade=vec3f(0.073,0.017,0.23);
    let skin=mix(shade,vec3f(1.137,0.137,0.091),0.5+0.49*passing);
    let fleck=0.117+0.261*pore+0.371*ocellus+0.157*veins;
    let blue=0.51+0.47*cos(1.83*veins+3.71*rim-0.261*t+1.73*s.tone.z);
    let under=mix(vec3f(0.171,0.019,0.393),vec3f(0.011,0.247,0.253),blue);
    let glow=mix(gold,cyan,blue);
    let floe=cos(47.3*p.x-13.7*p.y+18.97*p.z+3.17*veins);
    let incise=pin(floe+0.39*cells,0.211);
    let tide=sin(2.19*passing-0.681*t+3.1*rim-4.57*d);
    let halo=pin(dots-0.677,0.137)*sq(0.5+0.49*tide);
    var c=skin*(caustic+0.17+0.37*fleck)+under*(0.53+0.29*veins);
    c+=glow*(0.79*rim+0.319*glimmer+0.571*ocellus*(0.39+s.lead.y));
    c+=cyan*0.417*halo+gold*incise*fleck*(0.51+0.43*tide);
    c*=1.-0.79*satur(travel);
    c+=glow*(0.27+1.493*caustic)*(leading+0.367*flash);
    return c/(1.+0.247*c);
}

// The forward edge hangs between two drifting curls. Faster notes
// tighten the tips while the low end makes a deep impression below.
fn octaveWake(x:f32,z:f32,note:f32)->vec2f {
    let t=s.orbit.x;
    let u=abs(x);
    let lift=smoothstep(0.453,0.974,u);
    let roll=smoothstep(0.691,1.,u);
    let a=5.31*roll-1.71+z*1.31+0.39*sin(t*0.473+3.71*x);
    let pulse=0.191*sin(0.531*t+3.27*x+edition(87.));
    let stream=0.089*cos(x*6.73-t*0.64+2.1*z);
    let arc=x*(1.61+0.173*z)-0.39*sign(x)*roll;
    let trough=-0.641-0.29*z+(0.64+pulse)*lift+stream-note;
    let tip=(0.239+0.237*z+0.41*note+0.31*pulse)*lift*vec2f(sign(x)*cos(a),sin(a));
    let path=vec2f(arc,trough)+tip;
    return turn(path,octaveYaw().z*0.47)+0.61*octaveRest().xy;
}
fn octaveFold(x:f32,z:f32,note:f32)->Fold {
    return Fold(octaveWake(x,z,note),0.781-0.19*z+0.13*sin(6.*x+z),6.7*x+1.89*z);
}
fn octaveOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    return octaveWake(2.*u-1.,k*0.39,0.23*note+scatter);
}

@fragment fn octave(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,82u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let lift=0.7+0.191*cos(0.311*t+edition(87.));
    let offset=0.417*cos(0.121*t)+0.123*s.poise.x;
    let water=vec3f(0.011,0.531,0.87);
    let cyan=vec3f(0.051,1.111,1.163);
    let violet=vec3f(0.399,0.079,0.741);
    let silt=weaveCloud(2.49*p+vec2f(-0.037*t,0.093*t));
    let rock=weaveCloud(p*vec2f(4.71,6.37)+2.117*silt);
    let shine=pin(length((p-vec2f(offset,0.73))*vec2f(0.79,1.)),0.73);
    let dawn=0.371+0.149*s.tone.y+0.31*sq(silt);
    let elevation=1.29-p.y;
    let bend=0.5*(elevation+sqrt(sq(elevation)+0.39));
    let ray=(p.x-offset)/(bend+0.53);
    let lane=noise2(vec2f(ray*11.3+3.017,t*0.31));
    let beam=noise2(vec2f(ray*47.1-0.07*t,t*0.27));
    let prism=pin(cos(ray*73.3+lane*5.141+0.241*t),0.379);
    let caustic=sq(lane)*(0.391*prism+0.971*beam);
    let depth=smoothstep(-0.79,1.31,p.y);
    var c=vec3f(0.013,0.013,0.067)+violet*(0.067+0.39*silt*rock);
    c+=water*dawn*shine+(cyan+violet*0.171)*caustic*depth*sq(silt+0.19);
    let surface=p.y-lift-0.391*rock;
    let film=pin(surface,0.107)*sq(0.71+0.47*silt);
    let glint=pin(cos(53.*p.y+3.79*silt-1.11*t+0.61*sin(13.*p.x-0.37*t)),0.291);
    let lid=smoothstep(-0.041,0.289,surface);
    c=mix(c,water*(0.19+0.29*silt)+cyan*glint*(0.131+0.51*caustic),lid);
    c+=cyan*film*(0.071+0.841*caustic)*shine;
    let ridge=abs(p.x+0.171*cos(2.371*p.y+0.137*t))-0.31*p.y;
    let reef=smoothstep(1.23,2.01,ridge+rock*0.57)*smoothstep(-0.27,0.97,-p.y);
    let edge=pin(reef-0.107,0.091)*sq(rock);
    c=mix(c,vec3f(0.016,0.011,0.059)+violet*0.13*silt,reef);
    c+=water*edge*(0.391+0.57*s.lead.y);
    let drift=p*23.3-vec2f(0.117,0.313)*t;
    c+=cyan*dust(drift,t)*(0.417+silt);
    c=inlay(p,82u,c/(1.+0.439*c));
    c+=cyan*dust(9.31*p-vec2f(0.071,0.431)*t,1.39*t)*(0.29+0.423*s.kit.z);
    return expose(q,c);
}
