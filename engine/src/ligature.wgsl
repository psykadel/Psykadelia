// Ligature. The open tail is a moving spectrogram with the live row at
// its root. The two smaller sails answer in shorter, overlapping ranges.
// Every sheet has its own phase and tension, even on sustained notes.
struct TypeVertex {
    @builtin(position) pos:vec4f,
    @location(0) surface:vec3f,
    @location(1) uv:vec2f,
    @location(2) tone:vec4f,
    @location(3) @interpolate(flat) part:u32,
}

fn ligatureTime()->f32 {
    return s.special.y*0.83 + 0.013*s.special.z;
}

fn ligatureSpine(u:f32,t:f32)->vec4f {
    let x=-1.28+1.41*u;
    let y=0.105-0.184*u+0.071*sin(6.1*u)+0.062*(1.-smoothstep(0.,0.14,u));
    let crown=pow(max(0.,1.-sq(sq(1.-u)*(1.-u))),0.79);
    let radius=(0.069*sqrt(satur(14.*u))+0.189*crown*(1.-pow(u,1.29))
        *(1.-0.51*smoothstep(0.5,1.,u)))*(1.-0.66*smoothstep(0.941,1.,u));
    let breathing=(0.027*cos(t*2.57)+0.071*s.lead.w+0.057*s.feeling.w)*pin(u-0.23,0.17);
    return vec4f(x,y,0.,radius*(1.+breathing));
}

fn ligatureFins(part:u32,q:vec2f,t:f32,sound:vec4f)->vec3f {
    let u=q.x;
    let v=q.y;
    let n=f32(part);
    let billow=sin(7.*v-3.*u+n+1.9*t);
    let pleat=sin(31.*v-4.*u+0.61*n+1.47*t);
    let seam=sin(121.*v-3.*u+0.85*t);
    let live=sound.x;
    let lag=sound.y;
    let open=0.83+0.29*s.feeling.w+0.047*sin(t*1.831)+0.041*s.tone.x;
    let distance=u-1.47*s.marks[0]+0.043;
    let pressure=dot(s.marks[1],vec4f(1.)/(1.+distance*distance*21.));
    let r=u*(1.+u*(0.063*live+0.041*pleat+0.014*seam)+0.039*min(pressure,1.2));
    var p=vec3f(0.);
    if part==1u {
        let a=2.*v-1.;
        let b=(1.09+0.12*s.feeling.z)*a+0.079*r*sin(TAU*0.5*v)+0.143*sin(7.*v-3.*r+1.13*t)+0.051*cos(2.71*t-4.*r);
        p=ligatureSpine(1.,t).xyz;
        p.x+=-0.089+(1.13+0.065*cos(4.*a)-0.046*sin(18.*v+t))*r*cos(b);
        p.y+=sin(b)*(0.079+(0.751+0.041*cos(22.*v))*r*open);
    } else if part==2u {
        let spine=ligatureSpine(0.406+0.417*v,t);
        p=spine.xyz;
        p.x+=r*(0.221+0.411*v-0.36*(1.-r)+0.119*billow);
        p.y+=spine.w*0.61+r*(0.158+0.392*sqrt(max(0.,sin(3.14159*v)))
                    +0.047*cos(16.*v+t)+0.12*(1.-r))*open;
    } else if part==3u {
        let spine=ligatureSpine(0.308+0.656*v,t);
        p=spine.xyz;
        p.x+=r*(0.321+0.21*v+0.193*r+0.117*billow);
        p.y-=spine.w*0.681+r*(0.286+0.269*sin(3.14159*v)-0.197*v
                 +0.049*cos(17.*v+t))*(1.+0.271*sin(3.14159*r))*open;
    } else {
        let side=select(1.,-1.,(part&1u)==1u);
        if part<=5u {
            let spine=ligatureSpine(0.238+0.156*v,t);
            p=spine.xyz;
            p.x+=r*(0.67+0.193*(1.-r)*sin(3.14159*v)-0.20*v+0.173*side*sin(2.*r+1.17*t))-0.25*sin(3.14159*r);
            p.y-=0.63*spine.w+r*(0.681+0.043*v-0.206*v*(1.-r)+0.067*side*sin(t*1.4+3.1*r)+0.069*side*s.stereo.x)+0.047*sin(4.3*r+t+0.36*side);
            p.z+=side*(0.092+0.206*r);
        } else {
            let spine=ligatureSpine(0.234+0.065*v,t);
            let a=1.32*v-0.937+0.39*sin(3.1*t+side)-0.23*s.poise.z;
            p=spine.xyz;
            p.x+=0.32*r*cos(a)+0.031*r*sin(3.14159*v);
            p.y+=spine.w*(0.321*v-0.279)+0.194*r*sin(a);
            p.z+=side*(spine.w*0.58+(0.176+0.096*sin(3.1*t+side))*r-0.038*sin(TAU*r));
        }
    }
    p.z+=r*select(1.,0.35,part>3u)*(0.147*billow+0.059*pleat+0.006*seam+0.057*min(pressure,1.2)
                                    +0.037*lag+0.059*sound.z);
    return p;
}

