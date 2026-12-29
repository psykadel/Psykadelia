// Serpentine. A wick, an enamel figure and two fans of fire silk.
// Batons carry the edges of the cloth. The rest follows an older
// pose, spreading sound from the wrist down through the pleats.
const SE_WICK=vec3f(0.,-0.731,0.);
const SE_NIGHT=vec3f(0.0071,0.0021,0.017);
const SE_RED=vec3f(1.137,0.021,0.063);
const SE_PINK=vec3f(1.171,0.043,0.471);
const SE_VIOLET=vec3f(0.261,0.027,1.319);
const SE_GAS=vec3f(0.039,1.397,1.671);
const SE_HONEY=vec3f(1.931,0.661,0.049);
const SE_IVORY=vec3f(1.793,1.501,0.931);

fn seBeat(age:vec4f,velocity:vec4f,delay:f32)->f32 {
    let x=(age-delay)*11.73;
    return dot(velocity,vec4f(1.)/(1.+x*x));
}

fn seLife()->f32 {
    let t=s.special.y;
    return smoothstep(1.31,6.19,t)*(1.-smoothstep(19.11,24.37,t));
}

// Three right-handed frames. In each, the local X axis lies
// along the bone. The same batons are used to place the silk.
fn seFrame(azimuth:f32,elevation:f32)->mat3x3f {
    let d=vec3f(cos(azimuth),0.,sin(azimuth));
    let left=vec3f(-d.z,0.,d.x);
    let bone=d*cos(elevation)+vec3f(0.,sin(elevation),0.);
    return mat3x3f(bone,cross(left,bone),left);
}

struct SeRig {
    upper:mat3x3f,
    lower:mat3x3f,
    baton:mat3x3f,
    shoulder:vec3f,
    elbow:vec3f,
    wrist:vec3f,
}

fn seArm(side:f32,lag:f32)->SeRig {
    let t=s.special.y-lag;
    let p=TAU*fract(s.wheel.y/16.)-lag*0.763;
    let b=TAU*fract(s.wheel.x/8.)-lag*1.391;
    let lift=seBeat(s.marks[0],s.marks[1],lag);
    let tug=seBeat(s.marks[2],s.marks[3],lag);
    let chime=seBeat(s.marks[4],s.marks[5],lag);
    let tint=0.5+0.367*side;
    let power=0.57*sampleHistory(tint,60.*lag)+0.43*detailHistory(tint,60.*lag).w;
    let recent=1.-smoothstep(0.117,0.49,lag);
    let emphasis=select(lift,chime,side>0.)*recent;
    let open=seLife();
    let start=mix(-0.911,-0.259,open);
    let sweep=sin(1.037*t+0.491*side+p);
    let angle=start+0.411*sweep+0.413*side*cos(b+0.33*t)+0.073*tug*recent;
    let curve=angle+0.379+0.237*sin(p+0.621*t+0.19*side)+0.133*power;
    let tip=curve+0.227*sin(1.91*t+b+side)+0.179*emphasis;
    let roll=0.189*sin(p+side+0.491*t)+0.087*s.stereo.x;
    let shoulder=vec3f(0.137*side,0.327,0.);
    let upper=seFrame(side*roll,side*angle);
    let elbow=shoulder+0.211*side*upper[0];
    let lower=seFrame(0.193*side+roll,side*curve);
    let wrist=elbow+0.199*side*lower[0];
    let baton=seFrame(0.221*side+roll,side*tip);
    return SeRig(upper,lower,baton,shoulder,elbow,wrist);
}

fn seBody(lag:f32)->mat3x3f {
    let t=s.special.y-lag;
    let swing=0.619*t+0.133*s.special.z;
    let turntable=TAU*smoothstep(10.39,15.41,t);
    let twist=turntable+0.413*sin(swing)+0.191*s.pose.x;
    let bend=0.147*sin(swing+1.131)+0.079*s.pose.y;
    return seFrame(twist,bend);
}

fn seLight(p:vec3f)->vec3f {
    let life=seLife();
    let size=vec3f(life,sqrt(life),life);
    return SE_WICK+size*(p-SE_WICK);
}

