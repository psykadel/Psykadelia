// Simulcast. A stereo trace on a single tube. Pull back to thirty-five
// receivers in a concave wall, each tuned to a narrow band. Eventually
// every screen becomes part of one continuous picture.
const TV_HOT=vec3f(1.337,1.619,1.013);
const TV_TEAL=vec3f(0.047,1.441,1.073);
const TV_BLUE=vec3f(0.059,0.253,1.913);
const TV_FIRE=vec3f(1.719,0.177,0.047);
const TV_PINK=vec3f(1.473,0.031,0.79);
const TV_GOLD=vec3f(1.671,0.749,0.079);

fn tvPull(t:f32)->f32 {
    return smoothstep(2.97,10.731,t)*(1.-smoothstep(18.93,24.91,t));
}

fn tvJoin(t:f32)->f32 {
    return smoothstep(12.13,16.53,t)*(1.-smoothstep(19.97,23.19,t));
}

fn tvTune(f:f32)->vec3f {
    let angle=f*TAU+0.47;
    let phase=0.5+0.5*cos(angle+vec3f(0.,4.19,2.09));
    return 0.047+phase*phase*1.53;
}

struct Receiver {
    @builtin(position) pos:vec4f,
    @location(0) local:vec3f,
    @location(1) point:vec3f,
    @location(2) normal:vec3f,
    @location(3) @interpolate(flat) info:vec4u,
    @location(4) @interpolate(flat) grid:vec4f,
    @location(5) @interpolate(flat) sound:vec4f,
    @location(6) @interpolate(flat) camera:vec4f,
}

fn tvOrient(p:vec3f,a:vec3f)->vec3f {
    let x=turn(p.xz,a.x);
    let y=turn(vec2f(p.y,x.y),a.y);
    return vec3f(turn(vec2f(x.x,y.x),a.z),y.y);
}

@vertex fn simulcastSet(@location(0) point:vec4i,@location(1) normal:vec4f,
                        @location(2) info:vec4u,@builtin(instance_index) i:u32)->Receiver {
    let t=s.special.y;
    let aspect=s.view.x/s.view.y;
    let cols=select(5u,7u,aspect>1.19);
    let rows=35u/cols;
    let dims=vec2f(f32(cols),f32(rows));
    let x=i%cols;
    let y=i/cols;
    let cell=vec2f(f32(x),f32(y))-0.5*(dims-1.);
    let key=(f32(x*rows+y)+0.5)/35.;
    let air=sampleDetail(key*127.,0);
    let live=sampleHistory(key,0.);
    let past=sampleHistory(key,9.+13.*f32(y));
    let pull=tvPull(t);
    let id=s.special.z*0.237;
    let yaw=cell.x*0.139;
    let sound=vec4f(live,past,air.x*2.-1.,air.z);
    let q=vec3f(point.xyz)*(2./32767.);
    var p=q;
    var n=normal.xyz;
    if info.y==6u {
        let center=vec2f(0.793,0.421-0.267*f32(info.z));
        let angle=0.311*t+key*5.11+1.741*select(live,past,info.z==1u);
        p=vec3f(center+turn(q.xy-center,angle),q.z);
        n=vec3f(turn(n.xy,angle),n.z);
    }
    // As the channels lock, the curved glass lifts clear of the controls
    // and widens. Leave narrow black seams and a small gap at the corners.
    let join=tvJoin(t);
    if info.y==4u {
        let tile=(q.xy+vec2f(0.137,0.))/vec2f(0.731,0.551);
        p=mix(q,vec3f(tile*vec2f(1.021,0.733),0.719+0.31*(q.z-0.503)),join);
    }
    let bow=vec3f(15.69*sin(yaw),1.497*cell.y,15.69*(1.-cos(yaw)));
    let step=vec3f(2.19*cell.x,bow.y,0.);
    let center=mix(step,bow,pull);
    let tilt=vec3f(yaw*pull,0.,0.);
    let echo=pull*(1.-0.93*join)*(0.239*live+0.261*air.z+0.133*past);
    let place=center+tvOrient(p+vec3f(0.,0.,echo),tilt);
    let open=smoothstep(0.,3.63,t);
    let pan=sin(0.371*t+id);
    let motion=0.5+0.5*cos(0.517*t+id);
    let dolly=0.071+0.031*motion;
    let h=1.73;
    let close=0.603+h*max(0.617,0.899/aspect)+0.313*open;
    let distance=mix(close,1.391+h*max(dims.x*1.247/aspect,dims.y*0.933)-0.391*join,pull);
    let offset=vec3f(mix(-0.137,pan*(0.513-0.317*join),pull),0.39*pull*cos(t*0.37),0.);
    let angle=vec3f(pan*dolly,0.151*sin(0.443*t+id),0.091*pan)*(1.-0.413*join);
    let world=tvOrient(place-offset,angle);
    let z=distance-world.z;
    let clip=vec4f(h*world.xy/vec2f(aspect,1.),z-0.331,z);
    let lens=vec4f(distance,live*air.y,key,f32(i));
    let nn=tvOrient(tvOrient(n,tilt),angle);
    return Receiver(clip,q,world,nn,info,vec4f(cell,dims),sound,lens);
}