struct TypeView { point:vec3f, clip:vec4f }
fn ligatureVertical()->f32 {
    return 1.-smoothstep(0.63,1.19,s.view.x/s.view.y);
}
fn ligatureProject(start:vec3f,t:f32)->TypeView {
    var p=start;
    // The beat wheel wraps after 384 beats. Both waves must make a
    // whole number of revolutions before that point.
    let swim=TAU*s.wheel.x/384.;
    // Lateral body wave. Each fold of the train lags the peduncle.
    let arm=satur((p.x+1.28)/2.59);
    let swing=sin(6.97*arm-1.09*t-83.*swim);
    p.z+=(0.042+arm*arm*(0.41+0.21*s.feeling.w))*swing;
    p.y+=0.081*arm*cos(6.27*arm-0.901*t-69.*swim);
    p.x-=0.17*arm*arm*sq(swing);
    let bank=0.21*sin(0.73*t)+0.061*s.pose.x+0.094*s.poise.w;
    p=vec3f(p.x,turn(p.yz,bank));
    let heading=0.47*sin(0.537*t-1.31)-0.17+0.13*s.poise.x+0.051*s.stereo.x;
    let xz=turn(p.xz,heading);
    p=vec3f(xz.x,p.y,xz.y);
    // Rise through a tall window. The projected radii of the envelope
    // change continuously as the long axis swings towards the vertical.
    let aspect=s.view.x/s.view.y;
    let axis=-1.24*ligatureVertical();
    p=vec3f(turn(p.xy,0.111*sin(t*0.87)+0.024*s.tone.y-0.093*s.poise.y),p.z);
    let w=1.-0.139*p.z+0.083*p.y*p.y;
    let span=mix(vec2f(1.56,1.),vec2f(1.133,1.53),sq(sin(axis)));
    let scale=min(1./span.y,aspect/span.x)*(0.937+0.037*sin(0.51*t)+0.071*s.feeling.w);
    let drift=vec2f(0.074*cos(t*0.59)+0.032*s.stereo.x+0.051,0.039*sin(t*0.679)+0.021*s.pose.y+0.067);
    p=vec3f(turn(p.xy+drift,axis)-vec2f(0.077*ligatureVertical(),0.),p.z);
    let clip=vec4f(p.xy*vec2f(scale/aspect,scale),0.48-0.239*p.z,w);
    return TypeView(p,clip);
}

// A ray keeps its own band as it catches a glint and releases its
// letters. The second coordinate counts rows of the 60 Hz history.
fn ligatureAddress(part:u32,q:vec2f)->vec2f {
    if part==0u { return vec2f(0.13+0.51*q.x,37.*q.x); }
    if part==1u { return vec2f(q.y,93.*q.x); }
    if part==2u { return vec2f(0.48+0.52*q.y,57.*q.x); }
    if part==3u { return vec2f(0.06+0.43*q.y,67.*q.x); }
    return vec2f(0.21+0.37*q.y,28.*q.x);
}

