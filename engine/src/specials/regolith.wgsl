// Regolith. A palette-cycled lunar landscape. The drum, snare and
// cymbals strike three different latitudes. Notes leave hot seams in
// the rock which run from the meridian to the rim.
@group(0) @binding(20) var rgRock:texture_2d<f32>;

const RG_SEA=-0.477;
const RG_BLACK=vec3f(0.003,0.003,0.019);
const RG_PLUM=vec3f(0.127,0.017,0.171);
const RG_NIGHT=vec3f(0.029,0.023,0.131);
const RG_AZURE=vec3f(0.013,0.153,0.491);
const RG_MINT=vec3f(0.039,1.131,1.031);
const RG_ICE=vec3f(1.21,2.17,1.81);
const RG_ORANGE=vec3f(2.21,0.387,0.049);
const RG_SUN=vec3f(2.31,1.417,0.39);

struct Regolith {
    center:vec2f,
    t:f32, id:f32, radius:f32, full:f32, phase:f32, aspect:f32, spin:f32,
}

fn rgSeparation(t:f32,aspect:f32)->f32 {
    let span=smoothstep(8.61,13.17,t)*(1.-smoothstep(16.93,20.87,t));
    return span*min(1.,aspect*0.86);
}

fn rgAge()->Regolith {
    let t=s.special.y;
    let id=s.special.z*0.413;
    let aspect=s.view.x/s.view.y;
    let rise=smoothstep(0.17,6.3,t);
    let full=smoothstep(7.31,12.77,t)*(1.-smoothstep(16.17,21.71,t));
    let fall=smoothstep(20.41,26.91,t);
    let u=0.139*cos(0.247*t+id);
    let pos=vec2f(u*min(aspect,1.43),mix(-0.413,min(0.229,0.337*aspect),rise)-0.27*fall);
    let size=min(0.597,0.723*aspect)*(0.719+0.297*rise+0.137*full-0.311*fall);
    // Reserve room for both the opening and the stereo impacts in a
    // portrait window. Follow the slow envelope, not each kick.
    let room=(0.943-abs(u))*aspect/(1.+0.79*rgSeparation(t,aspect));
    let phase=smoothstep(0.57,17.19,t);
    return Regolith(pos,t,id,min(room,size),full,phase,aspect,0.157*t+id);
}

fn rgThreshold(p:vec2f)->f32 {
    let code=vec2u(p);
    let x=code.x ^ code.y;
    let y=code.y;
    let a=((x&1u)<<3u)|((y&1u)<<2u)|(x&2u)|((y&2u)>>1u);
    return (f32(a)+0.5)/16.-0.5;
}

fn rgSkyInk(k:f32)->vec3f {
    switch i32(k) {
        case 0: {return RG_BLACK;}
        case 1: {return vec3f(0.019,0.009,0.083);}
        case 2: {return vec3f(0.037,0.017,0.181);}
        case 3: {return vec3f(0.107,0.023,0.251);}
        case 4: {return vec3f(0.231,0.033,0.257);}
        case 5: {return vec3f(0.433,0.051,0.219);}
        case 6: {return vec3f(0.713,0.083,0.163);}
        case 7: {return vec3f(1.117,0.181,0.159);}
        case 8: {return vec3f(1.319,0.351,0.169);}
        default: {return RG_SUN;}
    }
}
fn rgIce(k:f32)->vec3f {
    switch i32(k) {
        case 0: {return RG_NIGHT;}
        case 1: {return vec3f(0.053,0.041,0.279);}
        case 2: {return RG_AZURE;}
        case 3: {return vec3f(0.019,0.331,0.581);}
        case 4: {return vec3f(0.027,0.647,0.79);}
        case 5: {return RG_MINT;}
        case 6: {return vec3f(0.511,1.731,1.29);}
        default: {return RG_ICE;}
    }
}

fn rgFissure(y:f32)->f32 {
    let fold=abs(fract(1.71*y+0.13)-0.5);
    let crack=noise2(vec2f(y*31.,0.13));
    let chisel=noise2(vec2f(y*83.,0.51));
    return y*0.181+0.423*(fold-0.25)+0.139*(crack-0.5)+0.079*(chisel-0.5);
}
fn rgOpen(h:Regolith)->f32 {
    return rgSeparation(h.t,h.aspect)*(0.603+0.119*s.rhythm.x+0.043*s.chord.y);
}