// A pair of synchronized traces. Estimate the transverse thickness
// of each beam using samples on either side of the current sweep.
fn tvWave(x:f32)->vec2f {
    let i=u32(clamp(x,1.,253.));
    let a=bands.waveform[i-1u]+bands.waveform[i+1u];
    let b=bands.waveform[i]+bands.waveform[i+2u];
    return mix(0.5*bands.waveform[i]+0.25*a,0.5*bands.waveform[i+1u]+0.25*b,fract(x));
}

fn tvTrace(uv:vec2f,px:f32)->vec3f {
    let sweep=uv.x*119.+127.;
    let signal=tvWave(sweep);
    let slope=abs(tvWave(sweep+1.)-tvWave(sweep-1.));
    let distance=abs(vec2f(uv.y)-vec2f(0.297,-0.297)-signal*0.391);
    let width=vec2f(0.017+0.37*px)+min(vec2f(0.071),slope*0.073);
    let d=distance/width;
    let line=1./(1.+d*d);
    let light=TV_TEAL*line.x+TV_GOLD*line.y;
    let chart=abs(fract(uv*vec2f(6.,4.))-0.5);
    let grid=pin(min(chart.x,chart.y),0.023);
    let axes=pin(uv.y,0.007)+pin(uv.x,0.007);
    let ink=TV_TEAL*(0.017+0.059*grid+0.109*axes);
    return ink+2.73*light+TV_HOT*0.41*(line.x*line.x+line.y*line.y);
}

fn tvPlanet(uv:vec2f,p:Receiver,px:f32)->vec3f {
    let t=s.special.y;
    let freq=p.camera.z;
    let id=p.camera.w;
    let k=p.sound;
    let x=uv.x*1.31+0.13*k.z;
    let y=uv.y;
    let radius=length(vec2f(x,y));
    let theta=atan2(y,x+0.00001);
    let shape=3.+(id%5.);
    let a=theta*shape+0.713*t+id;
    let spin=sin(theta*3.-0.9*t-freq*7.);
    let r=0.419+0.153*cos(a)+0.119*spin+0.313*k.x;
    let fringe=0.047*s.stereo.y+0.041*p.camera.y;
    let tube=(radius-r+vec3f(-fringe,0.,fringe))/(0.037+0.41*px);
    let ring=1./(1.+tube*tube);
    let pearl=pin(radius-0.5*r-k.y*0.141,0.059);
    let wisp=pin(radius-1.27*r-0.13*k.y,0.019+0.29*px);
    let pulse=0.5+0.5*cos(13.*radius+3.11*spin-1.71*t);
    let glow=0.57+0.97*sqrt(k.x)+0.513*k.w;
    let dye=tvTune(freq*0.73+id*0.219+0.037*t);
    let core=tvTune(0.593+freq*0.73+id*0.219+0.037*t);
    return glow*(dye*(0.093*pulse+ring+0.47*wisp)+core*(0.63+k.y)*pearl);
}

fn tvUnion(uv:vec2f,p:Receiver)->vec3f {
    let t=s.special.y;
    let cell=p.grid.xy+mix(vec2f(0.333,0.37),vec2f(0.49),tvJoin(t))*uv;
    let q=2.*cell/p.grid.zw;
    let theta=atan2(q.y,q.x+0.00001);
    let radius=length(q);
    let key=satur(0.5+0.5*q.x);
    let energy=sampleHistory(key,0.);
    let past=sampleHistory(key,abs(117.*q.y));
    let bend=1.51*log(0.119+radius)+0.031*sin(theta*4.+2.07*t)-energy*0.191;
    let spiral=theta-bend+0.57*t+0.053*sin(t)+0.071*p.sound.z;
    // Converge all three phosphors for mono. As the channels
    // separate, the red and blue beams straddle the green trace.
    let split=(0.271*s.stereo.y+0.419*p.camera.y)*min(1.,0.417+radius);
    let wave=cos(spiral*3.+vec3f(-split,0.,split));
    let flame=smoothstep(vec3f(-0.191),vec3f(0.619),wave);
    let d=(wave-0.493)/0.217;
    let e=(wave+0.427+0.39*past)/0.231;
    let arc=1./(1.+d*d);
    let tip=1./(1.+e*e);
    let glow=pin(radius-0.433,0.83);
    let dye=tvTune(spiral/TAU+0.31*radius-t*0.097);
    let fire=dye*(flame*(1.13+1.719*energy)+0.731*tip)+TV_HOT*arc*(0.433+past);
    let hit=1.+0.37*p.sound.w+0.13*p.sound.x;
    return hit*glow*(0.071*dye+fire)*smoothstep(0.061,0.169,radius);
}