// One strip per adjacent pair of vertebrae or rays. v orders the rays
// by frequency, u is distance along a fin (age of the note).
@vertex fn ligatureMesh(@builtin(vertex_index) i:u32,@builtin(instance_index) strip:u32)->TypeVertex {
    var part=0u;
    var rays=64u;
    if strip>=416u {
        part=8u+(strip-416u)/16u;
        rays=16u;
    } else if strip>=352u {
        part=6u+(strip-352u)/32u;
        rays=32u;
    } else if strip>=320u {
        part=4u+(strip-320u)/16u;
        rays=16u;
    } else if strip>=192u {
        part=2u+(strip-192u)/64u;
    } else if strip>=64u {
        part=1u;
        rays=128u;
    }
    let u=f32(i/2u)/48.;
    let v=f32(select(strip%rays,strip-64u,part==1u)+(i&1u))/f32(rays);
    let q=vec2f(u,v);
    let t=ligatureTime();

    let address=ligatureAddress(part,q);
    let band=address.x;
    let lag=address.y;
    let detail=detailHistory(band,0.);
    let gain=1.13+0.72*band;
    let live=satur(gain*sampleHistory(band,0.));
    let held=satur(gain*sampleHistory(band,lag));
    let sound=vec4f(live,held,(2.*detail.x-1.)*live,detail.z);
    var p=vec3f(0.);
    if part==0u {
        let spine=ligatureSpine(u,t);
        p=spine.xyz+vec3f(0.,cos(TAU*v),0.716*sin(TAU*v))*spine.w;
    } else if part>=8u {
        let spine=ligatureSpine(0.133,t);
        let a=3.14159265*v;
        let side=select(1.,-1.,part==9u);
        p=spine.xyz+vec3f(0.,0.049,side*0.631*spine.w)
          +vec3f(0.062*cos(TAU*u)*sin(a),0.059*sin(TAU*u)*sin(a),side*0.047*cos(a));
    } else {
        p=ligatureFins(part,q,t,sound);
    }

    let projection=ligatureProject(p,t);
    return TypeVertex(projection.clip,projection.point,q,sound,part);
}

// Dyes shift with the pitch of the phrase, crossing through magenta
// instead of desaturating through a mixture of complements.
fn ligatureDye(t:f32)->f32 {
    return 0.5+0.5*cos(0.401*t+0.23*s.special.z+1.37*s.feeling.x+0.41*s.chord.x);
}
fn ligatureRim(season:f32)->vec3f {
    let fire=mix(vec3f(1.93,0.791,0.119),vec3f(1.49,0.047,1.21),smoothstep(0.,0.49,season));
    return mix(fire,vec3f(0.127,1.39,1.49),smoothstep(0.49,1.,season));
}

