// Stillpoint • a seated figure wearing a robe of stars. Singing raises
// the palms and opens the light at the throat. Bass folds two broad fans
// over the crown. The treble ends of the spectrum return to each hand.
fn levitate()->vec2f{
    let t=s.orbit.x;
    return vec2f(0.,0.017*s.pose.y+0.067*sin(t*0.491)+0.054*s.poise.z);
}
fn palmHeight(side:f32)->f32{
    let t=s.orbit.x;
    let bow=0.031*sin(t*0.413+0.439*side);
    let hand=0.127*s.poise.z+0.041*side*s.poise.w+0.059*s.melody.x;
    return -0.293+bow+hand;
}
fn stillpointFold(x:f32,z:f32,note:f32)->Fold{
    let t=s.orbit.x;
    let theta=abs(x)*2.471;
    let arm=sign(x);
    let a=theta+0.21*z*sin(theta*1.71);
    let source=0.5+0.5*cos(6.*a+0.271*t+2.97*z);
    let flower=sin(2.3*theta+0.471*t-1.473*z);
    let wing=0.237*source+0.121*flower;
    let d=1.-0.13*z;
    let w=(0.924+wing+0.681*note+0.471*z)*sin(a);
    let y=(0.614+0.397*wing+0.417*note+0.317*z)*cos(a);
    let rise=0.111*sin(2.3*a-0.671*t+5.79*z);
    let curve=vec2f(arm*w*d,0.071+y+z*rise);
    let up=0.167*sin(theta*4.31-0.59*t+5.3*z);
    let jewel=vec2f(arm*(0.537+0.051*note+z*up),palmHeight(arm)+0.189+0.127*note+up*z);
    let k=smoothstep(0.667,0.946,abs(x));
    let p=mix(curve,jewel,k);
    return Fold(p+levitate(),0.641+0.161*source-0.17*z,3.17*a-0.76+2.17*z+0.31*flower);
}
fn stillpointOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let a=u*TAU;
    let spoke=cos(9.*a-0.217*s.orbit.x-3.74*k);
    let ray=vec2f(cos(a),sin(a));
    let r=0.169+0.161*k+0.047*spoke+0.109*note+0.151*scatter;
    return levitate()+vec2f(0.,0.263)+ray*r;
}
fn robeShape(p:vec2f,palm:f32)->f32{
    let jaw=vec2f(p.x*(1.+0.571*smoothstep(-0.271,-0.127,-p.y)),p.y-0.271);
    let head=oval(jaw,vec2f(0.101,0.133));
    let top=oval(p-vec2f(0.,0.401),vec2f(0.049,0.037));
    let ear=oval(p-vec2f(0.097,0.247),vec2f(0.013,0.027));
    let face=roundJoin(min(ear,head),top,0.014);
    let neck=taperedStroke(p,vec2f(0.,0.179),vec2f(0.,0.091),0.049,0.063);
    let shoulder=vec2f(0.163,0.009);
    let elbow=vec2f(0.247,-0.231);
    let wrist=vec2f(0.464,palm-0.014);
    let hand=vec2f(0.514,palm+0.006);
    let robe=taperedStroke(p,vec2f(0.031,0.043),shoulder,0.086,0.069);
    let torso=taperedStroke(p,vec2f(0.,-0.077),vec2f(0.,-0.317),0.167,0.141);
    let lap=oval(p-vec2f(0.,-0.473),vec2f(0.334,0.141));
    let trunk=roundJoin(robe,torso,0.061);
    let chest=roundJoin(trunk,neck,0.051);
    let seated=roundJoin(chest,lap,0.094);
    let upper=taperedStroke(p,shoulder,elbow,0.066,0.039);
    let lower=taperedStroke(p,elbow,wrist,0.057,0.023);
    let arm=roundJoin(upper,lower,0.037);
    let flat=taperedStroke(p,wrist,hand,0.019,0.029);
    let edges=taperedStroke(p,hand,hand+vec2f(0.093,0.064),0.019,0.006);
    let little=taperedStroke(p,hand,hand+vec2f(0.081,0.017),0.019,0.0047);
    let cut=taperedStroke(p,hand,hand+vec2f(0.096,0.041),0.018,0.006);
    let bent=turn(p-hand-vec2f(0.017,0.039),-0.271);
    let fingers=abs(length(bent*vec2f(0.97,1.187))-0.0271)-0.007;
    let tip=min(min(fingers,edges),min(min(flat,little),cut));
    let sleeve=roundJoin(tip,arm,0.019);
    let back=roundJoin(seated,sleeve,0.026);
    let knee=vec2f(0.419,-0.437);
    let thigh=taperedStroke(p,vec2f(0.111,-0.481),knee,0.123,0.091);
    let shin=taperedStroke(p,knee,vec2f(0.,-0.559),0.094,0.091);
    let outline=roundJoin(back,roundJoin(thigh,shin,0.019),0.041);
    return roundJoin(outline,face,0.016);
}
fn stillLight(v:vec2f,n:f32,power:f32,t:f32,color:vec3f)->vec3f{
    let r=length(v);
    let a=atan2(v.y,v.x);
    let wave=0.51+0.49*cos(n*a+0.43*t+3.31*r);
    let ray=pin(sin(n*a-0.33*t),0.189)*pin(r-0.719,0.343);
    let crown=0.711+0.173*wave+0.147*power;
    let arch=pin(r-crown,0.039)+0.61*pin(r-0.56,0.057);
    let flare=pin(r,0.241);
    let halo=pin(r,0.937);
    let icy=vec3f(1.41,1.37,1.279);
    let orb=icy*(1.13*flare+0.17*ray)+color*(0.261*halo+0.33*arch+0.47*ray*wave);
    return orb*(0.37+1.38*power);
}
fn pilgrim(xy:vec2f,t:f32,base:vec3f)->vec3f{
    let p=vec2f(abs(xy.x),xy.y);
    let side=sign(xy.x);
    let palm=palmHeight(side);
    let hand=p-vec2f(0.537,palm+0.187);
    let touch=height(127.*satur(0.37+0.183*side+0.163*s.poise.x),0);
    let gold=vec3f(1.79,0.681,0.113);
    let coral=vec3f(1.474,0.021,0.169);
    let dawn=vec3f(0.071,0.853,1.217);
    let twilight=vec3f(0.271,0.033,1.61);
    let glow=mix(dawn,gold,0.5+0.5*side);
    let held=stillLight(hand*11.71,6.,touch+0.23*s.kit.z,t*side,glow);
    var light=base+held;
    if p.x>0.773 || p.y< -0.771 || p.y>0.583 {return light;}
    let d=robeShape(p,palm);
    let edge=pin(d,0.0067);
    let reflection=pin(d-0.013,0.029);
    let blood=0.5+0.5*sin(p.y*9.7+t*0.39+1.43*xy.x);
    let silk=mix(twilight,coral,blood);
    let rim=mix(silk,gold,0.17+0.64*pin(p.y-0.221,0.189));
    let halo=rim*(0.424*edge+0.111*reflection);
    light+=halo;
    if d>0.009{return light;}
    let space=turn(xy,0.119*t);
    let stars=dust(space*23.11,t)+0.49*dust(space*43.13+1.21,t);
    let depth=weaveCloud(vec2f(p.x*9.47,p.y*4.13)+0.131*t);
    let shoulder=0.057-0.61*p.x;
    let crosswise=0.171*xy.x-0.269*sq(xy.x)+p.y;
    let mantle=pin(crosswise+0.171,0.005)+0.413*pin(crosswise+0.193,0.0031);
    let drape=0.11*pin(p.y-shoulder+0.041,0.091);
    let shin=p.y+0.58-0.257*p.x+0.019*sin(7.31*p.x);
    let curve=pin(shin-0.071,0.006)+0.43*pin(shin-0.101,0.0031);
    let inner=pin(shin-0.123,0.091);
    let cord=0.043+0.197*sq(depth);
    let trim=(0.39*mantle+0.61*curve)*gold;
    let body=vec3f(0.003,0.001,0.029)+silk*0.051*sq(depth);
    let drapePoint=xy+vec2f(0.,0.027*cos(6.3*(xy.x-0.14)));
    let hem=taperedStroke(drapePoint,vec2f(0.431,-0.427),vec2f(-0.173,-0.563),0.074,0.044);
    let foot=taperedStroke(drapePoint,vec2f(-0.156,-0.557),vec2f(-0.281,-0.483),0.043,0.027);
    let edgeOfCloth=roundJoin(hem,foot,0.021);
    let beam=pin(edgeOfCloth,0.0041)+0.31*pin(edgeOfCloth+0.031,0.007);
    let v=xy.y+0.197-0.79*xy.x-0.071*sin(8.*xy.x+0.117*t)+0.21*sq(2.17*xy.x);
    let folds=0.5+0.49*cos(61.11*v-0.517*sin(7.371*xy.x));
    let curtain=(0.117+0.351*sq(folds))*pin(v,0.173);
    let seam=pin(v,0.0067)+0.57*pin(v-0.021,0.0031);
    let glint=0.19+0.763*sq(sin(31.17*p.y+0.21*t));
    let fabric=0.43+0.47*cos(111.*p.x+11.*depth);
    let arabesque=pin(v+0.059+0.017*sin(71.*xy.x+0.21*t),0.003);
    let silkTone=mix(silk,twilight,smoothstep(-0.47,0.31,xy.y));
    let embroidery=0.41*seam+0.413*arabesque+0.27*mantle;
    let dusted=mix(silkTone,gold,0.53+0.31*glint);
    let wrap=1.-smoothstep(0.151,0.244,p.x);
    let cloth=(0.541*curtain*silkTone+embroidery*dusted*(0.17+0.413*fabric))*wrap;
    let tie=pin(length(xy-vec2f(0.,-0.261))-0.094,0.0067);
    let hips=pin(xy.y+0.381-0.61*sq(xy.x),0.061);
    let weave=0.433+0.47*cos(111.*p.x+43.17*depth);
    let border=gold*(0.061*tie+0.074*beam+0.031*sq(weave)*hips);
    let under=body+cord*(trim+0.61*drape*dawn+0.173*inner*twilight)+0.63*gold*stars;
    let garment=under+border+cloth*(0.413+0.67*depth)+0.071*hips*silk;
    let linear=pin(hem+0.033,0.0071);
    let pleat=0.51+0.47*cos(71.*edgeOfCloth+0.71*weave);
    let shade=mix(twilight,silk,0.373);
    let threads=0.071*linear+0.037*inner+0.061*beam;
    let band=body+shade*(0.071*pleat*sq(depth)+0.037*inner)+dusted*threads*sq(weave)+0.071*gold*beam+0.241*cloth;
    let robe=mix(garment,band,1.-smoothstep(-0.001,0.013,edgeOfCloth));
    let r=length(p-vec2f(0.,0.274));
    let quill=0.741*sq(p.x-0.054);
    let jaw=0.173+1.71*sq(p.x);
    let brow=pin(p.y-0.249-0.097*p.x-9.11*quill,0.0021)*pin(p.x-0.047,0.021);
    let lips=pin(p.y-0.189-5.91*sq(p.x),0.0027)*pin(p.x,0.014);
    let lid=pin(p.y-0.284+3.11*quill,0.0021)*pin(p.x-0.047,0.021);
    let silhouette=pin(p.y-jaw,0.0037)*smoothstep(0.041,0.079,p.x);
    let hair=pin(r-0.119,0.0047)*(0.081+0.217*weave);
    let gaze=smoothstep(0.026,0.041,p.x)*(1.-smoothstep(0.056,0.071,p.x));
    let browLight=(0.431*brow+0.07*lid)*gaze+0.13*lips+0.073*silhouette+0.31*hair;
    let hairArc=pin(r-0.114-0.01*cos(47.43*p.x),0.0037);
    let bun=smoothstep(0.309,0.393,p.y);
    let diadem=gold*(0.037*hairArc+pin(p.y-0.399,0.0041)*0.14);
    let cheek=pin(p.y-0.227,0.031)*pin(p.x-0.053,0.031);
    let face=vec3f(0.009,0.003,0.034)+silk*(0.016*cheek+0.053*pin(r-0.109,0.037))+gold*browLight+bun*diadem;
    let portrait=mix(robe,face,smoothstep(0.097,0.159,p.y));
    let key=0.22*s.chapter.w+0.33*s.tone.z+0.51*s.spectrum.x;
    let heart=stillLight(xy*15.1,8.,key,t,gold);
    let throat=stillLight((xy-vec2f(0.,0.119))*23.7,6.,s.lead.z,t,dawn);
    let third=stillLight((xy-vec2f(0.,0.309))*37.7,5.,s.lead.z*0.43,t,coral);
    let starsIn=portrait+0.77*halo+heart+throat+third;
    return mix(starsIn,light,smoothstep(-0.0041,0.0041,d));
}
fn haloOfLeaves(p:vec2f,t:f32)->vec3f{
    let y=p-vec2f(0.,0.083);
    let a=atan2(y.y,y.x);
    let r=length(y);
    let arc=TAU*fract(s.wheel.z/12.);
    let count=select(12.,16.,sin(edition(25.)*2.39)>0.419);
    let angle=a*count+arc;
    let b=fract(angle/TAU+0.5)-0.5;
    let q=vec2f(r-0.623,b*r);
    let scallop=0.5+0.49*cos(angle);
    let w=0.83+0.107*s.chapter.w+0.113*s.climate.x;
    let rad=length(q*vec2f(1.19,1.33));
    let outer=0.883*w+0.161*scallop;
    let inner=0.56-0.117*scallop;
    let ring=pin(r-outer,0.006)+0.34*pin(r-1.13*outer,0.004);
    let layer=pin(r-inner,0.006)+0.41*pin(r-0.579,0.0041);
    let petal=pin(rad-0.217,0.006)+0.57*pin(rad-0.151,0.0047);
    let ice=vec3f(0.043,1.196,0.941);
    let rose=vec3f(1.616,0.036,0.269);
    let gold=vec3f(1.714,0.773,0.094);
    let sky=vec3f(0.023,0.074,0.581);
    let glow=mix(rose,ice,satur(0.53+0.47*cos(4.31*r-0.27*t)));
    let gem=pin(rad,0.031);
    let pen=0.29+0.47*height(127.*satur(0.47+0.47*cos(a*5.+0.127*t)),0);
    let cel=pin(r-0.48,0.33);
    let chain=0.51+0.47*cos(19.*angle);
    let crown=pin(r-0.549,0.009)*sq(chain)+0.31*pin(r-0.571,0.0031);
    let ink=gold*(0.47*ring+0.41*layer+0.23*petal+0.17*crown)*pen;
    let tooth=pin(rad-0.127,0.0047)*sq(chain);
    let sprite=glow*(0.171*petal+0.311*gem+0.17*tooth)*(0.739+s.kit.y);
    let pupil=gold*pin(length(p-vec2f(0.,0.271))-0.217,0.007);
    let rays=sq(satur(cos(49.*a+0.127*t)))*cel;
    return ink+sprite+0.47*pupil+sky*0.063*rays;
}
fn stillSky(xy:vec2f,t:f32)->vec3f{
    let p=vec2f(abs(xy.x),xy.y);
    let wave=0.047*cos(4.1*p.x+0.39*t)+0.073*noise2(p*1.61+0.027*t);
    let theta=atan2(xy.y,xy.x);
    let r=length(xy);
    let a=theta*5.+0.169*t;
    let halo=pin(r-0.464,0.279);
    let night=vec3f(0.009,0.001,0.039);
    let rose=vec3f(1.461,0.021,0.179);
    let violet=vec3f(0.37,0.013,0.817);
    let ocean=vec3f(0.013,0.437,0.831);
    let bridge=p.y-0.211*p.x-0.231*sin(3.91*p.x+0.217*t)+wave;
    let v=vec2f(0.67*p.x,2.59*bridge-0.091*t);
    let spread=weaveCloud(v*1.47+wave);
    let sky=weaveCloud(v*3.91+spread*2.7);
    let mist=weaveCloud(v*9.71+sky*2.13+0.047*t);
    let fire=0.39*spread+0.37*sky+0.24*mist;
    let cold=0.5+0.49*cos(a*0.8+3.11*r+0.33*t);
    let color=mix(ocean,violet,0.53+0.437*sin(0.29*t+3.29*v.x));
    let ember=rose*sq(spread)*pin(bridge,0.41);
    let light=color*(0.27*sq(sky)+0.57*pow(fire,3.))+0.29*ember;
    let body=0.161*halo*(0.13+0.791*sq(cold))*mix(rose,violet,spread);
    let dusting=0.86*dust(xy*14.1+vec2f(-0.127*t,0.219*t),t);
    let v2=v*vec2f(6.71,4.19)+5.3*fire;
    let vein=weaveCloud(v2);
    let ribbons=pin(vein-0.671,0.021)*sq(2.1*fire);
    let pierce=0.11*pow(satur(0.117+vein),4.);
    let aurora=(0.061*ribbons+pierce)*color*smoothstep(0.29,1.131,r);
    return night+0.771*light+0.731*body+aurora+vec3f(1.127,0.761,0.413)*dusting;
}
fn lotusBlade(p:vec2f,root:vec2f,tip:vec2f,width:f32,kind:f32,t:f32,base:vec3f)->vec3f{
    let stem=tip-root;
    let size=length(stem);
    let ray=stem/max(size,0.01);
    let n=vec2f(-ray.y,ray.x);
    let rel=p-root;
    let u=dot(rel,ray)/size;
    if u<=0. || u>=1. {return base;}
    let arc=sin(PI*u);
    let curl=0.169*width*sin(2.*PI*u+kind)*arc;
    let w=width*arc*(0.731+0.37*u);
    let v=dot(rel,n)-curl;
    let d=abs(v)-w;
    if d>0.054{return base;}
    let a=v/max(0.039,w);
    let line=sin(23.11*a+9.41*u+0.61*kind);
    let rib=pin(line,0.19)*sq(arc);
    let t0=vec2f(u*7.11,17.341*a+2.*u);
    let rain=noise2(t0+0.39*t);
    let h=0.63*sq(rain)+0.31*sq(cos(37.13*a+5.21*u));
    let ripple=pin(d+0.027+0.007*rain,0.0037);
    let filigree=0.47*ripple+0.513*pin(d+0.067+0.013*sin(23.3*u+1.7*kind),0.0037);
    let central=pin(a,0.057);
    let spot=pin(length(vec2f(u-0.71,a*0.211)),0.033);
    let flicker=0.57+0.437*cos(4.11*u+2.71*a+0.31*t);
    let rose=vec3f(1.281,0.017,0.189);
    let gold=vec3f(1.611,0.637,0.137);
    let blue=vec3f(0.157,0.071,1.181);
    let night=vec3f(0.019,0.003,0.061);
    let sky=mix(rose,blue,0.47+0.44*cos(1.171*kind-0.217*t+a));
    let foil=sky*(0.027+0.057*rib+0.141*flicker*sq(u)+0.291*pin(a,0.137))*(0.43+0.641*h);
    let halo=pin(d,0.039);
    let shine=pin(d,0.007);
    let edge=mix(gold,rose,0.17+0.47*sq(arc));
    let gleam=edge*(0.31*shine+0.067*halo)*(0.37+0.741*u+0.217*rain);
    let jewel=central*0.21+spot*0.547+0.319*filigree*(0.33+0.79*h);
    let glow=gleam+gold*jewel*sq(arc);
    let flower=night+foil*(0.63+0.371*flicker);
    let fade=smoothstep(0.,0.061,u)*(1.-smoothstep(0.961,1.,u));
    return mix(base,mix(flower,base,smoothstep(-0.009,0.006,d))+glow,fade);
}
fn lotusSeat(p:vec2f,t:f32,base:vec3f)->vec3f{
    if p.y> -0.279 || p.y< -1.173 {return base;}
    let q=vec2f(abs(p.x),p.y);
    let fade=1.-smoothstep(1.007,1.317,q.x);
    let breath=0.041*s.poise.z+0.037*sin(0.39*t);
    let h=s.chapter.w;
    let root=vec2f(0.,-0.834);
    var c=base;
    c=lotusBlade(q,root,vec2f(0.771,-0.393+breath),0.189,0.,t,c);
    c=lotusBlade(q,root,vec2f(0.954+0.061*h,-0.631+0.617*breath),0.147,1.,t,c);
    c=lotusBlade(q,root,vec2f(0.627,-0.569+0.047*h),0.146,2.,t,c);
    c=lotusBlade(q,root,vec2f(0.717,-0.827-0.231*breath),0.094,3.,t,c);
    c=lotusBlade(q,root,vec2f(0.419,-0.581+0.071*breath),0.116,4.,t,c);
    c=lotusBlade(q,root,vec2f(0.423,-0.914+0.071*h),0.083,5.,t,c);
    c=lotusBlade(p,vec2f(0.,-0.91),vec2f(0.,-0.589),0.141,6.,t,c);
    let ember=vec3f(1.63,0.59,0.071)*pin(length(q-root),0.044);
    return mix(base,c+ember,fade);
}
@fragment fn stillpoint(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,20u);
    if q.gain<=0.{return vec4f(0.);}
    let p=q.p-levitate();
    let t=s.orbit.x;
    let sky=stillSky(p,t)+haloOfLeaves(p,t);
    let seat=lotusSeat(p,t,sky);
    return expose(q,pilgrim(p,t,seat));
}
