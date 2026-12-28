// Enfilade. The floor climbs and the bays contract toward the
// vanishing point. The hinges move together to form a single binding.
const EN_INK=vec3f(0.011,0.017,0.063);
const EN_RED=vec3f(0.61,0.013,0.053);
const EN_GREEN=vec3f(0.013,0.379,0.313);
const EN_HOT=vec3f(1.771,0.791,0.177);
const EN_GOLD=vec3f(0.817,0.391,0.071);
const EN_WHITE=vec3f(1.571,1.391,0.933);
const EN_LAKE=vec3f(0.017,0.571,1.339);
const EN_PINK=vec3f(1.53,0.019,0.341);

struct EnCamera {
    t:f32, spin:f32, x:f32, y:f32, z:f32, focal:f32,
    tilt:f32, yaw:f32, roll:f32, fold:f32,
}

fn enCamera()->EnCamera {
    let t=s.special.y;
    let phase=0.193*s.special.z;
    let track=smoothstep(1.371,10.817,t);
    let retreat=smoothstep(10.171,16.793,t);
    let fold=smoothstep(13.1,20.731,t);
    let tilt=mix(-0.091,-0.571,fold);
    let roll=0.061*sin(phase+0.731*t)+fold*0.083;
    let yaw=fold*(0.311*sin(0.47*t+phase));
    let z=mix(2.237-5.913*track,3.531-0.331*fold,retreat);
    let x=0.149*sin(t*0.737+phase)*(1.-fold);
    let y=0.107*sin(t*0.627)-0.177*track+0.199*fold;
    let focal=(1.691+0.037*fold)*min(1.,0.891*s.view.x/s.view.y);
    return EnCamera(t,phase,x,y,z,focal,tilt,yaw,roll,fold);
}

fn enTurn(q:vec3f,c:EnCamera)->vec3f {
    let v=turn(q.xz,c.yaw);
    let h=turn(vec2f(q.y,v.y),c.tilt);
    return vec3f(turn(vec2f(v.x,h.x),c.roll),h.y);
}

fn enPoint(q:vec3f,c:EnCamera)->vec3f {
    return enTurn(q,c)-vec3f(c.x,c.y,c.z);
}

fn enClip(p:vec3f,c:EnCamera)->vec4f {
    let depth=-p.z;
    return vec4f(p.xy*vec2f(s.view.y/s.view.x,1.)*c.focal,depth-0.071,depth);
}

fn enScale(index:f32)->f32 {
    return 1.-0.0271*index;
}

fn enRange(index:f32)->f32 {
    return -1.651*index*(1.-0.0137*index);
}

fn enDye(f:f32)->vec3f {
    let r=mix(EN_PINK,EN_HOT,smoothstep(0.091,0.531,f));
    let b=mix(EN_LAKE,vec3f(0.373,0.117,1.61),smoothstep(0.679,0.951,f));
    return mix(r,b,smoothstep(0.393,0.671,f));
}

struct EnLeaf {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) point:vec3f,
    @location(1) @interpolate(perspective,centroid) normal:vec3f,
    @location(2) @interpolate(perspective,centroid) bind:vec3f,
    @location(3) @interpolate(flat) ids:vec4u,
    @location(4) @interpolate(perspective,centroid) heat:vec4f,
    @location(5) @interpolate(flat) tint:vec4f,
}

// Opposite door leaves have opposite winding. Each pass culls
// its inward faces before shading the relief or the printed reverse.
@vertex fn enLeft(@location(0) vertex:vec4i,@location(1) norm:vec4f,
                  @location(2) ids:vec4u,@builtin(instance_index) i:u32)->EnLeaf {
    return enLeaf(vertex,norm,ids,i,-1.);
}

@vertex fn enRight(@location(0) vertex:vec4i,@location(1) norm:vec4f,
                   @location(2) ids:vec4u,@builtin(instance_index) i:u32)->EnLeaf {
    return enLeaf(vertex,norm,ids,i,1.);
}