fn ligatureScales(v:TypeVertex,light:f32,rim:f32)->vec3f {
    let u=v.uv.x;
    let h=cos(TAU*v.uv.y);
    let band=v.tone;
    let water=vec3f(0.013,0.348,1.19);
    let mint=vec3f(0.067,1.39,1.26);
    let violet=vec3f(0.44,0.029,0.93);
    let bloom=smoothstep(0.17,0.48,u);
    let gold=vec3f(1.83,0.57,0.067);
    let edge=0.289+0.047*cos(h*3.41+0.51)+0.024*s.lead.w;
    let gill=pin(u-edge,0.013);
    let row=5.5*h+0.096*sin(u*19.);
    let tile=fract(vec2f(u*22.+0.5*floor(row),row))-0.5;
    let ring=length(tile*vec2f(0.83,1.));
    let scale=pin(ring-0.377,0.061)*smoothstep(-0.31,0.33,tile.x);
    let streak=sin(u*13.+h*5.-ligatureTime()*1.31);
    let stripe=pin(h+0.117+0.213*sin(6.71*u),0.087);
    let metal=mix(water,mint,0.43+0.43*streak);
    let enamel=mix(violet,metal,0.19+0.55*light+0.21*cos(4.91*h-8.*u+tanh(s.stereo.x)));
    let iridescence=(0.39+0.98*bloom*scale)*(0.314+0.76*light+0.56*band.y);
    var body=enamel*iridescence;
    body+=mint*(0.57*rim+0.417*stripe*bloom+0.31*scale*bloom*band.x);
    body*=1.-0.77*pin(u-edge-0.036,0.029);
    body+=gold*(gill*(0.381+0.71*s.lead.w)*smoothstep(-0.91,0.031,-h)+0.16*stripe*bloom);
    // Upturned mouth, gold operculum and a deep socket around the pupil.
    let mouth=pin(h-0.084+2.51*u+0.16*s.poise.z,0.071)*(1.-smoothstep(0.03,0.163,u));
    body*=1.-0.983*mouth;
    body+=gold*pin(h+0.164+2.41*u,0.053)*(1.-smoothstep(0.031,0.119,u));
    let d=length(vec2f((u-0.133)*6.8,h-0.24));
    body*=1.-0.83*pin(d-0.29,0.123);
    body+=mint*0.59*pin(d-0.493,0.041)*(0.51+0.47*h);
    let blush=pin(h+0.14+1.23*u,0.119)*pin(u-0.223,0.149);
    body+=mix(violet,gold,0.31+0.19*s.lead.w)*blush;
    body+=mint*pin(u-edge+0.05+0.023*h,0.016)*0.39;
    return body;
}

fn ligatureSilk(v:TypeVertex,key:f32,edge:f32,spec:f32)->vec3f {
    let u=v.uv.x;
    let h=v.uv.y;
    let t=ligatureTime();
    let f=f32(v.part);
    let live=v.tone.x;
    let wake=v.tone.y;
    let crack=v.tone.w;
    let phase=0.71*f+0.47*s.chord.x+0.33*t+0.27*s.special.z;
    let warp=sin(19.1*h-2.07*u+phase);
    let pitch=0.49+0.431*cos(6.1*h-3.96*u+phase)+0.239*warp;
    // The rim takes a cooler interference colour as the lead climbs.
    let season=ligatureDye(t);
    let blue=vec3f(0.027,0.147,0.713);
    let azure=vec3f(0.019,0.861,1.21);
    let scarlet=mix(vec3f(1.89,0.047,0.021),vec3f(0.163,0.039,1.491),season);
    let gold=ligatureRim(season);
    let orchid=mix(vec3f(1.219,0.016,0.34),vec3f(1.27,0.021,0.991),season);
    let white=vec3f(1.07,1.17,0.9);
    let hot=mix(orchid,scarlet,smoothstep(0.13,0.73,pitch+0.169*wake));
    let cold=mix(blue,azure,satur(0.16+0.29*key+0.491*wake+0.343*warp));
    let groove=h*select(29.,63.,v.part==1u)+0.39*sin(11.1*h-2.17*u+0.71*t);
    let ray=pin(fract(groove+0.31*u)-0.5,0.11);
    let filigree=ray*(0.31+live+1.21*wake);
    let billow=pin(u-(0.69+0.077*warp-0.19*live),0.031);
    let tip=pin(1.-u,0.041);
    let gradient=smoothstep(0.31,0.71,u+0.231*pitch-0.106*warp+0.21*v.tone.z);
    let fabric=mix(cold,hot,gradient);
    let inked=0.84+0.16*sin(TAU*(3.21*u-2.97*h+0.43*warp+0.081*t));
    var pigment=mix(fabric,gold,satur(tip*0.71+billow*0.21+0.121*live));
    if v.part>3u {
        pigment=mix(orchid,azure,smoothstep(0.13,0.77,u+0.17*warp));
    }
    let lift=(0.127+0.183*key+0.36*edge+0.479*spec)*(0.371+0.689*live+1.37*wake+filigree);
    let flash=(live+1.47*crack)*(0.29+0.71*ray)+0.31*wake;
    var result=inked*pigment*lift+mix(azure,gold,gradient)*(0.24*billow+tip*(0.44+1.03*flash));
    result+=white*spec*(0.14+0.79*flash)+azure*0.66*crack;
    // A pressure front leaves the base on each real low attack.
    let front=(u*0.79+0.18*h)-s.rings*1.69;
    let wave=dot(s.weights,vec4f(1.)/(1.+front*front*219.));
    result+=mix(azure,white,0.31+0.34*live)*wave*(0.13+0.321*ray+0.161*wake);
    // A struck cymbal catches the upper rim first. A silver highlight
    // races inward on the ray nearest the attack's spectral centroid.
    if v.part==1u || v.part==2u {
        let distance=abs(s.glint-ligatureAddress(v.part,v.uv).x);
        let arc=1.-u+0.47*distance-2.91*s.marks[4];
        let lights=s.marks[5]/((1.+93.*distance*distance)*(1.+123.*arc*arc));
        let pearl=dot(lights,vec4f(1.));
        let glimmer=mix(azure,white,satur(0.63+0.32*dot(lights,s.side[2])));
        result+=glimmer*pearl*(0.71+1.73*ray+0.39*spec);
    }
    let stream=1.-smoothstep(0.41,1.1,1.-u);
    result+=gold*ray*stream*(0.17+0.53*wake);
    // Sustained phrases keep glowing after the live ray has fallen.
    let echo=max(0.,wake-live*0.847);
    result+=mix(azure,gold,gradient)*echo*(0.193+0.491*ray);
    let fray=0.5+0.5*cos(TAU*(groove+0.31*u));
    result*=1.-0.79*smoothstep(0.85,1.,u)*fray;
    return result;
}

