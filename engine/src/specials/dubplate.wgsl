// Dubplate. A full revolution of the lacquer at 33 1/3 rpm carries
// 108 frames of analysis. Then the stylus lifts and the grooves rise.
const DB_PINK=vec3f(1.591,0.031,0.371);
const DB_AMBER=vec3f(1.591,0.591,0.083);
const DB_BLUE=vec3f(0.019,0.591,1.691);
const DB_CYAN=vec3f(0.017,1.517,1.213);
const DB_PLUM=vec3f(0.31,0.091,1.117);
const DB_WHITE=vec3f(1.417,1.29,1.113);
const DB_PIVOT=vec2f(1.237,0.641);

struct DbLens {
    lift:f32, arm:f32, spin:f32, zoom:f32, incline:f32, turn:f32,
    origin:vec3f, contact:vec2f,
}

fn dbLens()->DbLens {
    let t=s.special.y;
    let near=1.-smoothstep(0.313,8.317,t);
    let pull=smoothstep(9.9,12.137,t);
    let rise=smoothstep(11.17,16.31,t);
    let crown=smoothstep(17.83,25.71,t);
    let cue=-0.361*smoothstep(0.,10.,t);
    let arm=0.251+cue+0.567*pull;
    let spin=-TAU*t/1.8;
    let tip=DB_PIVOT+turn(vec2f(-0.591,-0.807)*1.092,arm);
    let origin=vec3f(mix(vec2f(0.143*(1.-rise),0.),tip,near),0.073+0.683*rise);
    let incline=0.441+0.53*near+0.689*rise-0.29*crown;
    let angle=0.141*sin(t*0.473+0.177*s.special.z)+0.231*near+0.989*crown+0.061*s.stereo.x;
    let aspect=s.view.x/s.view.y;
    let zoom=(0.71+1.691*near-0.063*rise-0.017*crown)*min(1.,0.767*aspect+0.327*near);
    return DbLens(rise,arm,spin,zoom,incline,angle,origin,tip);
}

fn dbRotate(q:vec3f,c:DbLens)->vec3f {
    let p=turn(q.xy,c.turn);
    return vec3f(p.x,turn(vec2f(p.y,q.z),-c.incline));
}

fn dbProject(v:vec3f,c:DbLens)->vec4f {
    let p=dbRotate(v-c.origin,c);
    let d=1.-0.157*p.z;
    return vec4f(p.x*c.zoom*s.view.y/s.view.x,p.y*c.zoom,0.759*d-0.261,d);
}

struct DbModel {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) q:vec3f,
    @location(1) @interpolate(perspective,centroid) n:vec3f,
    @location(2) @interpolate(flat) codes:vec4u,
    @location(3) strength:f32,
}

@vertex fn dbDeck(@location(0) point:vec4i,@location(1) normal:vec4f,
                  @location(2) codes:vec4u)->DbModel {
    let c=dbLens();
    let raw=vec3f(point.xyz)*(2./32767.);
    var q=raw;
    var n=normal.xyz;
    if codes.y==1u {
        q=vec3f(turn(q.xy,c.spin),q.z);
        n=vec3f(turn(n.xy,c.spin),n.z);
    }
    if codes.y==2u {
        let v=q.xy-DB_PIVOT;
        let raise=smoothstep(9.11,10.03,s.special.y);
        q=vec3f(DB_PIVOT+turn(v,c.arm),q.z+0.113*raise*length(v));
        n=vec3f(turn(n.xy,c.arm),n.z);
    }
    var meter=0.;
    if codes.w==1u { meter=sampleHistory(1.-f32(codes.z)/23.,0.); }
    return DbModel(dbProject(q,c),raw,dbRotate(n,c),codes,meter);
}

fn dbAlloy(n:vec3f,ray:vec3f,base:vec3f)->vec3f {
    let r=reflect(ray,n);
    let b=satur(0.5+0.5*n.y);
    let strip=pin(r.x-0.31*r.y-0.49,0.147);
    let soft=pin(r.x+0.437*r.y+0.451,0.083);
    let low=pin(r.y+0.751,0.191);
    let sky=DB_PINK*strip+DB_BLUE*(soft+0.43*low)+DB_WHITE*0.71*pin(r.x+0.123,0.073);
    return base*(0.139+0.317*b+1.037*sky)+0.131*sky;
}

