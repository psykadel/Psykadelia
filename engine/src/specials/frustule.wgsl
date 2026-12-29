// Frustule. A slide of glass algae swims into a Victorian
// arrangement, then into the shape of a much older creature.
const FT_INK=vec3f(0.0031,0.0091,0.029);
const FT_POOL=vec3f(0.027,0.21,0.239);
const FT_MILK=vec3f(1.23,1.183,0.937);
const FT_GOLD=vec3f(1.817,0.917,0.261);
const FT_CYAN=vec3f(0.119,1.239,1.217);
const FT_BERRY=vec3f(1.233,0.119,0.491);

struct FtSlide {
    extent:vec2f,
    focus:f32,
    settle:f32,
    bearing:f32,
    stage:f32,
    pan:vec2f,
    stroke:vec3f,
}

fn ftKit(i:u32)->f32 {
    let age=s.marks[i];
    let d=8.491*(age-0.071);
    let w=smoothstep(vec4f(-0.013),vec4f(0.061),age);
    return dot(s.marks[i+1u],w/(1.+d*d));
}

fn ftSlide()->FtSlide {
    let t=s.special.y;
    let ar=s.view.x/s.view.y;
    let tall=1.-smoothstep(0.791,1.281,ar);
    let focus=smoothstep(3.331,7.917,t);
    let settle=smoothstep(4.371,11.731,t);
    let swim=smoothstep(9.391,15.113,t);
    let stage=0.17*t+0.27*s.special.z;
    let roll=(0.29-0.23*smoothstep(14.,21.,t))*sin(stage+1.31)*swim;
    let bearing=PI*0.5*tall+roll;
    let span=vec2f(1.399-0.59*tall,0.739+0.66*tall);
    let extent=vec2f(ar,1.)*max(span.x/ar,span.y);
    let pan=swim*vec2f(0.091*sin(1.13*t),0.067*cos(0.83*t));
    let stroke=vec3f(ftKit(0u),ftKit(2u),ftKit(4u));
    return FtSlide(extent,focus,settle,bearing,stage,pan,stroke);
}

struct FtCell {
    at:vec2f,
    size:vec2f,
    angle:f32,
    kind:u32,
}
// Build a single half. Two kinds of pennate shell for the leg
// and pleura, short girdle valves on the back and centric eyes.
fn ftFossil(j:u32,side:f32,c:FtSlide)->FtCell {
    let i=f32(j%11u);
    let u=i/10.;
    let t=s.special.y;
    let beat=TAU*fract(s.wheel.y*0.25);
    let pull=cos(beat*2.-i*0.69+side*0.317+c.stage);
    let push=cos(beat-i*0.71+side*1.31+c.stage);
    let x=0.317-i*0.091;
    let r=0.403-0.117*u*u;
    let h=0.131-0.063*u*u;
    let knee=vec2f(x-0.027+0.033*pull,r-0.011+0.033*push);
    if j<11u {
        let angle=1.713+0.29*pull;
        let q=knee-0.109*vec2f(cos(angle),sin(angle));
        return FtCell(q,vec2f(0.137,0.017),angle,0u);
    }
    if j<22u {
        let angle=2.477+0.37*push+0.21*c.stroke.x;
        let q=knee+0.097*vec2f(cos(angle),sin(angle));
        return FtCell(q,vec2f(0.117,0.011),angle,0u);
    }
    if j<33u {
        let q=vec2f(x,h*0.47);
        return FtCell(q,vec2f(h*0.511,0.041),1.571,3u);
    }
    if j<44u {
        let q=vec2f(x-0.011,h+0.043);
        return FtCell(q,vec2f(0.059,0.041),1.753,1u);
    }
    if j<55u {
        let q=vec2f(x-0.053,h+0.147-0.031*u*u);
        return FtCell(q,vec2f(0.109,0.037),1.947+0.151*u,0u);
    }
    if j<66u {
        let q=vec2f(x-0.137,r-0.019);
        return FtCell(q,vec2f(0.113,0.027),2.53+0.137*u,2u);
    }
    if j<77u {
        let a=u*1.251+1.891;
        let q=vec2f(-0.579,0.)+vec2f(0.231,0.167)*vec2f(cos(a),sin(a));
        return FtCell(q,vec2f(0.183,0.016),a,0u);
    }
    if j<95u {
        let a=(f32(j-77u)+0.5)*0.0937;
        let q=vec2f(0.37,0.)+vec2f(0.391,0.373)*vec2f(cos(a),sin(a));
        return FtCell(q,vec2f(0.109-0.027*cos(a),0.021),a-0.131,0u);
    }
    if j<99u {
        let a=f32(j-95u)*0.087;
        return FtCell(vec2f(0.403+a,0.083+0.137*a),vec2f(0.117,0.047),1.471,3u);
    }
    if j==99u {
        return FtCell(vec2f(0.331,0.323),vec2f(0.231,0.043),2.547,2u);
    }
    if j==100u {
        return FtCell(vec2f(0.547,0.229),vec2f(0.127,0.079),-0.627,4u);
    }
    if j<112u {
        let a=0.63+(f32(j-101u)+0.5)*0.113;
        let q=vec2f(0.371,0.)+vec2f(0.271,0.259)*vec2f(cos(a),sin(a));
        return FtCell(q,vec2f(0.037,0.021),a,1u);
    }
    let v=(f32(j-112u)+0.5)/26.;
    let wave=t*1.413+side*0.673-3.91*v;
    let bend=0.297+0.091*cos(wave)+0.091*c.stroke.z;
    let q=vec2f(0.741+0.511*v,0.093+v*bend);
    return FtCell(q,vec2f(0.0147,0.013-0.007*v),0.43,1u);
}

