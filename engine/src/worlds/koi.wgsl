// Koi • two different currents around the same centre. The living edge
// splits into two streams. Each side follows its own caudal wave and takes
// a different channel of the stereo performance through its trailing fins.
fn pondAxis()->vec2f {
    let h=0.073*cos(TAU*fract(s.wheel.z/12.));
    return vec2f(1.303-h,0.991+h);
}
fn shoalPhase()->f32 {
    let lap=TAU*fract(s.wheel.z/12.);
    return -lap-0.131*s.orbit.x+0.096*s.pose.x+0.87*edition(19.);
}
fn koiRadius(u:f32,side:f32,t:f32)->f32 {
    let slow=0.051*sin(0.393*t+1.81*side)+0.058*s.tone.x;
    let wave=1.84*side-2.27*t-0.137*s.tone.w;
    let thread=sin(4.79*u+wave)+0.311*cos(9.48*u+wave);
    let echo=0.039*s.pose.z-0.031*side*s.melody.x;
    let amp=0.019+0.103*sq(smoothstep(0.,1.31,u));
    return 0.538+slow+amp*thread+echo+0.041*cos(4.11*u+0.27*t+1.42*side);
}
fn koiEdge(u:f32)->f32{
    let nose=sqrt(max(0.,1.-sq(satur((0.181-u)/0.18))));
    let back=1.-0.81*smoothstep(0.217,0.983,u);
    return 0.176*nose*back*(1.-smoothstep(0.967,1.061,u));
}
fn koiPose(x:f32,h:f32)->vec2f {
    let a=shoalPhase()+1.941*x;
    return vec2f(cos(a),sin(a))*h*pondAxis();
}
fn koiFold(x:f32,z:f32,note:f32)->Fold{
    let t=s.orbit.x;
    let side=sign(x);
    let u=abs(x);
    let q=1.284*u+0.119;
    let arc=q+0.073*z+0.049*z*sin(8.11*q-1.11*t);
    let strum=sin(5.41*arc-2.29*t+1.69*side);
    let expand=0.23+0.77*smoothstep(0.217,0.871,u);
    let flap=0.161*sin(2.4*z+1.728*arc+0.881*strum);
    let fin=0.151+0.176*cos(3.*arc+0.41*t)+0.57*note;
    let caudal=smoothstep(0.833,1.326,q);
    let path=koiRadius(arc,side,t);
    let size=path+0.083*strum*z+flap*z+note*(0.28+0.56*expand)+caudal*fin;
    let bend=0.016+0.091*z+0.867*koiEdge(arc);
    let r=size+0.063*sin(8.*u+0.916*t)*z+bend;
    let fade=smoothstep(0.,0.01,u);
    let pos=koiPose(arc,r)*side*fade;
    let power=0.291+0.446*expand+0.14*caudal;
    return Fold(pos,power*smoothstep(0.013,0.046,u),-0.161+side*2.3+3.*z+2.1*u);
}
fn koiOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let t=s.orbit.x;
    let a=TAU*u;
    let harmonic=0.054*sin(4.*a-0.291*t+0.741*k);
    let h=0.27+0.63*k+0.19*note+0.251*scatter+harmonic;
    return vec2f(cos(a),sin(a))*h*pondAxis();
}
struct KoiSilk { cream:vec3f, ground:vec3f, pearl:vec3f, dark:vec3f }
fn brocade(side:f32,t:f32)->KoiSilk{
    let tone=satur(0.5+0.5*side);
    let sky=0.54+0.31*sin(0.293*t)+0.139*s.climate.x;
    let ivory=vec3f(1.04,0.734,0.452);
    let scarlet=mix(vec3f(0.91,0.007,0.021),vec3f(1.483,0.181,0.009),sky);
    let cold=mix(vec3f(0.044,0.138,1.14),vec3f(0.004,0.51,0.589),sky);
    let scale=mix(cold,scarlet,tone);
    let pearl=mix(vec3f(0.332,1.46,1.316),vec3f(1.963,0.779,0.107),tone);
    let ground=mix(vec3f(0.031,0.048,0.18),vec3f(0.246,0.016,0.043),tone);
    let cream=mix(vec3f(0.421,0.729,0.942),ivory,tone);
    return KoiSilk(cream,scale,pearl,ground);
}
// A curved, double-lobed veil. The same lateral coordinate is retained
// along its entire length so the fine rays can flex without disconnecting.
fn silkFin(h:f32,v:f32,theta:f32,key:f32,note:f32,c:KoiSilk,t:f32,base:vec3f)->vec3f{
    if h< -0.087 || h>1.073 || abs(v)>1.11 {return base;}
    let side=abs(v);
    let beam=0.53+0.47*sin(51.*v+3.41*h+key+0.43*t);
    let fan=0.358+0.639*sq(cos(1.71*side-1.21));
    let end=mix(0.61+0.416*sqrt(max(0.,1.-side*side)),fan,key)-0.089*sq(beam);
    let edge=min(min(end-h,h+0.033),1.-side);
    let ray=57.3*v+7.78*sin(v*2.91+h*1.36-0.67*t)+key;
    let vein=0.5+0.5*sin(ray);
    let damp=smoothstep(0.18,0.622,h+0.35*key);
    let fibre=mix(0.317,0.47*pin(vein-0.74,0.293)+0.47*sq(vein),damp);
    let alpha=smoothstep(-0.027,0.024,edge);
    let border=pin(edge-0.017,0.0147)+0.39*pin(edge-0.064,0.0124);
    let hue=mix(c.cream,c.ground,0.42+0.46*cos(4.11*h+1.781*v+theta));
    let light=0.24+0.91*note+0.16*sin(2.4*v+h);
    let sheet=mix(base,c.dark,0.46)+hue*(0.036+fibre*0.571)*light;
    let flash=(0.118+0.49*note)*border+0.194*sq(beam)*fibre;
    return mix(base,sheet+c.pearl*flash,alpha);
}
fn swimmingFins(u:f32,y:f32,c:KoiSilk,side:f32,t:f32,note:f32,base:vec3f)->vec3f{
    let a=abs(y);
    let tail=(u-0.846)/0.579;
    let air=sin(2.1*t-3.4*tail+1.42*side);
    let wave=0.095*sq(tail)*air;
    let span=0.021+0.319*satur(0.91*tail+0.143*tail*tail);
    let caudal=silkFin(tail,(y+wave)/span,air,1.,note,c,t,base);
    let rear=(u-0.634)/0.313;
    let ankle=0.111+0.086*rear+0.036*sin(t*2.44+side)*rear;
    let vent=(a-ankle)/(0.019+0.068*satur(rear*1.31));
    let pelvis=silkFin(rear,vent,air,0.173,note,c,t,caudal);
    let f=(u-0.213)/0.433;
    let axis=0.137+0.147*sin(satur(f)*1.1)+0.041*f*cos(2.74*t-3.1*f+side);
    let breadth=0.023+0.121*sqrt(satur(f*1.66));
    let veil=(a-axis)/breadth;
    return silkFin(f,veil,0.67*air,0.274,note,c,t,pelvis);
}
fn dragonScales(uv:vec2f,h:f32,t:f32,c:KoiSilk,base:vec3f)->vec3f{
    let row=floor(uv.x);
    let cell=fract(vec2f(uv.x,uv.y+0.5*row));
    let x=cell.x;
    let y=cell.y*2.-1.;
    let r=sqrt(sq(x)+0.861*y*y);
    let rib=0.93-r;
    let shadow=pin(rib+0.087,0.151);
    let curve=pin(rib-0.024,0.059);
    let glint=pin(length(vec2f(x-0.643,y+0.096)),0.194);
    let light=0.58+0.41*cos(3.78*h-0.73*t);
    let scale=base*(0.751-0.34*shadow+0.21*glint);
    let pearl=0.37*curve+0.164*glint;
    return scale+c.pearl*pearl*light;
}
fn koiSkin(u:f32,y:f32,span:f32,side:f32,c:KoiSilk,t:f32,note:f32,base:vec3f)->vec3f{
    let a=abs(y);
    let edge=span-a;
    if edge< -0.017 || u< -0.006 || u>1.064{return base;}
    let v=y/max(span,0.016);
    let arc=asin(clamp(v,-1.,1.));
    let n=sqrt(max(0.,1.-v*v));
    let uv=vec2f(u*17.63+0.382*arc*arc,3.92*arc);
    let shift=vec2f(side*3.71,4.91);
    let grain=weaveCloud(shift+vec2f(6.1*u,4.36*y));
    let spot=sin(14.*u+1.326*arc+7.71*grain+3.17*side);
    let enamel=mix(c.cream,c.ground,smoothstep(-0.171,0.351,spot));
    let night=mix(enamel,c.dark*0.311,smoothstep(0.631,0.814,grain));
    let plated=dragonScales(uv,n,t,c,night);
    let sheen=smoothstep(0.174,0.317,u);
    let main=mix(night,plated,sheen);
    let profile=0.31+0.69*smoothstep(0.,0.14,u);
    let shadow=0.14+0.914*sq(n)*profile*(0.53+0.271*sin(2.61*u-0.41*t)+0.312*note);
    let gloss=pin(v-0.24*sin(4.2*u+0.58*t),0.137)*sq(grain);
    let line=pin(edge,0.0031)*mix(c.cream,c.ground,0.68)*0.618;
    let light=c.cream*(0.13+0.42*note)*gloss;
    var body=main*shadow+light+line;
    // The curving cover of the gill tucks underneath the pectoral fin.
    let gill=u-0.171-0.121*sqrt(max(0.,1.-v*v));
    let jaw=smoothstep(0.041,0.57,abs(v));
    body*=1.-0.671*pin(gill-0.012,0.0091)*jaw;
    body+=c.pearl*pin(gill,0.0037)*jaw*0.269;
    let eye=length(vec2f(1.17*(u-0.113),a-0.115));
    let spark=pin(length(vec2f(1.17*(u-0.108),a-0.121)),0.0021);
    let iris=vec3f(0.003,0.001,0.009)+c.pearl*0.513*pin(eye-0.022,0.0033);
    body=mix(body,iris,1.-smoothstep(0.028,0.032,eye));
    body+=c.cream*spark*1.73;
    let nostril=pin(length(vec2f(u-0.062,a-0.053)),0.0041);
    body*=1.-0.88*nostril;
    return mix(base,body,smoothstep(-0.0026,0.0026,edge));
}
fn koiFish(p:vec2f,theta:f32,side:f32,t:f32,c:KoiSilk,base:vec3f)->vec3f{
    let u=theta/1.941;
    let y=length(p)-koiRadius(u,side,t);
    let span=koiEdge(u);
    let note=height(127.*satur(u*0.671),0);
    let light=pin(y,span+0.047)*smoothstep(-0.038,0.16,u)*(1.-smoothstep(0.894,1.1,u));
    let shadow=base*(1.-0.77*light);
    let silk=swimmingFins(u,y,c,side,t,note,shadow);
    let body=koiSkin(u,y,span,side,c,t,note,silk);
    let curl=0.043*sin(6.31*u-0.46*t);
    let whisker=abs(y)-0.082-0.046*sin(22.41*u+0.387*t)-0.874*u-curl;
    let trail=pin(whisker,0.0023)*(1.-smoothstep(0.049,0.139,abs(u-0.081)));
    let plumes=pin(abs(y)-span-0.011,0.011)*smoothstep(0.231,0.481,u)*(1.-smoothstep(0.676,0.94,u));
    return body+c.pearl*trail*0.429+c.ground*plumes*0.189;
}

