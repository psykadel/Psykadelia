// Alternate foregrounds. Keep all three coordinates until projection.
// Positions are in units of half the shorter side of the view.
struct Note {
    position:vec3f,
    size:f32,
    color:vec3f,
    light:f32,
    axis:vec3f,
    accent:f32,
}
@group(0) @binding(16) var<storage, read_write> scorePoints:array<Note>;
@group(0) @binding(17) var<storage, read> scoreView:array<Note>;

fn soloFit()->vec2f {
    return s.framing.z*min(s.view.x,s.view.y)/s.view.xy;
}
fn soloProject(p:vec3f)->vec4f {
    let distance=3.71-p.z;
    let point=soloCenter()+soloFit()*p.xy*(3.71/distance);
    let screen=camera(point);
    return vec4f(screen.xy,0.53-0.191*p.z,1.);
}
fn solidProject(p:vec3f)->vec4f {
    // Keep w for perspective-correct normals and depth. Near and far
    // planes are 0.67 and 9.5 units from the observer.
    let distance=3.71-p.z;
    let screen=soloProject(p);
    let z=(distance-0.67)*(9.5/(9.5-0.67));
    return vec4f(screen.xy*distance,z,distance);
}
fn soloAxis()->f32 {
    let tall=1.-smoothstep(0.63,1.171,s.view.x/s.view.y);
    return 0.5*PI*tall;
}
fn soloWidth()->f32 {
    let ratio=s.view.x/s.view.y;
    return min(2.39,max(ratio,1./ratio));
}

// The low end starts at the middle. Give a note to both stacks with
// the measured stereo bias of that band. Keep the rim of a new attack
// bright even before the longer transform has caught up.
struct Tone {
    level:f32,
    mass:f32,
    pan:f32,
    attack:f32,
    strikes:vec3f,
    lead:f32,
    light:vec3f,
    chord:f32,
}
fn soloTone(u:f32,side:f32,age:f32)->Tone {
    let detail=detailHistory(u,age);
    let sound=sampleHistory(u,age);
    let pan=2.*detail.x-1.;
    let balance=1.+0.83*pan*side;
    let voice=singing(u,age,sound);
    let chord=degree(u)*smoothstep(0.031,0.47,sound)*s.tonality.z;
    let strikes=strokes(u,age/217.);
    let kit=strikes.energy+0.79*side*strikes.balance;
    let phase=0.79*u+0.039*s.orbit.x-0.0031*age+0.073*pan;
    let light=silkAt(phase);
    let lead=(voice.x+voice.y)*(1.+0.67*side*s.diction.w);
    return Tone(sound*balance,detail.w*balance,pan,detail.z,kit,lead,light,chord);
}

fn quicksilverBand(i:u32)->Note {
    let x=2.*f32(i)/f32(QUICKSILVER_COUNT-1u)-1.;
    // Some performances read all the way from bass to air. Others fold
    // the two channels out from a shared low note at the centre.
    let variant=u32(s.solo.z)%3u;
    let across=select(0.5+0.5*x,0.5-0.5*x,variant==1u);
    let u=select(across,abs(x),variant==2u);
    let side=tanh(11.*x);
    let q=soloTone(u,side,0.);
    let travel=s.orbit.x;
    let variation=s.solo.z;
    let elongate=soloWidth();
    let open=smoothstep(0.,1.,s.solo.x);
    let crest=max(0.,q.level-q.mass);
    let energy=0.61*q.level+0.67*crest+0.31*q.attack;
    let drum=dot(q.strikes,vec3f(0.39,0.28,0.21));
    let peak=energy+drum+0.34*q.lead+0.13*q.chord;
    let high=0.31*q.attack+0.57*q.strikes.z+0.19*q.lead;
    let weight=0.61+0.29*s.view.w;
    let tip=1.-smoothstep(0.873,1.019,abs(x));
    let r=0.013+open*tip*(0.019+0.49*weight*peak/(1.+0.37*peak));
    let span=1.091*elongate;
    let pitch=soloAxis()+0.017*s.pose.x+0.014*cos(0.271*travel);
    let yaw=0.153*sin(0.291*travel+variation*2.11);
    let n=pose(vec3f(1.,0.,0.),0.,yaw,pitch);
    let p=n*span*x;
    let color=mix(q.light,songMetal(s.diction.x),satur(q.lead));
    let glow=0.29*q.level+0.19*q.mass+0.53*drum+high;
    return Note(p,r,color,glow,n,0.279+0.119*satur(q.level));
}

