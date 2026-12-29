// Maat. A moving balance in faience, carnelian and gold. The live
// spectrum plays the cloisonné on the beam. Let the weight of a
// phrase move the whole assembly and then open out into flight.
const MA_HEIGHT=0.461;
const MA_ARM=1.071;
const MA_INK=vec3f(0.009,0.006,0.047);
const MA_LAPIS=vec3f(0.019,0.041,0.379);
const MA_AZURE=vec3f(0.007,0.739,0.791);
const MA_GLAZE=vec3f(0.057,1.441,1.191);
const MA_BRASS=vec3f(0.349,0.079,0.021);
const MA_GOLD=vec3f(1.839,0.89,0.071);
const MA_SHELL=vec3f(1.69,1.451,0.93);
const MA_RUBY=vec3f(1.319,0.009,0.013);
const MA_ROSE=vec3f(1.713,0.043,0.291);

struct MaStone {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) p:vec3f,
    @location(1) @interpolate(perspective,centroid) local:vec3f,
    @location(2) @interpolate(perspective,centroid) normal:vec3f,
    @location(3) @interpolate(perspective,centroid) chord:vec4f,
    @location(4) @interpolate(flat) material:vec3u,
    @location(5) @interpolate(flat) drive:vec4f,
}

fn maSunrise()->f32 {
    return smoothstep(9.13,22.21,s.special.y);
}

fn maWings()->f32 {
    return smoothstep(6.71,17.31,s.special.y);
}

fn maHit(kit:u32,lag:f32)->f32 {
    let delta=11.93*(s.marks[kit*2u]-lag);
    return dot(s.marks[kit*2u+1u],vec4f(1.)/(1.+delta*delta));
}

fn maCamera()->mat3x3f {
    let t=s.special.y;
    let spin=0.157*s.special.z;
    let visit=1.-smoothstep(0.,6.31,t);
    let rise=maSunrise();
    let yaw=0.311*sin(0.429*t+spin)+0.649*visit-0.293*rise+0.07*s.pose.x;
    let pitch=0.129+0.119*visit+0.097*cos(0.51*t+spin)-0.29*rise;
    let c=cos(yaw);
    let a=sin(yaw);
    let d=cos(pitch);
    let b=sin(pitch);
    return mat3x3f(vec3f(c,b*a,-d*a),vec3f(0.,d,b),vec3f(a,-b*c,d*c));
}

fn maLens()->vec3f {
    let aspect=s.view.x/s.view.y;
    let grow=maWings();
    let margin=0.317*(1.-smoothstep(0.,5.37,s.special.y));
    let h=max(1.119+margin+0.271*grow,(1.71+0.409*grow)/aspect);
    let tall=smoothstep(1.47,2.37,h);
    return vec3f(h*aspect,h,-0.031+0.209*grow-0.319*tall);
}

fn maProject(p:vec3f)->vec4f {
    let lens=maLens();
    let w=1.-p.z/5.937;
    return vec4f((p.xy-vec2f(0.,lens.z))/lens.xy,0.91*w-0.29,w);
}

fn maMusic(k:f32,age:f32)->vec4f {
    let now=sampleHistory(k,0.);
    let old=sampleHistory(k,age);
    let hit=sampleDetail(127.*k,0);
    return vec4f(now,old,hit.z,now*hit.y);
}

@vertex fn maWeigh(@location(0) point:vec4i,@location(1) normal:vec4f,@location(2) code:vec4u)->MaStone {
    let local=vec3f(point.xyz)*(2./32767.);
    var p=local;
    var n=normal.xyz;
    let part=code.y;
    let side=2.*f32(code.z)-1.;
    let arm=side*MA_ARM;
    let t=s.special.y;
    let key=satur(0.5+0.389*local.x);
    let music=maMusic(key,9.3+89.*abs(key-0.5));
    let strike=maHit(0u,0.057);
    let shake=maHit(2u,0.023);
    let balance=s.rig.x*(1.-0.731*maSunrise());
    let pivot=vec2f(0.,MA_HEIGHT);
    let gap=turn(vec2f(arm,0.),balance);
    if part==1u {
        p=vec3f(turn(p.xy-pivot,balance)+pivot,p.z);
        n=vec3f(turn(n.xy,balance),n.z);
    }
    if part>=2u {
        // The suspensions stay the same length at any angle. The
        // pans hang from the two *moved* ends of the beam.
        let anchor=pivot+vec2f(arm,0.);
        let swing=side*s.rig.y;
        let center=vec2f(arm,-0.421);
        if part==3u {
            let scale=1.+0.103*strike+0.043*s.spectrum.x;
            p=vec3f(center,0.)+(p-vec3f(center,0.))*scale;
        } else if part==4u {
            let barb=f32(code.w);
            let shimmer=sin(3.71*t+0.191*barb);
            let fan=0.069*sin(1.07*t)+0.047*s.stereo.x+0.093*shake;
            let a=-fan+select(0.,0.019*shimmer*shake,code.w>0u);
            p=vec3f(turn(p.xy-center,a)+center,p.z);
            n=vec3f(turn(n.xy,a),n.z);
        }
        p=vec3f(pivot+gap+turn(p.xy-anchor,swing),p.z);
        n=vec3f(turn(n.xy,swing),n.z);
    }
    let basis=maCamera();
    let q=basis*p;
    let drive=vec4f(strike,shake,maHit(1u,0.13*abs(local.x)),s.rig.z);
    return MaStone(maProject(q),q,local,basis*n,music,code.xyz,drive);
}

