// Grotto • an endless molten passage. A gyroid repeats exactly once
// every sixteen beats. On its central track the field stays positive
// whatever the phase, leaving room to breathe even during a bass drop.
struct Grotto { eye:vec3f, tilt:f32, sway:vec2f, lens:f32, mouth:f32 }
fn gyroidFlight()->Grotto{
    let t=s.orbit.x;
    let alt=2.39996*edition(46.);
    let phase=TAU*fract(s.wheel.x/16.);
    let roll=TAU*fract(s.wheel.z/8.)+0.119*t;
    let r=0.103+0.037*s.pose.z;
    let eye=vec3f(0.5*PI+r*cos(roll),r*sin(roll),phase+alt);
    let shift=vec2f(0.191*sin(phase+0.717)+0.109*s.pose.x,0.173*cos(phase)+0.051*s.poise.y);
    let lens=1.217+0.17*cos(0.31*t+alt)+0.109*s.melody.x;
    let aperture=0.039+0.147*sin(0.319*t)+0.061*s.chapter.w;
    return Grotto(eye,roll,shift,lens,aperture);
}
fn gyroid(p:vec3f)->f32{
    let a=sin(p);let b=cos(p);
    return dot(a,b.yzx);
}
fn throat(g:Grotto,a:f32,z:f32,note:f32)->vec2f{
    let space=0.5+0.5*cos(3.*a+g.eye.z+0.61*z);
    let depth=1.56+2.73*z+0.31*space;
    let axis=vec2f(cos(a),sin(a));
    let probe=g.eye+vec3f(axis,depth);
    let force=gyroid(probe)-g.mouth;
    let tag=edition(46.)*2.39996;
    let ribs=4.+floor(2.07-2.03*cos(tag));
    let phase=ribs*a-0.31*s.orbit.x-1.39*z;
    let tide=TAU*fract(s.wheel.z/3.);
    let tooth=(0.119+0.049*s.poise.z)*cos(phase)+0.047*sin(2.*phase+3.1*z-tide);
    let chord=pitchLight(12.*fract((a+tag+0.39*z)/TAU))*s.tonality.z;
    let crest=(0.593+0.131*chord-0.204*z)*note;
    let r=0.756+0.167*force+tooth+crest;
    return turn(g.lens*(r*axis/depth-g.sway),g.tilt);
}
// Give up to a quarter of the available radius to the loudest peaks.
// The fourth-power norm rounds the corners so the wire can turn smoothly.
// Measure the available room after the lens moves, but stay in mesh coordinates.
fn grottoFit(p:vec2f,weight:f32)->vec2f {
    let c=camera(center()).xy;
    let ray=camera(p).xy-c;
    let edge=ray/max(vec2f(0.21),0.97-sign(ray)*c);
    let span=sqrt(sqrt(dot(edge*edge,edge*edge)));
    let excess=max(0.,span-0.75);
    let t=4.*excess;
    let bend=excess*(1.-inverseSqrt(1.+t+t*t));
    return p-(p-center())*(weight*bend/max(0.01,span));
}

