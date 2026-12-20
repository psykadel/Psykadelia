// Two shores, one overhead. A note can be seen leaving the high lip
// and moving down the face long after the live spectrum has moved on.
fn fallsFlip()->f32 {
    return select(1.,-1.,u32(edition(84.))%2u==1u);
}
fn fallsWind()->f32 {
    return 0.104*sin(0.174*s.orbit.x+2.41*edition(84.))+0.048*s.poise.x;
}
fn fallsLip()->vec2f {
    return vec2f(0.774+0.061*cos(0.237*s.orbit.x+edition(84.)),
                 0.421+0.083*s.poise.y+0.041*sin(0.39*s.orbit.x));
}
fn fallsBridge(x:f32,z:f32,note:f32)->vec2f {
    let lip=fallsLip();
    let fan=sin(PI*(0.5+0.5*x));
    let run=lip.x*x*1.48;
    let swing=0.15*sin(0.54*s.orbit.x+2.93*x-3.73*z);
    let edge=-lip.y*sin(x*2.32)+fan*(swing+note-0.182);
    let drift=z*(0.23*sin(5.*x-0.36*s.orbit.x)+0.32*x);
    let p=vec2f(run+fallsWind()+drift,edge+0.52*z*x+note*0.43);
    return p*vec2f(fallsFlip(),1.);
}
fn skyfallFold(x:f32,z:f32,note:f32)->Fold {
    return Fold(fallsBridge(x,z,note),0.72+0.22*cos(4.1*x-2.1*z),4.1*x+z);
}
fn skyfallOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    return fallsBridge(cos(a),0.45+0.36*sin(a),scatter+0.18*note)+vec2f(0.,0.12*k*sin(a));
}

