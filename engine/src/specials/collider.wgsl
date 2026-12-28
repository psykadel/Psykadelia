// Collider. A transverse view of colliding stereo beams swings
// down the beam pipe as a cloud of tracks outgrows the instrument.
const CO_RUBY=vec3f(1.417,0.011,0.093);
const CO_AMBER=vec3f(1.679,0.497,0.031);
const CO_AZURE=vec3f(0.037,0.531,1.373);
const CO_MINT=vec3f(0.017,1.139,0.639);
const CO_UV=vec3f(0.487,0.017,1.31);
const CO_WHITE=vec3f(1.301,1.331,1.471);

struct CoLens {
    t:f32, yaw:f32, tilt:f32, roll:f32, focal:f32, depth:f32,
    fan:f32, leak:f32, spin:f32,
}

fn coLens()->CoLens {
    let t=s.special.y;
    let id=0.31*s.special.z;
    let out=smoothstep(0.53,7.87,t);
    let past=smoothstep(8.01,16.137,t);
    let fan=smoothstep(6.93,14.71,t);
    let leak=smoothstep(13.117,21.79,t);
    let yaw=-1.617+0.067*out+1.578*past+0.171*sin(t*0.379+id)*out;
    let tilt=0.111-0.231*sin(t*0.371+0.67)*out;
    let a=s.view.x/s.view.y;
    let portrait=1.-smoothstep(0.673,1.177,a);
    let roll=0.041*sin(t*0.611+id)+0.133*past+portrait*1.51;
    let fit=mix(0.927-0.137*leak,1.291-0.119*leak,portrait);
    let focal=2.11*min(1.,fit*a);
    let depth=2.473+2.013*out+2.13*fan-3.061*leak;
    let spin=id+0.183*t;
    return CoLens(t,yaw,tilt,roll,focal,depth,fan,leak,spin);
}

fn coEye(p:vec3f,c:CoLens)->vec3f {
    let a=turn(p.xz,c.yaw);
    let b=turn(vec2f(p.y,a.y),c.tilt);
    return vec3f(turn(vec2f(a.x,b.x),c.roll),b.y);
}

fn coProject(p:vec3f,c:CoLens)->vec4f {
    let z=c.depth-p.z;
    return vec4f(p.xy*c.focal/vec2f(s.view.x/s.view.y,1.),z-0.141,z);
}

fn coEnergy(key:f32)->vec3f {
    let lo=mix(CO_RUBY,CO_AMBER,smoothstep(0.11,0.43,key));
    let hi=mix(CO_MINT,CO_UV,smoothstep(0.561,0.97,key));
    return mix(lo,hi,smoothstep(0.41,0.57,key));
}

// Two barrels. Each stave contains four scintillators. Swing
// the far end of each stave out about the near edge of the first.
struct CoMount {
    side:f32, azimuth:f32, hinge:f32, offset:vec2f,
}

fn coMount(i:u32,c:CoLens)->CoMount {
    let side=select(-1.,1.,i>=16u);
    let a=f32(i%16u)*(TAU/16.)+c.spin*side;
    let b=satur(c.fan+0.11*c.fan*sin(3.*a));
    let hinge=-b*(0.951+0.173*cos(4.*a));
    let radial=0.823+0.521*b+3.731*c.leak;
    let axial=0.703+0.37*b;
    return CoMount(side,a,hinge,vec2f(radial,axial));
}

fn coAxis(v:vec3f,m:CoMount,offset:vec2f)->vec3f {
    let p=turn(v.xz,m.hinge)+offset;
    let xy=turn(vec2f(p.x,m.side*v.y),m.azimuth);
    return vec3f(xy,m.side*p.y);
}

// Keep an exact frequency bin for each crystal and its trail. Slide
// between adjacent recorded rows instead of kicking every orbit sideways
// when the history advances. All three taps stay behind the live edge.
fn coMemory(band:i32,delay:i32)->f32 {
    let past=amplitude(band,row(delay));
    return mix(past,amplitude(band,row(delay-1)),s.transport.y);
}

struct CoStave {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) point:vec3f,
    @location(1) @interpolate(perspective,centroid) normal:vec3f,
    @location(2) @interpolate(flat) mat:u32,
    @location(3) @interpolate(flat) signal:vec4f,
    @location(4) @interpolate(flat) charge:vec3f,
    @location(5) @interpolate(perspective,centroid) local:vec3f,
}

@vertex fn coBank(@location(0) point:vec4i,@location(1) normal:vec4f,
                  @location(2) ids:vec4u,@builtin(instance_index) i:u32)->CoStave {
    let c=coLens();
    let m=coMount(i,c);
    let q=vec3f(point.xyz)*(2./32767.);
    let band=4u*i+ids.z;
    let f=f32(band)/127.;
    let level=amplitude(i32(band),0);
    let detail=unpack4x8unorm(bands.rows[0].detail[band]);
    let memory=coMemory(i32(band),33);
    let charge=coEnergy(f);
    let pan=0.5+m.side*(detail.x-0.5);
    let signal=vec4f(level,detail.z,memory,pan);
    let v=coAxis(q-vec3f(0.823,0.,0.),m,m.offset);
    let p=coEye(v,c);
    let n=coEye(coAxis(normal.xyz,m,vec2f(0.)),c);
    return CoStave(coProject(p,c),p,n,ids.x,signal,charge,q);
}