// A circular lathe profile. Flat faces meet a rolled lip, so even
// edge-on leaves catch a thin reflection of the room. A closed rim
// has its own depth: a far disc can never cover the face in front.
struct Mirror {
    @builtin(position) clip:vec4f,
    @location(0) @interpolate(perspective,centroid) normal:vec3f,
    @location(1) @interpolate(perspective,centroid) point:vec3f,
    @location(2) light:vec4f,
    @location(3) @interpolate(perspective,centroid) surface:vec2f,
}
fn quicksilverLathe(id:u32,band:u32)->Mirror {
    let q=scoreView[band];
    let k=id/QUICKSILVER_SIDES;
    let a=TAU*f32(id%QUICKSILVER_SIDES)/f32(QUICKSILVER_SIDES);
    let end=select(-1.,1.,k>=6u);
    let ring=min(k,11u-k);
    let width=q.accent*soloWidth()/f32(QUICKSILVER_COUNT-1u);
    let bevel=min(0.11*q.size,width*0.31);
    let axis=q.axis;
    let side=normalize(cross(vec3f(0.,0.,1.),axis));
    let ray=side*cos(a)+cross(axis,side)*sin(a);
    let theta=vec4f(0.,0.039,0.829,PI*0.5)[max(2u,ring)-2u];
    var radial=q.size-bevel*(1.-sin(theta));
    let dist=width-bevel*(1.-cos(theta));
    var base=q.position+end*axis*dist;
    var normal=cos(theta)*end*axis+sin(theta)*ray;
    // Meet the next bell exactly halfway, closing the gaps with a
    // polished spindle. A new high note grows a flange around it.
    if ring==0u {
        let j=i32(band)+i32(end);
        let other=scoreView[clamp(j,0,i32(QUICKSILVER_COUNT)-1)];
        base=0.5*(q.position+other.position);
        radial=select(0.41*min(q.size,other.size),0.,j<0 || j>=i32(QUICKSILVER_COUNT));
        normal=ray;
    } else if ring==1u {
        base=q.position+end*axis*(width+0.61*bevel);
        radial=0.43*q.size;
        normal=ray;
    } else if ring==2u {
        radial=0.46*q.size;
    }
    let pos=base+radial*ray;
    let contact=radial/q.size;
    let UV=vec2f(contact,select(sin(theta),1.,ring<2u));
    return Mirror(solidProject(pos),normal,pos,vec4f(q.color,q.light),UV);
}

fn soloReflection(p:vec3f,n:vec3f,dye:vec3f)->vec3f {
    let eye=normalize(vec3f(0.,0.,3.71)-p);
    let ray=reflect(-eye,n);
    let uv=vec2f(0.5)+vec2f(0.31,-0.37)*ray.xy+vec2f(0.079,-0.091)*p.xy;
    let environment=textureSampleLevel(ink,linearClamp,uv,0.).rgb;
    let projected=textureSampleLevel(glow,linearClamp,uv,0.).rgb;
    let reflected=1.-exp(-2.37*environment-0.91*projected);
    let horizon=smoothstep(-0.051,0.039,ray.y+0.021*ray.x);
    let floorTint=vec3f(0.019,0.083,0.171)+0.031*dye;
    let ceiling=vec3f(1.31,1.13,0.91)+0.113*dye;
    let room=mix(floorTint,ceiling,horizon);
    let stripe=pin(ray.y-0.47+0.071*ray.x,0.073)+0.71*pin(ray.y+0.19,0.031);
    let fresnel=sq(1.-satur(abs(dot(n,eye))));
    let top=pin(ray.y-0.87,0.073)*sq(0.51-0.47*ray.x);
    let edge=pin(ray.x-0.71,0.053)+pin(ray.x+0.78,0.063);
    let silk=vec3f(1.47,1.91,2.31)*(stripe+top);
    let lamps=silk+vec3f(1.07,0.93,0.69)*edge;
    let sky=room*(0.67+0.79*fresnel)+lamps;
    return sky+reflected*(0.35+0.61*fresnel);
}