fn enLeaf(vertex:vec4i,norm:vec4f,ids:vec4u,i:u32,side:f32)->EnLeaf {
    let c=enCamera();
    let q=vec3f(vertex.xyz)*(2./32767.);
    let layer=f32(i);
    let passed=c.fold==0. && enRange(layer)-1.73>c.z;
    let hidden=c.t>20. && i<11u && (ids.y==1u || ids.y==2u);
    if passed || hidden || (ids.y==3u && c.t>16.071) {
        return EnLeaf(vec4f(2.,2.,0.,1.),vec3f(0.),vec3f(0.),q,ids,vec4f(0.),vec4f(0.));
    }
    let n=layer/11.;
    let width=enScale(layer);
    let f=0.5+0.5*side*(0.619-0.321*cos(layer*1.493));
    let now=sampleHistory(f,0.);
    let pulse=sampleDetail(127.*f,0);
    let attack=pulse.z;
    let past=sampleHistory(f,9.*layer);
    let lift=0.61*now+0.41*past;
    let pan=side*(2.*pulse.x-1.);
    let j=i;
    let chord=s.notes[j/4u][j%4u];
    let live=lift*(0.937+0.331*pan)+0.71*attack+0.211*chord;
    let loose=smoothstep(0.971,5.771,c.t-0.397*layer);
    let read=smoothstep(13.147,19.093,c.t-0.071*layer);
    let open=0.061+0.143*lift+(1.231+0.151*live+0.049*side*s.stereo.x)*loose;
    let flutter=sin(3.71*n+1.117*c.t+0.719*side);
    let bound=smoothstep(18.67,22.91,c.t);
    let gather=1.-smoothstep(0.037,0.67,n);
    let leaf=(1.-n)*(1.09+0.137*flutter);
    let breathe=0.173+0.151*s.rhythm.y+0.133*sin(1.073*c.t+side);
    let flat=gather*breathe+0.008*satur(live);
    // Spread the covers with the stereo field. All pages share
    // a spine and keep their order as the book opens and shuts.
    let fan=PI+0.039+mix(leaf,flat,bound)*(1.-0.211*s.stereo.y);
    let angle=mix(open,fan,read);
    let u=q.x+0.561;
    let hinge=mix(1.119,0.009,read);
    let span=mix(width,1.179-0.043*(1.-n),read);
    let depth=mix(enRange(layer),-0.197*n,read);
    var point=vec3f(0.);
    var normal=norm.xyz;
    if ids.y==3u {
        let vanish=1.-smoothstep(13.17,16.071,c.t);
        point=span*(vec3f(side*hinge,0.,0.)+vec3f(-side*u,q.y,q.z)*vanish);
        normal.x*=-side;
    } else {
        let thickness=mix(1.,0.033,read);
        let local=turn(vec2f(u,q.z*thickness),-angle);
        point=span*vec3f(side*(hinge-local.x),q.y,local.y);
        let m=turn(vec2f(norm.x,norm.z/thickness),-angle);
        normal=normalize(vec3f(-side*m.x,normal.y,m.y));
    }
    point.z+=depth;
    let p=enPoint(point,c);
    // A row of carvings catches an attack immediately. Its
    // image repeats deeper in the colonnade with nine ticks of delay.
    let relative=satur(0.511+q.y*0.431);
    let key=0.5+0.5*side*relative;
    let ring=sampleHistory(key,0.);
    let signal=sampleDetail(127.*key,0);
    let trail=sampleHistory(key,9.*layer);
    var light=0.619*ring+0.471*trail+0.731*signal.z;
    if ids.y==1u {
        let note=ids.z;
        light+=1.173*s.notes[note/4u][note%4u];
    }
    let color=enDye(f);
    let heat=vec4f(light,live,signal.y*ring,key);
    return EnLeaf(enClip(p,c),p,enTurn(normal,c),q,ids,heat,vec4f(color,read));
}

