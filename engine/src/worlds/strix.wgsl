// Strix • a pair of counter-rotating feather fans. Bass is the weight of
// the mask, overtones arc around its eyes, cymbals run to the quill tips.
fn strixIncline()->f32{
    return 0.123*sin(0.324*s.orbit.x)+0.071*s.poise.x+0.107*s.pose.z;
}
fn strixScale()->f32{
    return 0.957+0.053*s.tone.x+0.039*s.feeling.w+0.073*sin(edition(17.)*2.39);
}
fn strixRest()->vec2f {
    return vec2f(0.,0.024*sin(0.47*s.orbit.x)+0.016*s.pose.y);
}
fn strixEye()->vec2f {
    return vec2f(0.379+0.012*s.tone.x,0.052);
}
fn strixFrame(v:vec2f)->vec2f{
    return strixRest()+turn(v*strixScale(),strixIncline());
}
fn strixFold(x:f32,z:f32,note:f32)->Fold{
    let t=s.orbit.x;
    let c=strixEye();
    let u=abs(x);
    let flute=cos(15.2*u+0.41*t+4.27*z);
    let brow=smoothstep(0.51,0.99,u);
    let a=-2.71+5.77*u-2.76*brow+0.37*z+0.041*flute;
    let d=vec2f(cos(a),sin(a));
    let r=0.419+0.036*flute+0.507*z+0.75*brow;
    let swell=sin(PI*u);
    let spread=0.094*flute*swell;
    let b=c+d*(r+0.63*note+spread)+vec2f(0.,0.163*brow+0.23*z*flute);
    let chin=mix(-0.381-0.71*note-0.37*z,b.y,smoothstep(0.,0.22,u));
    let tip=smoothstep(0.,0.18,u);
    let axis=mix(1.571*u,b.x,tip);
    let xy=vec2f(sign(x)*axis,chin+0.041*s.melody.x*swell);
    return Fold(strixFrame(xy),0.71+0.17*flute-0.21*z,0.571+4.1*u+0.83*flute+2.34*z);
}
fn strixOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let x=2.*u-1.;
    let q=abs(x);
    let t=s.orbit.x;
    let a=0.91+1.86*k;
    let crest=0.186+0.046*cos(2.61*PI*q+0.34*t);
    let horn=sin(a*q+0.368*sin(4.74*q+0.51*t));
    let x0=x*(0.867+0.71*k+0.38*note);
    let y=crest+horn*(0.414+0.29*k+0.187*note)+scatter*0.7;
    return strixFrame(vec2f(x0,y));
}

