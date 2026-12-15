// Leviathan • a star-backed humpback swimming beneath a rippling surface.
// A wave of real drum energy travels from shoulder to flukes. The dorsal
// contour and its trails share the same moving spine as the animal.
struct Whale { center:vec2f, tilt:f32, yaw:f32, tail:f32, roll:f32, wave:f32 }
fn pod()->Whale{
    let t=s.orbit.x;
    let beat=TAU*fract(s.wheel.y/8.);
    let wave=beat+0.419*t;
    let tail=0.261*cos(wave+0.043)+0.091*s.pose.z;
    let roll=0.177*sin(0.61*t)+0.151*s.poise.y;
    // Swim toward the surface in a tall window. The same pose
    // drives the skin, dorsal spectrum, reflected light and particles.
    let rise=1.-smoothstep(0.57,1.37,s.view.x/s.view.y);
    let tilt=-0.197+0.171*cos(0.319*t)+0.113*s.poise.x-0.718*rise;
    let yaw=0.931+0.071*cos(0.417*t)+0.031*s.chapter.w;
    let center=vec2f((-0.117+0.119*sin(t*0.31))*(1.-0.71*rise),0.021+0.071*sin(wave-0.49)+0.061*s.poise.y);
    return Whale(center,tilt,yaw,tail,roll,wave);
}
fn whalePose(p:vec2f,w:Whale)->vec2f{
    return turn(p*vec2f(w.yaw,1.),w.tilt)+w.center;
}
fn whaleArc(u:f32,w:Whale)->f32{
    let pump=0.041+0.041*s.pose.z;
    let phase=sin(w.wave-5.71*u+0.819);
    return -0.041+0.107*sin(PI*u)+w.tail*u*u+phase*u*pump+0.053*s.poise.z;
}
fn whaleRib(u:f32,w:Whale)->f32{
    let broad=sqrt(max(0.,1.-exp(-u*19.)));
    let narrow=pow(max(0.,1.-u),0.976);
    let chest=0.407+0.047*s.poise.z;
    let head=0.061*pin(u-0.342,0.239);
    return broad*(0.039+narrow*(chest+head));
}
fn leviathanFold(x:f32,z:f32,note:f32)->Fold{
    let w=pod();
    let v=select(0.391+0.391*x,0.391+0.609*x,x>0.);
    let u=satur(v);
    let q=2.031*u-1.039;
    let center=whaleArc(u,w);
    let rib=whaleRib(u,w);
    let rise=0.881*note+0.119*s.poise.z*pin(u-0.29,0.067);
    let flow=0.043*sin(13.*u+0.713*s.orbit.x+5.419*z);
    let angle=3.19*z;
    let vY=(rib*0.891+rise+0.061+flow)*cos(angle);
    let vX=0.091*note*cos(21.*u)+0.31*z*pin(u-0.61,0.31);
    let p=whalePose(vec2f(q+vX,center+vY),w);
    return Fold(p,0.477+0.219*sin(u*PI)+0.31*flow,4.917*x+5.23*z);
}
fn leviathanOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let w=pod();
    let t=s.orbit.x;
    let v=2.031*u-1.039;
    let arc=whaleArc(u,w);
    let angle=11.37*u+2.137*k+0.471*t;
    let y=arc+whaleRib(u,w)*sin(angle)*(0.319+0.58*k+0.21*note)+scatter;
    return whalePose(vec2f(v,y),w);
}
struct Abyss { navy:vec3f, teal:vec3f, sun:vec3f, coral:vec3f }
fn oceanGlass()->Abyss{
    let phase=0.5-0.5*cos(2.419*edition(36.));
    let navy=mix(vec3f(0.003,0.011,0.071),vec3f(0.047,0.003,0.059),phase);
    let teal=mix(vec3f(0.007,0.797,1.339),vec3f(0.381,0.117,1.617),phase);
    let sun=vec3f(1.083,1.471,1.194);
    let coral=vec3f(1.631,0.117,0.376);
    return Abyss(navy,teal,sun,coral);
}
fn cathedralSea(p:vec2f,t:f32,l:Abyss,band:f32)->vec3f{
    let edge=0.921+0.039*sin(2.41*p.x+0.21*t)+0.029*sin(7.71*p.x+0.63*t);
    let down=edge-p.y;
    let d=abs(down);
    let horizon=1./(0.153+d);
    let v=vec2f(0.671*p.x*horizon+0.113*t,horizon+0.293*t);
    let current=noise2(v*3.127);
    let ripples=noise2(v*7.389+current*1.67);
    let water=0.189+0.719*sq(0.67*current+0.33*ripples);
    let caustic=pin(ripples-0.691,0.041);
    let ceiling=(water+0.391*caustic)*pin(d,0.107);
    let shaft=(p.x+0.317)/(2.991-p.y)+0.031*sin(t*0.371);
    let caul=noise2(vec2f(26.91*shaft,t*0.191));
    let veil=noise2(vec2f(81.91*shaft,t*0.517+caul));
    let ray=pow(max(0.,0.73*caul+0.27*veil),3.);
    let light=0.41*ray*(0.37+0.731*band)+0.149;
    let wide=pin(shaft,0.413);
    let falloff=wide*exp(-1.337*d);
    let blue=mix(l.teal,l.sun,satur(0.43*wide+0.127*band));
    let back=l.navy*(0.39+1.21*wide)+l.teal*0.071*falloff;
    let sun=blue*(light*falloff+ceiling*wide);
    let dusting=dust(p*17.11+vec2f(-0.427,-0.531)*t,t);
    let spark=dust(p*7.931+vec2f(-0.351,-0.467)*t,t);
    return back+sun+l.teal*0.297*dusting+l.sun*0.173*spark;
}
fn flukes(p:vec2f,w:Whale,l:Abyss,bg:vec3f)->vec3f{
    let tail=whaleArc(1.,w);
    let delta=turn(p-vec2f(0.971,tail),-1.073*w.tail-0.131);
    let y=delta.y;
    let u=abs(y)/0.319;
    let v=satur(u);
    let x=delta.x-0.861*w.roll*y;
    let bow=0.397*pow(v,1.861)-0.071;
    let lip=bow+0.251*pow(1.-v,0.63)*(1.+0.397*sin(3.31*v)-0.39*pin(v,0.143));
    let d=max(max(bow-x,x-lip),abs(y)-0.319);
    let wisp=pin(d,0.007);
    let fillet=pin(sin(43.*(lip-x)+0.39*sin(21.*y)),0.229);
    let pigment=0.591+0.371*cos(3.661*y+3.913*x+0.391*s.orbit.x);
    let blue=l.navy+0.163*l.teal*(0.681+0.513*fillet)+l.coral*0.713*pow(v,3.)*pigment;
    let silver=l.sun*0.191*wisp;
    return mix(bg,blue+silver,1.-smoothstep(-0.006,0.003,d));
}
fn pectoral(p:vec2f,w:Whale,l:Abyss,bg:vec3f)->vec3f{
    let root=vec2f(-0.193,whaleArc(0.413,w)-0.057);
    let angle=-0.581-0.203*cos(w.wave+0.731)+0.363*w.roll;
    let q=turn(p-root,-angle);
    let u=satur(q.x/0.867);
    let height=0.176*sin(3.97*u)-0.139*u;
    let y=q.y+height;
    let width=(0.113+0.057*sin(PI*u))*pow(1.-u,0.761);
    let ridge=0.013*sq(sin(37.*u))*smoothstep(0.1,0.71,u);
    let d=max(max(abs(y)-width-ridge,-q.x),q.x-0.867);
    if d>0.011{return bg;}
    let edge=pin(d,0.006);
    let v=abs(y)/max(width,0.011);
    let pattern=sin(13.1*u+11.791*v+0.71*sin(37.1*u));
    let gold=0.161*pin(pattern,0.219);
    let cell=0.051+0.113*pin(y-0.33*width,0.041);
    let spray=dust(q*vec2f(19.1,31.41),s.orbit.x);
    let fin=l.navy+l.teal*cell+l.sun*(0.419*edge+spray+0.47*gold)+l.coral*(0.031+gold+0.141*u)*u;
    let amount=(1.-smoothstep(-0.009,0.007,d))*smoothstep(0.,0.081,q.x);
    return mix(bg,fin,amount);
}
fn dreamWhale(p:vec2f,w:Whale,l:Abyss,bg:vec3f)->vec3f{
    let u=satur((p.x+1.039)/2.031);
    let y=whaleArc(u,w);
    let width=whaleRib(u,w);
    let dy=p.y-y;
    let tooth=0.173*pin(u-0.679,0.031);
    let fin=tooth*smoothstep(0.579,0.681,u);
    let upper=0.881*width+fin;
    let d=max(max(dy-upper,-width-dy),max(-1.039-p.x,p.x-0.997));
    if d>0.011{return pectoral(p,w,l,bg);}
    let h=dy/max(0.001,width);
    let mouth=-0.139+0.263*cos(8.271*u+0.19);
    let opening=h-mouth;
    let lip=1.-smoothstep(0.307,0.517,u);
    let dark=max(0.,width-dy);
    let arc=0.5+0.5*cos(21.*u+1.371*cos(2.71*h)+0.537*s.orbit.x);
    let light=0.117+0.271*arc;
    let flare=radialWake(u);
    let cloud=noise2(vec2f(11.*u+1.371*h,4.71*h));
    let skin=vec3f(0.041,0.031,0.197)*sq(arc)+l.navy;
    let flow=sin(7.*h+6.31*u+3.*cloud+0.371*s.orbit.x);
    let plankton=dust(p*19.21,s.orbit.x)+dust(p*61.31,s.orbit.x)*0.74;
    let blue=l.teal*(light*pin(flow,0.143)+0.091*cloud+0.079*flare);
    let stars=l.sun*(0.711+0.793*flare)*plankton;
    let back=skin+blue+stars+l.coral*sq(cloud)*0.291;
    let throat=smoothstep(-0.043,0.051,-opening)*lip;
    let groove=sin(41.*u+38.*h+0.371*sin(11.*u));
    let pleats=mix(l.teal,l.sun,0.573)*0.287*(0.439+0.891*pin(groove,0.281));
    let belly=mix(back,l.navy+pleats,throat);
    let moon=pin(d,0.007)*0.376+0.597*pin(opening,0.017)*lip;
    let rim=l.sun*moon+l.teal*pin(dark,0.027)*(0.169+0.179*flare);
    let iris=p-vec2f(-0.443,whaleArc(0.293,w)-0.059);
    let eye=oval(iris,vec2f(0.045,0.033));
    let gaze=l.navy*0.27+l.sun*0.811*pin(length(iris+vec2f(0.011,-0.007)),0.006);
    let glint=vec3f(1.413,0.617,0.173)*pin(eye,0.004)*0.719;
    let paint=mix(belly+rim,gaze,1.-smoothstep(-0.007,0.001,eye))+glint;
    let body=mix(bg,paint,(1.-smoothstep(-0.007,0.003,d))*(1.-smoothstep(0.96,1.,u)));
    return pectoral(p,w,l,body);
}
@fragment fn leviathan(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,31u);
    if q.gain<=0.{return vec4f(0.);}
    let w=pod();
    let t=s.orbit.x;
    let l=oceanGlass();
    let p=turn(q.p-w.center,-w.tilt)/vec2f(w.yaw,1.);
    let water=cathedralSea(q.p,t,l,q.band);
    // The calf swims just behind the leading shoulder. Its stroke comes
    // half a phrase later and stays soft through the extra water.
    var small=w;
    small.tail=-0.231*sin(w.wave+0.73);
    small.wave=w.wave+2.47;
    let ratio=0.217+0.017*sin(0.41*t);
    let calf=turn(q.p-vec2f(-0.741+0.179*sin(0.317*t),-0.571+0.076*sin(w.wave-0.91)),0.117)/ratio;
    var backdrop=water;
    if abs(calf.x)<1.461 && abs(calf.y)<1.{
        let wake=flukes(calf,small,l,water);
        backdrop=mix(water,dreamWhale(calf,small,l,wake),0.497);
    }
    let tail=flukes(p,w,l,backdrop);
    let giant=dreamWhale(p,w,l,tail);
    return expose(q,giant);
}
