// Hummingbird. The two halves of the spectrum ray out from the
// shoulder. Left audio illuminates the train, right audio the fan.
struct Fan {
    start:f32, spread:f32, count:f32, scale:vec2f, isTail:bool
}
fn climb()->f32 {return 0.456*(1.-smoothstep(0.57,1.34,s.view.x/s.view.y));}
fn wingRoot()->vec2f {return vec2f(-0.098,0.053);}
fn fanPivot(f:Fan)->vec2f {
    return select(wingRoot(),vec2f(-0.34,-0.152),f.isTail);
}
fn curlWing(v:f32)->f32 {return sin(TAU*3.*v+0.47*s.orbit.x);}

fn birdPose()->vec4f {
    let t=s.orbit.x;
    let voice=s.lead.z;
    let lean=0.076*sin(0.71*t)+0.15*s.poise.y-0.106*s.poise.x+0.084*s.melody.y;
    let lift=0.052*sin(1.78*t)+0.027*cos(0.71*t)-0.049*s.chapter.w+0.111*s.melody.x;
    let reach=0.103*cos(0.56*t)+0.065*voice+0.056*s.melody.z;
    return vec4f(reach,lift,lean,0.957+0.049*cos(0.24*t));
}
fn wingPlan(tail:bool,far:bool)->Fan {
    let t=s.orbit.x;
    let lift=s.poise.y;
    let melody=s.orbit.y;
    let stroke=cos(2.32*t+0.52*sin(1.56*t)+0.41*sin(0.76*melody)+0.263*s.gesture.z);
    if tail {
        let angle=3.114+0.137*sin(t*0.47)-0.123*s.chapter.w+0.04*stroke;
        let spread=0.796+0.099*sin(t*0.76)+0.141*s.feeling.y+0.272*s.rhythm.x;
        return Fan(angle,spread,7.,vec2f(0.909,0.649),true);
    }
    let down=0.296*stroke+0.274*s.chapter.w-0.417*lift-0.173*s.melody.y;
    let start=1.887+down;
    let end=3.025+0.164*stroke+0.095*s.feeling.w;
    if far {
        return Fan(start-0.41+0.11*stroke,(end-start)*0.864,11.,vec2f(1.01,0.83),false);
    }
    return Fan(start,end-start,13.,vec2f(1.39,0.968),false);
}
fn reachFan(f:Fan,v:f32,pressure:f32)->f32 {
    let t=s.orbit.x;
    let ease=smoothstep(0.,0.086,v);
    let taper=sin(PI*0.5*v);
    let edge=sq(2.*fract(f.count*v)-1.);
    var len=0.19+0.551*taper+0.27*v+0.131*pin(v-0.765,0.149);
    len+=0.021*cos(17.*v-0.36*t);
    var fringe=0.068;
    if f.isTail {
        len=0.279+0.91*taper+0.213*pin(v-0.69,0.126)+0.029*cos(19.*v+0.343*t);
        fringe=0.104+0.072*pin(v-0.71,0.27);
    }
    return ease*(len-fringe*edge+0.53*pressure);
}
fn wingSweep(f:Fan,r:f32)->f32 {
    let z=s.orbit.x;
    if f.isTail {return 0.16*sin(3.812*r-0.797*z+0.94*s.lead.x)+0.086*cos(1.41*r+0.74*z);}
    return 0.104*sin(4.144*r+0.76*z)+0.087*r;
}
fn flightContour(x:f32,z:f32,pressure:f32)->vec2f {
    let f=wingPlan(x<0.,false);
    let v=abs(x);
    let reach=reachFan(f,v,pressure);
    let angle=f.start+f.spread*(1.-v)+0.083*z*curlWing(v)+wingSweep(f,reach*(1.-0.865*z));
    let dir=vec2f(cos(angle),sin(angle));
    let vane=dir*reach*(1.-0.865*z)*f.scale;
    let coord=mix(wingRoot(),fanPivot(f),smoothstep(0.,0.14,v))+vane;
    let pose=birdPose();
    return turn(pose.xy+turn(coord*pose.w,pose.z),climb());
}