fn seLens()->vec3f {
    let t=s.special.y;
    let ratio=s.view.x/s.view.y;
    let open=smoothstep(0.53,5.17,t)*(1.-smoothstep(19.73,25.13,t));
    let view=mix(0.471,1.193,open);
    let h=max(view,mix(0.247,1.491,open)/ratio);
    return vec3f(h*ratio,h,mix(-0.497,0.091,open));
}

fn seProject(point:vec3f)->vec4f {
    let lens=seLens();
    let w=1.-0.137*point.z;
    return vec4f((point.xy-vec2f(0.,lens.z))/lens.xy,w*0.879-0.391,w);
}

struct SeFigure {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) point:vec3f,
    @location(1) @interpolate(perspective,centroid) normal:vec3f,
    @location(2) @interpolate(flat) tags:vec2u,
    @location(3) @interpolate(perspective,centroid) light:vec3f,
}

@vertex fn seMask(@location(0) point:vec4i,@location(1) normal:vec4f,
        @location(2) code:vec4u)->SeFigure {
    let part=code.y;
    let side=2.*f32(code.z)-1.;
    let t=s.special.y;
    var q=vec3f(point.xyz)*(2./32767.);
    var n=normal.xyz;
    let body=seBody(0.);
    let band=satur(0.5+0.481*q.x+0.071*q.y);
    let note=sampleHistory(band,0.);
    let mark=sampleDetail(127.*band,0);
    let lit=vec3f(note,mark.z,mark.y);
    if part==1u {
        let yaw=0.437*sin(1.19*t+0.53)+0.173*s.stereo.x;
        let nod=0.091*sin(1.91*t)+0.071*s.tone.x;
        let frame=seFrame(yaw,nod);
        let neck=vec3f(0.,0.407,0.);
        q=neck+frame*(q-neck);
        n=frame*n;
    }
    if part>=2u && part<=4u {
        let h=seArm(side,0.);
        let origin=vec3f(0.,0.327,0.);
        var joint=h.upper;
        var center=h.shoulder;
        var pivot=0.137;
        if part==3u {joint=h.lower;center=h.elbow;pivot=0.348;}
        if part==4u {joint=h.baton;center=h.wrist;pivot=0.547;}
        q=center+joint*(q-origin-vec3f(side*pivot,0.,0.));
        n=joint*n;
    }
    if part==5u {
        // The pleated skirt rests on the wick. Follow the hips at
        // its top edge and pin the tip, even during the turn.
        let h=satur((q.y+0.73)/0.811);
        let age=(1.-h)*67.;
        let twist=1.817*(1.-h)*sin(2.73*t-5.1*h);
        let plane=seFrame(twist,0.);
        let wide=1.+sin(PI*h)*(0.53*sampleHistory(h,age)+0.311*s.pose.z);
        q=plane*vec3f(q.x*wide,q.y,q.z*wide);
        n=plane*n;
        let anchor=vec3f(0.,q.y,0.);
        q=body*(q-anchor)+mix(anchor,body*anchor,h);
        n=body*n;
    } else if part!=6u {
        q=body*q;
        n=body*n;
    }
    if part!=6u {q=seLight(q);} else if q.y< -1.591 {q.y=-1.517*seLens().y-1.;}
    return SeFigure(seProject(q),q,n,code.xy,lit);
}

