// Pavo. Hinged panes of silver-stained glass fan out into a train.
// One band per feather. Keep the eyespots close to a standing-wave
// node while the stems and barbs vibrate around them.
const PV_GOLD=vec3f(1.573,0.677,0.107);
const PV_HONEY=vec3f(1.591,1.331,0.517);
const PV_INK=vec3f(0.003,0.004,0.017);
const PV_LAPIS=vec3f(0.081,0.123,1.471);
const PV_COBALT=vec3f(0.039,0.451,1.93);
const PV_ICE=vec3f(0.151,1.551,1.411);
const PV_JADE=vec3f(0.011,0.881,0.481);
const PV_ROSE=vec3f(1.381,0.027,0.189);

struct PvLens {
    yaw:f32, lift:f32, roll:f32, display:f32,
    scale:f32, aspect:f32, center:vec2f, distance:f32,
}

fn pvLens()->PvLens {
    let t=s.special.y;
    let v=s.special.z*0.211;
    let a=s.view.x/s.view.y;
    let focus=smoothstep(-1.41,6.61,t);
    let open=smoothstep(7.431,15.731,t);
    let approach=smoothstep(18.071,25.631,t);
    let rise=smoothstep(7.831,13.91,t);
    let swing=sin(0.639*t+v);
    let yaw=mix(-0.191+0.251*swing,0.311*cos(v+0.373*t),open);
    let roll=0.107*cos(v*3.+t*0.73)*(1.-open)+0.023*sin(0.73*t);
    let distance=4.71+0.389*swing;
    let near=max(0.673,0.61/a);
    let full=max(1.107,1.231/a);
    let fan=max(1.173,1.857/a);
    let size=mix(mix(near,full,focus),fan,open);
    let frame=mix(size,max(0.749,0.817/a),approach);
    let aim=mix(vec2f(0.181,0.071)*(1.-focus),vec2f(0.,-0.091),open);
    let center=aim+vec2f((0.369*open-0.849*approach)*sin(yaw)-0.013*s.stereo.x,0.189*approach);
    return PvLens(yaw,rise,roll,open,frame,a,center,distance);
}

fn pvTurn(p:vec3f,c:PvLens)->vec3f {
    let q=turn(p.xz,c.yaw);
    return vec3f(turn(vec2f(q.x,p.y),c.roll),q.y);
}

fn pvClip(p:vec3f,c:PvLens)->vec4f {
    let w=c.distance-p.z;
    let q=(p.xy-c.center)*c.distance/c.scale;
    return vec4f(q/vec2f(c.aspect,1.),w-0.093,w);
}

fn pvNote(i:u32)->f32 {
    return s.notes[i/4u][i%4u];
}

struct PvBody {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) xyz:vec3f,
    @location(1) @interpolate(perspective,centroid) normal:vec3f,
    @location(2) @interpolate(perspective,centroid) source:vec3f,
    @location(3) @interpolate(flat) ids:vec4u,
    @location(4) sound:vec4f,
}

