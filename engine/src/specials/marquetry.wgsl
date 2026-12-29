// Marquetry. Five sets of parallel lines give a pair of rhombs.
// Each crossing makes one piece of inlay with a hinged central vein.
const MK_DARK=vec3f(0.021,0.006,0.019);
const MK_PEARL=vec3f(1.497,1.71,1.31);
const MK_MAPLE=vec3f(1.171,0.597,0.319);
const MK_ROSE=vec3f(0.497,0.091,0.041);
const MK_OPAL=vec3f(0.031,1.117,0.911);
const MK_BLUE=vec3f(0.031,0.219,1.271);
const MK_PINK=vec3f(0.913,0.153,0.69);
const MK_GOLD=vec3f(1.99,0.831,0.119);

fn mkNote(f:f32)->vec4f{
    let k=satur(f);
    let d=sampleDetail(k*127.,0);
    let live=sampleHistory(k,0.);
    let tail=sampleHistory(k,19.+77.*k);
    let slow=sampleHistory(k,123.+87.*k);
    return vec4f(live+0.491*d.z,tail,slow,live*(2.*d.x-1.));
}

fn mkPulse(i:u32)->f32{
    let age=s.marks[i];
    let d=9.81*(age-0.071);
    let w=smoothstep(vec4f(-0.023),vec4f(0.069),age);
    return dot(s.marks[i+1u],w/(1.+d*d));
}

struct MkCell {
    p:vec2f,
    w:f32,
    h:f32,
    spin:f32,
    id:f32,
    kind:f32,
    hero:f32,
}

fn mkGrid(j:u32)->vec2f {
    let angle=(f32(j)*0.2+0.05)*TAU;
    return vec2f(cos(angle),sin(angle));
}

// Construct the dual of de Bruijn's pentagrid directly. The two
// crossing lines contribute half steps. Count the lines below the
// intersection in each remaining family to locate the common centre.
fn mkRhomb(i:u32)->MkCell{
    let m=i/10u;
    let x=f32(m%13u)-6.;
    let y=f32(m/13u)-6.;
    let j=i%5u;
    let slim=(i%10u)>=5u;
    let k=(j+select(1u,2u,slim))%5u;
    let a=mkGrid(j);
    let b=mkGrid(k);
    let q=(x+0.2)*b-(y+0.2)*a;
    let z=vec2f(q.y,-q.x)/(a.x*b.y-a.y*b.x);
    var centre=(x-0.5)*a+(y-0.5)*b;
    for(var h=0u;h<5u;h++) {
        if h!=j && h!=k {
            let dir=mkGrid(h);
            centre+=floor(dot(z,dir)-0.2)*dir;
        }
    }
    let spin=TAU*(f32(j)*0.2+select(-0.1,0.25,slim));
    let start=select(0.,1.,i==MK_SOUTH);
    let seed=seedAt(vec2f(x+7.3*f32(i%10u),y+f32(j)*11.71));
    return MkCell(centre,select(0.587785,0.309017,slim),select(0.809017,0.951057,slim),
        spin,seed,select(0.,1.,slim),start);
}

struct MkHinge {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) lens:vec2f,
    @location(1) @interpolate(perspective,centroid) spot:vec2f,
    @location(2) @interpolate(flat) mark:vec4f,
    @location(3) @interpolate(flat) beat:vec4f,
    @location(4) @interpolate(flat) tone:vec4f,
    @location(5) @interpolate(linear,centroid) x:f32,
}

const MK_SOUTH=84u*10u+3u;

