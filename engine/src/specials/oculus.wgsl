// Oculus. An eightfold carpet curves overhead to become a carved
// ceiling. The eight ribs at its centre part to let the night in.
// The lattice address ties the painted recess to the moving stone.
const QA_EDGE=0.157;
const QA_ROOT=0.7071067812;
const QA_NIGHT=vec3f(0.007,0.009,0.047);
const QA_LAPIS=vec3f(0.013,0.047,0.417);
const QA_BLUE=vec3f(0.049,0.377,1.171);
const QA_PINE=vec3f(0.007,0.199,0.173);
const QA_MINT=vec3f(0.013,1.119,0.939);
const QA_GOLD=vec3f(1.761,0.731,0.079);
const QA_RUSSET=vec3f(0.477,0.093,0.021);
const QA_SAND=vec3f(1.319,1.079,0.617);
const QA_MILK=vec3f(1.731,1.531,1.379);
const QA_GLINT=vec3f(0.73,0.073,1.611);

struct QaStone {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) uv:vec2f,
    @location(1) @interpolate(perspective,centroid) local:vec3f,
    @location(2) @interpolate(perspective,centroid) eye:vec3f,
    @location(3) @interpolate(perspective,centroid) normal:vec3f,
    @location(4) @interpolate(flat) music:vec4f,
    @location(5) @interpolate(flat) code:vec4f,
}

fn qaActs()->vec4f {
    let t=s.special.y;
    let close=1.-smoothstep(0.31,9.591,t);
    let dome=smoothstep(3.193,12.091,t);
    let part=smoothstep(10.71,19.393,t);
    let dive=smoothstep(18.711,24.331,t);
    return vec4f(close,dome,part,dive);
}

fn qaFlash(i:u32,lag:f32)->f32 {
    let a=11.13*(s.marks[i*2u]-lag);
    return dot(s.marks[i*2u+1u],1./(1.+a*a));
}

fn qaLens(act:vec4f)->vec3f {
    let aspect=s.view.xy/min(s.view.x,s.view.y);
    // Keep the horizon behind stone even in a tall tilted view.
    let h=0.761-0.455*act.x+0.119*act.y-0.231*act.w;
    let margin=max(0.,length(aspect)-1.71)*mix(0.67,0.23,act.y);
    return vec3f(h*aspect/(1.+margin),2.779);
}

fn qaCamera(act:vec4f)->mat3x3f {
    let t=s.special.y;
    let turntable=0.127*s.special.z+0.091*t+0.039*sin(0.571*t);
    let tilt=0.537*act.x+0.073+0.241*sin(0.473*t)*(1.-act.z);
    let a=cos(tilt);
    let b=sin(tilt);
    let c=cos(turntable);
    let d=sin(turntable);
    return mat3x3f(vec3f(c,d*a,d*b),vec3f(-d,c*a,c*b),vec3f(0.,-b,a));
}

fn qaLook(act:vec4f)->vec2f {
    return act.x*vec2f(0.149+0.091*sin(s.special.y*0.431),-0.219);
}

fn qaMusic(k:f32,age:f32)->vec4f {
    let note=sampleHistory(k,0.);
    let echo=sampleHistory(k,age);
    let detail=sampleDetail(k*127.,0);
    return vec4f(note,echo,note*detail.y,detail.z);
}

@vertex fn qaRaise(@location(0) point:vec4i,@location(1) n:vec4f,
                   @location(2) code:vec4u)->QaStone {
    let p=vec3f(point.xyz)*(2./32767.);
    var basis=array<vec2f,4>(vec2f(1.,0.),vec2f(QA_ROOT,QA_ROOT),
                              vec2f(0.,1.),vec2f(-QA_ROOT,QA_ROOT));
    let a=basis[code.y/4u];
    let b=basis[code.y%4u];
    let addr=vec4f(vec4u(code.z/16u,code.z%16u,code.w/16u,code.w%16u))-8.;
    let c=addr.x*basis[0]+addr.y*basis[1]+addr.z*basis[2]+addr.w*basis[3];
    let center=(c+0.5*(a+b))*QA_EDGE;
    let f=(p.xy-center)*(2./QA_EDGE);
    let uv=vec2f(b.y*f.x-b.x*f.y,a.x*f.y-a.y*f.x)/(a.x*b.y-a.y*b.x);
    let radius=length(center);
    let angle=atan2(center.y,center.x);
    let crossbeam=cos(8.*angle+0.37);
    let act=qaActs();
    let lens=qaLens(act);
    let view=qaCamera(act);
    let shift=qaLook(act);
    let pitch=(view*vec3f(center,0.)).y-shift.y;
    let k=satur(0.5+0.467*pitch/lens.y);
    let age=7.+radius*93.;
    let m=qaMusic(k,age);
    let index=u32(floor(k*2.99));
    let strike=qaFlash(index,0.413*radius);
    let wave=m.y*0.719+m.x*0.431+m.z*0.371+strike*0.411;
    let height=wave*0.071+act.y*0.037*crossbeam;
    let r=length(p.xy);
    let door=act.z*(0.511+0.139*act.w);
    let open=door*sq(1.-r/2.);
    let tangent=p.xy/max(r,0.00001);
    let radial=p.xy+open*tangent;
    let vault=act.y*(0.611*dot(radial,radial)-0.537);
    let relief=0.41+act.y*1.413+0.737*m.y;
    let lifted=vec3f(radial,vault+p.z*relief+height);
    let world=view*lifted;
    let w=1.-world.z/lens.z;
    let pos=vec4f((world.xy-shift)/lens.xy,0.937*w-0.187,w);
    let normal=vec3f(n.xy*relief-1.222*act.y*radial*n.z,n.z);
    let id=vec4f(f32(code.x),strike,k,crossbeam);
    return QaStone(pos,uv,p,world,view*normal,m,id);
}

