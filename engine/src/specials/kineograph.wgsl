// KINEOGRAPH. A high dive in the margins of a flipbook.
// The springboard is the first ruled line. Land in the ink.
const KG_INK=vec3f(0.009,0.013,0.051);
const KG_NIGHT=vec3f(0.011,0.051,0.117);
const KG_BLUE=vec3f(0.067,0.139,0.297);
const KG_PLUM=vec3f(0.391,0.031,0.173);
const KG_CLAY=vec3f(0.537,0.147,0.059);
const KG_PAPER=vec3f(1.157,0.769,0.417);
const KG_CHALK=vec3f(1.913,1.61,1.117);
const KG_FIRE=vec3f(1.913,0.153,0.041);
const KG_SURF=vec3f(0.019,0.773,1.317);
const KG_TEAL=vec3f(0.021,0.191,0.291);
const KG_LIME=vec3f(1.697,1.397,0.141);
const KG_WATER=-1.49;
const KG_LIP=-1.231;

fn kgBeat(mark:u32,d:f32)->f32 {
    let age=s.marks[mark];
    let q=9.497*(age-d-0.057);
    let rise=smoothstep(vec4f(-0.031),vec4f(0.099),age);
    return dot(s.marks[mark+1u],rise/(1.+q*q));
}

fn kgFlight(t:f32)->f32 {return satur((t-6.)/10.);}

fn kgLoad(t:f32)->f32 {
    return smoothstep(2.37,4.931,t)-smoothstep(4.931,6.,t);
}

fn kgBoard(t:f32)->f32 {
    let pulse=kgBeat(0u,0.);
    let phase=TAU*fract(0.5*s.wheel.y);
    let sound=sampleHistory(0.139,0.);
    let load=1.-smoothstep(5.217,6.,t);
    let flex=load*(0.039*cos(phase)-0.11*pulse-0.057*sound);
    let release=max(0.,t-6.);
    // The tip rebounds more slowly than the feet leave it.
    return flex-0.273*kgLoad(t)+0.033*sin(release*9.73)*exp(-1.431*release);
}

// Follow the centre of mass. Continue down through the paper as
// the ink slows the descent, then bank into a horizontal glide.
fn kgPath(t:f32)->vec2f {
    let u=kgFlight(t);
    let w=max(t-16.,0.);
    let swim=smoothstep(16.993,20.61,t);
    let x=KG_LIP+2.591*u+0.433*(1.-exp(-0.631*w))-0.391*swim*max(0.,t-18.);
    let y=0.611+5.871*u*(1.-u)-1.343*u-2.103*(1.-exp(-0.391*w));
    return vec2f(x,y+0.143*max(0.,w-5.)+swim*0.059*sin(2.713*t));
}

struct KgLens {
    center:vec2f, lens:vec2f, roll:f32, aa:f32,
}

fn kgLens()->KgLens {
    let t=s.special.y;
    let a=s.view.x/s.view.y;
    let portrait=1.-smoothstep(0.577,1.331,a);
    let rise=smoothstep(3.97,8.93,t);
    let land=smoothstep(10.17,16.17,t);
    let wet=smoothstep(16.31,20.137,t);
    let track=kgPath(t);
    let start=vec2f(-0.861-0.227*portrait,0.583);
    let arc=mix(vec2f(0.119,0.899),vec2f(track.x,0.631+0.309*track.y),0.131+0.771*portrait);
    let dive=vec2f(track.x-0.157,track.y-0.237);
    let water=track-vec2f(0.077,0.);
    let center=mix(mix(mix(start,arc,rise),dive,land),water,wet);
    let view=mix(mix(mix(0.937,1.409,rise),1.39,land),0.953,wet);
    let halfHeight=max(view,mix(mix(0.591,0.873,rise),1.193,wet)/a);
    let angle=0.039*sin(t*0.719+s.special.z)+0.059*s.stereo.x;
    return KgLens(center,vec2f(1./a,1.)/halfHeight,angle,2.1*halfHeight/s.view.y);
}

fn kgClip(p:vec2f,c:KgLens)->vec4f {
    let sheet=turn(p-c.center,c.roll)*c.lens;
    return vec4f(sheet,0.,1.);
}

