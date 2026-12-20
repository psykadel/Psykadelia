// Majestic • a midnight elephant. Each ear fans out on its own stereo
// signal. The new spectrum runs over the crown, turns around the ears and
// opens into articulated arcs of old notes inside the pinnae.
struct Elephant { tilt:f32, lift:f32, breath:f32, pace:f32, wave:f32, curve:f32 }
fn elephant()->Elephant{
    let t=s.orbit.x;
    let pace=TAU*fract(s.wheel.y/8.);
    let wave=0.081*sin(0.513*t+0.411)+0.097*s.pose.z;
    let tilt=0.057*sin(pace)+0.067*s.poise.x;
    let lift=0.029*cos(pace+0.371)+0.029*s.pose.y;
    let breath=0.047*s.chapter.w+0.029*s.poise.z;
    let curve=sin(0.433*t+0.193)*0.39+0.27*s.pose.x;
    return Elephant(tilt,lift,breath,pace,wave,curve);
}
fn elephantPose(p:vec2f,f:Elephant)->vec2f{
    return turn(p,f.tilt)+vec2f(0.,f.lift);
}
fn earSpan(side:f32,f:Elephant)->vec2f{
    // The global lens already moves in the direction of the pan.
    // Keep the outer wire from moving several pixels on the same shift.
    let x=0.531+f.wave+0.043*side*s.stereo.x;
    return vec2f(x,0.571+f.breath+0.031*cos(f.pace+side));
}
fn earOrigin(side:f32,f:Elephant)->vec2f{
    return vec2f(0.757+0.59*f.wave+0.009*side*s.stereo.x,0.067+0.031*cos(f.pace+0.731*side));
}
fn earProfile(a:f32,f:Elephant)->f32{
    let broad=0.93+0.123*sin(a)+0.059*cos(a-0.267);
    let undulate=0.059*cos(3.*a-f.pace)+0.043*sin(6.*a+0.31*s.orbit.x);
    let scallop=0.021*cos(13.*a+0.437*sin(f.pace)-0.091*cos(f.pace));
    return broad+undulate+scallop;
}
fn majesticFold(x:f32,z:f32,note:f32)->Fold{
    let f=elephant();
    let u=abs(x);
    let side=select(-1.,1.,x>=0.);
    let reach=satur((u-0.261)/0.739);
    let a=2.163-4.31*reach;
    let unit=vec2f(cos(a),sin(a));
    let edge=earProfile(a,f);
    let r=(edge+0.071+0.711*note)*(1.-0.771*z);
    let ear=earOrigin(side,f)+r*earSpan(side,f)*unit;
    let start=vec2f(0.,0.741+0.419*note+0.371*f.breath-0.239*z);
    let weight=satur(u/0.261);
    let cap=mix(start,ear,weight)+vec2f(0.,(0.029+0.071*f.wave)*sin(PI*weight));
    let p=vec2f(sign(x)*cap.x,cap.y);
    let glow=0.49+0.47*cos(8.7*u+3.9*z+f.pace);
    return Fold(elephantPose(p,f),0.431+0.29*glow,3.7*x+2.1*z+0.79*glow);
}
fn majesticOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let f=elephant();
    let a=TAU*u;
    let r=0.13+0.21*k+0.078*note+0.031*cos(8.*a+f.pace);
    let p=r*vec2f(cos(a),sin(a))+vec2f(0.,0.363+scatter);
    return elephantPose(p,f);
}
struct Carving { ink:vec3f, stone:vec3f, gilt:vec3f, jade:vec3f, light:vec3f }
fn elephantPigment()->Carving{
    let shift=0.53-0.47*cos(2.417*edition(35.));
    let ink=vec3f(0.009,0.006,0.061);
    let stone=mix(vec3f(0.089,0.073,0.267),vec3f(0.063,0.264,0.219),shift);
    let gilt=vec3f(1.319,0.433,0.056);
    let jade=mix(vec3f(0.007,0.911,1.341),vec3f(0.919,0.053,0.477),shift);
    let light=vec3f(1.476,0.971,0.419);
    return Carving(ink,stone,gilt,jade,light);
}
fn brocadeEar(p:vec2f,side:f32,f:Elephant,l:Carving,bg:vec3f)->vec3f{
    let q=(p-earOrigin(side,f))/earSpan(side,f);
    let radius=length(q);
    let a=atan2(q.y,q.x);
    let r=radius/max(0.69,earProfile(a,f));
    if r>1.081{return bg;}
    let edge=pin(r-0.989,0.009);
    let seam=pin(r-0.931,0.013)+0.781*pin(r-0.837,0.009);
    let setting=pin(r-0.889,0.027)*pin(sin(37.*a+0.31*sin(f.pace)),0.419);
    let angle=atan2(q.y,q.x+0.981);
    let spread=1.73*cos(9.*a+2.41*r);
    let vein=sin(21.*angle+0.471*spread+2.731*sin(3.561*r+0.31*cos(f.pace)));
    let fan=0.5+0.5*cos(4.*a-4.*r+0.49*s.orbit.x);
    let leaf=sin(9.*a+3.91*r-0.271*s.orbit.x)*cos(11.*r+vein);
    let tracery=pin(abs(leaf)-0.37,0.097)+0.439*pin(vein,0.167);
    let key=0.417+0.411*sin(4.*angle+0.173*s.orbit.x);
    let band=height(127.*satur(key),0);
    let channel=1.+0.431*side*s.stereo.x;
    let shade=0.371+0.571*fan+0.371*band;
    let curl=0.5+0.5*cos(31.*r-5.37*sin(a*7.+1.93*r)+0.117*s.orbit.x);
    let curlLight=0.19*sq(curl)*satur(fan+band);
    let layers=l.ink+l.stone*shade*(0.293+0.233*leaf+0.321*fan);
    let surface=vec4f(r)-s.rings*1.917;
    let echo=s.weights*(1.-smoothstep(vec4f(0.25),vec4f(0.51),s.rings));
    let fronts=dot(echo,vec4f(1.)/(1.+51.*surface*surface));
    let skin=layers+l.jade*channel*(curlLight+0.163*fronts)*smoothstep(0.01,0.377,r);
    let bezel=channel*(l.gilt*(0.481*edge+0.491*seam)+l.jade*0.611*setting);
    let inlay=l.gilt*(0.097+0.121*band)*tracery+l.jade*0.123*pin(vein,0.097);
    let veil=smoothstep(0.067,0.291,r)*(1.-smoothstep(0.71,0.911,r));
    return mix(bg,skin+inlay*veil+bezel,1.-smoothstep(0.991,1.009,r))+0.121*l.gilt*pin(r-1.,0.051);
}
fn crownLight(input:Joint,key:vec3u)->Joint{
    let f=elephant();
    var j=input;
    if key.x==1u {
        let side=2.*f32(key.y)-1.;
        let mount=vec3f(0.216*side,-0.179,0.);
        let kick=satur(0.711*s.kit.x+0.31*s.pose.z);
        let turnUp=side*(0.137*kick+0.031*sin(f.pace+side));
        j.p-=mount;
        j=rotateJoint(j,vec3f(0.047*sin(f.pace)-0.111*kick,0.071*s.stereo.x,turnUp));
        j.p+=mount;
        j.p.y+=f.breath*0.437;
        j.glow=kick;
    } else {
        let origin=vec3f(0.,0.381,0.);
        let note=pitchLight(f32(key.y));
        j.p-=origin;
        if key.x==2u {
            j.p=vec3f(j.p.xy*(1.+0.137*note),j.p.z);
        }
        j=rotateJoint(j,vec3f(0.147*cos(f.pace),0.271*s.pose.x,0.061*f.curve));
        j.p+=origin;
        j.glow=select(0.17+0.49*s.lead.z,0.23+1.13*note,key.x==2u);
    }
    return j;
}
fn carvedFace(p:vec2f,f:Elephant,l:Carving,bg:vec3f)->vec3f{
    let brow=oval(p-vec2f(0.,0.223),vec2f(0.467,0.483+f.breath));
    let cheek=oval(turn(p-vec2f(0.277,-0.021),0.261),vec2f(0.161,0.281));
    let muzzle=oval(p-vec2f(0.,-0.109),vec2f(0.279,0.191));
    let shape=roundJoin(roundJoin(brow,cheek,0.081),muzzle,0.061);
    if shape>0.043{return bg;}
    let t=s.orbit.x;
    let q=p-vec2f(0.,0.376);
    let a=atan2(q.y,q.x);
    let r=length(q);
    let pith=0.173+0.021*sin(13.*a+0.437*t);
    let ridge=0.261+0.023*cos(14.*a-0.11*t);
    let fillet=pin(r-pith,0.004)+0.54*pin(r-ridge,0.006)+0.47*pin(abs(r-0.213)-0.017,0.004);
    let quartz=pin(r-0.107,0.021)*pin(sin(13.*a-3.1*r),0.37);
    let centre=oval(q,vec2f(0.053,0.081));
    let emerald=0.49*pin(centre,0.007)+1.231*pin(length(q*vec2f(1.29,1.)),0.029);
    let curl=0.49+0.51*cos(6.*a+0.61*sin(18.41*r+1.213*a));
    let plate=0.57+0.369*curl;
    let crown=l.gilt*fillet+l.light*0.719*quartz+l.jade*emerald*(0.83+0.439*s.kit.x);
    let view=p-vec2f(0.306,0.031);
    let eye=turn(view,0.21);
    let iris=length(eye+vec2f(0.009-0.017*s.poise.w,0.001));
    let glance=0.008*s.melody.z-0.009*s.melody.w;
    let lid=oval(eye,vec2f(0.061,0.029+glance));
    let lashes=pin(lid,0.006)+0.61*pin(lid-0.021,0.004);
    let pupil=l.ink*0.21+0.691*l.gilt*pin(iris-0.016,0.004)+l.light*1.31*pin(length(eye-vec2f(0.007,0.011)),0.005);
    let relief=smoothstep(-0.051,0.191,-shape);
    let stone=0.413+0.31*sin(19.*p.y+2.173*sin(6.131*p.x));
    let blue=l.stone*(0.391+0.871*relief)*stone;
    let patina=0.731+0.417*noise2(p*111.);
    let skin=l.ink+blue*patina*plate;
    let glow=l.jade*0.141*pin(shape+0.029,0.014);
    let folds=sin(71.*shape+0.513*cos(17.*p.y));
    let polish=l.gilt*(0.339*pin(shape,0.006)+0.067*pin(folds,0.223));
    let stripes=0.35*l.gilt*pin(p.y-0.049-0.371*p.x,0.004);
    let crest=pin(oval(turn(view,0.76)+vec2f(0.011,-0.037),vec2f(0.119,0.051)),0.006);
    let bowl=oval(p-vec2f(0.249,-0.131),vec2f(0.095,0.137));
    let curve=0.569+0.43*cos(13.*a+3.13*sin(19.1*r));
    let gauze=0.047*pin(sin(87.*bowl+3.13*curve),0.219);
    let facePlate=l.gilt*(0.21*crest+0.19*pin(bowl,0.0037)+gauze);
    let cheekGlow=l.jade*0.19*pin(length(eye+vec2f(0.067,0.141)),0.051);
    let body=skin+glow+polish+crown+0.77*stripes+facePlate+cheekGlow;
    let face=mix(body,pupil,1.-smoothstep(-0.004,0.002,lid))+0.511*l.gilt*lashes;
    return mix(bg,face,1.-smoothstep(-0.006,0.003,shape));
}
fn trunkArc(u:f32,f:Elephant)->vec2f{
    let offset=0.279*f.curve;
    let turnAt=vec2f(0.149+offset,-0.743+0.031*sin(f.pace));
    if u<0.731{
        return bezierTrail(vec2f(0.,0.043),vec2f(0.,-0.271),turnAt-vec2f(0.229,0.),turnAt,u/0.731);
    }
    let tip=turnAt+vec2f(0.139,0.149+0.031*s.poise.z);
    return bezierTrail(turnAt,turnAt+vec2f(0.084,0.),tip+vec2f(0.021,-0.083),tip,(u-0.731)/0.269);
}
fn trunkArt(p:vec2f,f:Elephant,l:Carving,bg:vec3f)->vec3f{
    if p.y>0.291 || abs(p.x)>0.617{return bg;}
    var a=trunkArc(0.,f);
    var dist=99.;
    var along=0.;
    for(var i=1;i<=13;i++){
        let b=trunkArc(f32(i)/13.,f);
        let d=b-a;
        let x=p-a;
        let u=satur(dot(x,d)/max(0.00001,dot(d,d)));
        let r=length(x-u*d);
        if r<dist{
            dist=r;
            along=(f32(i-1)+u)/13.;
        }
        a=b;
    }
    let delta=p-trunkArc(along,f);
    let tangent=(trunkArc(along+0.001,f)-trunkArc(along-0.001,f))*500.;
    along=satur(along+dot(delta,tangent)/max(0.001,dot(tangent,tangent)));
    dist=length(p-trunkArc(along,f));
    let width=0.189-0.139*sqrt(along);
    let edge=dist-width;
    let band=height(127.*along,0);
    let relief=pin(edge+0.017,0.011);
    let facing=dot(normalize(tangent+vec2f(1e-5)),vec2f(delta.y,-delta.x))/width;
    let wrinkle=sin(111.*along+11.*dist+0.173*sin(137.*along));
    let gold=pin(abs(sin(17.*along-1.73))-0.124,0.069);
    let shell=0.191+0.691*pin(dist,width*0.741)+0.331*pin(facing-0.531,0.213);
    let fade=smoothstep(-0.021,0.147,-p.y);
    let skin=l.ink+l.stone*shell*(0.83+0.217*wrinkle)+l.jade*0.087*relief;
    let fillet=l.gilt*(0.33*pin(edge,0.004)+0.719*gold*fade);
    let stone=l.jade*pin(dist,0.011)*(0.091+band)*sq(sin(23.*along));
    let light=0.119*l.light*pin(facing-0.351-0.117*wrinkle,0.119);
    let colour=skin+fillet+stone+light+l.gilt*0.093*pin(wrinkle,0.217);
    return mix(bg,colour,(1.-smoothstep(-0.006,0.003,edge))*smoothstep(-0.049,0.089,-p.y));
}
@fragment fn majestic(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,30u);
    if q.gain<=0.{return vec4f(0.);}
    let f=elephant();
    let l=elephantPigment();
    let t=s.orbit.x;
    let v=turn(q.p-vec2f(0.,f.lift),-f.tilt);
    let side=sign(v.x);
    let p=vec2f(abs(v.x),v.y);
    let cloud=weaveCloud(v*vec2f(2.7,1.9)+vec2f(0.13*t,0.));
    let sky=vec3f(0.021,0.009,0.179)*cloud+vec3f(0.307,0.061,0.016)*pin(length(v)-0.71,0.263)*sq(cloud+0.091);
    let sparks=l.light*dust(v*15.7+vec2f(0.13,0.19)*t,t);
    let ear=brocadeEar(p,side,f,l,sky+sparks);
    let head=carvedFace(p,f,l,ear);
    let relief=inlay(v,30u,head);
    return expose(q,trunkArt(v,f,l,relief));
}
