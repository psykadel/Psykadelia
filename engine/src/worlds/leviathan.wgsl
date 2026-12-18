// Leviathan • a star-backed humpback swimming beneath a rippling surface.
// A wave of real drum energy travels from shoulder to flukes. The dorsal
// contour and its trails share the same moving spine as the animal.
struct Whale { center:vec2f, tilt:f32, yaw:f32, tail:f32, roll:f32, wave:f32, echo:f32 }
fn podHeading()->vec2f {
    return vec2f(select(1.,-1.,(u32(edition(36.))&1u)!=0u),1.);
}
fn whaleScale()->f32{
    let a=s.view.x/s.view.y;
    let square=smoothstep(0.577,0.991,a)*(1.-smoothstep(1.26,1.667,a));
    return 0.965-0.141*square;
}
fn pod()->Whale{
    let t=s.orbit.x;
    // The phase wraps every eight beats. Use whole turns on both fins.
    let beat=TAU*fract(s.wheel.y/8.);
    let wave=beat+0.419*t;
    let tail=0.247*cos(wave+0.043)+0.091*s.pose.z;
    let roll=0.177*sin(0.61*t)+0.151*s.poise.y;
    // Swim toward the surface in a tall window. The same pose
    // drives the skin, dorsal spectrum, reflected light and particles.
    let rise=1.-smoothstep(0.719,1.341,s.view.x/s.view.y);
    let drift=0.147*cos(0.319*t)+0.113*s.poise.x;
    let tilt=-0.197+drift*(1.-0.73*rise)-1.017*rise;
    let yaw=(0.907+0.065*cos(0.417*t)+0.031*s.chapter.w)*(1.-0.147*rise);
    // The shoulder rises against a downward stroke. Keep the flukes
    // inside the lens without zooming in and out on each beat.
    let fore=mix(-0.169+0.047*sin(t*0.31),-0.091-0.349*tail,rise);
    let lift=0.047+0.039*sin(wave-0.49)+0.057*s.poise.y;
    let center=vec2f(fore,lift-0.367*tail*(1.-rise));
    return Whale(center,tilt,yaw,tail,roll,wave,0.);
}
fn whalePose(p:vec2f,w:Whale)->vec2f{
    return (turn(p*vec2f(w.yaw,1.),w.tilt)+w.center)*podHeading()*whaleScale();
}
fn whaleArc(u:f32,w:Whale)->f32{
    let pump=0.041+0.041*s.pose.z;
    let phase=sin(w.wave-5.71*u+0.819);
    return -0.041+0.107*sin(PI*u)+w.tail*u*u+phase*u*pump+0.053*s.poise.z;
}
fn whaleRib(u:f32,w:Whale)->f32{
    let broad=sqrt(max(0.,1.-exp(-u*11.41)));
    let narrow=pow(max(0.,1.-u),0.976);
    let chest=0.299+0.041*s.poise.z;
    let head=0.071*pin(u-0.331,0.176);
    return broad*(0.039+narrow*(chest+head));
}
fn leviathanFold(x:f32,z:f32,note:f32)->Fold{
    let w=pod();
    let v=select(0.391+0.391*x,0.391+0.609*x,x>0.);
    let u=satur(v);
    let q=2.031*u-1.039;
    let center=whaleArc(u,w);
    let rib=whaleRib(u,w);
    let rise=0.881*note+0.119*s.poise.z*pin(u-0.29,0.067);
    let flow=0.043*sin(13.*u+0.713*s.orbit.x+5.419*z);
    let angle=3.19*z;
    let vY=(rib*0.891+rise+0.061+flow)*cos(angle);
    let vX=0.091*note*cos(21.*u)+0.31*z*pin(u-0.61,0.31);
    let p=whalePose(vec2f(q+vX,center+vY),w);
    return Fold(p,0.477+0.219*sin(u*PI)+0.31*flow,4.917*x+5.23*z);
}
fn leviathanOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let w=pod();
    let t=s.orbit.x;
    let v=2.031*u-1.039;
    let arc=whaleArc(u,w);
    let angle=11.37*u+2.137*k+0.471*t;
    let y=arc+whaleRib(u,w)*sin(angle)*(0.319+0.58*k+0.21*note)+scatter;
    return whalePose(vec2f(v,y),w);
}
struct Abyss { navy:vec3f, teal:vec3f, sun:vec3f, coral:vec3f }
fn oceanGlass()->Abyss{
    let phase=0.5-0.5*cos(2.419*edition(36.));
    let navy=mix(vec3f(0.003,0.011,0.071),vec3f(0.047,0.003,0.059),phase);
    let teal=mix(vec3f(0.007,0.797,1.339),vec3f(0.381,0.117,1.617),phase);
    let sun=vec3f(1.083,1.471,1.194);
    let coral=vec3f(1.631,0.117,0.376);
    return Abyss(navy,teal,sun,coral);
}
fn bubbleNet(p:vec2f,t:f32,l:Abyss,w:Whale)->vec3f{
    let q=turn(p-w.center,0.17-0.41*w.tilt)*vec2f(0.674,1.);
    let r=length(q);
    if r<0.363 || r>1.317{return vec3f(0.);}
    let a=atan2(q.y,q.x);
    let lift=0.043*sin(3.*a+t*0.41)+0.031*sin(5.*a-t*0.337);
    let push=0.093*s.pose.z+0.037*s.pose.y;
    let depth=r-0.791-lift-push;
    let lane=floor(depth/0.261+0.5);
    if abs(lane)>1.{return vec3f(0.);}
    // Opposing slants on adjoining rings give the bass push a
    // slight apparent turning motion without spinning the view.
    let slant=select(-1.,1.,lane==0.);
    let dr=depth-0.261*lane;
    let cells=25.+2.*f32(u32(edition(36.))%4u)+lane*7.;
    let travel=a*0.159154943+0.0087*t+slant*0.009*sin(0.31*t);
    let u=travel*cells+0.31*lane;
    let cell=floor(u+0.5);
    let theta=(cell-0.31*lane)*TAU/cells;
    let along=(u-cell)*0.201;
    if abs(dr)>0.111 || abs(along)>0.089 {return vec3f(0.);}
    // Repeat the spectrum on both sides, including on the return trip.
    let pitch=0.5+0.493*cos(4.*theta+1.744*lane+2.793*edition(36.));
    let beat=sampleDetail(127.*pitch,0);
    let stereo=1.+0.53*(2.*beat.x-1.)*clamp(3.*p.x*podHeading().x,-1.,1.);
    let power=satur(stereo*(0.811*beat.w+0.713*beat.z));
    let glimmer=cos(7.*theta+t*0.351+1.41*lane);
    let size=0.033+0.019*glimmer+0.009*s.chapter.w+0.014*power;
    let tilt=0.527*slant+0.217*sin(7.*theta-0.381*t);
    let plumb=dr+0.031*sin(11.*theta+0.31*t);
    let local=turn(vec2f(along,plumb),tilt);
    let xy=local*vec2f(1.16,0.893);
    let shell=length(xy)-size;
    let pixel=(fieldPixel()/whaleScale());
    let rim=thread(shell,0.0023,pixel);
    let tint=0.117+1.037*power+0.391*sq(0.5+0.49*glimmer);
    let spec=satur(0.41+0.51*local.y/size);
    let gleam=thread(length(local-size*vec2f(-0.37,0.61)),0.0037,pixel);
    let pearl=l.sun*((0.061+0.71*spec)*rim+0.93*gleam);
    let halo=pin(length(local+size*vec2f(-0.11,0.493)),size*0.41);
    let ribbon=(0.051+0.19*spec)*halo;
    let glow=pin(shell,0.021)*0.103+ribbon;
    let jewel=mix(l.coral,l.teal,0.5+0.451*glimmer);
    let fade=(1.-smoothstep(0.059,0.111,abs(dr)))*(1.-smoothstep(0.067,0.089,abs(along)));
    let fog=smoothstep(0.363,0.46,r)*(1.-smoothstep(1.17,1.317,r));
    return (pearl+jewel*glow)*(fade*tint*fog);
}
fn cathedralSea(p:vec2f,t:f32,l:Abyss,band:f32)->vec3f{
    let edge=0.921+0.039*sin(2.41*p.x+0.21*t)+0.029*sin(7.71*p.x+0.63*t);
    let down=edge-p.y;
    let d=abs(down);
    var ceiling=0.;
    if d<0.691 {
        let horizon=1./(0.153+d);
        let v=vec2f(0.671*p.x*horizon+0.113*t,horizon+0.293*t);
        let current=noise2(v*3.127);
        let ripples=noise2(v*7.389+current*1.67);
        let water=0.189+0.719*sq(0.67*current+0.33*ripples);
        let caustic=pin(ripples-0.691,0.041);
        ceiling=(water+0.391*caustic)*pin(d,0.107)*(1.-smoothstep(0.43,0.691,d));
    }
    let shaft=(p.x+0.317)/(2.07+abs(0.921-p.y))+0.031*sin(t*0.371);
    let caul=noise2(vec2f(32.71*shaft,t*0.191));
    let veil=0.5+0.499*sin(261.41*shaft+caul*4.9+0.57*t);
    let energy=0.837*caul+0.163*veil;
    let ray=energy*energy*energy;
    let light=0.41*ray*(0.37+0.731*band)+0.149;
    let wide=pin(shaft,0.413);
    let falloff=wide*exp(-1.337*d);
    let blue=mix(l.teal,l.sun,satur(0.43*wide+0.127*band));
    let back=l.navy*(0.39+1.21*wide)+l.teal*0.071*falloff;
    let sun=blue*(light*falloff+ceiling*wide);
    let beam=pin(shaft+0.031*veil,0.037);
    return back+sun+l.teal*0.048*beam;
}
fn flukes(p:vec2f,w:Whale,l:Abyss,bg:vec3f)->vec3f{
    let dx=p.x-0.971;
    if abs(dx)>0.79{return bg;}
    let tail=whaleArc(1.,w);
    let delta=turn(vec2f(dx,p.y-tail),0.119-1.27*w.tail);
    let flex=0.863+0.27*sin(w.wave-0.37);
    let span=select(0.87,1.,delta.y>0.)*flex*0.41;
    let y=delta.y/span;
    let u=abs(y);
    if u>1.05 || abs(delta.x)>0.71{return bg;}
    let v=min(u,1.);
    let x=delta.x-(0.071+w.roll)*y;
    let rib=pow(v,1.51);
    let bow=0.403*rib-0.101;
    let nick=0.053*pin(v,0.09);
    let lace=0.009*sq(cos(29.43*v))*v;
    let lip=bow+0.219*sqrt(1.-v)*(1.+0.294*sin(4.51*v))-nick+lace;
    let d=max(max(bow-x,x-lip),span*(u-1.));
    if d>0.017{return bg;}
    let pixel=(fieldPixel()/whaleScale())*select(1.,4.,w.echo>0.);
    let edge=thread(d,0.0047,pixel);
    let across=satur((x-bow)/max(0.031,lip-bow));
    let pool=cos(11.31*u+4.37*across+w.wave);
    let silver=smoothstep(-0.1,0.73,y);
    let satin=sin(PI*across);
    let fillet=pin(across-0.327-0.137*pool,0.091);
    let glint=pin(sin(17.41*u+9.71*across+pool),0.23);
    let spot=dust(delta*23.,s.orbit.x);
    let base=mix(l.teal,l.coral,sq(v))*0.219*(0.3+0.7*satin);
    let glow=l.sun*(0.41*edge+0.27*fillet+0.047*glint+0.641*spot);
    let pigment=l.navy+base+glow*(0.77+0.57*silver);
    return mix(bg,pigment,1.-smoothstep(-pixel*1.63,pixel,d));
}
fn pectoral(p:vec2f,w:Whale,l:Abyss,bg:vec3f)->vec3f{
    if p.x< -0.391 || p.x>1.251{return bg;}
    let root=vec2f(-0.229,whaleArc(0.399,w)-0.051);
    let angle=-0.697-0.321*cos(w.wave+0.731)+0.363*w.roll;
    let q=turn(p-root,-angle);
    let reach=0.91+0.03*w.roll;
    let u=satur(q.x/reach);
    let bump=sin(3.671*u);
    let height=0.171*bump-0.081*u+0.061*w.roll;
    let y=q.y+height;
    let width=(0.077+0.103*sin(PI*u))*pow(1.-u,0.621);
    let neck=smoothstep(0.04,0.179,u)*(1.-smoothstep(0.87,1.,u));
    let tab=0.016*sq(cos(29.17*u))*neck;
    let d=max(max(abs(y)-width-select(0.,tab,y<0.),-q.x),q.x-reach);
    if d>0.017{return bg;}
    let pixel=(fieldPixel()/whaleScale())*select(1.,4.,w.echo>0.);
    let v=y/max(width,0.029);
    let grit=noise2(vec2f(39.1*u,1.97*v));
    let oar=sin(8.73*u-4.47*v+0.91*grit+w.wave);
    let arch=sin(23.71*u+6.21*v+oar);
    let edge=thread(d,0.0031,pixel);
    let shine=pin(v+0.453-0.221*oar,0.133);
    let pearl=sin(6.17*u+1.171*v+0.87*oar);
    let shell=mix(l.sun,l.coral,0.5+0.493*pearl);
    let fleck=pin(arch-0.123,0.271)*satur(1.-sq(v));
    let spray=dust(q*vec2f(24.1,31.41),s.orbit.x);
    let trim=l.teal*(0.117+0.279*shine+0.071*grit);
    let glint=l.sun*(0.61*edge+0.441*spray+0.131*fleck);
    let silk=0.079+0.213*sq(0.51+0.47*arch);
    let fin=l.navy+glint+trim+shell*silk*(0.47+0.43*grit);
    let amount=(1.-smoothstep(-1.81*pixel,1.1*pixel,d))*smoothstep(0.,0.111,q.x);
    return mix(bg,fin,amount);
}
fn dreamWhale(p:vec2f,w:Whale,l:Abyss,bg:vec3f)->vec3f{
    if p.x< -1.06 || p.x>1.27 || p.y>0.859 || p.y< -1.33{return bg;}
    let u=satur((p.x+1.039)/2.031);
    let y=whaleArc(u,w);
    let width=whaleRib(u,w);
    let dy=p.y-y;
    let tooth=0.091*pin(u-0.679,0.024);
    let fin=tooth*smoothstep(0.579,0.681,u);
    let bumps=smoothstep(0.01,0.041,u)*(1.-smoothstep(0.133,0.317,u));
    let ridge=0.007*bumps*sq(cos(84.41*u));
    let upper=width*(0.881-0.317*bumps)+fin+ridge;
    let d=max(max(dy-upper,-width-dy),max(-1.039-p.x,p.x-0.997));
    if d>0.011{return pectoral(p,w,l,bg);}
    let h=dy/max(0.001,width);
    let mouth=-0.171+0.439*cos(8.779*u+0.19);
    let opening=h-mouth;
    let lip=1.-smoothstep(0.307,0.517,u);
    let t=s.orbit.x;
    let pixel=(fieldPixel()/whaleScale())*select(1.,4.,w.echo>0.);
    let flare=radialWake(u);
    // The jaw hears the live note first. The same pitch, bend and
    // articulation unroll behind it along the curvature of the ribs.
    let note=phraseAt(w.echo+37.*max(0.,u-0.139));
    let power=smoothstep(0.15,0.739,note.y);
    let slope=clamp((note.x-0.33)*2.1,-0.42,0.46);
    let v=clamp(dy/max(0.001,select(width,upper,h>0.)),-1.,1.);
    let z=sqrt(max(0.,1.-sq(v)));
    let facet=1.-z;
    let roll=w.roll*0.79;
    let turnY=v*cos(roll)-z*sin(roll);
    let shoulder=1.-exp(-17.*u);
    let phase=0.591*t+0.42*s.poise.x;
    let sheet=0.67*turnY+0.19*facet+0.13*cos(5.51*u+phase);
    let river=vec2f(11.3*u+0.971*z+0.31*sin(phase),3.79*sheet);
    let cloud=noise2(river);
    let ink=cloud+noise2(2.1*river+vec2f(cloud,t*0.113))*0.31;
    let wash=0.5+0.5*sin(4.13*turnY+6.21*u-1.37*ink+0.39*t);
    let sky=mix(l.teal,l.coral,wash);
    let edge=thread(d,0.004,pixel);
    let shine=pin(sheet-0.363+0.041*ink,0.059+0.079*ink);
    let rim=pin(sheet-0.441+0.061*ink,0.013+0.023*ink);
    let foam=6.71*sheet+5.331*ink+19.71*u+0.43*t;
    let glass=0.5+0.5*sin(foam+1.97*sin(9.1*turnY-1.319*ink+0.31*t));
    let flecks=dust(vec2f(39.7*u,9.41*turnY),t);
    let shadow=smoothstep(-0.61,0.477,v)*shoulder;
    let back=l.navy*(0.639+0.619*z)+sky*(0.033+0.117*sq(ink)+0.17*glass+0.081*flare)*(0.391+shadow);
    let ray=thread((sheet-0.37+0.19*glass)*width,0.0031,pixel);
    let silverWave=0.133*shine+0.181*rim+0.29*ray;
    let oil=mix(l.sun,l.teal,0.317+0.317*glass)*silverWave*shadow;
    let moon=l.sun*(flecks*(0.86+flare)+edge*0.361)+sky*facet*0.37;
    let melody=0.054+slope*power+0.121*sin(11.41*u+phase+note.z);
    let duet=0.149+0.08*sin(23.*u-1.31*t);
    let dir=(turnY-melody);
    let guide=thread(dir*width,0.006,pixel);
    let answer=thread((abs(dir)-duet)*width,0.0031,pixel);
    let chorus=power*(0.869+0.491*note.w)*smoothstep(0.09,0.28,u)*(1.-smoothstep(0.73,0.96,u));
    let gold=vec3f(1.59,0.741,0.093);
    let voice=(gold*(0.231*pin(dir,0.13)+0.491*guide)+l.sun*0.313*answer)*chorus;
    let current=sin(23.41*u-0.331*t+7.91*sheet);
    let eyelet=0.09*current+0.371*sin(sheet*11.39+0.387*t)+0.131*ink;
    let coral=pin(eyelet,0.031);
    let filigree=0.163*coral+0.093*pin(abs(eyelet)-0.1,0.023);
    let skin=back+moon+oil+voice+mix(l.coral,l.teal,glass)*filigree;
    let throat=smoothstep(-0.069,0.073,-opening)*lip;
    let fold=clamp(-opening/(1.+mouth),0.,1.);
    let ribs=sin(31.1*fold+1.91*cos(u*6.11)+0.77*sin(w.wave-4.7*u));
    let groove=pin(ribs-0.59,0.23);
    let pearl=0.076+0.14*sq(fold)+0.081*groove+0.081*z;
    let pleats=l.navy*0.619+mix(l.teal,l.sun,0.517)*pearl*(0.411+0.713*z);
    let lift=l.sun*(0.057+0.092*power)*groove;
    let throatLight=0.319+0.217*slope;
    let breath=gold*power*pin(fold-throatLight,0.147)*smoothstep(0.02,0.19,u)*0.127;
    let belly=mix(skin,pleats+lift+breath,throat);
    let silver=l.sun*(0.337*edge+0.389*thread(opening*width,0.005,pixel)*lip);
    let iris=p-vec2f(-0.443,whaleArc(0.293,w)-0.059);
    let eye=oval(iris,vec2f(0.042,0.034));
    let ring=length(iris);
    let amber=gold*(0.109+0.431*pin(ring-0.023,0.006));
    let gaze=mix(l.navy*0.127,amber,smoothstep(0.016,0.024,ring));
    let glint=l.sun*1.071*pin(length(iris+vec2f(0.008,-0.01)),0.004);
    let socket=1.-smoothstep(0.011,0.059,eye);
    let lid=l.sun*0.47*thread(eye,0.003,pixel);
    let paint=mix((belly+silver)*(1.-0.83*socket),gaze,1.-smoothstep(-0.007,0.001,eye))+glint+lid;
    let body=mix(bg,paint,(1.-smoothstep(-0.007,0.003,d))*(1.-smoothstep(0.96,1.,u)));
    return pectoral(p,w,l,body);
}
@fragment fn leviathan(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,31u);
    if q.gain<=0.{return vec4f(0.);}
    let w=pod();
    let t=s.orbit.x;
    let l=oceanGlass();
    let waterline=q.p*podHeading()/whaleScale();
    let p=turn(waterline-w.center,-w.tilt)/vec2f(w.yaw,1.);
    let horizon=0.41+0.59*smoothstep(0.297,0.97,s.view.x/s.view.y);
    let water=cathedralSea(q.p*vec2f(1.,horizon),t,l,q.band)+bubbleNet(waterline,t,l,w);
    // The calf follows the first voice by 19 rows (about 320 ms).
    // Delay just its reply, not the singer on the live spectrum.
    var small=w;
    small.tail=-0.231*sin(w.wave+0.73);
    small.wave=w.wave+2.47;
    small.echo=19.;
    let ratio=0.267+0.023*sin(0.41*t);
    let calf=turn(waterline-vec2f(-0.617+0.079*sin(0.317*t),-0.561+0.057*sin(w.wave-0.91)),0.117)/ratio;
    var backdrop=water;
    if abs(calf.x)<1.76 && abs(calf.y)<1.35{
        let wake=flukes(calf,small,l,water);
        backdrop=mix(water,dreamWhale(calf,small,l,wake),0.497);
    }
    let tail=flukes(p,w,l,backdrop);
    let giant=dreamWhale(p,w,l,tail);
    return expose(q,giant);
}
