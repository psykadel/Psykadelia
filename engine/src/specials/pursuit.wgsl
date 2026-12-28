// Pursuit. A moving print. Expose one stride in two beats, indexing
// the same joints at different moments along the visible spectrum.
const PU_SHADOW=vec3f(0.007,0.011,0.031);
const PU_BLACK=vec3f(0.003,0.005,0.015);
const PU_IVORY=vec3f(1.673,1.519,1.233);
const PU_HONEY=vec3f(1.373,0.543,0.071);
const PU_CORAL=vec3f(1.71,0.053,0.103);
const PU_MAGENTA=vec3f(1.21,0.031,0.633);
const PU_CYAN=vec3f(0.027,1.513,1.73);
const PU_VIOLET=vec3f(0.411,0.09,1.547);
const PU_AZURE=vec3f(0.031,0.193,1.17);

fn puFrame(slot:u32,i:u32)->vec4f {
    let q=bands.gait[(i&31u)*128u+slot];
    return vec4f(2.*unpack2x16snorm(q.x),unpack2x16snorm(q.y));
}

// Interpolate the two frames on either side of the moving shutter.
// Rotate from the bind direction (frame zero) around each landmark.
fn puBone(slot:u32,phase:f32)->mat3x2f {
    let s0=puFrame(slot,0u);
    let u=32.*fract(phase);
    let a=puFrame(slot,u32(u));
    let b=puFrame(slot,u32(u)+1u);
    let r=mix(a,b,fract(u));
    let x=normalize(vec2f(dot(s0.zw,r.zw),s0.z*r.w-s0.w*r.z));
    let y=vec2f(-x.y,x.x);
    return mat3x2f(x,y,r.xy-s0.x*x-s0.y*y);
}

fn puAurora(f:f32)->vec3f {
    let warm=mix(PU_CORAL,PU_HONEY,smoothstep(0.07,0.36,f));
    let cold=mix(PU_CYAN,PU_VIOLET,smoothstep(0.69,0.96,f));
    return mix(warm,cold,smoothstep(0.25,0.67,f));
}

struct Pursuit {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) coat:vec3f,
    @location(1) @interpolate(perspective,centroid) norm:vec3f,
    @location(2) @interpolate(perspective,centroid) body:vec3f,
    @location(3) @interpolate(flat) part:vec4u,
    @location(4) @interpolate(flat) lens:vec4f,
}
fn puBurst(t:f32)->f32 {
    return smoothstep(3.71,8.09,t)*(1.-smoothstep(16.31,21.57,t));
}
fn puSpread(t:f32)->f32 {
    return smoothstep(12.171,20.11,t);
}

struct PursuitLens {
    center:vec2f, yaw:f32, aspect:f32,
    height:f32, eye:f32, wide:f32,
    shutter:f32, separation:f32, phase:f32,
}

fn puCamera()->PursuitLens {
    let t=s.special.y;
    let id=s.special.z*0.511;
    let aspect=s.view.x/s.view.y;
    let wide=min(1.,aspect/1.39);
    let back=smoothstep(0.,5.479,t);
    let split=puBurst(t);
    let spread=puSpread(t);
    let yaw=(0.359*sin(t*0.451+id)-0.149*(1.-back))*(1.-spread);
    let near=min(3.397,3.131*aspect)+0.137*cos(t*0.711+id);
    let far=min(1.57,0.727*aspect)*(1.-0.081*split);
    let size=mix(mix(near,far,back),min(1.053,0.461*aspect),spread);
    let dolly=mix(3.31,4.71,back);
    let shift=0.037*sin(0.513*t+id)*back+0.019*s.stereo.x;
    let lead=mix(0.737,0.057,back)-0.117*split-0.71*spread;
    let center=vec2f(shift-lead,-0.191*(1.-back));
    let exposure=fract(s.wheel.x*0.5)+0.114;
    let shutter=mix(0.063*split,0.091,spread);
    return PursuitLens(center,yaw,aspect,size,dolly,wide,shutter,spread,exposure);
}

fn puProject(actor:vec3f,e:f32,c:PursuitLens)->vec4f {
    let xz=turn(actor.xz,c.yaw);
    let span=0.5*e;
    let delay=e*c.shutter;
    let lift=c.separation*(0.463+0.731*(1.-c.wide)-0.093*smoothstep(1.67,2.51,c.aspect));
    let curve=c.separation*0.093*sin(span*PI+0.471*s.special.y);
    let offset=vec2f(-delay*5.35,0.391*lift*(span-1.)+curve);
    let xy=c.height*(vec2f(xz.x,actor.y)+offset+c.center);
    let z=c.eye-xz.y+0.311*e*smoothstep(0.,0.091,c.shutter);
    let lane=(0.501*lift*(span-1.))+0.041*c.separation;
    // Keep separate exposures in disjoint depth intervals. The earlier
    // outline can start right behind the newest image as the shutter opens.
    let depth=0.29+0.117*e-0.057*xz.y;
    return vec4f(xy*vec2f(c.eye/c.aspect,c.eye)+vec2f(0.,lane*z),depth*z,z);
}