// Use the same moon and mountain layers for the lake. Displace the
// reflection on scan lines before quantizing it to the water palette.
fn rgSky(p:vec2f,h:Regolith,d:f32)->vec3f {
    let cloud=weaveCloud(p*vec2f(1.9,2.7)+vec2f(h.id+h.t*0.057,0.051*h.t));
    let haze=weaveCloud(p*vec2f(0.83,4.3)+vec2f(h.id-0.033*h.t,13.71));
    let dist=length(p-h.center);
    let halo=pin(dist-h.radius,0.171)*(1.19+0.33*s.rhythm2.x);
    let line=satur((1.-p.y)*0.657);
    let silk=pin(p.y-0.67*cos(p.x*1.79+h.t*0.131)-0.77+0.21*haze,0.117);
    let sky=1.36+1.39*cloud+6.37*line*line+halo+silk*(0.43+1.77*cloud);
    let plume=max(0.,haze-0.41);
    var backdrop=rgSkyInk(floor(sky+plume*1.91+d));
    let atmo=pin(p.y+0.091,0.37);
    if haze>0.69 {
        backdrop=mix(backdrop,RG_PLUM,0.43);
    }
    let cell=floor(p*vec2f(137.,117.));
    let star=seedAt(cell+43.19);
    let color=mix(RG_ICE,RG_SUN,seedAt(cell));
    let hot=0.41+0.39*cos(star*317.+h.t*1.13)+0.791*s.rhythm2.y;
    if star>0.9947 && p.y>0.037 {
        backdrop+=color*hot;
    }
    return backdrop+RG_PLUM*atmo*plume;
}

struct Ridge {
    u:f32, height:f32, low:f32, fold:f32,
}
fn rgPeak(x:f32,h:Regolith,row:f32)->Ridge {
    let u=x+h.t*(0.013+0.011*row)+h.id*6.9;
    let v=vec2f(u,1.39*row+4.11);
    let low=noise2(v*2.13);
    let fold=noise2(v*8.69);
    let ridge=0.423*low+0.179*fold+0.067*noise2(v*27.11)+0.029*noise2(v*57.19);
    let side=smoothstep(0.231,1.41,abs(x)/min(1.,h.aspect*0.819));
    let foot=0.027+0.217*side;
    let y=RG_SEA+foot+ridge*(0.231+0.817*side)-0.073*row;
    return Ridge(u,y,low,fold);
}

fn rgHills(p:vec2f,h:Regolith,base:vec3f,d:f32)->vec3f {
    var ground=base;
    for(var i=0u;i<3u;i++) {
        let row=f32(i);
        let f=rgPeak(p.x,h,row);
        if p.y<f.height {
            let wind=sign(p.x);
            let cut=f.u*9.73+wind*p.y*4.91;
            let grain=noise2(vec2f(cut*4.91,p.y*23.13));
            let facet=noise2(vec2f(cut,p.y*2.11+row))+0.43*grain+0.053*d;
            let lit=0.611+0.13*f.low+0.057*row;
            var plane=rgSkyInk(2.-row);
            if facet>lit {
                let face=step(lit+0.173,facet);
                plane=rgSkyInk(3.+face-row);
            }
            let snow=p.y+0.011+0.061*f.fold+0.031*d+0.039*grain>f.height;
            if snow && row<1. && facet>0.631 {
                plane=rgSkyInk(6.+step(0.63,f.low));
            }
            ground=plane;
        }
    }
    return ground;
}
// In the exposed mantle, a pitch class lifts one fan of plasma.
// Let the fire keep turning between strikes.
fn rgMantle(p:vec2f,h:Regolith,d:f32,sky:vec3f)->vec3f {
    let a=atan2(p.y,p.x+0.00001);
    let k=12.*fract(a/TAU+h.t*0.031+0.73);
    let i=u32(k)%12u;
    let note=s.notes[i/4u][i%4u];
    let flare=sin(fract(k)*PI);
    let r=length(p);
    let q=turn(p,5.*r-h.t*1.317);
    let storm=weaveCloud(3.91*q+vec2f(0.,h.t*0.13));
    let hot=0.159*storm+0.107*note*flare+0.019*s.rhythm2.x;
    let rad=(0.131+hot)*min(1.,0.79*h.aspect);
    let depth=r-rad;
    let far=pin(depth,0.273);
    let fire=pin(depth,0.091);
    let corona=RG_ORANGE*floor(3.71*fire+d+0.5)*0.53;
    let shaft=(0.61+0.93*note)*pow(max(0.,flare),7.);
    let halo=vec3f(0.437,0.047,0.157)*far*(1.+3.07*shaft);
    if depth>0. {return sky+halo+corona;}
    let skin=0.81*(1.-r)+0.89*storm+d*0.31;
    let white=step(1.27,skin);
    return RG_SUN*(0.691+storm)+white*RG_ICE+RG_ORANGE*0.617;
}