// Preserve the energy of a stroke when its width falls below a pixel.
fn qaLeaf(d:f32,w:f32,px:f32)->f32 {
    let r2=w*w+px*px;
    return w*sqrt(r2)/(d*d+r2);
}

// Interrupted bands of leaf gold over carved enamel. The eight
// points of the small star meet the big ribs at the edge of a cell.
fn qaInlay(q:vec2f,px:f32)->vec3f {
    let edge=max(q.x,q.y);
    let corner=0.7071068*(q.x+q.y);
    let star=min(edge,corner);
    let radius=length(q);
    let lip=qaLeaf(edge-0.931,0.043,px);
    let bezel=qaLeaf(star-0.279,0.033,px);
    let fine=qaLeaf(radius-0.147,0.017,px);
    let branch=qaLeaf(length(vec2f(min(q.x,q.y)-0.271,edge-0.581))-0.231,0.021,px);
    let arc=qaLeaf(length(q-vec2f(0.931))-0.511,0.021,px);
    let slot=1.-smoothstep(0.71,0.91,edge);
    let leaf=qaLeaf(min(q.x,q.y),0.057,px)*pin(edge-0.631,0.19);
    let sheen=1.-smoothstep(0.051,0.119,px);
    let lace=max(arc,branch)*slot*sheen;
    return vec3f(max(lip,bezel),max(leaf,lace),fine*sheen);
}

@fragment fn qaPaint(p:QaStone)->@location(0) vec4f {
    let px=min(0.166,0.351*length(fwidth(p.uv)));
    let n=p.normal*inverseSqrt(max(0.0001,dot(p.normal,p.normal)));
    let eye=normalize(vec3f(0.,0.,2.779)-p.eye);
    let r=reflect(-eye,n);
    let q=abs(p.uv);
    let rim=sq(1.-satur(dot(n,eye)));
    let act=qaActs();
    let t=s.special.y;
    let pan=s.stereo.x;
    let sun=normalize(vec3f(-0.73+0.27*sin(0.731*t)+0.431*pan,0.53,0.63));
    let s2=normalize(vec3f(0.931,-0.47,-0.331+act.y));
    let first=satur(dot(n,sun));
    let back=satur(dot(n,s2));
    let bounce=pin(1.-dot(r,sun),0.087);
    let second=pin(1.-dot(r,s2),0.037);
    let grain=noise3(p.local*73.1);
    let m=p.music;
    let energy=0.43*m.x+0.53*m.y+0.33*m.z+0.73*m.w+0.39*p.code.y;
    let tint=0.5+0.5*sin(p.code.z*5.1+0.331*t);
    let vivid=0.5+0.5*p.code.w;
    let sea=mix(QA_PINE,QA_LAPIS,tint);
    let cobalt=mix(QA_BLUE,QA_MINT,vivid);
    let solid=select(sea,cobalt,p.code.x>3.);
    let chip=0.731+0.31*grain;
    let key=1.+0.53*pan*(p.pos.x*2./s.view.x-1.);
    let shade=chip*(0.041+0.831*first*key+0.257*back+0.187*energy);
    let gold=mix(QA_RUSSET,QA_GOLD,0.11+0.71*first+0.18*grain);
    let foil=gold*(0.393+0.311*back+0.691*energy)+QA_MILK*(0.471*bounce+0.211*second);
    let deep=(0.279+0.721*smoothstep(-0.031,0.009,p.local.z));
    let inlay=qaInlay(q,px);
    let dark=0.41*QA_NIGHT+solid*shade*deep;
    let glaze=dark+QA_SAND*(0.139*bounce+0.087*second)+rim*0.047*QA_MINT;
    let lace=QA_SAND*shade+0.41*foil;
    let face=mix(mix(glaze,lace,inlay.y),foil,inlay.x);
    let jewel=pin(length(p.uv),0.179);
    let stone=mix(QA_MINT,QA_GLINT,tint);
    let glint=stone*jewel*(0.39+energy*1.679)+QA_MILK*inlay.z*(0.17+energy);
    let lip=QA_MINT*0.431*rim*(m.y+0.391*m.x);
    let shadow=smoothstep(-0.091,-0.027,p.local.z);
    return vec4f(mix(dark*0.319,face+lip+glint,shadow)*key,1.);
}