@vertex fn puRun(@location(0) point:vec4i,@location(1) normal:vec4f,
                  @location(2) part:vec4u,@builtin(instance_index) i:u32)->Pursuit {
    let t=s.special.y;
    let c=puCamera();
    let split=puBurst(t);
    let spread=c.separation;
    var out:Pursuit;
    let k=min(f32(i),2.)+max(0.,f32(i)-2.)*smoothstep(0.,0.43,spread);
    if i>0u && (split+spread<0.019 || (i>2u && spread<0.021)) {
        out.pos=vec4f(0.,0.,-1.,1.);
        return out;
    }
    let q=vec3f(point.xyz)*(2./32767.);
    let bone=puBone(part.w,c.phase-k*c.shutter);
    let pos=bone*vec3f(q.xy,1.);
    let n=vec3f(bone*vec3f(normal.xy,0.),normal.z);
    let actor=vec3f(pos.x+0.081,pos.y-0.437,q.z);
    let nxz=turn(n.xz,c.yaw);
    let clip=puProject(actor,k,c);
    return Pursuit(clip,q,vec3f(nxz.x,n.y,nxz.y),actor,part,vec4f(k,split,spread,c.wide));
}

struct PursuitTrace {
    @builtin(position) pos:vec4f,
    @location(0) ink:vec4f,
    @location(1) coord:vec3f,
}

// Trace the true arc between exposures, sampling three landmarks of
// each limb. Hold the ground fixed relative to a paw during contact.
fn puAnchor(e:f32,slot:u32,c:PursuitLens)->vec4f {
    let phase=c.phase-e*c.shutter;
    let u=32.*fract(phase);
    let i=u32(u);
    let xy=mix(puFrame(slot,i).xy,puFrame(slot,i+1u).xy,fract(u));
    return puProject(vec3f(xy.x+0.081,xy.y-0.437,0.),e,c);
}

