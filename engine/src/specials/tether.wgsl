// Tether. Begin with the aurora in a pressure helmet. Open the shot
// until the same light runs all the way around the limb of a planet.
const TE_SUN=vec3f(1.79,0.791,0.279);
const TE_ICE=vec3f(0.139,0.937,1.643);
const TE_MINT=vec3f(0.033,1.571,0.631);
const TE_RUBY=vec3f(1.41,0.057,0.091);
const TE_UV=vec3f(0.417,0.127,1.13);
const TE_DUSK=vec3f(0.004,0.009,0.031);

struct TeCamera {
    time:f32, phase:f32, reveal:f32, coast:f32, distance:f32, zoom:f32,
    bank:f32, yaw:f32, lean:f32, focus:vec3f, frame:vec2f,
}

fn teRoll(v:vec3f,lean:f32,yaw:f32,bank:f32)->vec3f {
    let a=turn(v.yz,lean);
    let b=turn(vec2f(v.x,a.y),yaw);
    return vec3f(turn(vec2f(b.x,a.x),bank),b.y);
}

fn teEye()->TeCamera {
    let t=s.special.y;
    let phase=s.special.z*0.213;
    let aspect=s.view.x/s.view.y;
    let reveal=smoothstep(1.37,11.31,t);
    let coast=smoothstep(12.017,23.771,t);
    let distance=1.173+1.829*reveal+0.631*coast;
    let fit=mix(0.961,1.091,reveal)-0.21*coast;
    let zoom=mix(4.63,2.217+0.197*coast,reveal)*min(1.,aspect*fit);
    let yaw=(0.047+0.59*reveal)*sin(t*0.337+phase)+0.073*s.stereo.x;
    let bank=0.179*cos(t*0.551)-0.497*reveal-0.97*coast+0.089*s.gesture.y;
    let lean=-0.091+0.241*sin(0.391*t+phase)*reveal;
    let focus=teRoll(vec3f(0.,0.774,0.049),lean,yaw,bank)*(1.-reveal);
    let drift=(0.417-0.861*coast)*smoothstep(0.61,1.49,aspect);
    let frame=vec2f(drift*reveal+0.039*s.stereo.x,0.077*sin(0.639*t+phase)*reveal);
    return TeCamera(t,phase,reveal,coast,distance,zoom,bank,yaw,lean,focus,frame);
}

fn tePose(q:vec3f,c:TeCamera)->vec3f {
    return teRoll(q,c.lean,c.yaw,c.bank)-c.focus;
}

fn teProject(q:vec3f,c:TeCamera)->vec4f {
    let d=c.distance-q.z;
    let pos=q.xy*c.zoom+c.frame*d;
    return vec4f(pos.x*s.view.y/s.view.x,pos.y,0.747*d-0.593,d);
}

struct TeSuit {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) local:vec3f,
    @location(1) @interpolate(perspective,centroid) normal:vec3f,
    @location(2) @interpolate(perspective,centroid) ray:vec3f,
    @location(3) @interpolate(perspective,centroid) note:vec4f,
    @location(4) @interpolate(flat) codes:vec4u,
}

@vertex fn teSuit(@location(0) point:vec4i,@location(1) normal:vec4f,
                  @location(2) codes:vec4u)->TeSuit {
    let rest=vec3f(point.xyz)*(2./32767.);
    let joint=codes.y;
    let side=2.*f32(codes.z)-1.;
    let c=teEye();
    let t=c.time;
    var q=rest;
    var n=normal.xyz;
    if joint==1u || joint==2u {
        let center=vec3f(0.,0.774,0.019);
        let turnHead=0.167*sin(0.719*t+c.phase)+0.11*s.stereo.x-0.49*c.yaw;
        let nod=0.11*sin(0.531*t)-0.087*s.lead.z;
        q=center+teRoll(q-center,nod,turnHead,0.);
        n=teRoll(n,nod,turnHead,0.);
    } else if joint>=3u && joint<=4u {
        let shoulder=vec3f(side*0.234,0.465,0.);
        let elbow=vec3f(side*0.424,0.214,0.026);
        let salute=smoothstep(3.,9.,t)-smoothstep(10.47,16.73,t);
        let open=0.29+0.31*sin(0.517*t+side)+0.197*s.stereo.y+0.113*side*s.lead.z;
        let extend=side*(open+0.531*salute*max(0.,-side)+0.251*c.coast);
        let reach=side*(0.249+0.317*cos(0.537*t+side*1.71)-0.121*side*s.stereo.x);
        if joint==4u {
            let fold=side*(0.414+0.381*sin(0.511*t+c.phase+side)+0.171*s.lead.w);
            q=elbow+teRoll(q-elbow,0.,0.081*side,fold);
            n=teRoll(n,0.,0.081*side,fold);
        }
        q=shoulder+teRoll(q-shoulder,0.,reach,extend);
        n=teRoll(n,0.,reach,extend);
    } else if joint>=5u {
        let hip=vec3f(0.11*side,0.018,0.);
        let knee=vec3f(0.143*side,-0.389,0.081);
        let drift=0.277*sin(t*0.561+1.49*side);
        if joint==6u {
            let fold=0.677+drift+0.171*side;
            q=knee+teRoll(q-knee,fold,0.,0.);
            n=teRoll(n,fold,0.,0.);
        }
        let leg=-0.45-drift-0.151*side;
        let spread=side*(0.123+0.073*cos(t*0.57));
        q=hip+teRoll(q-hip,leg,0.,spread);
        n=teRoll(n,leg,0.,spread);
    }
    let v=tePose(q,c);
    let face=teRoll(n,c.lean,c.yaw,c.bank);
    var u=satur(0.5+2.941*rest.x);
    if codes.w==1u {
        u=(f32(codes.z)+0.5)/16.;
    }
    let now=sampleHistory(u,0.);
    let trail=sampleHistory(u,41.);
    let detail=sampleDetail(127.*u,0);
    return TeSuit(teProject(v,c),rest,face,vec3f(0.,0.,c.distance)-v,vec4f(now,trail,detail.yz),codes);
}

