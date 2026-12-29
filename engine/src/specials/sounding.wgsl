// Sounding. A print with two shores. When the red sun sets the
// second impression rolls out overhead and the whale changes seas.
const SO_INK=vec3f(0.007,0.014,0.029);
const SO_RICE=vec3f(1.391,1.167,0.781);
const SO_TEA=vec3f(1.219,0.54,0.16);
const SO_MOON=vec3f(0.407,1.391,1.437);

fn soTurn()->f32 {
    return smoothstep(9.731,16.351,s.special.y);
}

fn soFiber(q:vec2f)->f32 {
    return 0.817+0.19*noise2(q*vec2f(139.,341.))+0.183*noise2(q*vec2f(9.,87.));
}

fn soStroke(x:f32,thick:f32)->f32 {
    let aa=clamp(fwidth(x),0.009,0.93);
    let d=abs(fract(x)-0.5);
    return (1.-smoothstep(thick-0.5*aa,thick+0.5*aa,d))*(1.-smoothstep(0.53,0.94,aa));
}

struct SoBlock {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) local:vec3f,
    @location(1) @interpolate(perspective,centroid) normal:vec3f,
    @location(2) @interpolate(perspective,centroid) sound:vec4f,
    @location(3) @interpolate(flat) part:u32,
}

// The foam responds at once. Give the flukes some inertia instead
// of allowing a single analysis hop to move the whole silhouette.
fn soDrive()->f32 {
    let age=clamp(s.marks[0]*6.41,vec4f(0.),vec4f(8.));
    return min(1.,dot(s.marks[1],age*age*exp(2.-2.*age)));
}

fn soAngle(x:f32)->f32 {
    let pump=2.173*s.special.y+2.83*x+0.293*s.special.z;
    let swing=(0.39+0.081*s.rhythm.x)*sin(pump)-0.213*soDrive();
    return smoothstep(0.,1.26,0.284-x)*swing;
}

fn soRoll(q:vec3f,bank:f32,yaw:f32,slope:f32)->vec3f {
    let p=vec3f(q.x,turn(q.yz,bank));
    let a=turn(p.xz,yaw);
    return vec3f(turn(vec2f(a.x,p.y),slope),a.y);
}

fn soSwim(q:vec3f,bank:f32,yaw:f32,slope:f32)->vec3f {
    let root=vec2f(0.027,0.);
    let p=vec3f(turn(q.xy-root,soAngle(q.x))+root,q.z);
    return soRoll(p,bank,yaw,slope);
}

