// A flask resting on the sea floor, in the spirit of the Marine
// Style of Late Minoan Crete. The sea around the flask is still.
// Its painted inhabitants are swimming beneath the glaze.
fn pelagosRest()->vec2f {
    return vec2f(0.039*cos(0.13*s.orbit.x),-0.141+0.031*s.pose.y);
}
fn pelagosLean()->f32 {
    return -0.119+0.071*sin(0.21*s.orbit.x+1.79*edition(214.));
}
fn pelagosFold(x:f32,z:f32,note:f32)->Fold {
    let a=PI*x-PI*0.5+pelagosLean();
    let r=0.671+0.39*note+0.831*z;
    let size=1.+0.27*smoothstep(0.41,0.91,sin(a));
    let v=r*vec2f(cos(a),size*sin(a));
    return Fold(pelagosRest()+v,0.49-0.23*z+0.11*sin(a),a-2.1*z);
}
fn pelagosOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    let r=0.67+0.53*k+0.39*note+scatter;
    let p=r*vec2f(1.51*cos(a),sin(a));
    return pelagosRest()+turn(p,pelagosLean());
}

// In each sector an arm reaches outward in a wave, then crosses
// into a curl centred at its outer bend. The discs on either side
// are unpainted clay.
fn pelagosMarine(p:vec2f,aa:f32,t:f32,clap:f32,high:f32)->vec3f {
    let black=vec3f(0.017,0.007,0.011);
    let mud=vec3f(0.171,0.051,0.013);
    let wheat=vec3f(0.941,0.431,0.113);
    let cream=vec3f(1.61,1.13,0.39);
    let cobalt=vec3f(0.031,0.27,0.53);
    let u=p+vec2f(0.,0.061);
    let radius=length(u);
    let a=atan2(u.y,u.x);
    // Leave room around the mantle, then spread four arms to a side.
    let angle=atan2(abs(u.x),-u.y);
    let key=min(floor(angle/0.661),3.);
    let local=angle-(key+0.5)*0.661;
    let g=radius*vec2f(cos(local),sin(local));
    let phase=0.71*t+2.31*key+0.79*sign(u.x);
    let dir=select(-1.,1.,fract(key*0.5)>0.);
    let bend=0.423+0.019*key+0.023*cos(phase);
    let path=satur(g.x/bend);
    let tip=vec2f(bend,-dir*0.049+0.017*sin(phase));
    let y=0.127*g.x*sin(16.71*g.x+phase);
    let w=0.041-0.024*path;
    let v=g.y-mix(y,tip.y,smoothstep(0.57,1.,path));
    let edge=max(abs(v)-w,g.x-tip.x-0.003);
    let m=(g-tip)*vec2f(1.,dir)-vec2f(0.,0.069);
    let theta=atan2(-m.x,m.y)+PI;
    let spiral=length(m)-(0.069-0.049*fract(theta/TAU));
    let spiralWidth=0.021-0.011*fract(theta/TAU);
    let curl=length(m+vec2f(0.,0.019))-0.011;
    let coil=min(curl,abs(spiral)-spiralWidth);
    let tentacle=min(edge,coil);
    let holes=abs(fract(21.*g.x+0.47)-0.5)/21.;
    let marks=length(vec2f(holes,abs(v)-0.53*w))-w*0.231;
    let suction=max(marks,max(g.x-bend+0.011,0.129-g.x));
    let arms=max(tentacle,-suction);
    let mantle=oval(u-vec2f(0.,0.191),vec2f(0.116,0.209));
    let face=oval(u-vec2f(0.,0.021),vec2f(0.141,0.079));
    let body=min(mantle,face);
    let eye=oval(vec2f(abs(u.x)-0.103,u.y-0.031),vec2f(0.027,0.017));
    let iris=abs(eye)-0.006;
    let freckles=abs(fract(vec2f(u.x*19.,(u.y-1.73*u.x*u.x)*21.))-0.5);
    let spots=max((length(freckles)-0.171)/19.,max(0.113-u.y,body+0.013));
    let motif=max(body,-min(iris,spots));
    let seaweed=pin(radius-0.57-0.019*sin(31.*a+0.71*t),0.007);
    let rock=0.5+0.5*cos(71.*a+sin(19.*a));
    let cut=pin(radius-0.619,0.013)*rock;
    // Urchins and tiny rocks in the negative spaces between arms.
    let bay=min(floor(angle/0.661+0.5),5.);
    let phi=angle-bay*0.661;
    let distance=select(0.337+0.063*sin(7.39*bay),0.509,bay==5.);
    let cell=radius*vec2f(cos(phi),sin(phi))-vec2f(distance,0.);
    let spike=cos(13.*atan2(cell.y,cell.x)+0.31*t);
    let shell=length(cell);
    let urchin=abs(shell-0.023)-0.013;
    let spines=max(0.021*spike,shell-0.061);
    let ground=mix(mud,wheat,smoothstep(-aa,aa,min(urchin,spines)));
    let armsInk=mix(black,mud,0.39+0.31*cos(17.31*g.x-0.67*t));
    let paint=mix(armsInk,ground,smoothstep(-aa,aa,arms));
    let detailed=mix(mud*0.27,wheat,smoothstep(-aa,aa,motif));
    let clay=mix(detailed,paint,smoothstep(0.,aa,body));
    let ceramic=mix(clay,cobalt,satur(seaweed+cut)*0.87);
    let glint=pin(eye,0.004)+0.51*pin(suction,0.004)*smoothstep(0.,0.027,body);
    let light=height(127.*satur(radius*1.57),0);
    return ceramic*(0.73+0.23*clap)+cream*glint*(0.17+0.47*high+0.37*light);
}

