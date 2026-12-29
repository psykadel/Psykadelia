// Caracole. A closed knight's tour unfolds into a fairground ride.
// A half turn of the board supplies the other half of the tour.
const CA_TOUR=array<u32,32>(
    0u,10u,16u,1u,11u,5u,15u,30u,13u,7u,22u,39u,54u,60u,43u,26u,
    32u,49u,59u,44u,38u,28u,45u,55u,61u,51u,36u,21u,6u,23u,29u,46u
);
const CA_INK=vec3f(0.017,0.019,0.039);
const CA_BERRY=vec3f(0.571,0.017,0.073);
const CA_GOLD=vec3f(1.671,0.811,0.183);
const CA_CREAM=vec3f(1.651,1.379,0.931);
const CA_JADE=vec3f(0.037,0.871,0.813);
const CA_MID=vec3f(0.079,0.129,0.189);
const CA_FIRE=vec3f(1.97,0.217,0.071);

fn caHit(i:u32)->f32 {
    let age=9.31*(s.marks[i]-0.073);
    let rise=smoothstep(vec4f(-0.019),vec4f(0.049),s.marks[i]);
    return dot(s.marks[i+1u],rise/(1.+age*age));
}

fn caSound(k:f32)->vec4f {
    let pitch=satur(k);
    let v=sampleDetail(pitch*127.,0);
    let a=sampleHistory(pitch,0.);
    let b=sampleHistory(pitch,13.+51.*pitch);
    let c=sampleHistory(pitch,97.+127.*pitch);
    return vec4f(a+0.473*v.z,b,c,(v.x*2.-1.)*a);
}

fn caSite(i:u32)->vec2f {
    let seat=CA_TOUR[i%32u];
    let k=select(seat,63u-seat,(i&32u)!=0u);
    return vec2f(f32(k%8u),f32(k/8u))-3.5;
}

fn caMove(ride:f32)->vec3f {
    let step=u32(floor(ride));
    let pos=smoothstep(0.061,0.977,fract(ride));
    let xy=mix(caSite(step),caSite(step+1u),pos);
    return vec3f(xy.x,4.*pos*(1.-pos),xy.y);
}

struct CaTime{
    aspect:f32,
    scale:f32,
    view:vec3f,
    yaw:f32,
    tilt:f32,
    roll:f32,
    beat:f32,
    ride:f32,
    stage:f32,
    orbit:f32,
    build:f32,
    hit:vec3f,
}
fn caLook()->CaTime{
    let t=s.special.y;
    let aspect=s.view.x/s.view.y;
    let ratio=min(1.,aspect);
    let beat=s.wheel.y*0.5;
    let close=1.-smoothstep(1.691,7.971,t);
    let open=smoothstep(11.919,18.137,t);
    let ride=smoothstep(13.43,18.13,t);
    let build=smoothstep(16.13,20.23,t);
    let last=smoothstep(21.43,25.79,t);
    let orbit=0.13*s.special.z-0.571*(t-16.);
    let hit=vec3f(caHit(0u),caHit(2u),caHit(4u));
    let yaw=0.351*sin(0.417*t+0.117*s.special.z)*(1.-open)+0.071*s.stereo.x;
    let dive=0.193+0.759*(1.-close)+0.109*sin(0.537*t);
    let tilt=mix(dive,0.053+0.057*cos(0.573*t),open);
    let roll=0.109*sin(0.43*t)*(1.-ride);
    let dolly=0.169+0.359*close+0.031*ride+0.031*last;
    let scale=min(dolly,ratio*(0.159+0.467*close+0.031*ride+0.009*last));
    // Follow a quadratic spline through the lead knight's squares.
    // The lens glides past a landing instead of bouncing with the piece.
    let step=u32(floor(beat+0.5));
    let u=fract(beat+0.5);
    let a=caSite(step+63u);
    let b=caSite(step);
    let d=caSite(step+1u);
    let chief=b+0.5*(sq(1.-u)*(a-b)+u*u*(d-b));
    let focus=vec3f(0.913*chief.x,0.897,0.913*chief.y);
    let eye=mix(vec3f(0.,0.491+2.211*open-0.093*last,0.),focus,close);
    return CaTime(aspect,scale,eye,yaw,tilt,roll,beat,ride,open,orbit,build,hit);
}
fn caOrient(v:vec3f,c:CaTime)->vec3f {
    let u=turn(v.xz,c.yaw);
    let yz=turn(vec2f(v.y,u.y),c.tilt);
    return vec3f(turn(vec2f(u.x,yz.x),c.roll),yz.y);
}
fn caProject(p:vec3f,c:CaTime)->vec4f {
    let q=caOrient(p-c.view,c);
    let w=1.-0.053*q.z;
    return vec4f(q.xy*c.scale/vec2f(c.aspect,1.),0.873*w-0.421,w);
}
fn caRing(a:f32,r:f32,h:f32)->vec3f{
    return vec3f(-r*sin(a),h,r*cos(a));
}

