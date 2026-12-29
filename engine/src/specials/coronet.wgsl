// Coronet. One impact, played in extreme slow motion. The frequency
// axis folds round both faces of the rim so a voice starts on the same
// side of the pool as its reflection, even from overhead.
const CN_INK=vec3f(0.0027,0.0041,0.0231);
const CN_PETROL=vec3f(0.007,0.243,0.339);
const CN_MINT=vec3f(0.073,1.437,1.041);
const CN_BRASS=vec3f(1.573,0.641,0.089);
const CN_GARNET=vec3f(1.067,0.033,0.229);
const CN_VIOLET=vec3f(0.399,0.057,0.951);
const CN_ICE=vec3f(0.811,1.363,1.571);

struct CnLens {
    t:f32, roll:f32, aspect:f32, scale:f32, height:f32,
    view:vec3f, up:vec3f, splash:f32, jet:f32, top:f32,
}

fn cnLook()->CnLens {
    let t=s.special.y;
    let aspect=s.view.x/s.view.y;
    let spread=smoothstep(3.071,9.51,t);
    let splash=smoothstep(3.09,6.93,t)*(1.-smoothstep(12.731,18.71,t));
    let jet=smoothstep(14.913,18.961,t)*(1.-smoothstep(19.47,23.63,t));
    let top=smoothstep(7.31,12.49,t)*(1.-smoothstep(12.49,17.93,t));
    let dawn=1.-smoothstep(0.,4.93,t);
    let rise=smoothstep(16.,24.,t);
    let height=0.311+0.669*dawn+0.171*splash+0.157*jet+0.971*rise-0.209*top;
    let angle=0.184+1.07*top+0.119*sin(t*0.429)+0.107*dawn;
    let view=vec3f(0.,sin(angle),cos(angle));
    let span=mix(1.297,0.897,spread)+0.429*dawn+0.619*rise-0.267*top-0.093*splash;
    // The radius continues growing as the height recedes. Track the
    // radius, not the height, when the short side is horizontal.
    let fill=smoothstep(3.37,7.39,t)*(1.-smoothstep(15.31,19.73,t));
    let fit=mix(1.749,0.791-0.263*smoothstep(6.71,12.19,t),fill);
    let scale=min(span,aspect*fit+0.277*rise);
    let roll=0.039*t+0.61*s.special.z+0.013*s.stereo.x;
    return CnLens(t,roll,aspect,scale,height,view,vec3f(0.,view.z,-view.y),splash,jet,top);
}

fn cnFocus(p:vec3f,c:CnLens)->vec4f {
    let r=p-vec3f(0.,c.height,0.);
    let d=1.-dot(r,c.view)*0.193;
    return vec4f(c.scale*vec2f(p.x/c.aspect,dot(r,c.up)),0.871*d-0.429,d);
}

fn cnEye(c:CnLens)->vec3f {
    return vec3f(0.,c.height,0.)+c.view/0.193;
}

// A studio of long curved lights, shared by the cast shadow, the upper
// and lower faces of the crown, the mother drop and the flying beads.
fn cnRooms(r:vec3f,c:CnLens)->vec3f {
    let a=turn(r.xz,0.11*sin(1.9*c.roll)+0.173*s.stereo.x);
    let wall=r.y+0.217*a.x+0.127*(2.*a.x*a.x-1.);
    let sail=pin(dot(r,normalize(vec3f(-0.61,0.71,0.371)))-1.,0.037);
    let key=pin(a.x-0.593+0.19*r.y,0.039)*smoothstep(-0.41,0.71,a.y);
    let rim=pin(wall+0.217,0.041);
    let edge=pin(wall-0.481,0.053);
    let floor=pin(wall+0.69,0.213);
    let sweep=0.53+0.47*sin(2.73*a.x+1.261*c.roll+2.11*r.y);
    let dye=mix(CN_GARNET,CN_MINT,0.13+0.8*sweep);
    let shell=CN_PETROL*(0.071+0.211*satur(a.y))+CN_VIOLET*0.161*floor;
    return CN_INK+shell+dye*rim*(0.261+0.597*sweep)+CN_BRASS*edge*(0.531+0.911*a.x*a.x)
        +CN_ICE*sail*2.61+CN_MINT*0.273*pin(a.x+0.137,0.061)*satur(-r.y)
        +vec3f(2.3,1.56,0.81)*(key+0.217*pin(wall-0.583,0.019));
}

