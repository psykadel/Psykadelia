// FARO. Two fans spring into a single deck, perfectly interleaved.
// The forty pip cards support a five-storey house. The court rises.
const FA_INK=vec3f(0.007,0.009,0.031);
const FA_JET=vec3f(0.013,0.033,0.093);
const FA_CLARET=vec3f(0.291,0.011,0.037);
const FA_FIRE=vec3f(1.271,0.039,0.057);
const FA_FELT=vec3f(0.019,0.131,0.153);
const FA_JADE=vec3f(0.017,0.813,0.631);
const FA_COBALT=vec3f(0.091,0.217,0.931);
const FA_BLUE=vec3f(0.159,1.197,1.519);
const FA_GOLD=vec3f(1.739,0.813,0.133);
const FA_CREAM=vec3f(1.531,1.277,0.857);
const FA_WHITE=vec3f(1.991,1.837,1.377);
const FA_H=0.897;

fn faHit(drum:u32,lag:f32)->f32 {
    let age=s.marks[drum];
    let d=(age-lag-0.039)*12.73;
    return dot(s.marks[drum+1u],smoothstep(vec4f(-0.027),vec4f(0.089),age)/(1.+d*d));
}

fn faRotate(p:vec3f,a:vec3f)->vec3f {
    let q=turn(p.xz,a.x);
    let r=turn(vec2f(q.x,p.y),a.z);
    return vec3f(r.x,turn(vec2f(r.y,q.y),a.y));
}

struct FaView {
    angles:vec3f,
    lens:vec2f,
    zoom:f32,
    rise:f32,
}

fn faView()->FaView {
    let t=s.special.y;
    let a=s.view.x/s.view.y;
    let show=smoothstep(0.731,4.947,t);
    let close=smoothstep(8.413,10.513,t);
    let spring=smoothstep(10.417,12.317,t);
    let crown=smoothstep(14.219,20.419,t);
    let drift=sin(0.391*t+0.127*s.special.z);
    let yaw=0.261*cos(0.539*t)+0.073*s.stereo.x;
    let pitch=0.193*sin(0.717*t);
    let roll=0.091*drift;
    let angles=mix(vec3f(yaw,pitch,roll),vec3f(0.581+0.173*drift,0.219,0.031*drift),crown);
    let first=max(1.327,1.021/a);
    let fans=max(2.91,5.481/a);
    let riffle=max(2.013,1.917/a);
    let line=max(3.173,5.913/a);
    let last=max(6.631,7.79/a);
    let zoom=mix(mix(mix(mix(first,fans,show),riffle,close),line,spring),last,crown);
    return FaView(angles,vec2f(1./a,1.)/zoom,zoom,crown);
}

fn faClip(p:vec3f,c:FaView)->vec4f {
    let w=1.-0.179*p.z/c.zoom;
    return vec4f(p.xy*c.lens,w-0.311,w);
}

struct FaCard {
    pos:vec3f, angle:vec3f, arch:f32,
}

fn faHouse(k:u32,rank:u32,hit:f32)->FaCard {
    if rank>=10u {
        let crown=k%26u-20u+6u*(k/26u);
        let u=(f32(crown)+0.5)/12.;
        let a=(2.*u-1.)*1.847;
        let r=5.653+0.367*tanh(hit);
        let p=vec3f(sin(a)*r,cos(a)*r-0.937,-2.391+0.431*cos(a));
        return FaCard(p,vec3f(0.093*sin(a),0.,-a),1.);
    }
    // A row of n pairs needs n-1 horizontal cards. Slopes
    // meet at 60 degrees and successive peaks one length apart.
    let brick=k%26u+20u*(k/26u);
    var row=0u;
    var slot=brick;
    for(var i=0u;i<4u;i++) {
        let span=14u-3u*i;
        if slot<span {break;}
        slot-=span;
        row++;
    }
    let width=5u-row;
    let rise=sqrt(3.)*FA_H;
    let height=f32(row)*(rise+0.037)-4.197;
    if slot>=2u*width {
        let x=(2.*f32(slot-2u*width)-f32(width)+2.)*FA_H;
        let p=vec3f(x,height+rise+0.017,0.);
        return FaCard(p,vec3f(0.5*PI,0.,-0.5*PI),0.);
    }
    let side=select(1.,-1.,slot%2u==1u);
    let x=(2.*f32(slot/2u)-f32(width)+1.-0.5*side)*FA_H;
    let p=vec3f(x,height+rise*0.5,0.);
    return FaCard(p,vec3f(side*PI*0.5,0.,-side*PI/6.),0.);
}

