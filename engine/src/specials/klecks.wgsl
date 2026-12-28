// Klecks. A print pulled from a wet, folded leaf. Low notes at the foot,
// high notes at the crown. Both pages carry the same cut edge but retain
// different amounts of ink according to the stereo position of each note.
const KK_NAVY=vec3f(0.011,0.017,0.039);
const KK_RAG=vec3f(1.071,0.887,0.619);
const KK_LAKE=vec3f(0.917,0.019,0.047);
const KK_BLUE=vec3f(0.009,0.173,0.313);
const KK_COPPER=vec3f(1.379,0.671,0.177);

struct Klecks {
    paper:vec2f,
    light:f32,
    side:f32,
    opening:f32,
}

fn kkSpread(uv:vec2f)->Klecks {
    let a=s.view.x/s.view.y;
    let t=s.special.y;
    let id=0.381*s.special.z;
    let open=smoothstep(-0.71,5.737,t);
    let end=smoothstep(19.337,26.01,t);
    let stretch=vec2f(max(1.,a/2.07),max(1.,0.793/a));
    let zoom=0.691+0.227*open+0.021*sin(t*0.53+id)-0.239*end;
    let phi=0.031*sin(0.411*t+id)-0.073*(1.-open);
    let q=turn((uv-0.5)*vec2f(a,-1.)*2.,phi)*stretch/vec2f(a,1.)/zoom;
    let side=sign(q.x);
    let angle=mix(1.293,0.183,open*(1.-end))+0.071*sin(t*0.91+id)+q.y*0.047;
    let lift=sin(angle);
    // Inverse perspective on the two leaves. The outside edges bend
    // towards us as the crease closes.
    let x=abs(q.x)/(cos(angle)+0.351*lift*abs(q.x));
    let y=q.y*(1.-0.351*lift*x);
    let light=(0.963-0.247*lift*side)*(0.719+0.281*open);
    return Klecks(vec2f(x,y),light,side,open);
}

fn kkPool(p:vec2f,origin:vec2f,radii:vec2f,tilt:f32)->f32 {
    let q=turn(p-origin,tilt)/radii;
    return (1.-length(q))*min(radii.x,radii.y);
}

fn kkMelt(a:f32,b:f32,r:f32)->f32 {
    let k=max(0.,r-abs(a-b));
    return max(a,b)+0.25*k*k/r;
}

struct KlecksInk {
    now:f32,
    echo:f32,
    shear:f32,
    attack:f32,
}
fn kkSample(page:Klecks)->KlecksInk {
    let q=page.paper;
    let phase=0.513*s.special.y+s.special.z;
    let curve=q.x*(0.153*cos(q.y*4.7+phase)+0.071*sin(q.x*7.31-phase));
    let key=satur(0.5+q.y*0.53+0.417*curve);
    let wet=sampleHistory(key,0.);
    let dry=sampleHistory(key,9.+min(193.,169.*q.x));
    let air=sampleDetail(key*127.,0);
    let bias=page.side*(2.*air.x-1.);
    return KlecksInk(wet*(1.+0.43*bias),dry,air.y*wet,air.z);
}

// Each impact presses another round tongue of ink into the dry edge.
// Mirror its arrival, attenuating the lighter side of a stereo hit.
fn kkImpact(p:vec2f,ear:f32,lane:u32)->f32 {
    let age=s.marks[lane*2u];
    let pos=s.side[lane];
    let strike=0.179+0.821*smoothstep(vec4f(0.),vec4f(0.079),age);
    let power=s.marks[lane*2u+1u]*strike*(1.-smoothstep(vec4f(0.13),vec4f(0.619),age));
    let y=-0.479+0.479*f32(lane);
    let dst=vec2f(0.21,y);
    let r=length((p-dst)*vec2f(1.,1.37));
    let d=(r-0.127-0.871*age)*12.71;
    return dot(power*(1.+ear*0.837*pos),1./(1.+d*d))*pin(p.y-y,0.307);
}