fn quicksilverFinish(m:Mirror,normal:vec3f,metal:vec3f)->vec4f {
    let r=m.surface.x;
    let rim=m.surface.y;
    let dye=m.light.rgb;
    let power=m.light.a;
    // A bright wall, a low dark horizon and two narrow strip lights.
    // Align them with the spindle even when the stack turns upright.
    let eye=normalize(vec3f(0.,0.,3.71)-m.point);
    let ray=reflect(-eye,normal);
    let line=turn(ray.xy,-soloAxis());
    let sweep=0.043*sin(0.43*s.orbit.x+0.173*s.solo.z);
    let y=line.y+(sweep-0.009)*line.x+0.007*s.pose.x;
    // Broaden the lights over small or grazing bevels. Keep the
    // integral of each highlight constant as its footprint grows.
    let width=clamp(0.69*fwidth(y),0.013,0.191);
    let sky=smoothstep(-width,width,y);
    let sun=pin(y-0.47,0.059+width)*(0.081/(width+0.059));
    let stripe=pin(y+0.159,0.029+width)*(0.041/(width+0.029));
    let floor=vec3f(0.011,0.069,0.129)+vec3f(0.047,0.203,0.371)*smoothstep(-0.023,0.117,-y);
    let ceiling=vec3f(2.19,1.97,1.63)*(0.51+0.63*pin(y-0.047,0.079));
    let room=mix(floor,ceiling,sky);
    let bars=vec3f(2.71,2.67,2.51)*sun+vec3f(0.617,1.03,1.31)*stripe;
    let silver=mix(vec3f(0.93,0.971,1.),dye,0.087);
    let powerLight=0.69+0.53*satur(power);
    // A pair of turned grooves on the broad faces. On a small disc
    // the marks merge with the rim instead of blinking in and out.
    let footprint=min(1.,fwidth(r));
    let groove=smoothstep(0.,0.5,0.51-footprint);
    let ridge=pin(r-0.751,0.023+0.31*footprint);
    let contact=0.41+0.59*smoothstep(0.39,0.93,r)-0.29*groove*ridge;
    let cut=pin(r-0.89,0.023+0.09*footprint)*groove;
    let polish=(room+bars+0.171*metal)*contact+cut*vec3f(0.71,0.73,0.67);
    let lip=0.439*metal+1.79*bars+0.311*mix(ceiling,floor,sky)+0.131*room;
    // On occasional visits the musician changes to anodized discs.
    // Approximate the first reflection from an oxide layer. Its optical
    // path is 2*d*n*cos(theta_t) in nm. Lose the fine colours on an
    // edge that spans less than a pixel.
    var coat=silver;
    if u32(s.solo.z)%12u>=8u {
        let incidence=dot(normal,eye);
        let thickness=173.+71.*r+17.*s.view.w;
        let path=2.*thickness*sqrt(2.17*2.17-1.+incidence*incidence);
        let interference=cos((TAU*path)/vec3f(620.,535.,455.));
        coat*=1.+0.719*interference*(1.-0.83*footprint);
    }
    let finish=coat*powerLight*mix(polish,lip,rim);
    return vec4f(1.-exp(-finish),1.);
}

@vertex fn glassPane(@builtin(vertex_index) i:u32)->Pixel {
    let uv=vec2f(f32(i&1u),f32(i>>1u));
    return Pixel(vec4f(uv*vec2f(2.,-2.)+vec2f(-1.,1.),0.,1.),uv);
}