fn featherField(input:vec3f,p:vec2f,f:Fan,distant:bool)->vec3f {
    let xy=(p-fanPivot(f))/f.scale;
    let theta=atan2(xy.y,xy.x)-wingSweep(f,length(xy));
    let a=select(theta,theta+TAU,theta<f.start-0.28);
    let v=1.-(a-f.start)/f.spread;
    if v<0. || v>1. {return input;}
    let radius=length(xy);
    let cell=floor(v*f.count);
    let note=(cell+0.5)/f.count;
    let level=height(127.*note,0);
    let pan=sampleDetail(127.*note,0);
    let side=select(1.,-1.,f.isTail);
    let lift=level*(1.+0.29*side*(2.*pan.x-1.));
    let reach=reachFan(f,v,0.28*lift);
    let y=radius/max(reach,0.002);
    if y>1.21 {return input;}
    let t=s.orbit.x;
    let x=2.*fract(f.count*v)-1.;
    let rail=0.219*sin(PI*y-0.13+0.08*sin(cell+t*0.26));
    let shaft=x+rail;
    let vein=abs(shaft);
    let vanish=smoothstep(0.,0.15,y);
    let cap=(1.-smoothstep(1.,1.018,y))*vanish;
    let iris=length(vec2f(shaft*0.72,(y-0.869)*4.7));
    let spine=pin(shaft,0.071);
    let barb=cos(108.*y-2.77*vein+3.3*sin(6.*y+0.67*cell));
    let fibre=sin(36.*vein+1.27*sin(7.12*y)+1.3*sin(2.7*y*cell+0.14*t));
    let plait=sq(0.5+0.5*barb);
    let pigment=0.5+0.5*cos(9.71*y-0.41*cell+0.63*side+0.19*t+1.37*lift);
    let nectar=0.5+0.5*sin(6.14*y+1.76*shaft+0.77*cell-0.38*t);
    let sapphire=vec3f(0.024,0.085,0.84);
    let jade=vec3f(0.009,0.819,0.962);
    let copper=vec3f(1.71,0.58,0.084);
    let rose=vec3f(1.66,0.019,0.527);
    let blue=mix(sapphire,jade,smoothstep(0.15,0.81,pigment));
    let warm=mix(rose,copper,smoothstep(0.39,0.92,nectar));
    let foil=mix(blue,warm,smoothstep(0.63,1.,nectar+0.21*lift));
    let barbs=0.216+0.167*plait+0.058*fibre+0.049*barb;
    let ridge=(0.41+0.32*shaft+0.42*max(0.,1.-vein))*barbs;
    let wax=1.-0.79*smoothstep(0.76,1.,abs(x));
    let silk=(0.46+0.46*y+0.24*vanish)*(0.37+0.74*sq(pigment)+0.47*lift);
    let radiance=0.49+0.51*s.orbit.z;
    let contour=pin(y-0.979,0.012)+0.52*pin(abs(x)-0.904,0.045);
    let rim=(mix(jade,copper,pigment)*0.318+foil*(0.12+0.29*lift))*contour;
    let gold=(0.32+0.46*lift)*vec3f(1.61,0.536,0.163);
    let crest=0.57+0.43*cos(t*0.68+cell);
    let eyes=select(0.14,1.,f.isTail)*smoothstep(0.21,0.67,v);
    let center=pin(iris,0.233);
    let ring=pin(iris-0.284,0.046)+0.41*pin(iris-0.506,0.026);
    let eyeColor=eyes*(gold*ring+vec3f(0.026,0.078,0.71)*center+vec3f(1.)*0.39*pin(iris,0.09));
    let ink=(foil*ridge*silk*wax+rim+spine*gold*(0.21+0.31*crest))*(1.-0.86*eyes*center);
    let haze=foil*(0.093+0.163*lift)*pin(y-0.936,0.093);
    let pearl=pin(iris-0.216,0.039)*sq(crest);
    let quill=mix(jade,rose,nectar)*(0.031+0.52*pearl)*eyes;
    let light=(ink*1.126+eyeColor+quill)*cap+haze;
    let depth=select(1.,0.467,distant);
    return input*(1.-cap*depth*0.84)+light*radiance*depth;
}

