// Along a liana. As a load gets longer the carrier holds it closer
// to vertical. Its two sets of three feet alternate on the same stem.
// Tiny workers can be seen riding on some of the larger cuttings.
fn attaStem(x:f32)->f32 {
    return -0.61+0.131*x+0.091*cos(3.31*x+0.27*s.orbit.x)+0.023*s.pose.z;
}
fn attaFold(x:f32,z:f32,note:f32)->Fold {
    let u=1.71*x*(1.+0.19*z);
    let weight=0.17+0.11*cos(7.31*u+0.27*s.orbit.x);
    let y=attaStem(u)-0.039-0.57*z+weight*note;
    return Fold(vec2f(u,y),0.47-0.23*z,2.31*x+3.31*z);
}
fn attaOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let x=3.79*(u-0.5);
    let y=attaStem(x)+1.37+0.29*k+0.31*note+scatter;
    return vec2f(x,y);
}

fn attaCanopy(p:vec2f,t:f32,light:f32)->vec3f {
    let shade=vec3f(0.003,0.017,0.023);
    let lake=vec3f(0.011,0.131,0.171);
    let green=vec3f(0.19,0.61,0.019);
    let gold=vec3f(0.79,0.47,0.017);
    let ray=(p.x-0.57*p.y);
    let haze=weaveCloud(1.7*p+vec2f(0.031*t,0.31));
    let fan=pin(ray+0.079*sin(t*0.37),0.37)+0.37*pin(ray-0.89,0.19);
    let shaft=weaveCloud(vec2f(ray*9.31-0.29*t,p.y));
    var c=shade+lake*sq(haze)+green*sq(shaft)*0.171+fan*gold*sq(shaft)*0.91;
    for(var j=0;j<3;j++) {
        let i=f32(j);
        let g=p*(2.71+i*1.97)+vec2f(0.17*i,0.13)*t+9.31*i;
        let id=seedAt(floor(g)+0.83);
        let v=length(fract(g)-0.5)-(0.13+0.19*id);
        let spark=mix(lake,green,id)*(0.051+0.23*light+0.37*fan);
        c+=spark*(1.-smoothstep(-0.09,0.091,v)+pin(v,0.031))*sq(id);
    }
    return c;
}

fn attaFoot(p:vec2f,phase:f32,side:f32,h:f32)->f32 {
    let t=fract(phase);
    let lift=smoothstep(0.59,1.,t);
    let a=vec2f(0.041*side,h);
    let x=side*0.207+1.13*(0.29-t+lift)/7.;
    let ankle=vec2f(x,0.049*sin(PI*lift)+0.019);
    let knee=vec2f(mix(ankle.x,a.x,0.47),0.193+0.041*sin(PI*lift)-0.033*side);
    let thigh=taperedStroke(p,a,knee,0.013,0.009);
    let shank=taperedStroke(p,knee,ankle,0.009,0.004);
    let foot=taperedStroke(p,ankle,ankle+vec2f(0.023,-0.017),0.007,0.003);
    return min(min(thigh,shank),foot);
}
fn attaWorker(p:vec2f,stepTime:f32,head:vec2f,aa:f32,light:f32,bg:vec3f)->vec3f {
    let ink=vec3f(0.001,0.003,0.007);
    let copper=vec3f(0.33,0.047,0.008);
    let gold=vec3f(1.41,0.653,0.131);
    let h=0.109+0.011*cos(stepTime*TAU*2.);
    var c=bg;
    for(var j=0;j<2;j++) {
        let splay=f32(j)*0.5;
        let v=vec2f(p.x,p.y-0.009*f32(j));
        let frontLeg=attaFoot(v,stepTime+splay,1.,h);
        let middle=attaFoot(v,stepTime+0.5+splay,0.,h);
        let back=attaFoot(v,stepTime+splay,-1.,h);
        let d=min(frontLeg,min(middle,back));
        let rim=gold*pin(d,0.004)*(0.13+light*0.41);
        c=mix(ink,c,smoothstep(-aa,aa,d))+rim;
    }
    let v=p-vec2f(0.,h);
    let abdomen=turn(v+vec2f(0.181,-0.023),-0.21);
    let band=smoothstep(0.23,0.87,cos(133.*abdomen.x-5.71*sq(abdomen.y)));
    let gaster=oval(abdomen,vec2f(0.109,0.069));
    let thorax=oval(v,vec2f(0.069,0.044));
    let waist=taperedStroke(v,vec2f(-0.119,0.),vec2f(0.113,0.),0.017,0.023);
    let face=p-head;
    let skull=oval(face,vec2f(0.073,0.071));
    let eye=length(face-vec2f(0.023,0.019))-0.013;
    let feeler=vec2f(0.129,0.117+0.033*cos(TAU*stepTime));
    let whisker=taperedStroke(face,vec2f(0.039,0.031),feeler,0.006,0.004);
    let tip=taperedStroke(face,feeler,feeler+vec2f(0.089,-0.023),0.004,0.002);
    let mandible=taperedStroke(face,vec2f(0.031,-0.019),vec2f(0.101,0.017),0.023,0.007);
    let body=min(min(thorax,waist),min(gaster,skull));
    let edges=min(min(whisker,tip),mandible);
    let shell=min(body,edges);
    let gloss=pin(body+0.011,0.009)*smoothstep(-0.023,0.031,v.y);
    let bark=copper*(0.093+0.131*band+0.31*gloss);
    let shine=gold*(gloss*0.17+pin(eye,0.004)*0.49)*(0.51+light);
    let detail=mix(ink,ink+bark+shine,smoothstep(-aa,aa,eye));
    return mix(detail,c,smoothstep(-aa,aa,shell))+gold*pin(shell,0.004)*(0.11+0.13*light);
}