@fragment fn pelagos(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,209u);
    if q.gain<=0. {return vec4f(0.);}
    let p=turn(q.p-pelagosRest(),-pelagosLean());
    let t=s.orbit.x;
    let aa=fieldPixel();
    let pan=tanh(1.91*p.x);
    let hit=front(0u,vec4f(0.53*length(p)),0.27,0.43,pan);
    let strike=front(2u,vec4f(0.71*abs(p.y)),0.23,0.33,pan);
    let metal=front(4u,vec4f(0.59*abs(p.x)),0.21,0.281,pan);
    let indigo=vec3f(0.003,0.017,0.059);
    let cyan=vec3f(0.013,0.51,0.59);
    let coral=vec3f(0.67,0.093,0.047);
    let ochre=vec3f(0.73,0.23,0.047);
    let gold=vec3f(1.53,0.79,0.21);
    let salt=vec3f(1.71,1.67,1.33);
    let wall=length(p)-0.649;
    let neck=max(abs(p.x)-0.181,abs(p.y-0.663)-0.13);
    let rim=max(abs(p.x)-0.241,abs(p.y-0.813)-0.031);
    let grip=vec2f(abs(p.x)-0.273,p.y-0.591);
    let loopGrip=abs(oval(turn(grip,-0.53),vec2f(0.113,0.167)))-0.037;
    let base=max(abs(p.x)-0.173,abs(p.y+0.647)-0.031);
    let flask=min(min(roundJoin(wall,neck,0.061),rim),min(loopGrip,base));
    let ray=q.p.x-0.73*q.p.y;
    let sun=weaveCloud(vec2f(5.31*ray+0.19*t,1.71*q.p.y));
    let flow=weaveCloud(vec2f(1.91*ray+0.31*t,q.p.y+0.053*t));
    let water=indigo+cyan*sq(sun)*(0.17+sq(flow)+0.23*strike);
    let bed=q.p.y+0.771;
    let sand=weaveCloud(q.p*vec2f(27.71,73.31));
    let floorLight=pin(q.p.x,0.781)*pin(bed,0.19);
    let reef=indigo+(cyan*0.131+ochre*0.39)*sq(sand)*(1.-floorLight);
    var c=mix(reef,water,smoothstep(-0.019,0.037,bed-0.041*sand));
    c+=cyan*pin(flask,0.091)*(0.137+metal);
    if flask<aa {
        let raw=weaveCloud(73.31*p);
        let earth=weaveCloud(11.*p+31.17);
        let spun=0.5+0.5*cos(213.*p.y+raw);
        let side=max(0.19,sqrt(max(0.,0.421-p.y*p.y)));
        let angle=asin(clamp(p.x/side,-1.,1.));
        let rot=0.31*cos(0.47*t+0.19*edition(214.))+0.091*s.pose.x;
        let v=turn(vec2f(side*(angle+rot),p.y),0.37+0.137*sin(0.31*t));
        let motif=pelagosMarine(v,aa,t,strike,metal);
        let line=abs(p.y-0.703)-0.049;
        let border=pin(line,0.013)+pin(loopGrip+0.013,0.011)+pin(rim,0.009);
        let bands=mix(ochre,indigo,satur(border*1.31));
        let ceramic=mix(motif,bands,smoothstep(-0.019,0.,wall));
        let beam=pin(p.x+0.291-0.23*sq(p.y),0.067)*pin(p.y-0.273,0.311);
        let light=0.47+0.41*cos(angle+0.49)+0.37*hit+0.33*p.y;
        let grain=0.37+0.39*raw+0.19*spun+0.41*earth;
        let glaze=ceramic*light*grain+gold*sq(beam)*raw*(0.19+metal);
        c=mix(glaze,c,smoothstep(-aa,aa,flask));
    }
    c+=coral*pin(flask,0.006+0.31*aa)*(0.23+hit);
    c+=salt*dust(q.p*19.73+vec2f(0.071*t,-0.47*t),t)*(0.41+metal)*sun;
    return expose(q,c);
}