struct CaMount{
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) n:vec3f,
    @location(1) @interpolate(perspective,centroid) point:vec3f,
    @location(2) @interpolate(perspective,centroid) note:vec4f,
    @location(3) @interpolate(flat) id:vec3u,
    @location(4) @interpolate(flat) colour:vec3f,
}

fn caBear(p:vec3f,heading:f32,nod:f32)->vec3f {
    let u=turn(p.xy,nod);
    let q=turn(vec2f(u.x,p.z),heading);
    return vec3f(q.x,u.y,q.y);
}
fn caCast(i:u32,c:CaTime)->vec3f{
    let jump=caMove(c.beat+16.*f32(i));
    let step=vec3f(jump.x,jump.y*(0.849+0.177*c.hit.x),jump.z);
    let wave=sin(TAU*fract(c.beat)+PI*f32(i));
    let a=c.orbit+0.5*PI*f32(i);
    let fair=caRing(a,3.251,2.047+0.273*wave+0.159*c.hit.y);
    let rank=vec3f(0.,(0.53+0.991*f32(i))*sin(PI*c.ride),0.);
    return mix(step,fair,c.ride)+rank;
}

// Paint responds immediately, while the keys and the plinths
// share a softer attack over the most recent three hops.
fn caSpring(k:f32)->f32{
    let travel=0.231*sampleHistory(k,0.)+0.417*sampleHistory(k,1.)+0.352*sampleHistory(k,2.);
    return 0.123*travel+0.031*sampleHistory(k,13.+51.*k);
}

fn caFoot(k:u32)->f32{
    let q=caSite(k)+3.5;
    return caSpring((16.*q.x+2.*q.y+1.)/128.);
}

@vertex fn caCanter(@location(0) point:vec4i,@location(1) normal:vec4f,
                    @location(2) code:vec4u,@builtin(instance_index) i:u32)->CaMount {
    let c=caLook();
    var site=caCast(i,c);
    let square=u32(floor(c.beat))+16u*i;
    let step=smoothstep(0.061,0.977,fract(c.beat));
    let floor=mix(caFoot(square),caFoot(square+1u),step);
    site.y+=(floor+0.041*c.hit.x)*(1.-c.ride);
    let grown=smoothstep(16.211,18.929,s.special.y);
    let close=code.y==0u && grown>=1.;
    let shut=code.y>=2u && grown<=0.;
    let pole=code.y==5u;
    if close || shut || (pole && c.build<=0.) {
        return CaMount(vec4f(2.,2.,2.,1.),vec3f(0.),vec3f(0.),vec4f(0.),code.xyz,vec3f(0.));
    }
    let home=vec3f(point.xyz)*(2./32767.);
    let dark=(i%2u)==1u;
    let dye=select(CA_BERRY,CA_JADE,dark);
    let size=0.937+0.457*grown-0.227*sin(PI*c.ride);
    let gallop=sin(TAU*fract(c.beat)+PI*f32(i));
    let phase=TAU*fract(c.beat*0.25);
    let heading=select(0.,PI,i>=2u)+0.319*cos(phase)+0.211*s.stereo.x;
    let bearing=heading*(1.-c.ride);
    let spin=c.orbit+0.5*PI*f32(i);
    let scope=0.113*gallop+0.093*c.hit.x;
    let nod=scope*(0.47+0.53*c.ride)+0.049*c.ride;
    var p=home;
    var n=normal.xyz;
    if code.y==0u { p*=1.-grown; }
    if code.y==3u || code.y==4u {
        let aft=code.z==1u;
        let leg=vec2f(select(0.,-1.031,aft),0.139);
        let joint=select(leg,vec2f(-1.119,0.257),code.y==3u);
        let hoof=select(-1.,1.,code.w==1u)*(0.189*gallop+0.157*c.hit.x);
        let arc=select(hoof,0.191*cos(TAU*fract(c.beat))+0.231*c.hit.z,code.y==3u);
        p=vec3f(turn(p.xy-joint,arc)+joint,p.z);
        n=vec3f(turn(n.xy,arc),n.z);
    }
    if code.y>=2u { p=mix(vec3f(0.,0.231,0.),p,grown); }
    let centre=vec3f(0.577,0.,0.)*grown;
    p=caBear(p+centre,bearing,nod)*size;
    n=caBear(n,bearing,nod);
    if pole {
        // Keep the shaft still while the saddle rises and falls.
        p=vec3f((home.x+0.577)*grown,home.y*1.861+2.791-site.y,home.z*grown);
        p.y*=c.build;
        n=normal.xyz;
    }
    // Ease the angle of the turntable in from the sixteenth second.
    let anchor=0.13*s.special.z+0.5*PI*f32(i);
    let rotation=atan2(sin(anchor),cos(anchor))*c.ride+(spin-anchor)*c.ride;
    p=site+caBear(p,rotation,0.);
    let facing=caOrient(caBear(n,rotation,0.),c);
    let ink=caSound(0.5+p.x*0.119);
    return CaMount(caProject(p,c),facing,home,ink,vec3u(code.xy,i),dye);
}

