// A floating market from directly overhead. The boats carrying
// baskets downstream pass empty hulls paddling back against the flow.
fn flotillaHeading()->f32 {
    return -0.43+0.17*cos(0.19*s.orbit.x+0.69*edition(208.));
}
fn flotillaFold(x:f32,z:f32,note:f32)->Fold {
    let y=x*1.47;
    let swell=0.23*sin(3.11*y-0.73*s.orbit.x);
    let u=0.33+swell+0.19*note+0.71*z;
    let p=turn(vec2f(u,y),flotillaHeading());
    return Fold(p,0.57-0.29*z,2.93*x+1.73*z);
}
fn flotillaOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let y=3.29*(u-0.5);
    let x=-0.41-0.21*k+0.13*note+0.13*sin(2.71*y+0.71*s.orbit.x)+scatter;
    return turn(vec2f(x,y),flotillaHeading());
}

fn flotillaBasket(p:vec2f,shade:vec3f,id:f32,lit:f32,aa:f32,deck:vec3f)->vec3f {
    let ink=vec3f(0.017,0.007,0.031);
    let wood=vec3f(0.51,0.19,0.017);
    let cane=vec3f(1.71,0.87,0.191);
    let r=length(p);
    let a=atan2(p.y,p.x);
    let straw=0.41+0.31*cos(21.*a)+0.21*cos(419.*r);
    let braid=wood+0.13*cane*straw;
    let outside=r-0.079;
    let inside=r-0.061;
    let n=5.+floor(3.*id);
    let wedge=TAU*(fract(a*n/TAU)-0.5)/n;
    let ring=vec2f(r*cos(wedge),r*sin(wedge));
    let ball=ring-vec2f(0.041,0.);
    let fruit=select(ball,p,r<0.021);
    let lobes=cos(5.*atan2(fruit.y,fruit.x))*smoothstep(0.31,0.79,id);
    let d=length(fruit)-0.019+0.004*lobes;
    let skin=pin(length(fruit+vec2f(0.007,0.009)),0.009);
    let daub=shade*(0.17+0.73*skin+0.47*lit)+cane*pin(length(fruit),0.006)*id;
    let bunch=mix(daub,ink,smoothstep(-aa,aa,d));
    let basket=mix(bunch,braid,smoothstep(-aa,aa,inside));
    return mix(basket,deck,smoothstep(-aa,aa,outside))+cane*pin(outside,0.003)*straw;
}

fn flotillaCanoe(p:vec2f,id:f32,phase:f32,cargo:bool,lit:vec3f,aa:f32,water:vec3f)->vec3f {
    let ink=vec3f(0.013,0.009,0.031);
    let teak=vec3f(0.33,0.057,0.009);
    let wood=vec3f(0.91,0.31,0.033);
    let red=vec3f(1.37,0.039,0.017);
    let gold=vec3f(1.67,0.77,0.047);
    let lime=vec3f(0.37,0.91,0.013);
    let jade=vec3f(0.017,0.61,0.51);
    let white=vec3f(1.71,1.39,1.031);
    let grain=weaveCloud(vec2f(113.71*p.x,13.31*p.y));
    let bow=p.y-0.031;
    let hull=max(abs(p.x)-0.137+0.57*sq(bow),abs(bow)-0.491);
    let beam=pin(fract(p.y*11.31)-0.5,0.093);
    let caulk=pin(fract(p.x*31.31)-0.5,0.053);
    let veneer=ink+teak*sq(grain)*(1.-caulk)+wood*sq(grain)*beam;
    let trim=pin(hull+0.013,0.005);
    let pennant=select(red,jade,id>0.57);
    let gunwale=mix(wood,0.31*jade,smoothstep(0.47,0.79,id));
    var deck=veneer+gunwale*trim+gold*pin(hull,0.003)*grain;
    let sash=pin(abs(p.y-0.041)-0.359,0.023);
    deck+=pennant*(sash+0.41*pin(hull+0.021,0.004));
    if cargo {
        let z=(p.y+0.137)*5.97;
        let row=floor(z);
        let token=fract(id*13.7+row*0.317);
        let v=vec2f(p.x+0.021*cos(2.37*row+id*11.),(fract(z)-0.5)/5.97);
        let shade=select(mix(lime,gold,lit.x),mix(red,gold,lit.y),token<0.49);
        if row>=0. && row<=2. {
            deck=flotillaBasket(v,shade,token,lit.z,aa,deck);
        }
    }else {
        let plank=max(abs(p.x)-0.117,abs(abs(p.y-0.017)-0.093)-0.019);
        deck=mix(wood*sq(grain),deck,smoothstep(-aa,aa,plank));
        let pot=length(p-vec2f(0.,0.239));
        let shade=pennant*(0.31+0.27*sin(157.*p.x));
        deck=mix(shade,deck,smoothstep(0.057-aa,0.057+aa,pot));
        deck+=gold*pin(pot-0.061,0.004)+white*pin(pot,0.017)*(0.41+lit.z);
    }
    let stern=p-vec2f(0.,-0.211);
    let lean=0.013*sin(phase-0.31);
    let r=length(stern-vec2f(0.,lean));
    let a=atan2(stern.y-lean,stern.x);
    let shirt=oval(stern,vec2f(0.113,0.067));
    let shade=0.47+0.41*cos(a-1.13)+0.091*sin(19.*a);
    let hat=mix(teak,gold,shade)*(0.71+0.37*grain+0.11*sin(451.*r));
    let tunic=mix(jade,red,smoothstep(0.23,0.91,id));
    deck=mix(tunic*(0.31+grain),deck,smoothstep(-aa,aa,shirt));
    let shadow=1.-0.81*pin(hull,0.037);
    var c=mix(deck,water*shadow,smoothstep(-aa,aa,hull));
    let hinge=vec2f(0.093,-0.171);
    let paddle=turn(p-hinge,0.79*sin(phase));
    let grip=hinge+turn(vec2f(0.071,0.),-0.79*sin(phase));
    let arm=taperedStroke(stern,vec2f(0.051,0.),grip+vec2f(0.,0.211),0.039,0.017);
    c=mix(tunic*(0.37+grain),c,smoothstep(-aa,aa,arm));
    let shaft=max(abs(paddle.y)-0.006,abs(paddle.x-0.051)-0.171);
    let blade=oval(paddle-vec2f(0.163,0.),vec2f(0.049,0.023));
    let oar=min(shaft,blade);
    c=mix(wood*grain,c,smoothstep(-aa,aa,oar))+gold*pin(oar,0.003)*grain;
    c+=white*pin(blade,0.009)*lit.y*sq(satur(cos(phase)));
    c+=wood*pin(length(p-grip),0.017);
    c=mix(hat,c,smoothstep(0.071-aa,0.071+aa,r));
    c+=gold*pin(r-0.069,0.004)*(0.29+lit.z)+white*pin(r,0.007)*0.37;
    return c;
}