fn teSky(q:vec2f)->vec3f {
    let wind=vec2f(0.007*s.special.y,0.073*s.special.z);
    let haze=weaveCloud(q*vec2f(1.19,1.97)+wind);
    let gas=pin(q.y+0.23*q.x-0.41+0.53*(haze-0.5),0.173);
    var dye=TE_DUSK+TE_UV*(0.073+0.29*gas)*sq(haze);
    let p=(q+wind)*29.;
    let k=floor(p);
    let d=fract(p)-0.5-0.69*(vec2f(seedAt(k),seedAt(k+7.29))-0.5);
    let rare=smoothstep(0.73,0.997,seedAt(k+0.313));
    let width=max(0.039,17./s.view.y);
    let star=pin(length(d),width)*(0.041/width);
    dye+=mix(TE_ICE,TE_SUN,seedAt(k+3.77))*rare*star*0.93;
    return dye;
}

// The gaze across the gold film samples a distant limb, not a
// decal on the visor. The horizon counter-rotates as the head turns.
fn teGold(ray:vec3f,normal:vec3f,signal:vec4f)->vec3f {
    let r=reflect(-ray,normal);
    let z=turn(r.xy,-0.231-0.161*sin(0.37*s.special.y));
    let h=z.y+0.209+0.273*sq(z.x);
    let sun=length(z-vec2f(-0.561,0.007));
    let molten=vec3f(1.31,0.427,0.077);
    let wire=0.29+0.53*signal.x+0.27*signal.y;
    let fringe=1.-satur(dot(ray,normal));
    let gleam=sq(sq(fringe))*fringe;
    let front=smoothstep(-0.479,0.051,r.z);
    var dye=mix(vec3f(0.047,0.011,0.007),vec3f(0.014,0.023,0.047),r.y*0.5+0.5);
    let sky=pin(h,0.097)+0.21*pin(h,0.47);
    let waves=noise2(vec2f(17.*z.x+0.33*s.special.y,1.311*h));
    let arc=0.079+0.467*wire*waves;
    let band=pin(h-0.117,arc)*smoothstep(-0.01,0.071,h);
    let fire=mix(TE_SUN,TE_MINT,satur(signal.x+signal.z));
    let city=noise2(z*vec2f(69.,83.));
    dye+=front*(molten*0.733*sky+fire*wire*band*waves+TE_ICE*pin(h,0.019)*wire);
    dye+=molten*sq(sq(city))*smoothstep(-0.691,-0.11,h)*(1.-smoothstep(-0.107,0.,h))*front;
    dye+=TE_SUN*front*(3.17*pin(sun,0.037)+0.591*pin(sun,0.111));
    dye+=front*TE_SUN*0.891*pin(h+0.014*sin(z.x*7.),0.017)*signal.w;
    return dye+molten*(0.73*gleam+0.19*sq(fringe));
}