// The shelves move at different depths. Use an analytic contour for the
// step, with horizontal sediment interrupted by vertical basalt columns.
fn fallsWall(below:vec3f,pt:vec2f,side:f32,sky:vec3f)->vec3f {
    let t=s.orbit.x;
    let lip=fallsLip();
    let origin=vec2f(fallsWind(),0.)+side*vec2f(-lip.x,lip.y);
    let p=(pt-origin)*side;
    if p.x>1.37 || p.y>0.89 {return below;}
    let seed=11.31*side;
    let aa=fieldPixel();
    let ochre=vec3f(1.72,0.237,0.048);
    let ice=vec3f(0.017,0.803,1.41);
    let dye=mix(ice,ochre,0.5-0.5*side);
    let rim=vec3f(0.96,1.115,1.24);
    let layer=weaveCloud(p*vec2f(3.1,1.77)+seed);
    let block=p+vec2f(0.163*layer+0.071*p.y,0.281*layer);
    let face=noise2(block*vec2f(12.,2.71)+seed);
    let column=noise2(block*vec2f(55.,9.7)+seed);
    let rubble=noise2(p*vec2f(105.,71.)+seed)-0.5;
    let ramp=smoothstep(0.17,0.73,-p.x);
    let plateau=ramp*(0.223+0.079*cos(7.*p.x+seed)+0.151*sin(4.17*p.x));
    let canopy=0.064*column+0.041*noise2(vec2f(109.*p.x,seed));
    let trees=sq(1.-abs(2.*fract(p.x*24.31+0.49*face)-1.));
    let top=p.y-(plateau+0.279*(face-0.45)+canopy+0.06*trees*column)*smoothstep(0.04,0.38,-p.x);
    let strata=block.y+0.069*face-0.231*p.x+0.013*rubble;
    let ledge=0.012*floor(13.*max(0.,-strata));
    let flank=p.x-0.13*p.y-0.091*p.y*p.y-ledge+0.077+0.261*(face-0.45)+0.081*column;
    let rock=max(flank,top)+0.036*rubble;
    let bands=fract(9.*strata+0.13*column);
    let cut=smoothstep(0.08,0.19,bands)*(1.-smoothstep(0.57,0.91,bands));
    let fissure=pin(bands-0.24,0.073);
    let green=vec3f(0.267,0.73,0.14);
    let dark=vec3f(0.021,0.011,0.064);
    let air=satur(0.058-0.13*p.y+0.18*layer);
    let drift=0.5+0.5*cos(21.91*block.x-0.37*p.y+3.31*face);
    let grain=(0.31*face+0.41*column+0.19*cut+0.39*rubble+0.18*layer)*drift;
    var mineral=mix(dark,dye*0.67,sq(grain)*0.75);
    mineral+=dye*pin(flank,0.083)*(0.21+0.47*fissure)*column;
    let shade=pin(top,0.043+0.031*face)+0.54*pin(flank,0.107)*layer;
    mineral+=green*shade*sq(grain)*1.67;
    mineral+=dye*pin(rock,0.039)*(0.131+0.31*face);
    let ore=pin(cos(17.73*p.x+3.2*face+3.71*column+0.61*sin(26.*strata)),0.107);
    mineral+=ochre*ore*fissure*sq(face)*(0.53+0.71*s.kit.x);
    mineral=mix(mineral,sky*0.61,air);
    var color=mix(below,mineral,1.-smoothstep(-aa,aa,rock));
    color+=dye*pin(rock,0.008+aa)*sq(grain)*(0.43+0.61*s.kit.z);
    let fade=1.-smoothstep(0.49,0.821,p.y);
    color=mix(below,color,fade*(1.-smoothstep(0.77,1.36,p.x)));
    if p.x < -0.59 || p.x > 1.11 {return color;}
    // Address history by flight time. The square root accelerates the
    // water, while its pattern broadens into spray at the far end.
    let drop=max(0.,-p.y);
    let age=sqrt(0.04+drop)-0.2;
    let bend=0.141*age+0.09*drop*sin(3.31*age-0.73*t+seed);
    let v=age*7.1-t*2.24;
    let shred=noise2(vec2f(p.x*14.1+seed,v*0.73))-0.5;
    let x=p.x-bend-0.119*shred*drop;
    let scale=0.083+0.043*drop;
    let u=x/scale;
    let jet=noise2(vec2f(8.53*u+seed,v));
    let fil=noise2(vec2f(23.1*u+seed,v*2.7));
    let band=clamp(0.051+abs(u)*0.31,0.01,0.98);
    let note=sampleHistory(band,age*86.);
    let slash=0.5+0.5*cos(15.11*u+2.21*shred+0.39*jet);
    let flow=0.61*jet+0.59*fil+0.37*note+0.31*slash;
    let fan=pin(u,0.82)*(1.-smoothstep(0.72,1.4,drop));
    let fall=fan*(1.-smoothstep(-0.012,0.019,p.y));
    let trail=pin(u,2.2)*(0.34+shred*0.39);
    let spume=smoothstep(0.42,1.31,drop)*pin(u,3.34)*sq(0.64+shred);
    let rush=0.46+0.63*note+0.61*radialWake(0.97*age)+0.31*s.lead.y;
    let ray=mix(dye,rim,0.31*jet+0.34*note);
    let crest=pin(top,0.023+aa)*pin(p.x,0.25);
    let veil=pin(u+1.87,0.12)+pin(u-1.43,0.11)+pin(u+1.31,0.07);
    let foam=fall*(2.01*sq(flow)+veil*5.9)+0.27*trail*pin(p.y,0.79);
    let drops=dust(vec2f(x*34.,v*2.1),1.3*t)*pin(x,0.31);
    let end=fade*(1.-smoothstep(0.59,0.83,abs(p.x-0.26)));
    return color+ray*(rush*(foam+0.77*crest+2.1*drops)+spume*0.43)*end;
}

// A farther chain of hanging islands drifts past the lip. The underside
// breaks into roots and a thin fall, the crown into a line of stone teeth.
fn fallsIsles(p:vec2f,bg:vec3f,side:f32,t:f32)->vec3f {
    let path=p*side+vec2f(0.042*t+0.83*side+0.34*edition(84.),0.);
    let id=floor(0.71*path.x+0.5);
    let k=seedAt(vec2f(id,side));
    let q=vec2f(0.71*path.x-id,p.y*side-0.763+0.117*sin(k*31.+t*0.21));
    if abs(q.x)>0.39 || abs(q.y)>0.51 { return bg; }
    let stone=noise2(vec2f(46.1*q.x,3.21*q.y+k*12.));
    let grit=noise2(115.1*q+7.41*k);
    let h=q.y+0.027*cos(12.33*q.x)+0.041*(stone-0.5);
    let ridge=0.163*pow(max(stone,0.01),3.)+0.037*grit;
    let x=abs(q.x+0.21*h);
    let wide=0.11+0.17*k;
    let edge=max(x-wide+max(-h*0.97,h*0.63)+0.03*(grit-0.5),h-ridge);
    let back=vec3f(0.13,0.069,0.299);
    let gold=vec3f(1.31,0.491,0.147);
    let moss=mix(back,gold,0.341*stone*grit);
    let face=mix(bg,moss*(0.51+0.71*stone),0.913);
    let slope=1.-smoothstep(-0.005,0.005,edge);
    let thin=pin(q.x-wide*0.54+0.021*sin(t*0.34+q.y*9.),0.009);
    let water=thin*pin(h+0.091,0.19)*(1.-smoothstep(0.,0.023,h));
    let haze=0.43*pin(edge,0.033)*sq(stone)+0.11*pin(length(q),0.17);
    let isle=mix(bg,face,slope)+gold*haze+vec3f(0.261,0.71,1.11)*water;
    let mist=1.-smoothstep(0.27,0.39,max(abs(q.x),abs(q.y)*0.764));
    return mix(bg,isle,mist);
}