// A few broad pools suggest a figure. Break up only the boundary, so
// that the large white shapes remain as readable as the black ones.
struct KlecksMark {
    ink:f32,
    grain:f32,
    kit:vec3f,
}
fn kkPress(page:Klecks,k:KlecksInk)->KlecksMark {
    let t=s.special.y;
    let id=s.special.z*0.511;
    let phase=0.571*t+id;
    let fly=smoothstep(4.113,10.67,t);
    let split=smoothstep(11.719,18.79,t);
    let angle=0.217*sin(phase);
    let p=page.paper*vec2f(1.109,1.079);
    let v=p*2.91+vec2f(id+0.081*t,0.139*t);
    let curl=vec2f(noise2(v),noise2(v.yx+13.71))-0.5;
    let q=p+curl*0.199+vec2f(0.021*sin(phase+p.y*7.),0.);
    let head=kkPool(q,vec2f(0.081+0.231*split,0.281),vec2f(0.149,0.311),angle+0.13);
    let spine=kkPool(q,vec2f(0.08,-0.21),vec2f(0.071+0.113*fly,0.53),angle-0.193);
    let wing=kkPool(q,vec2f(0.37+0.097*fly,0.193),vec2f(0.289,0.493),0.03+fly*0.817+angle);
    let horn=kkPool(q,vec2f(0.203,0.61),vec2f(0.073,0.241),0.21+angle+0.17*split);
    let jaw=kkPool(q,vec2f(0.371,-0.271),vec2f(0.211,0.297),-0.917+angle);
    let trailing=kkPool(q,vec2f(0.533,-0.431),vec2f(0.091,0.469),angle-0.119-0.57*split);
    let thigh=kkMelt(jaw,trailing,0.139);
    let body=kkMelt(head,spine,0.097);
    let plumes=kkMelt(wing,horn,0.13);
    let shape=kkMelt(body,kkMelt(plumes,thigh,0.123),0.191);
    let window=kkPool(q,vec2f(0.29+0.071*split,0.13),vec2f(0.071,0.117),0.731+angle);
    let tendril=sin(q.x*21.+q.y*4.+1.37*t);
    let base=min(shape,0.017-window)-0.049-0.051*tendril;
    let capillary=weaveCloud(q*11.31+0.317*curl+id);
    let edge=noise2(q*vec2f(29.,61.)+id)-0.5;
    let paper=noise2(p*vec2f(93.,117.)-id)-0.5;
    let grain=0.157*(capillary-0.5)+0.041*edge+0.015*paper;
    let weight=0.071*k.now+0.049*k.echo+0.041*k.attack;
    let low=kkImpact(p,page.side,0u);
    let rim=kkImpact(p,page.side,1u);
    let air=kkImpact(p,page.side,2u);
    let pressure=satur(low+rim+air);
    let distance=length(p*vec2f(1.,0.91));
    let stop=0.191*smoothstep(0.897,1.05,distance);
    let amount=base+grain+weight+0.053*pressure-stop-0.071*(1.-page.opening);
    return KlecksMark(amount,capillary,min(vec3f(low,rim,air),vec3f(1.)));
}

@fragment fn klecksPrint(f:Pixel)->@location(0) vec4f {
    let page=kkSpread(f.uv);
    let p=page.paper;
    let k=kkSample(page);
    let t=s.special.y;
    let id=s.special.z*0.511;
    let fiber=noise2(p*vec2f(271.,199.)+id)-0.5;
    let grain=noise2(p*vec2f(57.,9.)+id)-0.5;
    let rough=0.131*fiber+0.073*grain;
    let border=max(abs(p.y),p.x)-0.937+rough*0.073;
    let image=kkPress(page,k);
    let ink=image.ink;
    let cloud=image.grain;
    let w=clamp(fwidth(ink)*0.71,0.003,0.019);
    let edge=smoothstep(-w,w,ink);
    let ridge=pin(ink+0.023,0.019);
    let q=f.uv*2.-1.;
    let lamp=pin(length(q-vec2f(-0.23,-0.47)),1.61);
    let rim=pin(p.x,0.009)*page.side;
    let sheet=KK_RAG*(0.761+rough+0.17*lamp+0.123*rim);
    let mark=0.37*pin(ink+0.041,0.07)*smoothstep(0.219,0.79,cloud);
    let wick=0.19*ridge+mark;
    let rag=mix(sheet,KK_BLUE,wick);
    let wash=0.47+rough+0.813*cloud;
    let blood=sin(9.*p.y+6.31*ink+id+0.321*t)-cos(8.*p.x+0.37*t)+k.echo;
    let lake=mix(KK_BLUE,KK_LAKE,smoothstep(-0.331,0.19,blood));
    let pool=smoothstep(0.049,0.131,ink+0.081*(cloud-0.5));
    let cap=pin(ink-0.073,0.009)*smoothstep(0.31,0.71,cloud);
    let pigment=sin(0.41*t+39.*ink+cloud*13.71);
    let fleck=0.73+0.331*pigment;
    let water=lake*pool*(0.51+0.87*k.echo+0.57*k.now)*fleck;
    let gloss=pin(ink-0.033,0.017)*(0.87*k.shear+0.59*k.attack);
    let sunrise=image.kit.x*KK_COPPER;
    let azure=image.kit.y*vec3f(0.019,0.719,0.991);
    let rose=image.kit.z*vec3f(1.,0.071,0.33);
    let spray=(sunrise+azure+rose)*pin(ink-0.139,0.061);
    let foil=KK_COPPER*(cap+gloss)+spray*0.83;
    let print=(KK_NAVY+water+foil)*wash;
    // Lift a second impression from the center out. Paper and ink
    // exchange their roles, leaving a luminous negative on the fold.
    let wax=0.913*(cloud-0.5)+0.231*rough+0.731*ink;
    let age=t-3.37*length(vec2f(p.x,0.419*p.y))+wax;
    let night=smoothstep(14.091,15.913,age);
    let glint=0.43*pin(age-15.,0.211);
    let graphite=vec3f(0.033,0.043,0.071)*(1.03+rough+0.531*mark);
    let reserve=sheet*(0.731+0.31*gloss+0.571*cloud)+foil*0.831;
    let inverse=mix(reserve,water*1.717+foil+0.041*sheet,pool);
    let table=mix(rag,graphite,night)+glint*KK_COPPER;
    let pageTone=mix(table,mix(print,inverse,night),edge)*page.light;
    let shadow=0.713+0.277*smoothstep(0.,0.099,border);
    let pile=noise2(f.pos.xy*0.377);
    let nap=pin(q.x+q.y*0.497,0.619)*(0.91+0.19*pile);
    let back=(vec3f(0.051,0.019,0.059)*(0.537+nap)+KK_BLUE*0.117*lamp)*shadow;
    let px=clamp(fwidth(border),0.003,0.027);
    let light=mix(pageTone,back,smoothstep(-px,px,border));
    return vec4f(max(light,vec3f(0.)),1.);
}
