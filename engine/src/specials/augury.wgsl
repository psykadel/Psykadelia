// Augury. A five-line stave plays itself. Each of its starlings
// has a separate perch, wind-up and line of flight. Farther out, banks
// of small birds align to trace the wings of a single great raptor.
const MU_INK=vec3f(0.006,0.0037,0.027);
const MU_COPPER=vec3f(1.371,0.23,0.053);
const MU_HONEY=vec3f(1.917,0.801,0.237);
const MU_GAS=vec3f(0.037,1.139,1.571);
const MU_ROSE=vec3f(1.037,0.041,0.273);

struct MuAir {
    time:f32, drift:f32, aspect:f32, span:f32, pull:f32,
    bank:f32, climb:f32, join:f32, release:f32, gust:f32,
}

fn muDay()->MuAir {
    let t=s.special.y;
    let aspect=s.view.x/s.view.y;
    let span=min(1.,0.621*aspect);
    let pull=smoothstep(0.429,8.93,t);
    let wind=0.139*s.special.z;
    let bank=0.069*sin(t*0.447+wind)+0.071*s.stereo.x;
    let gust=(s.marks[0]*6.7);
    let beat=min(1.,dot(s.marks[1],gust*exp(1.-gust)));
    return MuAir(t,wind,aspect,span,pull,bank,smoothstep(8.93,14.7,t),
        smoothstep(10.37,16.41,t),smoothstep(21.73,26.8,t),beat);
}

fn muRoll(p:vec3f,a:f32,b:f32,c:f32)->vec3f {
    let q=turn(p.yz,a);
    let r=turn(vec2f(p.x,q.y),b);
    return vec3f(turn(vec2f(r.x,q.x),c),r.y);
}

// Position and energy share a common computation so even the claws
// of the nearest bird stay in contact with a sounding string.
struct MuString { p:vec3f, power:f32, echo:f32, onset:f32 }
fn muLine(c:MuAir,x:f32,lane:f32)->MuString {
    let u=satur(0.5+x*0.5);
    let power=sampleHistory(u,0.);
    let lag=sampleHistory(u,1.+(lane+2.)*36.);
    let attack=sampleDetail(127.*u,0).z;
    // Keep the tension visible without amplifying every string vibration
    // into a camera-sized jolt in the initial close-up.
    let swell=((power+lag)*0.013+0.013*attack)*mix(0.293,1.,c.pull);
    let sway=0.071*x*sin(c.time*0.307+c.drift)+0.029*lane*x;
    let y=lane*0.259+0.177*x*x-0.071+sway+swell;
    let depth=0.213*lane+0.11*x;
    return MuString(vec3f(x*1.69*c.span,y,depth),power,lag,attack);
}

fn muFilm(p:vec3f,c:MuAir)->vec4f {
    let close=1.-c.pull;
    let zoom=1.+7.81*close*close;
    let q=turn(p.xy+vec2f(0.023,0.059-0.056*c.span)*close,c.bank*0.537);
    let d=1.-0.21*p.z;
    return vec4f(q*vec2f(1./c.aspect,1.)*zoom,0.781*d-0.391,d);
}

struct MuBird {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) normal:vec3f,
    @location(1) @interpolate(perspective,centroid) point:vec3f,
    @location(2) @interpolate(flat) music:vec3f,
    @location(3) @interpolate(flat) codes:vec4u,
}