struct KgPage {
    @builtin(position) clip:vec4f,
    @location(0) page:vec2f,
    @location(1) world:vec2f,
    @location(2) @interpolate(flat) info:vec4f,
}

@vertex fn kgSheet(@builtin(vertex_index) v:u32)->KgPage {
    let page=vec2f(f32(v&1u),f32(v/2u))*2.-1.;
    let c=kgLens();
    let p=turn(page/c.lens,-c.roll)+c.center;
    let ink=kgBeat(2u,0.);
    let info=vec4f(c.aa,kgBoard(s.special.y),ink,kgBeat(4u,0.));
    return KgPage(vec4f(page,0.,1.),page,p,info);
}

fn kgMark(d:f32,w:f32,aa:f32)->f32 {
    return 1.-smoothstep(w-aa,w+aa,abs(d));
}

fn kgWave(p:vec2f,sound:f32)->f32 {
    let t=s.special.y;
    let displace=abs(p.x-1.36);
    let arrival=t-16.-0.731*displace;
    let spray=0.119*sin(11.591*arrival)*pin(arrival-0.39,0.41);
    return KG_WATER+0.021*sin(5.13*p.x+1.491*t)+spray+0.097*sound;
}

@fragment fn kgPaper(p:KgPage)->@location(0) vec4f {
    let k=satur(0.5+p.page.x*0.5);
    let t=s.special.y;
    let q=p.world;
    let aa=p.info.x;
    let tone=sampleHistory(k,0.);
    let echo=sampleHistory(k,3.+(p.page.y+1.)*55.);
    let edge=sampleDetail(k*127.,0);
    let sound=tone+0.671*echo+0.51*edge.z;
    let contact=kgWave(q,sound);
    let wet=1.-smoothstep(-aa,aa,q.y-contact);
    let grain=seedAt(floor(p.clip.xy));
    let fibre=noise2(q*vec2f(17.,183.));
    let line=0.1+0.039*grain+0.043*fibre;
    let stock=KG_PAPER*(0.391+line+0.057*noise2(4.37*p.page));
    let ink=KG_NIGHT+KG_TEAL*(0.397+0.317*echo+0.319*tone+0.491*edge.y*tone);
    let light=pin(q.y-contact,0.733);
    let deep=ink*(0.419+0.547*light)+KG_BLUE*0.271*line;
    var base=mix(stock,deep,wet);
    let difference=satur(tone*edge.y);
    let flow=(0.037*sound+0.009*edge.x+0.053*difference)*sin(q.y*6.71+t*0.79);
    let grid=abs(fract(q/0.131+vec2f(0.5,0.5+flow*4.))-0.5)*0.131;
    let graph=kgMark(grid.x,0.0013,aa)+kgMark(grid.y,0.0017,aa);
    base=mix(base,mix(KG_BLUE,KG_SURF,wet),graph*(0.091+0.127*sound));
    let plan=vec2f(q.x+1.231,q.y-0.611);
    let u=plan.x/2.591;
    let guide=plan.y-5.871*u*(1.-u)+1.343*u;
    // Two sets of compass marks. Stereo difference separates the
    // copper and Prussian blue impressions on the same page.
    let compass=q-mix(vec2f(0.061,0.731),vec2f(0.991,-2.437),wet);
    let pencil=length(compass);
    let span=satur(1.-0.41*pencil);
    let key=0.017+0.093*difference+0.061*s.stereo.y;
    let ring=abs(fract(pencil*4.037)-0.5)/4.037;
    let copy=abs(fract((pencil+key)*4.037)-0.5)/4.037;
    let guideInk=mix(KG_CLAY,KG_TEAL,wet);
    let guideSky=mix(KG_BLUE,KG_SURF,wet);
    let thin=0.0017+0.0051*sound;
    let sweep=satur(0.57+0.431*sin(7.13*compass.x-4.31*compass.y+t));
    base=mix(base,guideInk,kgMark(ring,thin,aa)*span*0.597);
    base=mix(base,guideSky,kgMark(copy,thin,aa)*span*(0.227+0.391*sweep));
    let track=kgMark(guide,0.0027+0.005*sound,aa)*step(0.,u)*step(u,1.);
    let dash=smoothstep(0.23,0.37,fract(u*47.));
    base=mix(base,KG_PLUM,track*dash*0.679);
    // The board deflects with the load and rings after takeoff.
    let b=satur((q.x-KG_LIP+1.419)/1.419);
    let board=p.info.y*0.5*b*b*(3.-b);
    let height=q.y-board;
    let end=1.-smoothstep(0.097-aa,0.097+aa,q.x-KG_LIP);
    let shape=kgMark(height+0.037,0.037,aa)*end;
    let paint=mix(KG_BLUE,KG_INK,satur(0.51+0.47*sin(q.x*43.1)));
    base=mix(base,paint,shape);
    base+=KG_FIRE*(0.391+0.71*tone)*kgMark(height,0.0067,aa)*end;
    let pool=kgMark(q.y-contact,0.0097+0.013*sound,aa);
    base=mix(base,KG_SURF*(0.61+0.79*sound),pool);
    // Harmonics arrive as droplets of ink along the ruled edges.
    let side=abs(p.page.y);
    let heightLine=0.773-0.109*sound-0.079*echo-0.039*difference;
    let ruler=smoothstep(heightLine-0.017,heightLine,side)*(1.-smoothstep(0.801,0.847,side));
    let border=mix(mix(KG_PLUM,KG_CLAY,k),mix(KG_TEAL,KG_SURF,k),wet);
    let ticks=step(0.271,fract(k*137.));
    base=mix(base,border,ruler*(0.317+0.371*ticks));
    let rule=kgMark(side-0.831,0.0027,2./s.view.y);
    base=mix(base,mix(KG_INK,KG_CHALK,wet),rule);
    return vec4f(base,1.);
}

