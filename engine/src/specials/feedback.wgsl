// Feedback. Six strings, vibrating between two fixed nodes. On the
// way out, the spectrum splits at the fingerboard and climbs either
// side of the neck in plumes of stage light.
const FB_RED=vec3f(1.73,0.037,0.021);
const FB_AMBER=vec3f(2.113,0.641,0.069);
const FB_PEARL=vec3f(1.57,1.33,1.013);
const FB_BLUE=vec3f(0.041,0.179,1.79);
const FB_LIME=vec3f(0.571,1.917,0.213);
const FB_MINT=vec3f(0.031,1.17,1.379);
const FB_LAVA=vec3f(1.041,0.013,0.399);

struct Feedback {
    t:f32, id:f32, twist:f32, solo:f32, aspect:f32,
    angle:vec3f, shift:vec3f, scale:f32,
}

fn fbShow()->Feedback {
    let t=s.special.y;
    let id=s.special.z*0.191;
    let aspect=s.view.x/s.view.y;
    let portrait=1.-smoothstep(0.631,1.317,aspect);
    let boom=smoothstep(5.47,11.71,t)*(1.-smoothstep(16.71,22.57,t));
    let solo=smoothstep(2.11,7.41,t)*(1.-smoothstep(19.31,25.37,t));
    let swing=sin(0.43*t+id);
    let pan=0.179*sin(t*0.613+id)+0.007*s.stereo.x;
    let yaw=0.119+0.651*cos(t*0.343+id);
    let tilt=pan-0.313*boom+0.229*sin(0.381*t);
    let roll=mix(0.281+0.239*swing,1.317+0.13*swing,portrait);
    let u=abs(cos(roll));
    let v=abs(sin(roll));
    let size=min(aspect/(1.719*u+0.439*v),1./(1.719*v+0.479*u));
    let zoom=min(size,1.427-0.421*boom-0.081*solo)*(0.941+0.057*solo+(0.021-0.119*portrait)*boom);
    let delta=turn(vec2f(0.031*boom,0.031-0.079*boom+0.047*s.pose.y),roll);
    let drift=vec3f(delta,0.089*s.rhythm.z);
    return Feedback(t,id,boom,solo,aspect,vec3f(tilt,yaw,roll),drift,zoom);
}

fn fbStage(p:vec3f,h:Feedback)->vec3f {
    let k=turn(p.yz,h.angle.x);
    let j=turn(vec2f(p.x,k.y),h.angle.y);
    return vec3f(turn(vec2f(j.x,k.x),h.angle.z),j.y);
}

fn fbClip(p:vec3f,h:Feedback)->vec4f {
    let depth=5.7-p.z;
    return vec4f(p.xy*h.scale*5.7/vec2f(h.aspect,1.),depth-0.57,depth);
}

// Keep both the heel and the head rigid. Bending vanishes with
// zero slope at the joints, even at the largest forward excursion.
struct Fretting {
    p:vec3f, n:vec3f,
}
fn fbCurve(p:vec3f,n:vec3f,h:Feedback)->Fretting {
    let u=satur((p.x+0.203)/1.233);
    let arc=sin(PI*u);
    let lift=arc*arc*h.twist;
    let slope=sin(TAU*u)*PI*h.twist/1.233;
    let voice=h.t*1.19+h.id+0.157*s.lead.z;
    let bend=vec2f(0.259*sin(voice),0.343+0.091*cos(voice));
    let twist=lift*1.391*sin(voice*0.73+3.91*u);
    let yz=turn(p.yz,twist);
    let norm=turn(n.yz,twist);
    let normal=vec3f(n.x-slope*dot(bend,norm),norm);
    return Fretting(vec3f(p.x,yz+lift*bend),normal);
}

