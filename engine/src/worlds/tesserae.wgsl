// A river of notes through an aperiodic pavement. The same curve cuts
// a channel in the stone and carries the sheet over the lowest tiles.
fn tesseraVein(x:f32)->f32{
    let t=s.orbit.x;
    let a=2.713*x-0.491*t+2.391*edition(112.);
    return 0.213*sin(a)+0.093*cos(5.13*x+0.417*t)+0.073*s.poise.y;
}
fn tesseraTip()->f32{
    return 0.789+0.266*sin(0.191*s.orbit.x+1.391*edition(112.))+0.063*s.pose.y;
}
fn tesseraTilt()->f32{
    return 0.269*cos(0.137*s.orbit.x+1.11*edition(112.));
}
fn tesseraProject(p:vec3f)->vec2f{
    let world=pose(p,-tesseraTip(),0.,tesseraTilt());
    return world.xy/((1.-0.249*world.z)*0.749);
}
fn tesseraCrease(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let sweep=0.531*sin(4.117*x+0.671*t-2.391*z);
    let u=1.417*x+0.219*z*sweep;
    let v=tesseraVein(u)+0.177*z;
    let height=0.019+(0.991+0.171*sweep)*note+z*(0.163+0.171*sweep);
    return tesseraProject(vec3f(u,v,height));
}
fn tesseraeFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(tesseraCrease(x,z,note),0.93-0.197*z,x*3.31+z*0.811);
}
fn tesseraeOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return tesseraCrease(u*2.-1.,k*0.417,0.231*note+scatter);
}

// The upper nibble gives the long diagonal in half decagon steps,
// leaving 10 bits per coordinate of the center. See tessera.py.
fn tesseraCenter(key:vec3u)->vec2f{
    let low=vec2u((key.x>>2u)&3u,key.x&3u);
    return (vec2f(4u*key.yz+low)-511.5)/256.;
}
fn tesseraMark(p:vec3f,key:vec3u)->vec3f{
    let local=turn(p.xy-tesseraCenter(key),-PI*0.1*f32(key.x>>4u));
    return vec3f(local,p.z);
}
fn raiseStone(input:Joint,key:vec3u)->Joint{
    var j=input;
    let t=s.orbit.x;
    let ed=edition(112.);
    let angle=0.141*t+ed*1.319;
    let center=turn(tesseraCenter(key),angle);
    let d=abs(center.y-tesseraVein(center.x));
    let r=length(center);
    let pitch=pitchLight(f32(key.x>>4u)+floor(r*3.));
    let bass=front(0u,vec4f(0.017+0.471*r),0.237,0.711,center.x*0.51);
    let treble=front(4u,vec4f(0.079+0.539*d),0.281,0.391,center.x*0.53);
    let wave=sin(8.319*r-1.719*t+ed)+0.43*cos(5.211*center.x+0.933*t);
    let hill=smoothstep(0.079,0.441,d);
    let level=-0.137+hill*(0.147+0.091*wave+0.179*pitch+0.149*bass)+0.059*treble;
    j.p.z+=level;
    j.glow=(0.271+0.73*hill)*(0.147+0.57*pitch+0.491*bass+0.339*treble);
    j=rotateJoint(j,vec3f(0.,0.,angle));
    return rotateJoint(j,vec3f(-tesseraTip(),0.,tesseraTilt()));
}

fn tesseraStone(x:CarvedCorner,r:vec3f)->vec3f{
    let slab=x.finish==8u;
    let size=select(vec2f(0.159593,0.051855),vec2f(0.135758,0.098634),slab);
    let p=x.local.xy/size;
    let depth=x.local.z;
    let f=abs(p.x)+abs(p.y);
    let side=1.-smoothstep(0.033,0.041,depth);
    let bevel=pin(depth-0.045,0.00271)*(1.-smoothstep(0.049,0.051,depth));
    let spot=pin(r.x+0.319*r.y+0.137*r.z,0.093);
    let wave=sin(11.317*p.x+1.731*sin(5.13*p.y));
    let grain=cos(17.31*p.x-0.511*wave+9.71*p.y);
    let bubbles=sin(13.11*p.y+1.711*grain+wave);
    let veins=pin(bubbles-0.319,0.211);
    let dark=vec3f(0.009,0.011,0.033);
    let copper=vec3f(1.731,0.813,0.231);
    let lapis=vec3f(0.029,0.119,0.651);
    let jade=vec3f(0.049,0.729,0.417);
    let stone=select(jade,lapis,slab);
    let light=satur(x.aura*1.071);
    let flame=pin(wave+0.197*grain,0.163);
    let cut=pin(f-0.651,0.033);
    let jewel=length(p*vec2f(1.,0.79));
    let bead=pin(jewel-0.279,0.031);
    let glint=pin(jewel,0.167);
    let dye=stone*(0.193+0.121*wave+0.059*grain+0.511*light);
    let fleck=(flame+0.491*veins)*(0.163+0.391*light)*stone;
    let lip=copper*(0.071+0.37*light+0.131*spot);
    let cold=mix(lapis,jade,0.731);
    let seam=copper*0.39*cut*(0.217+0.971*light)+bead*light*mix(cold,copper,light);
    let enamel=dye+fleck+seam+lip*bevel*(0.731+1.71*spot);
    let lit=enamel*(0.511+0.571*light)+glint*cold*(0.231+1.831*sq(light));
    let edge=pin(depth-0.013,0.006);
    return mix(lit,dark+stone*0.057+copper*edge*(0.131+0.61*light),side);
}

@fragment fn tesserae(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,107u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=q.p;
    let pool=weaveCloud(2.713*p+vec2f(0.133*t,edition(112.)));
    let light=vec3f(1.181,0.441,0.091);
    let ink=vec3f(0.037,0.011,0.071);
    let sun=vec2f(0.491*cos(0.317*t),0.319*sin(0.431*t));
    let hot=pin(length(p-sun),0.413);
    var c=ink*(0.731+pool)+light*hot*pool;
    c=inlay(0.749*p,107u,c);
    c*=0.769+0.39*pool+hot*(0.447+0.39*s.lead.y);
    return expose(q,c/(1.+0.241*c));
}