fn attaBlade(v:vec2f,l:f32,id:f32,aa:f32,beat:f32,hat:f32,c:vec3f)->vec3f {
    let u=v.y/l;
    let lime=vec3f(0.49,1.23,0.019);
    let amber=vec3f(1.47,0.69,0.013);
    let leaf=vec3f(0.007,0.13,0.021);
    let cream=vec3f(1.51,1.71,0.79);
    let ridge=0.031*sin(3.71*u);
    let crown=0.5+0.49*sin(33.71*id);
    let width=(0.173+0.087*crown)*pow(max(0.,sin(PI*satur(u))),0.57+0.39*id);
    let x=v.x-ridge;
    let serration=0.009*cos(93.71*v.y+7.71*x);
    let outline=max(abs(x)-width+serration,max(-v.y,v.y-l));
    let opposite=select(-1.,1.,fract(11.31*id)>0.61);
    let cut=v-vec2f(0.239*opposite,(0.57+0.137*crown)*l);
    let radius=0.063+0.079*id;
    let edge=max(outline,radius-length(cut));
    let bend=v.y-0.89*abs(x)-0.31*sq(x);
    let twig=abs(fract(bend*8.31)-0.5)/8.31;
    let midrib=pin(x,0.006);
    let vein=pin(twig,0.003+0.37*aa);
    let fibres=0.5+0.47*cos(193.*(v.y+0.47*abs(x)+0.31*twig));
    let cell=weaveCloud(v*vec2f(17.39,27.731)+id*7.41);
    let pigment=mix(lime,amber,sq(1.-id));
    let light=height(127.*satur(u),0);
    let lit=0.11+0.57*sq(cell)+0.051*fibres+0.41*light+0.49*beat;
    let backlit=leaf+pigment*lit;
    let tissue=(midrib+0.67*vein)*(0.31+0.49*hat+0.31*light);
    let lip=1.-smoothstep(0.011,0.027,abs(edge));
    let glow=cream*pin(edge,0.003+0.23*aa)*(0.41+0.57*hat)*lip;
    var g=mix(backlit+cream*tissue,c,smoothstep(-aa,aa,edge))+glow;
    if id>0.531 && abs(u-0.41)<0.129 && abs(x)<0.191 {
        let rider=vec2f(x,v.y-0.41*l);
        let little=vec2f(-rider.y,rider.x)/0.27;
        g=attaWorker(little,s.wheel.y*0.5,vec2f(0.139,0.119),aa/0.27,hat,g);
    }
    return g;
}

@fragment fn atta(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,207u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let aa=fieldPixel();
    let y=p.y-attaStem(p.x);
    let pan=tanh(p.x);
    let hit=front(0u,vec4f(0.41*abs(p.x)),0.29,0.419,pan);
    let strike=front(2u,vec4f(0.51*abs(y)),0.23,0.31,pan);
    let hat=front(4u,vec4f(0.37*abs(y-0.89)),0.21,0.27,pan);
    let amber=vec3f(1.57,0.67,0.041);
    let green=vec3f(0.123,0.51,0.019);
    let dark=vec3f(0.003,0.017,0.021);
    var c=attaCanopy(p,t,0.47*hat+0.27*hit);
    let bark=weaveCloud(vec2f(p.x*17.71,y*131.31));
    let vein=abs(y+0.061)-0.061-0.011*bark;
    let moss=dark+green*sq(bark)*pin(y,0.041)*(0.31+0.31*hit);
    c=mix(moss,c,smoothstep(-aa,aa,vein));
    c+=amber*pin(vein,0.004)*(0.11+0.47*strike)*bark;
    let advance=0.25*s.wheel.y;
    let r=p.x/1.13-advance+0.5;
    let id=seedAt(vec2f((floor(r)+128.)%8.,edition(212.)));
    let walk=advance*7.+id;
    let bob=0.013*sin(2.*TAU*walk);
    let head=vec2f(0.133+0.017*id,0.111+bob+id*0.017);
    let local=vec2f((fract(r)-0.5)*1.13,y);
    let size=0.79+0.31*id;
    let slope=0.53-0.31*id+0.041*sin(TAU*walk)+0.051*s.pose.x;
    let leaf=turn(local-head-vec2f(0.091,0.007),-slope);
    if y>0.031 && y<1.31 && abs(leaf.x)<0.331 {
        c=attaBlade(leaf,size,id,aa,hit,hat,c);
    }
    if y> -0.033 && y<0.369 && abs(local.x)<0.391 {
        c=attaWorker(local,walk,head,aa,0.29*strike+0.37*hat,c);
    }
    c+=amber*dust(13.31*p+vec2f(0.091*t,0.39*t),t)*(0.23+hat);
    return expose(q,c);
}