fn fbDye(key:f32)->vec3f {
    let deep=mix(FB_RED,FB_AMBER,smoothstep(0.,0.11,key));
    let red=mix(deep,FB_LAVA,smoothstep(0.113,0.317,key));
    let blue=mix(FB_BLUE,FB_MINT,smoothstep(0.51,0.73,key));
    return mix(mix(red,blue,smoothstep(0.33,0.53,key)),FB_LIME,smoothstep(0.83,1.,key));
}

fn fbNote(i:u32)->f32 {
    let k=i%12u;
    return s.notes[k/4u][k%4u];
}

struct Ax {
    @builtin(position) pos:vec4f,
    @location(0) local:vec3f,
    @location(1) world:vec3f,
    @location(2) n:vec3f,
    @location(3) @interpolate(flat) info:vec4u,
    @location(4) @interpolate(flat) lamp:vec3f,
}

@vertex fn feedbackWood(@location(0) point:vec4i,@location(1) normal:vec4f,
                        @location(2) code:vec4u)->Ax {
    let h=fbShow();
    let q=vec3f(point.xyz)*(2./32767.);
    let family=code.y;
    let j=code.z;
    var spot=vec3f(0.);
    var p=q;
    var n=normal.xyz;
    if family==7u {
        let pivot=array(vec2f(-1.101,-0.266),vec2f(-0.961,-0.221),vec2f(-0.827,-0.167))[j];
        let phase=0.79+2.93*s.spectrum[j];
        p=vec3f(pivot+turn(q.xy-pivot,phase),q.z);
        n=vec3f(turn(n.xy,phase),n.z);
    }
    if family==3u || family==4u {
        let key=f32(j)/24.;
        let lit=sampleHistory(key,0.);
        let chord=fbNote(j+4u);
        spot=fbDye(key)*(0.781*lit+0.513*chord);
    }
    if family==6u && code.w>0u {
        let key=(f32(code.w)-0.5)/6.;
        spot=fbDye(key)*(0.117+2.37*sampleHistory(key,0.));
    }
    let bend=fbCurve(p,n,h);
    let world=fbStage(bend.p,h)+h.shift;
    return Ax(fbClip(world,h),q,world,fbStage(bend.n,h),code,spot);
}

// Bands of flame trapped under a layer of black cherry lacquer.
fn fbShell(p:vec2f)->vec3f {
    let t=s.special.y;
    let x=vec2f(p.x*2.71,p.y*5.731);
    let b=weaveCloud(x+vec2f(0.21*t,0.137*t));
    let c=weaveCloud(x.yx*1.73+1.713*b);
    let l=sin(5.18*x.y+21.7*b+16.3*c);
    let v=0.47+0.327*l+0.337*c;
    let aubergine=vec3f(0.079,0.009,0.107);
    let wine=mix(aubergine,FB_LAVA,0.61*smoothstep(0.451,0.89,v));
    return mix(wine,FB_AMBER,0.81*smoothstep(0.86,1.031,v));
}

// Short contact shadows on the flat top. Keep them in the
// instrument's own reference frame as it turns under the lights.
fn fbShade(p:vec2f)->f32 {
    let bridge=vec2f(abs(p.x+0.937)-0.091,abs(p.y)-0.131);
    let guard=vec2f(abs(p.x+0.641)-0.231,abs(p.y)-0.149);
    let d=min(max(bridge.x,bridge.y),max(guard.x,guard.y));
    let dial=min(min(length(p-vec2f(-1.101,-0.266)),length(p-vec2f(-0.961,-0.221))),
                 length(p-vec2f(-0.827,-0.167)))-0.043;
    let shadow=0.293+0.707*smoothstep(-0.041,0.043,d);
    return shadow*(0.119+0.881*smoothstep(0.,0.049,dial));
}

