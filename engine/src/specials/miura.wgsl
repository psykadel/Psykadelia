// MIURA. A solar observatory answers a transmission. Unfold
// four sheets in pairs, then surf the prominences of a nearby star.
const MI_DEEP=vec3f(0.003,0.007,0.031);
const MI_TEAL=vec3f(0.019,0.289,0.397);
const MI_SKY=vec3f(0.119,1.357,1.991);
const MI_ION=vec3f(0.177,0.139,1.537);
const MI_PEARL=vec3f(1.991,1.829,1.543);
const MI_CORAL=vec3f(1.391,0.063,0.027);
const MI_GRAPE=vec3f(0.319,0.047,0.457);
const MI_RED=vec3f(0.441,0.013,0.041);
const MI_HOT=vec3f(1.931,0.771,0.139);
const MI_GOLD=vec3f(1.817,1.103,0.407);
const MI_SCALE=0.151;

fn miRotate(p:vec3f,angle:vec3f)->vec3f {
    let q=turn(p.xz,angle.x);
    let h=turn(vec2f(p.y,q.y),angle.y);
    return vec3f(turn(vec2f(q.x,h.x),angle.z),h.y);
}

fn miBeat(drum:u32,lag:f32)->f32 {
    let age=s.marks[drum];
    let t=(age-lag-0.051)*10.73;
    return dot(s.marks[drum+1u],smoothstep(vec4f(-0.027),vec4f(0.097),age)/(1.+t*t));
}

struct MiView {
    angle:vec3f,
    offset:vec2f,
    lens:vec2f,
    approach:f32,
}

fn miApproach()->f32 {
    return smoothstep(5.831,21.613,s.special.y);
}

fn miView()->MiView {
    let t=s.special.y;
    let rise=miApproach();
    let drift=sin(t*0.437+s.special.z);
    let gaze=smoothstep(0.79,6.7,t);
    let first=smoothstep(0.331,5.031,t);
    let second=smoothstep(8.717,12.471,t);
    let third=smoothstep(17.71,24.91,t);
    let pitch=0.421*cos(t*0.51)+0.069*s.stereo.y-0.113*(1.-gaze);
    let yaw=0.911*(1.-gaze)+0.477*sin(t*0.41)+s.stereo.x*0.069;
    let roll=0.213*sin(t*0.631)+0.393*(1.-first)-0.421*rise;
    let a=s.view.x/s.view.y;
    let aspect=mix(min(1.,a/1.507),min(1.,a/1.121),second);
    let fit=mix(min(1.,a),aspect,first);
    let zoom=(2.853-1.763*first-0.359*second-0.107*third)*fit;
    let offset=mix(vec2f(0.),vec2f(-0.14+0.083*drift,0.079*sin(0.487*t)),rise);
    return MiView(vec3f(yaw,pitch,roll),offset,zoom*vec2f(1./a,1.),rise);
}

fn miClip(p:vec3f,c:MiView)->vec4f {
    let w=1.-0.357*p.z;
    return vec4f((p.xy+c.offset)*c.lens,w-0.311,w);
}

struct MiBus {
    @builtin(position) clip:vec4f,
    @location(0) @interpolate(perspective,centroid) normal:vec3f,
    @location(1) eye:vec3f,
    @location(2) @interpolate(flat) finish:u32,
    @location(3) local:vec3f,
    @location(4) music:vec4f,
}

@vertex fn miCraft(@location(0) raw:vec4i,@location(1) normal:vec4f,@location(2) code:vec4u)->MiBus {
    let c=miView();
    let t=s.special.y;
    let local=vec3f(raw.xyz)*(2./32767.);
    let k=satur(0.5+0.311*local.x+0.117*local.y);
    let tone=sampleHistory(k,0.);
    let history=sampleHistory(k,23.);
    let edge=sampleDetail(k*127.,0);
    let spark=miBeat(4u,0.);
    var p=local;
    var n=normal.xyz;
    if code.y==2u {
        let head=vec3f(0.,0.,0.84);
        let scan=vec3f(0.217*sin(t*1.413)+0.237*s.stereo.x,
                       0.137*cos(t*0.937)+0.131*miBeat(2u,0.),0.219*t);
        p=head+miRotate(p-head,scan);
        n=miRotate(n,scan);
    }
    let pos=miRotate(MI_SCALE*p,c.angle);
    let music=vec4f(tone,history,edge.z+spark,edge.y*tone);
    return MiBus(miClip(pos,c),miRotate(n,c.angle),vec3f(0.,0.,2.801)-pos,code.x,local,music);
}

