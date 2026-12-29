// Nightfall. Unzip a sunset to let in a different sky. The two
// stringers interlock below the runner. Notes climb their teeth,
// then travel out along the weft in both landscapes.
const NF_INK=vec3f(0.019,0.011,0.081);
const NF_VIOLET=vec3f(0.093,0.013,0.171);
const NF_WINE=vec3f(0.313,0.013,0.177);
const NF_CLAY=vec3f(0.813,0.057,0.079);
const NF_POPPY=vec3f(1.341,0.121,0.033);
const NF_MAIZE=vec3f(1.551,0.619,0.057);
const NF_SILK=vec3f(1.731,1.433,0.679);
const NF_GOLD=vec3f(1.73,0.917,0.147);
const NF_BRONZE=vec3f(0.337,0.119,0.067);
const NF_LAKE=vec3f(0.007,0.083,0.283);
const NF_JADE=vec3f(0.003,0.471,0.447);
const NF_ICE=vec3f(0.569,1.563,1.601);

struct NfPage {
    @builtin(position) pos:vec4f,
    @location(0) p:vec2f,
    @location(1) notes:vec4f,
    @location(2) timbre:vec4f,
    @location(3) pull:vec4f,
    @location(4) hits:vec4f,
}

fn nfFlash(id:u32,delay:f32)->f32 {
    let age=s.marks[2u*id]-delay;
    return dot(s.marks[2u*id+1u],vec4f(1.)/(1.+113.*age*age));
}
@vertex fn nfSeam(@builtin(vertex_index) i:u32,@builtin(instance_index) j:u32)->NfPage {
    let t=s.special.y;
    let spin=0.371*s.special.z;
    let u=f32(i/2u)/32.-1.;
    let y=f32(j+i%2u)/128.;
    let pos=vec4f(u,2.*y-1.,0.,1.);
    let p=vec2f(0.5*u*s.view.x/s.view.y,y);
    let reach=abs(u);
    let now=sampleHistory(y,0.);
    let old=sampleHistory(y,9.+149.*reach);
    let head=sampleDetail(y*127.,0);
    let tail=detailHistory(y,9.+149.*reach);
    let live=now*(1.+u*(head.x-0.5));
    let echo=old*(1.+u*(tail.x-0.5));
    let notes=vec4f(live,echo,head.z,now*head.y);
    let body=0.5*head.w+0.25*(sampleDetail(y*127.+3.,0).w+sampleDetail(y*127.-3.,0).w);
    let timbre=vec4f(body,tail.w,tail.z,old*tail.y);
    let fall=smoothstep(1.7,12.7,t);
    let rise=smoothstep(14.71,24.91,t);
    let order=fall-rise;
    let beat=TAU*fract(s.wheel.y/4.);
    let drum=nfFlash(0u,0.);
    let slide=0.857-0.577*order+0.037*rise;
    // A tap pushes the tab towards its channel. Let it swing
    // back through the centre once before the impulse dies away.
    let age=s.marks[2];
    let tap=dot(s.marks[3]*s.side[1],sin(13.*age)*exp(-4.7*age));
    let swing=0.29*sin(beat)+0.17*sin(1.97*t+spin)+0.63*s.stereo.x+0.43*tap;
    let yoke=slide+0.007*sin(beat*2.)-0.009*drum+0.013*s.gesture.x;
    let pull=vec4f(yoke,order,swing,drum);
    let bass=nfFlash(0u,0.63*reach);
    let snare=nfFlash(1u,0.537*abs(y-yoke));
    let treble=nfFlash(2u,0.317*abs(y-yoke));
    let hits=vec4f(bass,snare,treble,nfFlash(1u,0.));
    return NfPage(pos,p,notes,timbre,pull,hits);
}

fn nfFill(d:f32,px:f32)->f32 {
    return 1.-smoothstep(-0.71*px,0.71*px,d);
}

fn nfRect(q:vec2f,h:vec2f,rounding:f32)->f32 {
    let b=abs(q)-h+rounding;
    return length(max(b,vec2f(0.)))+min(max(b.x,b.y),0.)-rounding;
}