fn birdOutline(p:vec2f)->f32 {
    // Shoulder and round crown sit high above the tapering abdomen.
    let head=p-vec2f(0.237,0.169);
    let chest=p-vec2f(0.034,-0.016);
    let body=turn(p-vec2f(-0.177,-0.099),-0.496);
    let width=0.069+(0.117+0.016*s.lead.z)*smoothstep(-0.46,0.162,body.x);
    let face=oval(head,vec2f(0.203,0.167));
    let back=oval(body-vec2f(0.,0.023*cos(5.1*body.x)),vec2f(0.473,width));
    let neck=oval(chest,vec2f(0.213,0.198));
    return roundJoin(face,roundJoin(back,neck,0.056),0.042);
}
fn birdPlates(coords:vec2f)->vec3f {
    let row=floor(coords.y);
    let local=vec2f(fract(coords.x+0.5*row)-0.5,fract(coords.y));
    let edge=0.961-1.72*local.x*local.x;
    let beyond=local.y>edge;
    let x=select(local.x,local.x-sign(local.x)*0.5,beyond);
    let y=select(local.y,local.y-1.,beyond);
    let r=y+1.72*x*x;
    let tip=pin(r-0.83,0.092);
    let ridge=pin(x,0.107);
    let shaft=smoothstep(0.11,0.7,0.72+y);
    let fine=0.5+0.5*sin(38.*y+6.93*abs(x)+11.7*x*x);
    let sparkle=0.5+0.5*cos(4.31*floor(coords.x+0.5*row)+2.71*row);
    let shade=0.65-0.291*sq(satur(1.-r));
    return vec3f((shade+0.081*fine)*shaft,tip*(0.26+0.66*sparkle),ridge*tip);
}
fn birdCrown(p:vec2f,head:vec2f,t:f32)->vec3f {
    let u=(0.29-p.x)*2.29;
    if u<0. || u>1. {return vec3f(0.);}
    let w=sin(PI*u);
    let y=p.y-0.306-0.18*w-0.019*cos(0.614*t+5.*u);
    let arc=pin(y+0.13*sin(3.14*u),0.0034)+0.6*pin(y+0.11*w,0.0052);
    let crown=0.5+0.5*sin(14.*u-t*0.47);
    return vec3f(0.07,0.47,0.59)*(0.34+0.42*crown)*arc*w;
}
fn bill(input:vec3f,p:vec2f)->vec3f {
    let u=(p.x-0.318)/0.717;
    if u<=0. || u>=1. {return input;}
    let curve=0.171+0.123*u-0.105*u*u;
    let width=0.031*sq(1.-u)+0.0038;
    let edge=p.y-curve;
    let shape=1.-smoothstep(width-0.002,width+0.002,abs(edge));
    let tint=vec3f(0.029,0.021,0.054)+vec3f(1.17,0.32,0.078)*pin(edge-width+0.002,0.0036);
    let tongue=0.079*vec3f(0.49,0.127,0.15)*pin(edge,0.0031);
    return mix(input,tint+tongue,shape)+vec3f(0.016,0.117,0.26)*pin(edge+width,0.003);
}
fn birdEye(input:vec3f,head:vec2f,t:f32)->vec3f {
    let eye=head-vec2f(0.058,0.038);
    let d=length(eye);
    let theta=atan2(eye.y,eye.x);
    let gold=vec3f(1.84,0.64,0.076);
    let iris=0.58+0.34*cos(theta-0.36)+0.12*cos(23.*theta);
    let pupil=vec3f(0.001,0.002,0.011)+0.059*vec3f(0.007,0.38,0.964)*pin(d-0.038,0.008);
    let ring=gold*(0.156*pin(d-0.053,0.0042)+0.367*pin(d-0.036,0.006)*iris);
    let spec=1.69*pin(length(eye-vec2f(0.017+0.003*cos(t*0.47),0.017)),0.0077);
    let highlight=0.19*vec3f(0.297,0.77,1.85)*pin(length(eye+vec2f(0.003,0.017)),0.007);
    let border=vec3f(0.08,0.64,0.91)*0.26*pin(d-0.061,0.0027);
    let cover=1.-smoothstep(0.049,0.059,d);
    return mix(input,pupil,cover)+ring+vec3f(spec)+highlight+border;
}
fn gorget(input:vec3f,p:vec2f)->vec3f {
    let t=s.orbit.x;
    let head=p-vec2f(0.237,0.169);
    let body=turn(p-vec2f(-0.157,-0.098),-0.496);
    let d=birdOutline(p);
    let lip=pin(d-0.015,0.011);
    let halo=vec3f(0.083,0.56,0.96)*(0.074*pin(d,0.052)+0.098*lip);
    var ink=bill(input+halo,p)+birdCrown(p,head,t);
    if d>0.007 {return ink;}
    // Light the curved breast from the flower, rim light from the wing.
    let dir=vec2f(birdOutline(p+vec2f(0.003,0.))-birdOutline(p-vec2f(0.003,0.)),
             birdOutline(p+vec2f(0.,0.003))-birdOutline(p-vec2f(0.,0.003)));
    let nz=sqrt(max(0.,1.-sq(satur(1.+d*5.69))));
    let n=normalize(vec3f(dir*144.,nz+0.005));
    let top=satur(dot(n,vec3f(-0.41,0.69,0.61)));
    let sun=satur(dot(n,vec3f(0.86,0.36,0.39)));
    let blue=vec3f(0.011,0.127,0.79);
    let jade=vec3f(0.014,1.06,0.574);
    let mint=vec3f(0.024,1.35,1.46);
    let copper=vec3f(1.52,0.64,0.087);
    let purple=vec3f(0.381,0.006,0.62);
    let red=vec3f(1.71,0.058,0.112);
    let torus=pin(d+0.016,0.005);
    let throat=turn(p-vec2f(0.133,-0.042),0.86);
    let width=0.101+0.064*smoothstep(-0.17,0.16,throat.y);
    let badge=oval(throat,vec2f(width,0.183+0.023*s.lead.z));
    let bib=1.-smoothstep(-0.048,0.031,badge+0.015*cos(36.*throat.x));
    let y=body.y+0.087*body.x*body.x;
    let world=vec2f(31.*y+1.31*sin(6.13*body.x)-0.44*body.x, -34.*body.x+39.5*y*y+0.46*cos(9.11*y+2.3*body.x));
    let facets=birdPlates(world);
    let blood=turn(throat,-0.16);
    let ruby=birdPlates(vec2f(blood.x*(37.+21.*blood.y),-37.*blood.y+43.*sq(blood.x)));
    let gleam=0.5+0.5*cos(19.*throat.y-9.*throat.x+0.44*t-3.13*s.lead.w);
    let gemstone=mix(purple,red,smoothstep(0.11,0.87,gleam));
    let fire=ruby.x*(0.29+0.62*sun+0.49*s.lead.z+0.61*s.melody.z+0.63*s.diction.y);
    let spark=mix(vec3f(1.44,0.087,0.671),copper,gleam);
    let flame=gemstone*fire+spark*(0.59*ruby.y+0.69*ruby.z)*(0.34+0.71*s.lead.z);
    let relief=0.39*cos(12.61*body.x+11.3*body.y-0.74*t+2.34*top);
    let hue=satur(0.57+0.37*sin(9.*body.x+13.*y+0.27*t)+0.109*top+relief);
    let shift=0.38+0.24*sin(0.381*t+8.4*body.x+4.03*body.y);
    let iridescence=mix(blue,purple,shift);
    let copperEdge=mix(jade,vec3f(0.81,0.983,0.124),0.81*smoothstep(0.716,1.,hue));
    let lacquer=mix(iridescence,copperEdge,smoothstep(0.12,0.81,hue));
    let fullness=0.65+0.22*sq(cos(21.1*body.y+0.26*t));
    let feathers=facets.x*lacquer*(0.052+0.839*top+0.16*sun)*fullness;
    let fringe=mix(mint,copper,sq(hue))*(facets.y+1.07*facets.z)*(0.075+0.19*top+0.128*sun);
    let breast=pin(body.y+0.126,0.041)*mix(blue,copper,0.41)*0.207;
    let ribbon=body.y-0.034+0.094*body.x-0.079*cos(body.x*6.1+0.291);
    let epaulet=pin(ribbon+0.014,0.026)+0.43*pin(ribbon+0.048,0.004);
    let flecks=0.52+0.48*cos(99.3*body.x+6.13*sin(9.*body.y));
    let outline=0.097*torus+0.24*pin(d+0.001,0.003);
    let crown=smoothstep(0.031,0.136,head.y+2.23*head.x*head.x)*smoothstep(-0.19,0.,head.x);
    let line=0.057+0.106*head.x-0.94*head.x*head.x;
    let brow=pin(head.y-line-0.068,0.013)*smoothstep(-0.27,-0.12,head.x);
    let band=pin(head.y-line+0.02,0.044)*smoothstep(-0.24,-0.016,head.x);
    let azure=mint*(0.061+0.26*crown)+copper*0.081;
    var bird=mix(feathers+fringe+breast,flame,bib);
    let tip=1.-smoothstep(0.017,0.213,body.x);
    let streaks=epaulet*tip;
    bird=mix(bird,bird*0.143+0.464*mint*facets.y,0.76*streaks);
    bird+=streaks*flecks*(0.39*facets.z+0.039)*copper;
    bird=mix(bird,vec3f(0.002,0.011,0.047),0.99*band);
    bird+=azure*(0.59*crown*facets.x+1.02*brow)+mix(blue,mint,top)*outline;
    bird+=pow(top,14.)*mint*0.12+pow(sun,15.)*vec3f(0.41,0.078,0.015);
    bird=birdEye(bird,head,t);
    return mix(ink,bird,1.-smoothstep(-0.003,0.003,d));
}