// Weight the downstroke at the tail stock. Propagate the bend along the
// body with a second, delayed articulation out to the tips of the flukes.
@vertex fn soBreach(@location(0) point:vec4i,@location(1) normal:vec4f,
                    @location(2) codes:vec4u)->SoBlock {
    let q=vec3f(point.xyz)*(2./32767.);
    let t=s.special.y;
    let other=soTurn();
    let phase=0.293*s.special.z;
    let aspect=s.view.x/s.view.y;
    let portrait=1.-smoothstep(0.47,1.33,aspect);
    let crest=smoothstep(0.,6.19,t)-smoothstep(8.53,15.97,t)+smoothstep(17.37,23.47,t);
    let drift=sin(0.571*t-1.14);
    let bank=0.443*sin(0.757*t+phase)+PI*other+0.16*s.stereo.x;
    let yaw=0.389*cos(0.497*t+phase)-0.23*drift+0.117*s.gesture.y;
    let slope=(0.51+0.37*portrait)*cos(0.397*t-0.809)+0.13+0.067*s.gesture.y;
    // Keep the whole silhouette on the sheet even when the long axis
    // of the animal and the flukes align in a vertical window.
    let head=soSwim(vec3f(0.959,-0.071,0.),bank,yaw,slope).xy;
    let left=soSwim(vec3f(-1.03,-0.024,0.358),bank,yaw,slope).xy;
    let right=soSwim(vec3f(-1.03,-0.024,-0.358),bank,yaw,slope).xy;
    let dorsal=soSwim(vec3f(-0.109,0.599,0.),bank,yaw,slope).xy;
    let lo=min(min(left,right),min(min(head,dorsal),vec2f(-0.58)));
    let hi=max(max(left,right),max(max(head,dorsal),vec2f(0.58)));
    let paper=vec2f(aspect,1.)*0.919;
    let span=2.*paper/(hi-lo);
    let scale=min(min(span.x,span.y),1.047+0.081*crest);
    let pitch=satur(0.5+0.5*q.x);
    let now=sampleHistory(pitch,0.);
    let echo=sampleHistory(pitch,193.*(1.-pitch));
    let detail=sampleDetail(127.*pitch,0);
    var p=q;
    var n=normal.xyz;
    if codes.y==2u {
        let arm=2.*f32(codes.z)-1.;
        let flap=arm*(0.317*sin(t*1.473+arm*0.577)+0.13*s.lead.z+0.117*s.stereo.y);
        let elbow=vec2f(-0.091,arm*0.108);
        p=vec3f(p.x,elbow+turn(p.yz-elbow,flap));
        n=vec3f(n.x,turn(n.yz,flap));
    }
    let tail=smoothstep(0.,1.26,0.284-q.x);
    let pump=2.173*t+2.83*q.x+phase;
    n=vec3f(turn(n.xy,soAngle(q.x)+tail*0.337*q.x*cos(pump)),n.z);
    let lift=(1.-2.*other)*(0.013+0.071*crest-0.093*drift+0.039*s.lead.z);
    let path=vec2f((0.131*sin(t*0.423-1.677)+0.041*s.stereo.x)*min(1.,aspect),lift);
    let flight=soSwim(p,bank,yaw,slope);
    let pos=flight.xy*scale+clamp(path,-paper-lo*scale,paper-hi*scale);
    let face=soRoll(n,bank,yaw,slope);
    return SoBlock(vec4f(pos.x/aspect,pos.y,0.49-0.161*flight.z,1.),q,face,
                   vec4f(now,echo,detail.z,detail.y),codes.y);
}

@fragment fn soPrint(p:SoBlock)->@location(0) vec4f {
    let q=p.local;
    let side=vec2f(q.x,q.y);
    let n=normalize(p.normal);
    let other=soTurn();
    let foam=mix(SO_RICE,SO_MOON,other);
    let rim=1.-satur(n.z);
    let tooth=soFiber(side);
    let sun=dot(n,vec3f(-0.511,0.761,0.39));
    let fromSky=mix(sun,-sun,other);
    // White eye patches, a hook running up the flank, a silver saddle
    // and an unbroken jaw line. These stay in the skin through the roll.
    let patchUV=turn(side-vec2f(0.542,0.033),0.32)/vec2f(0.108,0.043);
    let eye=length((side-vec2f(0.701,-0.035))*vec2f(1.,1.25));
    let mouth=q.y+0.062-0.123*sq(q.x-0.733);
    let throat=-0.071-0.149*smoothstep(0.209,0.54,0.771-q.x);
    let waist=-0.129+0.084*smoothstep(0.03,0.47,-q.x);
    let hook=length(turn(side-vec2f(-0.101,-0.075),0.455)/vec2f(0.19,0.038));
    let saddle=length(turn(side-vec2f(-0.165,0.177),0.83)/vec2f(0.087,0.111));
    let milk=max(max(throat,waist)-q.y,0.041*(1.-min(length(patchUV),hook)));
    let pale=smoothstep(-0.004,0.004,milk);
    let flank=q.y+0.173*sq(q.x-0.23)+0.031*sin(9.*q.x+11.*q.y);
    let carve=soStroke(flank*49.+q.x+0.31*tooth,0.133);
    let seam=soStroke(flank*17.-q.x,0.057);
    var dye=SO_INK+vec3f(0.009,0.037,0.077)*smoothstep(-0.37,1.,fromSky);
    dye+=vec3f(0.047,0.147,0.231)*carve*smoothstep(0.41,0.81,fromSky);
    let note=satur(0.57*p.sound.x+0.631*p.sound.y+0.43*p.sound.z);
    let current=0.319+0.931*other+0.29*p.sound.w;
    let line=sin(63.*flank-3.11*q.x-1.759*s.special.y);
    let song=vec3f(0.047,0.743,1.01)*current*note*(0.34*carve+0.79*seam+0.16*sq(line));
    dye+=song;
    if p.part==0u {
        dye=mix(dye,foam*0.41,0.81*(1.-smoothstep(0.81,1.01,saddle)));
        dye=mix(dye,foam*(0.639+0.123*fromSky-0.107*carve+0.27*note),pale);
        if q.x>0.714 {
            dye=mix(dye,SO_INK,0.937*pin(mouth,0.0037));
        }
        dye=mix(dye,SO_TEA,(1.-smoothstep(0.009,0.014,eye)));
        dye=mix(dye,SO_INK,(1.-smoothstep(0.005,0.008,eye)));
    }
    dye+=mix(SO_TEA,foam,other)*smoothstep(0.72,0.92,rim)*(0.291+0.537*satur(fromSky));
    return vec4f(tooth*dye,1.);
}