// A saguaro cut in a single stencil. Offset arms grow into the stem.
fn nfCactus(v:vec2f,h:f32)->f32 {
    let l=vec2f(-0.231,0.563);
    let r=vec2f(0.197,0.393);
    let trunk=nfRect(v-vec2f(0.,0.41),vec2f(0.053,0.591),0.052);
    let left=nfRect(v-l,vec2f(0.039,0.147),0.039);
    let right=nfRect(v-r,vec2f(0.041,0.19+0.071*h),0.041);
    let bend=vec2f(v.x,v.y-select(l.y,r.y,v.x>0.));
    let hook=abs(length(vec2f(bend.x,min(bend.y,0.)))-select(-l.x,r.x,v.x>0.));
    let arms=min(min(left,right),max(hook-0.04,bend.y));
    return roundJoin(trunk,arms,0.031);
}

fn nfMesa(x:f32,f:f32)->vec2f {
    let edge=abs(x);
    let d=edge+0.011*sin(61.*x+f)+0.013*sin(f);
    let shelf=0.239*satur(0.81+(0.153-d)*51.);
    let rim=0.051*satur(1.+(0.069-abs(x+0.034))*97.);
    let tower=0.163*satur(1.+(0.026-abs(x-0.213))*39.);
    let strata=0.961+0.23*sin(f+0.71);
    let top=0.179-0.23*d+max(shelf+rim,tower)*strata+0.081*pin(d-0.147,0.079);
    let face=0.71*noise2(vec2f(x*59.,f))+0.17*sin(x*87.+f)+x;
    return vec2f(top,face);
}

fn nfSunset(q:vec2f,zoom:f32,sheet:NfPage,px:f32)->vec3f {
    let t=s.special.y;
    let phase=0.31*s.special.z;
    let n=sheet.notes;
    let y=q.y;
    let x=q.x;
    let dawn=smoothstep(10.11,21.47,t);
    let wind=0.019*t;
    let disk=vec2f(x,y-0.667+0.053*sin(0.251*t+phase))/zoom;
    let r=length(disk);
    let sun=0.239+0.013*sheet.pull.w+0.011*sheet.timbre.x;
    let a=atan2(disk.y,disk.x+0.000001);
    let stripe=sin(27.*a+0.53*t+phase+0.43*sheet.timbre.y);
    let flash=0.5+0.5*sin(r*83.-3.93*t+0.19*n.x);
    let spokes=smoothstep(-0.07,0.07,stripe+0.53);
    let halo=pin(r-sun,0.037);
    let sky=mix(NF_POPPY,vec3f(0.169,0.011,0.231),dawn);
    let low=mix(NF_MAIZE,NF_POPPY,dawn);
    let grade=smoothstep(0.361,1.079,y);
    let light=mix(low,sky,grade);
    let pressure=0.23*n.x+0.153*n.y+0.19*n.z;
    var col=light*(0.69+pressure+0.113*spokes+0.179*flash*n.y+0.27*sheet.timbre.w*spokes);
    col+=NF_GOLD*halo*(0.113+0.491*sheet.hits.y+0.37*n.w);
    let cut=abs(fract(disk.y*59.)-0.5);
    let slats=smoothstep(-0.07,0.07,cut+0.16+1.61*disk.y);
    let sunInk=mix(NF_MAIZE,NF_SILK,satur(0.671+disk.y+0.231*n.y));
    col=mix(col,sunInk*(0.83+pressure),slats*nfFill((r-sun)*zoom,px));

    // Three passes of ink for the cliffs. The long shadows and
    // narrow lit faces share an outline.
    let ridge=0.181+0.14*noise2(vec2f(5.*x,3.9))+0.077*noise2(vec2f(17.*x,13.7));
    col=mix(col,NF_POPPY*(0.63+0.317*n.x),nfFill(y-ridge,px));
    let cliffs=x/max(0.57,zoom)+0.057*sin(0.137*t+phase);
    let block=floor(cliffs);
    let facing=sign(block+0.5);
    let mesa=nfMesa(fract(cliffs)-0.5+0.013*facing,13.7*block);
    let summit=mesa.x+0.119*noise2(vec2f(1.7*cliffs,7.31));
    let stepped=0.917+0.083*floor(3.*noise2(vec2f(11.*x,47.*y)))-0.19*y;
    let slope=mesa.y+0.17*noise2(31.*q)-0.53;
    let red=mix(NF_WINE,NF_CLAY,nfFill(slope,35.*px));
    col=mix(col,red*(stepped+0.39*n.y+0.23*n.w),nfFill(y-summit,px));
    let plain=0.163+0.119*noise2(vec2f(3.*x-wind,11.7));
    let flow=pin(y-plain,0.007)+0.57*pin(y-plain+0.039,0.004);
    let rock=NF_VIOLET+NF_CLAY*(0.17+0.27*flow)*(0.77+n.x+sheet.hits.x);
    col=mix(col,rock,nfFill(y-plain,px));

    let grove=x/(0.47*zoom)+0.14*sin(wind+phase);
    let lot=floor(grove);
    let seed=seedAt(vec2f(lot,7.131));
    let h=(0.211+0.23*seed+0.039*sheet.hits.x)*zoom;
    let dx=(fract(grove)-0.5+0.231*(seed-0.5))*0.47*zoom;
    let sand=0.135+0.031*sin(5.37*x+0.137*t)+0.027*noise2(vec2f(x*11.,phase));
    let cactus=nfCactus(vec2f(dx-0.031*(y-0.117)*sin(t+lot),y-0.097)/h,seed)*h;
    let field=min(y-sand,cactus);
    let shrubs=NF_INK*(0.79+0.27*n.y)+NF_WINE*(0.39*n.x+0.41*n.w);
    let rim=pin(field+0.003,0.0031)*(0.13+0.491*sheet.hits.x);
    return mix(col,shrubs+NF_POPPY*rim,nfFill(field,px));
}