// Rotate into lunar coordinates and relight the baked height field.
// North is at the bottom of the texture and the longitude repeats.
fn rgMoon(p:vec2f,h:Regolith,d:f32,sky:vec3f)->vec3f {
    let q0=(p-h.center)/h.radius;
    let open=rgOpen(h);
    let faultX=rgFissure(q0.y);
    let side=sign(q0.x-faultX);
    let uv=q0-vec2f(side*open,0.);
    let r=length(uv);
    let cut=side*(uv.x-faultX);
    if cut<0. {
        var core=rgMantle(q0,h,d,sky);
        if r<1. && cut>-0.19 {
            let edge=satur(3.71*(1.+cut*5.3))*smoothstep(0.,0.19,open);
            let root=noise2(vec2f(q0.y*43.7,h.id));
            let ledge=floor(3.+3.*root-11.*cut+d);
            let inside=rgSkyInk(ledge);
            core=mix(core,inside,edge);
        }
        return core;
    }
    if r>1. {return sky;}
    let key=satur(0.5+uv.y*0.571);
    let local=sampleDetail(key*127.,0);
    let pan=2.*smoothstep(-0.153,0.153,q0.x)-1.;
    let stereo=1.+0.937*pan*(local.x*2.-1.);
    let sound=satur((sampleHistory(key,0.)+0.61*local.z)*stereo);
    let lag=3.+73.*abs(uv.x);
    let old=detailHistory(key,lag);
    let memory=1.+0.91*pan*(old.x*2.-1.);
    let then=satur(sampleHistory(key,lag)*memory);
    let wide=local.y;
    let spin=h.spin+0.071*then;
    let polar=turn(uv,0.219+0.11*h.phase);
    let q=turn(vec2f(polar.x,sqrt(max(0.,1.-r*r))),spin);
    let map=vec2f(atan2(q.x,q.y+0.00001)/TAU+0.5,asin(polar.y)/PI+0.5);
    let tile=textureSampleLevel(rgRock,tileGrid,map,0.);
    let n=tile.rgb*2.-1.;
    let sun=turn(vec2f(-0.731,0.593),spin+1.61*h.phase-0.891);
    let diffuse=dot(n,vec3f(sun.x,0.337,sun.y));
    let rim=pin(r-1.,0.039);
    let heat=0.211*sound+0.147*then+0.071*wide+0.071*s.stereo.x*uv.x;
    let value=0.29*tile.a+0.701*satur(diffuse)+heat;
    let level=floor(max(0.,8.17*value+0.63*d));
    var stone=rgIce(level);
    let fault=abs(tile.a-0.359);
    let intensity=0.36*sound+0.39*then+0.27*satur(local.z*stereo);
    let glow=smoothstep(fault+0.017,fault+0.161,intensity);
    let anneal=rgSkyInk(floor(3.+6.61*intensity));
    stone=mix(stone,anneal,glow*(0.33+0.67*h.full));
    let split=smoothstep(6.13,8.57,h.t)*(1.-smoothstep(20.91,22.11,h.t));
    let magma=step(cut,0.023+0.029*then+d*0.013)*split;
    stone=mix(stone,RG_SUN+RG_ORANGE,magma);
    return stone+RG_MINT*rim*(0.31+0.53*sound);
}

@fragment fn regolithHorizon(pixel:Pixel)->@location(0) vec4f {
    let h=rgAge();
    let d=rgThreshold(pixel.pos.xy);
    let p=(pixel.uv-0.5)*vec2f(2.*h.aspect,-2.);
    var q=p;
    let lake=RG_SEA-p.y;
    let tide=0.033*s.rhythm.x+0.031*s.spectrum.w;
    let water=noise2(vec2f(p.x*7.+h.t*0.67,p.y*113.7-h.t*1.713));
    if lake>0. {
        let amount=0.041+lake*0.311+tide;
        q.y=RG_SEA+lake*2.73+amount*(water-0.5);
        q.x+=2.*(water-0.5)*amount;
    }
    let sky=rgSky(q,h,d);
    let moon=rgMoon(q,h,d,sky);
    var col=rgHills(q,h,moon,d);
    if lake>0. {
        let surf=step(0.79-0.119*s.rhythm2.y,water);
        let blue=RG_AZURE*surf*0.419;
        let depth=0.517-0.673*lake;
        let gleam=RG_MINT*pin(q.x-h.center.x,0.217)*surf;
        col=col*depth+RG_NIGHT+blue+gleam*(0.217+tide);
    }
    return vec4f(col,1.);
}