fn koiWater(p:vec2f,t:f32,band:f32)->vec3f {
    let r=length(p);
    let a=atan2(p.y,p.x);
    let stir=turn(p,0.981*r-0.144*t);
    let curl=weaveCloud(3.22*stir+vec2f(0.081*t,0.));
    let tide=sin(5.*a-13.*r+0.39*t+3.91*curl);
    let glass=weaveCloud(stir*6.31+vec2f(0.96*curl,0.189*t));
    let lacy=pin(glass-0.441+0.113*tide,0.021);
    let cool=mix(vec3f(0.039,0.037,0.106),vec3f(0.009,0.119,0.234),curl);
    let coil=pin(cos(4.*a+12.46*r+0.49*t+0.77*curl),0.17);
    let water=cool*(0.29+0.47*sq(glass)+0.419*lacy+0.517*coil);
    let bubble=dust(stir*17.+t*0.183,t);
    let hue=mix(vec3f(0.076,0.41,0.739),vec3f(0.73,0.23,0.16),0.5+0.5*cos(a*2.+0.417*t));
    let eddy=pin(tide+0.21,0.137)*pin(r-0.561,0.217);
    return water+0.281*hue*eddy*(0.27+band)+vec3f(0.79,0.94,0.89)*bubble;
}
// A small grouping of lily pads is anchored at the edge of the pond.
// The iris opens with the voice. On later visits it flowers on the other bank.
fn lilyLeaf(p:vec2f,t:f32,base:vec3f)->vec3f{
    let r=length(p);
    if r>1.264{return base;}
    let a=atan2(p.y,p.x);
    let flute=0.013*cos(21.*a+0.33*t)+0.019*cos(7.*a-0.193*t);
    let disc=0.962-0.056*cos(3.*a)+0.037*cos(5.*a)+flute-r;
    let edge=min(disc,abs(p.y+0.029*sin(4.631*r))-0.233*p.x);
    let green=vec3f(0.013,0.293,0.171);
    let gold=vec3f(0.932,0.673,0.109);
    let vein=pin(cos(7.*a+0.947*r+0.411*sin(13.*a)),0.163);
    let cord=pin(cos(26.*a+0.421*sin(7.*a)+0.36*t+6.19*r),0.24);
    let freckle=weaveCloud(p*3.83);
    let cool=mix(vec3f(0.009,0.091,0.102),green*0.817,freckle);
    let back=0.467+0.291*sin(a*2.+0.419*t+3.4*r);
    let pigment=cool*(back+0.32*cord+0.169*vein)+gold*0.096*vein*sq(freckle);
    let rim=gold*0.138*pin(edge,0.0131);
    let drops=dust(p*5.41,t)*vec3f(0.64,1.129,0.61);
    let shade=1.-0.71*(1.-smoothstep(0.79,1.224,r));
    return mix(base*shade,pigment+drops,smoothstep(-0.011,0.011,edge))+rim;
}
fn waterIris(p:vec2f,t:f32,base:vec3f,tint:f32)->vec3f{
    let r=length(p);
    if r>1.37{return base;}
    let a=atan2(p.y,p.x);
    let petals=12.;
    let arc=a*petals/TAU+0.319*t;
    let pink=mix(vec3f(0.971,0.074,0.454),vec3f(0.614,0.103,0.78),tint);
    let pearl=mix(vec3f(0.973,0.451,0.694),vec3f(0.41,0.75,1.111),tint);
    var flower=base+0.29*pink*pin(r-0.461,0.287)*(1.-smoothstep(0.863,1.32,r));
    for(var i=0;i<3;i++){
        let k=f32(i);
        let twist=0.211*sin(4.6*r+0.367*t+0.347*k);
        let pos=arc+twist+0.5*k;
        let u=fract(pos)-0.5;
        let size=0.959-0.226*k+0.071*cos(TAU*floor(pos)/3.+0.173*t);
        let distance=r-size*0.483;
        let x=r*u*TAU/petals;
        let local=vec2f(x/(0.173-0.036*k),distance/(size*0.503));
        let d=1.-length(local);
        let face=0.246+0.47*sq(satur(r/size))+0.23*pin(x,0.016);
        let rib=pin(d-0.141,0.037)*0.29+0.137*sq(cos(19.*local.x+5.17*r));
        let hue=mix(pink,pearl,0.43+0.29*local.y+0.21*cos(3.1*a+0.41*k));
        let edge=1.-smoothstep(0.391,0.5,abs(u));
        flower=mix(flower,hue*(face+rib),edge*smoothstep(-0.043,0.047,d));
    }
    let spot=r-0.123-0.021*cos(a*13.+0.837*t);
    let heart=vec3f(1.47,0.701,0.086)*(0.43+0.56*sq(cos(13.*a+4.61*r)));
    let light=pin(r,0.162)*vec3f(1.147,0.617,0.158)*(0.38+0.54*s.kit.z);
    let glow=pin(r,0.487)*pink*(0.091+0.26*s.melody.z);
    return mix(flower,heart,1.-smoothstep(-0.037,0.026,spot))+glow+light;
}
fn bank(p:vec2f,t:f32,base:vec3f)->vec3f{
    let appear=edition(19.);
    let far=select(-1.,1.,p.x>0.);
    let side=cos(PI*appear);
    let drift=vec2f(0.054*cos(0.24*t-0.71*far),0.057*sin(0.38*t+1.79*far));
    let centre=vec2f(1.32-0.091*far,0.638*side)*far;
    let pos=p-centre+drift;
    let w=turn(pos*far,0.131*sin(t*0.31))*vec2f(1.,1.076);
    let radius=length(w);
    let rim=radius+0.011*sin(w.y*24.31+0.19*t)+0.006*cos(41.52*w.x-0.53*t);
    let arc=pin(rim-0.41,0.0038)+pin(rim-0.434,0.0054)+0.47*pin(rim-0.479,0.0037);
    let pool=base+arc*vec3f(0.041,0.161,0.296)*smoothstep(0.069,0.42,abs(w.x));
    let first=lilyLeaf(turn(w-vec2f(0.06,-0.174),-3.07)/0.294,t,pool);
    let next=lilyLeaf(turn(w-vec2f(-0.16,0.141),1.72)/0.193,t,first);
    let end=lilyLeaf(turn(w-vec2f(0.234,0.137),1.36)/0.241,t,next);
    let size=0.161+0.034*far+0.029*s.lead.z+0.047*s.poise.y;
    let petal=waterIris(w/size,t,end,0.5-0.5*far);
    return waterIris((w-vec2f(0.189,-0.154))/(0.36*size),t,petal,0.753);
}
fn shardGlow(pos:vec2f,t:f32,theta:f32,side:f32)->vec3f{
    let nose=koiPose(0.022,koiRadius(0.022,side,t))*side;
    let p=pos-nose;
    let d=length(p);
    let k=noise3(vec3f(p*7.1,0.58*t));
    let wave=d+0.033*k;
    let lane=front(0u,vec4f(wave*0.74),0.094,0.407,side);
    let tint=mix(vec3f(0.04,0.496,0.61),vec3f(1.03,0.593,0.189),0.5+0.5*side);
    let skip=pin(sin(wave*32.822-3.1*t),0.137);
    let light=0.161*pin(wave-0.391,0.098)+0.516*lane;
    let depth=1.-smoothstep(0.193,0.793,d);
    return tint*depth*light*(skip+0.43*sq(k))*(1.-smoothstep(1.,2.8,theta))*smoothstep(-0.168,0.07,theta);
}
@fragment fn koi(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,14u);
    if q.gain<=0.{return vec4f(0.);}
    let t=s.orbit.x;
    let xy=q.p/pondAxis();
    let p=turn(xy,-shoalPhase());
    let a=atan2(p.y,p.x);
    let half=floor((a+0.211)/PI);
    let side=1.-2.*(half-2.*floor(half*0.5));
    let theta=a-PI*half;
    let ripple=shardGlow(q.p,t,theta,side);
    let lake=koiWater(q.p,t,q.band);
    let pond=bank(q.p,t,lake+ripple);
    let colour=brocade(side,t);
    let rgb=koiFish(p,theta,side,t,colour,pond);
    let seam=noise3(vec3f(3.17*q.p,0.093*t));
    let bokeh=noise3(vec3f(6.4*q.p-vec2f(seam*1.6),t*0.14));
    let caustic=pin(seam+0.49*bokeh-0.793,0.0167)*sq(bokeh);
    let shine=mix(vec3f(0.073,0.361,0.463),vec3f(0.473,0.924,0.741),seam);
    let light=shine*caustic*(0.233+q.band*0.489);
    return expose(q,rgb+light);
}