@fragment fn caGilt(v:CaMount)->@location(0) vec4f {
    let n=v.n*inverseSqrt(max(1.e-6,dot(v.n,v.n)));
    let mat=v.id.x;
    let dark=(v.id.z%2u)==1u;
    let dye=v.colour;
    let p=v.point;
    let note=v.note;
    let mixIn=note.x+0.517*note.y+0.379*note.z+select(-0.77,0.77,dark)*note.w;
    let sun=dot(n,vec3f(-0.519,0.611,0.597));
    let rim=sq(1.-satur(n.z));
    let east=pin(n.y+0.391*n.z-0.173,0.079);
    let glint=pin(1.-dot(n,vec3f(-0.371,0.611,0.699)),0.071);
    let strip=pin(n.x+0.411,0.147);
    let grain=0.77+0.19*noise2(p.xy*vec2f(27.3,97.7));
    var coat=select(CA_CREAM*0.83,CA_INK+0.531*CA_MID,dark)*grain;
    if mat==0u {coat=CA_INK;}
    if mat==1u {coat=CA_GOLD*(0.57+east+0.73*strip);}
    if mat==2u {coat=mix(CA_INK,dye,0.319);}
    if mat==7u {coat=mix(CA_INK,dye,0.71);}
    if mat==3u {coat=dye*(3.+mixIn);}
    let diffuse=coat*(0.29+0.831*satur(sun)+0.311*mixIn);
    let silk=CA_CREAM*(0.527*glint+0.277*east+0.089*strip);
    let shine=(dye+CA_GOLD*0.391)*(rim+0.091)*(0.373+mixIn*0.91);
    return vec4f(diffuse+silk+shine,1.);
}

struct CaTile {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) local:vec3f,
    @location(1) @interpolate(perspective,centroid) floor:vec2f,
    @location(2) @interpolate(flat) note:vec4f,
    @location(3) @interpolate(flat) gems:vec4f,
    @location(4) @interpolate(flat) sides:vec4f,
    @location(5) @interpolate(flat) a:vec4f,
    @location(6) @interpolate(flat) b:vec4f,
}

