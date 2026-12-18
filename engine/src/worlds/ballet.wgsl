// Arabesque • painted limbs and native-resolution fabric share a waist
// and shoulder frame. One foot is planted. The other marks the bar. The
// audible voice lifts the arms and gaze. The spectrum is the entire skirt.
struct Solo {
    hip:vec2f, waist:vec2f, shoulder:vec2f, head:vec2f, foot:vec2f,
    spine:f32, look:f32, swirl:f32, rise:f32, sway:f32, reach:f32,
    support:vec2f, ankle:vec2f
}
struct Sleeve { top:vec2f, elbow:vec2f, wrist:vec2f, palm:vec2f, tip:vec2f }
fn plie()->Solo{
    let t=s.orbit.x;
    let turnBar=TAU*fract(s.wheel.z/4.)+1.171*edition(40.);
    let bar=TAU*fract(s.wheel.z/2.);
    let impulse=0.079*s.pose.y+0.047*s.tone.w;
    let sway=0.71*sin(bar)+0.17*sin(0.57*t)+0.17*s.pose.x;
    let foot=vec2f(0.027,-0.831);
    // Solve the two equal leg lengths from the anchored pointe. The
    // pelvis cannot drift away from the ankle on a large downbeat.
    let ankle=foot+vec2f(-0.029,0.113);
    let outward=-0.191*sway-0.027;
    let flex=clamp(0.27-0.209*cos(2.*bar)-0.31*impulse-0.071*s.poise.z,0.023,0.581);
    let support=ankle+turn(vec2f(0.,0.342),outward-flex);
    let hip=support+turn(vec2f(0.,0.342),outward+flex)-vec2f(0.033,0.);
    let back=0.229*cos(turnBar)+0.193*sway-0.049+s.melody.x*0.123;
    let leanAngle=back+0.097*sin(0.389*t);
    let waist=hip+turn(vec2f(0.,0.091),back);
    let shoulders=waist+turn(vec2f(0.,0.269),leanAngle);
    let lift=0.63*s.poise.z+0.27*s.lead.z+0.43*s.melody.x;
    let look=0.037+0.431*lift+0.131*sin(2.*bar+0.71)+leanAngle*0.71;
    let head=shoulders+turn(vec2f(0.011,0.171),0.53*look+0.47*leanAngle);
    let spin=TAU*fract(s.wheel.y/12.)+0.173*t;
    let rise=0.57*s.pose.w+0.37*s.chapter.w+0.139*sin(bar+1.);
    return Solo(hip,waist,shoulders,head,foot,leanAngle,look,spin,rise,sway,lift,support,ankle);
}
fn dancerArm(b:Solo,side:f32)->Sleeve{
    let t=s.orbit.x;
    let phase=TAU*fract(s.wheel.z/4.)+0.77*side;
    let wave=sin(phase)+0.39*sin(2.*phase+0.391*t);
    let reach=side*(0.384*b.sway+0.137*s.stereo.x);
    let high=clamp(-0.097+0.701*wave+0.679*b.reach+reach,-1.071,1.297);
    let elbow=0.243+0.164*cos(phase-0.391)+0.143*s.poise.y;
    let base=b.shoulder+turn(vec2f(0.121*side,-0.013),b.spine);
    let x=base+turn(vec2f(side*0.241,0.),b.spine*0.731+(high-elbow)*side);
    let y=x+turn(vec2f(side*0.221,0.),b.spine*0.731+(high+0.871*elbow)*side);
    let hand=b.spine*0.731+side*(high+0.211*elbow+0.349*sin(phase+0.473));
    let tip=y+turn(vec2f(side*0.061,0.),hand);
    let end=tip+turn(vec2f(side*0.071,0.),hand+side*(0.313+0.271*s.poise.z));
    return Sleeve(base,x,y,tip,end);
}
fn ballGown(x:f32,z:f32,note:f32,info:vec4f)->Surface{
    let t=s.orbit.x;
    let b=plie();
    // The final row can round slightly past 1 on Vulkan. A negative base
    // in pow(h,1.79) would poison even the zero-weight side of a transition.
    let h=max(0.,1.-z);
    let a=PI*x;
    let spin=b.swirl+0.321*b.sway;
    let cloth=a+spin-0.617*h+0.161*sin(2.731*z+t*0.491);
    let trail=a+1.47*z;
    let bow=0.097*sin(4.*trail+0.39*t)+0.037*cos(12.*trail+0.41*t);
    let lift=0.11*cos(3.*cloth+1.337*z-0.91*t)+0.051*sin(9.*trail+4.414*z+0.171*t);
    let swell=0.217*note+0.131*info.w;
    let twist=0.61*b.spine+0.129*s.pose.z;
    let skirt=0.837+bow+0.171*b.rise+0.439*note+0.071*info.w;
    let radius=0.069+0.117*h+skirt*pow(h,1.79);
    let p=vec2f(cos(cloth),sin(cloth))*radius;
    let billow=0.097*cos(cloth-0.67*t)+lift+0.101*b.rise+0.471*swell;
    let y=h*(-0.501+billow)+0.149*p.y;
    let align=turn(vec2f(p.x,y),twist);
    let perspective=3.17/(3.17-p.y);
    let point=b.waist+align*perspective;
    let front=smoothstep(-0.81,0.619,p.y);
    let ink=0.51+0.479*cos(5.*a+2.31*z-t*0.439+1.719*cos(trail));
    let dye=mix(vec3f(0.021,0.131,1.119),vec3f(0.011,1.19,0.917),ink);
    let silk=mix(vec3f(0.473,0.011,1.371),vec3f(1.37,0.019,0.371),ink);
    let fold=mix(silk,dye,0.5+0.489*cos(2.*cloth+4.793*z+0.137*t));
    let amber=vec3f(1.83,0.697,0.137);
    let sun=satur(0.127*s.melody.z+0.191*info.z+0.369*note+0.051*ink);
    let color=mix(fold,amber,sun);
    let shine=(0.333+0.137*ink+0.237*note+0.183*front)*(0.611+0.389*h);
    return Surface(vec3f(point,p.y),7.*a+3.*z+ink,color,shine);
}
fn tulle(uv:vec2f,foot:vec2f)->Inlay{
    let a=PI*uv.x;
    let h=uv.y;
    let t=s.orbit.x;
    let petal=13.*a+4.19*h+0.57*sin(4.*a+5.37*h+t*0.133);
    let shuttle=cos(petal)+0.63*cos(21.*h+3.61*cos(petal));
    let stem=sin(petal-0.319*t)*sin(17.*h-1.71*sin(petal));
    let braid=0.047*cos(2.*petal)+h;
    let pw=41.*foot.x+21.*foot.y;
    let gold=thread(braid-0.077,0.006,foot.y+0.013*pw);
    let petalEdge=thread(shuttle-0.311,0.061,2.31*pw);
    let line=thread(stem,0.041,1.39*pw);
    let pearl=thread(stem-0.831,0.091,2.*pw);
    let vein=0.611*line+0.871*gold+0.391*petalEdge;
    return Inlay(0.41+0.917*sq(stem),vein,0.611*pearl+0.311*gold,0.5+0.5*cos(petal));
}
fn balletOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let b=plie();
    let t=s.orbit.x;
    let a=TAU*u;
    let r=0.71+0.34*k+0.067*sin(7.*a+5.*k-0.27*t)+0.37*note;
    return b.shoulder*0.41+vec2f(1.291*cos(a),sin(a))*(r+scatter);
}
// Fine drops issue from each hand, carried on the two sides of the mix.
// The tip tangent belongs to the pose, so both streamers stay attached.
fn dancerDust(v:u32,id:u32)->Gem{
    let solo=plie();
    let side=select(-1.,1.,id%2u==0u);
    let arm=dancerArm(solo,side);
    let t=s.orbit.x;
    let a=random(id+31u);
    let b=random(id+93u);
    let c=random(id+1571u);
    let d=random(id+2345u);
    let e=random(id+77921u);
    let u=fract(a+0.197*t+s.wheel.y/16.);
    let tone=127.*(0.137+0.819*u);
    let band=sampleDetail(tone,0);
    let power=satur((0.417*height(tone,0)+0.583*band.w)*(1.+side*(band.x*2.-1.)));
    let carry=1.-u;
    let arc=0.43*sin(0.411*t+0.87*side)+0.17*solo.sway;
    let dir=5.7*(arm.tip-arm.palm);
    let join=arm.tip+dir;
    let high=vec2f(side*(1.163+0.159*arc),0.673+0.157*arc);
    let edge=vec2f(side*(1.569+0.287*arc),0.017+0.417*arc);
    let down=vec2f(side*(0.921+0.131*arc),-0.547+0.191*arc);
    let p=bezierTrail(arm.tip,join+vec2f(0.091*side,0.),mix(high,edge,0.291),down,u);
    let w=0.073+0.21*pow(b,6.)+0.031*power;
    let flow=TAU*b+13.39*u-0.831*t;
    let radius=smoothstep(0.,0.337,u)*w;
    let z=sin(flow);
    let orbit=radius*vec2f(side*(cos(flow)+0.479),0.49*z+0.47);
    let grain=(0.007+0.071*pow(c,11.))*vec2f(cos(TAU*e),sin(TAU*e));
    let loc=p+orbit+grain;
    let tint=select(vec3f(0.013,0.653,1.479),vec3f(1.39,0.067,0.207),side>0.);
    let amber=vec3f(1.711,0.79,0.183);
    let hot=pow(d,19.);
    let color=mix(tint,amber,0.21+0.31*hot+0.21*z);
    let light=0.41+0.37*s.melody.z+0.39*power+0.21*band.z;
    let dim=(0.127+0.337*hot+0.051*z)*light;
    let fade=smoothstep(0.,0.059,u)*smoothstep(0.,0.591,carry);
    let size=1.697+1.63*hot+0.31*c;
    return cloudLight(v,vec3f(loc,z),color,size,dim*fade*worldWeight(40.));
}
fn velvetSleeve(p:vec2f,h:Sleeve)->f32{
    let a=taperedStroke(p,h.top,h.elbow,0.042,0.023);
    let fore=mix(h.elbow,h.wrist,0.241);
    let c=min(taperedStroke(p,h.elbow,fore,0.023,0.028),taperedStroke(p,fore,h.wrist,0.028,0.013));
    let d=taperedStroke(p,h.wrist,h.palm,0.014,0.019);
    let f=taperedStroke(p,h.palm,h.tip,0.013,0.004);
    let end=h.palm+turn(h.tip-h.palm,0.319)*0.81;
    let g=taperedStroke(p,h.palm,end,0.009,0.003);
    let fingers=roundJoin(f,g,0.006);
    return roundJoin(roundJoin(a,c,0.013),roundJoin(d,fingers,0.007),0.01);
}
fn balletLeg(p:vec2f,hip:vec2f,knee:vec2f,ankle:vec2f,toe:vec2f)->f32{
    let upper=taperedStroke(p,hip,knee,0.067,0.031);
    let lower=taperedStroke(p,knee,ankle,0.031,0.017);
    let calf=taperedStroke(p,mix(knee,ankle,0.271),ankle,0.037,0.017);
    let flat=taperedStroke(p,ankle,toe,0.02,0.011);
    let sock=roundJoin(lower,calf,0.011);
    return roundJoin(roundJoin(upper,sock,0.019),flat,0.011);
}
fn danseuse(p:vec2f,b:Solo,left:Sleeve,right:Sleeve)->f32{
    let t=s.orbit.x;
    let feet=b.foot;
    let thigh=b.hip+vec2f(0.033,0.);
    let support=balletLeg(p,thigh,b.support,b.ankle,feet);
    let drive=TAU*fract(s.wheel.z/2.);
    let legAngle=0.851+0.331*cos(drive)+0.161*b.sway+0.319*b.rise;
    let bend=0.419+0.317*sin(drive-1.93);
    let leg=b.hip-vec2f(0.049,0.);
    let back=leg+turn(vec2f(0.,-0.341),-legAngle);
    let calf=back+turn(vec2f(0.,-0.337),-legAngle-bend-0.071*sin(0.637*t));
    let toe=calf+turn(vec2f(0.,-0.119),-legAngle-bend+0.061);
    let foot=balletLeg(p,leg,back,calf,toe);
    let hips=oval(p-b.hip,vec2f(0.12,0.117));
    let legs=roundJoin(min(support,foot),hips,0.031);
    let trunk=taperedStroke(p,b.hip,b.waist,0.096,0.071);
    let chest=taperedStroke(p,b.waist,b.shoulder,0.069,0.114);
    let collar=taperedStroke(p,left.top,right.top,0.041,0.041);
    let neck=taperedStroke(p,b.shoulder,b.head,0.051,0.031);
    let upper=roundJoin(roundJoin(trunk,chest,0.023),collar,0.017);
    let bodice=roundJoin(roundJoin(legs,upper,0.031),neck,0.029);
    let arms=min(velvetSleeve(p,left),velvetSleeve(p,right));
    let v=turn(p-b.head,-b.look);
    let skull=oval(v,vec2f(0.083,0.101));
    let chin=oval(v-vec2f(0.037,-0.049),vec2f(0.041,0.049));
    let nose=taperedStroke(v,vec2f(0.057,0.009),vec2f(0.097,-0.017),0.021,0.0047);
    let bun=length(v-vec2f(-0.071,0.067))-0.051;
    let crown=roundJoin(roundJoin(skull,chin,0.021),nose,0.011);
    let head=roundJoin(crown,bun,0.009);
    return roundJoin(roundJoin(bodice,arms,0.027),head,0.013);
}
fn balletSky(p:vec2f,b:Solo,t:f32)->vec3f{
    let ray=p-vec2f(0.,1.371);
    let beam=abs(ray.x+0.179*b.sway*ray.y);
    let cloud=weaveCloud(p*3.19+vec2f(t*0.07,0.113*t));
    let pillar=pin(beam,abs(ray.y)*0.331+0.071);
    let sun=p-b.shoulder*0.693;
    let r=length(sun);
    let ring=pin(r-0.631,0.006)+0.47*pin(r-0.667,0.0037);
    let a=atan2(sun.y,sun.x);
    let fringe=0.5+0.5*sin(51.*a+t*0.231);
    let halo=pin(r-0.51,0.37);
    let pink=vec3f(1.37,0.037,0.231);
    let blue=vec3f(0.023,0.341,1.17);
    let gold=vec3f(1.331,0.731,0.239);
    let light=mix(blue,pink,0.5+0.451*sin(2.71*p.x+t*0.331));
    let base=light*(0.013+pillar*0.063+0.187*halo*cloud);
    let rose=gold*(0.471*ring+0.039*fringe*halo);
    let sparkle=dust(14.31*p-vec2f(0.,t*0.391),t);
    let air=gold*(0.931*sparkle+0.079*pillar*cloud);
    let shadow=pin(p.y-b.foot.y,0.017)*pin(p.x,0.791);
    let star=p-b.foot;
    let stage=gold*0.281*shadow+light*0.939*pin(length(star),0.061);
    return base+rose+air+stage;
}
@fragment fn ballet(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,35u);
    if q.gain<=0.{return vec4f(0.);}
    let t=s.orbit.x;
    let b=plie();
    let p=q.p;
    let left=dancerArm(b,-1.);
    let right=dancerArm(b,1.);
    let gold=vec3f(1.639,0.739,0.147);
    let ruby=vec3f(1.271,0.013,0.157);
    let aqua=vec3f(0.021,0.831,1.271);
    let d=danseuse(p,b,left,right);
    let star=p-b.shoulder;
    let r=length(star);
    let angle=atan2(star.y,star.x);
    let pattern=cos(19.*r+0.43*t+1.781*sin(4.*angle));
    let line=pin(pattern-0.391,0.073);
    let glints=dust(p*27.61-t*0.143,t);
    let edge=pin(d,0.0041);
    let glow=pin(d,0.023);
    let near=0.5+0.5*cos(7.*p.x+1.97*p.y-0.61*t);
    let glare=0.39+0.61*near;
    let flare=mix(ruby,aqua,near);
    let neck=length(star-vec2f(0.,-0.073));
    let clasp=gold*pin(neck,0.019)*(0.817+0.39*s.lead.z);
    let v=turn(p-b.head,-b.look);
    let earring=pin(length(v-vec2f(-0.031,-0.043)),0.009);
    let scarf=pin(v.y-0.041+0.283*v.x+0.019*sin(31.*v.x),0.003)*pin(length(v),0.097);
    let stripe=smoothstep(0.11,0.21,r);
    let jewelry=gold*(0.173*line*stripe+glints+0.051*glow+0.37*scarf+1.37*earring)+clasp;
    let dress=flare*(0.079+0.064*pattern+0.087*glow);
    let alpha=1.-smoothstep(-0.003,0.003,d);
    let fill=mix(balletSky(p,b,t),dress+jewelry,alpha);
    let rim=gold*edge*(0.249+0.441*glare)+flare*glow*(0.123+0.167*glare);
    let fingering=mix(vec3f(0.),aqua,pin(length(p-left.tip),0.021));
    let touch=gold*pin(length(p-right.tip),0.021);
    return expose(q,fill+rim+(fingering+touch)*(0.47+0.69*s.melody.z));
}
