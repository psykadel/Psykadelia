// ARACHNE. Follow a travelling disturbance to the listening
// feet of an orb weaver. The second set travels out from the hub.
const AR_BLACK=vec3f(0.004,0.013,0.021);
const AR_INK=vec3f(0.017,0.039,0.119);
const AR_MINT=vec3f(0.077,1.137,0.741);
const AR_BLUE=vec3f(0.043,0.239,1.231);
const AR_CYAN=vec3f(0.113,1.071,1.631);
const AR_SUN=vec3f(1.991,0.739,0.157);
const AR_DEW=vec3f(1.697,1.991,1.691);
const AR_PEARL=vec3f(1.939,1.639,1.317);
const AR_GOLD=vec3f(1.851,1.241,0.271);
const AR_JADE=vec3f(0.013,0.179,0.231);
const AR_RUBY=vec3f(1.331,0.037,0.147);

struct ArView {
    angle:vec3f, look:vec3f, lens:vec2f, zoom:f32, echo:f32,
}

fn arEcho()->f32 {
    return smoothstep(12.37,15.73,s.special.y);
}

fn arRay(j:u32)->vec2f {
    let a=TAU*f32(j%32u)/32.;
    return vec2f(sin(a),cos(a));
}

fn arKey(j:u32)->f32 {
    return 1.-abs(f32((j+8u)%32u)/16.-1.);
}

fn arRadius(j:u32,n:u32)->f32 {
    if n<=6u {return 0.036*f32(n);}
    if n==27u {return 1.813;}
    return 0.253+0.041*(f32(n-7u)+f32(j%32u)/32.);
}

struct ArSite {
    point:vec3f,
    score:vec4f,
}

fn arPluck(index:u32,d:f32)->f32 {
    // Start moving immediately, but allow the tension to load over
    // three frames. A simultaneous kick, hat and snare should not
    // throw the whole spider into the air in a single frame.
    let age=s.marks[index];
    let lag=(age-d-0.031)*16.17;
    let load=smoothstep(vec4f(-0.019),vec4f(0.057),age);
    return dot(s.marks[index+1u],load/(1.+lag*lag));
}

// The sixth knot on each radius is a seat for a foot. Vary
// the frame outside the seats and leave the hub on the axis.
fn arSite(j:u32,n:u32)->ArSite {
    let t=s.special.y;
    let echo=arEcho();
    let k=arKey(j);
    let radius=arRadius(j,n);
    let side=arRay(j);
    let reach=satur((radius-0.216)/0.793);
    let u=0.5+0.5*side.y;
    let age=mix(1.-reach,reach,echo);
    let now=sampleHistory(k,0.);
    let old=sampleHistory(k,age*38.+1.);
    let detail=sampleDetail(k*127.,0);
    let kick=arPluck(0u,0.513*age);
    let tap=arPluck(2u,0.347*age);
    let bell=arPluck(4u,0.383*age);
    let strike=1.431*tanh(0.739*((1.-k)*kick+u*tap+k*bell));
    let direction=side.y*(detail.x-0.5);
    let energy=0.811*old+0.613*now+0.411*detail.z+0.531*strike;
    let pitch=sin(TAU*(age*3.73-fract(s.wheel.x/2.))+7.391*k);
    let shake=0.031*pitch*energy+0.083*strike+0.013*old;
    let flex=0.0171*energy*(sin(t*7.13+k*8.31)+direction);
    let random=seedAt(vec2f(f32(j%32u),s.special.z))-0.5;
    let p=side*radius*(1.+0.091*random*reach);
    let x=p.x*(1.+0.21*reach)+p.y*0.09*reach;
    let y=p.y-0.033*reach*reach;
    let swing=vec2f(-side.y,side.x)*mix(0.016*tanh(flex*59.),flex,reach);
    let weight=smoothstep(0.,0.137,radius);
    let z=-0.097+0.131*reach+0.141*random*reach;
    let bend=0.029*sin(t*0.69+radius*6.13+side.y)*weight;
    let tremor=bend+shake*weight;
    let lift=mix(0.052*tanh(9.1*tremor),tremor,reach);
    let v=vec3f(vec2f(x,y)+swing*weight,z+lift);
    let sound=vec4f(now+0.41*detail.z,old,strike,detail.y*now);
    return ArSite(v,sound);
}