@vertex fn muStarling(@location(0) point:vec4i,@location(1) normal:vec4f,
        @location(2) codes:vec4u,@builtin(instance_index) i:u32)->MuBird {
    let c=muDay();
    if c.time>17.18 {
        return MuBird(vec4f(2.,2.,0.,1.),vec3f(0.),vec3f(0.),vec3f(0.),codes);
    }
    let lane=f32(i/11u)-2.;
    let j=f32(i%11u)-5.;
    let seed=seedAt(vec2f(j+14.31,lane+3.233));
    let x=j*0.178+select(0.081*(seed-0.5),0.,i==27u);
    let perch=muLine(c,x,lane);
    let t=c.time;
    let delay=6.31+1.73*abs(x)+1.11*seed-0.41*lane;
    let fly=smoothstep(delay,delay+3.91,t);
    let spread=smoothstep(delay-1.29,delay+1.69,t);
    let flute=sin(10.1*t+seed*5.37+2.71*x);
    let stroke=flute*(0.69+0.223*perch.power)+0.23*c.gust;
    let shiver=0.1*perch.power+0.033*perch.onset;
    let roll=(0.13*sin(c.drift+0.57*t+seed*3.)+perch.power*0.13)*fly;
    let yaw=mix(0.231*sin(0.931*t+seed*9.81)+select(PI,0.,seed<0.57||i==27u),
        1.53+0.681*x+0.121*sin(t*0.937+lane),spread);
    let incline=0.097*(1.-spread)-0.29*spread+0.11*perch.power;
    var p=vec3f(point.xyz)*(2./32767.);
    var n=normal.xyz;
    let side=f32(codes.z)*2.-1.;
    var joint=vec3f(0.);
    var bend=vec3f(0.);
    if codes.y==1u {
        joint=vec3f(0.123,0.36,0.);
        bend.y=0.379*sin(1.97*t+7.71*seed)+0.177*s.stereo.x;
        bend.z=-0.113+shiver+0.13*sin(1.61*t+3.1*seed);
    } else if codes.y==2u {
        joint=vec3f(-0.09,0.16,0.);
        bend.z=-1.19*spread;
    } else if codes.y==3u {
        joint=vec3f(0.,0.301,0.079*side);
        p.z=side*(0.079+(abs(p.z)-0.079)*mix(0.719,1.,spread));
        p.x*=mix(0.59,1.,spread);
        let wrist=vec3f(0.,0.331,0.39*side);
        if abs(p.z)>0.39 {
            let tip=0.289*sin(10.1*t+seed*5.37+2.71*x-0.93)*spread;
            p=muRoll(p-wrist,-side*tip,0.,0.)+wrist;
            n=muRoll(n,-side*tip,0.,0.);
        }
        bend.x=-side*(stroke*spread-0.229*(1.-spread));
        bend.y=side*(1.068*(1.-spread)-shiver+0.061*spread);
        bend.z=0.05*(1.-spread);
    } else if codes.y==4u {
        joint=vec3f(-0.217,0.159,0.);
        bend.z=0.231*(1.-spread)+shiver;
        bend.y=side*0.211*spread;
    }
    p=joint+muRoll(p-joint,bend.x,bend.y,bend.z);
    n=muRoll(n,bend.x,bend.y,bend.z);
    let fixed=vec3f(0.,0.269*spread,0.);
    let pose=fixed+muRoll(p-fixed,roll,yaw,incline);
    n=muRoll(n,roll,yaw,incline);
    let size=c.span*mix(0.179+0.021*seed,0.037+0.049*seed,fly);
    let air=vec3f(1.43*x*c.span+0.17*sin(0.51*t+lane),
        0.431+0.173*lane+0.173*sin(1.7*t+5.97*x+lane)+0.14*perch.power,
        0.17+0.13*lane+0.413*sin(0.713*t+seed*7.19));
    let cross=vec3f(c.span*select(1.,-1.,x<0.),0.317+seed,1.01);
    let pos=mix(perch.p,air,fly)+cross*2.3*smoothstep(delay+3.97,delay+7.47,t);
    let music=vec3f(perch.power,perch.echo,perch.onset);
    return MuBird(muFilm(pos+pose*size,c),n,vec3f(point.xyz)*(2./32767.),music,codes);
}

