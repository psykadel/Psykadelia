// Formant. Four screened inks, in and out of register. Keep the
// voice's articulation, projected colour and the drummer's stamp
// independent. Late in the piece the stereo traces part the plates.
struct FoPrint {
    @builtin(position) pos:vec4f,
    @location(0) q:vec2f,
    @location(1) screen:vec2f,
    @location(2) contours:vec4f,
    @location(3) air:vec3f,
    @location(4) now:vec4f,
    @location(5) trail:vec4f,
    @location(6) pen:vec2f,
}

@vertex fn foColumn(@builtin(vertex_index) v:u32)->FoPrint {
    let t=s.special.y;
    let aspect=s.view.x/s.view.y;
    let uv=vec2f(f32(v/2u)/256.-1.,2.*f32(v%2u)-1.);
    let close=1.-smoothstep(0.071,7.03,t);
    let split=smoothstep(10.411,20.717,t);
    let seed=s.special.z*0.147;
    let swing=sin(0.399*t+seed);
    let full=max(0.681,1.227/aspect);
    let extent=full*(1.-0.441*close)+2.391*split;
    let page=vec2f(uv.x*aspect,uv.y);
    let origin=vec2f(-0.133*close+0.037*swing,-0.059+0.117*close+0.031*sin(0.71*t));
    let q=page*extent+origin;
    let voiced=satur(1.151*s.lead.z+0.233*s.lead.y);
    let shape=voiced*s.lead.w;
    let spread=voiced*(s.diction.x-0.47);
    let round=0.131*voiced-0.071*shape-0.173*spread;
    let span=1.-round+min(1.31,aspect*0.711)*split;
    let x=q.x/span;
    let key=satur(0.5+0.491*x);
    let f=key*127.;
    let now=sampleHistory(key,0.);
    let detail=sampleDetail(f,0);
    // Four successive impressions of the same frequency, stamped
    // above and below the live voice in order of arrival.
    let memory=vec4f(sampleHistory(key,11.),sampleHistory(key,41.),
                     sampleHistory(key,91.),sampleHistory(key,157.));
    let thrust=0.513*now+0.311*memory.x+0.231*detail.z;
    let b=satur(abs(x));
    let edge=1.-b*b;
    let bow=pin(b-0.237,0.149);
    let crest=pow(edge,1.271);
    let upper=crest*(0.171+0.057*bow+0.113*round);
    let lower=crest*(0.237+0.033*bow+0.097*shape);
    let seam=0.019+0.033*bow-0.029*b+(0.031+0.043*swing)*x;
    let sx=b/(0.807+0.213*spread+0.113*shape);
    let inner=pow(satur(1.-sx*sx),0.717);
    let lift=0.021+0.413*shape+0.119*s.diction.y+0.117*voiced*s.lead.x;
    let gap=inner*lift;
    let index=clamp(255.*key,1.,253.);
    let i=u32(index);
    let left=bands.waveform[i-1u]+bands.waveform[i+1u];
    let right=bands.waveform[i]+bands.waveform[i+2u];
    let stereo=mix(0.5*bands.waveform[i]+0.25*left,0.5*bands.waveform[i+1u]+0.25*right,fract(index));
    let rise=seam+0.273*gap+0.023*thrust*crest;
    let drop=seam-0.727*gap-0.013*thrust*crest;
    let outer=vec2f(rise+upper,drop-lower);
    let lines=vec4f(outer,rise,drop);
    let air=vec3f(shape,full,split);
    let dye=vec4f(now,detail.z,detail.x,detail.y*now);
    return FoPrint(vec4f(uv,0.,1.),vec2f(x,q.y),page,lines,air,dye,memory,stereo);
}

const FO_PAPER=vec3f(1.331,1.051,0.761);
const FO_BLACK=vec3f(0.005,0.003,0.017);
const FO_CYAN=vec3f(0.003,0.761,1.183);
const FO_ROSE=vec3f(1.371,0.013,0.131);
const FO_RED=vec3f(1.139,0.031,0.013);
const FO_YELLOW=vec3f(1.591,0.917,0.041);

