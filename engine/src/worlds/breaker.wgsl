// Breaker • a curving fan of notes becomes a wave seen from inside.
// Put the bass at the falling lip. Each octave draws a different trail
// across the water and the second channel spills over the other side.
struct Surf { axis:vec2f, scale:vec2f, moon:vec2f, radius:f32, slide:f32, side:f32 }
fn breakerAxis()->Surf{
    let t=s.orbit.x;
    let side=select(1.,-1.,sin(2.4*edition(22.))< -0.27);
    let swirl=TAU*fract(s.wheel.z/8.);
    let center=vec2f(-0.123+0.173*sin(swirl)+0.074*s.pose.x,0.021+0.081*cos(swirl)+0.083*s.melody.x);
    let scale=vec2f(1.19+0.111*cos(swirl-0.78),0.91+0.117*s.chapter.w);
    let sun=vec2f(0.813+0.161*cos(0.19*t),0.259+0.113*sin(swirl-0.174));
    let radius=0.217+0.041*s.poise.z+0.024*s.tone.x;
    return Surf(center,scale,sun,radius,swirl,side);
}
fn surfFan(a:f32)->f32{
    let q=max(0.,a-2.211);
    return 1.63*q*q/(0.73+q);
}
fn surgeR(a:f32,t:f32)->f32{
    let pulse=s.chapter.w+0.37*s.pose.y;
    let v=0.251+a*(0.211+0.021*a);
    let comb=0.024*sin(7.12*a+1.43*t)+0.031*cos(4.21*a+0.37*t);
    return v+(0.058*pulse+comb)*smoothstep(-0.749,1.32,a);
}
fn breakerFold(x:f32,z:f32,note:f32)->Fold{
    let f=breakerAxis();
    let t=s.orbit.x;
    let arc=1.23-2.31*x+0.36*z;
    let ray=vec2f(cos(arc),sin(arc));
    let shell=surgeR(arc,t)+0.38*surfFan(arc);
    let curl=sin(3.1*arc+4.29*z+0.87*t);
    let k=0.43+0.17*curl;
    let shape=0.29*smoothstep(-0.58,1.39,arc)+0.26;
    let flume=(0.064+shape*note)*(1.-0.43*z);
    let r=shell-0.071-z*(0.069+0.319*shell)+z*k*0.164*curl;
    let e=turn(ray,-0.49+0.133*curl)*flume;
    let pos=f.axis+f.scale*(ray*r+e);
    let fine=mix(pos,vec2f(pos.x,0.179*cos(4.87*pos.x+2.19*z+0.59*t)-0.47),smoothstep(0.84,1.21,z));
    return Fold(fine*vec2f(f.side,1.),0.69+0.187*curl-0.169*z,2.77+1.67*arc-2.16*z+0.54*curl);
}
fn breakerOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let f=breakerAxis();
    let a=TAU*u;
    let wave=0.023*sin(9.*a+0.47*s.orbit.x+k*2.1);
    let q=f.moon+vec2f(cos(a),sin(a))*(f.radius+0.127*k+wave+0.19*note+0.19*scatter);
    return q*vec2f(f.side,1.);
}