fn tvTube(p:Receiver,px:f32,r:vec3f)->vec3f {
    let t=s.special.y;
    let center=all(p.grid.xy==vec2f(0.));
    let q=(p.local.xy+vec2f(0.137,0.))/vec2f(0.733,0.553);
    let turnOn=smoothstep(0.211,1.417,t);
    let shut=1.-smoothstep(23.73,25.93,t);
    let lamp=turnOn*shut;
    let boot=0.011+0.987*lamp;
    let united=smoothstep(11.91,16.77,t)*(1.-smoothstep(20.19,23.53,t));
    let split=smoothstep(4.81,7.67,t)*(1.-smoothstep(21.07,23.61,t));
    let exposed=1.-smoothstep(boot,boot+0.13,abs(q.y));
    let power=smoothstep(3.61,6.31,t-0.317*length(p.grid.xy));
    let ribs=1.-smoothstep(0.0037,0.0077,px);
    let scan=1.-smoothstep(0.0053,0.0113,px);
    // The grille disappears before the scan lines. Once both are
    // gone, a joined screen only needs the shared coordinates q.
    var uv=vec2f(0.);
    if united<1. || scan>0. {
        let slide=sin(q.y*31.+t*19.83)*p.sound.w*0.023;
        let lens=1.+0.109*dot(q,q);
        uv=vec2f(q.x+slide,q.y/boot)*lens;
    }
    var paint=vec3f(0.);
    if united<1. {
        if center {
            if split>0. {paint=tvPlanet(uv,p,px);}
            if split<1. {paint=mix(tvTrace(uv,px),paint,split);}
        } else if power>0. {
            paint=tvPlanet(uv,p,px)*power;
        }
    }
    if united>0. {paint=mix(paint,tvUnion(q,p),united);}
    // Blend the aperture grille away before its pitch drops below
    // two pixels. Do the same for the scanning electron beam.
    if ribs>0. {paint*=1.+ribs*0.241*cos(uv.x*379.+vec3f(0.,2.09,4.19));}
    if scan>0. {paint*=1.+0.219*scan*sin(uv.y*241.);}
    let mask=1.-(0.39-0.31*tvJoin(t))*dot(q,q);
    let bloom=pin(r.y-0.531,0.113)*pin(r.x+0.557,0.581);
    let spec=TV_BLUE*(0.029+0.117*bloom)+TV_HOT*0.271*bloom;
    let beam=TV_TEAL*(1.-lamp)*pin(q.y,0.021);
    return spec+exposed*mask*(paint+beam);
}

@fragment fn simulcastSignal(p:Receiver)->@location(0) vec4f {
    let eye=normalize(vec3f(0.,0.,p.camera.x)-p.point);
    let normal=normalize(p.normal);
    let r=reflect(-eye,normal);
    let px=max(fwidth(p.local.x),fwidth(p.local.y))*1.81;
    let kind=p.info.y;
    if kind==4u {return vec4f(tvTube(p,px,r),1.);}
    let t=s.special.y;
    let lamp=tvTune(p.camera.z+0.037*t);
    let sun=satur(dot(normal,normalize(vec3f(-0.391,0.537,0.721))));
    let fres=sq(1.-satur(dot(eye,normal)));
    let top=pin(r.y-0.617,0.133);
    let key=pin(r.x+0.317*r.y-0.617,0.097);
    let cold=TV_BLUE*(top+fres*0.51);
    let rim=TV_PINK*pin(r.x+0.733,0.291);
    let reflection=0.617*cold+0.43*rim+TV_HOT*(key*0.57+top*0.29);
    var body=vec3f(0.047,0.04,0.051);
    var spec=0.317;
    if kind==1u {
        let grain=noise2(vec2f(p.local.x*4.71,91.*(p.local.y+0.33*p.local.z)));
        body=vec3f(0.613,0.097,0.033)*(0.43+0.79*grain);
    }
    if kind==2u && p.info.x>0u {
        body=select(vec3f(0.691,0.531,0.317),vec3f(0.419,0.491,0.61),p.info.x==6u);
        spec=1.311;
    }
    if kind==5u {
        let plate=0.39+0.287*cos(319.*p.local.x);
        body=vec3f(0.413,0.439,0.551)*plate;
        if p.local.y<0. && p.local.y> -0.441 {
            let g=sin(149.*p.local.y);
            body*=0.231+0.619*smoothstep(0.,0.391,g);
        }
    }
    if kind==6u {
        let center=vec2f(0.793,0.421-0.267*f32(p.info.z));
        let v=p.local.xy-center;
        let edge=pin(length(v)-0.099,0.0071);
        body+=edge*0.317;
        spec=0.731;
        if p.info.x==6u {body=TV_HOT;}
    }
    if kind==7u {
        let lane=p.info.z;
        body=tvTune(0.57*f32(lane))*(0.129+2.07*s.kit[lane]);
    }
    let glow=lamp*p.sound.x*0.261*pin(p.local.y,0.331);
    let lit=body*(0.191+0.69*sun)+reflection*spec+glow;
    return vec4f(lit*(1.-0.91*tvJoin(t)),1.);
}

@fragment fn simulcastRoom(p:Pixel)->@location(0) vec4f {
    let q=p.uv*2.-1.;
    let glow=pin(q.y,0.613);
    let haze=weaveCloud(2.31*q+vec2f(0.,s.special.y*0.071));
    let light=mix(TV_BLUE,TV_PINK,satur(0.5+0.5*q.x));
    return vec4f(light*haze*(0.039+0.171*glow),1.);
}