fn ftListen(k:f32)->vec4f {
    let activeNote=sampleHistory(k,0.);
    let onset=sampleDetail(127.*k,0);
    let wake=sampleHistory(k,19.+69.*k);
    let ripple=sampleHistory(k,127.+77.*k);
    return vec4f(activeNote+0.391*onset.z,wake,ripple,(2.*onset.x-1.)*activeNote);
}

struct FtValve {
    @builtin(position) pos:vec4f,
    @location(0) p:vec2f,
    @location(1) @interpolate(flat) id:vec4f,
    @location(2) @interpolate(flat) tone:vec4f,
    @location(3) @interpolate(flat) led:vec3f,
}

@vertex fn ftLens(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->FtValve {
    let uv=vec2f(f32(v&1u),f32(v/2u))*2.-1.;
    let side=select(-1.,1.,i%2u==0u);
    let group=i/276u;
    // Set the compound eyes on top of the surrounding corona.
    let slot=(i%276u)/2u;
    let j=select(slot,237u-slot,slot==100u || slot==137u);
    let t=s.special.y;
    let spurt=smoothstep(13.71,21.41,t);
    let lead=group==4u;
    if !lead && spurt==0. {
        return FtValve(vec4f(2.,2.,0.,1.),uv,vec4f(0.),vec4f(0.),vec3f(0.));
    }
    var c=ftSlide();
    c.stage+=1.791*f32(group);
    let cell=ftFossil(j,side,c);
    let seed=vec2f(f32(i%276u),s.special.z);
    let a=seedAt(seed+0.371);
    let b=seedAt(seed+19.391);
    let z=seedAt(seed+7.117);
    let k=satur((cell.at.x+0.977)/1.841);
    // As the scale changes, let the low strings pass to the last
    // pair, then the middle voices to the swimmers just behind.
    let row=f32(group/2u);
    let lane=2.*f32(group%2u)-1.;
    let band=0.019+0.259*row+0.317*k+0.017*lane;
    let note=ftListen(select(band,k,lead));
    let hit=note.x+0.571*note.y+0.311*note.z;
    let start=vec2f(a,b)*2.-1.;
    var locus=start*2.453;
    if j==100u {locus=vec2f(side*0.309,-side*0.161);}
    let micro=1.+2.51*(1.-c.focus);
    let eddy=c.stage+19.71*a;
    let drift=vec2f(sin(eddy+t*0.27),cos(eddy-t*0.391));
    let water=(locus+0.119*drift+0.137*vec2f(note.w,side*note.x))*c.extent;
    let sweep=TAU*fract(s.wheel.y/4.)-3.73*k;
    let flick=0.037*cos(sweep)+note.w*0.037;
    let site=cell.at*vec2f(1.,side);
    let spine=vec2f(site.x-0.111,site.y*(0.95+0.073*note.x+0.061*note.y)+flick);
    // As the objective draws back, two pairs swim up from behind.
    // Use the slide's long axis, including in a vertical window.
    let scale=select(0.261+0.093*row,1.-0.399*spurt,lead);
    let follow=0.073*cos(c.stage*3.71)*lane;
    let x=-0.919+0.589*row+(spurt-1.)*2.419+follow;
    let y=lane*(0.193+0.319*row+0.029*sin(c.stage*4.11));
    let center=select(vec2f(x,y),vec2f(0.413*spurt,0.),lead);
    let tilt=select(0.107*sin(c.stage*3.17),0.,lead);
    let body=turn(center+turn(spine,tilt)*scale,c.bearing)+c.pan*scale;
    let u=smoothstep(0.117*a,0.781+0.219*z,c.settle);
    let p=mix(water,body,u)+drift*(0.93*u*(1.-u));
    let tip=side*cell.angle+c.bearing+tilt;
    let angle=tip+(1.-u)*(7.51*z-3.71+0.51*t)+0.129*note.w;
    let size=mix(0.391+0.73*z,1.,u);
    let r=cell.size*(micro*size*scale)*(0.917+0.177*hit+0.131*s.stereo.y);
    let q=uv*1.311;
    let xy=p+turn(q*r,angle);
    let id=vec4f(f32(cell.kind),f32(group),z,c.focus);
    return FtValve(vec4f(xy/c.extent,0.,1.),q,id,note,c.stroke);
}

fn ftRail(d:f32,w:f32)->f32 {
    let aa=0.531*fwidth(d);
    let den=w*w+aa*aa;
    return w*sqrt(den)/(d*d+den);
}

// At the finest scale the perforations collapse to an area
// average. Do that before the stud pattern crosses Nyquist.
fn ftPores(rows:vec2f)->vec2f {
    let fringe=fwidth(rows);
    let step=max(fringe.x,fringe.y);
    let soft=0.039+0.37*step;
    let x=vec2f(rows.x+0.5*floor(rows.y),rows.y);
    let d=length(fract(x)-0.5);
    let dot=1.-smoothstep(0.187-soft,0.227+soft,d);
    let hoop=pin(d-0.313,soft+0.021);
    let shown=1.-smoothstep(0.31,0.97,step);
    return mix(vec2f(0.131,0.271),vec2f(dot,hoop),shown);
}

@fragment fn ftSilica(v:FtValve)->@location(0) vec4f {
    let p=v.p;
    let r=length(p);
    let a=atan2(p.y,p.x+1.e-7);
    let id=v.id;
    let kind=u32(id.x);
    let dark=id.w;
    let note=v.tone;
    let hot=0.71*note.x+0.471*note.y+0.27*note.z;
    let q=abs(p);
    let twist=s.special.y*0.13+17.31*id.z;
    var d=r-1.;
    var rib=r;
    var line=p.y;
    var grid=p*7.31;
    var center=r-0.117;
    switch kind {
        case 0u: {
            // Two finely striated valves, with a raphe down the keel.
            d=max(q.x-1.,q.y-1.+0.93*p.x*p.x);
            line=p.y+0.037*sin(p.x*3.71);
            rib=PI*(17.*p.x+0.93*p.x*q.y);
            grid=vec2f(p.x*19.+0.71*p.x*p.y,p.y*3.17);
            center=length(vec2f(p.x,p.y*0.371))-0.113;
        }
        case 1u: {
            // Small, nearly circular, with rows of perforations.
            d=r-0.973-0.019*cos(9.*a);
            line=r-0.71;
            rib=9.*a;
            grid=vec2f(a*18./TAU,r*5.17);
        }
        case 2u: {
            d=max(q.x-1.,q.y-(1.-0.87*p.x*p.x)*(1.-0.311*p.x));
            line=q.y-0.419+0.19*p.x;
            rib=PI*(11.*p.x+q.y);
            grid=vec2f(p.x*13.,p.y*4.);
            center=p.y;
        }
        case 3u: {
            d=length(max(vec2f(0.),q-vec2f(0.731,0.647)))-0.271;
            line=q.x-0.581;
            rib=7.13*PI*p.y;
            grid=vec2f(p.y*7.17,p.x*6.);
            center=q.y-0.793;
        }
        default: {
            // A silvery rosette with a honeycomb of lenses.
            d=r-1.;
            line=r-0.837;
            rib=15.*a+0.37*sin(3.*a);
            grid=vec2f(p.x*9.11,p.y*6.91);
            center=r-0.477;
        }
    }
    let pores=ftPores(grid);
    let border=ftRail(d,0.027);
    let edge=ftRail(d+0.091,0.021);
    let raphe=ftRail(line,0.037);
    let scar=ftRail(center,0.033);
    let ridge=ftRail(sin(rib),0.147);
    let aa=max(0.019,0.631*fwidth(d));
    let surface=1.-smoothstep(-aa,aa,d);
    let rim=ftRail(d,0.139);
    let pearl=sin(11.71*r-2.91*p.x+twist+note.w);
    let light=0.71+0.19*cos(a+twist)+0.19*pearl;
    let shade=mix(FT_GOLD,FT_CYAN,smoothstep(0.27,0.691,id.z));
    let dye=mix(shade,vec3f(0.371,0.117,1.371),0.357*(1.-0.25*id.y));
    let wash=mix(dye,FT_BERRY,satur(0.291+0.33*note.w+0.271*sin(6.31*p.y+twist)));
    let mesh=0.47*pores.y+0.73*ridge+0.43*edge;
    let relief=mesh+0.61*scar+0.47*raphe;
    let pressure=dot(v.led,vec3f(1.-id.z,0.21,id.z));
    let lumen=(0.391+0.691*hot+0.171*pressure)*light;
    let shell=wash*lumen*(0.411+relief)*(1.-0.731*pores.x);
    let seam=(0.313+0.679*hot)*FT_MILK*(border+edge*0.711+0.73*raphe);
    let glass=FT_POOL*(0.191+0.137*relief)+shell;
    let ink=mix(vec3f(0.019,0.057,0.077),wash,0.37*light);
    let black=ink*(0.511+relief)*light+seam*0.311+FT_GOLD*pores.y*0.211;
    let negative=glass+seam;
    let color=mix(black,negative,dark);
    let density=mix(0.351+0.39*relief,0.831,dark);
    let alpha=satur(surface*density+border*0.731);
    let halo=wash*rim*(0.159+0.279*hot)*dark;
    return vec4f(color*alpha+halo,alpha);
}

struct FtField {
    @builtin(position) pos:vec4f,
    @location(0) p:vec2f,
    @location(1) lamp:f32,
}

@vertex fn ftScope(@builtin(vertex_index) v:u32)->FtField {
    let uv=vec2f(f32(v&1u),f32(v/2u))*2.-1.;
    let c=ftSlide();
    return FtField(vec4f(uv,0.,1.),uv*c.extent,c.focus);
}

fn ftMote(p:vec2f)->f32 {
    let seed=seedAt(floor(p));
    let q=fract(p)-0.5;
    let d=length(q-0.193*vec2f(sin(seed*23.1),cos(seed*31.67)));
    let radius=0.013+0.197*seed*seed;
    let edge=pin(d-radius,0.047);
    return (0.391*edge+pin(d,radius*0.69))*seed;
}

@fragment fn ftField(v:FtField)->@location(0) vec4f {
    let t=s.special.y;
    let p=v.p;
    let q=p+vec2f(0.131+0.119*smoothstep(10.,22.,t),-0.031)*t;
    let w=weaveCloud(q*1.83);
    let film=noise2(p*137.);
    let haze=ftMote(1.43*q+0.471*w)+0.31*ftMote(q*13.31+0.131*t);
    let r=length(p);
    let lamp=0.597+0.171*w+0.217*pin(r,0.911);
    let paper=mix(vec3f(1.127,1.17,0.751),vec3f(0.37,0.949,1.171),w);
    let frost=paper*lamp*(1.-0.39*haze);
    let deep=FT_INK+FT_POOL*sq(w)*0.83+FT_CYAN*haze*(0.063+0.131*s.stereo.y);
    let dark=v.lamp;
    let window=0.471+0.529*pin(r,1.37);
    let bulb=mix(frost,deep,dark)*(0.931+0.137*film);
    let stop=0.137*FT_MILK*ftRail(r-1.573,0.039)*(1.-dark);
    return vec4f(bulb*window+stop,1.);
}
