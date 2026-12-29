// Brewster. Glass clockwork viewed through crossed polarizers.
// Each pinion compresses the sun and meets the annulus. Light up
// the pressure field between the loaded teeth, even at a standstill.
const BR_COAL=vec3f(0.007,0.003,0.029);
const BR_RUSSET=vec3f(0.39,0.071,0.029);
const BR_GOLD=vec3f(1.53,0.739,0.157);
const BR_SNOW=vec3f(1.461,1.73,1.831);
const BR_GLASS=vec3f(0.029,0.259,0.411);
const BR_IRIS=vec3f(0.477,0.133,1.773);
const BR_LAGOON=vec3f(0.019,1.231,1.279);
const BR_PINK=vec3f(1.759,0.031,0.463);
const BR_ORBIT=0.72;

struct BrCrystal {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) point:vec3f,
    @location(1) @interpolate(perspective,centroid) normal:vec3f,
    @location(2) @interpolate(perspective,centroid) disc:vec2f,
    @location(3) @interpolate(perspective,centroid) key:vec2f,
    @location(4) @interpolate(flat) force:vec4f,
    @location(5) @interpolate(flat) code:vec4u,
}

fn brFlash(i:u32,lag:f32)->f32 {
    let a=(s.marks[2u*i]-lag)*9.79;
    return dot(s.marks[2u*i+1u],1./(1.+a*a));
}

fn brAct()->vec4f {
    let t=s.special.y;
    let close=1.-smoothstep(1.07,9.71,t);
    let rise=smoothstep(8.31,13.97,t)*(1.-smoothstep(17.41,22.191,t));
    let floatOut=smoothstep(10.71,15.39,t)*(1.-smoothstep(16.39,20.81,t));
    let finish=smoothstep(19.29,23.71,t);
    return vec4f(close,rise,floatOut,finish);
}

fn brCarrier()->f32 {
    return 0.043*s.special.y+TAU*fract(s.wheel.y/128.)+0.327*s.special.z;
}

fn brView(act:vec4f)->mat3x3f {
    let t=s.special.y;
    let wide=smoothstep(0.77,1.39,s.view.x/s.view.y);
    let yaw=0.211*cos(0.371*t)+0.679*act.y*wide;
    let roll=0.19*sin(0.271*t)-0.271*act.x+0.71*act.y*(1.-wide);
    let side=vec3f(cos(yaw),0.,-sin(yaw));
    let axis=vec3f(sin(yaw),0.,cos(yaw));
    return mat3x3f(side,vec3f(0.,cos(roll),0.)+sin(roll)*axis,
                   vec3f(0.,-sin(roll),0.)+cos(roll)*axis);
}

fn brRadius(act:vec4f)->vec3f {
    let zoom=1.213-0.759*act.x+0.157*act.y-0.109*act.w;
    let window=s.view.xy/min(s.view.x,s.view.y);
    return vec3f(window*zoom,4.831);
}

fn brOrigin(act:vec4f)->vec2f {
    return vec2f(0.519,0.131)*act.x+vec2f(-0.037,0.017)*act.y;
}

fn brPressure()->vec3f {
    let drum=vec3f(brFlash(0u,0.053),brFlash(1u,0.091),brFlash(2u,0.07));
    let d=vec3f(0.831,0.58,0.391)+drum*vec3f(0.317,0.291,0.211);
    return d+s.spectrum.xyz*vec3f(0.219,0.391,0.409);
}

// Radial and axial displacement of a loose pinion, followed by
// the axial travel of the sun. Reuse for the exposed light paths.
fn brTravel(a:f32,act:vec4f)->vec3f {
    let spread=act.z*(0.219+0.069*s.stereo.y);
    let slip=0.119*act.z*sin(a+1.3*s.special.y);
    return vec3f(spread,slip,0.613*act.y+0.193*act.z);
}