fn arRotate(v:vec3f,a:vec3f)->vec3f {
    let p=turn(v.xy,a.z);
    let q=turn(vec2f(p.x,v.z),a.x);
    let h=turn(vec2f(p.y,q.y),a.y);
    return vec3f(q.x,h);
}

fn arView()->ArView {
    let t=s.special.y;
    let a=s.view.x/s.view.y;
    let first=smoothstep(0.,7.93,t);
    let solo=smoothstep(9.61,15.419,t)-smoothstep(16.113,21.737,t);
    let echo=arEcho();
    let yaw=0.341*sin(0.487*t)+0.113*s.stereo.x;
    let pitch=0.621*(1.-first)+0.173+0.149*cos(t*0.519)-1.043*solo;
    let roll=-0.191*(1.-first)+0.173*sin(0.491*t)-0.243*solo;
    let angle=vec3f(yaw,pitch,roll);
    let zoom=exp2(4.143*(1.-first))*(1.+2.811*solo+0.137*echo);
    var look=vec3f(0.,0.,-0.097);
    if first<1. {
        // Start at the large drop in the upper-left quadrant.
        let knot=arSite(27u,14u).point;
        look=mix(knot+vec3f(0.,-0.013,0.025),look,smoothstep(0.251,1.,first));
    }
    look.y+=0.047*solo;
    let fit=min(1.,a*1.053);
    let lens=zoom*fit*vec2f(1./a,1.);
    return ArView(angle,look,lens,zoom,echo);
}

fn arSpace(p:vec3f,c:ArView)->vec3f {
    return arRotate(p-c.look,c.angle);
}

fn arClip(p:vec3f,c:ArView)->vec4f {
    let view=1.-p.z*0.411;
    return vec4f(p.xy*c.lens,view-0.169,view);
}

// Rest joints match the two rigid segments in the sculpture.
// Bend in the plane of the spoke, then fan out with the note.
fn arElbow(root:vec3f,tip:vec3f,fan:f32)->vec3f {
    let d=length(tip-root);
    let axis=(tip-root)/d;
    let u=(d*d+0.847*0.847-0.963*0.963)/(2.*d);
    let z=vec3f(0.,0.,1.);
    let pole=normalize(z-axis*axis.z+fan*cross(z,axis));
    return root+u*axis+sqrt(max(0.,0.847*0.847-u*u))*pole;
}

fn arFrame(d:vec3f)->mat3x3f {
    let x=normalize(d);
    let y=normalize(cross(x,vec3f(0.,0.,1.)));
    return mat3x3f(x,y,cross(x,y));
}

struct ArCut {
    @builtin(position) clip:vec4f,
    @location(0) @interpolate(perspective,centroid) normal:vec3f,
    @location(1) eye:vec3f,
    @location(2) music:vec4f,
    @location(3) @interpolate(flat) finish:u32,
    @location(4) local:vec3f,
}