@fragment fn flotilla(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,203u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=turn(q.p,-flotillaHeading());
    let pan=tanh(q.p.x);
    let aa=fieldPixel();
    let ink=vec3f(0.007,0.011,0.027);
    let teal=vec3f(0.013,0.29,0.23);
    let blue=vec3f(0.043,0.073,0.33);
    let saffron=vec3f(1.53,0.53,0.013);
    let green=vec3f(0.213,0.71,0.037);
    let cream=vec3f(1.51,1.39,0.73);
    let lane=p.x*1.413+0.5;
    let row=floor(lane);
    let downstream=fract(row*0.5)<0.5;
    let hand=select(-1.,1.,downstream);
    let choice=seedAt(vec2f(row,edition(208.)));
    let speed=0.169+0.137*choice+0.067*hand;
    let u=p.y*0.757*hand+choice*9.71-speed*t;
    let id=seedAt(vec2f(row,floor(u)));
    let phase=TAU*s.wheel.y/2.+31.*id;
    let lean=0.073*sin(1.31*t+37.*id)+0.031*sin(phase);
    let dx=(fract(lane)-0.5)/1.413+0.041*sin(0.53*t+13.*id);
    let dy=(fract(u)-0.5)/0.757;
    let right=select(-1.,1.,id>0.47);
    let size=0.79+0.24*fract(id*43.71);
    let local=turn(vec2f(dx*right,dy),lean)/size;
    let splash=front(0u,vec4f(0.39*abs(p.x)),0.27,0.41,pan);
    let dip=front(2u,vec4f(0.47*abs(local.y)),0.31,0.37,pan);
    let glint=front(4u,vec4f(0.39*abs(q.p.y)),0.23,0.33,pan);
    let note=height(127.*id,0);
    let light=vec3f(note,splash+dip,glint+0.23*note);
    let air=weaveCloud(3.71*p-vec2f(0.,0.231*t));
    let ripples=weaveCloud(p*vec2f(27.71,11.39)+2.31*air-vec2f(0.,0.47*t));
    let water=weaveCloud(p*vec2f(73.71,29.13)+ripples);
    let beam=pin(sin(p.x*11.+3.*ripples),0.27);
    let fog=mix(blue,teal,air)*sq(ripples+0.29);
    var c=ink+fog+cream*beam*sq(water)*0.091;
    let spark=dust(13.31*p+vec2f(0.039*t,0.379*t),t);
    c+=cream*spark*(0.47+glint);
    if id>0.079 || row==0. {
        let y=local.y;
        let x=abs(local.x);
        let w=pow(satur(0.57-y),0.53);
        let fade=(1.-smoothstep(0.49,0.631,abs(dy)))*(1.-smoothstep(0.241,0.31,abs(dx)));
        let edge=x-0.243*w-0.057*(water-0.5);
        let lip=pin(edge,0.013)+0.53*pin(edge-0.053,0.009);
        let wave=pin(sin(51.31*y+11.*t+0.31*water),0.53);
        let eddy=pin(edge,0.119)*wave*w;
        c+=cream*(lip+eddy)*sq(ripples)*(0.73+dip)*fade;
        let stroke=length(local-vec2f(0.231,-0.171));
        let ripple=pin(stroke-0.21*fract(phase/TAU),0.007);
        c+=saffron*sq(sin(0.5*phase))*ripple*fade*(0.31+splash);
        c=flotillaCanoe(local,id,phase,downstream,light,aa/size,c);
    }else {
        let pad=local-vec2f(0.039,0.037);
        let r=length(pad);
        let a=atan2(pad.y,pad.x);
        let leaf=max(r-0.113,0.11*(0.31-abs(a)));
        let bright=pin(sin(9.*a),0.19);
        c=mix(green*sq(air)*(0.61+bright),c,smoothstep(-aa,aa,leaf));
        c+=cream*pin(leaf,0.003)*air*(0.37+glint);
    }
    return expose(q,c);
}