// An illuminated chart above a musical stave. Each half opens
// on a different moving source of light. Filter the finer ruling
// as it narrows near the spine and during the folding movement.
fn enPage(q:vec2f,dye:vec3f,voice:f32,px:f32)->vec3f {
    let a=abs(q);
    let boundary=min(0.497-a.x,0.937-a.y);
    let fine=1.-smoothstep(0.011,0.061,px);
    let gold=pin(boundary,0.011)+pin(boundary-0.031,0.003)*fine;
    let border=1.-smoothstep(-px,px,boundary-0.103);
    let tint=mix(EN_WHITE,dye,0.271);
    let sheet=tint*(0.391+0.191*voice);
    let warm=dye.x>dye.z;
    let t=s.special.y;
    let p=q-vec2f(0.,0.427);
    let r=length(p);
    let spoke=atan2(p.y,p.x+0.0001)/TAU;
    let orbit=0.137+0.037*voice;
    let disc=1.-smoothstep(orbit-px,orbit+px,r);
    let phase=0.137+0.031*sin(0.913*t);
    let newMoon=length(p-vec2f(0.061,0.039));
    let crescent=smoothstep(phase-px,phase+px,newMoon);
    let sun=select(crescent,1.,warm);
    let zodiac=spoke*12.+0.031*t;
    let pitch=u32(floor(fract(zodiac/12.)*12.))%12u;
    let note=s.notes[pitch/4u][pitch%4u];
    let spark=sq(sq(cos(zodiac*PI)));
    let ray=pin(r-orbit-0.039,0.027+0.053*note)*spark;
    let halo=pin(r-0.331,0.007)+pin(r-0.353,0.003)*fine;
    let gems=pin(fract(zodiac+0.5)-0.5,0.091)*pin(r-0.299,0.029);
    let night=EN_INK+dye*0.103*(0.71+spark);
    let rays=dye*(halo*0.73+ray*0.513)+EN_WHITE*(disc*sun+gems*(0.43+2.79*note));
    let chart=mix(sheet,night+rays,1.-smoothstep(0.359-px,0.359+px,r));
    let music=vec2f(16.*q.x,4.031*q.y);
    let cell=floor(music);
    let line=fract(music)-0.5;
    let step=seedAt(cell);
    let head=vec2f(line.x,line.y-0.489*(step-0.5));
    let rule=pin(fract(music.y*7.)-0.5,0.119);
    let staff=smoothstep(0.277,0.293,abs(line.y));
    let paper=1.-rule*(1.-staff)*0.493;
    let stroke=pin(head.x+0.123,0.081)*smoothstep(0.021,0.053,head.y);
    let dotInk=1.-smoothstep(0.123,0.243,length(head*vec2f(0.7,4.1)));
    let marks=satur(dotInk+stroke)*(1.-staff)*smoothstep(0.083,0.217,step);
    let lines=mix(sheet*paper,EN_INK+0.617*note*dye,marks);
    let initial=pin(music.y+0.349,0.071);
    let text=mix(chart,lines+initial*EN_GOLD,1.-smoothstep(-0.091,-0.061,q.y));
    let result=mix(mix(sheet,text,fine),0.071*dye+EN_INK,border);
    return result+gold*EN_HOT*(0.311+voice);
}

@fragment fn enCarving(p:EnLeaf)->@location(0) vec4f {
    let metal=p.ids.x;
    let part=p.ids.y;
    let q=p.bind;
    let voice=p.heat.x;
    let swell=p.heat.y;
    let hue=p.tint.rgb;
    let read=p.tint.w;
    let px=max(length(fwidth(q.xy)),0.00037);
    let n=normalize(p.normal);
    let v=normalize(-p.point);
    let l=normalize(vec3f(0.291,0.77,0.481));
    let r=reflect(-v,n);
    let spec=pow(satur(dot(r,l)),31.);
    let flash=pin(r.y-0.411,0.119);
    let gleam=pin(r.x+0.671-0.37*r.y,0.131);
    let edge=1.-satur(dot(v,n));
    let rim=0.731*sq(edge);
    let diffuse=0.173+0.69*satur(dot(l,n));
    let energy=0.619*voice+0.417*swell;
    let ring=length(q.xy*vec2f(1.,0.711));
    let grain=noise2(q.xy*vec2f(193.,17.3));
    let warmth=0.777+0.271*grain;
    var col=EN_INK;
    if metal==1u || metal==6u {
        let base=select(EN_GOLD,EN_WHITE,metal==6u);
        col=base*(diffuse+flash+0.813*gleam+rim+0.419*energy);
        col+=EN_WHITE*spec+0.177*hue*energy;
    } else if metal==3u {
        col=(hue*(0.281+1.873*voice)+EN_WHITE*(spec+0.177*rim));
    } else {
        let wood=select(EN_GREEN*0.29,EN_INK,metal==8u);
        col=mix(wood,0.223*hue,0.337+0.137*swell);
        col=col*(diffuse+0.31*flash+0.391*rim)+EN_WHITE*spec*0.731;
        if part==0u {
            let seam=min(0.461-abs(q.x),0.923-abs(q.y));
            let wire=pin(seam,max(0.0031,px));
            let iris=pin(ring-0.351,max(0.007,px))+pin(ring-0.333,max(0.003,px));
            let rail=pin(abs(q.y)-0.773,0.041);
            let gilding=(wire+iris)*(1.-smoothstep(0.017,0.19,px));
            col+=EN_HOT*gilding*(0.411+0.413*energy);
            col+=rail*enDye(p.heat.w)*(0.139+0.831*energy);
            if q.z<0. && read>0. {
                col=mix(col,enPage(q.xy,hue,energy,px),read);
            }
        } else if part==2u {
            let key=length(q.xy-vec2f(0.,0.027))-0.029;
            let slot=max(abs(q.x)-0.013+0.103*q.y,abs(q.y+0.031)-0.033);
            let lock=1.-smoothstep(-px,px,min(key,slot));
            col+=lock*EN_WHITE*(0.813+2.31*voice);
        }
    }
    col+=hue*(0.043*swell+0.137*p.heat.z+0.193*rim);
    let fog=1.-exp(-0.0041*sq(p.point.z));
    return vec4f(mix(col*warmth,EN_INK+hue*0.127,fog),1.);
}

