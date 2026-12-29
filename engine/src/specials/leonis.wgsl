// LEONIS. A line of pilot lights, a standing wave and a roaring mask.
// Keep the flames attached to their original holes through the bend.
const LN_SHADE=vec3f(0.006,0.002,0.011);
const LN_RED=vec3f(1.731,0.057,0.011);
const LN_FIRE=vec3f(2.137,0.49,0.019);
const LN_FLARE=vec3f(2.113,1.417,0.317);
const LN_CREAM=vec3f(1.91,1.673,1.19);
const LN_GAS=vec3f(0.023,0.193,2.17);
const LN_ION=vec3f(0.021,1.419,1.827);
const LN_AMBER=vec3f(1.317,0.57,0.117);
const LN_BROWN=vec3f(0.359,0.057,0.019);
const LN_COPPER=vec3f(0.811,0.209,0.049);

struct LnCamera {
    lens:vec2f, angle:vec3f, coil:f32, reveal:f32,
}

fn lnCamera()->LnCamera {
    let t=s.special.y;
    let a=s.view.x/s.view.y;
    let coil=smoothstep(6.71,14.27,t);
    let reveal=smoothstep(9.17,14.63,t);
    let open=sin(TAU*0.5*coil);
    let yaw=0.247*cos(t*0.861+0.371*s.special.z)+0.231*reveal*sin(0.691*t);
    let pitch=-0.071-0.216*open-0.091*reveal*cos(0.713*t);
    let tall=(1.-smoothstep(0.61,1.31,a))*(1.-coil);
    let roll=0.027*sin(t*1.73)-0.293*open+0.101*reveal*sin(0.79*t)+0.411*tall;
    let start=min(0.901,a*(0.393+0.257*tall));
    let tight=0.043*smoothstep(16.,23.7,t);
    let size=mix(start,(0.561+tight)*min(1.,a),coil)*(1.-0.219*open);
    return LnCamera(size*vec2f(1./a,1.),vec3f(yaw,pitch,roll),coil,reveal);
}

fn lnRotate(p:vec3f,a:vec3f)->vec3f {
    let yaw=turn(p.xz,a.x);
    let rise=turn(vec2f(p.y,yaw.y),a.y);
    return vec3f(turn(vec2f(yaw.x,rise.x),a.z),rise.y);
}

fn lnClip(v:vec3f,c:LnCamera)->vec4f {
    let q=lnRotate(v,c.angle);
    let depth=1.-0.211*q.z;
    return vec4f(q.xy*c.lens,depth-0.257,depth);
}

fn lnBeat(j:u32,lag:f32)->f32 {
    let d=12.1*(s.marks[j]-lag);
    return dot(s.marks[j+1u],vec4f(1.)/(1.+d*d));
}

struct LnAxis {
    center:vec3f, along:vec3f, out:vec3f,
}

fn lnRim(k:f32,c:LnCamera)->LnAxis {
    let bend=mix(0.017,TAU,c.coil);
    let span=mix(mix(2.689,4.49,smoothstep(0.61,1.31,s.view.x/s.view.y)),TAU,c.coil);
    let radius=span/bend;
    let angle=bend*(k-0.5);
    let tip=vec3f(sin(angle),cos(angle),0.);
    let axis=vec3f(tip.y,-tip.x,0.);
    let center=-radius*0.5*(1.+cos(0.5*bend))-0.449*(1.-c.coil);
    let p=tip*radius+vec3f(0.,center,0.);
    return LnAxis(p,axis,tip);
}

struct LnMetal {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) normal:vec3f,
    @location(1) @interpolate(perspective,centroid) eye:vec3f,
    @location(2) @interpolate(perspective,centroid) music:vec4f,
    @location(3) @interpolate(perspective,centroid) loc:vec3f,
    @location(4) @interpolate(flat) part:vec3u,
    @location(5) @interpolate(flat) scale:f32,
}

@vertex fn lnTube(@builtin(vertex_index) i:u32,@builtin(instance_index) j:u32)->LnMetal {
    let c=lnCamera();
    let k=f32(i/2u)/256.;
    let axis=lnRim(k,c);
    let a=TAU*f32(j+i%2u)/12.;
    let normal=axis.out*cos(a)+vec3f(0.,0.,sin(a));
    let p=axis.center+normal*mix(0.091,0.057,c.coil);
    let key=sampleHistory(k,0.);
    let echo=sampleHistory(k,3.+111.*abs(sin(a)));
    let on=sampleDetail(k*127.,0);
    let heat=vec4f(key,echo,on.z,on.y*key);
    let eye=vec3f(0.,0.,4.731)-lnRotate(p,c.angle);
    return LnMetal(lnClip(p,c),lnRotate(normal,c.angle),eye,heat,
                   vec3f(k,cos(a),sin(a)),vec3u(0u),1.);
}