fn strixFan(p:vec2f,t:f32,band:f32)->vec3f{
    let w=p+vec2f(0.,0.23);
    let r=length(w);
    let a=atan2(w.y,w.x);
    let drum=s.tone.x;
    let bend=0.176*cos(3.1*r-0.41*t)+0.104*(r-1.)+0.047*s.pose.x;
    let sector=(a+bend)*5.39+0.518;
    let cell=floor(sector);
    let side=fract(sector)-0.5;
    let key=seedAt(vec2f(cell+4.7,7.81+edition(17.)));
    let note=height(127.*satur(abs(cell-1.)/8.61),0);
    let tip=1.234+0.087*drum+0.197*cos(2.71*cell+0.459*t)+0.25*key+0.17*note;
    let axis=(r-0.421)/max(0.43,tip-0.42);
    let x=side*2.;
    let y=axis;
    let bowl=sqrt(max(0.,1.-sq((y-0.459)*1.85)))*(0.916+0.051*sin(37.21*y+3.6*key));
    let vane=bowl*0.93-abs(x);
    let grain=noise3(vec3f(x*2.47,y*2.84,0.072*t+3.6*cell));
    let grain2=noise2(vec2f(cell*1.13+6.34*side,25.7*y-8.*abs(x)));
    let division=sin(148.*y-46.*abs(x)+3.74*grain+0.21*t);
    let barbs=0.18+0.37*satur(division)+0.29*grain2;
    let turquoise=vec3f(0.023,0.94,0.812);
    let cobalt=vec3f(0.103,0.095,0.934);
    let violet=vec3f(0.672,0.009,0.441);
    let gold=vec3f(1.98,0.71,0.093);
    let foil=mix(cobalt,violet,satur(0.46+0.41*cos(3.1*r+t*0.193)+0.227*grain));
    let silk=mix(foil,turquoise,0.441+0.433*sin(5.13*r-0.43*t+cell*1.41));
    let glow=pin(r-1.131,0.621)*(0.286+0.36*band)*sq(grain);
    let sky=vec3f(0.003,0.001,0.033)+glow*foil;
    let shine=0.67+0.74*note;
    let cover=smoothstep(-0.073,0.078,vane-0.033*grain2);
    let rim=pin(vane-0.061,0.047)+0.56*pin(vane-0.178,0.032);
    let rachis=pin(side,0.017)*0.58+pin(side,0.08)*0.107;
    let oval=vec2f(side*2.36,(y-0.726)*4.84);
    let jewel=length(oval);
    let a2=atan2(oval.y,oval.x);
    let fold=cos(14.*a2+1.717*grain+0.37*t);
    let eye=pin(jewel-0.612-0.056*fold,0.046)+0.52*pin(jewel-0.743,0.036);
    let flame=pin(jewel-0.376,0.126)*(0.481+0.47*fold);
    let spark=pin(length(oval-vec2f(0.063,-0.131)),0.107);
    let quill=gold*(0.302*eye+0.61*rachis*smoothstep(0.4,0.76,jewel))+0.637*flame*turquoise+0.675*spark*gold;
    let radiance=(0.327*silk*barbs+0.211*rim*silk)*smoothstep(0.351,0.551,jewel);
    let depth=smoothstep(0.468,0.777,r)*(1.-smoothstep(0.951,1.041,y));
    let backdrop=0.136*silk*sq(barbs)*(1.-cover)*depth;
    return sky+backdrop+depth*cover*shine*(quill+radiance);
}

// Small scale feathers overlap in rows. Bend each shaft in the same
// direction as its neighbours, then pick up a different band on each vane.
fn downFeathers(v:vec2f,t:f32,tint:vec3f,glance:f32)->vec3f{
    let row=floor(v.y);
    let arc=fract(v.y);
    let column=v.x+0.5*row;
    let sector=floor(column);
    let grain=seedAt(vec2f(row,sector-30.*floor(sector/30.)));
    let x=(fract(column)-0.5)*2.;
    let h=1.-0.531*x*x;
    let overlap=smoothstep(h-0.026,h+0.026,arc);
    let a=mix(x,2.*(fract(column+0.5)-0.5),overlap);
    let k=arc-overlap;
    let z=k+0.531*a*a;
    let shadow=smoothstep(-0.382,0.711,z);
    let midrib=pin(a,0.061);
    let barbs=sin(31.7*k+3.613*a*a+11.2*abs(a));
    let oval=vec2f(a*1.3,(k-0.526)*1.79);
    let eye=length(oval);
    let cover=pin(eye-0.426,0.102)*0.161;
    let rim=pin(z-0.871,0.047)+0.511*pin(z-0.728,0.036);
    let edge=0.137*rim+cover;
    let gold=vec3f(1.362,0.614,0.097);
    let gloss=mix(tint,gold,0.321+0.301*cos(0.357*t+1.95*grain+TAU*1.5*v.x));
    let hue=tint*(0.113+0.164*grain+0.11*barbs+0.228*midrib);
    return shadow*glance*(hue+gloss*edge);
}