fn brProject(view:vec3f,act:vec4f)->vec4f {
    let lens=brRadius(act);
    let w=1.-view.z/lens.z;
    return vec4f((view.xy-brOrigin(act))/lens.xy,0.831*w-0.397,w);
}

@vertex fn brWheel(@location(0) packed:vec4i,@location(1) n:vec4f,
                    @location(2) code:vec4u)->BrCrystal {
    let act=brAct();
    let angle=brCarrier();
    let pitch=f32(code.z)/75.;
    let id=code.y;
    let planet=id>0u && id<7u;
    let contact=TAU*(f32(id)-1.)/6.;
    let c=select(0.,BR_ORBIT,planet)*vec2f(cos(contact),sin(contact));
    // The carrier advances by a third of the sun's angle.
    // Relative to the carrier the sun makes two turns while each
    // pinion makes four in reverse. The outer hoop stays fixed.
    let a=select(select(3.*angle,-3.*angle,planet),0.,id==7u);
    let model=vec3f(packed.xyz)*(2./32767.);
    let local=turn(model.xy-c,a);
    let center=turn(c,angle);
    let support=local+center;
    let high=select(select(1.,0.,planet),-1.,id==7u);
    let gap=brTravel(angle+contact,act);
    let height=gap.z*high+gap.y*f32(planet);
    let axis=select(angle,angle+contact,planet);
    let q=vec3f(local+center*(1.+gap.x),model.z+height);
    let frame=brView(act);
    let view=frame*q;
    let pos=brProject(view,act);
    let normal=frame*vec3f(turn(n.xy,a),n.z);
    let f=brPressure();
    let drive=select(0.,f[(id+2u)%3u],planet);
    return BrCrystal(pos,view,normal,turn(local,-axis)/pitch,support,vec4f(f,drive),code);
}

// Radial load on a disc (Daniels, Kollmer & Puckett, eqs. 15-17).
// Keep the two deviatoric components (xx - yy, 2xy). Isotropic
// tension cancels. A finite contact patch rounds the pole.
fn brContact(d:vec2f,n:vec2f)->vec2f {
    let r=1./(dot(d,d)+0.0039);
    let mag=dot(d,n)*r;
    return vec2f(d.x*d.x-d.y*d.y,2.*d.x*d.y)*(r*mag);
}

fn brOpposed(p:vec2f,n:vec2f)->vec2f {
    return brContact(n-p,n)+brContact(n+p,n);
}

fn brTension(p:BrCrystal)->vec2f {
    let q=p.disc;
    let pair=brOpposed(q,vec2f(1.,0.));
    if p.code.y>0u && p.code.y<7u {return pair*p.force.w;}
    let b=brOpposed(q,vec2f(0.5,0.8660254));
    let c=brOpposed(q,vec2f(-0.5,0.8660254));
    return pair*p.force.x+b*p.force.y+c*p.force.z;
}

fn brPrism(stress:vec2f,note:vec4f,act:vec4f)->vec3f {
    let t=s.special.y;
    let k=length(stress);
    let angle=0.57*sin(0.591*t)+0.173*s.stereo.x;
    let axes=turn(stress,2.*angle);
    let crossPower=sq(axes.y)/(0.009+dot(stress,stress));
    let phase=k*(5.31+1.79*act.x+1.79*act.w+1.37*act.y)/(1.+k*0.107);
    let lens=0.869+0.131*sin(0.919*t);
    let wave=phase*lens+1.437*note.x+0.93*note.y+1.11*note.z;
    // Three bands of white light through crossed polarizers.
    let beam=0.5-0.5*cos(wave*vec3f(0.791,1.,1.293));
    let colour=beam*beam;
    let halo=vec3f(0.57,0.731,0.93)*beam;
    let exposed=mix(0.79,0.39+crossPower*0.711,act.y+0.21*act.x);
    let flare=0.319*note.x+0.317*note.w+0.17*note.y;
    return (colour+0.237*halo)*(exposed+flare);
}