fn grottoFold(x:f32,z:f32,note:f32)->Fold{
    let g=gyroidFlight();
    let tag=edition(46.)*2.39996;
    let hand=select(-1.,1.,cos(tag)>0.);
    let a=PI*x+0.173*s.orbit.x+tag+hand*(0.73+s.poise.z*0.971)*z;
    let light=0.63+0.35*cos(4.*a+g.eye.z+1.19*z);
    let p=throat(g,a,z,note);
    return Fold(p,0.43+0.51*light,7.31*x+3.71*z+light);
}
fn grottoOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let g=gyroidFlight();
    // In a compact window many old notes share a pixel. Limit the
    // excursions of these echoes without touching the foreground.
    let reach=mix(0.067,0.39,smoothstep(290.,971.,s.view.y));
    return throat(g,TAU*u,k*0.837,reach*note+scatter);
}
fn cavernSky(d:vec3f,t:f32)->vec3f {
    // Beyond the lateral openings the horizon follows rotation only.
    let p=2.*d.xy/(1.+d.z);
    let tag=2.39996*edition(46.);
    let c=turn(p,tag);
    let flow=c*2.74+vec2f(0.091*t,-0.037*t);
    let vapor=noise2(flow*1.87);
    let light=weaveCloud(flow*4.31+1.21*vapor);
    let rise=0.41*sin(3.31*c.y+2.07*c.x+1.07*sin(3.73*c.x+0.17*t));
    let ripple=rise+0.631*(vapor-0.5)+0.64*(light-0.5);
    let band=pin(ripple,0.17);
    let fire=pin(ripple,0.037);
    let swirl=0.51+0.49*sin(4.61*c.x-2.1*c.y+t*0.127+tag);
    let ether=mix(vec3f(0.007,0.281,1.87),vec3f(0.67,0.013,1.13),swirl);
    let glow=mix(vec3f(0.041,0.93,1.37),vec3f(1.61,0.119,0.47),satur(1.73*vapor-0.37));
    let wisp=0.0031+0.093*sq(vapor)*light+0.079*band*light;
    let stars=dust(c*17.7,0.47*t);
    let points=vec3f(1.17,1.31,1.87)*(1.39*stars)*(0.56+band+0.61*s.rhythm2.x);
    return wisp*ether+(0.059*band+0.231*fire)*glow*sq(light)+points;
}
// Measure the same outgoing drum front on the walls and in the dust.
fn grottoWave(d:vec3f,side:f32)->f32 {
    let r=length(d.xy);
    let dist=0.061+1.41*r/(1.+1.11*r);
    return front(0u,vec4f(dist),0.139,0.408,0.71*side)*s.transport.w;
}
// Travel uniformly in log radius. The perceived gaps expand as we
// approach each arch. A sung phrase opens the central aperture.
fn grottoDeep(d:vec3f,t:f32,px:f32,wake:f32,side:f32)->vec3f {
    let p=d.xy;
    let r=length(p);
    let tag=2.39996*edition(46.);
    var far=vec3f(0.);
    if r>0.281 {far=cavernSky(d,t);}
    if r>0.578 {return far;}
    let gust=front(4u,abs(s.glint-3.71*r)*0.73,0.24,0.193,0.42*side);
    let swell=smoothstep(0.081,0.87,0.81*s.gesture.z+0.73*s.poise.z)*s.transport.w;
    let pitch=1.+0.169*s.melody.x+0.138*s.feeling.w+0.076*wake+0.086*swell;
    let x=r/pitch;
    let a=atan2(p.y,p.x+0.00001)+0.109*t;
    let depth=log(max(x,0.013)*6.71);
    let rate=TAU*fract(s.wheel.y/4.);
    let gate=TAU*fract(s.wheel.z/8.);
    let fuel=0.5+0.5*cos(a*3.+depth*2.1+0.36*t);
    let scale=1.17*px/max(r,0.011);
    let pupil=0.017+(0.051-0.009*wake)*swell;
    let curtain=smoothstep(pupil,pupil+0.029,x);
    let shape=0.5-0.5*cos(tag);
    let order=6.+floor(5.*shape);
    let mirror=select(-1.,1.,sin(tag+0.13)>0.);
    let thread=mirror*order*a;
    let chord=pitchLight(12.*fract(a/TAU))*s.tonality.z;
    let gold=vec3f(1.96,0.56,0.011);
    let cyan=vec3f(0.023,1.21,1.88);
    let rose=vec3f(1.67,0.021,0.35);
    let ink=vec3f(0.003,0.013,0.16);
    let dye=mix(cyan,rose,0.5+0.48*sin(2.*a+depth*2.4+t*0.51+tag));
    let opal=mix(cyan,gold,0.26+0.23*sin(9.*a+depth*4.1+t+tag));
    let curl=thread-(5.41-3.71*swell)*depth+gate+0.103*s.poise.z;
    let phase=depth*mix(16.8,10.7,shape)-rate-0.31*t+(0.76+0.63*swell)*sin(curl);
    let pane=cos(curl+0.52*sin(phase)+0.19*s.melody.y);
    let lace=0.5+0.5*cos(3.*curl+2.*phase+1.69*pane);
    let crevice=0.5+0.5*cos(2.*phase+3.*pane);
    let flare=(0.44+0.481*shape+0.43*swell)*pane+0.28*sin(2.*curl+phase);
    let wave=phase+0.91*flare;
    let ridge=streakAt(cos(wave)-0.43,0.137,11.1*scale);
    let shade=0.5+0.5*cos(wave);
    let rib=streakAt(pane+0.61,0.164,7.3*scale);
    let gem=streakAt(pane+0.95,0.18,7.3*scale)*streakAt(cos(wave+0.58)-0.84,0.34,7.*scale);
    let bar=0.5+0.5*cos(curl+2.23*depth);
    let glass=mix(dye,gold,0.27+0.49*bar)*sq(shade);
    let light=0.09+0.76*chord+0.73*wake;
    let shine=0.91*opal*ridge+1.98*gold*gem+0.41*dye*rib;
    let tint=0.11*ink+curtain*(shine*(0.49+light)+glass*(0.11+0.38*light)+gust*opal*rib*1.36);
    let lantern=pin(x,0.0087+0.003*s.lead.z);
    let stone=0.5+0.5*cos(2.*thread+gate+1.07*t);
    let cut=0.004*swell*sin(2.*thread+gate);
    let edge=x-pupil+cut;
    let flareRing=streakAt(edge,0.0039,1.19*px);
    let flame=(0.61-0.56*swell)*lantern+((0.173+0.49*stone)*swell+0.133)*flareRing;
    let source=flame*mix(vec3f(1.67,1.21,0.71),gold,smoothstep(0.,0.066,x))*(0.86+0.59*s.melody.z+1.31*wake);
    let veil=0.036+0.023*fuel+0.076*wake;
    let glints=streakAt(cos(wave+1.31+0.69*pane)-0.91,0.093,13.1*scale)*sq(lace);
    let fringe=streakAt(cos(2.*curl+1.96*pane)-0.71,0.18,9.1*scale)*sq(crevice);
    let embroidery=(1.73*glints+0.71*fringe)*(0.41+0.69*chord+0.59*gust);
    let rain=mix(rose,cyan,fuel)*embroidery*curtain;
    let web=cos(curl)+0.5*cos(2.*phase)+cos(curl+phase+0.71*pane);
    let arch=streakAt(web-0.7,0.119,10.7*scale);
    let glow=mix(dye,gold,stone);
    let stars=mix(opal,glow,stone)*(0.137+0.56*chord+0.39*wake)*arch*curtain;
    let crown=streakAt(edge-0.017-0.004*stone,0.0031,1.43*px);
    let iris=mix(glow,opal,0.56)*crown*(0.17+0.71*stone)*(0.46+0.65*chord+0.7*wake);
    let lightGlass=0.69*tint+source+veil*pin(x,0.19)*mix(dye,rose,0.57)+rain+(iris+0.73*stars)*swell;
    // Leave headroom for the stereo dust and wire through the iris.
    let peak=min(lightGlass.r,min(lightGlass.g,lightGlass.b));
    let radiance=lightGlass-0.49*peak;
    return mix(radiance,far,smoothstep(0.281,0.578,r));
}
// Gyroid value and its analytic gradient. The same relief marks the
// shell and bends the reflected light, even as the camera passes it.
fn etching(p:vec3f)->vec4f {
    let a=sin(p);
    let b=cos(p);
    return vec4f(b*b.yzx-a*a.zxy,dot(a,b.yzx));
}
fn grottoLight(g:Grotto,p:vec3f,d:vec3f,z:f32,t:f32,px:f32,band:f32,n:vec3f,wake:f32,side:f32)->vec3f{
    let facing=satur(-dot(n,d));
    let rim=sq(1.-facing);
    let tag=2.39996*edition(46.);
    // Integer cell counts meet at the seam of the sixteen-beat flight.
    let reliefCount=round(sin(tag));
    let count=3.+reliefCount;
    let size=6.-abs(reliefCount);
    let cell=etching(count*p+vec3f(-0.131*t,0.217*t,tag));
    let layer=etching(size*p.yzx+0.47*cell.w-0.19*t+tag);
    let vein=gyroid((11.+min(0.,reliefCount))*p+0.71*layer.w+0.071*t);
    let path=cell.w;
    let field=layer.w;
    let flame=path+0.36*field+0.087*vein-0.24;
    let relief=pin(flame,0.35);
    let groove=dot(layer.xyz,vec3f(1.));
    // Differentiate the two larger folds of the enamel. The finest
    // etched vein colours the film but doesn't break its highlights.
    let slope=count*cell.xyz*(1.+0.36*0.47*groove)+0.36*size*layer.zxy;
    let tangent=slope-n*dot(n,slope);
    let width=px*((0.39+0.34*count+0.21*size)/(0.192+facing));
    let edge=1.-smoothstep(0.006,0.119,width);
    let face=normalize(n-(0.113-0.014*reliefCount)*tangent*(0.161+0.86*relief+0.213*wake)*edge);
    let mirror=reflect(d,face);
    let turntable=vec2f(cos(0.137*t+tag),sin(0.137*t+tag));
    let right=dot(mirror.xy,turntable);
    let up=dot(mirror.yx*vec2f(1.,-1.),turntable);
    let rail=up+0.34*mirror.z+0.14*field;
    let post=right+0.31*up;
    let swell=pin(rail-0.238,0.17);
    let reach=pin(post,0.153);
    let reflectWidth=width*(1.318+0.75*relief);
    let skyLine=streakAt(rail-0.217,0.028,reflectWidth);
    let shaft=streakAt(post,0.031,reflectWidth);
    let circle=streakAt(mirror.z-0.81,0.027,width*1.083);
    let ceiling=0.47+0.49*field;
    let glancing=satur(-dot(face,d));
    let soft=sq(1.-glancing);
    let flow=0.5+0.49*cos(1.29*p.x+2.71*p.y+2.*p.z+0.31*t);

    let chord=pitchLight(12.*flow)*s.tonality.z;
    let crack=front(2u,vec4f(0.11+0.79*flow),0.17,0.321,0.71*side);
    let glass=front(4u,0.78*abs(s.glint-flow),0.19,0.21,0.61*side);
    // Thin-film tint slides with incidence and with the shell's thickness.
    let film=0.46+0.31*sin(2.1*path+0.47*field+t*0.12)+0.156*vein+0.12*s.melody.x+0.19*wake;
    let phase=(11.8+8.9*film)*sqrt(0.53+0.47*sq(glancing));
    let iridescence=0.5+0.5*cos(phase*vec3f(0.95,1.18,1.24)+vec3f(0.1,2.14,2.49)+tag);
    let tinge=iridescence*iridescence*iridescence;
    let ice=vec3f(0.006,0.83,1.88);
    let violet=vec3f(0.337,0.011,1.46);
    let gold=vec3f(1.87,0.53,0.013);
    let ruby=vec3f(1.76,0.007,0.23);
    let acid=vec3f(0.059,1.45,0.546);
    let blue=mix(ice,violet,0.5+0.43*mirror.z);
    let red=mix(gold,ruby,satur(0.49+0.43*path-0.27*field));
    let tint=mix(blue,red,smoothstep(-0.16,0.25,flame));
    let gemstone=mix(0.29*tint,1.37*tinge,0.63);
    // A moving lantern shifts the specular band along the grooves.
    let source=g.eye+vec3f(0.,0.,1.93+1.27*sin(g.eye.z))-p;
    let power=1./(1.+0.417*dot(source,source));
    let dir=normalize(source);
    let spec=satur(dot(mirror,dir));
    let gleam=sq(sq(spec));
    let diffuse=satur(dot(face,dir));
    let rimlight=streakAt(glancing-0.113,0.087,width*1.61);
    let sun=mix(vec3f(1.,0.79,0.57),gold,0.48);
    let material=tint*(0.46+0.61*diffuse)+gemstone*(0.13+0.56*soft);
    let gloss=0.14+0.66*facing+0.34*glancing;
    let glint=sun*(0.069*gleam+1.24*sq(sq(sq(sq(gleam)))))*(0.21+0.91*power);
    let aurora=mix(ice,red,smoothstep(-0.26,0.74,right));
    let pane=mix(aurora,sun,0.53*satur(wake))*(0.643+0.49*tinge);
    let strip=pane*1.27*skyLine*(0.47+0.89*ceiling);
    let beam=mix(ruby,ice,flow);
    let sheen=beam*shaft*(0.21+1.07*sq(ceiling));
    let environment=pane*swell*(0.49+0.69*ceiling)+beam*reach*(0.23+0.89*sq(ceiling));
    let highlight=strip+sheen+circle*(0.34*ice+0.47*sun);
    let reflection=highlight*(0.153+0.71*rim+0.67*soft+0.49*wake)+glint;
    let pool=environment*(0.013+0.057*rim+0.071*soft+0.056*wake);
    // Fine capillaries and suspended pools of liquid light.
    let ink=streakAt(flame,0.023,width);
    let line=streakAt(flame+0.23,0.022,width);
    let pathLight=streakAt(field-0.51*flame,0.072,width*1.37);
    let bead=streakAt(vein-0.29,0.07,width*2.17);
    let fine=sin(17.*flame+0.72*vein-0.49*t);
    let curl=streakAt(fine-0.14,0.17,17.*width);
    let bubble=length(vec2f(0.78*field,vein));
    let spot=pin(bubble-0.27,0.13);
    let ribbon=mix(0.19*ice,acid,0.37+0.34*flow);
    let energy=0.117+0.51*band+1.27*wake;
    let canal=mix(gold,sun,satur(wake))*(ink+0.53*line)+tint*0.17*relief;
    let grain=0.149+1.21*chord+2.71*glass;
    let fleck=mix(blue,ruby,satur(0.43+0.39*path))*(0.429*curl+0.63*sq(spot));
    let enamel=gemstone*(0.91*bead+0.23*curl)+ribbon*0.37*pathLight;
    let fire=grain*fleck+enamel*(0.29+energy+0.73*crack);
    let background=material*(0.021+0.073*energy)*gloss;
    let shade=0.46+0.72*satur(0.53*diffuse+swell+reach+0.49*wake);
    let mass=(background+canal*energy+0.62*fire)*shade+reflection+pool+0.29*fire+rimlight*(0.163*blue+0.563*gemstone);
    let fog=exp(-z*0.213);
    return mass*fog+blue*(1.-fog)*0.014;
}