@vertex fn pvBird(@location(0) point:vec4i,@location(1) normal:vec4f,
                  @location(2) ids:vec4u)->PvBody {
    let c=pvLens();
    let t=s.special.y;
    let bind=vec3f(point.xyz)*(2./32767.);
    let part=ids.y;
    let piece=f32(ids.z);
    var p=bind;
    var n=normal.xyz;
    let band=satur(0.517+0.513*p.y);
    var freq=band;
    var key=0.;
    if part==2u {key=pvNote(ids.z);freq=piece/11.;}
    let wing=select(-1.,1.,ids.w>0u);
    if part==3u {freq=0.5+wing*(0.073+0.41*piece/12.);}
    let light=sampleHistory(freq,0.);
    let mark=sampleDetail(127.*freq,0);
    let tone=light+mark.z*0.771;
    let side=mark.x*2.-1.;
    if part==3u {
        let anchor=vec2f(wing*0.117,-0.454);
        let swing=wing*(0.251*tone*(1.+wing*side*0.411)-0.311*(1.-c.display));
        p=vec3f(anchor+turn(p.xy-anchor,swing),p.z+tone*0.037);
        n=vec3f(turn(n.xy,swing),n.z);
    }
    let angle=0.107*sin(0.89*t+s.special.z)+0.069*s.stereo.x+0.107*s.rhythm.z;
    let nod=angle*smoothstep(-0.617,-0.011,p.y);
    let joint=vec2f(0.011,-0.27);
    p=vec3f(joint+turn(p.xy-joint,nod),p.z);
    n=vec3f(turn(n.xy,nod),n.z);
    let rise=max(2.381,c.scale*1.23+0.829)*(1.-c.lift);
    p.y-=rise;
    p.z+=0.171;
    // Each light in the hub becomes a feather in the crest. Open
    // the twelve stems into a wheel before they meet the rising head.
    if part==2u {
        let unfold=smoothstep(8.117,10.713,t);
        let gather=smoothstep(10.29+0.337*sin(0.77*piece),12.797,t);
        let theta=(piece-5.5)*TAU/12.+0.17*sin(t*0.427+s.special.z);
        let b=theta-0.719*unfold;
        let root=vec2f(sin(b),cos(b))*(0.039+0.361*unfold);
        let spin=(1.-gather)*(1.161-1.33*piece/11.-b-nod);
        let origin=vec2f(0.034,0.226);
        let line=bind.xy-origin;
        let bow=key*(0.107+0.037*piece/11.)+0.067*side*tone;
        let u=turn(line,spin+nod+bow);
        let pivot=joint+turn(origin-joint,nod);
        let base=pivot-vec2f(0.,rise);
        let span=mix(0.247,1.,unfold)*(1.+0.231*key+0.337*(1.-gather));
        let z=mix(0.051+0.797*unfold,0.489,gather);
        p=vec3f(mix(root,base,gather)+span*u,z+bind.z-0.318);
        n=vec3f(turn(n.xy,spin+bow),n.z);
    }
    let xy=pvTurn(p,c);
    return PvBody(pvClip(xy,c),xy,pvTurn(n,c),bind,ids,vec4f(tone,side,key,c.distance));
}

@fragment fn pvCloisonne(p:PvBody)->@location(0) vec4f {
    let q=p.source;
    let metal=p.ids.x;
    let n=normalize(p.normal);
    let v=normalize(vec3f(0.,0.,p.sound.w)-p.xyz);
    let f=1.-satur(dot(n,v));
    let l=normalize(vec3f(-0.53,0.79,0.613));
    let r=reflect(-v,n);
    let shine=pow(satur(dot(r,l)),19.);
    let strip=pin(r.x+0.217*r.z,0.073)*max(0.,-r.y);
    let glow=0.371*shine+0.171*strip;
    let face=0.41+0.57*satur(dot(n,l));
    let light=p.sound.x;
    let key=p.sound.z;
    var a=PV_INK;
    if metal==8u {
        let spindle=vec2f(atan2(n.x,n.z),q.y);
        let g=spindle*vec2f(3.053,19.);
        let seam=abs(fract(g.x+floor(g.y)*0.5)-0.5);
        let shell=pin(fract(g.y)+sq(seam)*1.517-0.613,0.083);
        let rim=sq(f);
        let royal=mix(PV_LAPIS,PV_COBALT,0.531+0.47*n.y);
        let throat=0.071+0.119*face+0.19*light+0.091*glow;
        a=royal*throat+PV_ICE*(0.573*rim+0.117*shell);
        a+=PV_GOLD*pow(f,5.)*0.617;
    }
    if metal==6u {a=vec3f(1.751,1.721,1.203);}
    if metal==1u {a=PV_GOLD*(0.319+face*0.647+0.537*key)+PV_HONEY*glow;}
    if metal==2u {a=mix(PV_LAPIS,PV_JADE,f)*(0.117+0.397*light);}
    if metal==3u {a=mix(PV_ICE,PV_HONEY,key)*(0.447+key*1.97+0.247*light);}
    let glass=glow*(PV_ICE*0.613+0.39);
    let col=a+glass*select(1.,0.11,metal==0u);
    return vec4f(col,1.);
}

struct PvPane {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) uv:vec2f,
    @location(1) @interpolate(flat) band:vec4f,
    @location(2) @interpolate(flat) tint:vec4f,
    @location(3) @interpolate(perspective,centroid) data:vec4f,
}

