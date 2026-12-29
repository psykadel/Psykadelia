// Lupine. A single constellation seen from two directions. Each stone
// casts one small part of the singer's shadow and one of the wolf's.
// Their order along the line of sight is unrelated in the two portraits.
const LY_NIGHT=vec3f(0.0023,0.0039,0.0191);
const LY_BLUE=vec3f(0.057,0.161,0.731);
const LY_PEARL=vec3f(0.671,1.219,1.413);
const LY_EMBER=vec3f(1.311,0.049,0.107);
const LY_BRONZE=vec3f(1.31,0.429,0.087);
const LY_HALO=vec3f(1.461,1.147,0.629);

struct LyMoon {
    t:f32, phase:f32, aspect:f32, scale:f32,
    turn:f32, drift:f32, sun:f32, come:f32, go:f32,
    center:vec2f,
}

fn lyPhase()->LyMoon {
    let t=s.special.y;
    let phase=s.special.z*0.313;
    let aspect=s.view.x/s.view.y;
    let rotate=smoothstep(9.13,15.91,t);
    let drift=sin(PI*rotate);
    let ombre=smoothstep(8.27,17.33,t);
    let gather=1.-smoothstep(0.27,4.39,t);
    let end=smoothstep(21.731,26.,t);
    let scale=min(0.881,0.821*aspect)*(1.-0.13*drift);
    let center=scale*vec2f(mix(-0.141,-0.241,ombre)*smoothstep(1.13,1.67,aspect)
        +0.023*s.stereo.x,0.013+0.017*sin(0.671*t+phase));
    return LyMoon(t,phase,aspect,scale,rotate,drift,ombre,gather,end,center);
}

fn lyCast(p:vec3f,c:LyMoon)->vec4f {
    let q=p.xy*c.scale+c.center;
    return vec4f(q.x/c.aspect,q.y,0.57-0.103*p.z,1.);
}

fn lyWind(c:LyMoon)->f32 {
    return 0.023*sin(0.631*c.t+c.phase)+0.011*s.stereo.x;
}

struct LyCrystal {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) facet:vec3f,
    @location(1) @interpolate(flat) color:vec3f,
    @location(2) @interpolate(flat) fire:vec3f,
}

@vertex fn lyStone(@location(0) point:vec4i,@location(1) normal:vec4f,@location(2) codes:vec4u)->LyCrystal {
    let c=lyPhase();
    let t=c.t;
    let key=f32(codes.y)/127.;
    let tag=vec2f(f32(codes.y),f32(codes.w));
    let a=seedAt(tag+vec2f(0.769,1.231));
    let b=seedAt(tag.yx+vec2f(5.13,4.17));
    let d=seedAt(tag+vec2f(7.113,4.03));
    let energy=sampleHistory(key,0.);
    let edge=sampleDetail(127.*key,0);
    let lag=sampleHistory(key,5.+183.*d);
    let left=2.*edge.x-1.;
    let attack=0.53*edge.z+0.31*edge.y;
    let grain=0.427*energy+0.751*lag+0.471*attack;
    let p=vec3f(point.xyz)*(2./32767.);
    let arrival=1.-smoothstep(0.231+1.431*a,2.731+1.727*a,t);
    let release=smoothstep(21.831+1.917*d,24.181+1.781*d,t);
    let free=arrival+release;
    let wind=lyWind(c);
    let angle=0.5*PI*c.turn+0.027*wind;
    let span=turn(p.xz,angle);
    let q=turn(normal.xz,angle);
    // Distribute the same gesture across a row when it is in register.
    // As the profiles separate each stone can move independently.
    let radial=turn(vec2f(1.,0.),TAU*d+0.217*t+2.67*c.drift*b);
    let breath=0.031*energy+0.011*edge.z;
    let shift=vec2f(0.017*left+sin(7.*key+0.917*t)*breath,0.007*(a-0.5)*grain);
    let tone=(0.071+0.319*grain)*c.drift;
    let roll=turn(vec2f(0.851+2.171*b,0.),a*TAU+1.31*d+0.731*t);
    let path=free*roll+radial*(tone+0.133*c.drift*sin(3.11*key-1.03*t));
    let face=turn((vec2f(span.x,p.y)+shift)*(1.-0.093*c.turn),wind);
    let range=span.y+free*(6.41*b-3.)+c.drift*0.61*sin(a*TAU+t);
    let pos=vec3f(face+path,range);
    let n=vec3f(q.x,normal.y,q.y);
    let patina=mix(LY_BLUE,LY_EMBER,c.sun);
    let ink=LY_NIGHT+patina*(0.019+0.141*a*a);
    let strobe=max(0.,sin(0.83*t+3.7*b+0.917*a+19.1*key));
    let streak=pin(b-0.719,0.131);
    let cold=mix(LY_PEARL,LY_HALO,c.sun);
    let pulse=0.219*energy+0.231*lag+0.291*attack;
    let burn=streak*(0.197+0.791*grain)*strobe;
    let iron=mix(patina,LY_BRONZE,0.317*b+0.217*c.drift);
    let color=ink+iron*(pulse*(0.129+0.371*a)+0.071*burn);
    // Let a sounding course thread a precious-metal seam through the
    // silhouette, with the strongest flashes on the attack itself.
    let gilding=pin(energy-0.89,0.217)*sq(strobe)+0.391*attack;
    let glint=0.039+0.079*d+burn+0.257*attack;
    let shadow=sq(c.drift)*sq(c.drift);
    let ray=mix(LY_PEARL,LY_HALO,satur(key+0.23*left));
    let fire=cold*glint+LY_HALO*(sq(strobe)*pulse+0.691*gilding)
        +shadow*ray*(0.211+0.973*grain+0.791*attack)*sq(0.311+strobe);
    return LyCrystal(lyCast(pos,c),n,color,fire);
}