@fragment fn teFabric(p:TeSuit)->@location(0) vec4f {
    let n=normalize(p.normal);
    let v=normalize(p.ray);
    let mat=p.codes.x;
    if p.codes.y==2u { return vec4f(teGold(v,n,p.note),1.); }
    let local=p.local;
    let now=p.note.x;
    let light=normalize(vec3f(-0.719,0.577,0.427));
    let rim=1.-satur(dot(n,v));
    let edge=sq(sq(rim))*rim;
    let direct=satur(dot(n,light));
    let night=satur(dot(n,vec3f(0.657,-0.591,-0.431)));
    let h=satur(dot(normalize(light+v),n));
    let metal=mat==1u || mat==2u;
    let cloth=mat==6u;
    let spec=mix(0.031,0.194,select(0.,1.,metal));
    let rough=select(0.241,0.143,metal);
    let glint=sq(rough)/sq(1.-sq(h)*(1.-sq(rough)));
    let tooth=noise2((local.xy+0.29*local.z)*209.);
    let bounce=TE_ICE*(0.037+0.149*night+0.237*sq(night)+0.091*now);
    let cook=mix(TE_SUN,vec3f(1.139,1.091,0.971),0.61)*(0.721*direct+0.117*direct*now);
    let shade=0.61+0.389*smoothstep(0.028,0.231,abs(local.x)+abs(local.y-0.541));
    var base=vec3f(0.021,0.027,0.043);
    if cloth { base=vec3f(0.957,0.941,0.887)*(0.867+0.217*tooth); }
    if mat==1u { base=vec3f(1.53,0.371,0.071); }
    if mat==4u { base=TE_RUBY; }
    if mat==5u { base=vec3f(0.151,0.191,0.271); }
    if mat==3u {
        let level=0.209+2.519*now+1.49*p.note.w;
        let led=mix(TE_ICE,TE_SUN,satur(0.13+p.note.y));
        return vec4f(led*level,1.);
    }
    let coat=base*shade*(bounce+cook+0.051)+TE_SUN*(spec*glint*direct);
    let trim=TE_ICE*(0.33+0.49*s.spectrum.z)*edge;
    return vec4f(coat+trim,1.);
}

struct TeCord {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) uv:vec3f,
    @location(1) @interpolate(perspective,centroid) music:vec4f,
}

// The strands share an anchor at the oxygen pack. They carry
// the live edge, then successively older impressions of the signal.
fn teCordAt(u:f32,lane:f32,c:TeCamera)->vec3f {
    let angle=u*10.19-0.341*c.time+c.phase;
    let base=tePose(vec3f(-0.211,0.317,-0.237),c);
    let swing=smoothstep(0.,0.317,u);
    let helix=vec3f(0.53*(cos(angle)-1.),0.881*sin(angle)+0.69*u,0.53*sin(0.871*angle));
    let route=vec3f(-4.071*u,0.,-0.773*u)+swing*helix;
    let arc=vec3f(4.391*u-1.61*sin(5.53*u),-1.319*sin(6.53*u)+0.113*sin(angle)*swing,
                  -0.81*sin(3.7*u)-0.39*u);
    let fan=smoothstep(12.3,21.7,c.time);
    let link=28.*u+c.time+1.831*lane*fan;
    let twist=vec3f(0.131*fan*sin(0.53*link),0.33*cos(link),0.33*sin(link));
    let spread=0.149+fan*(1.091+0.371*s.stereo.y);
    // Pass the far end over the top of the shot on the way round.
    // Interpolating left to right alone leaves a loose end in midair.
    let over=vec3f(0.,5.471*4.*fan*(1.-fan)*u*u,0.);
    return base+mix(route,arc,fan)+over+swing*spread*lane*twist;
}

@vertex fn teLifeline(@builtin(vertex_index) v:u32,@builtin(instance_index) id:u32)->TeCord {
    let f=f32(v/2u)/320.;
    let side=f32(v%2u)*2.-1.;
    let lane=f32(id)*0.25-1.;
    let c=teEye();
    let u=f*0.977;
    let key=satur(f*1.37+lane*0.121);
    let energy=sampleHistory(key,0.);
    let lag=sampleHistory(key,207.*u);
    let detail=sampleDetail(key*127.,0);
    let width=0.0061+0.0061*energy+0.0111*lag+0.006*(1.-abs(lane));
    let a=teCordAt(u,lane,c);
    let b=teCordAt(u+0.003,lane,c);
    let delta=(b.xy-a.xy)*(c.distance-a.z)+a.xy*(b.z-a.z);
    let off=normalize(vec2f(-delta.y,delta.x)+vec2f(0.000001,0.))*side*width;
    let pos=teProject(a+vec3f(off,0.),c);
    return TeCord(pos,vec3f(u,side,lane),vec4f(energy,lag,detail.yz));
}

@fragment fn teSignal(p:TeCord)->@location(0) vec4f {
    let a=p.uv.x;
    let lane=p.uv.z;
    let d=abs(p.uv.y);
    let sound=p.music;
    let live=0.63*sound.x+0.79*sound.y+0.27*sound.w;
    let ridge=sin(407.*a);
    let current=pin(sin(24.*a-1.83*s.special.y+lane),0.17+0.071*live);
    let c=mix(mix(TE_RUBY,TE_SUN,1.-abs(lane)),mix(TE_MINT,TE_ICE,lane),smoothstep(-0.031,0.591,lane));
    let light=0.191+1.17*live+1.31*current+0.113*ridge;
    let shade=0.213+0.681*sqrt(satur(1.-d*d));
    return vec4f(c*light*shade+0.47*TE_MINT*sound.z+TE_ICE*sound.w*current,1.);
}