@vertex fn pvPane(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->PvPane {
    let c=pvLens();
    let t=s.special.y;
    let f=f32(i)/127.;
    let k=f32(i/4u);
    let ring=f32(i%4u);
    let spoke=(k-15.5)/16.;
    let u=f32(v/2u)/24.;
    let side=select(-1.,1.,v%2u==1u);
    let h=sin(17.97*ring+13.13*k+s.special.z);
    let delay=ring*0.711+abs(spoke)*1.57+h*0.417;
    let open=smoothstep(6.13+delay,12.37+delay,t);
    let power=sampleHistory(f,0.);
    let detail=sampleDetail(f*127.,0);
    let pan=detail.x*2.-1.;
    let loud=power+0.773*detail.z;
    // Let the strike in the center of each jewel travel out along
    // the four courses. The arc stretches as the glass opens into silk.
    let leadIn=1.37+2.73*ring+3.71*u;
    let memory=sampleHistory(f,mix(leadIn,4.+51.*u,open));
    let lift=4.*open*(1.-open);
    let crown=0.157+0.217*(ring+u);
    let angle=spoke*PI+0.121*(ring+u)+0.17*sin(t*0.427+s.special.z);
    let direction=(k-15.5+0.283*(1.-2.*f32(i%2u)))/16.;
    let fan=1.681*direction+0.017*sin(0.77*t+3.13*direction);
    let tilt=mix(angle,fan,open);
    let normal=vec2f(sin(tilt),cos(tilt));
    let cross=vec2f(normal.y,-normal.x);
    // Foils turn about their own shafts as the four rings unfurl.
    let turns=TAU*open*select(-1.,1.,i%2u==1u)+0.39*lift*pan*loud;
    let height=0.667+ring*0.293+0.031*sin(t*0.879+f*11.)+0.019*h;
    let axis=height+(u-0.75)*(0.571+0.075*ring);
    let width=(0.039+0.017*ring)*(1.+0.093*power);
    let fin=width*sqrt(max(0.002,1.-sq((u-0.61)/0.63)))*(1.-smoothstep(0.81,1.,u));
    let size=mix(crown*0.101,fin,open);
    let arc=side*size;
    let flutter=cos(9.73*t+f*31.+1.3*pan)*(u-0.75);
    let sway=flutter*(0.011+0.037*loud)+0.031*pan*power;
    let offset=open*(sway+0.017*memory)+lift*(0.211*h+0.117*pan*loud);
    let bank=tilt+0.19*ring+t*0.341;
    let radius=mix(crown,axis,open)+lift*(0.139+0.231*loud);
    let xy=normal*radius+cross*(arc*cos(turns)+offset);
    let depth=-0.031*ring+0.077*loud+arc*sin(turns);
    let z=depth+lift*(0.951*h-0.197)-open*(0.207+0.089*ring);
    let local=vec3f(xy-vec2f(0.,0.661*open),z);
    let point=pvTurn(local,c);
    let band=vec4f(power,detail.z,pan,detail.y);
    let tint=vec4f(f,ring,open,h);
    let lit=0.57+0.43*cos(1.71*bank+turns+4.13*u);
    let pos=pvClip(point,c);
    let center=pos.xy*vec2f(c.aspect,1.)*c.scale/pos.w+c.center;
    let posHead=center+vec2f(0.051+0.581*sin(c.yaw),-0.221);
    let shadow=pin(length(posHead*vec2f(1.,0.71)),0.289);
    return PvPane(pos,vec2f(side,u),band,tint,vec4f(memory,lit,cos(turns),shadow));
}

fn pvLead(d:f32,w:f32,aa:f32)->f32 {
    return 1.-smoothstep(w-aa,w+aa,d);
}

@fragment fn pvStain(p:PvPane)->@location(0) vec4f {
    let x=clamp(p.uv.x,-1.,1.);
    let u=satur(p.uv.y);
    let cut=abs(x);
    let k=p.tint.y;
    let open=p.tint.z;
    let power=p.band.x;
    let hit=p.band.y;
    let bias=x*p.band.z;
    let live=power*(1.+0.271*bias)+hit;
    let echo=p.data.x;
    let lit=p.data.y;
    let side=0.5+0.5*p.data.z;
    let flare=smoothstep(0.19,0.93,live);
    let ink=0.091+0.171*lit+0.037*power;
    let glass=0.62+0.38*noise3(vec3f(x*4.,u*7.,p.tint.w*27.));
    // Two reflected lancets and a silver-stained diamond.
    let d=abs(abs(u-0.5)*2.+0.793*cut-0.793);
    let v=abs(length(vec2f(cut-0.417,(u-0.323)*3.21))-0.357);
    let r=length(vec2f(x,2.61*(u-0.653)));
    let gap=min(1.-cut,1.79*min(u,1.-u));
    let line=min(gap,min(d,min(v,abs(r-0.493))));
    let aa=clamp(fwidth(p.uv.x)*0.49,0.011,0.11);
    let lead=pvLead(line,0.067,aa);
    let silver=pin(line-0.093,0.031+0.271*aa);
    let hue=sin(k*7.173+47.13*p.tint.x+0.317*s.special.y);
    let green=mix(PV_COBALT,PV_JADE,0.5+0.5*hue);
    let ruby=mix(PV_ROSE,PV_GOLD,0.5+0.5*p.tint.w);
    let tile=mix(green,ruby,smoothstep(0.389,0.467,d));
    let center=mix(PV_ROSE,PV_HONEY,0.071+0.69*lit);
    // A silver stain and a clear reserve for the instant glint.
    // Follow the initial note with color in the surrounding grisaille.
    let clear=pvLead(r,0.473,aa);
    let jewel=mix(tile,center,clear);
    let ray=(0.073+0.931*pvLead(r,0.249,aa))*live;
    let window=jewel*glass*(ink+0.971*echo+ray);
    let rose=mix(window,PV_INK,lead)+silver*PV_GOLD*(0.173+0.163*live+0.31*echo);
    // Staggered barbs. A little bend gives the light a direction of travel.
    let q=u-0.087*cut-0.031*x*x;
    let teeth=fract(29.*q+0.5)-0.5;
    let fade=smoothstep(0.27,1.,fwidth(q)*29.);
    let barb=mix(pin(teeth,0.133),0.27,fade);
    let shaft=pin(x,0.063+aa)*pvLead(u,0.637,0.071);
    let bright=0.091+0.27*live+0.213*echo;
    let vane=mix(green,PV_JADE,0.69)*bright*(0.31+1.771*barb);
    let filament=PV_HONEY*(shaft*(0.195+0.717*echo)+pin(1.-cut,0.061)*0.397);
    // An indigo cleft and separate azure, bronze and jade interference bands.
    let size=0.679+0.119*power+0.081*hit;
    let eye=vec2f(x-0.093*p.band.z*power,(6.311+0.63*k)*(u-0.751))/size;
    let radius=length(eye*vec2f(1.+0.117*eye.y,1.));
    let base=eye+vec2f(0.,0.107);
    let notch=pin(base.x,0.107)*smoothstep(0.,0.29,-base.y);
    let core=length(base)+0.251*notch;
    let prism=satur(lit*0.851+0.149*p.tint.w+0.091*bias);
    let blue=mix(PV_LAPIS,PV_ICE,0.017+0.71*prism);
    let indigo=PV_INK+PV_LAPIS*pin(core-0.311,0.073)*(0.121+0.291*echo);
    let sides=pin(radius-0.927,0.073);
    let pearl=pin(radius-0.611,0.047+0.39*aa);
    let satin=blue*(0.217+0.311*lit+0.651*live);
    let bronze=mix(PV_GOLD,PV_ROSE,0.053+0.491*flare);
    let gold=bronze*(0.153+0.231*lit+0.411*live)+PV_HONEY*pin(radius-0.783,0.047)*echo;
    let border=PV_JADE*(0.097+0.683*sides+0.731*hit)+PV_GOLD*pin(radius-1.017,0.051);
    let outer=mix(border,gold,pvLead(radius,0.839,aa));
    let ocellus=mix(outer,satin,pvLead(radius,0.619,aa))+PV_ICE*pearl*(0.19+0.49*hit);
    let pupil=mix(ocellus,indigo,pvLead(core,0.411,aa));
    let grain=0.697+0.413*barb;
    let feather=mix(vane+filament,pupil*grain,pvLead(radius,1.071,aa));
    let col=mix(rose,feather,smoothstep(0.193,0.971,open));
    let shadow=1.-0.817*smoothstep(0.161,0.81,p.data.w)*open;
    let back=mix(rose.bgr,PV_GOLD*col,open)+0.097*PV_ROSE;
    let gilding=pin(p.data.z,0.317)*(0.351+hit)*(PV_HONEY+0.71*PV_ICE);
    return vec4f(gilding+shadow*(mix(back,col,side)+lit*p.band.w*glass*PV_ICE*0.113),1.);
}

// Look through the moving aperture onto the rear face of the glass.
fn pvHub(xy:vec2f,t:f32)->vec3f {
    let q=turn(xy,0.17*sin(t*0.427+s.special.z));
    let angle=atan2(q.x,q.y)*12./TAU+6.;
    let v=fract(angle)-0.5;
    let k=min(11u,u32(max(0.,angle)));
    let note=pvNote(k);
    let r=length(q);
    let leaf=length(vec2f(v*2.71,20.1*r-1.71));
    let light=pin(leaf-0.719,0.131);
    let lamp=pvLead(leaf,0.751,0.131)*note;
    let heart=pin(r,0.023);
    let seam=pin(r-0.148,0.0037)+pin(r-0.131,0.0017);
    let glass=PV_INK+PV_LAPIS*(0.171+0.513*light);
    let sun=PV_GOLD*(0.371*seam+0.73*light+1.71*heart);
    return glass+sun+PV_HONEY*1.79*lamp;
}

// Pools of cast colour on the outer lancets.
fn pvAisle(q:vec2f)->vec3f {
    let x=abs(q.x);
    let g=fract(2.17*x+0.333)-0.5;
    let w=abs(g);
    let y=q.y*2.17+0.211;
    let bend=max(0.,y-0.617);
    let u=length(vec2f(w+0.27,bend))-0.693;
    let lead=pin(u,0.017);
    let b=pin(u-0.047,0.011);
    let fill=pin(u+0.153,0.319);
    let stripe=pin(abs(w-0.201),0.021);
    let pane=0.043+0.087*noise2(vec2f(x,y)*4.137);
    let tint=mix(PV_ROSE,PV_LAPIS,satur(0.33*x));
    let stone=PV_GOLD*(0.052*lead+0.123*b);
    return stone+fill*(pane+0.083*stripe)*tint;
}

@fragment fn pvNave(p:Pixel)->@location(0) vec4f {
    let c=pvLens();
    let t=s.special.y;
    let uv=(2.*p.uv-1.)*vec2f(c.aspect,-1.);
    let plane=turn(uv*c.scale+c.center,-c.roll);
    let z=cos(c.yaw);
    let x=sin(c.yaw);
    let w=(c.distance*z-0.013)/max(0.731,c.distance*z+x*plane.x);
    let q=vec2f((w*plane.x+0.013*x)/z,w*plane.y);
    let r=length(q);
    let dim=1.-smoothstep(8.331,11.379,t);
    let scale=1.+0.63*(1.-dim);
    let a=atan2(q.x,q.y)+0.113*t;
    let haze=0.5+0.5*cos(32.*a);
    var core=vec3f(0.);
    if r<0.217 && dim>0. {
        core=pvHub(q*scale,t)*dim*(1.-smoothstep(0.159,0.171,r*scale));
    }
    let veil=pin(r-1.013,0.171);
    let rim=pin(r-1.011,0.011)+pin(r-1.053,0.005);
    let light=(0.091+0.139*haze)*veil+0.331*rim;
    let swing=q.x-0.451*q.y+0.213*sin(t*0.389);
    let mist=pin(swing,0.731)*(0.571+0.419*cos(swing*7.93));
    let air=dust(q*21.+vec2f(0.,0.197*t),t);
    let relief=mix(PV_ROSE,PV_LAPIS,c.display);
    let lamp=(1.-dim)*(0.079*mist+0.73*air);
    let aisles=pvAisle(q)*smoothstep(1.037,1.317,r);
    let vault=aisles*(dim+0.277*(1.-dim));
    let col=PV_INK+relief*(0.037*veil+0.023*mist);
    return vec4f(col+vault+core+PV_HONEY*dim*light+PV_ICE*lamp,1.);
}