@fragment fn dbCase(p:DbModel)->@location(0) vec4f {
    let mat=p.codes.x;
    let n=normalize(p.n);
    let q=p.q;
    let ray=normalize(vec3f(0.29*(p.pos.xy/s.view.xy-0.5),-1.));
    if mat==3u {
        let c=mix(DB_CYAN,DB_PINK,smoothstep(0.29,0.77,p.strength));
        return vec4f(c*(0.083+1.717*p.strength+0.31*s.rhythm.z),1.);
    }
    if mat==7u {
        let r=max(0.003,length(q.xy));
        let a=atan2(q.y,q.x);
        let ink=0.5+0.5*sin(5.*a+27.*r);
        let band=pin(r-0.161,0.039);
        let stamp=mix(DB_PLUM,DB_PINK,ink);
        let groove=1.-0.673*pin(r-0.261,0.005)-0.47*pin(r-0.139,0.005);
        return vec4f(stamp*(0.439+0.391*band)*groove,1.);
    }
    if mat==2u && p.codes.y==1u {
        let c=0.117+0.077*sin(3.*atan2(q.y,q.x));
        let sub=pin(length(q.xy)-0.61,0.19)*s.rhythm.z;
        return vec4f(vec3f(0.011,0.019,0.033)+DB_PLUM*c*0.151+0.091*DB_BLUE*sub,1.);
    }
    var base=vec3f(0.039,0.033,0.061);
    if mat==6u { base=vec3f(0.821,0.811,0.831); }
    if mat==1u { base=vec3f(1.149,0.547,0.111); }
    if mat==2u { base=vec3f(0.057,0.097,0.119); }
    if mat==5u { base=vec3f(0.281,0.087,0.157); }
    if mat==4u { base=DB_PINK*(0.731+0.473*s.rhythm.z); }
    let alloy=dbAlloy(n,ray,base);
    let grain=noise2(q.xy*vec2f(7.,171.));
    let edge=mix(0.291,1.,smoothstep(1.021,1.217,length(q.xy)));
    let lacquer=mat==0u && p.codes.y==0u;
    let dye=select(alloy,alloy*edge*(0.581+0.39*grain)+0.017*DB_PLUM,lacquer);
    return vec4f(dye,1.);
}

// A moving ring is cut from a narrow pair of bands. Keep a continuous
// attack path around its rim as well as a time-resolved record of the note.
struct DbArc {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) radial:vec4f,
    @location(1) @interpolate(perspective,centroid) depth:vec4f,
    @location(2) @interpolate(perspective,centroid) color:vec3f,
}

fn dbPrism(x:f32)->vec3f {
    let phase=vec3f(0.17,0.479,0.817);
    let c=0.5+0.5*cos(TAU*(x+phase));
    return 0.053+c*c;
}