@fragment fn miCoating(p:MiBus)->@location(0) vec4f {
    let n=normalize(p.normal);
    let v=normalize(p.eye);
    let ray=reflect(-v,n);
    let a=satur(dot(n,vec3f(-0.51,0.713,0.467)));
    let b=satur(dot(n,vec3f(0.731,-0.649,0.117)));
    let edge=1.-satur(dot(n,v));
    let sound=dot(p.music.xyz,vec3f(0.771,0.317,0.611));
    let gold=pin(ray.y+0.63,0.119)+0.417*pin(ray.z+0.39,0.117);
    let blue=pin(ray.x+0.317,0.173);
    var foil=MI_DEEP;
    var spec=0.137;
    switch p.finish {
        case 1u: {
            let crinkle=noise2((p.local.xy+p.local.zz*0.69)*37.);
            foil=MI_GOLD*(0.413+0.773*crinkle);
            spec=0.593;
        }
        case 2u: {foil=MI_ION*0.297;spec=0.319;}
        case 3u: {return vec4f(MI_SKY*(0.73+sound),1.);}
        case 4u: {return vec4f(MI_HOT*(0.71+sound),1.);}
        case 6u: {foil=MI_PEARL*0.519;spec=0.593;}
        case 7u: {foil=MI_GRAPE*0.697;spec=0.431;}
        default: {}
    }
    let ambient=MI_SKY*0.119+MI_HOT*b*(0.319+0.713*miApproach());
    let body=foil*(0.163+0.851*a+ambient+sound*0.217);
    let light=spec*(MI_HOT*gold+MI_SKY*blue);
    return vec4f(body+light+MI_PEARL*sq(edge)*(0.219+sound*0.297),1.);
}

// The two edges of every facet have fixed lengths a and b.
// VL = ab cos(gamma) fixes the angle between them. The signs
// of V and H alternate so all four corners meet the next sheet.
struct MiTile {
    @builtin(position) clip:vec4f,
    @location(0) local:vec2f,
    @location(1) fields:vec4f,
    @location(2) normal:vec3f,
    @location(3) eye:vec3f,
    @location(4) key:vec3f,
}

@vertex fn miFold(@builtin(vertex_index) i:u32,@builtin(instance_index) index:u32)->MiTile {
    let c=miView();
    let wing=index/128u;
    let row=(index/16u)%8u;
    let col=index%16u;
    let q=vec2f(f32(i%2u),f32(i/2u));
    let x=col+i%2u;
    let y=row+i/2u;
    let t=s.special.y;
    let crosswise=wing%2u==1u;
    let hand=select(1.,-1.,wing>1u);
    let span=(f32(col)+0.5)/16.;
    let lane=(f32(row)+0.5)/8.;
    let pitch=select(0.5+0.5*hand*span,0.5-0.5*hand*(2.*lane-1.),crosswise);
    let note=sampleHistory(pitch,0.);
    let edge=sampleDetail(pitch*127.,0);
    let delay=select(lane,span,crosswise);
    let echo=sampleHistory(pitch,3.+delay*79.);
    let beat=select(4u,0u,wing==2u);
    let drum=select(beat,2u,crosswise);
    let impulse=miBeat(drum,0.);
    let wave=miBeat(drum,0.477*span);
    let open=select(smoothstep(1.19,7.151,t),smoothstep(8.771,14.917,t),crosswise);
    let tremolo=sin(1.713*t+f32(wing)*1.571);
    let tilt=0.429+0.173*tremolo+0.37*impulse;
    let theta=mix(1.551-0.013*impulse,tilt,open);
    let h=sqrt(1.-sq(0.391))*sin(theta);
    let l=sqrt(1.-h*h);
    let v=0.391/l;
    let width=sqrt(1.-v*v);
    let a=0.046;
    let b=0.064;
    let u=1.47*MI_SCALE+b*f32(x)*width;
    let w=(f32(y)-4.)*a*l+f32(x%2u)*v*b;
    let z=-0.151*MI_SCALE+(f32(y%2u)-0.5)*a*h;
    let dx=vec3f(width,select(v,-v,col%2u==1u),0.);
    let dy=vec3f(0.,l,select(h,-h,row%2u==1u));
    let swivel=0.127*sin(t*1.431+f32(wing))+0.071*impulse*hand;
    let ring=vec3f(0.,swivel,TAU*f32(wing)/4.);
    let pivot=vec3f(0.,0.,-0.151*MI_SCALE);
    let local=pivot+miRotate(vec3f(u,w,z)-pivot,ring);
    let p=miRotate(local,c.angle);
    let n=miRotate(miRotate(normalize(cross(dx,dy)),ring),c.angle);
    let fields=vec4f(note+0.511*edge.z,echo,wave,note*edge.y);
    return MiTile(miClip(p,c),q,fields,n,vec3f(0.,0.,2.801)-p,vec3f(pitch,span,open));
}