@fragment fn seBrass(p:SeFigure)->@location(0) vec4f {
    let part=p.tags.y;
    let m=p.tags.x;
    let n=p.normal*inverseSqrt(max(0.0001,dot(p.normal,p.normal)));
    let rim=sq(1.-min(abs(n.z),1.));
    let fire=pin(length(p.point-SE_WICK),0.181);
    let shine=pow(satur(dot(n,normalize(vec3f(0.501,0.371,0.871)))),27.);
    let side=0.5+0.5*n.x;
    let ice=mix(SE_VIOLET,SE_GAS,side);
    let lamp=mix(SE_RED,SE_IVORY,0.5+0.5*n.y);
    let glow=p.light.x+0.371*p.light.y+0.231*p.light.z;
    if part==6u {
        let wax=SE_NIGHT+SE_RED*(0.13+0.317*fire)+SE_HONEY*fire*fire;
        if m==0u {return vec4f(SE_NIGHT+SE_HONEY*0.079,1.);}
        let color=select(wax,SE_HONEY*(0.131+0.83*shine),m==1u);
        return vec4f(color*(0.091+0.491*rim+0.68*abs(n.z)+0.273*glow),1.);
    }
    let hot=SE_IVORY*(shine+0.031+0.23*rim);
    var tint=ice*(0.029+0.33*rim);
    if m==1u {tint=lamp*(0.317+0.31*side)+SE_HONEY*rim;}
    if m==3u {tint=SE_GAS*(0.519+glow);}
    if m==4u {tint=SE_HONEY*(1.+glow);}
    if m==6u {tint=mix(ice,lamp,side)*(0.19+0.313*rim+0.139*side);}
    if part==5u {
        let stripe=0.5+0.5*n.x;
        let warm=0.5+0.5*sin(3.31*p.point.y+1.913*s.special.y);
        tint=mix(ice,SE_PINK,warm)*(0.133+0.173*stripe+0.631*rim);
    }
    let enamel=SE_NIGHT+hot+tint*(0.73+0.831*glow);
    let flame=SE_IVORY*(1.67+glow)+SE_GAS*fire;
    return vec4f(mix(flame,enamel,smoothstep(0.031,0.637,seLife())),1.);
}

struct SeFold {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) point:vec3f,
    @location(1) @interpolate(perspective,centroid) cloth:vec4f,
    @location(2) @interpolate(perspective,centroid) song:vec4f,
    @location(3) @interpolate(perspective,centroid) breath:vec4f,
}

// Each of the two hems is attached all along a wand. The echo at
// the tip travels farther than the one near the grip. Centrifugal
// lift and gravity spread it into a wave during the pirouette.
@vertex fn seShawl(@builtin(vertex_index) i:u32,@builtin(instance_index) j:u32)->SeFold {
    let u=f32(i/2u)/94.;
    let v=f32(j%67u+i%2u)/67.;
    let side=select(-1.,1.,j>=67u);
    let t=s.special.y;
    let key=0.5+0.5*side*u;
    let lag=v*(0.931+1.473*u);
    let beat=TAU*fract(s.wheel.y/8.);
    let level=sampleHistory(key,0.);
    let detail=sampleDetail(key*127.,0);
    let past=sampleHistory(key,lag*60.);
    let echo=detailHistory(key,lag*60.);
    let strike=seBeat(s.marks[2],s.marks[3],0.73*v);
    let wind=echo.x-0.5;
    // The broad envelope bends the sheet while individual keys
    // colour fine threads. Keep short impulses near the batons.
    let power=0.171*level+0.13*past+0.47*detail.w+0.39*echo.w
             +0.151*strike*(1.-v)+0.113*detail.z;
    let h=seArm(side,lag);
    let hand=h.wrist+h.baton[0]*side*(0.073+0.377*u);
    let body=seBody(lag);
    let shoulder=body*hand;
    let swing=sin(3.77*lag-beat+side-1.097*t);
    let whirl=sin(PI*smoothstep(10.39,15.41,t));
    let bell=sin(PI*v);
    let fan=smoothstep(0.,0.41,v);
    let crease=TAU*(7.*u-0.579*v)+0.631*sin(5.13*v-t*1.317);
    let fold=sin(crease+beat+0.231*sin(2.*crease+1.91*t));
    let drape=turn(shoulder.xz,0.873*v+side*0.339*bell);
    let twist=(1.-0.731*v*v)+bell*(0.147+0.267*whirl);
    let reach=side*(u-0.27)*(0.791+0.119*wind+0.211*swing);
    let billow=(0.917+0.391*power)*bell;
    let xz=drape*twist+vec2f(reach,side*(0.21+0.097*fold)*swing)*billow;
    let y=mix(shoulder.y,-0.719+0.071*u,v);
    let wave=0.217*swing+0.053*fold+0.381*power+0.173*whirl;
    var point=vec3f(xz.x+0.079*wind*bell,y+bell*wave,xz.y+0.057*fold*fan);
    // Let the long outside pleats trail behind the dancer in a
    // narrow window. Keep the straight binding at the baton intact.
    let tall=1.-smoothstep(0.77,1.97,s.view.x/s.view.y);
    let excess=max(abs(point.x)-1.,0.);
    let curve=excess*smoothstep(0.,0.891,excess)*tall;
    point.z-=0.91*curve;
    point.x-=0.851*sign(point.x)*curve;
    point.y+=tall*(0.217*bell*swing+0.13*curve)*fan;
    let cloth=vec4f(u,v,side,crease);
    let song=vec4f(level,past,detail.z,echo.y);
    let breath=vec4f(wind,strike,echo.z,fold);
    return SeFold(seProject(seLight(point)),point,cloth,song,breath);
}