struct FaDeal {
    @builtin(position) clip:vec4f,
    @location(0) @interpolate(perspective,centroid) uv:vec2f,
    @location(1) @interpolate(perspective,centroid) normal:vec3f,
    @location(2) @interpolate(perspective,centroid) eye:vec3f,
    @location(3) @interpolate(flat) code:vec3u,
    @location(4) @interpolate(flat) music:vec4f,
    @location(5) @interpolate(flat) trim:vec3f,
}

@vertex fn faDeal(@location(0) raw:vec4i,@location(1) normal:vec4f,@location(2) code:vec4u,
                  @builtin(instance_index) i:u32)->FaDeal {
    let c=faView();
    let t=s.special.y;
    let pack=i/26u;
    let index=i%26u;
    let side=select(-1.,1.,pack==1u);
    let rank=i%13u;
    let suit=i/13u;
    let k=2u*index+pack;
    let u=f32(index)/25.;
    let order=f32(k)/51.;
    let cut=smoothstep(1.137,3.219,t);
    let spread=smoothstep(2.137,4.977,t);
    let close=smoothstep(5.371+2.871*u,7.391+2.871*u,t);
    let fly=smoothstep(10.61+1.13*order,12.751+1.13*order,t);
    let up=smoothstep(14.231+3.81*order,18.47+3.81*order,t);
    let deployed=spread*(1.-close);
    let jump=4.*close*(1.-close);
    let wave=sin(8.31*order-1.137*t);
    let a=side*(u-0.5)*1.891;
    let fan=vec3f(side*2.117+1.907*sin(a),2.071*cos(a)-1.257,0.239-0.891*u);
    let shuffle=vec3f(0.,-0.151+1.257*jump,-0.029*f32(k));
    let deck=vec3f(0.893*side*cut,0.,-0.031*f32(i));
    let line=vec3f(8.731*(order-0.5),0.771*wave,0.717-order*1.631);
    let preliminary=mix(mix(deck,fan,spread),shuffle,close);
    let walk=mix(preliminary,line,fly);
    let x=faRotate(walk,c.angles).x*c.lens.x;
    let home=faHouse(k,rank,0.);
    let landing=faRotate(home.pos,c.angles).x*c.lens.x;
    let key=satur(0.5+0.489*mix(x,landing,up));
    let live=sampleHistory(key,0.);
    let old=sampleHistory(key,17.+u*79.);
    let detail=sampleDetail(key*127.,0);
    let hit=faHit(select(0u,4u,key>0.5),0.137*u);
    let snare=faHit(2u,0.);
    let pulse=live+0.317*detail.z+0.477*old;
    let f=sin(2.317*t+order*7.071);
    let j=faHouse(k,rank,0.831*pulse+0.427*hit);
    let bounce=(0.077+0.149*hit)*deployed+0.27*fly;
    let run=walk+vec3f(0.,bounce*(pulse+0.47*f)+0.29*jump*snare,0.);
    let floatUp=4.*up*(1.-up);
    let pos=mix(run,j.pos,up)+vec3f(0.,1.77*floatUp,1.493*floatUp);
    let riffle=side*jump*0.827;
    let flutter=vec3f(0.117*side*deployed+riffle,0.117*jump,-a*deployed);
    let sail=vec3f(0.41+0.17*f,0.21*wave,0.131*wave);
    let angle=mix(mix(flutter,sail,fly),j.angle,up);
    let paper=vec3f(raw.xyz)*(2./32767.);
    let curl=(deployed*0.057+jump*0.39+0.137*fly)*(1.-up)*(0.731+pulse);
    let bow=curl*(FA_H*FA_H-paper.y*paper.y);
    let n=normal.xyz+vec3f(0.,normal.z*2.*paper.y*curl,0.);
    let shape=faRotate(faRotate(n,angle),c.angles);
    let p=faRotate(pos+faRotate(paper+vec3f(0.,0.,bow),angle),c.angles);
    let ink=vec4f(live,old,detail.z+hit,detail.y*live);
    return FaDeal(faClip(p,c),paper.xy,shape,vec3f(0.,0.,c.zoom/0.179)-p,
                  vec3u(suit,rank,code.y),ink,vec3f(up,j.arch,key));
}