@fragment fn coChamber(p:CoStave)->@location(0) vec4f {
    let id=p.mat;
    let n=normalize(p.normal);
    let eye=normalize(vec3f(0.,0.,coLens().depth)-p.point);
    let h=reflect(-eye,n);
    let gloss=1.49*pin(h.y-0.617,0.097)+1.17*pin(h.x+0.313,0.093);
    let bank=pin(h.z-0.173,0.051)+0.713*pin(h.y+0.73,0.11);
    let edge=1.-satur(dot(n,eye));
    let beam=normalize(-p.point);
    let metal=vec3f(0.17,0.213,0.291);
    let gold=vec3f(0.717,0.313,0.147);
    let surface=select(metal,gold,id==1u);
    let strip=0.157+0.137*n.y+1.131*gloss+0.717*sq(edge)+0.211*bank;
    let lamp=0.039+0.171*satur(dot(n,beam))*(0.531+1.17*s.rhythm.z);
    var col=surface*strip;
    if id==0u {col=metal*strip*0.139;}
    if id==2u {col=vec3f(0.021,0.093,0.137)*strip;}
    if id==3u || id==4u {
        let level=p.signal.x;
        let light=0.147+1.279*level+1.537*p.signal.y+0.571*p.signal.z;
        let flash=p.charge*(0.641+0.719*p.signal.w)*light;
        let tile=abs(fract((p.local.zy-0.163)*vec2f(6.30915,7.))-0.5);
        let seam=smoothstep(0.41,0.49,max(tile.x,tile.y));
        let glass=0.151*strip+0.037*sq(edge);
        let lit=select(0.839-0.339*seam,1.411,id==4u);
        col=flash*lit+CO_WHITE*glass*light+0.11*metal;
    }
    let q=p.local;
    let rail=pin(abs(q.y)-0.083,0.007);
    let rib=0.427+0.313*cos(q.z*93.);
    let edgeLight=pin(abs(q.z-0.633)-0.613,0.021);
    let silver=id==6u || id==1u;
    if silver {
        let metalFilm=CO_AZURE*(0.471*bank+0.351*rail);
        let ribs=mix(1.,0.461+0.713*rib,smoothstep(0.151,0.211,abs(q.y)));
        col=col*ribs+metalFilm;
    }
    if id==0u || id==2u {
        let window=pin(abs(q.y)-0.071,0.007);
        let slot=smoothstep(0.139,0.227,abs(q.y));
        let led=window*edgeLight*0.571+0.13*slot*sq(rib);
        col+=p.charge*(led+0.049*bank)+metal*0.119*gloss;
    }
    col+=p.charge*lamp;
    return vec4f(col,1.);
}

struct CoFilament {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) weight:f32,
    @location(1) @interpolate(perspective,centroid) light:vec3f,
    @location(2) @interpolate(perspective,centroid) white:f32,
}

fn coStroke(v:vec3f,d:vec3f,c:CoLens,side:f32,r:f32,
            light:vec3f,white:f32)->CoFilament {
    let p=coEye(v,c);
    let tangent=coEye(d,c);
    let z=c.depth-p.z;
    let w=r+0.811*max(0.,z)/(s.view.y*c.focal);
    let proj=tangent.xy*z+tangent.z*p.xy;
    let normal=vec2f(-proj.y,proj.x)/max(0.0001,length(proj));
    let pos=coProject(p+vec3f(normal*w*side,0.),c);
    return CoFilament(pos,side,light,white);
}