@fragment fn ligatureInk(v:TypeVertex)->@location(0) vec4f {
    let a=cross(dpdx(v.surface),dpdy(v.surface));
    let n=a*inverseSqrt(max(dot(a,a),1e-22));
    let normal=select(-n,n,n.z>0.);
    let key=satur(0.53+0.47*dot(normal,vec3f(-0.31,0.817,0.48)));
    let rim=sq(1.-normal.z);
    let highlight=pow(satur(dot(normal,vec3f(-0.219,0.51,0.832))),23.);
    if v.part>=8u {
        let r=sin(3.141593*v.uv.y);
        let angle=TAU*v.uv.x;
        let uv=r*vec2f(cos(angle),sin(angle));
        let gem=pin(length(uv-vec2f(-0.23,0.347)),0.113);
        let sun=pin(length(uv-vec2f(0.261,-0.171)),0.061);
        let iris=pin(r-0.779,0.124)*(0.65+0.29*cos(19.*angle+0.61*sin(43.*angle))+0.331*uv.y);
        let inner=pin(r-0.56,0.069);
        let eye=vec3f(2.21,0.84,0.09)*iris+vec3f(0.31,1.27,1.63)*inner;
        let pupil=1.31*eye*smoothstep(0.561,0.641,r)+vec3f(0.103,0.173,0.351)*sq(uv.y);
        let pearl=vec3f(1.39,1.97,3.41)*(3.71*sq(gem)+1.37*sq(sun)+0.731*sq(highlight));
        return vec4f(pupil+pearl,3.);
    }
    if v.part==0u {
        return vec4f(ligatureScales(v,key,rim)+vec3f(0.19,0.49,0.81)*highlight,2.);
    }
    return vec4f(ligatureSilk(v,key,rim,highlight),1.);
}