fn faSuit(q:vec2f,suit:u32)->f32 {
    let p=vec2f(abs(q.x),q.y);
    let kite=0.637*(p.x*1.319+abs(p.y)-0.973);
    if suit==3u {return kite;}
    let stem=taperedStroke(p,vec2f(0.,0.),vec2f(0.,-0.801),0.069,0.139);
    let foot=taperedStroke(p,vec2f(0.,-0.613),vec2f(0.391,-0.873),0.119,0.041);
    if suit==2u {
        let top=length(p-vec2f(0.,0.491))-0.437;
        let lobe=length(p-vec2f(0.433,-0.107))-0.417;
        return min(min(stem,foot),min(top,lobe));
    }
    let y=select(-p.y,p.y,suit==1u);
    let cleft=length(vec2f(p.x,y)-vec2f(0.367,0.257))-0.451;
    let point=taperedStroke(vec2f(p.x,y),vec2f(0.,-0.039),vec2f(0.,-0.899),0.639,0.039);
    let heart=min(cleft,point);
    return select(min(heart,min(stem,foot)),heart,suit==1u);
}

fn faTone(suit:u32)->vec3f {
    return array(FA_COBALT,FA_FIRE,FA_JADE,vec3f(1.19,0.157,0.579))[suit];
}

// A small cut-stencil alphabet for the reversible corner indices.
fn faRune(q:vec2f,rank:u32)->f32 {
    if rank==0u {
        let d=taperedStroke(vec2f(abs(q.x),q.y),vec2f(0.,0.891),vec2f(0.631,-0.901),0.17,0.127);
        return min(d,max(abs(q.y+0.317)-0.127,abs(q.x)-0.411));
    }
    if rank==10u {
        let hook=abs(length(vec2f(q.x,min(q.y+0.511,0.)))-0.431)-0.147;
        let pole=max(abs(q.x-0.431)-0.147,abs(q.y-0.193)-0.69);
        return min(max(hook,q.y+0.491),pole);
    }
    if rank==11u {
        let ovalRing=abs(oval(q,vec2f(0.547,0.831)))-0.137;
        return min(ovalRing,taperedStroke(q,vec2f(0.,-0.237),vec2f(0.631,-0.951),0.137,0.137));
    }
    if rank==12u {
        let edge=max(abs(q.x+0.471)-0.137,abs(q.y)-0.931);
        return min(edge,taperedStroke(vec2f(q.x,abs(q.y)),vec2f(-0.391,0.017),vec2f(0.571,0.891),0.137,0.137));
    }
    if rank==9u {
        let line=max(abs(q.x+0.619)-0.137,abs(q.y)-0.93);
        return min(line,abs(oval(q-vec2f(0.239,0.),vec2f(0.411,0.791)))-0.127);
    }
    // Segments clockwise from the top, bridge in the middle.
    let mask=array(0u,91u,79u,102u,109u,125u,7u,127u,111u)[rank];
    let row=select(select(8u,1u,q.y>0.),64u,abs(q.y)<0.421);
    let col=select(select(16u,32u,q.y>0.),select(4u,2u,q.y>0.),q.x>0.);
    let h=max(abs(q.x)-0.571,abs(q.y-round(q.y/0.81)*0.81)-0.121);
    let v=max(abs(abs(q.x)-0.469)-0.123,abs(abs(q.y)-0.409)-0.417);
    return min(select(1.,v,(mask&col)!=0u),select(1.,h,(mask&row)!=0u));
}