fn strixGaze(p:vec2f,t:f32,side:f32,life:f32)->vec3f{
    let h=0.5+0.37*sin(0.263*t+0.639)+0.119*s.climate.x;
    let red=vec3f(1.47,0.123,0.018);
    let mint=vec3f(0.071,1.49,0.942);
    let gold=vec3f(1.83,0.741,0.083);
    let sea=vec3f(0.011,0.38,1.16);
    let outer=mix(red,sea,smoothstep(0.34,0.82,h));
    let inner=mix(gold,mint,smoothstep(0.52,0.913,h));
    let aim=vec2f(side*(0.079*sin(0.518*t+0.29)+0.061*s.stereo.x)-0.069,
        0.062*s.melody.x+0.04*cos(t*0.73));
    let eye=p-aim;
    let r=length(eye);
    let a=atan2(eye.y,eye.x);
    let note=height(127.*satur(0.5+0.5*cos(a*3.-0.39*t)),0);
    let dark=0.446+0.113*s.tone.x+0.067*s.feeling.w+0.041*cos(0.481*t);
    let furl=0.067*cos(6.*a+0.49*t+3.*r)+0.031*sin(12.*a-0.36*t);
    let detail=1.-smoothstep(1.08,2.77,61.*fieldPixel()/(0.262*max(0.17,r)));
    let strands=detail*sin(61.*a+2.2*cos(9.*a+0.29*t)+5.1*r);
    let seed=cos(35.*a-0.271*t+0.839*strands);
    let ripple=cos(32.*r+2.*seed+3.6*strands);
    let petal=sq(0.54+0.443*strands);
    let mesh=weaveCloud(eye*8.7+vec2f(0.09*t,0.));
    let val=0.096+0.073*seed+0.316*petal+0.051*ripple+0.187*sq(mesh);
    let flare=pin(r-dark-0.061-furl,0.017);
    let iris=mix(inner,outer,smoothstep(dark,0.943,r+furl));
    let shade=smoothstep(dark-0.007,dark+0.014,r)*(1.-smoothstep(0.846,1.018,r));
    let color=iris*val*(1.+0.86*note)+inner*flare*(0.659+0.38*s.kit.z);
    let glow=pin(r-dark,0.011)*gold+pin(r-0.918,0.013)*inner*0.631;
    let pupil=vec3f(0.003,0.001,0.018)+sea*0.016*pin(r-dark*0.73,0.029);
    let glass=mix(pupil,color,shade)+glow*0.357;
    let edge=vec2f(p.x*side,p.y);
    let spec=pin(length(edge-vec2f(-0.39,0.276)),0.054)+pin(length(edge-vec2f(-0.226,0.369)),0.024)*0.892;
    let pool=vec3f(1.85,1.51,1.237)*(spec*1.96+0.113*pin(length(edge+vec2f(0.344,-0.313)),0.19));
    let lower=pin(length(edge-vec2f(0.01,0.166))-1.021,0.033)*smoothstep(0.12,0.81,-p.y);
    return glass*life*(0.731-0.42*p.y)+pool+0.31*inner*lower;
}