// The first five tiles meet at the rosette. The southern tile is
// also the last to leave, passing between the lens and the others.
fn mkPose(v:u32,inst:u32,head:bool)->MkHinge{
    let i=inst/2u;
    let tile=mkRhomb(i);
    let t=s.special.y;
    let hand=2.*f32(inst%2u)-1.;
    let u=f32(v%2u);
    let y=f32(v/2u)/6.-1.;
    let seed=tile.id;
    let e=0.317*s.special.z;
    let radius=length(tile.p);
    let aspect=s.view.x/s.view.y;
    let frame=min(1.,aspect);
    let rose=1.-smoothstep(1.171,9.797,t);
    let intro=1.-smoothstep(1.371,4.877,t);
    let open=mix(10.173+0.279*radius+3.717*seed,16.391,tile.hero);
    let hinge=smoothstep(open,open+3.731,t);
    let lift=smoothstep(open+1.231,open+8.719,t);
    let crowd=1.-tile.hero;
    let close=smoothstep(15.173,22.917,t);
    let solo=close*tile.hero;
    let pull=0.189+0.347*rose+0.171*intro+0.037*close;
    let roll=(0.209*t-1.79)*0.479+0.211*sin(0.53*t+e);
    let kick=mkPulse(0u);
    let clap=mkPulse(2u);
    let hat=mkPulse(4u);
    let pos=turn(tile.p,roll);
    let home=pos*pull*frame;
    let lead=turn(vec2f(0.097,0.),0.61*t+e);
    let slide=vec2f(0.311*sin(1.717*t+TAU*seed),0.619+0.839*seed);
    let path=home+lift*crowd*(slide+0.777*home);
    let fly=turn(path,0.397*lift);
    let cf=mix(fly,lead*frame,solo);
    // Reject complete tiles outside the shot before evaluating
    // their spectrum or projecting the individual wing sections.
    let limit=1.627*mix(pull,0.711,solo)*frame;
    if any(abs(cf)>vec2f(aspect,1.)+limit) {
        return MkHinge(vec4f(2.,2.,2.,1.),vec2f(0.),vec2f(0.),vec4f(0.),vec4f(0.),vec4f(0.),0.);
    }
    let k=satur(0.5+0.5*cf.x/aspect+hand*(0.021+0.137*solo));
    let note=mkNote(k);
    let traffic=note.x+0.619*note.y+0.373*note.z;
    let heat=traffic+note.w*hand*0.73;
    let wave=0.51+0.491*sin(1.31*t-1.617*radius+0.197*s.special.z);
    let beat=TAU*fract(s.wheel.y*0.5);
    let flutter=sin(beat+4.11*seed*crowd+0.713*y);
    let wings=min(1.137,0.473+0.411*flutter+0.169*heat+0.119*clap);
    let width=sampleDetail(k*127.,0).y;
    let tilt=mix(0.119*wave+0.251*heat+0.319*width*note.x,wings,hinge);

    let contour=array<vec2f,13>(
        vec2f(0.083,-0.617),vec2f(0.307,-0.911),vec2f(0.613,-0.919),
        vec2f(0.861,-0.713),vec2f(0.949,-0.491),vec2f(0.873,-0.291),
        vec2f(0.591,-0.151),vec2f(1.011,0.073),vec2f(1.271,0.373),
        vec2f(1.319,0.719),vec2f(1.231,0.939),vec2f(0.671,0.801),
        vec2f(0.117,0.41)
    );
    let wood=vec2f(u*tile.w*(1.-abs(y)),y*tile.h);
    let silk=mix(vec2f(0.,0.31*y),contour[v/2u],u);
    let wing=mix(wood,silk,hinge);
    // Fold the two halves separately. They share every point
    // along the spine, even when a note is panned hard to one ear.
    let x=wing.x*cos(tilt);
    let z=wing.x*sin(tilt);
    let align=tile.spin-PI*round(tile.spin/PI);
    let drift=0.231*sin(0.81*t+3.19*seed)+0.071*s.stereo.x+crowd*0.837*(seed-0.5);
    let angle=mix(align+roll,drift,hinge);
    let small=mix(1.,0.317+0.299*seed-0.117*tile.kind,hinge);
    let span=mix(pull*small,min(0.711,0.581*aspect/frame),solo)*frame;
    if head {
        let shape=smoothstep(0.371,0.897,hinge);
        let headUV=vec2f(2.*u-1.,f32(v/2u));
        let b=vec2f(headUV.x*0.53,1.991*headUV.y-0.869)*shape;
        let loc=cf+turn(b,angle)*span;
        let clip=vec4f(loc.x/aspect,loc.y,0.041,1.);
        return MkHinge(clip,headUV,b,vec4f(hinge,seed,shape,solo),vec4f(kick,hat,clap,0.),note,clip.x*0.5+0.5);
    }
    let offset=turn(vec2f(hand*x,wing.y),angle)*span;
    let p=cf+offset;
    let deep=(0.131+0.149*seed)*lift*crowd;
    let pressure=(0.273*heat+0.091*kick)*(1.-hinge)*u;
    let depth=0.791-0.073*(z+pressure)-deep-0.597*sqrt(solo);
    let screen=vec4f(p.x/aspect,p.y,depth,1.);
    let mark=vec4f(hinge,seed,tile.kind,solo);
    let lit=vec4f(kick,hat,wave,hand*sin(tilt));
    return MkHinge(screen,vec2f(u,y),wing,mark,lit,note,0.5+0.5*screen.x);
}