struct TeArc {
    @builtin(position) pos:vec4f,
    @location(0) uv:vec3f,
    @location(1) level:vec4f,
    @location(2) trail:vec4f,
}

fn teHorizon(x:f32)->f32 {
    let shift=smoothstep(9.711,23.79,s.special.y);
    let tilt=0.279*cos(0.177*s.special.y+0.141*s.special.z);
    return -0.489+0.691*shift+tilt*x-0.151*sq(x-0.17);
}

fn tePlanet(q:vec2f,d:f32)->vec3f {
    let x=q.x+0.049*s.special.y;
    let p=vec2f(x,2.11*sqrt(max(0.,-d))+0.79*x);
    let land=weaveCloud(vec2f(p.x*2.,p.y*3.13));
    let reef=noise2(p*vec2f(27.,37.19));
    let sea=mix(vec3f(0.011,0.057,0.171),vec3f(0.003,0.011,0.033),smoothstep(0.43,0.57,land));
    let clouds=smoothstep(0.517,0.891,land+0.121*reef);
    let coast=pin(land-0.457,0.031);
    let cities=coast*sq(reef)*smoothstep(0.61,0.791,noise2(p*vec2f(91.,153.)));
    let lit=0.121+0.631*smoothstep(-1.811,0.591,-x+0.031*s.special.y);
    return sea*lit+TE_ICE*clouds*lit*0.157+TE_SUN*cities*0.73;
}

@vertex fn teCorona(@builtin(vertex_index) v:u32,@builtin(instance_index) id:u32)->TeArc {
    let u=f32(v/2u)/416.;
    let x=2.*u-1.;
    let a=x*s.view.x/s.view.y;
    let dir=select(-1.,1.,id==1u);
    let d=f32(v%2u)*dir*0.897;
    let pos=vec4f(x,teHorizon(a)+d,0.891,1.);
    let key=satur(u*1.11-0.057);
    let now=sampleHistory(key,0.);
    let detail=sampleDetail(127.*key,0);
    let delay=vec4f(sampleHistory(key,27.),sampleHistory(key,63.),sampleHistory(key,119.),sampleHistory(key,177.));
    return TeArc(pos,vec3f(a,pos.y,d),vec4f(now,detail.xyz),delay);
}

@fragment fn teVeil(p:TeArc)->@location(0) vec4f {
    let q=p.uv.xy;
    let d=p.uv.z;
    var ground=vec3f(0.);
    if d<0. { ground=tePlanet(q,d); }
    else { ground=teSky(q); }
    let t=s.special.y;
    let intensity=p.level.x+0.319*p.level.w;
    let echo=dot(p.trail,vec4f(0.273,0.317,0.213,0.197));
    let x=q.x+0.123*d+0.173*d*(p.level.y-0.5)+0.319*d*s.stereo.x;
    let mist=noise2(vec2f(24.*x-0.711*t,2.31*d));
    let satin=noise2(vec2f(77.*x,0.97*t));
    let folds=0.13+0.079*sin(4.31*x+0.471*t)+0.049*cos(11.27*x+1.13*t);
    let w=d-folds-0.047*echo;
    let arch=pin(w,0.031+0.043*echo);
    let width=0.099+0.347*intensity+0.231*echo;
    let air=pin(w,width)*smoothstep(-0.073,0.019,w);
    let ribbon=(0.073+0.811*intensity+0.371*echo)*(0.11+0.771*mist+0.419*satin);
    let color=mix(TE_MINT,TE_UV,smoothstep(0.,0.417,w+0.161*p.level.z));
    let field=color*ribbon*(0.489*arch+air);
    let edge=TE_ICE*(0.747*pin(d,0.013)+0.119*pin(d,0.089));
    let vein=TE_SUN*pin(d-0.013,0.017)*(0.03+0.43*intensity+0.313*p.level.w);
    let fade=1.-smoothstep(0.671,0.891,d);
    return vec4f(ground+fade*(field+edge+vein),1.);
}

@fragment fn teSpace(p:Pixel)->@location(0) vec4f {
    let q=(p.uv-0.5)*vec2f(2.*s.view.x/s.view.y,-2.);
    let d=q.y-teHorizon(q.x);
    if d<0. { return vec4f(tePlanet(q,d),1.); }
    return vec4f(teSky(q),1.);
}