// Pips on the two long columns, with a reversible centre for
// odd ranks. Court cards bear a double-ended crown and sceptre.
fn faPips(q:vec2f,rank:u32,suit:u32)->f32 {
    let a=vec2f(abs(q.x),abs(q.y));
    if rank==0u {return 0.479*faSuit(q/0.479,suit);}
    if rank>=10u {
        let ovalStamp=0.179*faSuit(vec2f(q.x,a.y-0.117)/0.179,suit);
        if rank==10u {
            let blade=taperedStroke(vec2f(q.x,a.y),vec2f(0.,0.191),vec2f(0.,0.611),0.089,0.011);
            let hilt=max(a.x-0.223,abs(a.y-0.243)-0.033);
            let stud=length(vec2f(a.x-0.241,a.y-0.243))-0.053;
            return min(min(blade,hilt),min(ovalStamp,stud));
        }
        if rank==11u {
            let moon=length(vec2f(q.x,a.y-0.371))-0.211;
            let bite=length(vec2f(q.x,a.y-0.483))-0.197;
            let pearl=length(vec2f(q.x,a.y-0.531))-0.069;
            return min(min(ovalStamp,max(moon,-bite)),pearl);
        }
        let crossbar=max(a.x-0.287,abs(a.y-0.319)-0.051);
        let t=vec2f(a.x,a.y-0.31);
        let leaf=taperedStroke(t,vec2f(0.201,0.),vec2f(0.319,0.213),0.103,0.017);
        let tip=taperedStroke(t,vec2f(0.,0.),vec2f(0.,0.317),0.137,0.017);
        let jewel=length(t-vec2f(0.171,0.271))-0.039;
        return min(min(ovalStamp,crossbar),min(min(leaf,tip),jewel));
    }
    let scale=select(select(0.137,0.113,rank>=7u),0.179,rank<3u);
    let x=select(0.203,0.,rank<3u);
    let y=select(0.431,0.473,rank>=7u);
    var d=faSuit((a-vec2f(x,y))/scale,suit);
    if rank==2u || rank==4u || rank==8u {d=min(d,faSuit(q/scale,suit));}
    if rank>=5u {
        let h=select(0.,0.157,rank>=8u);
        let local=select(vec2f(a.x,q.y),a,rank>=8u);
        d=min(d,faSuit((local-vec2f(x,h))/scale,suit));
    }
    if rank==6u || rank==7u || rank==9u {
        let offset=select(0.217,0.311,rank==9u);
        d=min(d,faSuit((vec2f(q.x,select(a.y,q.y,rank==6u))-vec2f(0.,offset))/scale,suit));
    }
    return d*scale;
}

fn faRect(p:vec2f,size:vec2f,r:f32)->f32 {
    let x=abs(p)-size+r;
    return length(max(x,vec2f(0.)))+min(0.,max(x.x,x.y))-r;
}