fn maGold(r:vec3f,energy:f32)->vec3f {
    let light=0.5+0.5*r.y;
    let flag=pin(r.y-0.347,0.057)+0.491*pin(r.y+0.413,0.073);
    let window=pin(r.x+0.43,0.039)+0.71*pin(r.z-0.33,0.137);
    let sky=mix(MA_BRASS,MA_GOLD,light*light);
    return sky*(0.711+0.39*energy)+MA_SHELL*(flag+0.49*window)*(0.51+energy);
}

@fragment fn maGlaze(p:MaStone)->@location(0) vec4f {
    let material=p.material.x;
    let part=p.material.y;
    let q=p.local;
    let n=p.normal*inverseSqrt(max(dot(p.normal,p.normal),0.00001));
    let eye=normalize(vec3f(0.,0.,5.937)-p.p);
    let r=reflect(-eye,n);
    let m=p.chord;
    let energy=0.43*m.x+0.41*m.y+0.37*m.z+0.33*m.w;
    let sky=dot(n,vec3f(-0.41,0.69,0.589))*0.5+0.5;
    let rim=sq(1.-satur(dot(eye,n)));
    let fleck=0.37*noise3(71.*q)+0.63*noise3(31.*q);
    let sun=pin(length(r.xy-vec2f(-0.373,0.371)),0.113);
    let window=pin(r.x+0.33,0.071)*pin(r.y-0.31,0.57);
    let glaze=MA_SHELL*(sun+0.43*window)*(1.19+energy);
    let light=0.047+0.967*sq(sky)+0.479*energy;
    let metal=maGold(r,energy);
    if material==1u {
        return vec4f((0.779+0.291*fleck)*metal+glaze,1.);
    }
    if part==3u || material==7u {
        // Warm inclusions inside the facets are visible even on
        // the dark side. A bass pulse moves across their boundary.
        let pulse=p.drive.x;
        let vein=sin(61.*q.y+9.*fleck+0.93*s.special.y+3.7*pulse);
        let beam=pin(r.y+0.371*r.x+0.37*vein+0.097*p.drive.w,0.119);
        let stone=mix(MA_RUBY,MA_ROSE,satur(0.111+0.431*beam+0.353*fleck));
        let jewel=stone*(0.181*light+0.43*rim+0.713*beam+0.43*pulse+0.791*energy);
        return vec4f(jewel+glaze+metal*rim*0.53,1.);
    }
    if part==4u {
        let flash=mix(MA_SHELL,MA_GLAZE,0.211+0.391*abs(n.x));
        let tint=select(flash,MA_AZURE,material==3u);
        return vec4f(tint*(light+0.391*p.drive.y)+0.31*metal*rim+glaze,1.);
    }
    let dark=mix(MA_LAPIS,MA_AZURE,0.17+0.71*fleck);
    let blue=select(dark,MA_LAPIS,material==8u);
    let turquoise=select(blue,MA_GLAZE,material==3u);
    let dye=turquoise*(light+0.19*rim)+MA_INK;
    let core=pin(length(q.xy-vec2f(0.,MA_HEIGHT)),0.093);
    let gem=0.419*core+p.drive.z*0.391;
    let glow=select(vec3f(0.),MA_GLAZE*gem,material==3u);
    return vec4f(dye+glow+glaze+rim*metal*0.273,1.);
}

struct MaWing {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) uv:vec2f,
    @location(1) @interpolate(perspective,centroid) chord:vec4f,
    @location(2) @interpolate(flat) pen:vec4f,
}