fn flowerOrigin(t:f32)->vec2f {
    return vec2f(1.164+0.061*sin(t*0.33),0.228+0.067*cos(t*0.51));
}
// A fiddlehead has a logarithmic stem, folded pairs of leaves, then fine
// branches in each leaf. Large folds carry little necklaces of spores.
fn fiddle(p:vec2f,wind:f32,phase:f32,light:f32)->vec3f {
    let r=length(p)+0.0001;
    if r>1.47 {return vec3f(0.);}
    let theta=atan2(p.y,p.x);
    let along=log(r)*3.31;
    let t=along-0.21*sin(1.42*along-wind)-0.23*wind;
    let side=fract((theta+t+phase)/TAU+0.5)-0.5;
    let gap=abs(side);
    let unfurl=pin(r-0.704,0.27);
    let stem=pin(side,0.005)+0.27*pin(gap-0.023,0.005);
    let arch=side*1.86;
    let stemAngle=t-side*TAU;
    let pos=stemAngle*2.83+2.32*gap+1.43*gap*gap+0.37*side;
    let id=floor(pos);
    let rib=0.5+0.5*sin(id*7.48+0.211*wind+side);
    let span=0.213+0.121*rib;
    let y=gap/span;
    let x=fract(pos)-0.5;
    let body=0.4*sin(3.14159*satur(y));
    let strip=abs(x)-body;
    let leaf=(1.-smoothstep(0.,0.041,strip))*(1.-smoothstep(0.968,1.,y));
    let scale=0.46+0.54*cos(38.*y+8.1*abs(x)+sin(5.*y)+2.1*arch);
    let tip=pin(length(vec2f(0.93*x,y-0.781)),0.078);
    let coat=pin(strip,0.038)+0.41*pin(strip+0.166,0.019);
    let lattice=0.43*pin(x,0.028)+0.27*scale*scale+0.47*sq(tip);
    let lobe=0.24+0.19*sin(2.461*t+phase+3.13*side);
    let jade=vec3f(0.004,0.72,0.456);
    let cyan=vec3f(0.023,0.14,0.953);
    let mint=vec3f(0.16,1.14,0.754);
    let heliotrope=vec3f(0.493,0.053,0.648);
    let ink=mix(cyan,jade,0.095+0.873*rib);
    let silk=mix(ink,heliotrope,0.36+0.29*cos(2.*t));
    let shine=mix(mint,heliotrope,rib);
    let edge=0.19*coat*(1.-smoothstep(0.96,1.,y));
    let color=ink*(0.421*stem+0.184*pin(side,0.026))+silk*(edge+leaf*(lattice+0.29*lobe));
    let fruit=(shine+0.51*vec3f(1.611,0.423,0.146))*sq(tip)*0.756;
    let gloss=0.51+0.36*sin(4.1*y+2.1*r-0.43*wind+3.6*side)+0.33*light;
    let strength=smoothstep(0.023,0.32,r)*(1.-smoothstep(0.89,1.45,r));
    return strength*(unfurl*0.76+0.33)*(color*gloss+fruit);
}
fn understory(xy:vec2f,t:f32)->vec3f {
    let drift=vec2f(0.076*sin(0.47*t)+0.062*s.stereo.x,0.043*cos(0.351*t));
    let shadow=xy+drift;
    let behind=shadow+vec2f(0.634,0.992);
    let a=fiddle(behind*vec2f(-1.18,1.31),0.32*t+2.6,-0.62,s.lead.z);
    let b=fiddle((shadow-vec2f(1.374,0.991))*vec2f(1.32,-1.49),0.22*t,1.11,s.lead.w);
    let c=fiddle((xy-drift-vec2f(0.794,-0.814))*vec2f(-1.23,1.53),0.153*t-0.32,0.331,s.rhythm.x);
    let far=pin(length(xy)-1.43,0.51);
    let mid=pin(length(xy)-1.09,0.51);
    return 0.59*far*(a+0.649*b)+0.73*mid*c;
}