@fragment fn grotto(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,41u);
    if q.gain<=0.{return vec4f(0.);}
    let g=gyroidFlight();
    let t=s.orbit.x;
    let p=turn(q.p,-g.tilt);
    let dir=normalize(vec3f(p/g.lens+g.sway,1.));
    let step=fieldPixel()/g.lens;
    // Every point within this cylinder is clear at every beat phase.
    // With x = pi/2 + u, the field at radius r = length(u,y) is at
    // least 1-r*r/2-r. Intersect the positive root ahead of the eye.
    let radius=sqrt(3.-2.*g.mouth)-1.;
    let eye=g.eye.xy-vec2f(0.5*PI,0.);
    let lean=dot(dir.xy,eye);
    let drift=max(0.00001,dot(dir.xy,dir.xy));
    let space=radius*radius-dot(eye,eye);
    let tunnel=(sqrt(lean*lean+drift*space)-lean)/drift;
    // Along a unit ray, each sin(x)cos(y) has second derivative bounded
    // by dx²+dy² (expand into the two sum and difference sines). Summing
    // gives 2. Thus d + slope*h - h² bounds the field from below. Its
    // positive root, rounded down, skips empty space even near tangencies.
    let base=etching(g.eye);
    let initial=dot(dir,base.xyz);
    let lower=0.4995*(initial+sqrt(initial*initial+4.*(base.w-g.mouth)));
    var z=max(tunnel,lower);
    var d=1.;
    var clearance=64.;
    var slope=1.;
    var lastGradient=vec3f(0.,0.,1.);
    for(var i=0;i<24;i++){
        if z>9.41 {break;}
        let sample=etching(g.eye+dir*z);
        d=sample.w-g.mouth;
        lastGradient=sample.xyz;
        slope=dot(dir,lastGradient);
        clearance=min(clearance,(d+0.146*slope*slope)/max(0.00071,z*step)+24.*max(0.,z-7.71));
        if d<0.00059+0.19*step*z || i==23 { break; }
        // The gradient norm is at most sqrt(3) by Cauchy-Schwarz on
        // each component. The ordinary distance step is safe as well.
        let root=slope+sqrt(slope*slope+4.*d);
        z+=max(0.5773*d,0.4995*root);
    }
    let angle=length(dir.xy);
    let shaft=smoothstep(2.01,6.13,z)*(1.-smoothstep(0.28,0.52,angle));
    let solid=(1.-smoothstep(0.003,0.083+0.71*step*z,d))*(1.-smoothstep(6.39,9.41,z));
    let coverage=(1.-0.819*shaft)*solid;
    // Keep the light tied to the speakers through a full roll.
    let side=clamp((pixel.uv.x-0.5)*3.19*s.view.x/s.view.y,-1.,1.);
    let wake=grottoWave(dir,side);
    var color=vec3f(0.);
    if coverage>0. {
        z+=d/max(0.37,-slope);
        let pos=g.eye+dir*z;
        color=coverage*grottoLight(g,pos,dir,z,t,z*step,q.band,normalize(lastGradient),wake,side);
    }
    if coverage<1. { color+=(1.-coverage)*grottoDeep(dir,t,step,wake,side); }
    let haze=vec3f(0.0021,0.001,0.0069);
    let cover=pin(clearance,2.74);
    let halo=pin(clearance,12.91);
    let mist=vec3f(0.091,0.027,0.19);
    let light=mix(color+haze,mist,cover)+halo*vec3f(0.034,0.038,0.097);
    return expose(q,light);
}