@fragment fn silver(p:Pixel)->@location(0) vec4f {
    // Filter subpixel glints as well as the silhouette. Four bilinear
    // taps straddle the pixel centre on the multisample resolve.
    // A half-texel offset gives a separable 1:2:1 tent at native size.
    // Use it where moving rows of teeth, thin rims or opposed facets
    // make adjacent pixels flash as they pass under a highlight.
    let design=u32(s.solo.y);
    let fine=design==PINION || design==QUARTZ || design==CARILLON
        || design==CYLINDER || design==LODESTONE || design==COMPRESSION;
    let w=vec2f(select(0.39,0.5,fine))/vec2f(textureDimensions(ink));
    let v=vec2f(-w.x,w.y);
    let light=0.25*(textureSample(ink,linearClamp,p.uv+w)
        +textureSample(ink,linearClamp,p.uv+v)
        +textureSample(ink,linearClamp,p.uv-v)
        +textureSample(ink,linearClamp,p.uv-w));
    // Fade the entire resolved surface. Crossfading individual plates
    // would reveal all of their hidden faces at once.
    return light*s.solo.x;
}
// A rolling circle inside a ring four times its radius produces the
// four-pointed figure. Wind a second strand through it when the tone
// opens up. Faster attacks lift loose ends away from the tight bundle.
fn oscillon(i:u32)->Note {
    let j=i/(OSCILLON_STEPS+1u);
    let theta=TAU*f32(i%(OSCILLON_STEPS+1u))/f32(OSCILLON_STEPS);
    let lag=f32(j)/f32(OSCILLON_STROKES-1u);
    let winding=s.orbit.x+0.719*s.solo.z;
    let tension=0.49*sin(1.13*winding)+0.37*s.feeling.z+0.27*s.chord.y;
    let loose=smoothstep(-0.117,0.671,tension);
    let age=(0.31*lag+0.69*lag*lag)*(13.+32.71*loose)*s.style.w;
    let t=winding-0.017*age;
    let a=theta+0.19*sin(1.31*t)+0.079*lag;
    let side=sin(theta);
    let band=0.5-0.49*cos(theta);
    let q=soloTone(band,side,age);
    let splay=smoothstep(0.07,0.97,lag);
    let swirl=sin(1.17*t+0.43*sin(0.31*t));
    let phase=0.391*age+1.19*t;
    let pulse=dot(q.strikes,vec3f(0.099,0.071,0.053));
    let kick=0.11*s.rhythm.x+0.059*s.kit.x;
    let ring=vec2f(cos(a),sin(a));
    let order=vec4f(3.,4.,2.,5.)[u32(s.solo.z)%4u];
    let reverse=turn(vec2f(1.,0.),-order*a+0.49*swirl);
    let figure=ring+reverse*((0.831+0.23*swirl)/order);
    let knot=turn(vec2f(1.,0.),2.*a+0.41*t);
    let wrap=0.31*cos(3.*a+1.51*t);
    let spin=0.41+0.53*sin(t*0.71);
    let braid=1.13*knot*(0.71+wrap)-0.213*reverse;
    let wire=mix(figure,braid,loose*spin);
    let hinge=0.19*sin(2.*a-t)+0.13*sin(3.*a+0.39*t);
    let fall=0.57*sin(3.*a+t)+0.13*swirl*cos(8.*a+t);
    let z=mix(hinge,fall,loose);
    // Light carries the full detail of the FFT. Keep high-frequency
    // ripples small relative to the silhouette, even with hard panning.
    let heat=0.063*q.mass+0.019*q.level+0.047*q.lead+0.013*q.chord;
    let size=0.46+0.197*s.feeling.z+0.131*s.dynamics.y+heat+pulse+kick;
    let spring=vec3f(sin(5.*a+phase),cos(6.*a-1.31*phase),cos(7.*a-phase));
    let drift=vec3f(cos(2.*a-0.39*phase),sin(3.*a+phase),sin(4.*a+phase));
    let scatter=loose*splay*(0.23+0.19*sin(t+theta*3.));
    let radius=0.023+0.031*q.attack+(0.023+0.093*loose)*lag+0.33*scatter;
    let flutter=(spring*radius+drift*(scatter+loose*0.12))*s.style.x;
    let tilt=0.37*sin(0.91*t)+0.27*loose+0.19*s.pose.z;
    let yaw=0.831*cos(0.79*t)+0.47*loose+0.27*s.poise.x;
    let roll=0.483*t+0.31*sin(1.37*t)+0.23*s.pose.x;
    let drive=0.71+0.29*s.view.w;
    let form=vec3f(wire,z)*size+flutter;
    let p=pose(form,tilt,yaw,roll)*drive*(0.73+0.19*s.solo.x-0.091*loose);
    let phosphor=vec3f(0.019,1.27,0.79);
    let hue=select(phosphor,phosphor.brg,(u32(s.solo.z)%5u)==1u);
    let dye=mix(hue,q.light,0.131);
    let core=(0.71-0.53*lag)+0.43*q.attack+0.171*q.lead;
    let color=dye+vec3f(0.971,0.931,0.871)*sq(core);
    let depth=clamp(0.79+0.69*p.z,0.39,1.43);
    let power=0.431+0.31*q.level+0.41*q.lead+0.23*q.chord+2.39*pulse;
    let glow=(1.57-1.13*lag)*power*depth;
    let width=0.571+0.671*(1.-lag)+0.19*depth+0.29*q.attack;
    return Note(p,width,color,glow,vec3f(0.),loose);
}