@fragment fn feedbackVarnish(p:Ax)->@location(0) vec4f {
    let material=p.info.x;
    var n=normalize(p.n);
    let q=p.local.xy;
    var ao=1.;
    if material==7u && p.info.y==1u && n.z>0.731 {
        let cap=vec2f(q.x+0.891,q.y)*vec2f(0.433,1.079);
        n=normalize(n+vec3f(cap*dot(cap,cap)*3.73,0.));
        ao=fbShade(q);
    }
    let eye=normalize(vec3f(0.,0.,5.7)-p.world);
    let r=reflect(-eye,n);
    let fres=sq(1.-satur(dot(n,eye)));
    let light=normalize(vec3f(-0.441+0.39*s.stereo.x,0.629,0.731));
    let shade=satur(dot(n,light));
    let bar=pin(r.x+0.31*r.y+0.391,0.117);
    let wire=pin(r.x-0.551*r.y-0.17,0.041);
    let roof=pin(r.y-0.53,0.231);
    let board=pin(r.y+0.347,0.131);
    let cold=FB_MINT*roof+FB_PEARL*(bar+0.59*wire);
    let warm=FB_AMBER*board+FB_LAVA*pin(r.y+0.813,0.151);
    let spec=cold+warm;
    var body=vec3f(0.043,0.031,0.047);
    var shine=vec3f(0.103);
    switch material {
        case 1u: {
            body=vec3f(1.033,0.31,0.071);
            shine=vec3f(1.59,0.79,0.31);
        }
        case 3u: {
            body=FB_PEARL*0.873+2.17*p.lamp;
        }
        case 5u,6u: {
            body=vec3f(0.57,0.569,0.541);
            shine=vec3f(1.33,1.47,1.631);
        }
        case 7u: {
            body=fbShell(p.local.xy);
            shine=vec3f(0.107+0.297*fres);
        }
        case 8u: {
            body=vec3f(0.193,0.073,0.019)*(0.51+0.223*sin(319.*p.local.y));
        }
        default: {}
    }
    let wrapped=0.167+0.773*shade;
    let rim=FB_MINT*(0.331+0.63*s.rhythm2.x)*fres;
    let light0=(body*wrapped+spec*shine)*ao+rim+p.lamp;
    return vec4f(light0,1.);
}

struct Amp {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) edge:f32,
    @location(1) @interpolate(perspective,centroid) light:vec3f,
}

// Use the vibrating span to determine the projected normal. An
// unchanging "up" would turn the steel edge-on at the top of a wave.
fn fbStringPoint(u:f32,lane:f32,bow:f32,excite:f32,h:Feedback)->vec3f {
    let x=-0.89+1.92*u;
    let y=(0.5-lane)*mix(0.169,0.117,u);
    let z=mix(0.113,0.107,u);
    let hold=sin(PI*u);
    let harm=sin(PI*3.*u)*cos(13.73*h.t+7.17*lane);
    let ring=(0.71*sin(h.t*17.79+13.*lane)*hold+0.29*harm)*excite;
    let beam=h.solo*hold*hold;
    let angle=h.t*0.731+lane*TAU*0.87+u*6.01;
    let flare=vec2f(0.471*cos(angle),0.461+0.237*sin(angle));
    let q=vec3f(x,y,z);
    let bar=fbCurve(q,vec3f(0.,0.,1.),h);
    let vibrato=vec2f(0.029+0.137*h.solo,0.011)*ring;
    let kick=beam*(0.37+0.563*h.twist+0.173*bow);
    let p=bar.p+vec3f(0.,kick*flare+vibrato);
    return fbStage(p,h)+h.shift;
}

