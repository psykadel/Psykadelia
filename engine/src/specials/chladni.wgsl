// Chladni. A horsehair bow excites the edge of a steel plate.
// Gold gathers along the quiet lines. A cloud of finer, blue grains
// marks the antinodes. Lift both figures off the plate in the last bars.
const CH_ABYSS=vec3f(0.003,0.001,0.011);
const CH_STEEL=vec3f(0.019,0.041,0.073);
const CH_AMBER=vec3f(1.137,0.323,0.031);
const CH_GOLD=vec3f(1.931,1.019,0.207);
const CH_MILK=vec3f(1.719,1.311,0.717);
const CH_SILVER=vec3f(0.739,0.931,1.113);
const CH_CYAN=vec3f(0.027,0.919,1.379);
const CH_GAS=vec3f(0.017,0.17,1.791);
const CH_BURGUNDY=vec3f(0.311,0.017,0.039);
const CH_ARC=vec3f(0.719,0.017,1.243);

struct ChStage {
    view:mat3x3f,
    focus:vec2f,
    lens:vec2f,
    lift:f32,
    stroke:f32,
}

fn chLight(i:u32,lag:f32)->f32 {
    let age=13.91*(s.marks[i*2u]-lag);
    return dot(s.marks[i*2u+1u],1./(1.+age*age));
}

fn chStage()->ChStage {
    let t=s.special.y;
    let distance=smoothstep(0.219,7.473,t);
    let slant=smoothstep(9.61,16.391,t);
    let air=smoothstep(14.537,21.193,t);
    let close=smoothstep(20.331,25.37,t);
    let tilt=1.223-1.19*distance+1.211*slant-0.319*close;
    let phase=s.special.z*0.719;
    let bearing=-0.593+0.081*t+0.091*sin(0.71*t+phase)+0.271*air;
    let u=cos(bearing);
    let v=sin(bearing);
    let c=cos(tilt);
    let d=sin(tilt);
    let rotation=mat3x3f(vec3f(u,c*v,-d*v),vec3f(-v,c*u,-d*u),vec3f(0.,d,c));
    let focus=vec2f(0.251,-0.119)*(1.-distance)+vec2f(0.,air*0.379);
    let aspect=s.view.xy/min(s.view.x,s.view.y);
    // Leave extra space for the diagonal of the square and for
    // foreshortening as the near corner passes under the camera.
    let diagonal=0.5-0.5*cos(4.*bearing);
    let square=(0.057+0.183*diagonal)*distance*(1.-smoothstep(11.9,16.8,t));
    let narrow=0.35*slant*satur(1.-(aspect.x-1.)/0.39)*(1.-smoothstep(15.7,19.9,t));
    let zoom=0.397+0.959*distance-0.113*slant-0.063*close+square+narrow;
    let pull=TAU*fract(s.wheel.y/4.);
    let bow=0.471*sin(pull+0.317*sin(t*0.39))+0.17*s.stereo.x;
    return ChStage(rotation,focus,aspect*zoom,air,bow);
}

fn chProject(c:ChStage,p:vec3f)->vec4f {
    let w=1.-p.z/4.171;
    return vec4f((p.xy-c.focus)/c.lens,0.941*w-0.193,w);
}

fn chNote(k:f32,age:f32)->vec4f {
    let now=sampleHistory(k,0.);
    let old=sampleHistory(k,age);
    let detail=sampleDetail(k*127.,0);
    return vec4f(now,old,now*detail.y,detail.z);
}

struct ChInstrument {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) point:vec3f,
    @location(1) @interpolate(perspective,centroid) n:vec3f,
    @location(2) @interpolate(perspective,centroid) view:vec3f,
    @location(3) @interpolate(flat) code:vec3u,
}

@vertex fn chInstrument(@location(0) p:vec4i,@location(1) n:vec4f,
                        @location(2) code:vec4u)->ChInstrument {
    let point=vec3f(p.xyz)*(2./32767.);
    let c=chStage();
    let drop=0.617*c.lift+3.94*smoothstep(18.537,23.91,s.special.y);
    let travel=select(0.,c.stroke-2.417*smoothstep(15.921,19.39,s.special.y),code.y==3u);
    let body=point+vec3f(0.,0.,travel-drop);
    let world=c.view*body;
    return ChInstrument(chProject(c,world),point,c.view*n.xyz,world,code.xyz);
}