@vertex fn arWeaver(@location(0) raw:vec4i,@location(1) normal:vec4f,@location(2) code:vec4u)->ArCut {
    let c=arView();
    let t=s.special.y;
    let p=vec3f(raw.xyz)*(2./32767.);
    let pulse=arPluck(0u,0.);
    let turnHead=arPluck(2u,0.);
    let center=vec3f(0.,0.,-0.097);
    let sway=vec3f(s.stereo.x*0.097,0.051*sin(t*1.917)-pulse*0.117,
                   0.13*sin(t*1.113)+0.147*(0.5-s.stereo.y)+s.stereo.x*0.137);
    let rise=vec3f(0.,0.039*turnHead,0.041+0.033*sin(t*3.11)+0.126*pulse);
    var pos=arRotate(p,sway)+rise;
    var n=arRotate(normal.xyz,sway);
    let k=satur(0.5+0.47*p.x+0.57*p.y);
    let note=sampleHistory(k,0.);
    var music=vec4f(note,sampleHistory(k,33.),pulse,note*sampleDetail(k*127.,0).y);
    if code.y!=0u {
        let i=code.z;
        let j=array(3u,7u,11u,15u,17u,21u,25u,29u)[i];
        let signX=select(-1.,1.,i<4u);
        let root=vec3f(signX*0.141,-0.041-0.083*f32(min(i,7u-i)),0.223);
        let tip=vec3f(arRay(j)*1.35,0.);
        let joint=arElbow(root,tip,0.);
        let anchor=arSite(j,6u);
        music=anchor.score;
        let energy=dot(music.xyz,vec3f(0.691,0.41,0.613));
        let fan=signX*(0.119*sin(t*1.713+f32(i))+0.497*energy);
        let shoulder=arRotate(root,sway)+rise;
        let grip=(anchor.point-center)/0.16;
        let knee=arElbow(shoulder,grip,fan);
        let lower=code.y==2u;
        let a=select(root,joint,lower);
        let b=select(joint,tip,lower);
        let f=select(shoulder,knee,lower);
        let g=select(knee,grip,lower);
        let rot=arFrame(g-f)*transpose(arFrame(b-a));
        pos=f+rot*(p-a);
        n=rot*normal.xyz;
    }
    let v=arSpace(center+0.16*pos,c);
    return ArCut(arClip(v,c),arRotate(n,c.angle),vec3f(0.,0.,2.433)-v,music,code.x,p);
}

@fragment fn arEnamel(p:ArCut)->@location(0) vec4f {
    let n=normalize(p.normal);
    let v=normalize(p.eye);
    let rim=1.-satur(dot(n,v));
    let r=reflect(-v,n);
    let a=satur(dot(n,vec3f(-0.569,0.699,0.431)));
    let b=satur(dot(n,vec3f(0.647,-0.633,0.419)));
    let sound=dot(p.music.xyz,vec3f(0.731,0.37,0.529));
    let line=pin(r.y-0.319,0.089)+0.39*pin(r.x+0.547,0.107);
    let lamp=pin(length(r.xy-vec2f(-0.73,0.337)),0.151);
    var metal=AR_INK*0.337;
    var shine=0.317;
    switch p.finish {
        case 1u: {metal=mix(AR_GOLD,AR_SUN,satur(sound));shine=0.739;}
        case 2u: {
            let scallop=0.5+0.5*cos(73.*(p.local.y+sq(p.local.x)*1.193));
            metal=mix(AR_JADE,AR_MINT,scallop*0.347+0.217*sound);
            shine=0.519;
        }
        case 3u: {metal=AR_RUBY*(1.037+sound);shine=0.71;}
        case 6u: {metal=AR_PEARL;shine=0.851;}
        case 7u: {metal=mix(AR_BLUE,AR_CYAN,satur(1.137*sound));shine=0.471;}
        default: {}
    }
    let diffuse=metal*(0.137+0.851*a+0.343*b+sound*0.367+rim*0.259);
    let gloss=(AR_PEARL*line+2.7*lamp*AR_DEW+pin(r.y+0.711,0.197)*AR_CYAN*0.479)*shine;
    return vec4f(diffuse+gloss+mix(AR_MINT,AR_SUN,arEcho())*sq(rim)*(0.329+0.279*sound),1.);
}

struct ArSilk {
    @builtin(position) clip:vec4f,
    @location(0) colour:vec3f,
    @location(1) edge:f32,
}