@fragment fn seSilk(p:SeFold)->@location(0) vec4f {
    let u=p.cloth.x;
    let v=p.cloth.y;
    let side=p.cloth.z;
    let fiber=p.cloth.w;
    let knot=cross(dpdx(p.point),dpdy(p.point));
    let n=knot*inverseSqrt(max(dot(knot,knot),1e-14));
    let eye=abs(n.z);
    let shine=sq(1.-satur(eye));
    let back=0.5+0.5*dot(n,vec3f(0.411,0.639,0.631));
    let note=p.song.x;
    let trail=p.song.y;
    let impulse=p.song.z+0.51*p.breath.y+0.79*p.breath.z;
    let power=0.491*note+0.581*trail+0.239*p.song.w+0.441*impulse;
    let phase=TAU*fract(s.wheel.x/8.);
    let stream=v*7.11-1.731*s.special.y+1.317*u;
    let current=stream+phase;
    let flame=0.5+0.5*sin(0.31*fiber+current+0.79*power);
    let hot=mix(SE_RED,SE_HONEY,flame);
    let cold=mix(SE_VIOLET,SE_GAS,flame);
    let dye=smoothstep(-0.79,0.79,0.51*side+0.419*sin(current+1.39*u)+0.731*p.breath.x);
    let thread=pin(sin(fiber*1.5+0.31*stream+phase),0.19);
    let ridge=sq(0.5+0.5*p.breath.w);
    let rim=min(min(1.-u,u),min(v,1.-v));
    let hem=pin(rim,0.011);
    let fringe=pin(rim-0.033,0.003);
    let satin=mix(hot,cold,dye);
    let broad=0.049+0.211*back+0.209*ridge+0.171*thread+0.43*shine;
    let light=0.431+0.97*power;
    let arc=pin(fract(0.43*stream+phase/TAU)-0.5,0.059);
    let streak=0.67*hem+0.391*fringe+0.177*thread*ridge+0.37*power*arc;
    let glints=mix(SE_IVORY,satin,0.49)*(0.173+0.73*note+0.79*trail+0.677*impulse);
    var color=SE_NIGHT+satin*broad*light+glints*streak;
    color=mix(SE_HONEY*(1.39+0.591*power),color,smoothstep(0.051,0.631,seLife()));
    return vec4f(color,1.);
}

struct SeEmber {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) corner:vec2f,
    @location(1) @interpolate(flat) light:vec3f,
}

