// Chronos, a slit-scan exposure. Each row of the dial records a
// different slice of the last phrase. The film reverses midway.
const CS_PITCH=vec3f(0.003,0.001,0.021);
const CS_VELVET=vec3f(0.029,0.009,0.117);
const CS_ORCHID=vec3f(0.641,0.019,1.139);
const CS_CREAM=vec3f(1.919,1.671,0.837);
const CS_GILT=vec3f(1.619,0.917,0.217);
const CS_ROSE=vec3f(1.779,0.053,0.151);
const CS_LAGOON=vec3f(0.007,0.097,0.177);
const CS_TIDE=vec3f(0.031,1.13,0.817);

struct CsRecord {
    @builtin(position) pos:vec4f,
    @location(0) p:vec2f,
    @location(1) hands:vec3f,
    @location(2) plate:vec3f,
    @location(3) stage:vec2f,
    @location(4) lamps:vec3f,
    @location(5) strikes:vec3f,
}

fn csNote(k:f32,age:f32)->vec4f {
    let tone=detailHistory(k,age);
    let v=sampleHistory(k,age);
    return vec4f(v,v*(tone.x*2.-1.),v*tone.y,tone.z);
}

fn csKnock(band:u32)->f32 {
    let f=11.7*s.marks[band*2u];
    return dot(s.marks[band*2u+1u],1./(1.+f*f));
}

// Integrate the three hands back to the shutter time. Each vertical
// neighbour sees one sliver more or less of the recorded phrase.
fn csExposure(age:f32)->vec3f {
    var total=vec3f(0.);
    for(var i=0u;i<32u;i++) {
        let t=(f32(i)+0.5)*age/32.;
        let bass=sampleHistory(0.191,t)+sampleHistory(0.273,t);
        let middle=sampleHistory(0.471,t)+sampleHistory(0.517,t);
        let treble=sampleHistory(0.691,t)+sampleHistory(0.833,t);
        total+=vec3f(bass,middle,treble);
    }
    return total*(age/(32.*60.));
}

@vertex fn csShutter(@builtin(vertex_index) v:u32)->CsRecord {
    let k=f32(v/2u)/768.;
    let t=s.special.y;
    let uv=vec2f(f32(v&1u),k)*2.-1.;
    let aspect=s.view.xy/min(s.view.x,s.view.y);
    let now=csNote(k,0.);
    let old=csNote(k,16.+95.*k);
    let open=smoothstep(1.431,9.111,t)*(1.-smoothstep(19.391,24.673,t));
    let shutter=0.011+open*0.989;
    let sweep=smoothstep(8.73,15.137,t)*(1.-smoothstep(16.331,22.331,t));
    let flip=smoothstep(12.037,17.131,t);
    let scan=mix(k,1.-k,flip);
    let clock=scan*shutter*227.;
    let lag=csExposure(clock);
    let age=clock/60.;
    let color=csNote(k,clock);
    let hit=vec3f(csKnock(0u),csKnock(1u),csKnock(2u));
    let note=dot(now,vec4f(0.91,0.13,0.57,0.73))+0.571*old.x;
    let lamp=0.71*color.x+0.53*color.z+0.37*color.w;
    let hand=TAU*fract(s.wheel.y/vec3f(96.,8.,2.));
    let edition=s.special.z;
    let turns=hand-vec3f(0.19,0.873,2.047)*age-lag*vec3f(0.519,1.497,4.731);
    let hands=turns+vec3f(0.531*edition,0.071,0.497)+0.091*hit;
    let waves=0.137*sin(4.937*age-1.173*t)+0.077*cos(2.131*age+0.891*t);
    let offset=shutter*(waves+0.109*s.stereo.x+0.021*(lag.x-lag.y));
    let hinge=0.091*sin(0.41*t+0.93*edition)+0.019*now.y;
    let turnTime=1.73*age+0.39*lag.y+0.173*lag.z;
    let twist=0.11*turnTime+0.27*sin(4.1*age-0.91*t);
    let stretch=1.+0.113*shutter*sin(age*3.113+0.47*t)+0.013*note;
    let magnify=0.219*(1.-smoothstep(0.217,3.47,t))+0.31*sweep;
    let size=1.167-magnify;
    let q=uv*aspect*size;
    let center=vec2f(offset,0.071*cos(0.831*t)*(1.-shutter));
    let bend=turn((q-center)*vec2f(stretch,1.),hinge+shutter*twist);
    let stage=vec2f(sweep,flip);
    let plate=vec3f(q,turnTime);
    let lamps=vec3f(note,lamp,0.63*old.x+0.39*old.z);
    return CsRecord(vec4f(uv,0.,1.),bend,hands,plate,stage,lamps,hit);
}