fn arSilk(site:ArSite,tangent:vec3f,side:f32,bias:f32,c:ArView)->ArSilk {
    let p=arSpace(site.point,c);
    let clip=arClip(p,c);
    let axis=arRotate(tangent,c.angle);
    let strand=normalize(axis.xy*clip.w+p.xy*0.411*axis.z);
    let normal=vec2f(-strand.y,strand.x);
    let music=site.score;
    let sound=dot(music.xyz,vec3f(0.597,0.831,0.429));
    let shine=pin(site.point.y+site.point.x*0.631+0.491*sin(0.779*s.special.y),0.079);
    let thickness=bias*(0.497+0.389*sound+0.091*shine+0.163*sqrt(c.zoom));
    let delta=side*normal*thickness*2./s.view.xy;
    let base=mix(AR_JADE,AR_BLUE,c.echo*0.273);
    let silk=mix(AR_CYAN,AR_GOLD,c.echo);
    let bright=base+silk*(0.187+sound*0.571)+AR_PEARL*(shine*0.39+0.173*music.z);
    return ArSilk(vec4f(clip.xy+clip.w*delta,clip.zw),bright,side);
}

@vertex fn arRadial(@builtin(vertex_index) i:u32,@builtin(instance_index) spoke:u32)->ArSilk {
    let site=arSite(spoke,i/2u);
    let tangent=vec3f(arRay(spoke),0.);
    return arSilk(site,tangent,f32(i%2u)*2.-1.,1.197,arView());
}

// A single strand. The last interval on a lap ties into the first
// knot on the next lap. Distribute a little slack between the ties.
@vertex fn arSpiral(@builtin(vertex_index) i:u32,@builtin(instance_index) strand:u32)->ArSilk {
    let j=strand%32u;
    let n=7u+strand/32u;
    let a=arSite(j,n);
    let b=arSite((j+1u)%32u,n+select(0u,1u,j==31u));
    let t=f32(i/2u)*0.25;
    let taut=mix(a.point,b.point,t);
    let music=mix(a.score,b.score,t);
    let slack=0.013-0.007*satur(music.x+music.y);
    let bend=vec3f(-arRay(j)*slack,0.013*music.z);
    let site=ArSite(taut+4.*t*(1.-t)*bend,music);
    let tangent=b.point-a.point+4.*(1.-2.*t)*bend;
    return arSilk(site,tangent,f32(i%2u)*2.-1.,0.797,arView());
}

@fragment fn arThread(p:ArSilk)->@location(0) vec4f {
    return vec4f(p.colour*(0.369+0.631*pin(p.edge,0.639)),1.);
}

struct ArSphere {
    @builtin(position) clip:vec4f,
    @location(0) @interpolate(perspective,centroid) local:vec2f,
    @location(1) music:vec4f,
    @location(2) key:vec3f,
}

@vertex fn arDew(@builtin(vertex_index) i:u32,@builtin(instance_index) strand:u32)->ArSphere {
    let c=arView();
    let j=strand%32u;
    let n=7u+strand/32u;
    let a=arSite(j,n);
    let drop=seedAt(vec2f(f32(strand),29.31+s.special.z));
    let sound=dot(a.score.xyz,vec3f(0.619,0.371,0.39));
    let size=select(0.0021+0.0097*sq(sq(drop)),0.0313,j==27u && n==14u);
    let r=size*(1.+0.539*sound);
    let q=vec2f(f32(i%2u),f32(i/2u))*2.-1.;
    let seat=a.point+vec3f(0.,-r*0.37,r*0.719);
    let p=arSpace(seat,c);
    let clip=arClip(p+vec3f(q*r,0.),c);
    return ArSphere(clip,q,a.score,vec3f(c.echo,drop,sound));
}

// Soft, almost hexagonal circles of confusion amongst the leaves.
fn arGarden(q:vec2f,t:f32)->vec2f {
    let cell=floor(q);
    let seed=seedAt(cell);
    let p=fract(q)-0.5+(0.231-0.157*seed)*vec2f(sin(t+11.73*seed),cos(t*0.731+21.19*seed));
    let r=0.061+0.259*seed;
    let d=0.709*length(p)+0.291*max(abs(p.x),dot(abs(p),vec2f(0.5,0.866)));
    let ring=pin(d-r,0.037)*(1.-smoothstep(0.317,0.405,d));
    return vec2f(1.-smoothstep(r-0.11,r+0.073,d),ring)*seed;
}