// Long columns of punctuation rise at different depths. Let a column
// keep its letters while it moves through the shaft of light.
fn ligatureLetter(index:f32,local:vec2f)->f32 {
    let at=(vec2f(index,0.)+local)/vec2f(32.,1.);
    return textureSampleLevel(glow,linearClamp,at,0.).r;
}
fn ligatureWater(st:vec2f,q:vec2f,t:f32)->vec3f {
    let sp=sin(1.63*q.y+t*0.37)+0.026*sin(6.29*q.y+1.37*t);
    let slope=(q.x+0.61)*0.73+0.253*q.y+0.06*sp;
    let shaft=pin(slope,0.39);
    let dust=0.38+0.31*cos(34.51*slope+0.48*t)+0.19*cos(57.13*slope-0.41*t);
    let top=0.47-0.41*q.y;
    let depth=pin(length(q),1.31);
    let deep=vec3f(0.024,0.019,0.111)*depth;
    let glimmer=shaft*top*(0.21+0.79*dust);
    let violet=vec3f(0.231,0.049,0.28);
    let veil=mix(vec3f(0.023,0.213,0.359),violet,0.43+0.373*sin(0.31*t))*glimmer;
    let x=floor(st.x);
    let n=random(u32(x)*97u);
    let text=st+vec2f(0.,(0.18+0.891*n)*t+10.*n);
    let id=vec2u(text);
    let chance=random(id.x+id.y*1699u);
    let mark=ligatureLetter(floor(0.51+13.*random(id.x+id.y*389u)),fract(text));
    let brightness=(0.53+0.44*cos(1.29*t+71.*chance+3.1*q.y));
    let glowMark=mark*brightness*smoothstep(0.81,1.,chance)*(0.17+0.53*glimmer+0.17*depth);
    return deep+veil+vec3f(0.101,0.71,0.931)*glowMark;
}

// Open a column of type at a time. The last thing to leave is the
// eye. A continuous wash at either end preserves the full entrance.
fn ligatureWash(uv:vec2f)->f32 {
    let amount=s.special.x;
    if amount>=1. { return 1.; }
    let q=mix(uv,uv.yx,ligatureVertical());
    let ripple=sin(7.*q.y+3.9*q.x+0.413*s.special.y);
    let front=0.133+0.549*q.x+0.241*abs(q.y-0.417)+0.047*ripple;
    let local=smoothstep(front-0.23,front+0.23,amount*1.25-0.117);
    return mix(local,amount,0.173);
}

fn ligatureGather(uv:vec2f,radius:vec2f)->vec4f {
    let other=vec2f(radius.x,-radius.y);
    return 0.25*(textureSampleLevel(ink,linearClamp,uv+radius,0.)+
                 textureSampleLevel(ink,linearClamp,uv-radius,0.)+
                 textureSampleLevel(ink,linearClamp,uv+other,0.)+
                 textureSampleLevel(ink,linearClamp,uv-other,0.));
}

@fragment fn ligatureType(p:Pixel)->@location(0) vec4f {
    let size=s.view.xy;
    let full=textureSampleLevel(ink,linearClamp,p.uv,0.);
    let height=clamp(round(min(size.y,size.x/0.97)/73.),7.,32.);
    let baseCell=vec2f(round(height*0.714),height);
    let q=(p.uv-0.5)*vec2f(size.x/size.y,1.)*2.;
    let t=ligatureTime();
    var color=vec3f(0.);
    if full.a<1. {
        color=ligatureWater(p.pos.xy/baseCell,q,t)*(1.-full.a);
    }
    // Use the coarser type across the fins. The head needs a little
    // more definition at small sizes.
    let cell=select(baseCell,max(vec2f(5.,7.),round(baseCell*0.79)),full.a>1.5);
    let st=p.pos.xy/cell;
    let id=vec2u(st);
    let dice=random(id.x+id.y*1699u);
    let uv=(floor(st)+0.5)*cell/size;
    // Gather the body of the letter from four points on the plate.
    // A moving crease can pass through one pixel between camera steps.
    let sample=ligatureGather(uv,0.171*cell/size);
    let face=smoothstep(1.77,2.86,full.a);
    let soft=ligatureGather(p.uv,vec2f(0.62)/vec2f(textureDimensions(ink)));
    let dye=mix(soft.rgb,full.rgb,0.15+0.85*face);
    let val=mix(sample.rgb,dye,0.39);
    let density=dot(val,vec3f(0.37,0.53,0.243));
    if sample.a>0. || full.a>0. || soft.a>0. {
        let small=ligatureLetter(floor(4.+dice*12.),fract(st));
        let large=ligatureLetter(floor(dice*16.)+16.,fract(st));
        let shape=mix(small,large,smoothstep(0.061,0.397,density));
        let lit=val*(0.143+3.37*shape)+0.241*dye;
        let intensity=mix(lit,full.rgb*(0.76+0.96*shape),smoothstep(2.31,2.76,full.a));
        color+=vec3f(1.)-exp(-intensity);
    }
    let bloom=ligatureGather(p.uv,baseCell/size*0.711).rgb;
    color+=0.124*bloom*(1.-smoothstep(1.31,2.31,full.a));
    let alpha=ligatureWash(p.uv);
    return vec4f(alpha*color,alpha);
}