// A clustered screen turns dots into diamonds, then into holes.
// Approximate the quantile of the two cosines so the transition
// at half tone is continuous and ink area follows plate density.
fn foDot(grid:vec2f,density:f32,aa:f32)->f32 {
    let fill=satur(density);
    let x=1.-2.*fill;
    let cut=x*(0.41709+abs(x)*0.61766-0.03475*x*x);
    let frequency=cos(TAU*grid);
    let spot=(frequency.x+frequency.y)*0.5;
    let k=1.93*aa;
    let cover=smoothstep(cut-k,cut+k,spot);
    let edge=smoothstep(0.,0.381*aa,min(fill,1.-fill));
    return mix(fill,cover,(1.-smoothstep(0.15,0.477,aa))*edge);
}

fn foProcess(p:FoPrint,base:vec3f)->vec3f {
    let grid=p.screen*49.;
    let coat=1.-clamp(base,vec3f(0.),vec3f(1.));
    let black=min(coat.x,min(coat.y,coat.z));
    let cmy=(coat-black)/max(0.0001,1.-black);
    let aa=max(0.001,0.597*fwidth(grid.x));
    let pan=0.217*(p.now.z-0.5)*p.now.x;
    let offset=vec2f(pan+s.stereo.y*0.127,p.now.w*0.237);
    let cyan=foDot(turn(grid,PI/12.)+offset,cmy.x,aa);
    let magenta=foDot(turn(grid,PI*5./12.)-offset,cmy.y,aa);
    let yellow=foDot(grid,cmy.z,aa);
    let key=foDot(turn(grid,PI*0.25),black,aa);
    let print=vec3f(1.)-vec3f(cyan,magenta,yellow);
    let sheet=mix(FO_PAPER*print,FO_BLACK,key);
    return 0.601*sheet+0.399*base;
}

fn foLip(p:FoPrint,y:f32,px:f32,up:bool)->vec3f {
    let x=p.q.x;
    let a=abs(x);
    let pair=select(p.contours.yw,p.contours.xz,up);
    let h=max(px,abs(pair.x-pair.y));
    let f=abs(y-pair.y)/h;
    let top=select(-1.,1.,up);
    let u=x*(1.+0.117*f);
    let bend=sin(7.31*u-top*1.3*f);
    let notch=noise2(vec2f(143.*u+0.391*bend,3.9*f));
    let relief=noise2(vec2f(47.*u,6.73*f-top*3.7));
    let shade=smoothstep(0.,0.511,f)*(1.-smoothstep(0.837,1.03,f));
    let edge=smoothstep(0.,0.059,f)*(1.-smoothstep(0.917,1.,f));
    let dye=mix(FO_ROSE,FO_RED,smoothstep(-0.291,0.631,x));
    let dark=vec3f(0.297,0.007,0.039);
    let light=0.131+0.671*shade+0.21*relief+0.247*p.now.x;
    var ink=mix(dark,dye,satur(light-0.319*a));
    let center=select(0.537,0.691,up)+0.147*bend+0.053*p.trail.y;
    let sparkle=pin(f-center,0.091)*smoothstep(0.31,0.817,notch);
    let hot=0.781+p.now.x+0.731*p.now.y+0.391*p.trail.x;
    let glaze=FO_PAPER*sparkle*hot*sq(1.-satur(a));
    let valley=0.311*pin(f-0.33,0.117)*smoothstep(0.413,0.953,relief);
    ink=ink*(1.-valley)+glaze+FO_YELLOW*(p.now.x+p.now.y)*0.09*notch;
    let outline=pin(f-0.933,0.033)*(p.trail.y+0.91*p.trail.z);
    ink+=FO_PAPER*outline*0.331;
    return mix(FO_BLACK,ink,satur(edge+0.039));
}