@fragment fn brStress(p:BrCrystal)->@location(0) vec4f {
    let n=p.normal*inverseSqrt(max(dot(p.normal,p.normal),0.00001));
    let eye=normalize(vec3f(0.,0.,4.831)-p.point);
    let r=reflect(-eye,n);
    let rim=sq(1.-satur(dot(n,eye)));
    let act=brAct();
    let k=satur(0.5+0.491*p.key.x);
    let radius=length(p.disc);
    let age=11.7+97.*abs(1.-radius)+13.*(p.key.y+1.);
    let fresh=sampleHistory(k,0.);
    let old=sampleHistory(k,age);
    let detail=sampleDetail(127.*k,0);
    let notes=vec4f(fresh,old,detail.z,fresh*detail.y);
    let energy=notes.x+0.71*notes.y+0.717*notes.z+0.93*notes.w;
    let spot=pin(r.y+0.397*r.x-0.379,0.071)+0.51*pin(r.x-0.639,0.097);
    let strip=pin(r.y-0.557*r.x+0.231,0.039)+pin(r.x+0.339,0.031);
    let studio=BR_SNOW*(spot+0.51*strip);
    let metal=mix(BR_RUSSET,BR_GOLD,sq(0.5+0.5*r.y))*(0.87+0.33*energy);
    if p.code.w!=0u {
        // The outer bezel and chased pinion rims project to only
        // a couple of pixels. Use broad sources on brushed metal
        // to keep the moving specular from breaking into points.
        let milling=pin(r.y+0.319*r.x-0.433,0.39)+0.631*pin(r.x+0.271,0.37);
        let satin=0.71+0.27*n.y+0.29*milling;
        let soft=BR_GOLD*satin*(0.691+0.253*energy)+BR_SNOW*0.179*milling;
        let collar=p.code.y!=7u && radius<0.391;
        var gear=select(soft,metal+studio*(0.71+0.33*energy),collar);
        if p.code.x==0u {gear=BR_COAL+BR_GLASS*sq(r.y)+BR_SNOW*0.109*milling;}
        if p.code.x==6u {gear=BR_GLASS*0.39+BR_SNOW*satin*0.571;}
        if p.code.x==3u {
            let flash=brFlash(p.code.y%3u,0.001);
            gear=mix(BR_PINK,BR_LAGOON,0.5+0.5*n.y)*(0.61+energy+0.89*flash)+studio*0.79;
        }
        return vec4f(gear,1.);
    }
    let pressure=brTension(p);
    let image=brPrism(pressure,notes,act);
    let side=abs(dot(n,eye));
    let light=0.39+0.61*abs(dot(n,vec3f(-0.373,0.519,0.831)));
    let turntable=atan2(p.disc.y,p.disc.x+0.00001);
    let dial=abs(fract(turntable*f32(p.code.z)/TAU)-0.5);
    let score=pin(dial-0.391,0.071)*pin(radius-0.819,0.037);
    let chamfer=pin(radius-0.951,0.021)+0.47*pin(radius-0.639,0.011);
    let sparkle=score*(0.171+0.311*energy)+chamfer*(0.31+0.51*energy);
    let tint=mix(BR_IRIS,BR_LAGOON,k);
    let reflection=studio*(0.047+0.031*act.y+0.231*rim);
    let plate=BR_COAL+image*(0.17+light)+reflection+tint*sparkle;
    let tooth=mix(BR_COAL,BR_GLASS,0.5+0.5*n.y)*(0.319+0.877*energy)
             +BR_GOLD*spot*(0.131+0.093*energy)+0.293*image;
    let glass=mix(tooth,plate,smoothstep(0.091,0.531,side));
    return vec4f(glass+tint*rim*(0.109+0.117*energy),1.);
}