// Each rank is one side of a paper wave. A pair of travelling orbits
// bunch the top of each rising crest. Angular speed grows as sqrt(k),
// so shorter wavelengths travel more slowly across the print.
struct SoSurf {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) sheet:vec4f,
    @location(1) @interpolate(perspective,centroid) sound:vec4f,
}

struct SoCrest {
    xy:vec2f, mark:vec4f, high:f32, push:f32, sign:f32,
}

fn soWave(u:f32,level:u32)->SoCrest {
    let aspect=s.view.x/s.view.y;
    let i=f32(level%3u);
    let up=select(1.,-1.,level>=3u);
    let out=select(soTurn(),1.-soTurn(),level>=3u);
    let x=(2.*u-1.)*(aspect+0.307);
    let key=satur(0.5+0.54*x/aspect);
    let dt=i*(37.+11.*i);
    let now=sampleHistory(key,0.);
    let lag=sampleHistory(key,dt);
    let detail=sampleDetail(127.*key,0);
    let push=0.29*now+0.591*lag+0.173*detail.z;
    let k=3.677+1.171*i;
    let phase=up*k*x-s.special.y*sqrt(k*0.841)+1.79*i+0.29*s.special.z;
    let small=up*13.17*x-3.33*s.special.y+5.71*i;
    let orbit=cos(phase);
    let rise=0.153*orbit+0.031*cos(small)+0.109*push;
    let chop=0.537*sin(phase)/k+0.009*sin(small);
    let crest=-0.903+0.238*i+(1.-0.163*i)*rise-1.109*out;
    return SoCrest(vec2f(x-up*chop,up*crest),vec4f(now,lag,detail.y,detail.z),orbit,sin(phase),up);
}

@vertex fn soSea(@builtin(vertex_index) id:u32,@builtin(instance_index) level:u32)->SoSurf {
    let u=f32(id/2u)/448.;
    let below=f32(id%2u)*1.327;
    let i=f32(level%3u);
    let wave=soWave(u,level);
    let depth=select(0.117+0.053*i,0.781,i>1.);
    let pos=vec4f(wave.xy.x*s.view.y/s.view.x,wave.xy.y-below*wave.sign,depth,1.);
    return SoSurf(pos,vec4f(below,i,wave.high,wave.push),wave.mark);
}