fn csFill(d:f32,aa:f32)->f32 {
    return 1.-smoothstep(-aa,aa,d);
}

fn csRule(d:f32,w:f32,aa:f32)->f32 {
    let span=w*w+aa*aa;
    return w*sqrt(span)/(span+d*d);
}

fn csHour(q:vec2f,idx:u32,aa:f32)->f32 {
    // Typeset each quarter from three cuts, I, V and X. Tangential
    // spacing keeps the numerals upright with respect to the rim.
    var counts=array<u32,12>(3u,1u,2u,3u,2u,1u,2u,3u,4u,2u,1u,2u);
    let count=counts[idx];
    let slot=q.x/0.067+0.5*f32(count);
    let j=u32(clamp(floor(slot),0.,f32(count-1u)));
    let p=vec2f((slot-0.5-f32(j))*0.067,q.y);
    let full=abs(p.y)-0.067;
    let cross=abs(abs(p.x)-0.351*abs(p.y))-0.0089;
    let fork=abs(abs(p.x)-0.173*(p.y+0.067))-0.0071;
    let serif=max(abs(p.y)-0.063,abs(p.x)-0.021);
    let stem=min(abs(p.x)-0.009,max(serif,0.053-abs(p.y)));
    let left=select(0u,1u,idx==4u || idx==9u);
    let special=j==left && (idx==0u || idx>=4u);
    let glyph=select(stem,select(fork,cross,idx==0u || idx>=9u),special);
    return csFill(max(glyph,full),aa);
}

// Two blued steel hands with keyhole ends. Rotate each strip before
// cutting their outlines so the tip carries the same history as the root.
fn csHand(p:vec2f,a:f32,h:f32,w:f32,aa:f32)->vec3f {
    let q=turn(p,a);
    let radius=length(q-vec2f(0.,h*0.779));
    let r=abs(q.x);
    let guard=pin(q.y-0.217,0.069);
    let width=w*(1.031-satur(q.y/h)+0.31*guard);
    let blade=max(r-width,max(-0.217-q.y,q.y-h));
    let eye=abs(radius-w*1.179)-0.47*w;
    let tip=length(q+vec2f(0.,0.191))-1.29*w;
    let contour=min(min(blade,eye),tip);
    let aperture=0.679*w-radius;
    let field=max(contour,aperture);
    let plate=csFill(field,aa);
    let bright=csFill(field+0.0067,aa);
    let edge=csRule(r,0.0031,aa);
    return vec3f(plate,bright,bright*edge);
}

fn csSun(a:f32,r:f32,aa:f32,time:f32)->vec3f {
    let gold=csRule(r-0.577,0.0039,aa)+csRule(r-0.599,0.0031,aa);
    let fringe=sin(12.*a+time);
    let petals=0.41+0.117*fringe;
    let lobe=csRule(r-petals,0.0039,aa);
    let halo=csRule(r-0.331+0.093*cos(12.*a-time),0.0037,aa);
    let core=csRule(r-0.209,0.007,aa);
    let wedge=sin(36.*a+time+3.*r);
    let spoke=pin(wedge,0.23)*(1.-smoothstep(0.039,0.173,aa*36.));
    let rays=csFill(r-0.53,aa)*smoothstep(0.081,0.197,r)*spoke;
    return vec3f(gold+core,lobe+halo,rays);
}

fn csNeedle(p:vec2f,hands:vec3f,aa:f32,light:f32,r:f32,base:vec3f,hit:vec3f)->vec3f {
    let hour=csHand(p,hands.x,0.507,0.057,aa);
    let minute=csHand(p,hands.y,0.791,0.033,aa);
    let hourInk=mix(CS_PITCH,CS_GILT,hour.y);
    let minuteInk=mix(CS_PITCH,CS_TIDE+hit.y*0.67*CS_CREAM,minute.y);
    let first=mix(base,hourInk+hour.z*CS_CREAM,hour.x);
    let second=mix(first,minuteInk+minute.z*CS_CREAM,minute.x);
    let q=turn(p,hands.z);
    let tail=length(q+vec2f(0.,0.231));
    let line=max(abs(q.x)-0.0067,max(q.y-0.931,-0.237-q.y));
    let one=min(line,abs(tail-0.061)-0.011);
    let red=(1.13+light)*CS_ROSE;
    let hand=mix(second,red,csFill(one,aa));
    // A bass hit opens the pivot. The minute hand flashes with the snare
    // and the smallest divisions on the rim catch the high percussion.
    let crown=r/(1.+0.89*hit.x);
    let root=mix(CS_CREAM,CS_PITCH,csFill(crown-0.053,aa));
    let glint=csRule(crown,0.013,aa);
    let jewel=mix(root,red+CS_CREAM*glint,csFill(crown-0.031,aa));
    let ring=csRule(crown-0.107,0.0089,aa)*hit.x;
    let pinion=hand+red*csRule(one,0.019,aa)*0.39+ring*CS_GILT;
    return mix(pinion,jewel,csFill(crown-0.071,aa));
}

