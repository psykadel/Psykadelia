// A river between sliding fields of enamel. The apparent drift of the
// patterned edges is a luminance cue. The motion of the field is slow.
fn scintillaTurn()->f32{
    return 0.461*cos(0.213*s.orbit.x+1.93*edition(124.))+0.197*s.poise.w;
}
fn scintillaRiver(x:f32)->f32{
    let t=s.orbit.x;
    return 0.197*sin(2.91*x+0.419*t)+0.159*cos(1.73*x-0.271*t)+0.081*s.poise.y;
}
fn scintillaPath(x:f32,z:f32,note:f32)->vec2f{
    let u=1.419*x+0.113*sin(3.91*z+0.71*s.orbit.x)*z;
    let y=scintillaRiver(u)-0.1685+0.337*z+0.137*z*sin(1.71*u+2.91*z);
    return turn(vec2f(u,y+0.671*note),scintillaTurn());
}
fn scintillaFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(scintillaPath(x,z,note),0.891-0.197*z,1.71*x+3.73*z);
}
fn scintillaOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return scintillaPath(2.*u-1.,0.71*k,0.341*note+scatter);
}

// Choose the nearest centre between two staggered rows.
fn enamelTile(p:vec2f)->vec2f{
    let pitch=vec2f(1.,1.7320508);
    let a=p-pitch*floor(p/pitch+0.5);
    let b=p-pitch*(floor(p/pitch)+0.5);
    return select(a,b,dot(b,b)<dot(a,a));
}
fn scintillaFoil(phase:f32,w:f32,ink:vec3f,light:vec3f)->vec3f{
    let a=TAU*phase;
    let x=sin(a);
    let y=cos(a);
    let cut=smoothstep(-w,w,x);
    let seam=smoothstep(-w,w,y);
    let dark=vec3f(0.004,0.003,0.014);
    let pearl=vec3f(1.193,1.11,1.017);
    let lead=mix(light,dark,seam);
    let trail=mix(pearl,ink,seam);
    return mix(lead,trail,cut);
}
@fragment fn scintilla(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,119u);
    if q.gain<=0. {return vec4f(0.);}
    let p=turn(q.p,-scintillaTurn());
    let t=s.orbit.x;
    let v=0.197*t+1.79*edition(124.);
    let river=p.y-scintillaRiver(p.x);
    let lift=smoothstep(-0.613,0.613,river)-0.5;
    let zoom=1.169+0.237*cos(1.319*v)+0.079*s.poise.y;
    let u=p+vec2f(0.197*sin(2.831*p.y+v),0.23*sin(2.41*p.x-v));
    let y=turn(u+vec2f(0.731*lift,0.),0.437*sin(v)*lift+0.147*sin(2.913*length(p)-v));
    let grid=y*zoom+vec2f(0.21*v,-0.41*cos(v));
    let delta=enamelTile(grid);
    let cell=grid-delta;
    let seed=seedAt(floor(2.*cell+0.5)+2.11*edition(124.));
    let d=length(delta);
    let high=front(4u,vec4f(d),0.191,0.391,sin(4.31*cell.x));
    let low=front(0u,vec4f(0.29*abs(river)),0.271,0.617,clamp(p.x,-1.,1.));
    let energy=0.591*low+0.47*high;
    let hue=0.5+0.5*cos(3.717*seed+0.739*t+1.79*cell.y);
    let note=pitchLight(floor(seed*12.));
    let a=atan2(delta.y,delta.x)+0.071*cos(1.371*v+4.17*seed);
    let w=d+0.013*sin(6.*a+4.97*d+2.*seed)*smoothstep(0.031,0.191,d);
    let width=0.119+0.009*sin(v+4.71*seed)+0.003*note;
    let along=w/width;
    let n=floor(along);
    let hand=select(-1.,1.,fract(0.5*n+seed)>0.5);
    let band=fract(along)-0.5;
    let radius=sq(1.-4.*band*band);
    let angle=hand*(4.+2.*n)*a/TAU+0.097*band+0.193*radius;
    let sheen=0.5+0.5*cos(3.*a+d*4.91+0.37*t+3.71*seed);
    let yellow=vec3f(0.913,0.417,0.021);
    let orchid=vec3f(0.879,0.039,0.297);
    let teal=vec3f(0.017,0.491,0.713);
    let jade=vec3f(0.117,0.713,0.191);
    let light=mix(mix(yellow,orchid,sheen),mix(teal,jade,sheen),hue);
    let ink=mix(vec3f(0.111,0.011,0.251),vec3f(0.007,0.117,0.217),hue);
    let filterSize=fieldPixel()*zoom;
    let aa=clamp((0.211+filterSize*23.9)*(1.+0.149*n),0.141,0.91);
    let foil=scintillaFoil(angle,aa,ink,light);
    let ridges=pin(abs(band)-0.419,0.037);
    let edge=pin(abs(band)-0.457,0.029);
    let rim=pin(d-0.437,0.017);
    let hot=pin(sin(6.*a+0.719*t-2.17*band),0.171);
    let plate=0.491+0.517*note+0.69*energy;
    let pearl=vec3f(1.193,0.571,0.171);
    let blue=vec3f(0.013,0.061,0.331);
    let pearlRim=mix(blue,pearl,hue);
    var c=ink*0.13+foil*radius*plate+pearlRim*(0.17*ridges+0.31*edge)*plate;
    let border=1.-smoothstep(0.389,0.491,d);
    let core=smoothstep(0.037,0.117,w);
    c=c*border*core+light*(0.39*rim+0.737*note*pin(d,0.047)+0.393*hot*ridges)*border;
    let shade=pin(river,0.231);
    c+=pearl*hot*(rim+pin(d,0.079))*(0.139+0.43*energy)*border;
    c=c*(1.-0.89*shade)+blue*0.219*shade*shade;
    return expose(q,c/(1.+0.39*c));
}