@fragment fn lnBrass(f:LnMetal)->@location(0) vec4f {
    let n=normalize(f.normal);
    let v=normalize(f.eye);
    let r=reflect(-v,n);
    let band=abs(fract(f.loc.x*16.+0.5)-0.5);
    let cuff=1.-smoothstep(0.059,0.069,band);
    let rim=pin(band-0.073,0.019);
    let socket=pin(cos(f.loc.x*128.*PI),0.47);
    let metal=mix(LN_COPPER*0.7,LN_AMBER,cuff);
    let reflection=pin(r.y-0.77,0.11);
    let glow=f.music.x+0.61*f.music.z+0.39*f.music.y;
    let heat=socket*smoothstep(0.35,1.,f.loc.y);
    var ink=metal*(0.077+0.153*glow+0.91*reflection);
    ink+=rim*(LN_FLARE*0.33+0.219*glow*LN_FIRE);
    ink+=LN_ION*pin(r.y+0.79,0.149)*(0.191+0.33*f.music.w);
    return vec4f(ink+heat*LN_ION*(0.451+glow),1.);
}

// Blend closed-pipe modes by their recent energy. Burn higher and
// yellower near a pressure node, bluer at the pressure antinodes.
fn lnNodes(k:f32)->f32 {
    var mass=0.147;
    var sum=0.;
    for (var i=1u;i<=11u;i++) {
        let u=(f32(i)-0.5)/11.;
        let note=0.29*sampleHistory(u,0.)+0.71*sampleHistory(u,4.);
        let emphasis=sq(sq(note));
        let node=sin(PI*f32(i)*k);
        sum+=emphasis*node*node;
        mass+=emphasis;
    }
    return sum/mass;
}

struct LnSpark {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) uv:vec2f,
    @location(1) @interpolate(perspective,centroid) tip:vec4f,
    @location(2) @interpolate(flat) state:vec4f,
}

@vertex fn lnJet(@builtin(vertex_index) i:u32,@builtin(instance_index) j:u32)->LnSpark {
    let c=lnCamera();
    let mirror=j>=128u;
    let wet=1.-smoothstep(0.,0.43,c.coil);
    if mirror && wet<0.001 {
        var hidden:LnSpark;
        hidden.pos=vec4f(0.,0.,2.,1.);
        return hidden;
    }
    let k=(f32(j%128u)+0.5)/128.;
    let side=f32(i%2u)*2.-1.;
    let d=f32(i/2u)/18.;
    let axis=lnRim(k,c);
    let clock=s.special.y;
    let delay=1.17+d*d*74.;
    let now=sampleHistory(k,0.);
    let trail=sampleHistory(k,delay);
    let detail=sampleDetail(127.*k,0);
    let pan=(detail.x-0.5)*now;
    let difference=detail.y*now;
    // The pipe supplies the resonances, the local valve sets
    // how strongly this particular burner can sustain them.
    // Light the base immediately, then feed the taller part
    // of the flame over the next few history rows.
    let body=0.317*now+0.393*sampleHistory(k,2.7)+0.29*sampleHistory(k,11.);
    let feed=satur(2.139*body+0.19*detail.z);
    let wave=lnNodes(k)*feed;
    let lat=0.31*(1.-k);
    let kick=lnBeat(0u,k*0.391);
    let drum=lnBeat(2u,abs(k-0.5)*0.47);
    let hat=lnBeat(4u,lat);
    let hot=0.313*now+0.243*detail.z+0.517*trail+0.373*body;
    let hit=0.317*kick+0.231*drum+0.39*hat;
    let intensity=satur(0.167+hot+hit);
    let seed=seedAt(vec2f(f32(j%128u),s.special.z));
    let phase=0.639*seed+TAU*fract(s.wheel.y/4.)+4.17*k;
    let curl=sin(11.*clock+phase-7.19*d)*sin(2.93*clock+0.31*seed+TAU*fract(s.wheel.y/12.)+1.271*k);
    // Keep the length common to all 19 cross sections. History
    // can colour the top independently without folding it over.
    let flame=mix(1.29,0.513,c.coil)*(0.159+0.713*wave+0.481*body+0.081*detail.z+hit);
    let taper=1.-0.94*d*d;
    let grain=sin(27.1*k+15.7*clock-12.*d+3.1*seed);
    let size=(0.0131+0.007*intensity+0.019*c.coil)*taper*(1.+0.24*grain);
    let lean=0.097*pan*d+0.0271*sin(phase-3.73*d+clock*7.14)*d;
    let shake=(0.039*curl+0.061*(seed-0.5)+0.091*difference)*d*d;
    let wander=0.057*d*cos(0.971*clock-3.13*d+phase);
    let spread=lean+shake+wander+side*size;
    let h=mix(0.079,0.043,c.coil)+flame*d*(0.931+0.167*seed+0.039*grain);
    let z=(0.071*seed+0.031*curl)*d;
    var p=axis.center+axis.out*h+axis.along*spread+vec3f(0.,0.,z);
    if mirror {
        p.y=axis.center.y-0.141-h*0.673;
        p.x+=d*0.053*sin(33.*d+3.11*clock+phase);
        p.z-=0.271;
    }
    let shine=select(1.,0.41*wet*sq(1.-d),mirror);
    return LnSpark(lnClip(p,c),vec2f(side,d),vec4f(hot,trail,grain,hit),
                   vec4f(wave,shine,difference,seed));
}