// Unpolarized reflectance of an air/liquid interface. At grazing angles
// even the darkest side of the film turns into a silver mirror.
fn cnFresnel(x:f32)->f32 {
    let h=sqrt(1.33*1.33-1.+x*x);
    let rs=(x-h)/(x+h);
    let p=(1.33*1.33*x-h)/(1.33*1.33*x+h);
    return 0.5*(rs*rs+p*p);
}

fn cnMetal(n:vec3f,eye:vec3f,p:vec3f,m:vec4f,c:CnLens)->vec3f {
    let d=satur(abs(dot(n,eye)));
    let f=cnFresnel(d);
    let ray=reflect(-eye,n);
    let room=cnRooms(ray,c);
    let seam=0.5+0.5*sin(11.31*p.y-6.19*n.y+0.819*c.t+4.7*m.w);
    let stripe=0.5+0.5*cos(17.1*d-5.31*p.y+3.41*m.w+2.19*m.y+c.roll);
    let base=mix(CN_GARNET,CN_MINT,smoothstep(0.117,0.79,m.w+0.17*(seam-0.5)));
    let alloy=mix(base*0.61+CN_VIOLET*0.19,CN_BRASS,stripe*seam);
    let milk=mix(alloy,vec3f(1.291),0.157+0.743*f);
    let glow=0.031+0.41*m.y+0.31*m.x+0.197*seam*m.z;
    let fire=pin(ray.y-0.13+0.19*ray.x,0.023);
    let hot=alloy*glow*(0.273+0.61*stripe+0.573*f)+CN_ICE*f*0.251;
    return CN_INK+hot+room*milk*(1.281+0.419*m.x)
        +(CN_BRASS+0.573*base)*fire*(0.237+0.417*m.y+0.873*m.z);
}

fn cnNote(key:f32,delay:f32)->vec4f {
    let d=sampleDetail(key*127.,0);
    let live=sampleHistory(key,0.);
    let old=0.63*sampleHistory(key,delay)+0.37*sampleHistory(key,min(238.,delay+3.));
    return vec4f(live,old,d.z+0.511*d.y,key);
}

fn cnPool(t:f32)->f32 {
    return 0.217+0.491*smoothstep(3.29,9.871,t)+0.309*smoothstep(10.77,15.19,t);
}

fn cnSpout(c:CnLens)->f32 {
    return c.jet*(0.819+0.131*s.rhythm.x+0.061*s.lead.z);
}

struct CnCast {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) point:vec3f,
    @location(1) @interpolate(perspective,centroid) normal:vec3f,
    @location(2) @interpolate(perspective,centroid) music:vec4f,
}

fn cnDrop(c:CnLens)->vec4f {
    let fly=smoothstep(18.719,26.571,c.t);
    let fall=1.021-0.067*c.t*c.t;
    let rise=0.159+0.789*smoothstep(15.11,19.,c.t)+0.389*fly;
    let bead=0.307*(1.-smoothstep(3.23,4.37,c.t))+smoothstep(15.4,19.07,c.t)*(0.161+0.211*fly);
    let y=select(fall,rise,c.t>12.);
    let x=bead*(0.237*s.stereo.x+0.13*sin(1.19*c.t+c.roll));
    return vec4f(x,y,0.,bead);
}

@vertex fn cnPear(@location(0) point:vec4i,@location(1) normal:vec4f,
        @location(2) codes:vec4u)->CnCast {
    let c=cnLook();
    let origin=cnDrop(c);
    if origin.w<=0. {
        return CnCast(vec4f(2.,2.,0.,1.),vec3f(0.),vec3f(0.),vec4f(0.));
    }
    let p=vec3f(point.xyz)*(2./32767.);
    let key=satur(0.44+0.448*p.y);
    let m=cnNote(key,1.+113.*key);
    let wobble=sin(2.741*c.t+c.roll)*0.041+0.037*s.rhythm.y;
    let taper=1.+0.031*m.x+0.049*m.y+wobble;
    let squash=0.293*smoothstep(2.731,3.71,c.t)*(1.-smoothstep(3.93,4.77,c.t));
    let scale=vec3f(taper+squash,1.-wobble-0.71*squash,taper+squash);
    let dimple=smoothstep(0.417,1.317,p.y)
        *(0.093*sin(2.51*c.t)+0.229*smoothstep(19.,23.19,c.t));
    let pos=origin.xyz+origin.w*(p*scale-vec3f(0.,dimple,0.));
    let n=normal.xyz/scale+vec3f(0.,0.193*m.y-0.129*m.x,0.);
    return CnCast(cnFocus(pos,c),pos,n,m);
}