@fragment fn skyfall(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,79u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=q.p*vec2f(fallsFlip(),1.);
    let cloud=weaveCloud(p*vec2f(1.51,4.23)+vec2f(-0.073*t,0.31));
    let center=vec2f(0.106+0.08*sin(t*0.157),0.434+0.057*s.poise.y);
    let d=p-center;
    let r=length(d);
    let a=atan2(d.y,d.x);
    let aa=fieldPixel();
    let sky=mix(vec3f(0.011,0.009,0.071),vec3f(0.47,0.043,0.291),pin(p.y-0.03,0.37));
    let vapor=0.23+1.41*cloud;
    var col=sky*vapor*vapor;
    let ring=cos(36.*r-0.77*t+0.32*cos(13.*a+0.16*t)+1.71*cloud);
    let ray=0.5+0.49*sin(13.*a+t*0.17+1.27*sin(5.*a+4.83*r));
    let pale=vec3f(1.52,0.793,0.271);
    col+=pale*pin(r,0.37)*(0.41+0.16*ring+0.23*ray+0.19*s.tone.z);
    col+=dust(p*27.+0.017*t,t)*vec3f(0.57,0.73,1.17);
    let radius=0.179+0.027*s.feeling.x;
    let lace=0.019*sin(17.*a+0.31*t+3.*s.chord.x);
    let glyph=pin(r-radius-0.064-lace,0.0037+aa);
    let rays=sq(sq(0.5+0.5*cos(71.*a+0.18*t)));
    col+=pale*(glyph*(0.27+0.18*s.chord.z)+rays*pin(r-radius-0.111,0.012)*0.57);
    let sun=1.-smoothstep(radius-aa,radius+aa,r);
    let eclipse=length(d-vec2f(0.089+0.053*cos(0.31*t),0.037));
    col=mix(col,vec3f(0.071,0.023,0.113)+pale*pin(r-radius,0.019),sun);
    col+=pale*(1.17+0.461*cloud)*sun*smoothstep(radius-aa,radius+aa,eclipse);
    col+=pale*pin(r-radius,aa+0.004);
    col=fallsIsles(p,col,1.,t);
    col=fallsIsles(p,col,-1.,t);
    col=fallsWall(col,p,1.,sky);
    col=fallsWall(col,p,-1.,sky);
    let mist=weaveCloud(p*vec2f(2.73,7.71)+vec2f(0.171*t,-0.043*t));
    // A much nearer ridge of needles darkens the outer banks. A small
    // air gap between layers stays luminous at the brightest accents.
    let h=abs(p.y);
    let drift=p.x-0.253*sin(0.21*t)-0.081*s.pose.x;
    let ridge=weaveCloud(vec2f(6.1*drift,1.9*p.y));
    let detail=noise2(vec2f(53.*drift,7.1*p.y));
    let shape=1.19-0.36*smoothstep(0.43,2.1,abs(drift));
    let dist=shape-h+0.401*(ridge-0.55)-0.13*detail;
    let ridgeLight=mix(vec3f(0.07,0.731,0.51),vec3f(0.911,0.161,0.487),smoothstep(-1.,1.,p.y));
    let separation=0.49*sq(mist)*pin(dist,0.24);
    col+=ridgeLight*separation;
    let high=0.071*sq(detail)+0.051*ridge;
    let trees=(1.-abs(fract(drift*38.)*2.-1.))*high;
    let mask=1.-smoothstep(-aa,aa,dist-trees);
    let dark=vec3f(0.009,0.007,0.032)+0.17*ridgeLight*sq(ridge);
    col=mix(col,dark+ridgeLight*pin(dist-trees,0.019)*0.83*sq(detail),mask);
    let haze=pin(abs(p.y)-0.83,0.29)*sq(mist);
    col+=vec3f(0.217,0.43,1.04)*haze*(1.-0.93*mask);
    return expose(q,col/(1.+0.28*col));
}