@fragment fn brScope(p:Pixel)->@location(0) vec4f {
    let act=brAct();
    let view=brRadius(act);
    let q=(p.uv-0.5)*view.xy*vec2f(2.,-2.)+brOrigin(act);
    let t=s.special.y;
    let r=length(q);
    let a=atan2(q.y,q.x+0.00001);
    let m=sampleHistory(p.uv.x,0.);
    let echo=sampleHistory(p.uv.x,13.+193.*p.uv.y);
    let v=0.5+0.5*sin(3.*a+0.379*t+0.719*s.stereo.x);
    let light=0.419*m+0.391*echo;
    let blue=mix(BR_IRIS,BR_LAGOON,v);
    let ring=pin(r-1.193,0.011)+0.391*pin(r-1.247,0.009);
    let gauge=pin(sin(a*61.),0.137)*pin(r-1.311,0.057);
    let corona=pin(r-0.771,0.371)+0.31*pin(r-1.471,0.139);
    let sky=BR_COAL+blue*(0.067+light*0.379)*corona;
    let bench=blue*ring*(0.217+light)+BR_GOLD*gauge*(0.27+0.71*m);
    return vec4f(sky+bench,1.);
}

struct BrRay {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) beam:vec4f,
    @location(1) @interpolate(perspective,centroid) uv:vec2f,
}

// The gears come apart along their common axis. Keep the last
// contacts in view as three dispersed wavelengths of each note.
@vertex fn brRay(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->BrRay {
    let act=brAct();
    if act.y<0.021 {
        return BrRay(vec4f(2.,2.,1.,1.),vec4f(0.),vec2f(0.));
    }
    let u=f32(v/2u)/72.;
    let edge=2.*f32(v%2u)-1.;
    let channel=i%3u;
    let id=i/6u;
    let outer=i%6u>=3u;
    let a=brCarrier()+TAU*f32(id)/6.;
    let dir=vec2f(cos(a),sin(a));
    let tangent=vec2f(-dir.y,dir.x);
    let contact=select(0.48,0.96,outer);
    let gap=brTravel(a,act);
    let k=satur(0.5+dir.x*contact*0.49);
    let past=sampleHistory(k,9.+129.*u);
    let level=sampleHistory(k,0.);
    let hot=brFlash(id%3u,0.47*u);
    let glow=0.751*level+0.719*past+0.53*hot;
    let size=smoothstep(0.07,0.537,act.y);
    let width=size*(0.0041+0.0043*glow);
    let lean=f32(channel)-1.;
    let curl=sin(PI*u)*size;
    let helix=a+u*TAU-s.special.y*1.91;
    let wave=vec2f(0.071,0.067+0.039*past)*vec2f(cos(helix),sin(helix));
    let split=wave+vec2f(0.039,0.059)*lean;
    let z=select(gap.z,-gap.z,outer);
    let radius=contact+gap.x*BR_ORBIT*u+curl*split.x;
    let q=vec3f(dir*radius+tangent*curl*split.y,mix(z,gap.y,u));
    // Face each strand toward the viewer, including where the
    // two lenses coincide in projection and a flat strip vanishes.
    let slope=PI*cos(PI*u)*size*split+curl*TAU*vec2f(-wave.y,wave.x);
    let delta=vec3f(dir*(gap.x*BR_ORBIT+slope.x)+tangent*slope.y,gap.y-z);
    let view=brView(act);
    let point=view*q;
    let eye=vec3f(0.,0.,brRadius(act).z)-point;
    let normal=cross(eye,view*delta);
    let pixel=point+normal*inverseSqrt(max(0.0001,dot(normal,normal)))*edge*width;
    let hue=select(select(BR_PINK,BR_LAGOON,channel==1u),BR_IRIS,channel==2u);
    return BrRay(brProject(pixel,act),vec4f(hue,glow),vec2f(edge,past));
}

@fragment fn brSpectrum(p:BrRay)->@location(0) vec4f {
    let core=pin(p.uv.x,0.311);
    return vec4f(p.beam.rgb*(0.321+0.67*p.beam.w+core)+BR_SNOW*core*p.uv.y,1.);
}