@fragment fn cnGlass(p:CnCast)->@location(0) vec4f {
    if p.point.y<0. {discard;}
    let c=cnLook();
    let n=normalize(p.normal);
    let eye=normalize(cnEye(c)-p.point);
    let color=cnMetal(n,eye,p.point,p.music,c);
    let line=pin(0.371*n.y+n.x+0.427,0.023);
    return vec4f(color+CN_ICE*line*(0.31+0.417*p.music.x)*satur(n.y+0.31),1.);
}

// The radial profile climbs the inside of the curtain, rounds over the
// edge and doubles back to the water. A thinner second peak closes the
// hole in the pool as the lip falls, lifting the next drop into the air.
fn cnProfile(c:CnLens,u:f32,a:f32,m:vec4f)->vec2f {
    let r=cnPool(c.t)+c.splash*(0.031*sin(7.*a+0.619*c.t)+0.037*m.y);
    let h=clamp(u,-1.,1.);
    let ridge=1.-smoothstep(0.,1.,abs(h));
    let swirl=a-c.roll-0.241*c.top;
    let grain=0.5+0.5*cos(20.*swirl);
    let tooth=sq(sq(grain));
    let wave=sin(5.*swirl+1.3*c.t);
    let crest=0.053*wave+0.129*m.x+0.139*m.y;
    let flare=0.191*tooth+0.061*wave+0.093*m.y;
    let wall=0.463+crest+tooth*(0.293+0.147*m.x+0.161*m.y);
    let rim=c.splash*ridge;
    var radius=r+0.177*h+rim*(0.263+flare*ridge-0.049*sin(PI*h));
    var level=rim*wall;
    if u < -1. {
        let x=max(0.,u+2.);
        radius=(r-0.177)*x*x;
        let arc=1.-smoothstep(0.,0.73,x);
        let neck=pin(radius,0.11+0.017*sin(c.t*1.41));
        level=arc*neck*cnSpout(c)*(1.+x*(0.093*m.y+0.17*m.x));
        let wake=(c.t-3.18)*0.193;
        level+=0.239*arc*pin(radius-wake,0.167)*c.splash*(1.-smoothstep(0.71,1.17,wake));
    }
    return vec2f(radius,level);
}

fn cnPoint(c:CnLens,u:f32,a:f32,m:vec4f)->vec3f {
    let q=cnProfile(c,u,a,m);
    return vec3f(q.x*sin(a),q.y,q.x*cos(a));
}

fn cnBand(a:f32)->f32 {
    return 1.-abs(2.*fract(0.25+a/TAU)-1.);
}

struct CnFoil {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) point:vec3f,
    @location(1) @interpolate(perspective,centroid) light:vec3f,
    @location(2) @interpolate(perspective,centroid) normal:vec3f,
    @location(3) @interpolate(perspective,centroid) music:vec2f,
}

