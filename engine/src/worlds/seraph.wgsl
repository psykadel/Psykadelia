// The very first sound opens two independent scrolls. Both spiral around
// the same jewels seen in the liquid behind the wire. Approaching from
// silence changes the aperture before the bar clock has a chance to lock.
struct SeraphWing { axis:vec2f, roll:f32, height:f32, change:f32, unison:f32 }
fn plumage()->SeraphWing{
    let t=s.orbit.x;
    let soft=s.transport.w;
    let beat=TAU*fract(s.wheel.z/2.);
    let turn=satur(0.36+0.49*s.climate.y+0.29*s.melody.z+0.16*s.pose.w);
    let mark=0.5+0.5*cos(beat+0.631*t+edition(0.)*2.399);
    let together=s.tonality.w;
    let wink=0.981+0.019*sin(0.61*t+beat+0.371);
    let merge=smoothstep(0.09,0.929,together)*wink*soft;
    let r=(0.467+0.129*mark+0.078*turn+0.069*s.stereo.y)*(1.-merge);
    let y=-0.017+soft*(0.117*s.poise.y-0.071*turn+0.057*sin(0.71*t));
    let tilt=0.031+soft*(0.31*sin(0.49*t+beat)+0.271*s.melody.x+0.183*s.climate.x);
    let stretch=0.791+soft*(0.349*mark+0.113*s.poise.z+0.081*s.feeling.z);
    return SeraphWing(vec2f(r,y),tilt*(1.-merge),stretch-0.17*merge,turn,merge);
}
fn seraphFold(x:f32,z:f32,note:f32)->Fold{
    let h=plumage();
    let t=s.orbit.x;
    let u=abs(x);
    let source=smoothstep(0.,0.109,u);
    let sine=sin(PI*u);
    let side=sign(x);
    let crown=0.48-0.31*s.poise.z+0.47*h.change+0.087*s.chapter.w;
    let bend=0.249*cos(4.13*u+0.71*t)+0.153*s.pose.z*side;
    let alpha=TAU*(u*(1.071+0.19*h.change+0.119*sin(0.517*t)) -0.239*z*u)+bend*sine;
    let d=vec2f(-cos(alpha),sin(alpha));
    let point=h.axis+vec2f(0.51*h.unison,0.);
    let tip=0.35+0.573*sine+0.65*smoothstep(0.23,0.97,u);
    let detail=sin(5.*alpha+t*0.517+3.1*z);
    let furrow=0.073*detail+0.081*cos(2.*alpha+0.53*t)+0.029*sin(11.*alpha+1.7*t);
    let size=1.+(0.24*sin(2.*alpha-2.*z+0.36*t)-u*u*0.51+furrow)*source;
    let r=point.x*size*(1.-0.81*z)+0.041*note;
    let lift=0.163*crown*sine+0.23*tip*note+0.071*s.melody.y;
    let section=vec2f(1.,h.height);
    let scroll=d*r*section;
    let angle=h.roll+z*0.619+0.069*detail;
    let pressure=mix(vec2f(0.,-1.),d*0.94,source)*note;
    let ribbon=turn(scroll+pressure,angle*source)+point+vec2f(0.,lift*sine+0.029*cos(5.*z));
    let reach=smoothstep(0.,0.041,u);
    let raw=vec2f(side*ribbon.x*reach,ribbon.y);
    let limit=vec2f(s.view.x/s.view.y,1.)/lensScale();
    let room=limit*(vec2f(0.93,0.96)-abs(center()));
    let overflow=max(vec2f(0.),abs(raw)-0.761*room);
    let path=raw-sign(raw)*overflow*overflow/(0.218*room+overflow);
    let theta=PI*x+z*0.73+0.313*t;
    let radius=0.83+0.13*sin(5.*theta+1.13*t+4.17*z)+note+0.091*sin(9.*theta-0.87*t);
    let wreath=vec2f(1.17*cos(theta),0.79*sin(theta))*radius*(1.-0.71*z);
    let curl=mix(path,wreath,sq(h.unison));
    let expand=0.073*z*vec2f(side*sine,cos(alpha));
    let dye=4.691*u+1.631*z+0.517*t+0.81*s.melody.x+0.17*detail;
    return Fold(curl+expand,0.511+0.251*source+0.217*tip-0.34*z,dye);
}