@fragment fn muPlumage(p:MuBird)->@location(0) vec4f {
    let n=normalize(p.normal+vec3f(0.,0.,0.00001));
    let lambert=satur(dot(n,vec3f(-0.413,0.801,-0.41)));
    let sheen=sq(1.-abs(n.z));
    let oil=sin(7.5*n.y+3.091*n.x+11.*p.point.x+0.81*p.music.z);
    let tint=mix(vec3f(0.29,0.061,0.59),vec3f(0.009,0.77,0.793),0.5+0.5*oil);
    let flash=dot(p.music,vec3f(0.271,0.289,0.41));
    let light=pin(dot(n,normalize(vec3f(-0.57,0.631,0.51)))-1.,0.079);
    let q=turn(p.point.xy,0.37)*vec2f(24.,31.);
    let barb=vec2f(q.x+0.5*floor(q.y),q.y);
    let aa=max(fwidth(q.x),fwidth(q.y));
    let dart=fract(barb)-0.5;
    let dots=pin(dart.x,0.059+0.054*dart.y)*pin(dart.y,0.147)
        *(1.-smoothstep(0.13,0.671,aa));
    var dye=MU_INK+tint*(0.041+0.167*lambert+0.263*flash+light*0.341)
        +MU_COPPER*sheen*(lambert+0.091);
    if p.codes.y<=1u || p.codes.y==3u {
        dye+=MU_HONEY*dots*(0.091+0.147*flash+0.143*light);
    }
    if p.codes.x==1u { dye=MU_HONEY*(0.217+0.71*lambert+flash); }
    if p.codes.x==4u { dye=MU_HONEY*(1.317+flash); }
    if p.codes.x==0u && p.codes.y==1u {
        dye=MU_INK+MU_GAS*pin(dot(n,normalize(vec3f(0.36,0.45,0.8)))-1.,0.039);
    }
    if p.codes.y==3u && p.codes.w>0u {
        let tip=f32(p.codes.w)*0.143;
        dye+=mix(MU_GAS,MU_ROSE,tip)*flash*(0.17+0.571*sheen+0.21*tip);
    }
    return vec4f(dye,1.);
}