@vertex fn feedbackString(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->Amp {
    let h=fbShow();
    let u=f32(v/2u)/112.;
    let side=2.*f32(v%2u)-1.;
    let lane=f32(i)/5.;
    let key=(f32(i)+0.5)/6.;
    let air=sampleDetail(127.*key,0);
    let live=sampleHistory(key,0.);
    let lag=1.+79.*u;
    let past=sampleHistory(key,lag);
    let bow=(past+sampleHistory(key,lag+4.)+sampleHistory(key,lag+8.))/3.;
    let excite=live+0.51*air.z;
    let world=fbStringPoint(u,lane,bow,excite,h);
    let ahead=fbStringPoint(u+0.003,lane,bow,excite,h);
    let axis=ahead-world;
    let span=axis.xy+world.xy*axis.z/(5.7-world.z);
    let turnNormal=vec2f(-span.y,span.x)/max(0.00001,length(span));
    let beam=h.solo*sq(sin(PI*u));
    let size=0.0033-0.0009*lane+0.0019*live+0.0021*beam;
    let across=turnNormal*side*size;
    let core=vec3f(1.071,0.91,0.789);
    let col=core+fbDye(key)*(beam+2.7*past+1.73*live+1.47*air.z);
    return Amp(fbClip(world+vec3f(across,0.),h),side,col);
}

@fragment fn feedbackSteel(p:Amp)->@location(0) vec4f {
    let shine=1.31-0.59*sq(satur(abs(p.edge)));
    return vec4f(max(p.light,vec3f(0.))*shine,1.);
}

@vertex fn feedbackPlume(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->Amp {
    let h=fbShow();
    let side=select(-1.,1.,i>=96u);
    let band=i%96u;
    let key=(f32(band)+0.5)/96.;
    let root=-0.89+1.92*exp2(-key*2.);
    let u=f32(v/2u)/28.;
    let edge=f32(v%2u)*2.-1.;
    let age=u*91.;
    let air=detailHistory(key,age);
    let old=sampleHistory(key,age);
    let gain=1.+side*0.91*(2.*air.x-1.);
    let mass=satur(sqrt((old+0.47*air.z)*gain)*(0.413+1.037*key));
    let live=satur(sqrt(sampleHistory(key,0.))*(0.413+1.037*key));
    let height=0.081+0.153*h.solo+0.193*h.twist+live*0.617+mass*0.219;
    let wave=sin(7.13*key+1.13*h.t+u*3.27+h.id);
    let plume=u*height;
    let drift=u*0.391*h.solo*wave;
    let pull=key*0.179*cos(h.t*1.73+u*9.19)*plume;
    let base=fbCurve(vec3f(root,side*(0.071+0.031*key),0.079),vec3f(0.,1.,0.),h);
    let across=normalize(base.n);
    let lift=vec3f(drift+pull,side*plume,-u*0.69);
    let shape=vec3f(0.,across.yz*side*plume);
    let flow=mix(shape,lift,0.47+0.53*u);
    let taper=1.-u;
    let width=0.0011+0.0107*exp2(-1.417*key)*taper*(0.319+0.913*mass+0.661*live);
    let p=base.p+flow+vec3f(width*edge,0.,0.);
    let dye=fbDye(key);
    let color=(0.061+1.03*mass+0.71*live)*dye+0.47*air.z*FB_PEARL;
    return Amp(fbClip(fbStage(p,h)+h.shift,h),edge,color*(1.-u));
}

@fragment fn feedbackFire(p:Amp)->@location(0) vec4f {
    let core=1.21-0.97*sq(satur(abs(p.edge)));
    return vec4f(max(p.light,vec3f(0.))*core,1.);
}

@fragment fn feedbackSmoke(p:Pixel)->@location(0) vec4f {
    let h=fbShow();
    let q=(p.uv-0.5)*vec2f(h.aspect,-1.)*2.;
    let d=turn(q,-h.angle.z);
    let flow=weaveCloud(d*vec2f(1.337,2.91)+vec2f(h.t*0.031,h.id-0.091*h.t));
    let light=pin(d.y+0.271*(flow-0.53),0.433);
    let base=mix(vec3f(0.009,0.003,0.027),vec3f(0.113,0.039,0.173),flow);
    let blue=mix(FB_BLUE,FB_LAVA,0.5+0.5*cos(2.39*d.x+0.37*h.t+h.id));
    let gleam=pow(max(0.,flow),3.)*(0.31+0.271*s.rhythm2.x);
    return vec4f(base*(0.331+light)+blue*gleam*light,1.);
}