@vertex fn dbTrack(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->DbArc {
    let c=dbLens();
    let u=f32(v/2u)/160.;
    let lane=f32(i);
    let key=(lane+0.5)/64.;
    let side=f32(v%2u)-0.5;
    let unit=turn(normalize(c.contact),-TAU*u);
    let now=sampleHistory(key,0.);
    // Close the join under the stylus without a sudden step in height.
    let old=mix(sampleHistory(key,u*108.),now,smoothstep(0.929,1.,u));
    let detail=sampleDetail(127.*key,0);
    let energy=old*0.71+0.317*now+0.091*detail.z;
    let t=s.special.y;
    let age=(s.marks[0]-key*0.461)*11.;
    let ripple=min(1.,dot(s.marks[1],vec4f(1.)/(1.+age*age)));
    let r=0.281+0.681*(lane+0.5+side*(1.-0.14*c.lift))/64.;
    let spin=c.spin*0.431+key*9.71;
    let twist=dot(unit,vec2f(sin(spin),cos(spin)));
    let flare=0.073*ripple+0.11*old+0.039*detail.y;
    let radius=r+c.lift*(flare+0.061*twist);
    let z=0.079+c.lift*((1.-key)*1.267+0.157*energy+0.077*ripple+0.151*twist-0.018*side);
    let sway=vec2f(0.127*cos(t*0.931+key*8.157)+0.17*s.stereo.x,0.091*sin(t*1.131+5.7*key));
    let xy=radius*unit+sway*c.lift;
    let pos=dbProject(vec3f(xy,z),c);
    let glint=turn(unit,c.turn+0.131*cos(t*0.397)).x;
    let spectrum=dbPrism(0.23+key*0.741+glint*0.37+0.051*t);
    let ice=mix(DB_BLUE,DB_PINK,0.5+0.5*sin(6.71*key+0.59*t+glint));
    let tint=mix(spectrum,ice,0.313);
    return DbArc(pos,vec4f(side,glint,key,u),vec4f(now,old,detail.z,ripple),tint);
}

@fragment fn dbCut(p:DbArc)->@location(0) vec4f {
    let now=p.depth.x;
    let old=p.depth.y;
    let radial=p.radial;
    let glint=radial.y;
    // Reflections are much narrower across the cut than along its tangent.
    let fan=pin(glint-0.131,0.107)+0.531*pin(glint+0.791,0.083);
    let aa=fwidth(radial.x);
    let groove=cos(radial.x*TAU)*(1.-smoothstep(0.29,0.77,aa));
    let gloss=(0.079+0.351*fan)*(0.761+0.291*groove);
    let pressure=0.381*now+0.69*old+0.129*p.depth.z;
    let caustic=0.149*p.depth.w+0.143*sq(old)+0.101*now;
    let fire=DB_AMBER*pin(min(radial.w,1.-radial.w),0.009)*(0.071+now+0.411*p.depth.z);
    let raised=smoothstep(11.17,16.31,s.special.y);
    let beam=p.color*(0.191+0.591*raised+pressure)*(gloss*2.171+caustic+0.637*pressure+0.139*raised);
    let shade=0.011*DB_BLUE+DB_WHITE*gloss*(0.231+0.211*pressure)+DB_CYAN*raised*0.057*p.depth.w;
    return vec4f(shade+beam+fire+0.197*DB_PINK*p.depth.w*old,1.);
}

@vertex fn dbTrace(@builtin(vertex_index) v:u32,@builtin(instance_index) channel:u32)->DbArc {
    let c=dbLens();
    let j=v/2u;
    let u=f32(j)/255.;
    let side=f32(v%2u)*2.-1.;
    let a=turn(normalize(c.contact),-TAU*u);
    let channelNo=f32(channel);
    let trace=bands.waveform[j][channel]*0.5
        +(bands.waveform[max(j,1u)-1u][channel]+bands.waveform[min(j+1u,255u)][channel])*0.25;
    let wave=mix(trace,bands.waveform[0][channel],smoothstep(0.931,1.,u));
    let width=0.0047+0.0061*c.lift;
    let r=0.161+channelNo*0.071+0.073*c.lift+0.071*wave+side*width;
    let z=0.091+c.lift*(1.471+0.203*wave+0.091*channelNo);
    let tint=select(DB_PINK,DB_CYAN,channel==1u);
    return DbArc(dbProject(vec3f(r*a,z),c),vec4f(side),vec4f(abs(wave)),tint);
}

@fragment fn dbScope(p:DbArc)->@location(0) vec4f {
    return vec4f(p.color*(0.813+0.93*p.depth.x+0.43*(1.-abs(p.radial.x))),1.);
}

@fragment fn dbRoom(p:Pixel)->@location(0) vec4f {
    let q=(p.uv-0.5)*vec2f(2.*s.view.x/s.view.y,-2.);
    let bulbs=vec2f(0.783*sin(0.233*s.special.y)-1.1,0.673);
    let light=DB_BLUE*pin(length(q-bulbs),0.353)+DB_PINK*pin(length(q+bulbs),0.419);
    let haze=weaveCloud(q*vec2f(1.331,2.473)-0.079*s.special.y);
    return vec4f(vec3f(0.011,0.004,0.031)+light*(0.137+0.371*haze),1.);
}