fn arGrove(p:vec2f,t:f32,evening:f32)->vec3f {
    let sun=vec2f(-0.713+1.377*evening,0.403+0.117*sin(t*0.391));
    let light=pin(length(p-sun),0.557);
    let shadow=noise2(1.537*p+vec2f(0.113*t,0.));
    let discs=arGarden(p*2.147+vec2f(-0.087,0.031)*t,0.483*t);
    let fog=arGarden(p*4.331+vec2f(0.137,0.017)*t,0.319*t);
    let sheen=0.177*discs.x+0.071*discs.y+0.179*fog.x;
    let moss=mix(AR_MINT,AR_RUBY,evening);
    let lamp=mix(AR_GOLD,AR_SUN,evening);
    let field=moss*(sheen+0.253*shadow*shadow)+lamp*light*(0.341+2.59*sheen);
    return AR_BLACK+mix(AR_JADE,AR_INK,evening)*0.253+field;
}

@fragment fn arLens(p:ArSphere)->@location(0) vec4f {
    let q=p.local;
    let d=dot(q,q);
    if d>1. {discard;}
    let n=vec3f(q,sqrt(max(0.,1.-d)));
    let r=reflect(vec3f(0.,0.,-1.),n);
    let sound=p.key.z;
    let angle=turn(vec2f(-0.391,0.317),0.313*sin(s.special.y*0.871+p.key.y));
    let caustic=pin(length(q+angle*1.317),0.171);
    let lamp=pin(length(q-angle),0.107);
    let pane=pin(length(q-angle-vec2f(0.133,0.047)),0.047);
    let rim=pin(d-0.871,0.107);
    let halo=pin(length(q+angle*0.331)-0.763,0.061);
    let sun=mix(AR_CYAN,AR_SUN,p.key.x);
    let grove=arGrove(-q*(1.397+0.79*d),s.special.y,p.key.x);
    // An inverted image of the silk shows through the leading lens.
    let focus=vec2f(0.389,-0.277);
    let y=q*(1.+0.77*d)-focus;
    let a=atan2(y.y,y.x+0.000001);
    let thread=abs(fract(3.7*length(y)-a/TAU)-0.5);
    let ray=abs(fract(a*16./TAU)-0.5);
    let strength=smoothstep(0.119,0.319,length(y))*(1.-smoothstep(0.317,0.981,d));
    let reflection=strength*(pin(thread,0.031)+pin(ray,0.037));
    let glass=grove*(1.131-0.557*d)+sun*(0.17+0.137*r.x+0.29*sound)*halo;
    let crystal=mix(AR_DEW,AR_GOLD,p.key.x);
    let gleam=AR_DEW*(1.931*lamp+pane)+crystal*(caustic*(0.931+sound)+0.29*rim);
    return vec4f(glass+gleam+0.193*reflection*AR_PEARL+AR_CYAN*(0.217*p.music.w+0.119*p.music.y),1.);
}

@fragment fn arBower(p:Pixel)->@location(0) vec4f {
    let q=(p.uv-0.5)*2.*s.view.xy/min(s.view.x,s.view.y)*vec2f(1.,-1.);
    let k=p.uv.x;
    let energy=sampleHistory(k,0.)+0.719*sampleHistory(k,p.uv.y*97.+3.);
    let stereo=sampleDetail(k*127.,0).y*energy;
    let echo=arEcho();
    let t=s.special.y;
    let side=vec2f(s.stereo.x,s.stereo.y)*0.047;
    let forest=arGrove(q+side,t,echo);
    let light=(0.619+0.19*energy+0.147*stereo)/(1.+0.29*dot(q,q));
    return vec4f(forest*light,1.);
}