// Big hand-cut stars among the pinholes. The live attack
// touches a tooth, then reappears here as a travelling twinkle.
fn nfSparkle(p:vec2f,sheet:NfPage,px:f32)->f32 {
    let grid=7.71*p;
    let seed=seedAt(floor(grid)+s.special.z);
    let size=smoothstep(0.51,0.87,seed);
    let tilt=0.39*sin(71.*seed+0.419*s.special.y);
    let centre=0.53*(fract(173.*vec2f(seed,seed*3.13))-0.5);
    let q=abs(turn(fract(grid)-0.5-centre,tilt));
    let radius=0.043+0.071*sheet.hits.z+0.117*sheet.timbre.z+0.039*sheet.notes.y;
    let blade=0.39*max(q.x,q.y)+1.73*min(q.x,q.y)-min(0.081,0.43*radius);
    return size*nfFill(blade,10.*px);
}

fn nfAlps(p:vec2f,zoom:f32,sheet:NfPage,px:f32)->vec3f {
    let t=s.special.y;
    let phase=0.91*s.special.z;
    let n=sheet.notes;
    let y=p.y;
    let x=p.x/zoom;
    let drift=0.019*t+0.067*sin(0.39*t+phase);
    let night=mix(NF_LAKE,NF_INK,smoothstep(0.49,1.02,y));
    let moon=vec2f(x-0.093*sin(0.311*t), (y-0.749)/zoom);
    let r=length(moon);
    let radius=0.131+0.017*sheet.timbre.x;
    let wind=0.031*sin(2.7*x-t+phase);
    let ribbon=y-0.803+0.137*cos(3.71*x+0.49*t)+wind+0.031*sheet.timbre.x;
    let rays=noise2(vec2f(x*119.+phase+0.7*t+y*7.,y*4.7));
    let roll=pin(ribbon,0.023)+0.67*pin(ribbon-0.071,0.091);
    let ice=mix(NF_JADE,NF_ICE,satur(0.731-ribbon+0.11*n.x));
    let aurora=roll*(0.059+0.31*sheet.hits.z+0.357*n.x+0.39*n.w+0.29*n.z);
    var col=night*(0.67+0.531*n.y)+ice*aurora*rays;
    let stars=dust((p+vec2f(drift,0.))*21.,t);
    col+=NF_ICE*stars*(0.917+1.9*sheet.hits.z+3.*n.x);
    let sparkle=nfSparkle(p+vec2f(0.13*drift,0.),sheet,px);
    col+=NF_GOLD*sparkle*(0.37+1.1*sheet.timbre.z+sheet.hits.z);
    let mask=moon-vec2f(0.151*sin(0.41*t+0.39),0.021);
    let eclipse=nfFill(length(mask)-0.117,px);
    let penumbra=pin(r-radius,0.019+0.053*sheet.hits.y);
    col+=NF_ICE*(0.093+0.19*n.x)*penumbra;
    let edge=pin(r-radius+0.003,0.0027);
    let disk=mix(NF_ICE*(0.631+0.371*n.x),NF_LAKE*(0.471+n.y),eclipse);
    col=mix(col,disk+NF_ICE*edge,nfFill(r-radius,px/zoom));

    // A bright snow face against a cool one on every peak.
    let saw=x+0.131*sin(0.317*t+phase);
    let seam=fract(1.491*saw+0.61)-0.5;
    let fold=abs(seam);
    let snow=0.611-0.591*fold+0.047*noise2(vec2f(29.*x,11.))+0.031*sheet.timbre.y;
    let white=y-0.523+0.039*sin(39.*x+13.*y+phase)+0.079*fold;
    let east=seam+0.077*noise2(vec2f(7.*x+11.*y,phase))-0.033;
    let shadow=mix(NF_LAKE,NF_JADE,nfFill(east,px));
    let lit=mix(NF_JADE,NF_ICE,nfFill(east,px));
    let granite=mix(shadow,lit,nfFill(-white,px));
    col=mix(col,granite*(0.671+0.33*n.y+0.311*sheet.hits.y+0.27*n.x),nfFill(y-snow,px));
    for (var i=0; i<2; i++) {
        let z=f32(i);
        let u=(x-0.031*t*z)*(23.-11.*z);
        let tree=seedAt(vec2f(floor(u),z+3.3));
        let hill=0.319-0.131*z+0.11*noise2(vec2f(x*5.+drift,13.*z));
        let crown=0.031+0.137*tree+0.071*z;
        let branch=(y-hill)/crown;
        let tips=abs(fract(u)-0.5);
        let fir=branch+1.931*tips-1.+0.137*fract(5.*branch);
        let line=nfFill(min(y-hill,fir*crown),px);
        let spruce=mix(NF_LAKE,NF_INK,z)+NF_JADE*(0.11+0.131*n.y+0.193*n.x);
        col=mix(col,spruce*(0.79+0.37*n.w+0.291*n.z),line);
    }
    return col;
}