fn chPolish(h:vec3f,v:vec3f,n:vec3f,a:vec3f,b:vec3f,power:f32)->vec3f {
    let key=normalize(vec3f(-0.591,0.237+0.183*s.stereo.x,0.691));
    let sun=0.57+0.43*dot(key,n);
    let rim=sq(1.-satur(dot(n,v)));
    let strip=pin(h.x+0.219*h.y+0.219,0.117);
    let candle=pin(dot(h,normalize(vec3f(0.231,0.739,0.891)))-1.,0.091);
    let glint=pin(h.y-0.49,0.051)+pin(h.x+0.671,0.029);
    let rough=0.21+0.31*power+0.61*sun;
    let metal=mix(a,b,0.59*sun*strip+0.53*candle+0.317*rim);
    return metal*rough+CH_MILK*glint*(0.117+0.17*power)+CH_CYAN*0.191*rim;
}

@fragment fn chBrass(p:ChInstrument)->@location(0) vec4f {
    let v=normalize(vec3f(0.,0.,4.171)-p.view);
    let n=p.n*inverseSqrt(max(0.00001,dot(p.n,p.n)));
    let h=reflect(-v,n);
    let uv=abs(p.point.xy);
    let k=p.pos.x/s.view.x;
    let song=chNote(k,6.+113.*uv.y);
    let power=dot(song,vec4f(0.733,0.619,0.319,0.437));
    let key=p.code.x;
    let spread=fwidth(p.point.y);
    if p.code.y==1u {
        let r=length(uv);
        let grain=noise2(p.point.xy*vec2f(49.,271.));
        let d=max(uv.x,uv.y);
        let along=min(uv.x,uv.y);
        let rim=pin(d-0.984,0.0029);
        let tick=pin(d-0.961,0.011)*pin(sin(83.*along),0.21);
        let crossed=pin(d-0.917,0.0019)*pin(along-0.873,0.093);
        let scale=rim+0.59*tick+crossed;
        let lamp=pin(h.y-0.23*h.x+0.459,0.139);
        let dark=CH_ABYSS+CH_STEEL*(0.073+0.31*grain+0.91*lamp);
        let metal=mix(dark,CH_AMBER,0.719*scale);
        let ring=pin(r-0.099,0.002)+0.479*pin(r-0.117,0.0027);
        let tint=mix(CH_GAS,CH_ARC,0.5+0.5*sin(5.173*k+s.special.y*0.317));
        let wave=pin(r-0.73+0.271*song.y,0.317);
        let halo=tint*power*(0.017+0.077*wave);
        return vec4f(metal+CH_GOLD*ring*(0.331+power)+halo,1.);
    }
    var base=CH_BURGUNDY;
    var light=CH_GOLD;
    if key==0u {base=CH_ABYSS; light=CH_STEEL;}
    if key==1u {base=0.51*CH_AMBER; light=CH_MILK;}
    if key==6u {base=CH_STEEL; light=CH_SILVER;}
    if key==3u {base=CH_GAS; light=CH_CYAN;}
    let shine=chPolish(h,v,n,base,light,power);
    if p.code.y==3u && key==6u {
        let reveal=1.-smoothstep(0.002,0.007,spread);
        let curl=0.73+0.27*reveal*sin(p.point.y*1071.+0.17*p.point.z);
        let filaments=CH_SILVER*(0.137+0.171*power);
        return vec4f((filaments+shine)*curl,1.);
    }
    return vec4f(shine,1.);
}

struct ChSpeck {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(linear,centroid) uv:vec2f,
    @location(1) @interpolate(flat) color:vec3f,
    @location(2) @interpolate(flat) glint:f32,
}

// A grain goes into free flight on impact, then returns to the
// displaced surface. Fine blue dust stays airborne for longer.
fn chBounce(i:u32,lag:f32,interval:f32)->f32 {
    let t=clamp((s.marks[i*2u]-lag)/interval,vec4f(0.),vec4f(1.));
    return dot(s.marks[2u*i+1u],4.*t*(1.-t));
}

