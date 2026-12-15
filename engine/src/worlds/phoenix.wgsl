// Firebird • a single wing surface for each channel. The outer quills
// read the live spectrum. Moving inward to the shoulder crosses older
// notes in order. Contour and colour both follow the sound.
struct Ash { offset:vec2f, head:vec2f, sweep:f32, tilt:f32, surge:f32, breath:f32, size:f32 }
fn risingBird()->Ash{
    let t=s.orbit.x;
    let phase=TAU*fract(s.wheel.z/2.);
    let wind=0.371*sin(0.331*t)+0.17*s.pose.z;
    let flap=0.619*sin(phase)+0.261*sin(2.*phase+0.137*t);
    let cant=0.119*cos(0.291*t)+0.047*s.pose.x;
    let reach=0.39*s.poise.z+0.173*s.melody.x+0.237*s.chapter.w;
    let lift=0.097*flap+0.073*s.poise.y+0.057*s.chapter.w;
    let point=vec2f(0.119*sin(t*0.33)+0.063*s.stereo.x,0.011+lift);
    let head=vec2f(0.037*s.poise.x+0.143+0.036*wind,0.321+0.119*reach);
    let spread=0.937+0.091*s.pose.w;
    return Ash(point,head,flap+wind,cant,reach,s.lead.z,spread);
}
fn greatWing(h:Ash,u:f32,side:f32,z:f32,note:f32)->vec3f{
    let t=s.orbit.x;
    let f=1.-z;
    let k=PI*u;
    let hue=0.61*cos(1.47*t+5.*u)-0.37*sin(11.*u-t*0.31);
    let bin=15.*u+0.291*sin(4.*k);
    let quill=cos(TAU*bin);
    let gap=pow(0.5-0.49*quill,4.);
    let fringe=0.041*quill-0.059*gap;
    let offset=0.159*h.sweep+0.071*h.surge+0.043*s.poise.y;
    let pulse=(0.071+0.139*u)*h.sweep+0.061*s.pose.y;
    let wingbone=vec2f(0.031+0.841*u,0.047+0.371*u+0.031*sin(PI*2.*u)+pulse);
    let tip=vec2f(0.251+1.171*u+0.119*fringe+0.291*note,
                  -0.521+1.291*pow(u,1.571)+offset+0.139*h.surge+0.071*hue);
    let area=mix(wingbone,tip,f);
    let relief=sin(PI*f);
    let wind=0.139*relief*sin(k+0.917*t)*smoothstep(0.017,0.31,u);
    let lift=0.239*note+fringe*f+0.319*relief*(u-0.29)+0.109*gap*(1.-f);
    let curl=0.131*sin(1.83*k+1.317*z+t*0.731);
    let hinge=-0.149+0.179*h.sweep+0.059*s.poise.z;
    let along=vec2f(area.x+wind,area.y+curl*f-lift*sq(f));
    let p=turn(along,hinge);
    let zed=0.319*relief+0.031*quill+0.131*sin(1.7*k+0.789*t)*side;
    let point=vec2f(p.x*side,p.y)*(h.size*3.27/(3.27-zed));
    return vec3f(h.offset+turn(point,h.tilt),zed);
}
fn phoenixWing(x:f32,z:f32,note:f32,info:vec4f)->Surface{
    let h=risingBird();
    let t=s.orbit.x;
    let u=abs(x);
    let side=select(-1.,1.,x>=0.);
    let point=greatWing(h,u,side,z,note);
    let fire=vec3f(1.711,0.067,0.009);
    let gold=vec3f(1.891,0.731,0.073);
    let sky=vec3f(0.011,0.927,1.831);
    let ruby=vec3f(1.291,0.019,0.367);
    let blue=0.5+0.471*cos(5.711*u+2.193*z+0.319*t+0.217*side);
    let pitch=0.5+0.49*sin(16.39*u-0.71*t-1.47*z);
    let warmth=0.281+0.52*note+0.236*info.z-0.274*blue+0.17*z;
    let dye=mix(ruby,sky,blue*0.89);
    let lacquer=mix(fire,gold,pitch);
    let color=mix(dye,lacquer,satur(warmth+0.139*info.w));
    let key=smoothstep(0.013,0.037,u);
    let strength=(0.416+0.219*pitch+0.14*blue+0.317*note+0.291*z)*key;
    return Surface(point,8.279*u+4.143*z+blue,color,strength);
}
fn phoenixPlumes(uv:vec2f,foot:vec2f)->Inlay{
    let u=abs(uv.x);
    let z=uv.y;
    let t=s.orbit.x;
    let phase=15.*u+0.291*sin(4.*PI*u)+0.183*sin(2.737*z+3.1*u+0.37*t);
    let d=fract(phase+0.5)-0.5;
    let barb=0.5+0.49*cos(TAU*phase);
    let px=18.7*foot.x+1.1*foot.y;
    let shaft=thread(d,0.037,px);
    let side=thread(abs(d)-0.379,0.023,px);
    let brooch=length(vec2f(d,(z-0.173)*2.1));
    let rim=thread(brooch-0.191,0.031,px+2.1*foot.y);
    let vane=sin(79.31*z+13.*abs(d)-2.31*sin(3.11*z+7.11*u));
    let split=thread(vane,0.179,79.3*foot.y+13.*px);
    let star=thread(brooch-0.081,0.037,px+2.1*foot.y);
    let needle=pin(d,0.317);
    let edge=(0.671+0.27*split)*needle;
    return Inlay(0.199+edge+0.171*barb,0.63*shaft+0.47*rim+0.27*side+0.19*split,0.71*star+0.317*rim,barb);
}
fn phoenixOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let h=risingBird();
    let a=TAU*u;
    let r=0.571+k*0.53+0.049*note+scatter;
    return h.offset+r*vec2f(cos(a),sin(a));
}
fn cometTail(h:Ash,x:f32,u:f32,t:f32)->vec2f{
    let spread=0.91+0.19*h.sweep;
    let a=0.317*t+3.17*x;
    let root=vec2f(0.071*x,-0.071-0.039*abs(x));
    let stem=vec2f(0.151*x+0.091*sin(a),-0.471);
    let wind=vec2f(0.419*x*spread-0.171*sin(a),-0.713+0.137*h.sweep);
    let tip=vec2f(1.179*x*spread+0.213*sin(a),-0.91+0.51*x*x+0.081*cos(a));
    let p=bezierTrail(root,stem,wind,tip,u);
    return h.offset+turn(p,h.tilt);
}
fn phoenixDust(v:u32,id:u32)->Gem{
    let t=s.orbit.x;
    let h=risingBird();
    let a=random(id+2313u);
    let b=random(id+983u);
    let c=random(id+97217u);
    let d=random(id+5113u);
    let e=random(id+19007u);
    let f=random(id+532931u);
    let wing=id>=32768u;
    let side=select(-1.,1.,id%2u!=0u);
    let x=f32(id%13u)/6.-1.;
    let u=fract(0.179*t+0.0625*s.wheel.y+a);
    let root=select(abs(x),a,wing);
    let power=height(127.*root,0);
    let puff=radialWake(u*0.91);
    let hot=pow(c,9.);
    let bloom=0.031+0.031*power+0.053*puff;
    let curl=TAU*b+13.371*u-0.79*t;
    let spread=(bloom+0.073*hot)*sqrt(f);
    let mist=spread*vec2f(sin(curl),cos(curl));
    let gold=vec3f(1.917,0.639,0.071);
    let flame=vec3f(1.731,0.031,0.041);
    let purple=vec3f(0.261,0.011,1.311);
    let light=mix(flame,gold,satur(0.5+0.37*cos(7.136*x-0.711*t)+0.217*power));
    let tint=mix(light,purple,0.917*sq(0.5+0.49*sin(6.131*u+2.71*x+0.31*t)));
    let size=2.113+2.17*hot+1.11*pow(d,17.);
    let glint=0.711+0.279*sin(0.74*t+TAU*e);
    let bright=0.091+0.113*hot+0.196*power+0.197*puff;
    let pulse=glint*bright*smoothstep(0.,0.117,u)*(1.-smoothstep(0.731,1.,u))*worldWeight(47.);
    if wing {
        let edge=greatWing(h,root,side,0.,0.291*power);
        let leave=0.27*u*vec2f(side,0.611+0.31*d);
        return cloudLight(v,edge+vec3f(mist+leave,0.),tint,size,pulse*0.83);
    }
    let p=cometTail(h,x,u,t)+mist;
    return cloudLight(v,vec3f(p,e),tint,size,pulse);
}
// Split widening streamers carry the tail into the warm fog. The
// midrib tracks the bass, and upper partials ornament the outer tips.
fn fanOfFlame(p:vec2f,h:Ash,t:f32)->vec3f {
    let pt=vec2f(p.x,-p.y-0.179);
    let r=length(pt);
    let swing=0.17*sin(t*0.71-6.*r)+0.083*h.sweep;
    let a=atan2(pt.x,pt.y)+swing;
    let w=smoothstep(0.,0.61,r);
    let n=5.71*a/(0.439+0.89*w);
    let bin=floor(n+0.5);
    let u=n-bin;
    let phi=abs(bin)/6.;
    let note=height(127.*satur(phi),0);
    let end=0.631+0.131*cos(2.31*bin-0.711*t)+0.14*note+0.13*h.surge;
    let z=r/end;
    let cover=smoothstep(0.043,0.341,r)*(1.-smoothstep(0.83,1.04,z));
    let bond=length(vec2f(u*1.84,(z-0.83)*7.41));
    let pearl=pin(bond-0.518,0.073)+0.511*pin(bond-0.283,0.071);
    let shaft=pin(u,0.041)*(1.-smoothstep(0.64,0.77,z));
    let twine=sin(71.*z-14.*abs(u)+2.17*bin+0.31*t);
    let plumes=pin(u,0.241)*(0.14+0.17*twine);
    let blue=vec3f(0.013,0.57,1.519);
    let gold=vec3f(1.731,0.731,0.019);
    let flare=vec3f(0.93,0.017,0.231);
    let hue=mix(flare,blue,0.47+0.46*cos(3.143*phi-7.13*r+0.21*t));
    let sheen=0.287+0.357*note+0.17*h.surge;
    let light=gold*(0.74*shaft+0.69*pearl)+hue*(0.71*pin(bond,0.253)+plumes);
    return light*cover*sheen*(1.-smoothstep(5.29,6.71,abs(n)));
}
fn fireCrown(p:vec2f,h:Ash,t:f32,bg:vec3f)->vec3f{
    let v=p-h.head;
    let gold=vec3f(1.83,0.717,0.141);
    let ice=vec3f(0.023,0.673,1.631);
    let red=vec3f(1.711,0.017,0.073);
    let glow=pin(length(p-vec2f(-0.019,0.073)),0.164);
    let head=oval(turn(v,0.13),vec2f(0.129,0.092));
    let neck=taperedStroke(p,h.head-vec2f(0.041,0.021),vec2f(-0.051,0.139),0.077,0.097);
    let breast=taperedStroke(p,vec2f(-0.009,0.053),vec2f(0.,-0.331),0.151,0.031);
    let wing=roundJoin(neck,breast,0.097);
    let body=roundJoin(head,wing,0.041);
    let upper=taperedStroke(v,vec2f(0.071,-0.019),vec2f(0.186,-0.045+0.017*h.breath),0.057,0.031);
    let curve=taperedStroke(v,vec2f(0.186,-0.045+0.017*h.breath),vec2f(0.216,-0.119+0.031*h.breath),0.031,0.003);
    let beak=min(upper,curve);
    let nose=taperedStroke(v,vec2f(0.079,-0.061),vec2f(0.179,-0.092),0.027,0.003);
    let bill=min(beak,nose);
    let pos=v-vec2f(0.031,0.007);
    let eye=length(turn(pos,0.27)*vec2f(0.94,1.17));
    let grain=weaveCloud(7.71*p-vec2f(0.,0.139*t));
    let feather=sin(39.*p.y+7.1*cos(p.x*9.31)+1.71*grain);
    let dye=mix(red,gold,0.213+0.191*feather);
    let shawl=vec2f(p.x*(1.+0.93*abs(p.y)),-p.y+0.057*sin(15.*p.x));
    let scales=downFeathers(shawl*vec2f(17.,18.),t,dye,1.09);
    let cheek=sin(45.*p.y-31.*p.x+4.3*cos(13.*p.x+0.211*t));
    let blaze=pin(v.y+0.037+0.29*v.x-0.6*v.x*v.x,0.011)*pin(v.x+0.066,0.104);
    let brow=pin(pos.y-0.031+0.39*pos.x-2.7*pos.x*pos.x,0.007)*pin(pos.x+0.017,0.091);
    let iris=ice*pin(eye-0.016,0.006)+gold*pin(eye-0.028,0.004)+vec3f(1.41)*pin(length(pos-vec2f(0.006,0.007)),0.006);
    let skin=mix(scales,red*(0.071+0.061*cheek)+gold*(0.45*blaze+0.61*brow),smoothstep(0.131,0.339,p.y));
    let fire=skin+dye*(0.037+0.071*grain)+gold*glow*(0.037+0.073*h.surge);
    let plumage=mix(fire,vec3f(0.003,0.001,0.017),1.-smoothstep(0.032,0.041,eye))+iris;
    let outer=gold*pin(body,0.004)*0.73+red*pin(body,0.021)*0.23;
    let base=mix(bg,gold*(0.37+0.41*grain),1.-smoothstep(-0.003,0.003,bill));
    let front=mix(base,plumage,1.-smoothstep(-0.007,0.007,body));
    let crest=v-vec2f(-0.017,0.031);
    let a=atan2(crest.y,-crest.x);
    let r=length(crest);
    let theta=a+1.211*r+0.073*sin(0.47*t+8.*r);
    let ray=pin(sin(17.*theta),0.173)*pin(r-0.223-0.069*cos(7.*theta),0.113);
    let fade=smoothstep(-0.29,0.087,theta)*(1.-smoothstep(1.117,1.69,theta));
    let feathers=mix(gold,red,0.5+0.49*sin(17.*r+1.37*t));
    return front+outer+fade*feathers*ray*(0.61+0.49*h.surge);
}
@fragment fn phoenix(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,42u);
    if q.gain<=0.{return vec4f(0.);}
    let h=risingBird();
    let p=turn(q.p-h.offset,-h.tilt);
    let t=s.orbit.x;
    let cloud=weaveCloud(2.7*p+vec2f(0.,-0.21*t));
    let dustLight=dust(9.17*p+vec2f(0.,-0.71*t),t);
    let r=length(p);
    let a=atan2(p.y,p.x);
    let heat=sin(17.1*r+0.11*t+1.37*cloud);
    let flame=pin(0.711-r+0.149*cloud,0.217);
    let rays=pin(sin(51.*a+7.3*cloud),0.23);
    let ring=pin(r-0.671-0.071*heat,0.006);
    let dome=vec3f(0.137,0.031,0.241)*sq(cloud+0.317);
    let fire=vec3f(0.513,0.069,0.017)*flame*(0.119*rays+0.431*cloud);
    let sun=vec3f(1.491,0.431,0.093)*(0.231*ring+0.711*dustLight);
    return expose(q,fireCrown(p,h,t,dome+fire+sun+fanOfFlame(p,h,t)));
}