@fragment fn soWater(p:SoSurf)->@location(0) vec4f {
    let q=p.pos.xy*2./s.view.y;
    let d=p.sheet.x;
    let i=p.sheet.y;
    let arc=p.sheet.z;
    let other=soTurn();
    let wave=0.43*p.sound.x+0.571*p.sound.y+0.171*p.sound.w;
    let tooth=soFiber(q);
    let thin=cos(31.*q.x+5.*p.sheet.w)+0.331*cos(91.*q.x-4.*d);
    let bevel=d-0.013*(thin+arc)+0.057*sq(d);
    let slope=bevel+0.019*sin(7.*q.x+11.*d);
    let line=soStroke(slope*28.,0.071);
    let toothLine=soStroke(bevel*51.,0.149);
    let curl=0.023+0.021*arc+0.039*wave;
    let ink=mix(vec3f(0.014,0.079,0.157),vec3f(0.057,0.009,0.153),other);
    let emerald=mix(vec3f(0.013,0.477,0.491),vec3f(0.101,0.499,0.893),other);
    let pearl=mix(SO_RICE,SO_MOON,other);
    let b=0.17*i+0.123*arc+0.391*wave+0.17*p.sound.z;
    var dye=mix(ink,emerald,satur(b+0.117*thin-1.73*d));
    dye+=emerald*(0.31+wave)*(0.37*toothLine+0.71*line);
    dye=mix(dye,SO_INK,0.83*(1.-smoothstep(0.002,0.008,abs(bevel-curl))));
    let white=max(1.-smoothstep(curl-0.004,curl+0.004,bevel),1.-smoothstep(0.004,0.011,d));
    dye=mix(dye,pearl*(0.71+0.401*wave+0.193*p.sound.w),white);
    return vec4f(tooth*dye,1.);
}

struct SoSalt {
    @builtin(position) pos:vec4f,
    @location(0) uv:vec2f,
    @location(1) color:vec3f,
}

@vertex fn soFleck(@builtin(vertex_index) v:u32,@builtin(instance_index) id:u32)->SoSalt {
    let i=id/256u;
    let seed=vec2f(f32(id),s.special.z);
    let u=(f32(id%256u)+seedAt(seed))/256.;
    let h=seedAt(seed+1.49);
    let wave=soWave(u,3u*i+1u);
    let t=fract(h+s.special.y*(0.593+0.671*seedAt(seed+3.7)));
    let spring=4.*t*(1.-t);
    let chip=seedAt(seed+11.19);
    let lift=(0.19+0.19*chip+0.22*s.spectrum.z)*satur(0.419+0.61*wave.high+0.51*wave.mark.y);
    let size=0.013*spring*(0.237+chip)*(0.441+0.897*lift+0.77*wave.mark.w);
    let dir=vec2f(0.11*t,0.019+lift*spring)*wave.sign;
    let uv=vec2f(f32(v/2u),f32(v%2u))*2.-1.;
    let speck=turn(uv*vec2f(0.83,1.43)*size,1.77*t-0.93);
    let pos=wave.xy+dir+speck;
    let c=mix(SO_RICE,SO_MOON,soTurn())*(0.73+0.41*wave.mark.x);
    return SoSalt(vec4f(pos.x*s.view.y/s.view.x,pos.y,0.191,1.),uv,c);
}

@fragment fn soSpray(p:SoSalt)->@location(0) vec4f {
    if dot(p.uv,p.uv)>1. { discard; }
    return vec4f(p.color,1.);
}

@fragment fn soSun(p:Pixel)->@location(0) vec4f {
    let t=s.special.y;
    let other=soTurn();
    let aspect=s.view.x/s.view.y;
    let q=(p.uv-0.5)*vec2f(2.*aspect,-2.);
    let radius=min(1.,aspect);
    let wind=q+vec2f(0.037*t+0.19*s.special.z,0.);
    let tooth=soFiber(q);
    let screenY=mix(q.y,-q.y,other);
    let heat=smoothstep(-0.63,0.877,screenY);
    let day=mix(vec3f(1.791,0.617,0.217),SO_RICE,heat);
    let night=mix(vec3f(0.53,0.059,0.313),vec3f(0.017,0.019,0.099),heat);
    let sky=mix(day,night,other);
    let center=vec2f((-0.687+1.317*other+0.081*sin(0.47*t))*radius,0.463-0.867*other);
    let disk=length(q-center)/radius-0.369-0.031*s.lead.z;
    let ring=soStroke(19.*disk,0.081);
    let gold=SO_TEA*(0.57+0.39*s.rhythm.z);
    let glow=pin(disk,0.087);
    var dye=mix(sky,gold,ring*(0.037+0.751*glow));
    let sun=mix(vec3f(1.533,0.061,0.019),vec3f(1.93,1.111,0.371),other);
    dye=mix(dye,sun*(0.979+0.317*screenY),1.-smoothstep(-0.005,0.003,disk));
    // Bands of mist with silver lining and narrow cuts across the sun.
    let fog=noise2(wind*vec2f(1.183,5.797))+0.313*noise2(wind*vec2f(3.731,24.91));
    let lining=pin(fog-0.913,0.027);
    let cloud=smoothstep(0.91,0.97,fog);
    let smoke=mix(vec3f(0.261,0.171,0.198),vec3f(0.117,0.04,0.339),other);
    dye=mix(dye,smoke,cloud*0.583);
    dye+=lining*gold*0.47;
    let stars=q*21.;
    let dust=seedAt(floor(stars));
    let jitter=vec2f(seedAt(floor(stars)+13.),seedAt(floor(stars)+3.15))-0.5;
    let spark=pin(length(fract(stars)-0.5-0.721*jitter),0.063);
    dye+=other*SO_MOON*spark*smoothstep(0.811,0.99,dust)*(0.73+0.53*s.spectrum.z);
    return vec4f(tooth*dye,1.);
}