struct EnTile {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) uv:vec2f,
    @location(1) @interpolate(perspective,centroid) color:vec3f,
}

@vertex fn enFloor(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->EnTile {
    let c=enCamera();
    let u=f32(v==1u || v==4u || v==5u);
    let h=f32(v==2u || v==3u || v==5u);
    let x=2.*u-1.;
    let k=f32(i)+h-1.;
    let scale=enScale(k);
    let y=-1.039*scale;
    let hall=vec3f(2.39*scale*x,y,enRange(k));
    let spine=vec3f(0.119*x,1.177*(k/6.-0.833),-0.191);
    let point=mix(hall,spine,smoothstep(13.7,18.91,c.t));
    let key=0.5+0.5*x*(0.391+0.291*sin(0.87*k));
    let pulse=sampleHistory(key,8.*(k+1.));
    let stain=enDye(key)*(0.219+0.917*pulse);
    return EnTile(enClip(enPoint(point,c),c),vec2f(x,k),stain);
}

@fragment fn enTiling(p:EnTile)->@location(0) vec4f {
    let q=p.uv*vec2f(3.,2.);
    let box=fract(q);
    let grid=length(fwidth(q));
    let diamond=abs(box.x-0.5)+abs(box.y-0.5);
    let gold=pin(diamond-0.483,0.019)+pin(diamond-0.327,0.017);
    let tile=smoothstep(0.471,0.511,diamond);
    let detail=1.-smoothstep(0.137,0.641,grid);
    let pattern=mix(0.231,tile,detail);
    let col=mix(EN_INK,p.color,0.73*pattern)+EN_GOLD*gold*detail;
    return vec4f(col,1.);
}

@fragment fn enHeaven(p:Pixel)->@location(0) vec4f {
    let q=vec2f(s.view.x/s.view.y,1.)*(p.uv-0.5)*2.;
    let t=s.special.y;
    let mist=weaveCloud(q*vec2f(1.73,2.31)-0.037*t);
    let star=dust(q*21.,0.37*t);
    let light=pin(q.y+0.491*mist,0.873);
    let fire=EN_RED*(0.117+0.237*mist);
    let energy=0.417+0.183*s.rhythm.y;
    let arm=pin(q.y-0.53*q.x+0.551-0.477*mist,0.197);
    let cloud=pin(q.y+0.391*q.x-0.419+0.571*mist,0.317);
    let distant=dust(q*39.17-t*0.073,t*0.391);
    let night=EN_INK+EN_LAKE*mist*mist*light*energy+EN_PINK*0.371*arm*mist+EN_WHITE*0.191*cloud*mist;
    let base=mix(fire,night,smoothstep(4.,17.,t));
    return vec4f(base*light+EN_WHITE*(star+0.473*distant),1.);
}