struct MuCable { @builtin(position) pos:vec4f, @location(0) @interpolate(perspective,centroid) glow:vec4f }
@vertex fn muWire(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->MuCable {
    let c=muDay();
    let x=2.83*(f32(v/2u)/384.-0.5)*max(1.,c.aspect*0.71);
    let sign=f32(v%2u)*2.-1.;
    let cord=muLine(c,x,f32(i)-2.);
    let life=0.47*cord.power+0.41*cord.echo+0.41*cord.onset;
    let p=cord.p+vec3f(0.,sign*(0.003+0.003*life)*mix(0.47,1.,c.pull)-c.climb*2.731,0.);
    return MuCable(muFilm(p,c),vec4f(sign,life,x,cord.echo));
}
@fragment fn muCopper(p:MuCable)->@location(0) vec4f {
    let r=p.glow;
    let tint=mix(MU_ROSE,MU_GAS,smoothstep(-0.77,0.77,r.z));
    let wire=MU_INK+0.067*MU_COPPER*(1.+r.x);
    return vec4f(wire+tint*sq(r.y)*1.71+MU_HONEY*sq(r.w)*0.311,1.);
}


// Two thousand and forty-eight birds occupy narrow adjoining drafts.
// They share a tangent with their neighbours, but keep their distance
// along the span, bank independently and carry different ages of sound.
struct MuFlock { @builtin(position) pos:vec4f, @location(0) @interpolate(perspective,centroid) color:vec3f }
@vertex fn muVic(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->MuFlock {
    let c=muDay();
    if c.time<4.7 { return MuFlock(vec4f(2.,2.,0.,1.),vec3f(0.)); }
    let lane=f32(i%128u);
    let rank=f32(i/128u);
    let a=seedAt(vec2f(lane+5.93,rank+0.231));
    let b=seedAt(vec2f(rank+0.39,lane+9.741));
    let key=(lane+0.5)/128.;
    let g=(rank+0.5)/16.;
    let x=2.*(key+(a-0.5)*0.0067)-1.;
    let mid=abs(x);
    let t=c.time;
    let u=g+(b-0.5)*0.049;
    let live=sampleHistory(key,0.);
    let past=sampleHistory(key,213.*g);
    let edge=sampleDetail(127.*key,0);
    let energy=0.47*live+0.73*past+0.49*edge.z;
    let lift=smoothstep(4.7+3.17*u,11.71+0.93*mid,t);
    let wave=0.71*t+4.137*x+2.11*u+c.drift;
    let curl=sin(wave);
    let volume=cos(1.91*wave+0.91*mid);
    let plume=0.073+0.653*(0.5+0.5*sin(1.183*t-4.73*x+c.drift));
    let rise=0.037+0.057*live+0.079*past;
    let stream=vec3f(
        x*1.551+0.19*curl+0.17*s.stereo.x,
        0.263*curl+plume*(0.59-u)+rise+0.047*(b-0.5),
        0.63*volume+(a-0.5)*0.217-0.73);
    let initial=vec3f(1.43*x+0.137*(u-0.5),-2.019-0.321*b,-1.031);
    let gather=mix(initial,stream,lift);

    // Primaries curl back individually. Broad, long beats propagate
    // along the wings, while the high-frequency edge picks out quills.
    let beat=1.71*t-2.27*mid+0.177*c.drift;
    let arch=(0.369+0.071*s.rhythm.x)*sin(beat)+0.033*c.gust;
    let fan=smoothstep(0.61,1.,mid);
    let quill=0.5+0.5*cos(113.71*mid);
    let wing=mix(0.103,0.273,smoothstep(0.,0.477,mid))-0.089*fan;
    let breadth=(0.39+0.073*sin(PI*mid)-0.143*fan)*(1.-smoothstep(0.891,1.079,mid));
    let edgeY=0.133*fan*(quill-0.54)*(1.-u)-0.041*u*(1.-fan);
    var figure=vec3f(
        1.421*x*(1.-0.071*sq(arch))-((0.117+0.133*fan)*u+0.061*(1.-mid))*sign(x),
        wing-breadth*u+mid*(0.087+arch)+edgeY+rise*0.49,
        0.073*(a-0.5)+0.31*mid*mid+0.19*u-0.571);
    if mid<0.141 {
        // A compact breast and an opening tail. Bank the head to one side.
        let top=smoothstep(0.69,0.97,u);
        let tail=1.-smoothstep(0.031,0.439,u);
        let beak=pin(u-0.897,0.036)*smoothstep(0.039,0.14,x);
        let width=0.141+0.149*tail-0.063*top;
        let fanX=width*x/0.141;
        figure=vec3f(
            fanX+top*(0.061+0.027*s.lead.x)+0.143*beak,
            -0.631+1.091*u+0.029*energy+0.023*sin(beat)-0.053*top*sq(x*7.1)+0.092*tail*sq(x*7.1),
            -0.29-0.141*tail+0.031*a);
    }
    let whole=turn(figure.xy,c.bank+0.047*sin(0.793*t+c.drift));
    figure=vec3f(whole.x+0.093*s.stereo.x,whole.y-0.049*sin(1.71*t-1.87),figure.z);
    let near=mix(gather,figure,c.join);
    let breakOut=c.release*(0.513+0.487*b);
    let flock=near+breakOut*vec3f(1.43*x,0.89*curl-0.23,3.091);
    let scale=0.0219+0.016*a+0.009*energy+0.059*breakOut+0.017*c.join*(1.-smoothstep(0.071,0.161,mid));
    let width=f32(v/2u)/3.-1.;
    let across=abs(width);
    let side=f32(v%2u)-0.5;
    let tip=smoothstep(0.31,1.,across);
    let flap=(0.45+0.15*live)*sin(t*6.41+5.171*a+2.37*x);
    let spread=across*(1.-0.347*sq(flap));
    let trim=0.291+0.67*(1.-smoothstep(0.,0.31,across))-0.253*tip;
    let delta=vec2f(sign(width)*spread,across*flap-0.31*tip+side*trim);
    let heading=mix(0.507*cos(wave),0.321*x+0.21*cos(beat),c.join);
    let bird=turn(delta,heading+0.391*(a-0.5))*scale;
    let cloud=vec3f(flock.xy*c.span+bird*c.span,flock.z);
    let shade=mix(MU_ROSE,MU_GAS,smoothstep(0.13,0.891,key));
    let bronze=MU_HONEY*sq(satur(flap+0.27))*0.61;
    let feather=mix(shade,bronze,0.331+0.231*u);
    let glimmer=0.23*sq(sin(PI*u+wave))+0.37*across;
    let plumeLine=pin(u-0.19-0.371*mid,0.13);
    let trimLine=MU_HONEY*pin(mid-0.087,0.041)*pin(u-0.891,0.041);
    let tint=MU_INK+feather*energy*(0.157+glimmer)+MU_HONEY*sq(energy)*0.119
        +mix(MU_GAS,MU_HONEY,x*0.5+0.5)*(0.19+0.43*c.join)*sq(0.83*live+edge.z)
        +c.join*(plumeLine*(0.037+0.717*past)*mix(MU_GAS,MU_ROSE,u)+trimLine*(0.57+s.lead.w));
    return MuFlock(muFilm(cloud,c),tint);
}
@fragment fn muGlint(p:MuFlock)->@location(0) vec4f {
    return vec4f(p.color,1.);
}

@fragment fn muTwilight(p:Pixel)->@location(0) vec4f {
    let c=muDay();
    let r=vec2f((2.*p.uv.x-1.)*c.aspect,1.-2.*p.uv.y);
    let q=turn(r,-c.bank*0.273)+vec2f(0.011*c.time,-0.07+0.189*c.climb);
    let air=vec2f(q.x-0.31,q.y+0.416);
    let d=length(air*vec2f(0.511,0.841));
    let sky=mix(vec3f(0.97,0.167,0.049),vec3f(0.132,0.043,0.351),smoothstep(-0.47,0.751,q.y));
    let gas=mix(vec3f(0.027,0.091,0.273),vec3f(0.051,0.967,1.51),satur(0.897-q.y));
    let night=mix(sky,gas,c.join*0.861);
    let wind=vec2f(q.x*1.731-0.067*c.time+0.37*c.drift, q.y*6.71+0.77*sin(q.x*1.49));
    let haze=noise2(wind)+0.53*noise2(2.83*wind)+0.231*noise2(wind*9.17);
    let illumination=0.031+0.973*pin(d,0.589);
    let cirrus=noise2(4.3*wind+0.781*haze)+0.43*noise2(9.61*wind);
    let plume=smoothstep(0.67,1.31,haze*0.591+cirrus*0.437);
    let lightCloud=MU_ROSE*0.21+MU_COPPER*illumination;
    var light=night*(0.097+1.073*haze)+MU_HONEY*illumination*(0.761+0.327*haze)*(1.-c.join*0.649);
    light=mix(light,lightCloud,plume*(0.43-0.19*c.join));
    light+=vec3f(0.12,0.19,0.471)*pin(q.y+0.41+0.113*cirrus,0.061)*c.join;
    // A range of receding hills. Irregular pinpoints in the windows
    // are keyed to the live pitch below that part of the skyline.
    let aa=max(fwidth(q.y),0.001);
    if q.y < -0.31 {
        let hills=vec2f(3.73*q.x,3.913+c.drift);
        let ridge=0.161*noise2(hills)+0.091*noise2(hills*2.713)
            +0.031*noise2(hills*7.31)+0.016*noise2(hills*19.37);
        let base= -0.673+ridge;
        let rim=vec3f(0.39,0.061,0.117)+MU_ROSE*0.073*haze+MU_COPPER*sq(0.83-ridge)*0.291;
        light=mix(light,rim,1.-smoothstep(base-aa,base+aa,q.y));
        let lightIn=amplitude(i32(127.*p.uv.x),0);
        for (var k=0u;k<3u;k++) {
            let f=f32(k);
            let x=q.x+0.013*c.time*f+0.517*c.drift;
            let pitch=35.-11.*f;
            let bay=floor(x*pitch);
            let block=seedAt(vec2f(bay,1.19+f));
            let roof=seedAt(vec2f(bay,18.19+f));
            let cross=abs(fract(x*pitch)-0.5);
            let spire=select(0.,(1.-smoothstep(0.021,0.17,cross))*0.051,roof>0.871);
            let gable=select(0.,0.067*(0.5-cross),roof>0.41);
            let heightY= -0.719+0.103*block+0.081*ridge-0.129*f+spire+gable;
            let cell=vec2f(x*pitch*5.,(heightY-gable-spire-q.y)*pitch*2.69);
            let windows=fract(cell);
            let lit=smoothstep(0.73,0.91,seedAt(floor(cell)))*pin(windows.x-0.5,0.19)*pin(windows.y-0.5,0.13);
            let body=vec3f(0.183,0.021,0.066)*(1.-0.43*f)+MU_INK+0.041*block*MU_ROSE;
            let warm=mix(MU_HONEY,MU_GAS,0.261*roof);
            let town=body+warm*lit*(0.591+lightIn*1.391);
            light=mix(light,town,1.-smoothstep(heightY-aa,heightY+aa,q.y));
        }
    }
    return vec4f(light,1.);
}