fn dawn(p:vec2f,f:Surf,t:f32)->vec3f{
    let sun=p-f.moon;
    let r=length(sun);
    let theta=atan2(sun.y,sun.x);
    let warm=vec3f(1.49,0.466,0.077);
    let flame=vec3f(1.27,0.082,0.031);
    let orange=mix(flame,warm,satur(0.47+0.51*sin(2.1*p.x+0.28*t)));
    let zenith=vec3f(0.007,0.011,0.097);
    let pale=vec3f(0.411,0.038,0.29);
    let away=smoothstep(0.031,1.07,p.y);
    let haze=mix(orange*0.341,pale*0.61,smoothstep(0.,0.761,r));
    let sky=mix(haze,zenith,away);
    let stripes=cos(theta*19.+0.117*t);
    let ribs=0.063*sq(0.5+0.49*stripes)*(1.-smoothstep(0.,1.43,r));
    let halo=pin(r-f.radius,0.184)*warm;
    let rays=orange*ribs+halo*0.231;
    let bend=0.137*cos(2.3*p.x+t*0.219)+0.14*noise2(p*vec2f(1.17,3.)-0.127*t);
    let air=vec2f(1.43*p.x-t*0.106,(p.y-bend)*6.1);
    let mist=weaveCloud(air);
    let sheet=0.31+0.284*cos(9.71*mist-1.71*p.x);
    let clouds=smoothstep(0.493,0.73,mist);
    let fog=mix(pale,warm,satur(0.97-0.91*r));
    let relief=pin(mist-0.587,0.014)+0.41*pin(mist-0.641,0.021);
    let cloud=fog*(0.47*sq(sheet)+0.149*relief)*clouds;
    let disc=1.-smoothstep(f.radius-0.004,f.radius+0.007,r);
    let edge=pin(r-f.radius,0.006);
    let lamp=mix(vec3f(1.391,0.117,0.047),vec3f(2.61,1.526,0.329),satur(0.613+1.871*sun.y));
    let lines=pin(fract(19.*sun.y+0.213*sin(7.*sun.x))-0.481,0.081);
    let fire=lamp*(0.733+0.16*lines)+0.31*warm*edge;
    let lit=mix(sky+rays,fire,disc);
    let distant=0.121+0.31*noise2(vec2f(1.87*p.x,71.13))+0.107*noise2(vec2f(4.93*p.x,9.71));
    let horizon=-0.131+distant*0.49+0.02*noise2(vec2f(27.*p.x,19.183));
    let cliff=vec3f(0.061,0.013,0.116)+0.119*warm*pin(p.x-f.moon.x,0.491);
    let background=mix(cliff,lit*(1.-0.317*clouds)+cloud,smoothstep(horizon-0.002,horizon+0.002,p.y));
    let flare=pin(p.x-f.moon.x,0.327);
    let blue=vec3f(0.023,0.013,0.109);
    let veil=0.079*noise2(vec2f(3.47*p.x,-8.21))+0.034*noise2(vec2f(17.71*p.x,16.));
    let ridge=-0.127+veil+0.047*sin(4.34*p.x+1.57);
    let shadow=blue+0.078*warm*flare+0.41*flame*pin(p.y-ridge,0.003);
    let hills=mix(shadow,background,smoothstep(ridge-0.003,ridge+0.001,p.y));
    let mistline=pin(p.y+0.111,0.017);
    let last=0.037*flame*mistline;
    return hills+last;
}
fn oceanLight(p:vec2f,f:Surf,t:f32)->vec3f{
    let warm=vec3f(1.61,0.433,0.071);
    let hot=vec3f(1.611,0.893,0.327);
    let sky=vec3f(0.041,0.077,0.219);
    let sea=vec3f(0.011,0.004,0.073);
    let heightBand=max(0.,-p.y-0.107);
    let shift=0.59+heightBand;
    let ice=vec2f(p.x*12.1,131.*p.y-0.341*t);
    let grain=weaveCloud(ice/shift+vec2f(t*0.331,0.));
    let trail=p.x-f.moon.x+0.137*(grain-0.5);
    let d=pin(trail,0.137+0.261*heightBand);
    let dusted=pow(satur(grain+0.113),3.);
    let shine=pin(grain-0.681,0.031);
    let water=mix(sea,sky,dusted);
    let reflected=mix(warm,hot,sq(d))*(0.33*dusted+1.39*d*dusted+0.27*shine);
    let ripple=0.5+0.5*cos(171.*p.y+0.381*t+2.71*grain);
    let wet=water+reflected*pin(heightBand*0.81,0.353)*(0.59+0.59*ripple);
    return wet+0.169*hot*pin(heightBand,0.0061)*(0.31+0.71*d);
}
fn reflections(p:vec2f,f:Surf,t:f32)->vec3f{
    if p.y< -0.106{return oceanLight(p,f,t);}
    return dawn(p,f,t);
}