@vertex fn caSquare(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->CaTile {
    let c=caLook();
    let r=f32(i/8u);
    let f=f32(i%8u);
    let centre=vec2f(f,r)-3.5;
    let id=v/6u;
    let side=id>1u;
    let corner=array<u32,6>(0u,1u,2u,1u,2u,3u)[v%6u];
    let uv=vec2f(f32(corner&1u),f32(corner/2u))-0.5;
    let sign=f32(id%2u)-0.5;
    var p=vec3f(uv.x,sign,uv.y);
    if id==2u || id==3u {p=p.xzy;}
    if id==4u || id==5u {p=p.yxz;}
    let k=(16.*f+2.*r+1.)/128.;
    let a=caSound(k);
    let arm=0.917+0.411*length(centre);
    let lift=0.891*c.stage;
    let brass=caSpring(k)+0.041*c.hit.x;
    let q=centre+p.xz*mix(0.983,1.,c.stage);
    // Roll all sixty-four squares into a round turntable without gaps.
    let circle=1.137*q*sqrt(1.-q.yx*q.yx/32.);
    let floor=turn(mix(q,circle,c.stage),-0.571*(s.special.y-16.)*c.stage);
    let rise=sin(PI*c.stage)*cos(arm*2.+s.special.y);
    let h=(p.y-0.5)*0.379+brass*(1.-lift)+0.551*rise;
    let site=vec3f(floor.x,h,floor.y);
    let ab=vec4f(caCast(0u,c).xz,caCast(1u,c).xz);
    let cd=vec4f(caCast(2u,c).xz,caCast(3u,c).xz);
    let gems=vec4f(f32((i+i/8u)%2u),f,r,c.stage);
    let sides=vec4f(select(1.,0.,side),h,c.hit.z,c.beat);
    return CaTile(caProject(site,c),p,floor,a,gems,sides,ab,cd);
}

fn caEdge(x:f32,w:f32)->f32{
    let aa=0.61*fwidth(x);
    let h=w*w+aa*aa;
    return w*sqrt(h)/(x*x+h);
}

@fragment fn caMarble(v:CaTile)->@location(0) vec4f {
    let dark=v.gems.x==1.;
    let p=v.local;
    let q=abs(p.xz);
    let edge=max(q.x,q.y);
    let cut=caEdge(edge-0.433,0.019);
    let shape=caEdge(length(q-0.357)-0.031,0.013);
    let pitch=v.gems.y/7.;
    let patina=mix(CA_JADE,CA_FIRE,pitch);
    let tone=v.note;
    let live=tone.x+0.53*tone.y+0.217*tone.z+tone.w*0.911*(v.gems.z/3.5-1.);
    let gr=vec2f(p.x+v.gems.y,p.z+v.gems.z);
    let quartz=noise2(gr*4.77);
    let vein=noise2(4.931*gr+vec2f(0.,quartz)*7.71);
    let ivory=CA_CREAM*(0.193+0.291*quartz+0.133*vein);
    let marble=CA_INK+CA_BERRY*(0.053+0.071*quartz);
    let base=select(ivory,marble,dark);
    let face=base+patina*live*0.319;
    let rim=(CA_GOLD*0.79+patina*live)*(cut*0.317+shape*0.61);
    let depth=CA_GOLD*(0.319+live)*caEdge(p.y,0.061);
    let pad=CA_INK+0.31*CA_BERRY+depth;
    let path=caEdge(abs(q.x+q.y)-0.219,0.027);
    let tile=mix(pad,face+rim+path*live*patina*(0.91+v.sides.z),v.sides.x);
    let a=length(v.floor-v.a.xy);
    let b=length(v.floor-v.a.zw);
    let d=length(v.floor-v.b.xy);
    let e=length(v.floor-v.b.zw);
    let closest=min(min(a,b),min(d,e));
    let shadow=1.-smoothstep(0.17,0.573,closest);
    let ring=caEdge(closest-0.53,0.041);
    let near=min(a,d)-min(b,e);
    let lamp=mix(CA_FIRE,CA_JADE,smoothstep(-0.091,0.091,near));
    let glow=lamp*ring*sq(cos(PI*fract(v.sides.w)));
    let col=mix(tile*(1.-0.761*shadow)+glow,tile*(1.-0.237*shadow),v.gems.w);
    return vec4f(col,1.);
}

struct CaSilk {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) cloth:vec2f,
    @location(1) notes:vec4f,
    @location(2) @interpolate(flat) spec:vec3f,
}

