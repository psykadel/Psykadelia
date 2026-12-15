// Mirage • the doors of the singing desert. The stone and spectral arch
// share the same pair of centres, even as the pitch changes their height.
struct Mirage { peak:f32, base:f32, point:f32, r:f32, sway:f32, eye:vec2f }
fn desert()->Mirage{
    let t=s.orbit.x;
    let beat=TAU*fract(s.wheel.z/8.);
    let peak=0.147+0.047*s.poise.y+0.031*cos(beat);
    let base=-0.411+0.031*sin(beat+0.17*t);
    let radius=0.517+0.037*s.pose.z+0.031*s.poise.z;
    let point=0.203+0.019*sin(t*0.61);
    let drift=0.091*sin(0.491*t)+0.061*s.pose.x;
    let eye=vec2f(0.041*sin(0.317*t),0.036*cos(0.491*t));
    return Mirage(peak,base,point,radius,drift,eye);
}
fn mirageFold(x:f32,z:f32,note:f32)->Fold{
    let g=desert();
    let u=abs(x);
    let k=min(1.,u/0.533);
    let l=max(0.,(u-0.533)/0.467);
    let radius=g.r+0.093+0.43*note+0.171*z;
    let angle=acos(g.point/radius)*(1.-k);
    let glitter=cos(21.*u-7.139*z+0.37*s.orbit.x);
    let h=0.029*k*glitter;
    let p=vec2f((radius+h)*cos(angle)-g.point,(radius+h)*sin(angle)+g.peak);
    let foot=vec2f(0.617*pow(l,4.)+g.sway*l,(g.base-g.peak)*l-0.073*l*l);
    let arc=vec2f(sign(x),1.)*(p+foot);
    return Fold(g.eye+arc,0.517+0.227*glitter+0.07*k,2.11*x+glitter-3.177*z);
}
fn mirageOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let g=desert();
    let a=TAU*u+0.37*s.orbit.x;
    let r=0.097+0.397*k+0.091*note;
    return g.eye+vec2f(0.,0.127)+r*vec2f(0.641*cos(a),sin(a))+vec2f(scatter,0.);
}
fn palmSilhouette(q:vec2f,root:vec2f,top:vec2f,size:f32,wind:f32)->vec2f{
    let d=(q-top)/size;
    let u=satur((q.y-root.y)/(top.y-root.y));
    let trunk=mix(root.x,top.x,u)+size*0.061*sin(PI*u);
    let x=(q.x-trunk)/size;
    let width=mix(0.076,0.023,u);
    let bark=abs(x)-width*(0.97+0.049*cos(u*97.));
    let pixel=fieldPixel()/size;
    let stem=(1.-smoothstep(-pixel,pixel,bark))*(1.-smoothstep(-0.021,0.026,d.y))*smoothstep(root.y-0.07,root.y,q.y);
    var line=stem*pin(x+width-0.002,0.004);
    if abs(d.x)>0.691 || abs(d.y)>0.651 {return vec2f(stem,line);}
    var leaf=0.;
    for(var i=0;i<9;i++){
        let k=f32(i);
        let roll=k*0.62-0.761+0.091*wind+0.153*sin(11.37*k+0.761)+0.063*sin(k*9.31+s.orbit.x*0.57);
        let p=turn(d+vec2f(0.,0.61*sq(d.x)), -roll);
        let span=0.531+0.123*sin(k*31.93+1.651);
        let unit=satur(p.x/span);
        let bend=0.101*unit*unit+0.067*wind*unit;
        let delta=p.y+bend;
        let leafWidth=(0.089+0.037*cos(k*13.21))*sin(PI*pow(unit,0.771));
        let fray=0.823+0.157*cos((unit-1.017*abs(delta))*117.+k);
        let vane=leafWidth*fray*(0.81+0.19*cos(k*17.31));
        let edge=abs(delta)-vane;
        let mask=smoothstep(-0.013,0.019,p.x)*(1.-smoothstep(0.974,1.,p.x/span));
        let solid=mask*(1.-smoothstep(-pixel,pixel,edge));
        let cut=abs(fract(18.*unit-4.79*abs(delta)+0.11*k+0.117*sin(27.*unit+k))-0.5);
        let notch=mix(smoothstep(0.033,0.194+pixel*9.,cut),0.69,smoothstep(0.004,0.012,pixel));
        let rib=pin(delta,0.006)*mask;
        leaf=max(leaf,max(solid*notch,rib));
        line=max(line,max(0.48*pin(edge,0.004)*mask,0.61*rib));
    }
    return vec2f(max(leaf,stem),line);
}
fn desertStar(p:vec2f,t:f32,band:f32)->vec3f{
    let q=p-vec2f(-0.813-0.097*cos(0.317*t),0.591+0.051*sin(0.373*t));
    let r=length(q);
    let z=sqrt(max(0.,0.407*0.407-r*r));
    let sphere=1.-smoothstep(0.401,0.407,r);
    let spin=turn(q,0.379);
    let latitude=spin.y+0.079*z+0.006*cos(19.*q.x-t*0.371);
    let belts=noise2(vec2f(latitude*61.,0.23*t+q.x));
    let shade=satur(dot(vec3f(q,z),vec3f(1.71,-1.37,0.561))+0.046);
    let gas=mix(vec3f(0.043,0.013,0.179),vec3f(0.931,0.141,0.097),shade*belts);
    let glow=vec3f(1.47,0.551,0.17)*pin(r-0.403,0.014)*(0.069+shade);
    let rings=length(spin*vec2f(1.,4.371));
    let ice=pin(rings-0.658,0.014)+0.571*pin(rings-0.739,0.008)+0.289*pin(rings-0.631,0.081);
    let passage=1.-sphere*smoothstep(-0.041,0.041,spin.y);
    let light=vec3f(1.17,0.417,0.071)*passage*ice*(0.297+0.31*band);
    let cloud=weaveCloud(p*vec2f(1.369,3.583)+vec2f(0.131*t,0.));
    let horizon=pin(p.y+0.173,0.387);
    let dusk=vec3f(0.016,0.019,0.126)+vec3f(0.031,0.111,0.371)*sq(cloud);
    let gold=vec3f(1.271,0.31,0.071)*horizon;
    let sky=dusk+gold*(0.451+0.79*cloud)+dust(p*17.31,t)*vec3f(0.771);
    return mix(sky,gas,sphere)+light+glow;
}
fn farTemple(p:vec2f,h:f32,side:f32,rgb:vec3f)->vec3f{
    let x=p.x-h;
    let summit=0.117+0.126*side;
    let tiers=floor(abs(x)*34.);
    let roof=summit-abs(x)*0.941+0.0047*sin(3.14159*tiers+0.731);
    let edge=p.y-roof;
    let paint=vec3f(0.039,0.017,0.131);
    let mask=1.-smoothstep(-0.003,0.004,edge);
    let depth=summit-p.y;
    let seam=sign(h)*x+0.181*depth;
    let shadow=smoothstep(-0.003,0.003,seam);
    let shade=mix(vec3f(0.309,0.093,0.126),vec3f(0.021,0.013,0.107),shadow);
    let key=vec2f(23.*x,42.*depth-4.73*abs(seam));
    let stone=noise2(key)*0.37+0.593;
    let cut=pin(fract(key.y)-0.5,0.093);
    let spire=pin(fract(0.19*key.y+0.13)-0.5,0.016);
    let sun=vec3f(1.313,0.317,0.081);
    let sides=shade*stone*(0.89+0.19*cut)+paint*0.461;
    let gold=sun*(0.23*pin(edge,0.004)+0.371*pin(seam,0.0031)+0.221*spire);
    let color=sides+gold;
    let lamp=1.39*pin(length(vec2f(x,p.y-summit)),0.014);
    return mix(rgb,color,mask)+vec3f(1.137,0.391,0.187)*lamp;
}
fn acrossDunes(p:vec2f,g:Mirage,t:f32,bg:vec3f)->vec3f{
    let x=p.x;
    var rgb=bg;
    for(var i=0;i<4;i++){
        let k=f32(i);
        let wind=0.08*t+k*1.91+g.sway;
        let slope=sin(x*3.13+wind);
        let h=-0.221-0.126*k+0.079*slope+0.049*sin(6.41*x-1.31*k+0.057*t);
        let depth=h-p.y;
        let lip=pin(depth,0.008);
        let moon=smoothstep(-0.73,0.631,-cos(3.13*x+wind));
        let amber=vec3f(0.813,0.173,0.021);
        let blue=vec3f(0.071,0.029,0.251);
        let ripples=0.51+0.49*sin(117.*depth+1.371*cos(7.3*x+0.49*t));
        let sweep=0.231+0.731*exp(-7.31*max(0.,depth));
        let grit=noise2(vec2f(47.17*x+0.31*t,103.1*depth));
        let dune=mix(blue,amber,moon)*sweep*(1.-0.171*k+0.113*ripples+0.081*grit)+0.317*lip*amber;
        rgb=mix(rgb,dune,smoothstep(-0.017,0.003,depth));
    }
    let distance=max(0.,g.base-p.y);
    let phase=9.14*distance-0.217*t+1.7;
    let bend=0.391*distance*sin(phase)+0.127*distance*sin(15.*distance+0.19*t);
    let width=0.017+0.319*distance*distance;
    let u=(p.x-bend)/width;
    let edge=pin(abs(u)-1.,0.119);
    let beam=0.317*pin(u,1.09)+0.61*edge;
    let drift=vec4f(distance)-s.rings*1.31;
    let push=s.weights*(vec4f(1.)-smoothstep(vec4f(0.161),vec4f(0.51),s.rings));
    let wave=dot(push,vec4f(1.)/(1.+411.*drift*drift));
    let stroke=vec3f(1.31,0.417,0.076)*beam+vec3f(0.031,0.76,1.13)*pin(u,0.719)*(0.781+0.89*wave);
    let reflected=vec3f(0.613,0.357,0.117)*pin(p.x,0.354)*pin(distance,0.301);
    let stardust=dust(vec2f(13.1*p.x+0.719*t,29.1*p.y),t)*vec3f(0.931,0.419,0.083);
    let path=(stroke+reflected+stardust*0.73)*smoothstep(0.,0.041,distance);
    return rgb+path;
}
fn crossingLight(p:vec2f,g:Mirage,t:f32,band:f32,bg:vec3f)->vec3f{
    let x=abs(p.x)+g.point;
    let y=max(0.,p.y-g.peak);
    let edge=length(vec2f(x,y))-g.r;
    let arch=max(edge,g.base-p.y);
    let sill=pin(p.y-g.base,0.047)*pin(p.x,0.471);
    let amber=vec3f(1.613,0.617,0.093);
    let outside=bg+amber*(0.116*pin(arch,0.051)+0.93*sill);
    if arch>0.093 {return outside;}
    let stone=max(edge-0.081,g.base-p.y);
    let arc=atan2(y,x);
    let distance=arc*g.r+min(0.,p.y-g.peak);
    let inlay=abs(fract(13.*distance+0.39)-0.5);
    let cut=pin(inlay,0.071)+0.5*pin(inlay-0.173,0.036);
    let jewel=pin(edge-0.041,0.013)*cut+0.41*pin(edge-0.077,0.004);
    let gold=amber*(0.039+0.591*jewel+1.13*pin(arch,0.003));
    let frame=vec3f(0.036,0.013,0.113)+gold;
    let q=p-vec2f(0.,0.021+0.083*s.poise.z);
    let r=length(q);
    let theta=atan2(q.y,q.x)-1.71*log(r+0.071)-0.241*t;
    let spiral=turn(q,theta);
    let stars=dust(spiral*29.31,t)*vec3f(0.67,0.719,1.941);
    let cloud=weaveCloud(spiral*11.31+vec2f(0.231*t,0.43));
    let warm=vec3f(1.773,0.061,0.251);
    let cold=vec3f(0.021,0.313,1.71);
    let veil=mix(warm,cold,smoothstep(-0.97,0.81,cos(2.*theta+9.1*cloud)));
    let torch=pin(r,0.057)+0.31*pin(r,0.174);
    let heaven=stars+veil*sq(cloud)*(0.671+0.617*band)+vec3f(1.46,0.67,0.171)*torch;
    let window=mix(frame,heaven,1.-smoothstep(-0.007,0.001,arch));
    return mix(outside,window,1.-smoothstep(-0.009,0.003,stone));
}
@fragment fn mirage(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,28u);
    if q.gain<=0.{return vec4f(0.);}
    let g=desert();
    let t=s.orbit.x;
    let p=q.p-g.eye;
    let sky=desertStar(p,t,q.band);
    let peaks=farTemple(p,0.917,1.,sky);
    let next=farTemple(p,-0.871,-0.11,peaks);
    let ground=acrossDunes(p,g,t,next);
    let small=palmSilhouette(vec2f(-p.x,p.y),vec2f(1.269,-0.56),vec2f(1.139+0.196*g.sway,-0.117),0.347,g.sway*1.31);
    let close=mix(ground,vec3f(0.009,0.006,0.049),0.974*small.x*smoothstep(-0.481,-0.419,p.y));
    let door=crossingLight(p,g,t,q.band,close);
    let side=sign(p.x);
    let world=abs(p.x);
    let palm=vec2f(world,p.y);
    let root=vec2f(1.531-0.161*side,-1.171);
    let top=vec2f(1.19-0.156*side+g.sway+0.053*side*s.stereo.x,0.391+0.239*side+0.171*g.sway);
    let tree=palmSilhouette(palm,root,top,0.89+0.197*side,side*g.sway*4.1);
    let shadow=vec3f(0.017,0.007,0.071)+vec3f(0.097,0.211,0.117)*tree.y;
    return expose(q,mix(door,shadow,tree.x));
}