@vertex fn maFlight(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->MaWing {
    let u=f32(v/2u)/26.;
    let edge=2.*f32(v%2u)-1.;
    let j=f32(i%26u)/25.;
    let side=select(-1.,1.,i>=52u);
    let cover=f32(i/26u%2u);
    let key=0.5+side*(0.043+0.439*j);
    let age=9.+151.*u;
    let chord=maMusic(key,age);
    let t=s.special.y;
    let emerge=smoothstep(5.51,12.71,t-3.91*j-0.931*cover);
    let span=1.03-0.481*cover;
    let breath=TAU*fract(s.wheel.y/8.);
    let beat=sin(breath+1.71*j+1.13*u+side*0.51+0.13*s.rig.w);
    let flex=0.39*maHit(1u,0.31*u)+0.47*maHit(2u,0.43*u);
    let run=0.113*chord.x+0.153*chord.y+0.153*chord.w;
    let arc=0.137+0.33*beat+0.61*flex;
    let wind=sin(PI*u);
    let lift=0.17*arc+0.31*run-0.11;
    let reach=span*(0.639+1.131*j+0.19*sin(PI*j));
    let tip=0.01+0.351*j+0.259*j*j+0.161*cover;
    let root=vec2f(0.083+0.273*j,0.051);
    let arch=vec2f(0.119*(1.-j),0.157*arc+0.217);
    let point=mix(root,vec2f(reach,tip+lift),u)+wind*arch;
    let pen=0.021+0.021*j;
    let taper=(0.173+0.827*pow(max(0.,1.-pow(u,8.)),0.71))*pen;
    let crosswise=vec2f(0.53*j,-1.)*edge*taper;
    let open=0.23+0.77*emerge;
    let blade=turn(point+crosswise,-1.03*(1.-emerge))*open;
    let at=vec2f(0.,MA_HEIGHT);
    let height=0.071*s.pose.y*wind+0.031*side*s.stereo.x;
    let wing=vec3f(at+vec2f(side*blade.x,blade.y)*emerge,
                    -0.359+0.11*cover+height-0.491*wind*(1.-cover));
    let q=maCamera()*wing;
    let penInfo=vec4f(j,cover,flex,emerge);
    return MaWing(maProject(q),vec2f(u,edge),chord,penInfo);
}

@fragment fn maFlightInk(p:MaWing)->@location(0) vec4f {
    let m=p.chord;
    let j=p.pen.x;
    let cover=p.pen.y;
    let u=p.uv.x;
    let v=p.uv.y;
    let light=0.37*m.x+0.87*m.y+0.57*m.z+0.49*m.w;
    let rib=pin(v,0.11)+0.29*pin(abs(v)-0.919,0.071);
    let small=sin(TAU*(21.*u-1.37*abs(v)));
    let foil=0.611+0.39*small;
    let vein=sin(17.*u+9.*j+1.91*s.special.y+0.33*v);
    let tip=smoothstep(0.89,0.971,u);
    let gem=mix(MA_LAPIS,MA_AZURE,satur(0.21+0.41*j+0.471*vein+light));
    let wing=mix(gem,MA_GOLD,0.279*cover+0.63*tip);
    let glyph=MA_GOLD*(rib*(0.37+light)+tip*0.231);
    let mark=MA_GLAZE*pin(u-0.813,0.047)*pin(v,0.61)*(0.291+light);
    return vec4f(MA_INK+wing*(0.237+light+0.173*foil+0.53*p.pen.z)+glyph+mark,1.);
}

struct MaDust {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) q:vec2f,
    @location(1) @interpolate(flat) shine:f32,
}