@vertex fn caTop(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->CaSilk{
    let c=caLook();
    let u=f32(v/2u)/128.;
    let edge=f32(v%2u);
    let a=TAU*u+c.orbit;
    let b=c.build;
    let scallop=sq(sin(PI*u*16.));
    let tall=5.641*b;
    let path=vec2f(4.491,4.611)*b;
    var h=tall-0.51;
    var r=path.y;
    switch i {
        case 0u: {h=mix(-0.391,tall,edge); r=0.941*b;}
        case 1u: {h=tall-0.191+1.057*edge*b; r=mix(path.x,0.217*b,edge);}
        case 2u: {h=tall-0.719+0.561*edge-0.251*scallop*(1.-edge); r=path.x;}
        case 3u: {h=tall-0.241+0.141*edge; r=path.y;}
        case 4u: {h=-0.579+0.521*edge; r=4.53*c.stage;}
        case 5u: {h=-0.659+0.191*edge; r=4.581*c.stage;}
        default: {h=tall+0.831+0.561*edge; r=0.377*b*(1.-0.91*edge);}
    }
    let p=caRing(a,r,h);
    let ink=caSound(0.5+p.x*0.109);
    let spec=vec3f(f32(i),c.hit.x,c.hit.z);
    return CaSilk(caProject(p,c),vec2f(u,edge),ink,spec);
}
@fragment fn caCanvas(v:CaSilk)->@location(0) vec4f {
    let i=u32(v.spec.x);
    let t=v.cloth;
    let k=sin(16.*PI*t.x);
    let awning=mix(CA_BERRY,0.67*CA_CREAM,smoothstep(-0.07,0.07,k));
    let lamp=caEdge(sin(t.x*PI*48.),0.21)*caEdge(t.y-0.5,0.213);
    let piping=caEdge(k,0.081);
    let wire=caEdge(t.y-0.11,0.037)+caEdge(t.y-0.91,0.053);
    let row=caEdge(sin(16.*PI*t.x),0.131);
    let silk=0.411+0.391*abs(k);
    let live=v.notes.x+0.631*v.notes.y+0.319*v.notes.z;
    let bulbs=CA_GOLD*lamp*(1.9+2.11*live+v.spec.z);
    let trim=CA_GOLD*(0.391+wire+live*0.391);
    var col=awning*(silk+live*0.531)+CA_GOLD*piping;
    if i==0u {col=CA_INK+CA_JADE*sq(t.y-0.5)+CA_GOLD*row*(0.271+live);}
    if i==2u || i==4u {col=CA_BERRY*silk+trim*wire+bulbs;}
    if i==3u || i==5u || i==6u {col=trim+0.271*v.spec.y;}
    return vec4f(col,1.);
}

@fragment fn caMidway(v:Pixel)->@location(0) vec4f {
    let t=s.special.y;
    let uv=v.uv;
    let p=(uv-0.5)*vec2f(s.view.x/s.view.y,1.);
    let tone=caSound(uv.x);
    let live=tone.x+0.557*tone.y+0.371*tone.z;
    let day=smoothstep(12.91,18.39,t);
    let sway=p.x+0.071*sin(t*0.773+1.719*p.y)+tone.w*0.017;
    let fold=0.5+0.5*sin(29.53*sway+0.971*cos(7.3*sway));
    let blue=mix(vec3f(0.021,0.019,0.063),vec3f(0.041,0.213,0.379),day);
    let red=CA_BERRY*(0.17+0.159*fold);
    let dusk=mix(blue,red,0.679-0.437*day);
    let glow=pin(p.y+0.107,0.311);
    let velvet=dusk*(0.53+glow+live)*(0.47+0.391*fold);
    let q=vec2f(sway*12.71,p.y*9.37-0.237*t);
    let id=seedAt(floor(q));
    let d=length(fract(q)-0.5);
    let bead=pin(d,0.077+0.057*live)+0.171*pin(d-0.113,0.041);
    let ray=pin(fract(q.x)-0.5,0.037);
    let stop=1.-smoothstep(0.371,0.5,d);
    let width=sampleDetail(127.*uv.x,0).y;
    let rope=bead*stop*(0.271+0.617*id)+0.091*ray;
    let glowInk=mix(CA_GOLD,CA_JADE,satur(0.711*id+width));
    let lamps=glowInk*rope*(0.091+0.221*day+live+1.317*width*tone.x);
    let vignette=0.37+0.57*pin(length(p),0.631);
    return vec4f((velvet+lamps)*vignette,1.);
}