// Metal is three inks plus a thin edge left unprinted. All parts
// catch the same reflected strips of sunset, including the hinge.
fn nfBrass(col:vec3f,d:f32,z:f32,light:f32,px:f32)->vec3f {
    let lamp=0.47*sin(z*213.)+0.53*sin(z*61.);
    let reflection=pin(lamp+0.39,0.27);
    let key=NF_GOLD*(0.67+0.613*lamp);
    let rim=pin(d+0.0023,0.0021);
    let grain=(0.79+light)*mix(NF_BRONZE,key,0.69+0.23*lamp);
    let shine=NF_SILK*(0.89*reflection+0.871*rim)*(0.53+light);
    let stroke=mix(col,NF_INK,nfFill(d-0.0021,px));
    return mix(stroke,grain+shine,nfFill(d,px));
}

// Arc length along one parabolic track. Measure the offset from
// the thread along the normal, then the tooth along its tangent.
// On straight sections the two sets alternate by half a pitch.
fn nfTeeth(col:vec3f,q:vec2f,k:f32,side:f32,sheet:NfPage,px:f32)->vec3f {
    let y=max(q.y,0.);
    let gap=k*y*y;
    let slope=2.*k*y;
    let scale=sqrt(1.+slope*slope);
    let along=min(q.y,0.)+0.5*y*scale+0.25*log(slope+scale)/k;
    let u=(side*q.x-gap)/scale;
    let pitch=0.041;
    let v=sheet.pull.x+along+slope*u+0.25*side*pitch;
    let step=(fract(v/pitch+0.5)-0.5)*pitch;
    var ink=col;
    if u>0.059 || u< -0.017 {
        return col;
    }
    let border=max(u-0.053,0.007-u);
    ink=mix(ink,NF_VIOLET,nfFill(border,px));
    let twill=pin(u-0.049,0.0013)+0.47*pin(u-0.037,0.0037);
    let stitches=smoothstep(-0.053,0.053,sin(v*391.))*pin(u-0.043,0.0017);
    ink+=NF_MAIZE*(0.317*twill+0.71*stitches)*nfFill(border,px);
    let body=nfRect(vec2f(u-0.021,step),vec2f(0.0129,0.0141),0.0051);
    let jaw=nfRect(vec2f(u-0.003,step),vec2f(0.0137,0.0061),0.003);
    let button=length(vec2f(u+0.0051,step))-0.0081;
    let tooth=min(body,min(jaw,button));
    let power=0.513*sheet.notes.x+0.39*sheet.notes.z+0.71*sheet.hits.y;
    return nfBrass(ink,tooth,u+step*0.51+v*0.13,power,px);
}