struct ChGrain {
    clip:vec4f,
    size:vec4f,
    color:vec4f,
}

@group(0) @binding(22) var<storage,read_write> chSand:array<ChGrain>;

@compute @workgroup_size(64) fn chScatter(@builtin(global_invocation_id) gid:vec3u) {
    let i=gid.x;
    if i>=arrayLength(&chSand) {return;}
    let c=chStage();
    let t=s.special.y;
    let seed=vec2f(f32(i),0.17*s.special.z);
    let x=seedAt(seed);
    let y=seedAt(seed+0.391);
    let alpha=seedAt(seed+0.717);
    let fine=i%16u>=14u;
    let twin=i%2u==1u;
    let q=(unpack2x16unorm(bands.relief[i>>1u])-0.5)*1.991;
    let spot=clamp(q+(vec2f(x,y)-0.5)*select(0.011,0.027,twin),vec2f(-1.),vec2f(1.));
    let dist=length(spot);
    let phase=TAU*(x+0.5*y);
    let press=0.557*cos(PI*2.*spot.x)*sin(PI*3.*spot.y);
    let pull=0.453*sin(PI*3.*spot.x)*cos(PI*2.*spot.y);
    let envelope=0.579+0.173*sin(3.41*dist+0.791*t);
    let ripple=envelope*(press+pull)*cos(1.351*t)+0.217*sin(6.21*dist-1.791*t);
    // Curl a membrane around its y axis. Its two open edges meet
    // on the back meridian. Equal steps along y enclose equal areas.
    let sphere=smoothstep(16.713,23.713,t);
    let curve=max(0.001,sphere)*PI;
    let bend=1./curve+0.531*sphere;
    let latitude=mix(1.,sqrt(satur(1.-spot.y*spot.y)),sphere*sphere);
    let longitude=curve*spot.x;
    let orbit=bend*latitude;
    let u=vec2f(orbit*sin(longitude),spot.y*(1.-0.15*sphere));
    let height=0.009+c.lift*(0.417+ripple*(1.-0.713*sphere)+select(0.,0.119,fine));
    let z=height-2.*orbit*sq(sin(longitude*0.5))+bend*(latitude-1.)+0.849*sphere;
    let swirlAngle=0.497*(t-19.477)*sphere;
    let orbitCenter=0.009+0.417*c.lift;
    let arc=turn(vec2f(u.x,z-orbitCenter),swirlAngle);
    let base=vec3f(arc.x,u.y,arc.y)*(1.-0.049*sphere)+vec3f(0.,0.,orbitCenter);
    let initial=chProject(c,c.view*base);
    let key=satur(0.5+0.491*initial.x/initial.w);
    let delay=8.+0.5*(spot.y+1.)*119.+y*11.;
    let note=chNote(key,delay);
    let index=u32(key*2.99);
    let lift=chBounce(index,0.039*x,0.19+0.157*alpha+select(0.,0.079,fine));
    let drive=dot(note,vec4f(0.831,0.619,0.71,0.43));
    let liftOff=lift*(0.031+0.217*x*x)+drive*(0.007+0.041*y);
    let air=liftOff+select(0.,0.017*x+0.037*note.y,fine);
    let swirl=air*(0.19+0.31*y)*vec2f(cos(phase),sin(phase));
    let path=vec3f(swirl+vec2f(air*s.stereo.x*0.31,0.),air);
    let world=c.view*(base+path);
    let clip=chProject(c,world);
    let radius=(0.0047+0.0031*alpha+0.0013*note.x)*select(1.,0.71,twin);
    let size=max(1.001*radius,2.731*clip.w*c.lens.y/s.view.y);
    let shine=chLight(index,0.317*y);
    let lum=0.51+0.431*x+0.79*drive+0.63*shine;
    let warm=mix(CH_AMBER,CH_MILK,y);
    let blue=mix(CH_GAS,CH_CYAN,x);
    let spectral=mix(CH_ARC,CH_CYAN,satur(key+0.29*sin(dist*4.1+0.713*t)));
    let color=mix(select(warm,blue,fine),spectral,c.lift*select(0.31,0.917,twin));
    let beam=pin(sin((spot.x-spot.y)*3.+0.371*t),0.19);
    let glint=0.379+0.73*note.w+0.79*beam+0.53*lift;
    let shade=vec4f(color*lum*sq(1.17*radius/size),glint*sq(1.07*radius/size));
    chSand[i]=ChGrain(clip,vec4f(size,c.lens,0.),shade);
}