// Sample the melodic line as twelve lights. For a leaping melody,
// interpolate the light at both notes. Sliding the frequencies instead
// would momentarily light every intervening semitone.
fn melodyLight(note:vec4f,key:f32)->f32{
    let chord=cos((bandNote(note.x)-key)*(TAU/12.));
    return smoothstep(0.786,0.991,chord)*note.y*(0.73+0.51*note.w);
}
fn echoLight(key:f32,age:f32)->f32{
    let when=clamp(age+1.-s.transport.y,0.,238.);
    let a=melodyLight(bands.rows[u32(row(i32(when)))].pitch,key);
    let b=melodyLight(bands.rows[u32(row(i32(when)+1))].pitch,key);
    return mix(a,b,fract(when));
}

// Free sparks in the tunnel's central passage. They share the eye's
// sixteen-beat translation. Even the closest points are inside the wall.
// Twelve helical streams, one for each pitch class. Drift half a cell
// in eight beats at the camera's speed. Near points pick up older notes.
fn grottoDust(v:u32,id:u32)->Gem {
    let g=gyroidFlight();
    let t=s.orbit.x;
    let a=random(id+731u);
    let b=random(id+17203u);
    let c=random(id+303u);
    let d=random(id+178001u);
    let e=random(id+5707u);
    let tag=2.39996*edition(46.);
    let fade=smoothstep(0.12,0.87,worldWeight(46.))*s.transport.w;
    let lane=id%12u;
    let chroma=s.notes[lane/4u][lane%4u]*s.tonality.z;
    let column=TAU*f32(lane)/12.;
    let z=PI*(1.-fract(a+s.wheel.x/8.));
    let sung=echoLight(f32(lane),0.153+12.1*sq(max(0.,1.-z/2.41)));
    let depth=smoothstep(0.061,0.47,z)*(1.-smoothstep(1.69,3.1,z));
    let gleam=sq(sq(d));
    let delta=TAU*a;
    let glimmer=0.5+0.5*sin(7.31*a+TAU*e+t*(0.481+c));
    let phase=delta+0.171*t+tag+0.21*cos(column+0.31*t);
    let wave=0.071*sin(3.*phase+column)+0.039*cos(2.*phase-2.*column);
    let bend=column+phase+0.39*wave+0.18*sin(3.*column+2.*delta+t*0.216);
    let angle=select(bend+(0.101+0.21*sung)*(b-0.5)*c,b*TAU,id<2048u);
    let radius=0.467+0.049*cos(column-2.*delta+0.219*t)+0.031*(c-0.5)*sq(e);
    let spiral=radius*vec2f(cos(angle),sin(angle));
    let eye=g.eye.xy-vec2f(0.5*PI,0.);
    let ray=(spiral-eye)/max(0.11,z);
    let point=turn(g.lens*(ray-g.sway),g.tilt);
    let side=clamp(1.51*turn(point,lean()).x,-1.,1.);
    let tap=front(4u,abs(s.glint-f32(lane)/11.)*1.13+0.13*z,0.21,0.21,0.74*side);
    let wake=grottoWave(normalize(vec3f(ray,1.)),side);
    let near=1./(z+0.31);
    let color=0.5+0.5*cos(2.*angle+delta+tag+0.19*t);
    let light=mix(vec3f(0.023,1.284,1.91),vec3f(1.83,0.069,0.291),color);
    let gold=vec3f(1.83,0.971,0.29);
    let hue=mix(mix(light,gold,satur(0.17*gleam+0.51*chroma+0.47*sq(wake))),vec3f(1.37,1.27,0.83),satur(1.73*sung));
    let energy=0.023+0.072*glimmer+0.91*sq(chroma)+0.83*tap+0.67*wake+1.74*sung;
    let size=(1.13+1.01*near)*(1.03+1.26*gleam+0.37*chroma+0.957*sung);
    let power=(0.39+0.47*sq(gleam))*depth*near*energy;
    let run=turn(ray,g.tilt+lean());
    let axis=normalize(run);
    let drag=min(4.3,1.29*length(run)*near*near*(0.83+0.54*wake));
    var particle=cloudLight(v,vec3f(point,z),hue,size,power*fade/(1.+0.31*drag));
    let span=size*drag*clamp(s.view.y/1200.,0.617,2.19);
    let smear=2.*span*axis*dot(particle.uv,axis)/s.view.xy;
    particle.pos+=vec4f(smear,0.,0.);
    return particle;
}