// Filaments of pollen move toward the blossom. The last sung vowel
// moves the opening of the star, bright partials turn glints to silver.
fn petalsDown(p:vec2f,t:f32)->vec3f {
    let origin=flowerOrigin(t);
    let l=p-origin;
    let d=length(l);
    if d>2.17 {return vec3f(0.);}
    let theta=atan2(l.y,l.x)+0.117*sin(3.*d+0.47*t);
    let phase=11.*theta-0.107*t;
    let rays=sin(phase+0.89*sin(phase+0.27*t));
    let beams=pin(rays,0.091)+0.13*pin(rays,0.81);
    let amber=vec3f(1.413,0.578,0.091);
    let coral=vec3f(1.12,0.011,0.36);
    let pink=mix(coral,amber,s.lead.w);
    let lit=0.41+0.56*s.lead.z+0.289*s.rhythm.y;
    let ray=pink*beams*lit*0.1*pin(d-0.411,0.216);
    let q=vec2f(theta*24./TAU,4.14*d+0.24*t);
    let j=floor(q);
    let cell=fract(q)-0.5;
    let v=fract(0.46*(j.x-24.*floor(j.x/24.))+0.271*j.y);
    let u=0.5+0.5*cos(9.*v+1.91*t);
    let point=cell-0.28*vec2f(sin(31.*v),cos(19.*v));
    let dotR=length(point*vec2f(d,1.));
    let drop=(0.81*pin(dotR,0.023)+0.11*pin(dotR,0.107));
    let fade=(1.-smoothstep(0.27,0.48,length(cell)))*smoothstep(0.21,0.463,d)*(1.-smoothstep(0.58,1.859,d));
    let pollen=mix(amber,vec3f(0.23,0.783,1.153),v)*drop*fade*sq(u)*(0.37+0.91*s.rhythm2.y);
    return ray+pollen;
}