// Keep a strike anchored to its attack, even when later hits move
// the event into a different slot. Each register gets its own height.
struct LunarStrike {
    source:vec2f, age:f32, strength:f32, lane:f32,
}
fn rgOrigin(h:Regolith,j:u32)->LunarStrike {
    let lane=j/4u;
    let event=j%4u;
    let age=s.marks[lane*2u][event];
    let strength=s.marks[lane*2u+1u][event];
    let side=s.side[lane][event];
    let beat=h.t-age;
    let base=beat*3.17+h.id+f32(lane)*2.31;
    let y=-0.479+0.519*f32(lane)+0.117*cos(base*1.39);
    let x=0.57*sin(base)+0.73*side;
    let limit=sqrt(0.83-y*y);
    let plate=sign(x-rgFissure(y));
    let contact=vec2f(clamp(x,-limit,limit)+plate*rgOpen(h),y);
    let power=strength*(1.-smoothstep(0.131,0.81,age));
    return LunarStrike(h.center+h.radius*contact,age,power,f32(lane));
}

struct Moonburst {
    @builtin(position) pos:vec4f,
    @location(0) uv:vec2f,
    @location(1) hit:vec4f,
    @location(2) point:vec2f,
}

fn rgQuad(i:u32)->vec2f {
    return vec2f(f32(i%2u),f32(i/2u))*2.-1.;
}

@vertex fn regolithStrike(@builtin(vertex_index) i:u32,@builtin(instance_index) j:u32)->Moonburst {
    let h=rgAge();
    let sr=rgOrigin(h,j);
    let size=0.57-0.131*sr.lane;
    let energy=sr.strength*(1.-smoothstep(0.091,0.477,sr.age));
    let uv=rgQuad(i);
    let shift=h.radius*size*uv*select(0.,1.,energy>0.001);
    let v=(sr.source+shift)/vec2f(h.aspect,1.);
    return Moonburst(vec4f(v,0.,1.),uv,vec4f(sr.age,energy,sr.lane,0.),sr.source+shift);
}

// Bound the light of overlapping hot fragments in linear space.
fn rgFlame(rgb:vec3f,p:vec2f)->vec4f {
    if p.y<0.419 {
        for(var i=0u;i<3u;i++) {
            if p.y<max(RG_SEA,rgPeak(p.x,rgAge(),f32(i)).height) {
                return vec4f(0.);
            }
        }
    }
    let peak=max(rgb.r,max(rgb.g,rgb.b));
    return vec4f(rgb*11.,peak)/(11.+peak);
}

@fragment fn regolithHalo(p:Moonburst)->@location(0) vec4f {
    let r=length(p.uv);
    let a=p.hit.x;
    let theta=atan2(p.uv.y,p.uv.x+0.00001);
    let mark=cos(31.*theta+sin(theta*9.));
    let size=a*1.43;
    let hot=step(r,0.231-0.533*a);
    let ring=step(abs(r-size),0.059);
    let jets=step(r,0.211+0.239*mark+0.213*cos(17.*theta));
    let flare=hot+0.713*jets+ring*0.67;
    let tint=mix(RG_ORANGE,RG_SUN,p.hit.z*0.5);
    return rgFlame((tint*flare+RG_ICE*hot)*p.hit.y,p.point);
}

@vertex fn regolithEjecta(@builtin(vertex_index) i:u32,@builtin(instance_index) j:u32)->Moonburst {
    let h=rgAge();
    let strike=rgOrigin(h,j/64u);
    let v=j%64u;
    let speed=0.271+1.19*random(v*5u);
    let vector=turn(vec2f(0.,1.),(random(v*5u+1u)-0.5)*PI*1.379);
    let age=strike.age;
    let velocity=vector*speed*age;
    let center=strike.source+velocity-vec2f(0.,1.1*age*age);
    let size=0.0031+0.0097*random(v*5u+2u);
    let fuel=strike.strength*(1.-smoothstep(0.17,0.49+0.31*random(v*5u+3u),age));
    let point=center+rgQuad(i)*size*select(0.,1.,fuel>0.001 && center.y>RG_SEA);
    let clip=point/vec2f(h.aspect,1.);
    return Moonburst(vec4f(clip,0.,1.),rgQuad(i),vec4f(age,fuel,strike.lane,speed),point);
}
@fragment fn regolithSpark(p:Moonburst)->@location(0) vec4f {
    let tone=mix(RG_SUN,RG_MINT,satur(p.hit.x*2.+0.29*p.hit.z));
    return rgFlame(tone*p.hit.y*(0.97+1.21*p.hit.w),p.point);
}