fn csClock(p:CsRecord,q:vec2f,aa:f32)->vec3f {
    let a=atan2(q.x,q.y+1e-7);
    let tick=round(a*(12./TAU));
    let index=u32(i32(tick+12.)%12);
    let hourPoint=turn(q,tick*(TAU/12.));
    let r=length(q);
    let l=p.lamps;
    let time=p.plate.z;
    let t=s.special.y;
    let dark=mix(CS_VELVET,CS_LAGOON,p.stage.y);
    let shade=0.5+0.5*sin(a*2.+0.7*t+time);
    let shine=pin(q.y-0.471*q.x-0.711*sin(0.71*t),0.173);
    let iris=mix(CS_ORCHID,CS_ROSE,shade);
    let accent=mix(CS_TIDE,CS_GILT,shade);
    let gold=CS_GILT*(0.471+0.31*l.x+0.91*shine)+CS_CREAM*0.19*l.y;
    let groove=csRule(r-0.941,0.017,aa);
    let edge=csRule(r-0.993,0.0071,aa)+0.63*csRule(r-1.021,0.0031,aa);
    let crown=pin(r-0.971,0.029);
    let ring=csRule(r-0.661,0.0047,aa);
    let base=mix(CS_PITCH,dark*1.71,0.51+0.43*shade);
    let enamel=base+iris*pin(r-0.597,0.217)*(0.073+0.239*l.y);
    let figures=csHour(hourPoint-vec2f(0.,0.747),index,aa);
    let notch=csRule(hourPoint.x,0.0069,aa)*pin(r-0.879,0.057);
    let small=csRule(sin(30.*a)*0.031,0.0031,aa)*pin(r-0.881,0.021);
    let tickMarks=max(small*(1.+1.37*p.strikes.z),notch);
    let corona=csSun(a,r,aa,0.317*t+time);
    let strands=gold*corona.x+accent*(0.87*corona.y+0.311*corona.z);
    let center=iris*pin(r-0.331,0.311)*(0.079+0.379*l.x);
    let face=enamel+center+strands*(0.471+0.713*l.x+0.531*l.y);
    let glyph=CS_CREAM*figures*(0.871+0.743*l.x);
    let track=gold*(tickMarks*1.73+ring+groove+edge)+iris*0.59*crown;
    return csNeedle(q,p.hands,aa,l.x+l.y,r,face+track+glyph,p.strikes);
}

@fragment fn csTime(p:CsRecord)->@location(0) vec4f {
    let t=s.special.y;
    let cone=p.stage.x;
    let xy=p.plate.xy;
    let arc=length(p.p);
    let curve=0.731*cos(0.371*t)+0.317*sin(p.plate.z*3.71);
    let q=turn(p.p,cone*curve*arc);
    let aa=min(0.047,0.479*length(fwidth(q)));
    let key=p.lamps.x;
    let extra=0.91*p.lamps.y+p.lamps.z;
    let camera=0.51+0.47*cos(arc*3.171-0.219*t+0.731*p.plate.z);
    let light=0.079+0.37*key+0.221*extra;
    let color=mix(CS_ORCHID,CS_ROSE,camera);
    let haze=pin(arc-1.,0.217)*(0.171+0.31*p.lamps.y);
    let corners=pin(abs(xy.x)+abs(xy.y)-1.771,0.031);
    let angle=atan2(xy.y,xy.x+1e-7);
    let star=sin(angle*27.+t*0.17+arc*3.1);
    let ray=pin(star,0.217);
    let fan=0.51+0.47*cos(angle*36.+0.371*t);
    let paper=CS_PITCH+CS_VELVET*(0.31+0.37*fan);
    let beam=pin(sin(xy.x*4.17+t*0.571+p.plate.z),0.37);
    let sky=paper+color*(haze+(0.31*ray+0.73*beam)*light)+CS_GILT*corners*light;
    let dial=csClock(p,q,aa);
    let ink=mix(sky,dial,csFill(arc-1.031,aa));
    let grain=0.947+0.107*noise2(p.pos.xy*1.173);
    return vec4f(ink*grain,1.);
}