// Wrap a separate fan of white cuts over each breaking point. Carry
// its identity with the travelling phase, even off the edge of the sheet.
@vertex fn soCurl(@builtin(vertex_index) id:u32,@builtin(instance_index) rank:u32)->SoSurf {
    let level=rank/24u;
    let up=select(1.,-1.,level>=3u);
    let i=f32(level%3u);
    let k=3.677+1.171*i;
    let column=f32(rank%24u)-13.;
    let x=up*(column*TAU+s.special.y*sqrt(k*0.841)-1.79*i-0.29*s.special.z)/k;
    let aspect=s.view.x/s.view.y;
    if abs(x)>aspect+0.41 {
        return SoSurf(vec4f(2.,0.,1.,1.),vec4f(0.),vec4f(0.));
    }
    let crest=soWave(0.5+0.5*x/(aspect+0.307),level);
    let v=f32(id%2u);
    let u=f32(id/2u)/48.;
    let rnd=seedAt(vec2f(column,i+s.special.z));
    let stamp=0.43*crest.mark.x+0.57*crest.mark.y;
    let breaker=0.5+0.5*sin(0.917*s.special.y+TAU*rnd+0.29*i);
    let power=satur(0.641*breaker+0.731*stamp+0.091*soDrive());
    let scale=(0.137+1.099*power)*(1.-0.139*i);
    let a=3.819-(5.79+0.79*rnd)*u;
    let r=0.023+0.313*sq(1.-u);
    let nib=0.201*sq(1.-u)*smoothstep(0.,0.153,u);
    let under=(1.-v)*(1.-smoothstep(0.117,0.467,u));
    let curl=vec2f(0.137,-0.021-0.231*under)+vec2f(cos(a),sin(a))*(r+nib*(v-0.771));
    let pos=crest.xy+up*scale*curl;
    let depth=select(0.111+0.053*i,0.77,i>1.);
    return SoSurf(vec4f(pos.x/aspect,pos.y,depth,1.),vec4f(u,v,rnd,scale),crest.mark);
}

@fragment fn soBarrel(p:SoSurf)->@location(0) vec4f {
    let u=p.sheet.x;
    let v=p.sheet.y;
    let crest=u+0.047*sin(61.*u+p.sheet.z*11.);
    let w=0.211*v+0.379*u+0.017*sin(87.*u+p.sheet.z);
    let pearl=mix(SO_RICE,SO_MOON,soTurn());
    let glaze=mix(vec3f(0.017,0.391,0.429),vec3f(0.101,0.237,0.691),soTurn());
    let rake=soStroke(v*3.+0.71*crest,0.139);
    let white=smoothstep(0.232,0.261,w)*smoothstep(0.17,0.26,crest);
    let dye=mix(SO_INK,glaze,0.149+0.219*v+0.451*rake+0.39*p.sound.y);
    let lip=0.833+0.223*p.sound.x+0.311*p.sound.w;
    let fleck=0.781*pin(v-0.917,0.083);
    return vec4f(mix(dye,pearl*lip,satur(white+fleck))*soFiber(p.pos.xy*2./s.view.y),1.);
}