@vertex fn cnSheet(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->CnFoil {
    let c=cnLook();
    let flat=c.jet<=0. && c.t>9.25;
    if c.splash+c.jet<=0. || (i%36u<12u && flat) {
        return CnFoil(vec4f(2.,2.,0.,1.),vec3f(0.),vec3f(0.),vec3f(0.),vec2f(0.));
    }
    let u=f32(i%36u+v%2u)/12.-2.;
    // Turn the tessellation with the points. A fixed lattice would
    // alternately catch and miss a highlight as a point passed a vertex.
    let basis=TAU*f32((v/2u)%240u)/240.+0.61*s.special.z;
    let a=basis+(c.roll-0.61*s.special.z)+0.241*c.top;
    let key=cnBand(basis+0.369);
    let m=cnNote(key,5.+119.*abs(u));
    let pos=cnPoint(c,u,a,m);
    let du=cnPoint(c,u+0.013,a,m)-cnPoint(c,u-0.013,a,m);
    let across=cnPoint(c,u,a+0.007,m)-cnPoint(c,u,a-0.007,m);
    let raw=cross(du,across);
    let n=normalize(raw+vec3f(0.,0.000000007,0.));
    var q=pos;
    if i>=36u {
        // Trace the image underneath the water to its point of reflection.
        // Distort it there so the mirrored rim shares the travelling swell.
        q.y=-q.y;
        let eye=cnEye(c);
        let hit=mix(q.xz,eye.xz,-q.y/(eye.y-q.y));
        let r=length(hit);
        let dr=vec4f(r)-s.marks[0]*1.611;
        let k=dot(s.marks[1]/(1.+dr*dr*31.),sin(17.61*dr));
        let ripple=sin(21.7*r-7.13*c.t)+0.57*sin(13.73*r-2.7*c.t);
        q.y*=1.+0.061*ripple+0.093*k;
        q.x-=q.y*(0.037*ripple-0.031*k);
    }
    let clip=cnFocus(q,c);
    let eye=normalize(cnEye(c)-q);
    let film=cnMetal(n,eye,pos,m,c);
    var color=film;
    if q.y<0.071 {
        let lake=cnWater(clip.xy*vec2f(0.5,-0.5)/clip.w+0.5,c).rgb;
        let alt=abs(q.y);
        var blend=smoothstep(0.,0.071,alt);
        if i>=36u {
            blend=(1.-c.top*0.581)*smoothstep(0.,0.139,alt)*pin(alt,0.369)*0.573*(1.-smoothstep(0.671,1.317,alt));
        }
        color=mix(lake,film,blend);
    }
    return CnFoil(clip,q,color,n,m.yw);
}

@fragment fn cnFluid(p:CnFoil)->@location(0) vec4f {
    let h=p.point.y;
    let seed=sin(73.*h-9.31*p.music.y+0.717*s.special.y);
    let vein=pin(seed,0.133);
    let neck=CN_MINT*(1.-smoothstep(0.,0.47,length(p.point.xz)));
    // Keep the broad soft reflections on the vertices. Trace the thin
    // highlights through the interpolated normal so they curve around a tooth.
    let n=normalize(p.normal+vec3f(0.,0.000013,0.));
    let bright=pin(n.z+0.57*n.x-0.713,0.041);
    let dusk=pin(dot(n,vec3f(0.71,0.23,-0.67))-0.13,0.073);
    let gold=mix(CN_BRASS,CN_ICE,p.music.y);
    let streak=gold*((0.051+0.059*p.music.x)*vein+0.317*bright)
        +neck*(0.117+0.19*p.music.x)+CN_ICE*0.041*bright;
    let k=smoothstep(0.,0.139,h);
    return vec4f(p.light*(1.-0.319*k*dusk)+streak*k,1.);
}

struct CnBead {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) xy:vec2f,
    @location(1) @interpolate(flat) center:vec4f,
    @location(2) @interpolate(flat) music:vec4f,
}