// Streaks travel toward the lip in the local coordinates of the curl.
// The inner face passes from transmitted jade to a sunlit line of foam.
fn surfInk(a:f32,y:f32,h:f32,top:f32,t:f32,beam:f32)->vec3f{
    let sea=vec3f(0.005,0.021,0.117);
    let indigo=vec3f(0.061,0.019,0.384);
    let cyan=vec3f(0.007,0.493,0.793);
    let green=vec3f(0.029,0.861,0.563);
    let white=vec3f(1.03,1.31,1.154);
    let ruby=vec3f(1.47,0.367,0.073);
    let gold=vec3f(1.161,0.77,0.326);
    let light=mix(cyan,green,satur(0.44+0.281*cos(1.41*a-0.217*t)+0.29*beam));
    let water=vec2f(3.47*a+1.613*t,h*19.721);
    let vein=weaveCloud(water+vec2f(0.43*sin(7.7*a-0.71*t),h));
    let ripple=weaveCloud(water*vec2f(2.61,1.47)+1.417*vein);
    let skin=noise2(vec2f(a*43.71+4.51*t,h*67.21)+3.31*vein);
    let stream=h+0.053*vein+0.027*sin(5.837*a+0.717*t-3.847*h)+0.019*ripple;
    let long=0.53+0.423*sin(69.15*stream+0.673*vein);
    let grooves=pin(sin(37.*stream),0.17)+0.587*pin(cos(96.7*stream),0.187);
    let echo=0.51+0.481*cos(6.*stream+0.53*t);
    let spark=pin(stream-0.159-0.183*echo-0.131*vein,0.011)*sq(vein);
    let tone=0.041+0.33*sq(vein)*long+0.079*grooves+0.217*pin(h-0.791,0.179);
    let pearl=pow(satur(vein+0.31*ripple),4.);
    let film=mix(sea*0.43,indigo*0.37,0.51*echo)+tone*light*(0.31+0.83*ripple);
    let reflection=0.19*pearl*pin(h-0.009,0.391);
    let gloom=0.237+0.81*smoothstep(0.031,0.911,h);
    let deep=film*gloom+reflection*mix(ruby,light,vein);
    let lines=pin(h-0.873-0.107*vein,0.016);
    let blade=pin(stream-0.137-0.17*sin(a*4.731+0.31*t),0.041);
    let tide=vec3f(0.069,0.477,1.143)*(0.17*blade+0.179*pin(h-0.314,0.227))*pearl;
    let lace=satur(0.947*pearl+1.213*sq(skin)+0.319*sq(vein));
    let foam=pin(y,0.021+0.107*sq(vein));
    let rind=pin(abs(y)-0.127*sq(vein),0.009);
    let foamLight=mix(white,gold,0.41*sq(sin(4.18*a+0.171*t)));
    let crest=foamLight*(foam*(0.151+0.981*lace)+0.39*rind+0.31*lines);
    let rim=light*(0.147+0.514*pearl)*pin(h-0.017,0.079);
    let trim=gold*(0.71*spark+0.144*sq(grooves)*sq(vein))*(0.53+0.579*beam);
    let fire=smoothstep(0.17,0.63,beam+0.171*s.kit.y);
    let cry=mix(vec3f(0.671,0.019,1.16),vec3f(0.019,1.241,0.649),satur(0.54+0.457*cos(9.*h+0.217*t)));
    let livid=0.451*s.lead.z+0.31*s.diction.y;
    let sparks=cry*(0.161+fire+livid)*(0.141*grooves*sq(vein)+0.211*ripple*pow(vein,3.));
    let jewels=sparks*(1.-smoothstep(0.57,0.97,h));
    return deep+rim+crest*top+trim+tide+jewels+light*lace*pearl*0.147;
}
fn breakerSurface(p:vec2f,f:Surf,t:f32)->vec3f{
    let uv=(p-f.axis)/f.scale;
    let angle=atan2(uv.y,uv.x);
    let a=select(angle,angle+TAU,angle< -1.27);
    let fan=surfFan(a);
    let shell=surgeR(a,t)+fan;
    let rad=length(uv);
    let edge=rad-shell;
    let band=127.*satur(abs(a-1.23)/2.31);
    let volume=height(band,0);
    let peak=pin(a-1.48,1.281);
    let rain=vec2f(3.91*a+1.19*t+edge*2.88,13.*edge+0.37*t);
    let lace=weaveCloud(rain);
    let scales=noise2(vec2f(79.13*a+7.41*edge+7.34*t,61.7*edge));
    let drift=2.61*lace+1.49*scales;
    let wave=cos(16.1*a+1.944*t+drift+edge*7.61);
    let ruffle=(0.047*wave+0.193*(lace-0.39)+0.093*(scales-0.36)+0.099*volume)*peak;
    let crest=shell+ruffle;
    let width=(0.161+0.093*a+0.0145*a*a)*smoothstep(-0.79,1.17,a);
    let baseRadius=shell-width-fan;
    let hollow=baseRadius+(0.019*wave+0.061*(lace-0.5))*peak+0.061*fan;
    let storm=max(max(rad-crest,hollow-rad),(-0.83-a)*0.263);
    let foam=vec3f(0.071,0.914,1.276);
    var canvas=vec3f(0.);
    if storm>0.{
        canvas=reflections(p,f,t)+foam*pin(storm,0.073)*(0.023+0.091*volume);
    }
    if storm<0.019{
        let h=satur((rad-hollow)/max(0.06,crest-hollow));
        let glow=0.31+0.67*peak;
        let waves=surfInk(a,crest-rad,h,glow,t,volume);
        canvas=mix(canvas,waves,1.-smoothstep(0.,0.009,storm));
    }
    let fine=weaveCloud(uv*vec2f(41.7,26.1)+vec2f(-2.371*t,2.71*t));
    let spray=smoothstep(0.613,0.849,fine+0.14*wave)*pin(edge-0.123,0.134);
    let bubbles=(dust(rain*vec2f(3.7,1.43),t)*pin(edge-0.093,0.153)+(0.269+0.19*s.kit.z)*spray)*smoothstep(-1.1,-0.4,a);
    return canvas+vec3f(1.42,1.31,1.04)*bubbles*(0.37+volume);
}
fn waterEdge(p:vec2f,f:Surf,t:f32)->vec3f{
    let curl=0.071*sin(3.07*p.x-t*0.571)+0.054*cos(8.72*p.x+0.79*t);
    let fall=-0.533+curl+0.347*pin(p.x-1.41,0.571)+0.119*pin(p.x+0.72,0.619);
    let slope=p.y-fall;
    var d= -1.;
    var band=0.;
    var grained=0.;
    var edge=0.;
    if slope<=0.198{
        band=height(127.*satur(0.39+0.37*p.x),0);
        let map=vec2f(7.71*p.x-0.71*t,slope*15.13-0.389*t);
        grained=weaveCloud(map);
        edge=weaveCloud(map*vec2f(2.47,3.21)+1.37*grained);
        let burst=fall+0.173*(grained-0.57)+0.057*band+0.091*(edge-0.47);
        d=burst-p.y;
    }
    var back=vec3f(0.);
    if d< -0.003{back=breakerSurface(p,f,t);}
    if d<= -0.017{return back;}
    let level=satur(1.+1.13*slope+0.39*(grained-0.53)+0.17*(edge-0.5));
    let crest=surfInk(-p.x,d,level*0.98,0.61,-0.79*t,band);
    let spray=pin(d-0.094,0.17)*smoothstep(0.631,0.911,edge+0.21*grained);
    let body=crest*(0.314+0.611*grained)+spray*vec3f(0.064,0.311,0.49);
    return mix(back,body,smoothstep(-0.017,-0.003,d));
}
@fragment fn breaker(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,17u);
    if q.gain<=0.{return vec4f(0.);}
    let f=breakerAxis();
    let p=q.p*vec2f(f.side,1.);
    let t=s.orbit.x;
    let storm=waterEdge(p,f,t);
    let spray=dust(p*21.7+vec2f(-0.47*t,0.983*t),t)*pin(p.y-0.471,0.34);
    return expose(q,storm+vec3f(1.737,0.813,0.371)*spray);
}