fn grove(xy:vec2f,t:f32)->vec3f {
    let p=xy-vec2f(-0.03,0.051);
    let h=length(p);
    let angle=atan2(p.y,p.x);
    let fog=0.5+0.5*cos(3.2*h+1.9*sin(3.*angle-0.076*t));
    let blue=vec3f(0.008,0.039,0.073);
    let magenta=vec3f(0.069,0.011,0.161);
    let halo=vec3f(0.026,0.15,0.193)*pin(h,0.43);
    let shell=0.657+0.093*cos(7.*angle+1.4*h-0.07*t)+0.041*cos(14.*angle-0.23*t);
    let d=h-shell;
    let aura=0.043*pin(d,0.081)+0.024*pin(d,0.004)+0.029*pin(abs(d)-0.09,0.007);
    let caustic=0.53+0.47*sq(cos(14.*angle+2.3*h-0.129*t));
    let crown=mix(vec3f(0.117,0.59,0.77),vec3f(0.56,0.27,0.26),caustic);
    let mist=mix(blue,magenta,fog)*pin(h-0.56,0.52);
    let sound=0.61+0.292*s.rhythm.x+0.28*s.gesture.z;
    return (mist+halo+crown*aura*caustic)*sound;
}
fn leafLayer(p:vec2f, r:f32, a:f32, n:f32, t:f32, size:f32, tint:vec3f)->vec4f {
    let at=a*n;
    let u=fract(0.5+at/TAU)-0.5;
    let d=u*TAU/n;
    let along=r*cos(d)/size;
    let lateral=r*sin(d)/size;
    let bulge=sin(PI*satur(along));
    let width=0.286*bulge*(0.81+0.39*along);
    let x=lateral/(width+0.015);
    let vein=abs(x);
    let edge=abs(lateral)-width;
    let cover=(1.-smoothstep(-0.007,0.011,edge))*(1.-smoothstep(0.972,1.008,along));
    let light=0.5+0.5*cos(7.07*x-2.4*along+0.86*sin(17.4*along+2.*x));
    let grain=0.5+0.5*sin(42.1*along+8.7*vein+0.41*t);
    let flute=pin(vein-0.63*grain,0.127);
    let stem=pin(x,0.081);
    let rim=pin(edge,0.019)*(1.-smoothstep(0.952,1.053,along));
    let base=mix(vec3f(0.017,0.001,0.089),tint,0.94*bulge);
    let gold=vec3f(1.65,0.61,0.12);
    let shadow=smoothstep(0.06,0.93,0.52-0.47*x);
    let dew=(0.133+0.34*light+0.281*flute+0.191*grain)*(0.2+0.8*shadow);
    let petals=base*dew+gold*(0.153*stem+0.101*pin(vein-0.548,0.087)*grain);
    let neon=mix(gold,tint,0.64);
    return vec4f(petals*cover+0.297*neon*rim,cover);
}