@vertex fn seSpark(@builtin(vertex_index) i:u32,@builtin(instance_index) j:u32)->SeEmber {
    let corner=vec2f(select(-1.,1.,i==1u||i==4u||i==5u),select(-1.,1.,i==2u||i==3u||i==5u));
    let key=(f32(j)+0.5)/576.;
    let u=seedAt(vec2f(f32(j),s.special.z));
    let v=seedAt(vec2f(37.,f32(j)));
    let t=s.special.y;
    let a=fract(u+(0.227+v*0.171)*t);
    let power=sampleHistory(key,117.*a);
    let flash=sampleHistory(key,0.);
    let gust=sampleDetail(127.*key,0);
    let az=2.917*a+1.71*t+TAU*v;
    let open=seLife();
    let size=(0.001+0.005*v+0.007*power+0.006*gust.z)*sin(PI*a)*(0.217+0.783*open);
    let offset=turn(size*corner*vec2f(0.71,1.39),0.731*cos(az));
    let x=(2.*key-1.)*(1.71-a*0.39)+0.139*sin(az)+0.189*(gust.x-0.5);
    let y=a*2.217+0.093*sin(az*1.37);
    let q=vec3f(x,y,v-0.51);
    let drift=vec3f((2.*key-1.)*(0.117+0.47*a)+0.093*sin(3.17*a+az),
                    a*0.913+0.19+0.067*sin(1.31*az),q.z*0.29);
    let flame=SE_WICK+drift;
    let p=mix(flame,SE_WICK+q,open)+vec3f(offset,0.);
    let color=mix(SE_HONEY,SE_GAS,smoothstep(0.391,0.59,key));
    let intensity=(0.179+1.379*power+0.591*flash+0.937*gust.z)*sin(PI*a);
    let glint=mix(SE_IVORY,color,satur(smoothstep(0.23,0.517,length(drift.xy))+open*0.13));
    return SeEmber(seProject(p),corner,glint*intensity);
}

@fragment fn seFirefly(p:SeEmber)->@location(0) vec4f {
    if dot(p.corner,p.corner)>1. {discard;}
    return vec4f(p.light,1.);
}

@fragment fn seLamp(p:Pixel)->@location(0) vec4f {
    let lens=seLens();
    let q=vec2f(2.*p.uv.x-1.,1.-2.*p.uv.y)*lens.xy+vec2f(0.,lens.z);
    let t=s.special.y;
    let life=seLife();
    let key=p.uv.x;
    let voice=sampleHistory(key,0.);
    let old=sampleHistory(key,13.+107.*(1.-p.uv.y));
    let hit=seBeat(s.marks[0],s.marks[1],0.093*length(q));
    let fire=q-SE_WICK.xy;
    let v=fire.y;
    let draft=noise2(vec2f(4.39*q.x,2.79*q.y-0.611*t));
    let ripple=noise2(vec2f(q.x*8.1,q.y*5.19-0.791*t)+draft);
    let plume=0.739*draft+0.261*ripple;
    let amber=mix(SE_RED,SE_VIOLET,0.5+0.391*sin(1.19*q.x+3.1*plume));
    let veil=pin(length(q),1.13)*(0.073+0.061*old+0.11*voice)*plume;
    let halo=pin(length(fire),0.27+0.33*life);
    let haze=q.x-0.227*(plume-0.5)-0.083*sin(2.73*q.y-0.49*t);
    let smoke=pin(haze,0.177+0.217*abs(v))*smoothstep(0.031,0.47,v);
    let aura=mix(SE_VIOLET,SE_PINK,draft)*smoke*sq(ripple)*0.137;
    let shade=SE_NIGHT+(amber*veil+aura)*life+mix(SE_RED,SE_PINK,life)*halo*0.093;
    // A cool blue reaction zone inside the incandescent envelope.
    let lengthwise=0.481+0.093*hit+0.061*voice-0.289*life;
    let h=clamp(v/lengthwise,0.,1.);
    let drift=(0.097*s.stereo.x+0.23*(plume-0.5)+0.043*sin(3.71*t-4.031*h))*h*h;
    let radius=0.139*sqrt(h)*(1.-h)*(1.+0.739*voice+0.313*hit);
    let d=length(vec2f(fire.x-drift,v-h*lengthwise))-radius;
    let hot=1.-smoothstep(-0.011,0.011,d);
    let gas=1.-smoothstep(-0.007,0.013,d+0.011+0.279*h*h);
    let light=mix(SE_HONEY,SE_IVORY,0.391+0.431*h);
    let rim=light*pin(d,0.013)*(0.391+0.513*old);
    let glow=SE_HONEY*pin(d,0.049)*0.271;
    let tongue=mix(light*hot,SE_GAS,gas);
    return vec4f(shade+(glow+rim+tongue)*(1.331-0.69*life),1.);
}