@vertex fn mkFold(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->MkHinge{
    return mkPose(v,i,false);
}

@vertex fn mkCrown(@builtin(vertex_index) v:u32)->MkHinge{
    return mkPose(v,MK_SOUTH*2u,true);
}

fn mkFine(d:f32,w:f32)->f32{
    let f=0.61*fwidth(d);
    let h=w*w+f*f;
    return w*sqrt(h)/(h+d*d);
}
fn mkCover(d:f32)->f32{
    let blur=max(0.00031,0.691*fwidth(d));
    return 1.-smoothstep(-blur,blur,d);
}

@fragment fn mkInlay(v:MkHinge)->@location(0) vec4f{
    let open=v.mark.x;
    let seed=v.mark.y;
    let slim=v.mark.z;
    let front=v.mark.w;
    let p=v.spot;
    let y=v.lens.y;
    let u=v.lens.x;
    let tilt=v.beat.w;
    let hit=v.beat.x;
    let hat=v.beat.y;
    let wave=v.beat.z;
    let tone=mkNote(v.x);
    let live=tone.x+0.53*tone.y+0.313*tone.z;
    let spread=sampleDetail(127.*satur(v.x),0).y;
    let pan=tone.w*tilt;
    let flash=live+0.617*pan+0.17*v.tone.x;
    let glow=0.119+0.91*flash/(1.+0.693*flash);
    let edge=(1.-abs(y))-p.x/mix(0.587785,0.309017,slim);
    let line=mkFine(edge-0.059,0.011);
    let seam=mkFine(edge,0.051);
    let rub=mix(MK_ROSE,MK_MAPLE,0.17+0.731*seed);
    let colour=mix(rub,MK_OPAL,slim*0.719);
    let splay=noise2(p*vec2f(6.117,3.719)+seed*17.);
    let grain=123.71*p.x+3.71*splay+1.977*cos(7.9*p.y);
    let marbling=sin(grain)*pin(fwidth(grain),2.03);
    let timber=colour*(0.257+0.163*splay+0.051*marbling);
    let enamel=mix(MK_DARK,timber,mkCover(0.019-edge));
    let pattern=mkFine(edge-0.491,0.031)+mkFine(edge-0.319,0.017);
    let button=mkFine(length(vec2f(p.x-0.171,y)),0.041);
    let glinting=mix(MK_GOLD,MK_OPAL,satur(spread*live*1.71));
    let bead=glinting*(pattern+line+0.417*button)*(0.319+glow);
    let hand=mix(MK_OPAL,MK_PINK,0.5+0.43*tilt);
    let trim=seam*(0.719*hand+0.31*MK_GOLD)*(0.031+0.217*hat+glow+0.171*wave+0.911*spread*live);
    let inlay=enamel*(0.47+0.71*wave+glow)+bead+trim;

    // Broad blue reflection with small irregular shifts between
    // neighbouring scales. Ivory spots sit on the darker margin.
    let size=smoothstep(0.071,0.817,front);
    let scales=mix(0.5,noise2(p*vec2f(83.,163.)+91.73*seed),size);
    let az=atan2(p.y-0.053,p.x+0.083);
    let vein=mkFine(sin(13.47*az+0.71*p.x+0.131*splay),0.149);
    let arch=mkFine(u-0.717+0.031*sin(17.*az),0.023);
    let dotlight=length(vec2f(0.037*sin(23.*az+0.71),u-0.879));
    let spot=mkCover(dotlight-0.021)+0.417*mkFine(u-0.951,0.014)*mkFine(cos(23.*az+0.71),0.517);
    let small=mix(0.231*mkFine(u-0.879,0.049),spot,size);
    let band=mkCover(u-0.791+0.019*sin(23.*az+0.71));
    let ocellus=length((p-vec2f(0.61,0.411))*vec2f(0.893,1.21));
    let eye=mkCover(ocellus-0.139);
    let pupil=mix(0.537*mkFine(ocellus,0.103),mkFine(ocellus-0.091,0.017)+mkFine(ocellus,0.019),size);
    let frost=satur(0.431+0.39*tilt+0.351*spread+0.239*(scales-0.5));
    let cobalt=mix(MK_BLUE,MK_OPAL,frost);
    let dye=mix(cobalt,MK_PINK,smoothstep(0.53,1.,seed)*0.69*(1.-front));
    let threads=0.37+0.279*scales+0.339*splay;
    let field=dye*threads*(1.-(0.49+0.391*size)*vein)*(0.69+glow+0.23*hit);
    let body=mkCover(p.x-(0.013+0.053*mkFine(p.y-0.113,0.267)));
    let spine=MK_DARK+MK_GOLD*mkFine(p.x-0.031,0.013)*(0.31+live);
    let silk=mix(MK_DARK*2.,field,band)+MK_GOLD*arch*0.371;
    let feather=mix(silk,MK_DARK,eye)+pupil*MK_GOLD*(0.91+hat);
    let glint=MK_PEARL*(small+mkFine(u-0.981,0.011)*0.191)*(0.71+glow);
    let painted=mix(feather+glint,spine,body);
    let bright=1.-smoothstep(16.71,21.91,s.special.y)*0.517*(1.-front);
    return vec4f(mix(inlay,painted,open)*bright,1.);
}

@fragment fn mkResin(p:Pixel)->@location(0) vec4f{
    let t=s.special.y;
    let tone=mkNote(p.uv.x);
    let v=(p.uv-0.5)*vec2f(s.view.x/s.view.y,1.);
    let k=weaveCloud(3.77*v+vec2f(0.047,0.197)*t);
    let air=0.107+0.119*k+0.157*tone.x+0.127*tone.y;
    let beam=mix(MK_BLUE,MK_OPAL,k)*pin(length(v),0.431)*air;
    let spot=dust(11.3*v+vec2f(0.117,0.31)*t,t);
    return vec4f(MK_DARK+beam+MK_GOLD*spot*(0.49+tone.z),1.);
}

// The closer insect has a jointed abdomen, a pair of compound
// eyes and two feelers that part at the upper-register attacks.
struct MkFinish {
    @location(0) colour:vec4f,
    @builtin(sample_mask) mask:u32,
}

@fragment fn mkHead(v:MkHinge)->MkFinish{
    let p=v.spot/max(v.mark.z,0.003);
    let q=vec2f(abs(p.x),p.y);
    let thorax=length(vec2f(q.x,(q.y-0.181)*0.419))-0.101;
    let belly=length(vec2f(q.x,(q.y+0.259)*0.129))-0.071;
    let head=length(q-vec2f(0.,0.459))-0.089;
    let eye=length(q-vec2f(0.073,0.493))-0.039;
    let a=satur((q.y-0.491)*1.937);
    let tip=0.319+0.071*v.beat.y;
    let whip=0.039+tip*a*a*(1.31-0.31*a);
    let horn=max(abs(q.x-whip)-0.011,abs(q.y-0.749)-0.259);
    let end=length(q-vec2f(0.039+tip,1.007))-0.023;
    let d=min(min(thorax,belly),min(head,eye));
    let silhouette=min(d,min(horn,end));
    let seam=mkFine(d,0.017);
    let rings=mkFine(sin(34.31*q.y),0.317);
    let glint=mkFine(q.x-0.033,0.019);
    let live=mkNote(v.x);
    let light=MK_GOLD*(0.49+live.x+0.53*v.beat.x);
    let abdomen=MK_DARK+glint*MK_BLUE*(0.173+0.311*live.y);
    let chitin=abdomen+light*(0.53*seam+0.31*rings*(1.-smoothstep(-0.13,0.097,q.y)));
    let coat=mix(chitin,MK_OPAL*(0.397+live.x+0.71*glint),mkCover(eye));
    // Match the four samples in the sculpture pass. Keep the thin
    // tips on fractional pixels without an extra transparent layer.
    let coverage=mkCover(silhouette);
    let mask=array<u32,5>(0u,1u,9u,13u,15u)[u32(round(4.*coverage))];
    let colour=select(coat,light,horn<0. || end<0.);
    return MkFinish(vec4f(colour,1.),mask);
}