@fragment fn lyHematite(p:LyCrystal)->@location(0) vec4f {
    let n=normalize(p.facet+vec3f(0.,0.,0.0001));
    let tilt=dot(n,vec3f(-0.331,0.769,0.547));
    let facet=pin(tilt-0.837,0.129);
    let rim=1.-abs(n.z);
    let light=0.081+0.537*sq(rim)+0.417*facet;
    return vec4f(p.color*(1.+0.717*tilt)+p.fire*light,1.);
}

// A horizontal breath from the lips becomes an upward howl. The thin
// lines follow separate pitches and carry the shape of the last phrase.
struct LySong {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) tone:vec3f,
}

@vertex fn lyBreath(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->LySong {
    let c=lyPhase();
    let t=c.t;
    let u=f32(v/2u)/128.;
    let key=(f32(i)+0.5)/39.;
    let lane=2.*key-1.;
    let side=f32(v%2u)-0.5;
    let seed=seedAt(vec2f(f32(i)+0.37,7.791));
    let live=sampleHistory(key,0.);
    let attack=sampleDetail(127.*key,0).z;
    let history=sampleHistory(key,1.+201.*u);
    let stage=(1.-c.come)*(1.-c.go);
    let power=0.67*history+0.39*live+0.57*attack;
    let trail=sampleHistory(key,1.+49.*u);
    let bend=0.47*trail+0.31*sampleHistory(key,5.+49.*u)+0.22*sampleHistory(key,10.+49.*u);
    let mouth=mix(vec2f(0.427,-0.081),vec2f(0.439,0.239),c.turn);
    let origin=turn(mouth,lyWind(c));
    let puff=smoothstep(0.,0.461,u);
    let wind=0.191*sin(5.31*u-0.931*t+c.phase)+0.129*s.stereo.x;
    let curl=sin(17.73*u-1.63*t+0.47*lane);
    let wave=0.037*curl+0.041*sin(7.11*u-1.11*t-3.731*lane);
    let note=lane*puff*(0.151+0.267*bend+0.193*live);
    let width=stage*(0.0047+0.005*power)*(1.-0.83*c.drift);
    let a=0.751-0.31*sin(0.81*t);
    let run=u*(1.917+seed);
    let y=note+(wave+wind)*puff+0.093*u*sin(a*6.9+seed+u*8.19)+width*side;
    let ribbon=turn(vec2f(run,y),c.turn*(0.441+0.177*s.lead.x));
    let twist=turn(vec2f(1.117,0.119*lane+puff*wave),2.1*u+1.71*c.turn+0.271*t);
    let pos=mix(origin+ribbon,twist,c.drift*c.drift);
    let depth=0.319*lane+0.19*sin(5.7*u+lane)-0.19;
    let tint=mix(LY_BLUE,LY_BRONZE,smoothstep(0.21,0.87,key));
    let line=mix(tint,LY_PEARL,0.21+0.481*sq(curl));
    let glow=(0.19+0.23*seed+1.317*power)*(0.769+0.71*s.lead.y);
    return LySong(lyCast(vec3f(pos,depth),c),line*glow+LY_HALO*0.291*attack);
}
@fragment fn lySteam(p:LySong)->@location(0) vec4f {
    return vec4f(p.tone,1.);
}

@fragment fn lyMoon(p:Pixel)->@location(0) vec4f {
    let c=lyPhase();
    let screen=vec2f((2.*p.uv.x-1.)*c.aspect,1.-2.*p.uv.y);
    let q=(screen-c.center)/c.scale;
    let t=c.t;
    let h=q.y-0.039*sin(0.791*t);
    let sky=q-vec2f(-0.019+0.029*c.sun,0.014*c.sun);
    let radius=length(sky);
    let radial=sky/max(radius,0.001);
    let limb=1.071+0.021*sin(0.471*t+c.phase)-0.229*c.drift-0.431*c.go;
    let edge=radius-limb;
    let key=satur(0.5+0.589*q.y);
    let live=sampleHistory(key,0.);
    let old=sampleHistory(key,7.+171.*satur(abs(q.x)*0.619));
    let wind=0.031*t*c.scale;
    let starsVec=turn(q.xy,0.041*c.phase+0.013*t);
    let stars=starsVec*19.7;
    let dust=seedAt(floor(stars));
    let size=0.039+0.051*sq(dust);
    let spot=length(fract(stars)-vec2f(0.23+0.611*dust,0.327+0.381*fract(33.*dust)));
    let star=pin(spot,size)*smoothstep(0.731,0.991,dust);
    let night=mix(LY_BLUE,LY_EMBER,c.sun);
    let polar=mix(LY_PEARL,LY_HALO,c.sun);
    let shine=0.063*pin(edge,0.831);
    let clouds=vec2f(1.31*sky.x-wind,3.61*h+0.671*sin(3.13*sky.x-2.71*wind))+c.phase;
    let gas=noise2(clouds)+0.431*noise2(clouds*2.731)+0.231*noise2(clouds*5.37);
    let cirrus=gas*gas*0.217;
    let spark=polar*star*(0.147+0.813*old+0.41*live);
    let halo=LY_NIGHT+night*(shine+cirrus*0.51)+spark;
    let veil=vec2f(radial.x*7.63+0.139*t,radial.y*5.31-0.071*t);
    let ray=noise2(veil)+0.571*noise2(veil*4.37)+0.319*noise2(veil*11.91);
    let sheet=pin(edge-0.113*ray*ray,0.187);
    let corona=night*sheet*(0.173+0.49*old+0.671*c.drift)*ray*ray;
    let flares=polar*pin(edge,0.043)*(0.117+0.373*live+0.33*c.drift*ray);
    var color=halo+corona+flares;
    let aa=2./(c.scale*s.view.y);
    if edge<0.023 {
        let uv=turn(sky,0.13*t+0.27*c.phase);
        let arc=sqrt(max(0.,1.-sq(radius/limb)));
        let terrain=uv/(1.+arc*0.517);
        let ridges=noise2(4.73*terrain)+0.519*noise2(12.13*terrain)+0.321*noise2(27.11*terrain);
        let peaks=noise2(73.1*terrain)+0.37*noise2(171.3*terrain);
        let seas=smoothstep(0.771,1.29,ridges+0.129*peaks);
        let powder=mix(LY_PEARL,vec3f(1.571,0.713,0.311),c.sun);
        let albedo=0.37+0.31*ridges+0.13*peaks-0.331*seas;
        let glint=pin(edge+0.009,0.019);
        let sweep=1.-2.*c.turn;
        let transit=vec2f(sweep*(0.491+2.14*sweep*sweep),0.063+0.057*sweep);
        let occult=length(sky+transit)-0.923;
        let eclipse=1.-smoothstep(-0.019,0.031,occult);
        let moon=powder*albedo*(0.937-0.431*arc+0.127*live)
            +polar*(0.079+glint*0.331)+night*seas*0.239;
        let shade=LY_NIGHT+halo*0.29+LY_EMBER*pin(occult,0.031)*(0.49+0.371*ray);
        let film=mix(moon,shade,eclipse);
        color=mix(color,film,1.-smoothstep(-aa,aa,edge));
    }
    // Scores around the limb, lightly rubbed into the copper.
    let angle=atan2(radial.y,radial.x+0.00001);
    let mark=pin(fract(128.*angle/TAU+wind)-0.5,0.07);
    let orbit=pin(edge-0.141,0.0021+0.0007*live)+0.53*pin(edge-0.173,0.0031);
    let tick=mark*smoothstep(0.119,0.157,edge)*(1.-smoothstep(0.179,0.201+0.107*live,edge));
    let trim=LY_HALO*(orbit+tick)*(0.197+0.527*old);
    return vec4f(color+trim,1.);
}