struct KgBody {
    @builtin(position) clip:vec4f,
    @location(0) local:vec2f,
    @location(1) @interpolate(flat) legs:vec4f,
    @location(2) @interpolate(flat) trail:vec4f,
    @location(3) @interpolate(flat) arms:vec4f,
    @location(4) @interpolate(flat) farArm:vec4f,
    @location(5) @interpolate(flat) gesture:vec4f,
    @location(6) @interpolate(flat) colour:vec4f,
    @location(7) @interpolate(flat) music:vec4f,
}

const KG_SHOULDER=vec2f(0.011,0.327);

fn kgLimb(a:f32,b:f32,u:f32,v:f32)->vec4f {
    let joint=turn(vec2f(0.,-u),a);
    return vec4f(joint,joint+turn(vec2f(0.,-v),b));
}

fn kgLeg(bend:f32,tuck:f32,kick:f32)->vec4f {
    return kgLimb(bend*2.011+2.193*tuck+kick,bend*0.109+0.131*tuck+0.53*kick,0.278,0.269);
}

fn kgArm(swing:f32,tuck:f32,swim:f32,strokeAngle:f32)->vec4f {
    let reach=mix(swing,0.837,tuck);
    let drawAngle=mix(swing+0.193*(1.-cos(swing-PI)),0.073,tuck);
    let a=reach+swim*(0.611*sin(strokeAngle)-0.671);
    let b=drawAngle+swim*(0.631*sin(strokeAngle+0.961)-0.73);
    return kgLimb(a,b,0.187,0.179)+KG_SHOULDER.xyxy;
}

