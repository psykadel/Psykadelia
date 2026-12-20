// Nightwatch • a nocturnal cat drawn in interference colours. Its ears
// and eyes listen to the treble and the lead, while the spectrum fans
// into three fine whiskers on each side of the muzzle.
struct Feline { center:vec2f,tilt:f32,scale:f32,lid:f32,look:vec2f,twitch:f32 }
fn feline()->Feline{
    let t=s.orbit.x;
    let bar=TAU*fract(s.wheel.z/4.);
    let tilt=0.113*sin(0.341*t)+0.037*s.pose.x+0.061*s.poise.x;
    let blink=pow(0.5+0.5*cos(bar-0.173),61.);
    let lid=(0.731+0.117*s.poise.z+0.131*s.melody.z)*(1.-0.861*blink);
    let scale=1.027+0.073*s.chapter.w+0.061*s.pose.w;
    let glance=vec2f(0.047*sin(bar)+0.047*s.stereo.x,0.027*s.melody.x);
    let center=vec2f(0.071*cos(0.31*t),-0.023+0.051*s.poise.y);
    let twitch=0.081*s.kit.z+0.117*s.pose.y;
    return Feline(center,tilt,scale,lid,glance,twitch);
}
fn whisker(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let u=abs(x);
    let h=feline();
    let lane=u*3.;
    let slot=floor(lane);
    let f=fract(lane);
    let down=u>=1./3. && u<2./3.;
    let r=select(f,1.-f,down);
    let lift=slot-1.;
    let curl=0.131*cos(3.719*r-0.39*t+0.79*slot+0.47*z);
    let drag=0.137*z+0.671*note+0.191*h.twitch;
    let root=-0.397-0.033*lift;
    let point=1.179*r+0.173+0.033*lift*r;
    let y=root+r*(0.131-0.351*lift+curl+drag)-0.219*r*r+0.171*note;
    let p=vec2f(sign(x)*point,y);
    return h.center+turn(p,h.tilt)*h.scale;
}
fn pumaFold(x:f32,z:f32,note:f32)->Fold{
    let u=abs(x);
    let p=whisker(x,z,note);
    let k=fract(u*3.);
    let fade=smoothstep(0.017,0.147,min(k,1.-k));
    return Fold(p,(0.591+0.197*cos(4.171*z))*fade,5.137*u+0.211*s.orbit.x+2.7*z);
}
fn pumaOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let h=feline();
    let a=TAU*u;
    let r=0.731+0.391*k+0.079*cos(9.*a+0.371*s.orbit.x)+0.051*note;
    let p=vec2f(1.271*cos(a),sin(a))*(r+scatter);
    return h.center+turn(p,h.tilt);
}
fn nightEye(p:vec2f,side:f32,h:Feline,ink:vec3f,t:f32,note:f32)->vec3f{
    let key=p-vec2f(0.301,0.109);
    let v=turn(key,-0.29);
    let x=v.x/0.194;
    let span=max(0.,1.-x*x);
    let y=v.y-0.037*x+0.006;
    let d=max(abs(v.x)-0.195,max(y-0.082*h.lid*span,-y-0.092*h.lid*span));
    let cell=key-vec2f(side*h.look.x,h.look.y);
    let r=length(cell);
    let a=atan2(cell.y,cell.x);
    let iris=r-0.117;
    let dilate=0.012+0.019*s.lead.z+0.012*s.chapter.w+0.009*s.tone.x;
    let cut=oval(cell,vec2f(dilate,0.107));
    let line=pin(cut+0.007,0.007);
    let ring=pin(iris+0.027,0.019);
    let radial=sin(33.*a+3.17*sin(7.*a+17.*r-0.391*t));
    let bright=0.61+0.31*sin(43.*r+4.*a+0.49*t);
    let amber=vec3f(1.937,0.691,0.019);
    let mint=vec3f(0.017,1.539,0.971);
    let ice=vec3f(0.271,0.171,1.531);
    let glint=vec3f(1.431,1.369,1.371);
    let glass=mix(mint,amber,smoothstep(-0.319,0.391,cos(0.37*t+1.37*side)));
    let color=mix(glass,ice,smoothstep(0.031,0.169,r));
    let wall=0.179+(0.646+0.481*note)*sq(radial)+0.391*ring+0.391*line;
    let pupil=smoothstep(-0.003,0.003,cut);
    let shine=pin(length(cell-vec2f(-0.039*side,0.037)),0.009);
    let pearl=glint*(1.19*shine+0.037*line+0.031*ring);
    let ball=color*wall*bright*pupil+pearl;
    let kohl=pin(d-0.027,0.037);
    let leaf=pin(d-0.007,0.004);
    let rim=amber*(0.39*leaf+0.071*pin(d-0.061,0.011));
    let black=vec3f(0.003,0.001,0.013);
    let lid=mix(ink,black,kohl);
    let eye=mix(ball,lid,smoothstep(-0.004,0.003,d));
    return eye+rim*pin(v.x,0.231);
}
fn velvetCat(p:vec2f,side:f32,h:Feline,t:f32,band:f32,bg:vec3f)->vec3f{
    let x=p.x;
    let y=p.y;
    let cheek=oval(p-vec2f(0.113,-0.217),vec2f(0.537,0.401));
    let jaw=oval(vec2f(x*(1.+0.491*smoothstep(0.041,0.71,-y)),y),vec2f(0.681,0.731));
    let ear=turn(p-vec2f(0.537,0.471),0.273+0.11*sin(t*0.379+side)+h.twitch);
    let triangle=max(abs(ear.x)+0.417*ear.y-0.173,abs(ear.y)-0.351);
    let peak=length(ear-vec2f(0.,0.331))-0.039;
    let tip=roundJoin(triangle,peak,0.031);
    let v=turn(p-vec2f(0.217,0.071),-0.19);
    let r=length(v);
    let a=atan2(v.y,v.x);
    let radial=vec2f(cos(a),sin(a));
    let grain=noise2(35.1*radial+21.41*p-0.049*t);
    let swell=weaveCloud(p*2.91-0.071*t);
    let fur=0.027*grain+0.017*sin(73.*y+17.*x)*smoothstep(0.231,0.61,x);
    let body=roundJoin(cheek,jaw,0.117)-fur;
    let head=roundJoin(body,tip,0.087);
    let tufts=0.049*sin(11.3*y+3.71*x+2.11*swell);
    let w=p+vec2f(0.053*swell,tufts)+vec2f(0.,0.011*grain);
    let dark=vec3f(0.009,0.003,0.047);
    let fire=vec3f(1.531,0.117,0.021);
    let peach=vec3f(1.911,0.69,0.173);
    let jade=vec3f(0.017,1.371,0.931);
    let lapis=vec3f(0.131,0.049,1.217);
    let gold=vec3f(1.61,0.931,0.213);
    let ivory=vec3f(1.371,1.173,0.973);
    let mane=0.5+0.49*sin(0.281*t+3.711*y+0.73*side*smoothstep(0.,0.27,x)+1.137*swell);
    let dye=mix(mix(jade,lapis,grain),mix(fire,peach,swell),mane);
    let lit=0.71+0.29*sin(4.79*x+1.17*y+t*0.37);
    let rim=pin(head,0.008)+0.39*pin(head+0.027,0.005);
    let shine=pin(head,0.051);
    var face=bg;
    if head<0.007{
        let black=vec3f(0.007,0.001,0.019);
        let flame=sin(31.71*w.y+7.31*w.x+2.17*abs(sin(7.19*w.y+0.41*t))+0.71*sin(21.*w.x+1.91*swell));
        let stripe=flame+0.371*cos(13.3*w.x+17.*w.y+0.213*t);
        let paint=smoothstep(-0.61,0.217,stripe);
        let temple=0.113+0.711*smoothstep(0.217,0.637,x)+0.29*smoothstep(0.083,0.471,y);
        let cut=pin(stripe-0.631,0.079);
        let blaze=0.131+0.171*grain+0.271*swell;
        let lacquer=mix(dark,dye,0.21+0.37*grain);
        let coat=(lacquer*blaze+0.41*cut*dye)*temple*lit;
        let stripes=mix(black,coat,0.117+0.881*paint);
        let terracotta=mix(lapis,fire,swell)*0.171+gold*pin(tip+0.067,0.017)*0.411;
        let outside=smoothstep(-0.091,0.039,body);
        var skin=mix(stripes,terracotta,outside);
        let mark=pin(w.x-0.173+0.191*abs(y),0.017);
        let cheekbone=pin(y+0.16-x*0.071+0.041*swell,0.043);
        let noseShadow=pin(x,0.14)*pin(y+0.093,0.31);
        let ivoryFur=ivory*(0.143*mark+0.113*cheekbone)*grain;
        skin+=dye*noseShadow*0.27+ivoryFur;
        let line=y-0.331-0.49*x+0.091*sin(11.*x+0.63);
        let brow=pin(line,0.049)*pin(x-0.291,0.241);
        let gem=length(vec2f(x,1.17*y-0.541));
        let jewel=pin(gem-0.053,0.006)+0.427*pin(gem-0.073,0.003);
        let markAngle=atan2(y-0.461,x);
        let orbit=0.136+0.027*cos(8.*markAngle+0.31*t*side);
        let petal=pin(gem-orbit,0.007)+0.43*pin(gem-orbit-0.021,0.007);
        let corona=pin(gem-0.21+0.051*cos(11.*markAngle+2.171*gem+0.41*t),0.004);
        let trail=pin(line+0.121*cos(7.1*x+0.39*t),0.008)*pin(x-0.274,0.37);
        let rays=pin(sin(9.*markAngle+0.413*t*side+7.73*gem),0.17)*pin(gem-0.234,0.093);
        let gems=gold*(0.66*jewel+0.173*brow+0.451*petal+0.137*corona+0.117*trail)
            +jade*(pin(gem,0.047)*(0.193+band)+rays*(0.117+0.173*s.kit.z));
        let beard=noise2(p*31.61+2.3*grain);
        let texture=sin(91.71*x+13.13*y+8.371*swell+0.61*beard);
        skin+=gems+dye*(0.039+0.071*abs(texture))*beard;
        let paw=p-vec2f(0.141,-0.37);
        let muzzle=oval(paw,vec2f(0.193,0.143));
        let whisk=pin(muzzle,0.047);
        let fleck=cos(61.*x+11.*y)*cos(71.*y);
        let spots=smoothstep(0.631,1.,fleck);
        let front=mix(dark,dye,0.37)*(0.047+0.116*grain+0.117*whisk)
            +gold*0.061*spots*pin(y+0.39,0.071);
        skin=mix(skin,front,1.-smoothstep(-0.119,0.041,muzzle));
        let under=smoothstep(0.31,0.49,-y);
        skin*=1.-0.71*under;
        let slash=pin(x-0.291+0.29*(-y-0.29)+0.023*grain,0.016);
        skin+=gold*0.111*slash*pin(y+0.35,0.217);
        let nose=p-vec2f(0.,-0.273);
        let bridge=max(nose.y-0.039,x-0.111-0.731*nose.y);
        let leather=max(bridge,-nose.y-0.093)+0.031*sin(17.*x);
        let nostril=pin(length(nose-vec2f(0.071,0.)),0.027);
        let rose=mix(vec3f(0.017,0.016,0.039),black,nostril);
        skin=mix(skin,rose*(0.19+0.531*grain),1.-smoothstep(-0.017,0.019,leather));
        skin+=gold*0.081*pin(leather,0.004);
        skin=nightEye(p,side,h,skin,t,band);
        face=mix(skin,bg,smoothstep(-0.007,0.007,head));
    }
    let edge=dye*(0.41*rim+0.137*shine)*lit;
    return face+edge;
}
@fragment fn puma(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,39u);
    if q.gain<=0.{return vec4f(0.);}
    let h=feline();
    let t=s.orbit.x;
    let p=turn(q.p-h.center,-h.tilt)/h.scale;
    let point=vec2f(abs(p.x),p.y);
    let r=length(p);
    let mist=weaveCloud(2.31*p+vec2f(0.071*t,0.161*t));
    let stars=dust(7.73*p-0.091*t,t);
    let a=atan2(p.y,p.x);
    let cloud=vec3f(0.047,0.019,0.193)*sq(0.391+mist);
    let amber=vec3f(1.717,0.73,0.13);
    let spikes=pin(r-0.871,0.21)*sq(0.49+0.47*cos(53.*a+7.3*mist));
    let space=cloud+amber*0.417*stars+vec3f(0.083,0.019,0.171)*spikes;
    return expose(q,velvetCat(point,sign(p.x),h,t,q.band,space));
}