@vertex fn chGrain(@builtin(vertex_index) j:u32,@location(0) clip:vec4f,
                   @location(1) size:vec4f,@location(2) shade:vec4f)->ChSpeck {
    // Six corners leave the subpixel edge to the rasterizer.
    let a=0.577350269;
    var across=array<f32,3>(a,2.*a,a);
    var up=array<f32,3>(-1.,0.,1.);
    let uv=vec2f(across[j/2u]*(2.*f32(j&1u)-1.),up[j/2u]);
    let pos=vec4f(clip.xy+uv*size.x/size.yz,clip.zw);
    return ChSpeck(pos,uv,shade.xyz,shade.w);
}

@fragment fn chGlitter(p:ChSpeck)->@location(0) vec4f {
    let r2=dot(p.uv,p.uv);
    let normal=vec3f(p.uv,sqrt(satur(1.-r2)));
    let noon=satur(dot(normal,vec3f(-0.491,0.519,0.711)));
    let point=pin(1.-dot(normal,vec3f(-0.311,0.319,0.891)),0.139);
    let glint=p.glint*point*CH_SILVER;
    let cover=1.-0.63*smoothstep(0.379,1.17,r2);
    return vec4f((p.color*(0.417+0.71*noon)+glint)*cover,1.);
}

fn chLanterns(q:vec2f)->f32 {
    let cell=floor(q);
    let id=seedAt(cell+0.371);
    let center=vec2f(seedAt(cell+0.197),seedAt(cell+0.735));
    let off=fract(q)-0.5-0.47*(center-0.5);
    let r=length(off);
    let radius=0.177*id;
    let core=1.-smoothstep(radius*0.61,radius+0.047,r);
    let rim=pin(r-radius,0.019);
    return sq(id)*(0.317*rim+0.419*core);
}

@fragment fn chRoom(p:Pixel)->@location(0) vec4f {
    let t=s.special.y;
    let q=(p.uv-0.5)*s.view.xy/min(s.view.x,s.view.y);
    let k=p.uv.x;
    let note=chNote(k,9.+p.uv.y*137.);
    let power=dot(note,vec4f(0.611,0.483,0.531,0.73));
    let shadow=noise2(turn(3.13*q,0.491)+vec2f(t*0.071,0.));
    let mist=noise2(turn(q*5.371,-0.731)+vec2f(0.071*t,t*0.039));
    let beam=pin(q.x-0.71*q.y+0.31*shadow,0.23);
    let warm=pin(q.x+0.63*q.y-0.731,0.173);
    let bright=(0.23+power)*(0.19+0.71*mist)*(0.17+0.73*shadow);
    let dark=CH_STEEL*(0.073+0.413*mist);
    let field=CH_GAS*beam*(0.713+0.143*power)+CH_AMBER*warm;
    let flank=pow(satur(length(q)-0.413),2.);
    let flare=0.5+0.5*sin(11.*q.y+0.473*t);
    let glow=CH_ARC*power*(0.017+0.391*flank*flare);
    let lamps=turn(q,0.17+0.077*sin(t*0.291))+vec2f(t*0.037,0.);
    let near=chLanterns(3.17*lamps);
    let far=chLanterns(7.173*lamps-vec2f(t*0.13,0.171));
    let room=mix(CH_CYAN,CH_AMBER,smoothstep(-0.51,0.51,q.x));
    let bubbles=room*(near*0.279+far*0.137)*(0.111+0.37*shadow+power);
    return vec4f(CH_ABYSS+dark+glow+field*bright+bubbles,1.);
}