fn nfSlider(col:vec3f,q:vec2f,sheet:NfPage,px:f32)->vec3f {
    if length(q)>0.319 {return col;}
    let theta=sheet.pull.z;
    let pinion=vec2f(0.,0.017);
    let p=turn(q-pinion,-theta);
    let top=0.051+0.023*smoothstep(-0.019,0.037,q.y);
    let shell=nfRect(q-vec2f(0.,0.007),vec2f(top,0.071),0.019);
    let base=nfRect(q,vec2f(0.031,0.049),0.011);
    let spindle=nfRect(q-pinion,vec2f(0.019,0.037),0.009);
    let pivot=nfRect(p,vec2f(0.044,0.012),0.007);
    let pull=p+vec2f(0.,0.109);
    let wide=0.039+0.011*smoothstep(-0.019,0.039,-pull.y);
    let tag=nfRect(pull,vec2f(wide,0.119),0.011);
    let hole1=nfRect(p+vec2f(0.,0.037),vec2f(0.027,0.027),0.009);
    let hole2=nfRect(p+vec2f(0.,0.169),vec2f(0.033,0.037),0.011);
    let tab=max(tag,-min(hole1,hole2));
    let power=sheet.pull.w*0.23+sheet.hits.w*0.317+sheet.notes.x*0.237;
    let shadow=nfFill(min(tab,shell)-0.011,0.027);
    var ink=col*(1.-0.69*shadow);
    ink=nfBrass(ink,shell,q.x-0.53*q.y,power,px);
    ink=nfBrass(ink,base,q.x*0.53,power,px);
    ink=nfBrass(ink,min(pivot,tab),0.79*p.x+0.31*p.y+0.041*theta,power,px);
    let gem=abs(p.x)+abs(p.y+0.097)-0.023;
    let cut=mix(NF_JADE,NF_ICE,nfFill(p.x-0.39*(p.y+0.097),px));
    ink=mix(ink,NF_INK,nfFill(gem-0.004,px));
    ink=mix(ink,cut*(0.71+power),nfFill(gem,px));
    return nfBrass(ink,spindle,q.x-q.y*0.33,power,px);
}

@fragment fn nfPostcard(sheet:NfPage)->@location(0) vec4f {
    let p=sheet.p;
    let ratio=s.view.x/s.view.y;
    let zoom=clamp(0.937*ratio,0.551,1.);
    let q=(p-vec2f(0.,sheet.pull.x))/zoom;
    let px=1./s.view.y;
    let tension=1.+0.13*sign(q.x)*s.stereo.x+0.093*s.stereo.y;
    let k=(1.193+1.113*sheet.pull.y)*ratio*zoom*tension;
    let gap=k*sq(max(0.,q.y));
    let slope=2.*k*max(0.,q.y);
    let seam=(abs(q.x)-gap)*inverseSqrt(1.+slope*slope);
    let bend=0.31*smoothstep(0.,0.317,seam);
    let x=sign(q.x)*seam*zoom;
    let tug=0.07*sheet.timbre.x+0.1*sheet.notes.w;
    let fold=sin(53.*seam+0.79*sheet.timbre.y+0.17*s.special.y)*pin(seam,0.093);
    let uv=vec2f(x*(1.+bend)+0.009*fold,p.y+0.017*fold);
    var col:vec3f;
    if seam>0. {
        col=nfSunset(uv,zoom,sheet,px)*(1.+(0.33+tug)*fold);
    } else {
        col=nfAlps(p,zoom,sheet,px)*(0.39+0.61*smoothstep(0.,0.081,-seam));
    }
    // Rosette dots and rough paper, locked to the page.
    let dots=fract(turn(p,0.391)*117.)-0.5;
    let spot=nfFill(length(dots)-0.247,117.*px);
    let grain=seedAt(floor(p*773.));
    let print=0.929+0.219*grain-0.293*spot*(1.-smoothstep(0.23,0.51,117.*px));
    col=nfTeeth(col,q,k,1.,sheet,px/zoom);
    col=nfTeeth(col,q,k,-1.,sheet,px/zoom);
    col=nfSlider(col,q,sheet,px/zoom);
    return vec4f(col*print,1.);
}