// A helix has constant axial speed. Its circular projection
// goes through the vertex and turns through 2*arc radians.
// High momentum makes the path straighter. Slower particles
// can turn back before they reach the crystal.
@vertex fn coTrack(@builtin(vertex_index) v:u32,
                   @builtin(instance_index) i:u32)->CoFilament {
    let x=f32(v/2u)/48.;
    let u=x*(0.583+0.417*x);
    let side=2.*f32(v%2u)-1.;
    let c=coLens();
    let m=coMount(i/4u,c);
    let key=f32(i)/127.;
    let k=i32(i);
    let level=amplitude(k,0);
    let detail=unpack4x8unorm(bands.rows[0].detail[i]);
    let mass=0.539*level+0.31*coMemory(k,9)+0.151*coMemory(k,23);
    let charge=select(-1.,1.,(i%2u)==0u);
    let skew=detail.x-0.5;
    let momentum=satur(0.137+mass+0.231*charge*skew*level);
    let arc=charge*mix(2.991,0.211,momentum);
    let counter=coAxis(vec3f(0.,0.,0.163+0.317*f32(i%4u)),m,m.offset);
    let chord=counter.xy/sin(min(abs(arc),0.5*PI));
    let dir=turn(chord,arc*(u-1.));
    let xy=dir*sin(u*abs(arc));
    let tangent=abs(arc)*turn(dir,arc*u);
    // Outside the tracker the same two charges leave tapering
    // bubble-chamber spirals. Different pitches lose energy at
    // different rates. Differentiate the curve for the ribbon edge.
    let loss=seedAt(vec2f(f32(i),s.special.z));
    let step=charge*(10.49+2.83*loss-1.31*mass);
    let fall=1.371+0.793*loss;
    let r=0.533+0.487*key+0.179*mass+0.353*charge*skew*level;
    let spin=0.389*c.t+0.531*sin(0.39*c.t+s.special.z);
    let sway=sin(spin+TAU*key+0.151*loss);
    let center=vec2f(charge*r,0.207*sway+0.497*(key-0.5));
    let offset=turn(center,step*u)*exp(-fall*u);
    let slope=fall*offset-step*vec2f(-offset.y,offset.x);
    let depth=(loss-0.5)*1.227+1.71*(key-0.5);
    let p=mix(vec3f(xy,counter.z*u),vec3f(center-offset,depth*u),c.leak);
    let d=mix(vec3f(tangent,counter.z),vec3f(slope,depth),c.leak);
    let age=u*89.;
    let trail=sampleHistory(key,age);
    let ripple=detailHistory(key,age);
    let spark=min(2.077,0.231*level+0.93*trail+1.317*ripple.z+0.373*mass);
    let size=0.00131+0.00573*spark+0.003*level;
    let cool=mix(CO_AZURE,CO_MINT,0.19+0.53*loss);
    let bath=select(mix(CO_RUBY,CO_AMBER,loss),cool,charge>0.);
    let colour=mix(coEnergy(key),bath,c.leak);
    let dot=0.637+0.363*cos(131.71*u);
    let jet=colour*(0.117+spark)*(dot+0.731*spark)+colour*0.327*c.leak*(0.331+u);
    let glint=pin(u,0.097)*(0.117+detail.z)+0.83*ripple.z;
    return coStroke(p,d,c,side,size,jet,glint);
}

// One fine thread per pitch class from either side of the stereo image.
@vertex fn coBeam(@builtin(vertex_index) v:u32,
                  @builtin(instance_index) i:u32)->CoFilament {
    let u=f32(v/2u)/96.;
    let side=2.*f32(v%2u)-1.;
    let c=coLens();
    if c.leak>0.97 {
        return CoFilament(vec4f(2.,2.,0.,1.),0.,vec3f(0.),0.);
    }
    let pitch=i%12u;
    let bank=i/12u;
    let charge=2.*f32(bank)-1.;
    let tone=s.notes[pitch/4u][pitch%4u];
    let wave=bands.waveform[min(v/2u*2u,255u)][bank];
    let key=f32(pitch)/11.;
    let spread=(0.041+0.117*tone+0.113*wave)*(1.-c.leak);
    let ring=turn(vec2f(spread,0.),key*5.7596+charge*(c.spin+u*8.3));
    let xy=ring*smoothstep(0.,0.271,u);
    let z=u*(3.73-3.71*c.leak);
    let p=vec3f(xy,z*charge);
    let d=vec3f(8.3*charge*vec2f(-xy.y,xy.x),(3.73-3.71*c.leak)*charge);
    let hot=(0.411+tone+abs(wave))*(1.-c.leak);
    let hue=select(CO_AMBER,CO_AZURE,bank==1u);
    let packet=pin(fract(c.t*1.713+u*2.31)-0.5,0.099);
    let col=hue*(0.371+hot)*(0.27+0.873*packet)*(1.-smoothstep(0.61,0.97,c.leak));
    let w=0.0011+0.004*hot;
    return coStroke(p,d,c,side,w,col,0.817*packet*hot);
}

@fragment fn coIon(p:CoFilament)->@location(0) vec4f {
    let w=1.-satur(abs(p.weight));
    // Even with a single covered sample, keep subpixel axial strips
    // within their physical range when the camera looks along them.
    let color=clamp(p.light,vec3f(0.),vec3f(11.))*(0.497+1.331*w)
             +CO_WHITE*clamp(p.white,0.,3.)*w;
    return vec4f(color,1.);
}

@fragment fn coStar(p:Pixel)->@location(0) vec4f {
    let q=(p.uv*2.-1.)*vec2f(s.view.x/s.view.y,1.);
    let t=s.special.y;
    let r=length(q);
    let h=turn(q,0.11*t);
    let light=weaveCloud(h*2.47+0.113*t);
    let mist=pin(q.y+0.371*q.x,0.447);
    let col=mix(CO_UV,CO_AZURE,smoothstep(-1.,0.57,q.x));
    let star=dust(h*17.,t);
    let rim=pin(r-0.437,0.413);
    let smoke=col*light*(0.079+0.171*mist)*rim;
    let heat=0.137+0.427*s.rhythm.z+0.371*s.rhythm.w;
    let hot=CO_AMBER*(0.43+heat)*pin(r,0.139)+CO_WHITE*(1.+heat)*pin(r,0.047);
    return vec4f(vec3f(0.009,0.011,0.037)+CO_WHITE*star+hot+smoke,1.);
}