@vertex fn maMote(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->MaDust {
    let f=f32(i%128u)/127.;
    let t=s.special.y;
    let seed=seedAt(vec2f(f32(i),s.special.z));
    let clock=fract(seed+t*(0.113+0.071*fract(seed*37.)));
    let note=sampleHistory(f,91.*clock);
    let live=sampleHistory(f,0.);
    let life=sin(PI*clock);
    let r=life*(0.003+0.009*(note+live));
    let x=(f-0.5)*2.79+0.059*life*sin(0.317*t+43.*seed);
    // A mote keeps its launch speed as the old note fades.
    let lift=1.37+0.617*fract(seed*37.);
    let y=-0.351+clock*lift+0.093*cos(193.*seed);
    let center=vec3f(x,y,0.47*fract(seed*117.)-0.93);
    var corners=array<vec2f,6>(vec2f(-1.,0.),vec2f(0.,-1.),vec2f(0.,1.),
                              vec2f(0.,-1.),vec2f(0.,1.),vec2f(1.,0.));
    let q=corners[v];
    let p=maCamera()*center+vec3f(r*q,0.);
    let shine=life*(0.131+1.171*live+1.319*note);
    return MaDust(maProject(p),q,shine);
}

@fragment fn maMoteInk(p:MaDust)->@location(0) vec4f {
    let k=abs(p.q.x)+abs(p.q.y);
    return vec4f(MA_GOLD*(0.319+p.shine)+MA_SHELL*satur(1.-k)*p.shine,1.);
}

@fragment fn maVault(p:Pixel)->@location(0) vec4f {
    let t=s.special.y;
    let sky=maSunrise();
    let u=p.uv;
    let lens=maLens();
    let q=(2.*u-1.)*vec2f(1.,-1.)*lens.xy+vec2f(0.,lens.z);
    let h=q.y;
    let x=q.x;
    let m=maMusic(u.x,13.+173.*u.y);
    let glow=m.x*0.37+m.y*0.31+m.z*0.53+m.w*0.41;
    let axis=q-vec2f(0.,MA_HEIGHT);
    let r=length(axis);
    let theta=atan2(axis.y,axis.x+0.00001);
    let sand=mix(MA_GOLD,MA_SHELL,satur(h*0.511+0.51));
    let day=mix(sand,vec3f(0.047,0.027,0.071),smoothstep(0.193,1.331,h));
    let night=mix(MA_LAPIS,MA_INK,smoothstep(-0.817,1.213,h));
    let grain=noise2(q*117.)+noise2(q*61.);
    let wash=0.291+0.117*grain+0.417*glow;
    var col=mix(day,night,sky)*wash;
    let time=TAU*fract(s.wheel.y/16.);
    let sun=sin(37.*theta+time+0.311*t+1.917*glow);
    let halo=pin(r-0.27,0.011)+0.71*pin(r-0.231,0.007)+0.59*pin(r-0.417,0.003);
    col+=MA_GOLD*(halo*(0.37+glow)+pin(r,0.63)*(0.111+0.317*glow)*(0.79+sun*0.371));
    col+=dust(q*19.1,t)*MA_GLAZE*sky;
    let high=1.-smoothstep(0.797,1.391,s.view.x/s.view.y);
    let blue=MA_GLAZE*(0.091+0.331*sky);
    let crest=pin(r-1.51,0.0071)+pin(r-1.619,0.011)+pin(r-1.779,0.007);
    let script=pin(sin(31.*theta+time),0.217)*pin(r-1.567,0.053);
    let path=pin(r-1.339,0.23)*(0.5+0.5*sun);
    let gold=MA_GOLD*(crest+script+0.19*path);
    col+=high*(gold+blue*pin(r-1.703,0.049))*(0.319+glow);
    let horizon=-0.337+0.071*sin(3.91*x+t*0.31);
    let river=h-horizon+0.13*noise2(vec2f(7.13*x,0.17*t));
    let delta=h+0.827;
    if river<0. {
        let ripples=noise2(vec2f(x*3.+0.937*t,217.*h+1.31*t));
        let current=noise2(vec2f(11.*x+0.31*t,53.*h-0.917*t));
        let shine=pin(x,0.471)*smoothstep(0.217,0.837,current*ripples);
        col=mix(MA_BRASS,MA_LAPIS,sky)*(0.31+0.411*ripples+0.391*glow);
        col+=MA_GOLD*shine*(0.419+glow);
    }
    let shore=pin(delta+0.011,0.057)*pin(x,0.63);
    // No blending on this depth pass. The spare channel can carry
    // the water displacement through the resolve to the final mirror.
    var ripple=0.;
    if h< -0.947 {ripple=sampleHistory(u.x,13.+77.*(-h-0.947));}
    return vec4f(col*(1.-0.89*shore)+MA_INK+MA_GOLD*pin(river,0.009)*0.37,ripple);
}

// Reflect the finished balance, with its actual moving cords, on
// the open water below the pedestal. The farther from the shore,
// the older the note that breaks the reflection into ripples.
fn maRiver(uv:vec2f,water:vec3f)->vec3f {
    let lens=maLens();
    let below=(2.*uv.y-1.)*lens.y-lens.z-0.947;
    let pool=1.-smoothstep(0.971,1.47,s.view.x/s.view.y);
    if below<=0. || pool==0. {return water;}
    let t=s.special.y;
    let note=textureSampleLevel(ink,linearClamp,uv,0.).a;
    let p=vec2f((uv.x-0.5)*lens.x,below);
    let wind=0.79*sin(3.3*p.x+7.7*p.y+2.37*t)+0.63*sin(211.*p.y-1.41*t);
    let wave=sin(3.13*p.x+313.*p.y+1.91*t+wind);
    let glint=0.5+0.5*sin(1.17*p.x+173.*p.y-2.37*t+3.7*wind);
    let scatter=vec2f(0.5*wave,glint-0.5);
    let mirror=uv-vec2f(0.,1.131*below/lens.y);
    let offset=scatter*(0.071+0.191*note)/lens.xy;
    let reflection=textureSampleLevel(ink,linearClamp,mirror+offset,0.).rgb;
    let sheen=mix(vec3f(0.53,0.47,0.63),vec3f(0.19,0.51,0.57),maSunrise());
    let intensity=(0.19+0.83*glint+0.391*note)*pin(below-0.73,1.13);
    let edge=smoothstep(0.,0.157,below)*(1.-smoothstep(2.07,2.63,below));
    return water+pool*edge*reflection*sheen*intensity;
}