// The twelve facets of each nacreous centre carry the measured pitch
// classes. The head of a sung line pulls the two pupils towards its side.
fn opalescence(p:vec2f,h:SeraphWing,t:f32)->vec3f{
    let right=select(-1.,1.,p.x>0.);
    let local=vec2f(abs(p.x),p.y)-h.axis;
    let shift=vec2f(0.031*right*s.poise.w,0.039*s.poise.y);
    let v=turn(local,-h.roll)-shift;
    let q=v*vec2f(1.,1./max(h.height,0.49));
    let r=length(q);
    let a=atan2(q.y,q.x);
    let pulse=0.079*s.chapter.w+0.054*s.melody.z+0.039*s.pose.w;
    let iris=0.219+pulse+0.119*h.unison;
    let d=r/max(0.13,iris);
    let theta=a+0.371*t+0.317*sin(d*3.+0.211*t);
    let sector=fract(theta/TAU)*12.;
    let i=u32(sector)%12u;
    let tone=s.notes[i/4u][i%4u];
    let u=fract(sector)-0.5;
    let blade=cos(12.*theta+PI);
    let inside=1.-smoothstep(0.349,0.431,d);
    let stem=pin(u,0.119);
    let tip=0.93+0.23*blade+0.341*tone;
    let pearl=pin(d-tip,0.031)+0.139*pin(d-tip,0.097);
    let wake=pin(d-tip-0.347,0.049)+0.11*pin(d-1.37,0.171);
    let light=pin(d-0.463,0.037)+0.591*pin(d-0.581,0.021);
    let ray=sin(5.*theta-2.7*d+0.43*t);
    let gemstone=length(vec2f(d,0.141*ray));
    let shape=0.241+0.029*sin(7.*theta+0.471*t);
    let disk=pin(gemstone-shape,0.031)+0.27*pin(gemstone-0.317,0.039);
    let core=pin(d,0.127);
    let pupil=pin(length(q-vec2f(0.041,0.033)),0.009);
    let inner=smoothstep(0.29,0.59,d)*(1.-smoothstep(0.83,1.437,d));
    var vein=0.;
    if inner>0. {
        let f=sin(33.*d-2.31*blade+1.1*t+0.39*cos(36.*theta));
        vein=inner*(0.21+0.17*f+0.36*stem);
    }
    let soft=0.5+0.497*sin(2.1*s.climate.x+0.517*t+0.117);
    let colour=mix(vec3f(0.036,0.091,1.77),vec3f(0.003,1.241,0.86),soft);
    let gold=vec3f(1.671,0.579,0.091);
    let pink=vec3f(1.337,0.009,0.271);
    let lamp=mix(colour,gold,0.5+0.471*sin(3.11*d+0.41*t));
    let edge=mix(pink,colour,0.49+0.47*cos(5.*d-0.319*t));
    let shell=vein*lamp*(0.43+0.79*tone)+gold*(0.337*light+0.291*pearl)+edge*0.17*wake;
    let interior=colour*(0.43*disk+0.541*core)+pink*0.177*pin(d-0.17,0.093);
    return shell*(1.-0.731*inside)+interior+vec3f(1.37,1.673,1.83)*pupil;
}
// Seven turns of the same map. Advance a single local state so each
// turn can use constant phase offsets without copying the previous layers.
struct WingInk { point:vec2f, ink:vec3f, glow:vec3f, flux:f32 }
fn seraphTurn(paint:ptr<function,WingInk>,i:f32,q:vec2f,t:f32,violet:vec3f,ice:vec3f,honey:vec3f){
    let prev=(*paint).point;
    let z0=dot(prev,prev);
    let mag=1.24/(0.67+z0);
    let spin=1.27+0.53*cos(0.5*t+0.66*i)-0.39*z0;
    let z=turn(vec2f(abs(prev.x),prev.y),spin)*mag+0.38*vec2f(abs(q.x),q.y)-vec2f(0.37,0.42);
    let swirl=sin(3.8*z.y+sin(2.6*z.x+i)+0.24*t);
    let v=vec2f(z.x-0.23*swirl,z.y);
    let a=length(v-vec2f(0.13,0.25));
    let b=length(v+vec2f(0.1,0.15));
    let trap=abs(a-0.53);
    let w=0.0015+0.0003*i;
    let shade=exp(-2.23*b);
    let mask=0.17+0.83*shade;
    let phase=0.5+0.5*sin(0.84*i+2.9*z.y+0.9*sin(t*0.32)+0.36*z.x);
    let tint=mix(mix(violet,ice,smoothstep(0.12,0.6,phase)),honey,smoothstep(0.69,0.95,phase));
    let bright=vec3f(1.,0.76,0.55);
    let antique=pin(trap,0.067);
    let root=v.y+0.085*cos(v.x*5.+t*0.59)-0.09;
    let filament=pin(trap,w)+0.54*pin(trap-0.042,w)+0.6*pin(root,w);
    let glint=satur(cos(137.*b+3.*swirl));
    let bead=0.2+0.8*sq(sq(glint*glint*glint));
    let barb=0.5+0.5*cos(74.*a+4.9*swirl);
    let plumes=sq(barb*barb*barb)*antique;
    let veins=0.13*antique+0.19*plumes+0.042*pin(root,0.09);
    let flare=0.016/(0.0062+trap)+0.018/(0.014+abs(root));
    (*paint).point=z;
    (*paint).ink+=(*paint).flux*mask*(tint*(veins+0.57*filament+0.157*flare)+bright*0.56*bead*filament);
    (*paint).glow+=(*paint).flux*tint*shade*exp(-12.*trap);
    (*paint).flux*=0.839;
}
fn seraph(xy:vec2f,time:f32,band:f32)->vec3f{
    let h=plumage();
    let t=time*0.619;
    let p=xy+vec2f(0.,0.031);
    let glide=s.chapter.w*0.88+0.12*s.feeling.w;
    let x=abs(p.x);
    let impact=s.rhythm.z;
    let balance=0.5+0.49*sin(0.51*t+0.361+1.719*s.climate.x+0.89*s.melody.x);
    let open=0.4+0.12*sin(t*0.57)+0.11*s.stereo.y+0.066*glide;
    let scale=0.74+0.16*cos(0.83*t)+0.029*s.feeling.y;
    let orb=vec2f(x,p.y)-h.axis;
    let breath=turn(orb,-h.roll);
    let lens=vec2f(breath.x,breath.y/h.height)+h.axis;
    var bend=0.;
    if h.unison>0. {bend=sin(7.*atan2(p.y,x)+0.74*t)*h.unison;}
    let q=lens*(1.+0.11*bend);
    let wing=mix(h.axis,vec2f(open+0.271*h.unison,0.117+0.078*sin(t)),0.21+0.771*h.unison);
    let z=turn(q-wing,0.47*sin(0.87*t)+0.21)*scale;
    var layer=WingInk(z,vec3f(0.),vec3f(0.),1.);
    let violet=mix(vec3f(0.08,0.021,1.131),vec3f(1.117,0.002,0.43),balance);
    let ice=mix(vec3f(0.02,0.671,1.779),vec3f(0.009,1.67,1.19),balance);
    let honey=mix(vec3f(1.93,0.119,0.023),vec3f(1.831,0.419,0.071),balance);
    // The inner disk is entirely covered by the iris.
    if dot(orb,orb)>0.141*0.141 {
        seraphTurn(&layer,0.,q,t,violet,ice,honey);
        seraphTurn(&layer,1.,q,t,violet,ice,honey);
        seraphTurn(&layer,2.,q,t,violet,ice,honey);
        seraphTurn(&layer,3.,q,t,violet,ice,honey);
        seraphTurn(&layer,4.,q,t,violet,ice,honey);
        seraphTurn(&layer,5.,q,t,violet,ice,honey);
        seraphTurn(&layer,6.,q,t,violet,ice,honey);
    }
    let line=length(q*vec2f(1.45,0.82));
    let nucleus=vec2f(x,p.y-0.15);
    let heart=length(nucleus*vec2f(1.82,1.));
    let blur=0.057+0.943*exp(-0.89*sq(length(q-0.87*wing)));
    let rays=exp(-x*(4.+9.*abs(p.y)));
    let ribbon=pin(heart-0.136,0.004)+0.35*pin(heart-0.176,0.006);
    let mist=0.12*rays*exp(-2.5*line)+0.29*ribbon;
    let amber=(1.26+0.84*impact)*pin(heart,0.046);
    let a=atan2(nucleus.y,nucleus.x);
    let halo=0.19+0.052*glide+0.019*sin(10.*a+0.43*t);
    let filigree=0.37*pin(heart-halo,0.004)+0.16*pin(heart-halo*1.29,0.003);
    let veil=0.5+0.5*cos(8.*a+6.7*heart+0.42*t);
    let aurora=(veil*veil*pin(heart-0.23,0.11))*0.18;
    let r=length(orb);
    let veilJewel=opalescence(xy,h,t);
    let clouds=weaveCloud(xy*3.41-vec2f(0.1*t,0.));
    let glitter=dust(xy*10.14,t);
    let sky=vec3f(0.071,0.009,0.173)*sq(0.117+clouds)+glitter*ice;
    let mask=smoothstep(0.141,0.41,r);
    let main=layer.ink*(0.809+0.39*band)*mask+0.051*layer.glow*mask+veilJewel*(1.+0.281*h.unison);
    return sky+main*blur+((mist+amber)*honey+(filigree+aurora)*mix(ice,honey,veil))*(1.-0.981*h.unison);
}