@fragment fn lnFire(p:LnSpark)->@location(0) vec4f {
    let r=abs(p.uv.x);
    let d=p.uv.y;
    let core=satur(1.-r*r);
    let node=p.state.x;
    let hot=p.tip.x;
    let burn=smoothstep(0.01,0.37,0.47*node+d-0.217*p.state.z+0.231*hot-0.231);
    let blue=mix(LN_GAS,LN_ION,core);
    let gold=mix(LN_RED,LN_FLARE,satur((1.-d)*0.93+node-0.41*r));
    let fringe=mix(blue,gold,burn);
    let fire=mix(fringe,LN_CREAM,satur(0.611*hot+0.371*p.tip.w)*core);
    let body=(0.391+0.619*core)*(1.173-0.719*d)*(0.639+0.71*hot+0.191*p.tip.z);
    return vec4f(fire*p.state.y*body/(1.+0.371*max(0.,body-0.91)),1.);
}

@vertex fn lnAsh(@builtin(vertex_index) i:u32,@builtin(instance_index) j:u32)->LnSpark {
    let c=lnCamera();
    let k=(f32(j%128u)+0.5)/128.;
    let axis=lnRim(k,c);
    let seed=seedAt(vec2f(f32(j),s.special.z));
    // One flight lasts 81 history frames so that each ember
    // carries the note from its own time of departure.
    let age=fract(s.special.y*(60./81.)+seed);
    let old=sampleHistory(k,2.+81.*age);
    let hit=detailHistory(k,2.+81.*age);
    let rise=satur(0.831*old+1.113*hit.z);
    let q=vec2f(f32(i%2u),f32(i/2u))*2.-1.;
    let length=mix(2.13,0.79,c.coil);
    let drift=0.317*(hit.x-0.5)+0.119*sin(k*31.+age*7.7+s.special.y);
    let step=0.047+age*length+q.y*(0.023+0.017*seed);
    let side=age*drift+q.x*(0.0037+0.004*rise);
    let p=axis.center+axis.out*step+axis.along*side+vec3f(0.,0.,seed*0.39-0.387);
    let light=rise*sq(sin(PI*age));
    return LnSpark(lnClip(p,c),q,vec4f(light,seed,hit.y,1.),vec4f(0.));
}

@fragment fn lnSpark(p:LnSpark)->@location(0) vec4f {
    let spark=satur(1.-dot(p.uv,p.uv));
    let hue=mix(LN_FIRE,LN_CREAM,p.tip.y);
    let energy=p.tip.x*spark;
    if energy<0.041 {discard;}
    return vec4f(1.53*mix(hue,LN_ION,p.tip.z)*energy,1.);
}