@vertex fn puRibbon(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->PursuitTrace {
    let c=puCamera();
    var out:PursuitTrace;
    if c.shutter<0.001 {
        out.pos=vec4f(0.,0.,-1.,1.);
        return out;
    }
    let j=i%3u;
    let slot=35u+23u*(i/3u)+select(7u+j*6u,18u,j==2u);
    let side=select(1.,-1.,v%2u==0u);
    let e=f32(v/2u)/16.;
    let key=(f32(i)+0.5)/12.;
    let wave=sampleHistory(key,0.);
    let hit=sampleDetail(key*127.,0).z;
    let held=sampleHistory(key,1.+e*23.);
    let a=puAnchor(e-0.051,slot,c);
    let b=puAnchor(e+0.051,slot,c);
    let p=puAnchor(e,slot,c);
    let dir=(b.xy/b.w-a.xy/a.w)*vec2f(c.aspect,1.);
    let tangent=dir*inverseSqrt(max(0.0000001,dot(dir,dir)));
    let w=0.003+0.0063*held+0.004*wave+0.0037*hit;
    let width=w*(0.49+0.511*c.wide)*smoothstep(0.007,0.054,c.shutter)*(1.-smoothstep(2.+1.37*c.separation,4.,e));
    let offset=vec2f(-tangent.y,tangent.x)*width*side;
    let xy=p.xy+p.w*offset/vec2f(c.aspect,1.);
    let color=puAurora(key);
    let hue=mix(color,PU_IVORY,0.471*wave);
    let power=0.53+0.91*held+1.09*hit+0.69*wave;
    return PursuitTrace(vec4f(xy,p.z-0.0013,p.w),vec4f(hue,power),vec3f(side,e,f32(j)));
}

@fragment fn puSilver(p:PursuitTrace)->@location(0) vec4f {
    let s0=abs(p.coord.x);
    let stroke=1.-smoothstep(0.31,1.07,s0);
    let glint=sq(0.5+0.5*cos(TAU*p.coord.y));
    let size=select(0.637,1.21,p.coord.z>1.5);
    return vec4f(p.ink.rgb*p.ink.w*size*(0.413+stroke)*(0.77+glint),1.);
}

// Pattern in the unbent, unstretched skin, with dark tail bands and
// smaller rosettes over the brow. The pigment turns luminous from within.
fn puPrint(p:Pursuit,n:vec3f,key:f32,live:f32)->vec3f {
    let q=p.coat;
    let part=p.part.y;
    let detail=p.part.z;
    let rear=part==3u && (detail&1u)==0u;
    let size=select(19.71,32.77,part==4u);
    let uv=(q.xy+vec2f(q.z*0.173,0.107*q.z))*size;
    let cell=floor(uv);
    let id=seedAt(cell);
    let center=vec2f(id-0.5,fract(id*91.17)-0.5)*0.499;
    let local=fract(uv)-0.5-center;
    let r=length(local*vec2f(1.03,0.91));
    let px=min(1.,fwidth(r));
    let hair=noise3(q*281.)-0.5;
    let radius=0.129+0.131*fract(19.91*id)+0.057*hair;
    let mask=1.-smoothstep(radius-0.073-0.37*px,radius+0.073+0.37*px,r);
    let ring=pin(r-radius,0.067);
    let angle=0.5+0.5*n.y;
    let under=1.-smoothstep(0.03,0.33,angle);
    let gold=mix(PU_HONEY,PU_IVORY,0.91*under);
    let streak=0.51+0.49*sin(183.*q.x+71.*q.y+3.1*q.z);
    var spot=mask*(1.-0.87*under);
    if part==2u {
        spot=mix(mask,smoothstep(0.38,0.61,streak),smoothstep(0.73,0.979,-q.x));
    }
    let ink=vec3f(0.017,0.013,0.036);
    let sun=normalize(vec3f(0.51,0.811,0.37));
    let d=max(0.,dot(sun,n));
    let rim=sq(1.-satur(n.z));
    let strip=pin(dot(n,vec3f(0.,0.773,0.641))-0.989,0.019);
    let sky=pin(dot(n,vec3f(0.,-0.711,0.709))-0.949,0.037);
    let sheen=PU_IVORY*(0.53*strip+0.131*rim);
    let warm=mix(gold,ink,spot);
    let light=0.139+0.711*d+0.131*hair+0.067*streak;
    let air=mix(PU_MAGENTA,PU_CYAN,0.5+0.47*sin(q.x*4.1+s.special.y));
    let bounce=air*(0.167*sky+0.367*rim);
    let metal=warm*light+sheen+bounce;
    let hue=puAurora(key);
    let night=smoothstep(4.71,11.71,s.special.y);
    let eye=0.09+0.919*live;
    let bloom=hue*(0.37*rim+(spot+0.373*ring)*eye);
    let cold=PU_BLACK+PU_AZURE*(0.087*d+0.131*rim)+hue*(0.35*strip+0.067*hair+0.11)+0.21*sheen;
    var col=mix(metal,cold,night)+bloom*(night+0.419*live);
    let white=PU_IVORY*(0.139+0.89*d+0.147*hair);
    let end=p.lens.z*select(0.,1.,p.lens.x==0.);
    col=mix(col,mix(white,hue*eye*1.53,spot)+sheen+bounce,end);
    if part==5u {col=mix(gold,PU_IVORY,0.73)*(0.19+d+rim);}
    if part==4u {
        if detail==1u {col=mix(PU_IVORY,hue,night)*(0.241+d+rim);}
        if detail==2u {col=PU_BLACK+0.03*sheen;}
        if detail==3u {col=PU_CYAN*(1.791+2.31*live);}
    }
    if rear {col*=0.49;}
    return col;
}

@fragment fn puExpose(p:Pursuit)->@location(0) vec4f {
    let t=s.special.y;
    let e=p.lens.x;
    let key=satur(0.5+p.body.x*0.451);
    let edge=sampleHistory(key,0.);
    let past=sampleHistory(key,9.+e*18.+max(0.,-p.body.y)*39.);
    let cue=sampleDetail(key*127.,0);
    let side=2.*cue.x-1.;
    let n=normalize(p.norm);
    let live=(0.773*edge+0.841*cue.z)*(1.+side*0.47*n.x)+0.251*past;
    let color=puPrint(p,n,key,live);
    let ink=color+edge*cue.y*vec3f(0.279,0.097,0.273);
    let slit=0.5+0.5*cos(TAU*(p.pos.x*47./s.view.x-fract(0.5*s.wheel.x)));
    let grille=smoothstep(0.671,0.949,slit)*p.lens.y;
    let edgeLight=sq(1.-satur(n.z));
    let hx=select(PU_CYAN,PU_MAGENTA,e==1.);
    let hue=mix(hx,puAurora(0.19*e+0.091),p.lens.z);
    let halo=hue*(0.197+0.27*past+0.441*edgeLight+0.279*live);
    let night=mix(ink,PU_IVORY*0.067+halo*0.99,grille*0.83);
    var col=night;
    if e>0. {
        let flash=0.191+0.27*grille+0.39*edgeLight;
        let ghost=mix(halo*(flash+0.069),0.713*night+halo*(0.579+0.389*live),p.lens.z);
        let imprint=select(sqrt(p.lens.y),smoothstep(0.,0.51,p.lens.z),e>2.);
        col=mix(PU_SHADOW,ghost,max(imprint,p.lens.z));
    }
    return vec4f(col,1.);
}

// The reflected streak of each note has the same film speed as a stride.
// Accents travel to the surface of the track, still visible after liftoff.
fn puDash(q:vec2f,pace:f32)->f32 {
    let id=floor(q.y*55.);
    let n=5.+floor(13.*seedAt(vec2f(id,0.1)));
    let u=fract(q.x/5.35+pace)*n;
    let p=vec2f(u,q.y*55.);
    let tile=fract(p)-0.5;
    let grain=seedAt(floor(p));
    let dash=pin(tile.x,0.117*grain+0.01)*pin(tile.y,0.061+0.091*grain);
    return dash*grain*grain;
}

@fragment fn puScreen(p:Pixel)->@location(0) vec4f {
    let t=s.special.y;
    let a=s.view.x/s.view.y;
    let id=s.special.z*0.511;
    let q=vec2f((p.uv.x-0.5)*a,0.5-p.uv.y)*2.;
    let spread=puSpread(t);
    let split=puBurst(t);
    let wide=min(1.,a/1.39);
    let flow=fract(0.5*s.wheel.x);
    let track=0.429*min(1.57,0.727*a)*(1.-0.081*split);
    let slope=mix(0.,q.x/a*0.607,spread);
    let y=q.y+mix(track,0.409*min(1.053,0.461*a)-0.041,spread)+slope;
    let key=satur(p.uv.x);
    let band=sampleHistory(key,0.);
    let detail=sampleDetail(key*127.,0);
    let air=2.*detail.x-1.;
    let beam=0.5+0.5*cos(TAU*(key*47.-flow));
    let sunset=puAurora(key);
    let line=pin(y,0.008);
    let rim=pin(y,0.137);
    let level=0.053+0.631*band+0.901*detail.z;
    let prism=detail.y*band*pin(y,0.19);
    let sideLight=mix(PU_CYAN,PU_CORAL,0.5+0.5*air);
    let splitLight=sideLight*prism*(0.217+0.217*beam);

    let soil=1.-smoothstep(-0.091,0.13,y);
    let history=sampleHistory(key,1.+min(231.,abs(y)*193.));
    let scale=0.731+0.533*wide;
    let camera=puCamera();
    let travel=q.x/camera.height-camera.center.x;
    let trail=puDash(vec2f(travel,y*0.53),flow);
    let cloud=weaveCloud(q*vec2f(0.93,2.317)+id+vec2f(0.171*t,-0.021*t));
    let sky=PU_SHADOW*(0.61+cloud);
    let eclipse=vec2f(q.x+0.371*wide*cos(0.59*t+id),q.y-0.241);
    let r=length(eclipse);
    let radius=0.473*scale+spread*0.191;
    let daylight=pin(r-radius,0.411);
    let lens=pin(r-radius,0.013)+0.49*pin(r-radius+0.039,0.009);
    let open=smoothstep(0.,6.31,t);
    let glint=0.073+0.127*band+0.163*detail.z;
    let arc=(lens*glint+daylight*(0.051+0.091*history))*(1.-soil);
    let veil=mix(PU_CORAL,PU_AZURE,smoothstep(0.32,0.769,cloud));
    let fog=pin(y-0.61,0.41);
    let shadow=smoothstep(0.193,0.793,cloud);
    let smoke=veil*shadow*0.113+PU_AZURE*(0.019+0.317*fog*shadow);
    let source=mix(PU_HONEY,PU_CYAN,open);
    let scans=split*(0.051+0.039*band)*pin(y-0.217,1.53);
    let light=sky+smoke+source*arc+sunset*(0.021+scans)*beam;
    let dusting=dust(q*vec2f(7.,27.)+vec2f(t*0.977,id),t);
    let sparks=PU_IVORY*dusting*(0.39+0.61*band+detail.z);
    let floorLight=line*(0.071+level)+rim*(0.031+0.191*level);
    let tape=sunset*(0.31*history+0.241*level+0.031);
    let race=mix(sunset,PU_IVORY,history)*(0.127+history*0.389);
    let vapor=pin(y,0.39);
    let glow=pin(q.y+0.441,1.31);
    let terrace=soil*tape*(0.139+beam*0.379);
    let lane=vapor*tape*(0.137+trail*0.719);
    let path=light+lane+terrace+sunset*floorLight+splitLight+sparks;
    return vec4f(path+race*trail*(0.131+0.691*soil+0.659*vapor)*glow,1.);
}