fn nectarLight(xy:vec2f)->vec3f {
    let t=s.orbit.x;
    let l=xy-flowerOrigin(t);
    let bloom=0.956+0.12*s.lead.z+0.145*s.chapter.w;
    let p=turn(l,0.116)*vec2f(1.24,1.12)/bloom;
    let r=length(p)+0.00001;
    let pearl=vec3f(1.94,0.581,0.043);
    let rose=vec3f(1.28,0.004,0.314);
    let coral=vec3f(1.64,0.193,0.088);
    let amethyst=vec3f(0.31,0.006,0.935);
    let aura=0.117*rose*pin(r,0.201);
    if r>0.545 {return aura;}
    let a=atan2(p.y,p.x);
    let root=0.115*t+1.49*r;
    let sweep=0.264*cos(t*0.54)+0.38*r;
    let outside=leafLayer(p,r,a+root+0.113*sin(4.*a+0.187*t),8.,t,0.459,amethyst);
    let middle=leafLayer(p,r,a-0.63*root+2.31*r,7.,t,0.362,rose);
    let inner=leafLayer(p,r,a+sweep-1.57*r,5.,t,0.238,coral);
    let anther=0.5+0.5*cos(11.*a+0.34*t);
    let pollen=pin(r-0.096-0.017*anther,0.009)*sq(sq(anther));
    let gold=pearl*(1.22*pollen+0.36*pin(r-0.072,0.004));
    let outer=outside.rgb*(1.-0.897*middle.a)+middle.rgb;
    let petals=outer*(1.-0.918*inner.a)+inner.rgb;
    let nucleus=0.96*pearl*pin(r,0.026)+0.228*rose*pin(r,0.062);
    let fade=1.-smoothstep(0.465,0.529,r);
    return (nucleus+0.82*gold+0.96*petals)*fade+aura;
}
fn creeper(p:vec2f,t:f32)->vec3f {
    let d=p-flowerOrigin(t);
    if d.y>0.086 || d.x< -1.4 {return vec3f(0.);}
    let h=-d.y;
    let q=1.91*h-0.43+0.063*t;
    let trunk=-0.172*sin(4.18*h+0.26*cos(t*0.324))+0.143*h;
    let x=d.x-trunk;
    let strength=smoothstep(-0.076,0.24,h);
    let green=vec3f(0.037,0.79,0.61);
    let teal=vec3f(0.018,0.256,0.81);
    let spine=0.141*pin(x,0.018)+0.19*pin(abs(x)-0.014,0.003);
    let vine=0.092*pin(x+0.061*sin(11.*h+q),0.006)+0.18*pin(x+0.012*sin(27.*h+q),0.005);
    let knot=0.358+0.319*sin(4.37*x+q);
    let bend=h-0.85-0.123*cos(5.3*x+0.235*t);
    let branch=bend+0.19*x+0.114*sq(x);
    let leaf=length(vec2f((d.x+0.44)*1.86,branch*6.));
    let veins=0.5+0.5*cos(59.*d.x+34.1*abs(branch)+3.*cos(7.4*d.x));
    let filament=pin(branch,0.006)+pin(leaf-0.93,0.018)+0.52*pin(leaf-0.716,0.024);
    let fade=1.-smoothstep(-0.13,0.08,x);
    let frond=fade*(0.129*filament+0.253*sq(veins)*(1.-smoothstep(0.26,1.,leaf)));
    let tincture=mix(teal,green,knot);
    return strength*(tincture*frond*0.264+green*spine+teal*vine);
}

@fragment fn hummingbird(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,8u);
    if q.gain<=0. {return vec4f(0.);}
    let pose=birdPose();
    let space=turn(q.p,-climb());
    let p=turn(space-pose.xy,-pose.z)/pose.w;
    let t=s.orbit.x;
    let distance=length(space-flowerOrigin(t));
    var sky=grove(space,t)+understory(space,t);
    if climb()>0.001 {
        let pos=abs(q.p.y)-1.89;
        let curtain=vec2f(sign(q.p.y)*q.p.x+0.068*sin(t*0.47)+0.61,pos);
        let w=0.39+0.22*sin(0.56*t+4.37*pos);
        sky+=fiddle(curtain,0.241*t,0.29,s.lead.z)*climb()*w;
    }
    let shade=0.27+0.73*smoothstep(0.071,0.451,distance);
    var color=(sky+creeper(space,t))*shade+nectarLight(space)+petalsDown(space,t);
    color=featherField(color,p,wingPlan(false,true),true);
    color=featherField(color,p,wingPlan(true,false),false);
    color=featherField(color,p,wingPlan(false,false),false);
    color=gorget(color,p);
    return expose(q,color);
}