fn strixFace(p:vec2f,t:f32,side:f32,band:f32,base:vec3f)->vec3f{
    let eye=strixEye();
    let v=p-eye;
    let d=length(v);
    let theta=atan2(v.y,v.x);
    let plumage=noise2(vec2f(17.4*p.x,13.991*p.y+1.271*p.x));
    let upper=0.609+0.279*smoothstep(0.54,0.95,p.x)+0.069*cos(5.614*p.x)+0.056*plumage;
    let tuft=0.079*smoothstep(0.24,0.99,p.y)*p.x+0.043*sin(18.3*p.y+2.31*plumage)*p.y;
    let edge=0.934-0.43*sq(p.y+0.113)-0.089*max(0.,p.y)+tuft;
    let crown=min(upper-p.y,edge-p.x+0.218*smoothstep(0.3,0.86,p.y));
    let heart=0.608+p.y-0.668*sq(p.x)+0.039*plumage+0.036*cos(p.x*13.6);
    let boundary=min(crown,heart);
    let jade=vec3f(0.012,0.648,0.548);
    let topaz=vec3f(1.61,0.558,0.091);
    let coal=vec3f(0.016,0.004,0.045);
    let violet=vec3f(0.371,0.043,0.677);
    let lapis=vec3f(0.033,0.123,0.511);
    let gleam=pin(boundary,0.029)*jade*(0.061+0.129*band);
    if boundary< -0.116{return base+gleam;}
    let grain=weaveCloud(p*6.1+vec2f(0.73,0.09*t));
    let vein=sin(12.*theta+5.*d+0.62*t+3.947*grain);
    let ridge=0.45+0.39*vein+0.159*cos(9.*theta-2.03*d+0.24*t);
    let angle=theta+0.711*d+0.062*sin(9.*d+0.514*t);
    let quill=0.5+0.5*cos(54.*angle+2.65*grain);
    let barb=0.5+0.5*sin(127.*angle+4.6*vein+16.*d);
    let pearly=mix(lapis,jade,satur(ridge));
    let dye=mix(pearly,violet,sq(satur(0.46+0.51*cos(10.12*d-0.36*t))));
    let feathers=dye*(0.077+0.411*sq(quill)+0.231*barb+0.672*sq(grain));
    let relief=pin(boundary-0.014,0.0071)+0.529*pin(boundary-0.042,0.0041);
    let uv=vec2f((30./TAU)*theta+1.73*d+0.46*sin(16.*d),7.68*d+0.11*vein);
    let down=downFeathers(uv,t,pearly,0.68+0.47*grain);
    var mask=feathers*(0.163+0.346*smoothstep(0.,0.14,boundary))+down;
    mask+=relief*mix(jade,topaz,grain)*(0.114+0.24*grain);
    let crownAxis=p.y-0.16-0.83*p.x+0.219*p.x*p.x;
    let channel=crownAxis+0.107*cos(3.71*p.x-0.078*t);
    let central=length((p-vec2f(0.,0.439))*vec2f(1.,0.94));
    let pattern=sin(17.*atan2(p.y-0.439,p.x)+t*0.369);
    let star=pin(central-0.132-0.019*pattern,0.0071)+pin(central-0.097,0.012);
    let stone=pin(central-0.049,0.019)*vec3f(0.061,0.41,1.1);
    mask+=pin(channel,0.021)*(0.52*jade+0.094*topaz);
    let opal=pin(central,0.013)*vec3f(1.332,1.163,0.171);
    mask*=0.11+0.89*smoothstep(0.086,0.148,central);
    mask+=pin(channel-0.109,0.0069)*topaz*0.312+star*topaz*0.396+stone+opal;
    let ring=d-0.271-0.017*cos(5.*theta-0.487*t);
    let dim=1.-smoothstep(0.016,0.105,ring);
    let wax=pin(ring-0.056,0.014)+0.61*pin(ring-0.086,0.0061);
    let jewels=pin(ring-0.081,0.021)*sq(0.41+0.59*sin(36.*theta+1.33*vein));
    mask=mix(mask,coal,dim)+wax*mix(jade,topaz,satur(ridge))*0.72+topaz*jewels;
    let tension=0.181*s.tone.x+0.103*s.feeling.z+0.083*s.lead.w;
    let blink=smoothstep(0.992,1.,sin(0.814*t+0.359*sin(0.302*t)));
    let eyePos=v/0.262;
    let lens=length(eyePos);
    let breath=satur(0.124+0.51*s.lead.z+0.267*s.climate.x+0.176*s.melody.x);
    let raised=mix(0.453,0.841,breath)+tension;
    let arc=raised+mix(0.551,0.25,breath)*eyePos.x-0.292*sq(eyePos.x);
    let sleep=-0.217+0.223*sq(eyePos.x)+0.089*eyePos.x;
    let top=mix(arc,sleep,blink);
    let lower=mix(-1.,sleep+0.043,blink);
    let line=min(top-eyePos.y,eyePos.y-lower);
    let rim=1.-lens;
    let sight=smoothstep(-0.016,0.016,min(rim,line));
    let lidBrow=top-eyePos.y;
    let lidMask=smoothstep(-0.89,-0.4,rim);
    let upperFan=1.-smoothstep(0.017,0.172,lidBrow);
    let plum=feathers*0.233+0.835*down;
    let fine=pin(lidBrow+0.213,0.039)+0.52*pin(lidBrow+0.364,0.016);
    let shadow=smoothstep(-0.572,-0.03,lidBrow);
    let silk=noise2(vec2f(eyePos.x*4.23,lidBrow*9.67));
    let plate=mix(lapis,jade,0.23+0.62*silk);
    let crownLight=plate*(0.09+0.11*silk)*pin(lidBrow+0.477,0.42);
    let tint=0.551+0.381*cos(6.9*eyePos.x+0.431*t);
    let brow=(0.356+0.487*shadow)*plum+fine*topaz*(0.153+0.267*plumage)+crownLight*tint;
    mask=mix(mask,brow,lidMask*upperFan);
    let coalLine=pin(eyePos.y-lower,0.066);
    mask+=0.364*pin(lidBrow,0.028)*topaz*lidMask;
    mask+=blink*(1.-smoothstep(0.71,1.09,lens))*(plate*(0.19+0.261*coalLine));
    mask+=pin(rim+0.021,0.019)*mix(topaz,jade,shadow)*satur(line*5.)*0.427;
    if sight>0. {
        let highlight=smoothstep(-0.331,0.4,lidBrow);
        let life=0.31+0.69*highlight;
        let eyeLight=strixGaze(eyePos,t,side,life);
        mask=mix(mask,eyeLight,sight);
    }
    return mix(base,mask,smoothstep(-0.037,0.037,boundary))+gleam;
}
fn strixBeak(p:vec2f,t:f32,base:vec3f)->vec3f {
    let h=satur((0.012-p.y)/0.416);
    let y=-p.y;
    let top=0.071-3.65*sq(p.x);
    let z=top-p.y;
    let width=(0.127+0.014*cos(4.9*h))*(1.-pow(h,1.16));
    let edge=min(min(width-p.x,0.407-y),z);
    let gold=vec3f(1.727,0.531,0.066);
    let flame=pin(edge,0.017)*gold*0.121;
    if edge< -0.092{return base+flame;}
    let u=p.x/max(width,0.021);
    let shade=satur(1.-sq(u))*(0.741+0.221*cos(7.12*u+0.141*t));
    let sheen=0.221*pin(u-0.57+0.063*cos(5.*h),0.141)+0.961*pin(u-0.09,0.039);
    let shadow=vec3f(0.193,0.018,0.018);
    let amber=mix(shadow,gold,sq(shade))*(0.334+0.184*h);
    let highlight=vec3f(1.57,1.16,0.49)*(sheen+pin(edge,0.0041)*0.37);
    let nostril=pin(length((p-vec2f(0.089,-0.033))*vec2f(1.,0.63)),0.0091);
    let gilded=(amber+highlight)*(1.-0.93*nostril);
    return mix(base,gilded,smoothstep(-0.004,0.004,edge))+flame;
}
@fragment fn strix(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,12u);
    if q.gain<=0.{return vec4f(0.);}
    let t=s.orbit.x;
    let xy=turn(q.p-strixRest(),-strixIncline())/strixScale();
    let p=vec2f(abs(xy.x),xy.y);
    let side=sign(xy.x);
    let fan=strixFan(p,t,q.band);
    let r=length(p);
    let angle=atan2(p.x,-p.y);
    let emerald=vec3f(0.017,0.516,0.431);
    let aqua=vec3f(0.086,0.378,1.091);
    let silk=-0.81*p.y+0.443*p.x+0.107*sin(4.23*p.x+0.28*t);
    let note=height(satur(angle*0.83)*127.,0);
    let bib=mix(aqua,emerald,0.58+0.42*cos(5.86*r-t*0.371));
    let torso=vec2f(5.9*p.x+0.264*cos(4.3*p.y+t*0.267),5.32*silk);
    let shawl=downFeathers(torso,t,bib,0.512+0.54*noise2(torso*0.87));
    let near=smoothstep(0.11,0.47,-p.y)*(1.-smoothstep(0.161,1.16,p.x));
    let breast=mix(fan,shawl*(0.62+0.619*note),near);
    let owl=strixFace(p,t,side,q.band,breast);
    let focus=strixBeak(p,t,owl);
    let opal=dust(18.*q.p-vec2f(0.,t*0.71),t)*vec3f(0.819,0.502,0.152);
    return expose(q,focus+opal);
}