// Twenty main fingers and their smaller droplets. Once flung clear of
// the rim, each carries the note it left with along a parabolic path.
@vertex fn cnJet(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->CnBead {
    let c=cnLook();
    let ray=f32(i%20u);
    let rank=f32(i/20u);
    let rnd=seedAt(vec2f(0.49+ray,0.171+rank));
    let f=fract(0.413*c.t+rnd);
    let phase=select(f,0.,rank==0.);
    let dt=phase/0.413;
    let a=TAU*ray/20.+c.roll+0.241*c.top-0.039*dt;
    let key=cnBand(TAU*ray/20.+0.61*s.special.z+0.369);
    var m=cnNote(key,5.+60.*dt);
    if rank>0. {
        m.x=sampleHistory(key,60.*dt);
        m.z=detailHistory(key,60.*dt).z;
    }
    var old=c;
    old.t-=dt;
    old.splash=smoothstep(3.09,6.93,old.t)*(1.-smoothstep(12.731,18.71,old.t));
    old.roll-=0.039*dt;
    let base=cnProfile(old,0.,a,m);
    let r=base.x+phase*(0.37+0.61*rnd);
    let h=base.y+phase*(1.37+0.673*rnd+0.437*m.y-3.71*phase);
    let size=mix(0.011,0.031,rnd)*(0.813+0.361*m.y)*smoothstep(0.,0.071,h);
    let born=select(smoothstep(0.,0.11,phase),1.971,rank==0.);
    let radius=size*born*old.splash;
    let center=vec3f(r*sin(a),h,r*cos(a));
    let uv=vec2f(f32(v/2u),f32(v%2u))*2.-1.;
    let p=center+radius*(vec3f(uv.x,0.,0.)+c.up*uv.y);
    return CnBead(cnFocus(p,c),uv,vec4f(center,radius),m);
}

@fragment fn cnSpray(p:CnBead)->@location(0) vec4f {
    let r=dot(p.xy,p.xy);
    if r>1. {discard;}
    let c=cnLook();
    let n=vec3f(p.xy.x,0.,0.)+c.up*p.xy.y+c.view*sqrt(max(0.,1.-r));
    let eye=normalize(cnEye(c)-p.center.xyz);
    let gloss=cnMetal(n,eye,p.center.xyz,p.music,c);
    return vec4f(gloss+CN_BRASS*(0.17+0.217*p.music.x)*r,1.);
}

fn cnWater(screen:vec2f,c:CnLens)->vec4f {
    let uv=vec2f((2.*screen.x-1.)*c.aspect,1.-2.*screen.y);
    let d=normalize((vec3f(uv.x,0.,0.)+uv.y*c.up)/c.scale-c.view/0.193);
    let o=cnEye(c);
    let arc=pin(d.y-0.029,0.049);
    let dusk=0.5+0.5*sin(9.63*d.x+0.679*c.t+0.81*c.roll);
    let fire=mix(CN_MINT,CN_BRASS,dusk);
    let glass=pin(d.x+0.097,0.091);
    let sky=CN_INK+CN_VIOLET*0.071+fire*(0.037+0.191*glass)*arc+CN_PETROL*dusk*0.17;
    if d.y>=0. {return vec4f(sky,1.);}
    let point=o-o.y/d.y*d;
    let r=length(point.xz)+0.00001;
    let axis=point.xz/r;
    let key=0.5+0.5*axis.x;
    let live=height(127.*key,0);
    let t=c.t;
    let impact=0.81*max(0.,t-3.051);
    let wave=r-impact;
    let ripple=pin(wave,0.31)*smoothstep(3.051,3.619,t);
    let rings=vec4f(r)-s.marks[0]*1.611;
    let hits=s.marks[1]/(1.+rings*rings*61.);
    let beat=dot(hits,sin(rings*21.73));
    let kick=dot(hits,vec4f(1.));
    let current=0.11*beat+0.027*live+0.073*ripple*sin(27.*wave)
        +0.017*sin(17.71*r-3.61*t)+0.029*sin(8.41*r-1.71*t)*c.splash;
    let wiggle=0.013*sin(9.19*point.x+0.93*t)*cos(5.71*point.z+0.731*t);
    let waves=current*axis+vec2f(wiggle,0.011*sin(3.73*point.z-1.37*t));
    let slope=waves*pin(r,2.73)*(1.-smoothstep(3.1,6.21,r));
    let n=normalize(vec3f(slope.x,1.,slope.y));
    let ray=reflect(d,n);
    let room=cnRooms(ray,c);
    let light=pin(ray.y-0.179-0.21*ray.x,0.021);
    let moon=mix(CN_GARNET,CN_MINT,key);
    let scatter=(0.127*ripple+0.061*light+0.097*kick)*(1.+1.71*live);
    var liquid=CN_INK+0.17*CN_PETROL*pin(r,1.47)+moon*scatter;
    liquid+=room*(0.061+0.197*cnFresnel(satur(-dot(d,n))))+fire*light*0.117;
    let bead=cnDrop(c);
    let b=bead.xyz-point;
    let along=dot(b,ray);
    let delta=b-along*ray;
    let hit=length(delta);
    if hit<bead.w && along>0. {
        let norm=normalize(ray*sqrt(max(0.,bead.w*bead.w-hit*hit))+delta);
        let shine=cnRooms(reflect(ray,norm),c);
        liquid=mix(liquid,0.591*shine+CN_BRASS*0.047,0.719);
    }
    let ring=pin(r-cnPool(t)-0.091,0.271);
    let pupil=pin(r-0.129-0.059*s.rhythm.x,0.061);
    liquid+=moon*ring*c.splash*(0.11+0.273*live)
        +c.top*(CN_ICE*pupil*(0.139+0.213*kick)+moon*pin(r,0.471)*(0.117+live));
    return vec4f(mix(liquid,sky,smoothstep(3.3,18.1,r)),1.);
}

@fragment fn cnLake(p:Pixel)->@location(0) vec4f {
    return cnWater(p.uv,cnLook());
}