@fragment fn miCell(p:MiTile)->@location(0) vec4f {
    let v=normalize(p.eye);
    let n=normalize(p.normal);
    let r=reflect(-v,n);
    let edge=1.-abs(dot(n,v));
    let q=2.*p.local-1.;
    let frame=max(abs(q.x),abs(q.y));
    let hair=1.-smoothstep(0.061,0.117,abs(fract(q.y*2.61)-0.5));
    let cut=smoothstep(0.853,0.969,frame);
    let grid=smoothstep(0.739,0.877,frame)-cut;
    let glaze=pin(r.y-0.137,0.131)+pin(r.x+0.371,0.163);
    let sound=dot(p.fields.xyz,vec3f(0.917,0.571,0.357));
    let gold=pin(r.y+0.693,0.197)*(0.143+0.719*miApproach());
    let cell=mix(MI_ION,MI_TEAL,satur(0.91*p.key.x+0.313*r.y));
    let metal=mix(MI_GOLD,MI_PEARL,glaze*0.419);
    let field=mix(mix(MI_ION,MI_SKY,p.key.x),MI_HOT,satur(p.fields.w*1.639));
    let bright=MI_DEEP+cell*(0.137+0.241*glaze+0.177*edge)+MI_HOT*gold*0.337;
    let trace=pin(abs(q.y)-0.137,0.097);
    let phase=0.417*(0.5+0.5*cos(p.key.y*17.31-TAU*fract(s.wheel.y/2.)));
    let current=MI_GOLD*trace*sq(satur(1.119*p.fields.z+0.817*p.fields.y));
    let charge=field*(0.49*sound+0.077*hair+0.27*sq(edge)+phase*p.fields.z)*mix(0.51,1.,p.key.z);
    let border=metal*(0.071+0.217*glaze+0.379*sound);
    return vec4f(mix(bright+charge+current,border,cut)*(1.-0.719*grid),1.);
}

fn miStar()->vec3f {
    let approach=miApproach();
    let dive=smoothstep(17.951,25.73,s.special.y);
    let size=0.119+0.787*approach+0.941*dive;
    let center=vec2f(0.791-0.51*approach,-0.437-0.517*approach-0.367*dive);
    return vec3f(center,size);
}

struct MiRain {
    @builtin(position) clip:vec4f,
    @location(0) @interpolate(perspective,centroid) radiance:vec3f,
    @location(1) @interpolate(perspective,centroid) transverse:f32,
}

// Streams of cooling plasma return to pairs of footpoints.
// Several filaments share the magnetic field in each arcade.
fn miArc(u:f32,bearing:f32,height:f32,span:f32,twist:f32)->vec2f {
    let t=(u-0.5)*0.5*TAU;
    let radial=cos(t);
    let theta=bearing+span*sin(t)+0.037*radial*twist;
    let r=0.987+height*radial*(1.+0.039*twist);
    return r*vec2f(sin(theta),cos(theta));
}