// Four narrow bands of ice, including a dark division just
// outside the brightest ring. The same gaps show in its shadow.
fn qaRings(r:f32)->f32 {
    let d=r-1.453;
    return pin(d,0.061)+0.31*pin(d+0.131,0.053)
        +0.571*pin(d-0.129,0.023)+0.217*pin(d-0.209,0.013);
}

fn qaStars(q:vec2f,k:f32)->f32 {
    let cell=floor(q);
    let id=seedAt(cell);
    let center=vec2f(seedAt(cell+19.),seedAt(cell+71.));
    let p=fract(q)-0.219-center*0.563;
    let size=0.031+0.019*id;
    let body=pin(length(p),size);
    let spike=pin(min(abs(p.x),abs(p.y)),0.013)*pin(length(p),0.121);
    return smoothstep(0.71,0.939,id)*(body*(1.+k)+0.37*spike);
}

@fragment fn qaNight(p:Pixel)->@location(0) vec4f {
    let act=qaActs();
    let t=s.special.y;
    let k=1.-p.uv.y;
    let q=(p.uv-0.5)*qaLens(act).xy*vec2f(2.,-2.);
    let a=turn(q,-0.061*t);
    let sky=noise2(5.37*a+vec2f(0.061*t,0.));
    let vein=noise2(17.*a-vec2f(0.,0.039*t));
    let notes=qaMusic(k,9.+83.*p.uv.x);
    let light=notes.x+0.43*notes.y+0.39*notes.z+0.73*notes.w;
    let mist=pin(a.y+0.091-0.317*sky,0.137)*vein;
    let colour=mix(QA_GLINT,QA_MINT,sky);
    let nebula=colour*mist*(0.271+0.437*light);
    let stars=qaStars(a*23.,light)+0.419*qaStars(39.*a+0.057*t,light);
    var rgb=QA_NIGHT+nebula+QA_MILK*stars*(0.739+0.91*notes.y);
    let planet=q+vec2f(0.053*(1.-act.w),-0.067);
    let radius=0.191+0.053*act.w+0.009*qaFlash(0u,0.);
    let r=length(planet);
    let glow=pin(r-radius,0.009)+0.271*pin(r-radius,0.039);
    let tip=turn(planet,0.219+0.057*sin(t));
    let body=tip/radius;
    let z=sqrt(satur(1.-dot(body,body)));
    let ray=vec3f(body,z);
    let axis=vec3f(0.,0.9711,0.2387);
    let sun=normalize(vec3f(-0.749,0.331,0.397));
    let ice=vec3f(body,-body.y*(axis.y/axis.z));
    let crossing=max(0.,-dot(sun,ice));
    let umbra=smoothstep(0.87,1.07,length(ice+sun*crossing));
    let grain=turn(vec2f(body.x,body.y/axis.z),0.139*t);
    let dust=0.477+0.51*noise2(27.*grain);
    let rings=qaRings(length(ice))*dust*QA_GOLD*(0.931+light)*(0.117+0.931*umbra);
    let rise=-dot(axis,ray)/dot(axis,sun);
    let shadow=qaRings(length(ray+sun*max(0.,rise)));
    let latitude=dot(axis,ray);
    let field=5.73*vec3f(turn(vec2f(ray.x,z),0.131*t),latitude);
    let band=noise3(field)+0.317*noise3(3.19*field);
    let wind=sin(27.*latitude+band*3.73);
    let jet=pow(0.5+0.5*sin(61.*latitude+band*1.791),6.);
    let sphere=mix(QA_RUSSET,QA_GOLD,0.5+0.39*wind)+QA_MILK*(0.051*band+0.271*jet);
    let noon=satur(dot(ray,sun))*(1.-0.813*shadow);
    let day=QA_NIGHT+sphere*noon*(0.993+0.57*light);
    let shape=1.-smoothstep(-0.0039,0.0039,r-radius);
    rgb=mix(rgb,day,shape)+rings*select(1.,1.-shape,tip.y>0.);
    return vec4f(rgb+colour*glow*(0.179+0.29*notes.x),1.);
}