@vertex fn kgPose(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->KgBody {
    let now=s.special.y;
    // Prior leaves register on the drawing underneath. Freeze the
    // passing poses along the arc, then wash them off the page.
    let main=i==8u;
    let moment=6.157+1.231*f32(i);
    let t=select(moment,now,main);
    let u=kgFlight(t);
    let current=kgPath(t);
    let c=kgLens();
    let k=satur(0.5+0.5*(current.x-c.center.x)*c.lens.x);
    let tone=sampleHistory(k,0.);
    let old=sampleHistory(k,3.+f32(8u-i)*7.);
    let wind=kgBeat(4u,0.);
    let bass=kgBeat(0u,0.);
    let strokeAngle=TAU*fract(s.wheel.y/2.);
    let wait=1.-smoothstep(4.731,6.,t);
    let swim=smoothstep(16.61,20.137,t);
    let bend=0.131*wait+0.711*kgLoad(t)+0.173*wait*bass;
    let wrap=smoothstep(0.097,0.319,u)-smoothstep(0.637,0.837,u);
    let tuck=wrap*(0.953+0.103*tone+0.051*wind);
    let angle=-3.*PI*(0.183*u+0.817*smoothstep(0.127,0.821,u));
    let tilt=angle-0.77*bend-0.5*PI*swim+0.117*swim*sin(t*1.719);
    let kick=swim*(0.379+0.143*bass)*sin(2.*strokeAngle)+tuck*0.093;
    let legs=kgLeg(bend,tuck,kick);
    let trail=kgLeg(bend,tuck,-kick);
    let pull=wait*(0.291*sin(3.139*t)+0.377*wind-0.997*kgLoad(t));
    let swing=mix(0.113+pull,PI,smoothstep(4.617,6.,t));
    let arms=kgArm(swing,tuck,swim,strokeAngle);
    let far=kgArm(swing+0.431*wait,tuck,swim,strokeAngle+PI);
    let seat=vec2f(KG_LIP,kgBoard(t)+0.064)-turn(legs.zw,tilt);
    let mass=0.117*(legs.xy+legs.zw)+0.059*(arms.xy+arms.zw)+vec2f(0.,0.103);
    let hip=select(current-wrap*turn(mass,tilt),seat,t<6.);
    let spread=smoothstep(moment+0.209,moment+1.117,now)*(1.-smoothstep(14.317,16.097,now));
    let alpha=select(spread*(0.177+0.457*old+0.37*tone),1.,main);
    let point=vec2f(f32(v&1u),f32(v/2u));
    let local=mix(vec2f(-0.471,-0.731),vec2f(0.837,0.863),point);
    let pose=hip+turn(local,tilt);
    let wet=smoothstep(15.417,17.119,t);
    let gesture=vec4f(c.aa,smoothstep(6.,6.59,t),swim,tilt);
    let colour=vec4f(wet,tuck,alpha,f32(i));
    let music=vec4f(tone,old,wind,bass);
    let pos=select(vec4f(-2.,-2.,0.,1.),kgClip(pose,c),alpha>0.);
    return KgBody(pos,local,legs,trail,arms,far,gesture,colour,music);
}

fn kgMuscle(p:vec2f,a:vec2f,b:vec2f,start:f32,end:f32,curve:f32)->f32 {
    let q=p-a;
    let axis=b-a;
    let f=satur(dot(q,axis)/dot(axis,axis));
    return length(q-f*axis)-mix(start,end,f)-4.*curve*f*(1.-f);
}

fn kgLegInk(q:vec2f,leg:vec4f,lift:f32,tilt:f32)->f32 {
    let thigh=kgMuscle(q,vec2f(0.),leg.xy,0.073,0.041,0.013);
    let calf=kgMuscle(q,leg.xy,leg.zw,0.041,0.017,0.013);
    let angle=mix(-tilt,-1.207,lift);
    let heel=leg.zw+turn(vec2f(-0.013,-0.033),angle);
    let toe=leg.zw+turn(vec2f(0.113,-0.043),angle);
    let sole=taperedStroke(q,heel,toe,0.031,0.021);
    let ankle=taperedStroke(q,leg.zw,heel,0.021,0.031);
    return min(min(thigh,calf),min(ankle,sole));
}

fn kgArmInk(q:vec2f,arm:vec4f)->f32 {
    let upper=kgMuscle(q,KG_SHOULDER,arm.xy,0.051,0.029,0.009);
    let lower=kgMuscle(q,arm.xy,arm.zw,0.029,0.017,0.007);
    let finger=arm.zw+normalize(arm.zw-arm.xy)*0.097;
    return min(min(upper,lower),taperedStroke(q,arm.zw,finger,0.023,0.009));
}

fn kgFace(q:vec2f)->f32 {
    let crown=length((q-vec2f(0.021,0.473))*vec2f(1.,0.953))-0.079;
    let jaw=taperedStroke(q,vec2f(0.027,0.451),vec2f(0.077,0.407),0.063,0.023);
    let nose=taperedStroke(q,vec2f(0.081,0.467),vec2f(0.111,0.437),0.021,0.006);
    let neck=taperedStroke(q,KG_SHOULDER,vec2f(0.013,0.417),0.051,0.039);
    return min(min(crown,nose),min(jaw,neck));
}

@fragment fn kgPrint(p:KgBody)->@location(0) vec4f {
    let wet=p.colour.x;
    let current=p.colour.w>7.5;
    let grain=seedAt(floor(p.clip.xy));
    let q=p.local+vec2f(0.0021*(grain-0.5));
    let aa=p.gesture.x;
    let lift=p.gesture.y;
    let hip=vec2f(-0.013,0.021);
    let seat=taperedStroke(q,hip,vec2f(0.003,0.193),0.091,0.069);
    let chest=kgMuscle(q,vec2f(0.003,0.161),KG_SHOULDER,0.063,0.077,0.027);
    let limb=kgLegInk(q,p.legs,lift,p.gesture.w);
    let farLeg=kgLegInk(q,p.trail,lift,p.gesture.w);
    let reach=kgArmInk(q,p.arms);
    let farArm=kgArmInk(q,p.farArm);
    let trunk=min(min(seat,chest),limb);
    let body=min(trunk,kgFace(q));
    let far=min(farLeg,farArm);
    let d=min(min(body,reach),far);
    if d>0.013+aa {discard;}
    let hatch=0.5+0.5*cos(277.*q.x+201.*q.y);
    let fire=mix(KG_FIRE,KG_LIME,wet);
    let light=mix(KG_CHALK,KG_SURF,wet);
    let ink=mix(KG_INK,KG_CHALK,wet);
    let dark=mix(KG_BLUE,KG_TEAL,wet);
    let grainLine=0.17*hatch+0.17*grain+0.11*p.music.x;
    var tone=mix(ink,dark,grainLine);
    let suit=1.-smoothstep(-aa,aa,trunk);
    let fabric=mix(KG_BLUE,KG_SURF,wet)*(0.39+grainLine+0.219*p.music.w);
    tone=mix(tone,fabric,suit);
    let cap=step(0.431+q.x*0.481,q.y)*(1.-smoothstep(-aa,aa,kgFace(q)));
    tone=mix(tone,fire*(0.697+0.53*p.music.z),cap);
    let goggle=kgMark(q.y-0.459+0.079*q.x,0.0087,aa)*step(-0.061,q.x);
    let lens=oval(q-vec2f(0.083,0.451),vec2f(0.021,0.017));
    tone=mix(tone,light,goggle);
    tone=mix(tone,dark,1.-smoothstep(-aa,aa,lens));
    tone+=KG_SURF*kgMark(lens,0.0031,aa);
    let stripe=kgMark(q.y+0.411*q.x-0.213,0.027,aa);
    tone=mix(tone,fire,stripe*suit);
    let contour=kgMark(body+0.013,0.0057,aa);
    tone=mix(tone,light,0.657*contour);
    let shadow=1.-smoothstep(-aa,aa,min(body,reach));
    tone=mix(dark*(1.+grainLine),tone,shadow);
    let arm=1.-smoothstep(-aa,aa,reach);
    let band=kgMark(length(q-p.arms.zw)-0.039,0.013,aa);
    tone=mix(tone,mix(ink,fire,band),arm);
    tone=mix(tone,light,kgMark(reach+0.011,0.0037,aa)*0.813);
    let line=kgMark(d,0.007,aa);
    tone=mix(tone,ink,line);
    if !current {
        tone=mix(KG_CLAY,KG_PLUM,p.colour.w/7.)*(0.831+0.31*hatch);
        tone=mix(tone,KG_INK,line*0.783);
    }
    let alpha=satur(p.colour.z)*(1.-smoothstep(0.005-aa,0.005+aa,d));
    return vec4f(tone*alpha,alpha);
}

struct KgMist {
    @builtin(position) clip:vec4f,
    @location(0) local:vec2f,
    @location(1) @interpolate(flat) ink:vec4f,
}

@vertex fn kgDrop(@builtin(vertex_index) i:u32,@builtin(instance_index) index:u32)->KgMist {
    let c=kgLens();
    let t=s.special.y;
    let id=f32(index);
    let k=(id+0.5)/288.;
    let j=seedAt(vec2f(id,13.133+s.special.z));
    let h=seedAt(vec2f(37.11,id));
    let live=sampleHistory(k,0.);
    let echo=sampleHistory(k,7.+113.*j);
    let note=0.813*live+0.419*echo;
    let side=2.*k-1.;
    let spray=t-15.831-0.771*j;
    let wet=smoothstep(16.991,19.71,t);
    let altitude=fract(0.31*j+h+0.051*max(t,19.71));
    let wake=kgPath(max(16.,t-5.*altitude));
    let high=sampleHistory(0.701+0.291*j,9.*j);
    let drop=vec2f(1.36+side*(0.719+0.193*high)*spray,
                   KG_WATER+spray*(1.077+j*0.831-0.931*spray));
    let plume=wake+vec2f(0.377+side*1.137,(1.917+note*0.29)*altitude+0.413*(j-0.5));
    let pos=mix(drop,plume,wet);
    let rise=smoothstep(0.,0.089,spray);
    let fall=1.-smoothstep(1.137,2.031,spray);
    let bubbles=smoothstep(0.,0.117,altitude)*(1.-smoothstep(0.631,0.911,altitude));
    let alpha=max(rise*fall*(1.-wet),bubbles*wet);
    let r=(0.007+0.027*h*h)*(0.741+0.817*note+0.291*high);
    let q=vec2f(f32(i%2u),f32(i/2u))*2.-1.;
    let size=r*vec2f(1.,1.+0.771*(1.-wet));
    let tint=mix(KG_TEAL,KG_SURF,h+0.391*note);
    let clip=select(vec4f(-2.,-2.,0.,1.),kgClip(pos+size*q,c),alpha>0.);
    return KgMist(clip,q,vec4f(tint,alpha));
}

@fragment fn kgSplash(p:KgMist)->@location(0) vec4f {
    let q=p.local;
    let d=length(q);
    let alpha=p.ink.a*(1.-smoothstep(0.811,1.,d));
    let pearl=pin(length(q-vec2f(-0.41,0.33)),0.21);
    let gloss=KG_CHALK*(pearl+0.39*pin(d-0.819,0.131));
    return vec4f((p.ink.rgb+gloss)*alpha,alpha);
}

@fragment fn kgBinding(p:KgPage)->@location(0) vec4f {
    let aspect=s.view.x/s.view.y;
    let q=p.page;
    let aa=1.937/min(s.view.x,s.view.y);
    let w=vec2f(max(1.,aspect),max(1.,1./aspect));
    let edge=(1.-abs(q))*w;
    let distance=min(edge.x,edge.y);
    let radius=0.119;
    let r=max(vec2f(0.),vec2f(radius)-edge);
    let outside=smoothstep(radius-aa,radius+aa,length(r));
    // The free edges of the leaves fan out under thumb pressure.
    let t=s.special.y;
    let time=8.*s.wheel.x;
    let f=fract(time);
    let lip=0.033*(1.+0.59*sin(t*1.73))+0.017*p.info.z;
    let thumb=lip*(1.+0.47*q.y);
    let leaf=fract((edge.x-thumb)*37.11+f);
    let open=1.-smoothstep(thumb+0.033,thumb+0.081,edge.x);
    let shade=0.37*pin(edge.x-thumb,0.043);
    let crease=vec3f(0.073+0.071*leaf)*open;
    var base=vec4f(crease,satur(open*0.37+shade));
    base=mix(base,vec4f(KG_INK,1.),outside);
    // Spiral binding, with a separate hole punched in each leaf.
    let x=(q.x+1.)*w.x;
    let y=(fract(q.y*w.y*6.)-0.5)/6.;
    let hole=vec2f(x-0.129,y);
    let ring=length(hole);
    let mask=1.-smoothstep(0.031-aa,0.031+aa,ring);
    base=mix(base,vec4f(KG_INK,1.),mask);
    let wire=vec2f((x-0.051)*0.471,y-0.017*sin(x*23.));
    let d=length(wire)-0.037;
    let brass=mix(KG_CLAY,KG_CHALK,pin(x-0.071,0.019));
    base=mix(base,vec4f(brass,1.),kgMark(d,0.0091,aa));
    return base;
}