@vertex fn lnMask(@location(0) raw:vec4i,@location(1) normal:vec4f,
                   @location(2) code:vec4u)->LnMetal {
    let c=lnCamera();
    if c.reveal<0.002 {
        var hidden:LnMetal;
        hidden.pos=vec4f(0.,0.,2.,1.);
        return hidden;
    }
    var p=vec3f(raw.xyz)*(2./32767.);
    var n=normal.xyz;
    let beat=TAU*fract(s.wheel.y/8.);
    let t=s.special.y;
    let k=satur(0.5+p.x*0.53);
    let tone=sampleHistory(k,0.);
    let old=sampleHistory(k,11.+91.*abs(p.y));
    let detail=sampleDetail(k*127.,0);
    let snarl=sampleHistory(0.113,0.)+0.79*sampleHistory(0.189,0.);
    let kick=lnBeat(0u,0.);
    let drum=lnBeat(2u,0.);
    let hat=lnBeat(4u,0.);
    if code.y==1u {
        let angle=0.049+0.357*snarl+0.473*kick;
        let hinge=vec2f(-0.193,0.17);
        let q=turn(p.yz-hinge,angle);
        p=vec3f(p.x,q+hinge);
        n=vec3f(n.x,turn(n.yz,angle));
    } else if code.y==2u {
        let g=select(0.717,0.861,code.z>0u);
        let glance=sampleHistory(g,0.);
        let aperture=0.617+0.337*glance+0.331*hat;
        let side=select(-1.,1.,code.z>0u);
        let edge=0.103+(side*p.x-0.23)*0.271;
        p.y=edge+(p.y-edge)*aperture;
        p.x+=0.019*s.stereo.x;
        n.y/=aperture;
    } else if code.y==3u {
        let j=f32(code.z)/32.;
        let lock=sampleHistory(j,0.);
        let wave=lnBeat(2u,0.49*abs(j-0.5));
        let lift=0.019+0.089*lock+0.067*wave;
        let angle=0.039*sin(beat+11.71*j)+0.083*wave+0.071*detail.y*tone;
        p=vec3f(turn(p.xy,angle)*(1.+lift),p.z+0.103*wave);
        n=vec3f(turn(n.xy,angle),n.z);
    }
    let g=vec3f(-1.719*(1.-c.reveal)+0.391*sin(beat)+0.119*s.stereo.x,
                 -0.111+0.091*cos(1.173*t)+0.149*kick,-0.121*sin(0.93*t)-0.113*drum);
    let v=lnRotate(p,g)*(0.899+0.073*drum)*c.reveal+vec3f(0.,0.,-0.519*(1.-c.reveal));
    let view=vec3f(0.,0.,4.731)-lnRotate(v,c.angle);
    let shape=lnRotate(lnRotate(n,g),c.angle);
    let heat=vec4f(tone,old,detail.z,detail.y*tone);
    return LnMetal(lnClip(v,c),shape,view,heat,p,code.xyz,c.reveal);
}

@fragment fn lnBronze(p:LnMetal)->@location(0) vec4f {
    let n=normalize(p.normal);
    let v=normalize(p.eye);
    let rim=1.-satur(dot(n,v));
    let r=reflect(-v,n);
    let heat=dot(p.music.xyz,vec3f(0.731,0.37,0.529));
    let a=satur(dot(n,vec3f(-0.419,0.839,0.313)));
    let b=satur(dot(n,vec3f(0.613,-0.713,0.321)));
    let shine=pin(r.y-0.311,0.119);
    let glow=pin(r.x+0.793,0.147);
    let bounce=pin(r.y+0.723,0.163);
    var metal=LN_AMBER;
    var spark=0.619;
    switch p.part.x {
        case 0u: {metal=LN_SHADE;spark=0.119;}
        case 2u: {metal=vec3f(0.051,0.097,0.19);spark=0.57;}
        case 3u: {return vec4f(LN_ION*(0.91+1.13*heat)*p.scale,1.);}
        case 6u: {metal=LN_CREAM;spark=0.451;}
        case 7u: {metal=LN_RED*0.491;spark=0.09;}
        default: {}
    }
    let lamp=LN_FLARE*(shine*0.57+0.47*bounce)+LN_ION*glow*(0.43+0.69*p.music.w);
    let colour=metal*(0.139+0.643*a+LN_COPPER*0.31*b+heat*0.257);
    let varnish=colour+lamp*spark+sq(rim)*LN_RED*(0.119+0.417*heat);
    return vec4f(varnish*p.scale,1.);
}

@fragment fn lnSmoke(p:Pixel)->@location(0) vec4f {
    let q=(p.uv-0.5)*s.view.xy/min(s.view.x,s.view.y);
    let k=p.uv.x;
    let note=sampleHistory(k,0.);
    let lag=sampleHistory(k,p.uv.y*173.+3.);
    let t=s.special.y;
    let wind=vec2f(2.93*q.x+0.13*t,2.73*q.y+0.383*t);
    let haze=noise2(wind)+0.591*noise2(wind*3.071);
    let base=pin(q.y-0.149,0.297)*(0.017+0.057*note+0.053*lag);
    let mist=mix(LN_GAS,LN_RED,satur(0.411+0.67*q.y+0.391*haze));
    return vec4f(LN_SHADE*0.377+mist*base*haze*haze,1.);
}