@fragment fn faEngrave(p:FaDeal)->@location(0) vec4f {
    let q=p.uv;
    let suit=p.code.x;
    let rank=p.code.y;
    let aa=clamp(length(fwidth(q))*0.461,0.001,0.067);
    let n=normalize(p.normal);
    let r=reflect(-normalize(p.eye),n);
    let light=pin(r.x-0.271,0.157)+0.57*pin(r.y+0.471,0.191);
    let beat=p.music.z;
    let live=0.77*p.music.x+0.539*p.music.y+0.279*beat;
    let pigment=faTone(suit);
    let gild=FA_GOLD*(0.53+0.61*light+0.437*live)+FA_BLUE*(0.431*p.music.w);
    if p.code.z==2u {return vec4f(gild,1.);}
    let shade=0.279+0.629*satur(dot(n,vec3f(-0.433,0.577,0.691)))+0.317*light;
    let frame=faRect(q,vec2f(0.571,0.831),0.061);
    let trim=1.-smoothstep(0.007-aa,0.007+aa,abs(frame));
    let seal=faRect(q,vec2f(0.387,0.671),0.091);
    let border=1.-smoothstep(0.003-aa,0.003+aa,abs(seal));
    let field=mix(FA_JET,FA_CLARET,select(0.,0.639,suit%2u==1u));
    let rose=length(q*vec2f(1.,0.713));
    let angle=atan2(q.y*0.713,q.x+0.000001);
    let lathe=pin(rose-0.39-0.073*cos(12.*angle),0.017);
    let rays=0.5+0.5*cos(29.*rose+4.*cos(8.*angle));
    let back=p.code.z==1u;
    let dark=rank>=10u || rank==0u || back;
    let card=FA_CREAM*(0.529+0.119*rays+0.13*live);
    let stock=select(card,field+pigment*(0.063+0.079*rays+0.177*lathe),dark);
    let ink=select(mix(FA_INK,pigment,0.319),gild,dark);
    let motif=faPips(q,rank,suit);
    let pip=1.-smoothstep(-aa,aa,motif);
    let a=select(-q,q,q.y>0.);
    let rune=(a-vec2f(-0.481,0.681))/0.093;
    let number=max(faRune(rune,rank)*0.093,abs(rune.y)*0.093-0.091);
    let mark=faSuit((a-vec2f(-0.481,0.467))/0.087,suit)*0.087;
    let label=1.-smoothstep(-aa,aa,min(number,mark));
    let margin=0.719*trim+0.237*border;
    let surface=mix(stock,gild,margin);
    let etching=1.-smoothstep(0.011-aa,0.011+aa,abs(motif+0.049));
    let engraved=mix(ink,field,etching*0.739*select(0.,1.,dark));
    let pressed=mix(surface,engraved,max(label,pip));
    let flash=pigment*satur(live+0.139*light);
    let arch=p.trim.x*p.trim.y;
    let twinkle=arch*pin(p.trim.z-0.5-0.39*sin(1.137*s.special.y),0.117);
    let glint=FA_WHITE*trim*(light*0.257+0.811*twinkle);
    let result=pressed*shade+flash*(0.111+0.47*pip)+glint;
    let verso=stock+gild*(trim+0.319*rays+0.47*lathe);
    return vec4f(select(result,verso,back),1.);
}

@fragment fn faVelvet(p:Pixel)->@location(0) vec4f {
    let t=s.special.y;
    let k=p.uv.x;
    let q=2.*(p.uv-0.5)*s.view.xy/min(s.view.x,s.view.y);
    let note=sampleHistory(k,0.);
    let echo=sampleHistory(k,3.+117.*p.uv.y);
    let stereo=sampleDetail(k*127.,0).y;
    let sound=note*(0.79+0.579*stereo)+echo*0.619;
    let r=length(q);
    let a=atan2(q.y,q.x+0.000001);
    let rose=0.447+0.047*sin(17.*a-0.731*t)+0.031*cos(19.*a+1.33*t);
    let thread=pin(fract(r*3.471-rose+0.089*sound)-0.5,0.031+0.069*sound);
    let plush=noise2(131.*q);
    let velvet=mix(FA_FELT,FA_CLARET,0.313+0.217*sin(t*0.397+s.special.z));
    let shine=0.147+0.631*plush+0.473*sound;
    let floor=FA_INK+velvet*shine*pin(r-0.391,0.779);
    return vec4f(floor+FA_GOLD*thread*(0.047+0.097*sound),1.);
}