// Filter each short segment over its full length. Two adjacent pieces
// of a straight line add to one exposure. Rounded ends meet on a sharp
// turn without a triangle strip folding over its own centre line.
struct Beam {
    @builtin(position) clip:vec4f,
    @location(0) local:vec2f,
    @location(1) @interpolate(flat) first:vec4f,
    @location(2) @interpolate(flat) last:vec4f,
    @location(3) @interpolate(flat) reach:f32,
}
struct Trace {
    strokes:u32,
    steps:u32,
}
fn traceLayout(design:u32)->Trace {
    switch design {
        case VECTORSCOPE: {return Trace(VECTORSCOPE_STROKES,VECTORSCOPE_STEPS);}
        case GUILLOCHE: {return Trace(GUILLOCHE_STROKES,GUILLOCHE_STEPS);}
        case WATERFALL: {return Trace(WATERFALL_STROKES,WATERFALL_STEPS);}
        case HYPERSPACE: {return Trace(HYPERSPACE_STROKES,HYPERSPACE_STEPS);}
        case AEOLIAN: {return Trace(AEOLIAN_STROKES,AEOLIAN_STEPS);}
        case VOLTA: {return Trace(VOLTA_STROKES,VOLTA_STEPS);}
        case CURSIVE: {return Trace(CURSIVE_STROKES,CURSIVE_STEPS);}
        case TESSERACT: {return Trace(TESSERACT_STROKES,TESSERACT_STEPS);}
        case AURELIA: {return Trace(AURELIA_STROKES,AURELIA_STEPS);}
        default: {return Trace(OSCILLON_STROKES,OSCILLON_STEPS);}
    }
}

@vertex fn beamPath(@builtin(vertex_index) v:u32,@builtin(instance_index) id:u32)->Beam {
    let path=traceLayout(u32(s.solo.y));
    // Draw older traces behind the new one. Open strokes end at the
    // final sample, and closed strokes include their own closing point.
    let halo=select(0u,path.steps/2u,u32(s.solo.y)==OSCILLON);
    let diffuse=id<halo;
    var i:u32;
    var skip=1u;
    if diffuse {
        // The halo covers eight segments of a stroke at once. Sample
        // four depths of the bundle and draw them behind the fine pens.
        let row=6u*(id%4u);
        skip=8u;
        i=row*(path.steps+1u)+(id/4u)*skip;
    } else {
        let pen=id-halo;
        let row=path.strokes-1u-pen/path.steps;
        i=row*(path.steps+1u)+pen%path.steps;
    }
    let a=scoreView[i];
    let b=scoreView[i+skip];
    let p=soloProject(a.position).xy;
    let q=soloProject(b.position).xy;
    let d=(q-p)*s.view.xy*0.5;
    let reach=length(d)*0.5;
    let tangent=d/max(1e-5,2.*reach);
    let norm=vec2f(-tangent.y,tangent.x);
    let scale=clamp(min(s.view.x,s.view.y)/1071.,0.67,2.37);
    let size=max(a.size,b.size)*scale;
    let radius=9.31*scale;
    let penPad=vec2f(0.47+1.13*size,0.67+3.39*size);
    let pad=select(penPad,vec2f(2.61*radius),diffuse);
    let square=vec2f(f32(v&1u),f32(v>>1u))*2.-1.;
    let local=square*(pad+vec2f(reach,0.));
    let delta=tangent*local.x+norm*local.y;
    let xy=0.5*(p+q)+2.*delta/s.view.xy;
    // Positive widths mark a pen. A negative width carries the wider
    // diffusion radius in the same flat interpolant.
    let first=vec4f(a.color*a.light,select(a.size*scale,-radius,diffuse));
    let last=vec4f(b.color*b.light,select(b.size*scale,-radius,diffuse));
    return Beam(vec4f(xy,0.,1.),local,first,last,reach);
}

@fragment fn traceGlow(b:Beam)->@location(0) vec4f {
    let part=satur(0.5+0.5*b.local.x/max(1e-5,b.reach));
    let note=mix(b.first,b.last,part);
    let size=note.a;
    let x=abs(b.local.y);
    if size<0. {
        let along=abs(b.local.x);
        let spread=-2.47*size;
        let span=smoothstep(-spread,spread,along+b.reach)-smoothstep(-spread,spread,along-b.reach);
        let halo=max(0.,exp(-0.5*sq(x/size))-0.033)*span;
        let light=note.rgb*vec3f(0.69,1.,0.91)*(0.177*s.style.z*halo);
        return vec4f(light*s.solo.x,0.);
    }
    let aa=0.931;
    let coverage=1.-smoothstep(size-aa,size+aa,x)-smoothstep(-aa,aa,-size-x);
    let glow=pin(x,3.11*size)*(1.-smoothstep(1.79*size,0.67+3.39*size,x));
    let along=abs(b.local.x);
    let spread=0.47+1.13*size;
    let integrated=smoothstep(-spread,spread,along+b.reach)-smoothstep(-spread,spread,along-b.reach);
    let exposure=coverage+0.217*sq(glow)*s.style.z;
    let light=note.rgb*exposure*integrated;
    let opacity=1.-exp(-0.31*max(light.r,max(light.g,light.b)));
    let rgb=1.-exp(-light);
    let shade=0.133*glow*(1.-coverage)*integrated;
    return vec4f(rgb,opacity+shade)*s.solo.x;
}