fn foEnamel(p:FoPrint,y:f32,px:f32)->vec3f {
    let q=p.q;
    let x=abs(q.x);
    let dark=vec3f(0.013,0.003,0.017);
    let reach=0.119+0.227*p.air.x;
    let enamel=0.103+0.61*sq(x);
    let tooth=abs(q.x+0.017)*(4.671+1.971*x);
    let ridge=abs(fract(tooth)-0.5);
    let join=0.026*smoothstep(0.33,0.51,ridge);
    let edge=0.044+0.019*p.air.x+0.179*x*x+join+0.022*q.x;
    let width=1.-smoothstep(0.417,0.611,x);
    let white=smoothstep(-px,px,y-edge)*width*(1.-smoothstep(0.441,0.523,ridge));
    let stain=FO_PAPER*(0.523+0.257*pin(y-edge,0.057)-enamel*0.713);
    let lower=pin(y+reach,0.037)*p.air.x;
    return mix(dark+FO_ROSE*lower*0.137,stain,white);
}

@fragment fn foPrint(p:FoPrint)->@location(0) vec4f {
    let grid=p.screen;
    let px=max(0.00017,0.871*fwidth(p.q.y));
    let t=s.special.y;
    let split=p.air.z;
    let a=abs(p.q.x);
    let height=mix(2.339*p.air.y+0.271,1.217,split);
    // Bend each stereo channel separately. Ease into the
    // common wash at both ends of a row to hide the join.
    let row=floor(p.q.y/height+0.563);
    let copy=satur(abs(row))*split;
    let lag=mix(p.trail.x,p.trail.z,satur(abs(row)-1.));
    let delay=mix(lag,mix(p.trail.y,p.trail.w,satur(abs(row)-1.)),step(0.,row));
    let upperVoice=row>0.;
    let wave=select(p.pen.y,p.pen.x,upperVoice);
    let bend=copy*(0.127*wave+0.053*sin(5.371*p.q.x+row*0.93+0.57*t));
    let local=p.q.y-row*height;
    let valley=smoothstep(0.31,0.497,abs(local/height+0.063));
    let amp=mix(1.,0.837+0.557*delay,copy);
    let y=mix((local-bend)/amp,local*1.37,valley);
    let q=vec2f(p.q.x,y);
    let upper=q.y>0.5*(p.contours.x+p.contours.y);
    let seam=0.5*(p.contours.z+p.contours.w);
    let exterior=length(vec2f(max(a-1.,0.),q.y-seam));
    let outline=select(max(q.y-p.contours.x,p.contours.y-q.y),exterior,a>=1.);
    let open=max(max(q.y-p.contours.z,p.contours.w-q.y),a-0.977);
    var mouth=FO_BLACK;
    if outline<px {
        let lip=foLip(p,q.y,px,upper);
        let teeth=foEnamel(p,q.y,px);
        mouth=mix(lip,teeth,1.-smoothstep(-px,px,open));
    }
    let paper=0.811+0.147*smoothstep(-1.,1.,grid.y);
    let pressure=2.*smoothstep(-0.131,0.131,q.y-seam)-1.;
    let press=0.091*pressure*(p.trail.y+0.43*p.trail.z);
    let angle=sin(3.77*q.x+0.47*t);
    let curve=length(q*vec2f(0.53,1.));
    let distance=mix(outline,curve,0.19);
    let ring=distance+0.041*angle-press-0.047*s.rhythm.z;
    let spray=sin(18.31*ring-0.671*t);
    let ext=mix(FO_YELLOW,FO_CYAN,0.513+0.453*spray);
    var background=mix(FO_CYAN,ext,0.53+0.41*split)*paper;
    let shadow=smoothstep(-0.039,0.013,outline)*pin(outline-0.029,0.063);
    background=mix(background,FO_BLACK,shadow*0.89);
    let rim=pin(outline-0.117,0.027)*(0.173+0.511*p.trail.y+0.711*p.now.x);
    background+=FO_PAPER*rim;
    let mask=1.-smoothstep(-px,px,outline);
    var base=mix(background,mouth,mask);
    let offset=select(base.bgr,base.gbr,upperVoice);
    let layers=select(offset,base.rbg,abs(row)>1.5);
    base=mix(base,layers,copy);
    let wash=0.47+0.33*cos(10.13*p.q.y+0.7*t+sin(4.11*p.q.x));
    let fringe=mix(FO_CYAN,FO_ROSE,wash)*0.57;
    let ink=foProcess(p,mix(base,fringe,valley*valley));
    return vec4f(ink,1.);
}