// Punctuation lifts from the tips. Age is the same address in the
// spectral ring at every refresh rate, including after a dropped frame.
struct TypeSpray {
    @builtin(position) pos:vec4f,
    @location(0) uv:vec2f,
    @location(1) rgb:vec3f,
    @location(2) letter:f32,
}
@vertex fn ligatureCast(@builtin(vertex_index) i:u32,@builtin(instance_index) k:u32)->TypeSpray {
    let ray=f32(k%128u)/127.;
    let school=k/128u;
    let t=ligatureTime();
    let seed=k*57u;
    let roll=random(seed);
    let dye=random(seed+1u);
    let spin=random(seed+2u);
    let stage=random(seed+3u);
    let life=1.49+1.61*dye;
    let u=fract(s.special.y/life+stage);
    let age=u*life;
    let part=select(1u,2u+school%2u,school>=6u);
    let tipUV=vec2f(1.,ray);
    let note=detailHistory(ligatureAddress(part,tipUV).x,age*60.);
    let level=satur(0.93*note.w+1.37*note.z+0.131*note.y);
    let pan=2.*note.x-1.;
    let launch=smoothstep(0.,0.069,u)*(1.-smoothstep(0.67,1.,u));
    let loud=launch*(0.083+1.13*level);
    let root=ligatureFins(part,tipUV,t-0.63*age,vec4f(0.23,level,pan*level,0.));
    let angle=select(2.39*(ray-0.5),select(1.39,-1.031,part==3u)-1.29*(ray-0.5),school>=6u);
    let speed=0.63+0.5*spin+0.51*level;
    let twist=age*(roll-0.49)*1.39;
    var tip=root+u*speed*vec3f(cos(angle+twist),sin(angle+twist),(-0.73+1.81*stage));
    tip.x+=u*(0.47*pan+0.23*sin(4.7*u+t+9.1*ray));
    tip.y+=0.23*u*u;
    let view=ligatureProject(tip,t-0.51*age);
    let blue=vec3f(0.079,0.76,1.31);
    let gold=ligatureRim(ligatureDye(t));
    let rgb=mix(blue,gold,smoothstep(0.26,0.691,dye+0.24*level+0.24*pan));
    let size=min(s.view.y,s.view.x/1.09)*(0.007+0.011*roll*roll+0.011*level);
    let xy=vec2f(f32(i&1u),f32(i/2u))*2.-1.;
    let offset=turn(xy*vec2f(0.83,1.),0.21*twist+0.21*sin(2.*t+11.*dye));
    let clip=view.clip.xy/view.clip.w+offset*size*1.59/s.view.xy;
    let letter=floor(31.99*spin);
    return TypeSpray(vec4f(clip,0.5,1.),xy,loud*rgb,letter);
}
@fragment fn ligatureSpray(v:TypeSpray)->@location(0) vec4f {
    let c=textureSampleLevel(ink,linearClamp,v.pos.xy/s.view.xy,0.).a;
    let shade=1.-smoothstep(0.,1.,c)*0.93;
    let shape=ligatureLetter(v.letter,clamp(0.5+0.79*v.uv,vec2f(0.),vec2f(1.)));
    let halo=pin(length(v.uv),0.31)*(1.-smoothstep(0.61,1.,length(v.uv)));
    let energy=v.rgb*(0.21*halo+1.21*shape)*shade*ligatureWash(v.pos.xy/s.view.xy);
    return vec4f(energy,0.);
}