@vertex fn miLoop(@builtin(vertex_index) i:u32,@builtin(instance_index) index:u32)->MiRain {
    let star=miStar();
    let t=s.special.y;
    let u=f32(i/2u)/48.;
    let side=f32(i%2u)*2.-1.;
    let group=f32(index/8u);
    let offset=f32(index%8u)/7.-0.5;
    let angle=TAU*(group+0.239)/12.+0.133*sin(group*7.13+t*0.477);
    let k=satur(0.497+0.379*sin(angle)+offset*0.113);
    let note=sampleHistory(k,0.);
    let rain=sampleHistory(k,0.57+98.*abs(u-0.5));
    let strike=sampleDetail(k*127.,0);
    let phase=t*2.117+17.39*group+3.11*offset;
    let amp=0.87+0.49*sin(phase*0.29)+0.391*offset;
    let height=0.119+amp*(0.157+0.179*note+0.167*miBeat(2u,0.117*group/12.));
    let span=0.137+0.121*offset;
    let twist=sin(phase+u*9.31);
    let p=miArc(u,angle,height,span,twist);
    let delta=miArc(u+0.003,angle,height,span,twist)-p;
    let normal=normalize(vec2f(-delta.y,delta.x));
    let gain=note+0.773*rain+strike.z*0.473;
    let weight=(0.419+gain*0.39)*(0.773+0.51*star.z);
    let fit=min(s.view.x,s.view.y)/s.view.xy;
    let xy=fit*(star.xy+star.z*p)+side*weight*normal*2./s.view.xy;
    let pulse=pin(fract(abs(u-0.5)*2.-phase/TAU)-0.5,0.107);
    let colour=mix(MI_CORAL,MI_GOLD,satur(0.371+0.317*offset+0.317*rain));
    let glow=colour*(0.319+gain*0.419+0.257*pulse)+MI_PEARL*pulse*(0.319+0.47*note);
    return MiRain(vec4f(xy,0.931+0.029*offset,1.),glow,side);
}

@fragment fn miHydrogen(p:MiRain)->@location(0) vec4f {
    // The projected strands nearly close up around the distant
    // star. Keep interpolation within the illuminated line.
    return vec4f(p.radiance*(1.-0.71*satur(sq(p.transverse))),1.);
}

fn miFlare(q:vec2f,t:f32,sound:f32)->vec3f {
    let r=length(q);
    let d=r-1.;
    let angle=q/max(0.117,r);
    let arc=noise2(13.*angle+vec2f(0.331*t-0.3*d,0.71*d));
    let fire=noise2(33.*angle+vec2f(t*0.479-0.781*d,0.));
    let heat=0.173+0.531*sq(arc)+0.617*sq(fire);
    let width=0.081+0.119*heat+0.113*sound;
    let veil=MI_CORAL*pin(d,width)*(0.291+0.311*heat);
    let glow=MI_HOT*(0.417+sound*0.319)*pin(d,width*0.197);
    let wind=MI_RED*heat*pin(d-0.31,0.417);
    let solar=glow+veil+wind;
    if r>1.003 {return solar;}
    let a=vec3f(q,sqrt(satur(1.-r*r)));
    let meridian=turn(a.xz,0.057*t);
    let p=vec3f(meridian,a.y);
    let cloud=noise3(4.131*p+0.17*t);
    let shear=noise3(23.719*p+vec3f(cloud*5.19,t*0.317,0.));
    let cell=noise3(p*93.37+shear*7.93);
    let filament=pin(shear-0.471,0.091);
    let grain=0.31+0.39*cell+0.17*shear+0.13*filament;
    let flux=satur(0.471*cloud+grain*grain+sound*0.139);
    let umbra=smoothstep(0.071,0.259,cloud+0.137*shear);
    let disk=mix(MI_RED,MI_HOT,sq(flux))*(0.117+0.793*umbra);
    let edge=MI_GOLD*pin(d,0.031)*(0.43+0.397*arc);
    return mix(disk+edge+wind,solar,smoothstep(-0.009,0.003,d));
}

@fragment fn miSun(p:Pixel)->@location(0) vec4f {
    let size=min(s.view.x,s.view.y);
    let q=(p.uv-0.5)*vec2f(2.,-2.)*s.view.xy/size;
    let star=miStar();
    let t=s.special.y;
    let pitch=p.uv.x;
    let note=sampleHistory(pitch,0.);
    let echo=sampleHistory(pitch,3.+p.uv.y*91.);
    let stereo=sampleDetail(pitch*127.,0).y;
    let sound=note*(0.731+0.413*stereo)+0.373*echo;
    let path=turn(q,0.117*t);
    let points=path*17.173+vec2f(t*0.119,0.);
    let seed=seedAt(floor(points)+s.special.z);
    let radius=length(fract(points)-0.5);
    let flare=pow(seed,13.)*pin(radius,0.027+0.029*seed);
    let nebula=noise2(path*1.31+vec2f(0.07*t,0.));
    let stars=mix(MI_SKY,MI_PEARL,seed)*flare*(0.771+1.13*sound);
    let dark=MI_DEEP+MI_GRAPE*(0.313+0.113*sound)*sq(nebula);
    let local=(q-star.xy)/star.z;
    let field=miFlare(local,t,sound);
    let sky=(dark+stars)*smoothstep(0.983,1.017,length(local));
    return vec4f(sky+field,1.);
}
