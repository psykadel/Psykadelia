// Vitreous. An evening reflected in a sheet of glass. Each chip takes
// a small part of the skyline with it and brings back a part of one eye.
// The same sun appears in both exposures.
const VI_DUSK=vec3f(0.004,0.003,0.014);
const VI_IRIS=vec3f(0.121,0.029,0.317);
const VI_BLUE=vec3f(0.029,0.371,1.131);
const VI_ROSE=vec3f(1.571,0.043,0.141);
const VI_GOLD=vec3f(1.731,0.583,0.121);
const VI_PEARL=vec3f(1.731,1.481,0.897);
const VI_AQUA=vec3f(0.011,1.211,0.97);

struct ViPlate {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) paper:vec2f,
    @location(1) @interpolate(flat) normal:vec3f,
    @location(2) @interpolate(flat) image:vec4f,
    @location(3) @interpolate(flat) song:vec4f,
    @location(4) @interpolate(flat) light:vec4f,
}

fn viPulse(age:vec4f,power:vec4f,lag:f32)->f32 {
    let x=(age-lag)*17.;
    return dot(power,vec4f(1.)/(1.+x*x));
}

fn viTilt(q:vec3f,axis:f32,angle:f32,spin:f32)->vec3f {
    let a=turn(q.xy,axis);
    let v=turn(vec2f(a.x,q.z),angle);
    return vec3f(turn(vec2f(v.x,a.y),spin-axis),v.y);
}

@vertex fn viPrism(@location(0) point:vec4i,@location(1) normal:vec4f,
        @location(2) codes:vec4u)->ViPlate {
    let t=s.special.y;
    let aspect=s.view.x/s.view.y;
    let local=vec3f(point.xyz)*(2./32767.);
    let pivot=(vec2f(codes.yz)-128.)/vec2f(64.,112.);
    let r=length(pivot);
    let id=f32(codes.w);
    let key=satur(0.5+0.491*pivot.x/min(aspect,1.921)+0.039*pivot.y);
    let seed=seedAt(vec2f(13.17*id,s.special.z+0.371));
    let face=seedAt(vec2f(0.319*id,0.173*s.special.z+0.319));
    let lead=sampleHistory(key,0.);
    let mark=sampleDetail(key*127.,0);
    let memory=sampleHistory(key,7.51+(1.13-pivot.y)*71.1);
    let tap=viPulse(s.marks[0],s.marks[1],0.429*r);
    let snare=viPulse(s.marks[2],s.marks[3],0.239*(1.5-pivot.x));
    let strike=mark.z+0.43*mark.y;
    let pan=(mark.x-0.5)*2.;
    let charge=0.23*lead+0.53*memory+0.319*tap+0.241*snare+0.49*strike;
    let side=select(-1.,1.,seed>0.5);

    // Start at the impact. Material at the border arrives late but
    // does not outrun the faster splinters coming back to the centre.
    let start=2.917+1.69*r+1.391*seed;
    let finish=14.841+1.271*r-1.231*seed;
    let progress=smoothstep(start,finish,t);
    let falling=sin(PI*progress);
    let crack=smoothstep(start-3.1,start,t)*(1.-smoothstep(finish,finish+3.13,t));
    let lift=(0.39+1.311*face)*falling;
    let tilt=0.083*charge+0.238*crack*(seed-0.5)+0.191*falling*pan;
    let spin=falling*(0.117+0.941*face)*side;
    let angle=side*TAU*progress+tilt;
    let axis=TAU*face;
    let corner=viTilt(local-vec3f(pivot,0.),axis,angle,spin);
    let n=viTilt(normal.xyz,axis,angle,spin);
    let bearing=pivot/max(r,0.049);
    let arc=0.319*falling*sin(1.31*r+0.73)+0.097*falling*s.stereo.x;
    let drag=0.053*tap+0.037*lead+0.103*strike;
    let outward=falling*(0.063+0.213*face+0.291*charge);
    let shift=turn(pivot+bearing*outward,arc)+falling*vec2f(0.083*pan,0.191*side);
    let z=lift*(0.37+0.53*charge)+drag*(0.219+0.43*crack);
    let p=vec3f(shift,z)+corner;
    let d=1.-p.z/3.971;
    let q=vec2f(p.x/aspect,p.y);
    let image=vec4f(seed,progress,abs(normal.z),key);
    let song=vec4f(lead,memory,strike,tap);
    let light=vec4f(snare,crack,falling,pan);
    return ViPlate(vec4f(q,0.947*d-0.097,d),local.xy,n,image,song,light);
}

// Three banks of towers share a vanishing point. The nearest has a
// setback roof and an antenna, with a different light on each floor.
fn viTower(q:vec2f,row:f32,power:f32,ink:vec3f,aa:f32)->vec3f {
    let t=s.special.y;
    let scale=18.71-row*6.31;
    let slip=row*0.37+0.19*sin(t*0.391+row)+s.special.z*0.49;
    let x=q.x*scale+slip;
    let id=vec2f(floor(x),row);
    let local=fract(x);
    let dx=abs(local-0.5);
    let a=seedAt(id+0.537);
    let b=seedAt(id+13.371);
    let width=0.317+0.157*a;
    let slim=smoothstep(0.157,0.719,abs((id.x+0.5-slip)/scale));
    let tall=(0.071+0.231*b+0.331*a*b+0.137*row*a)*(0.457+0.613*slim);
    let roof=tall*(1.+power*0.063);
    let h=q.y;
    let setback=select(0.,0.087,h>roof-0.037)+select(0.,0.049,h>roof-0.067);
    let tower=max(h-roof,(dx+setback-width)/scale);
    let aerial=max(h-roof-0.179*a,(dx-0.019)/scale);
    let outline=min(tower,aerial);
    if outline>aa { return ink; }
    let lights=vec2f((q.x+slip/scale)*51.,q.y*67.)+id;
    let window=abs(fract(lights)-0.5);
    let glass=seedAt(floor(lights)+row);
    let frame=(1.-smoothstep(0.111,0.331,window.x))*(1.-smoothstep(0.159,0.391,window.y));
    let signLight=mix(VI_GOLD,VI_AQUA,step(0.47,b));
    let beacon=pin(h-roof-0.171*a,0.007)*pin(dx,0.013);
    let luminous=frame*smoothstep(0.41,0.79,glass)*smoothstep(0.,0.061,roof-h);
    let facade=VI_DUSK+VI_IRIS*(0.371-0.153*row)+VI_ROSE*(0.079-0.031*row);
    let rim=pin(dx-width+setback,0.021)*(0.079+0.217*a);
    let base=facade+VI_BLUE*(0.231-0.097*row)*smoothstep(0.39,0.53+0.23*b,local);
    let color=base+signLight*(luminous*(0.37+0.63*a)+rim)*(0.317+power)
        +VI_ROSE*beacon*(0.691+power);
    return mix(color,ink,smoothstep(-aa,aa,outline));
}

fn viCity(point:vec2f,power:f32,aa:f32)->vec3f {
    let t=s.special.y;
    let h=point.y+0.357;
    let water=max(0.,-h);
    let mirror=noise2(vec2f(point.x*27.73-0.791*t,point.y*167.+0.793*t));
    let ripple=(mirror-0.5)*smoothstep(-0.017,0.331,water);
    let q=vec2f(point.x+0.131*ripple,abs(h)+0.031*ripple);
    let v=q-vec2f(0.053,0.573+0.031*sin(0.531*t));
    let radius=length(v);
    let horizon=pin(q.y,0.217);
    let low=VI_ROSE*1.071+VI_GOLD*0.53;
    let sky=mix(low,VI_IRIS,smoothstep(0.123,1.079,q.y))+VI_BLUE*0.17*horizon;
    let cloud=vec2f(q.x*4.13+0.071*t,q.y*21.319);
    let haze=noise2(cloud)+0.43*noise2(cloud*2.513);
    var color=sky*(0.153+0.431*haze+0.11*power);
    color+=VI_PEARL*dust(q*27.31+0.079*t,t)*0.91;
    color+=VI_ROSE*(0.39+0.31*power)*pin(radius,0.63);
    let gap=abs(fract(11.971*v.y-0.13*t)-0.5);
    let shadow=(1.-smoothstep(0.,0.057,gap-max(0.,-0.57*v.y)))*(1.-smoothstep(0.031,0.157,v.y));
    let disc=mix(VI_ROSE,VI_PEARL,smoothstep(-0.373,0.231,v.y));
    let sun=1.-smoothstep(0.371-aa,0.371+aa,radius);
    color=mix(color,disc*(1.+0.173*haze+0.197*power),sun*(1.-0.91*shadow));
    for(var i=0;i<3;i++){
        color=viTower(q,f32(i),power,color,aa);
    }
    // Suspend the lamps on two parabolas. Reflections move across
    // the water beneath them but stay attached at the shoreline.
    let u=fract(q.x*0.891+0.5)-0.5;
    let sx=abs(u);
    let suspension=q.y-0.113-1.091*u*u;
    let pier=max(abs(sx-0.491)-0.009,q.y-0.479);
    let line=min(min(pier,abs(suspension)-0.0027),abs(q.y-0.061)-0.007);
    let stays=max(abs(fract(u*41.)-0.5)-0.049,max(suspension,0.061-q.y));
    let bridge=1.-smoothstep(-aa,aa,min(line,stays));
    color=mix(color,VI_DUSK,bridge);
    let bulbs=pin(suspension,0.0039)*pin(fract((u+0.5)*49.)-0.5,0.159);
    let road=pin(q.y-0.077,0.0063);
    let traffic=pin(fract(0.91*q.x+0.361*t)-0.5,0.139);
    color+=VI_PEARL*bulbs*(0.53+power)+VI_ROSE*road*(0.19+1.711*traffic);
    if h<0. {
        let path=pin(q.x-0.053,0.273+1.231*water);
        let gleam=path*smoothstep(0.313,0.961,mirror);
        let pool=mix(VI_DUSK,VI_BLUE*0.113,mirror);
        color=pool+color*(0.117+0.371*mirror)+VI_ROSE*gleam*(0.47+0.39*power);
    }
    return color;
}

// The pupil dilates under a separate, convex reflection. A hot line
// on the shadow side of the limbus stays opposite the window light.
fn viEye(point:vec2f,power:f32,aa:f32)->vec3f {
    let t=s.special.y;
    let phase=0.219*s.special.z;
    let zoom=smoothstep(19.531,23.941,t);
    let drift=vec2f(0.137*sin(1.019*t+phase)+0.079*s.stereo.x,
        0.051*cos(0.761*t+phase)+0.069*s.lead.z-0.017);
    let aspect=s.view.x/s.view.y;
    let q=point*mix(max(1.,0.731/aspect),0.133,zoom);
    let blink=pin(t-16.473,0.117);
    let arch=max(0.,1.-sq(q.x/1.391));
    let up=(0.479+0.079*s.lead.w)*arch+q.x*0.037;
    let lower= -0.431*arch+q.x*0.037;
    let lid=mix(up,lower,blink);
    let opening=min(lid-q.y,q.y-lower);
    let margin=min(opening,1.39-abs(q.x));
    let shadow=smoothstep(-0.031,0.227,lid-q.y);
    let fold=pin(margin+0.139,0.037);
    let scale=vec2f(8.37,27.17);
    let contour=vec2f(q.x,margin+0.017*sin(11.31*q.x));
    let mica=noise2(contour*scale)+0.57*noise2(contour*scale*2.73);
    var ink=VI_DUSK+VI_IRIS*0.191+VI_ROSE*0.031*mica;
    let lining=mix(VI_ROSE,VI_GOLD,smoothstep(-0.71,0.91,q.x));
    ink+=lining*(0.31*pin(margin+0.079,0.061)+0.181*pin(margin+0.39,0.097))*mica;
    ink+=VI_BLUE*pin(margin+0.231+0.031*mica,0.037)*(0.419+0.41*power);
    ink*=1.-0.69*fold;
    let bend=0.79*arch+0.21;
    let lashT=q.x*(1.-0.419*q.y*bend)+0.013*sin(17.*q.x);
    let lashU=fract(lashT*17.39)-0.5;
    let lashH=0.103+0.173*seedAt(vec2f(floor(lashT*17.39),13.19));
    let fringe=smoothstep(-lashH,-0.049,margin)*(1.-smoothstep(-0.039,0.016,margin));
    let lash=1.-smoothstep(0.077,0.147,abs(lashU));
    ink=mix(ink,VI_DUSK,0.79*fringe*lash*smoothstep(-0.39,0.231,q.y));
    let rim=pin(margin-0.007,0.011)*lining*(0.431+0.57*power);
    if margin< -aa {return ink+rim;}

    let iris=q-(1.-zoom)*drift;
    let r=length(iris);
    let ray=iris/max(0.0001,r);
    let light=dot(ray,vec2f(0.557,-0.831));
    let kicks=s.marks[0]*5.3;
    let force=dot(s.marks[1],kicks/(1.+kicks*kicks));
    let inner=0.171+0.049*force+0.051*s.lead.w;
    let outer=0.537;
    let hue=mix(VI_BLUE,VI_AQUA,satur(0.39+0.39*ray.y+0.231*s.tonality.x));
    let white=mix(VI_IRIS,VI_PEARL,0.891-0.471*r);
    let limbus=pin(r-outer-0.013,0.031)*sq(max(light,0.));
    var color=white*(0.23+0.47*shadow)*pin(q.x,0.917)+VI_AQUA*limbus;
    if r<outer+aa {
        let f=(r-inner)/(outer-inner);
        let rotate=0.093*sin(3.719*f+0.713*t)+0.023*power;
        let fixed=turn(ray,rotate);
        let strands=noise2(fixed*61.31+r*13.);
        let root=noise2(fixed*17.713+3.871*r+0.13*t);
        let bloom=pin(f-0.29-0.19*root,0.031);
        let threads=strands*strands*(0.139+1.131*root);
        let striae=noise2(fixed*107.91+r*3.17);
        let fibers=hue*(0.061+threads*(0.43+1.17*striae))
            +VI_GOLD*bloom*(0.39+0.893*strands);
        let green=mix(VI_GOLD,VI_AQUA,satur(1.173*f+0.31*root));
        let beam=pin(f-0.731,0.217)*sq(max(light,0.));
        let stroma=(fibers+green*0.39*root)*(0.43+power+0.73*beam);
        let corona=stroma*(0.129+0.991*smoothstep(-0.01,0.079,f))
           *(1.-0.917*smoothstep(0.761,0.983,f));
        let lowerArc=beam*(0.071+0.61*strands);
        let pattern=corona*(0.231+0.71*shadow)+VI_PEARL*lowerArc;
        color=mix(pattern,color,smoothstep(outer-aa,outer+aa,r));
        if r<inner+aa {
            let lens=iris/inner;
            let city=viCity(lens*(0.951+0.193*dot(lens,lens)),power,aa*2.);
            let reflected=VI_DUSK+city*(0.083+0.991*zoom);
            color=mix(reflected,color,smoothstep(inner-aa,inner+aa,r));
        }
    }
    let glint=turn(iris,0.37)-vec2f(-0.237,0.149);
    let grid=abs(glint)-vec2f(0.069,0.093);
    let soft=1.-smoothstep(-0.009,0.013,max(grid.x,grid.y));
    let muntin=smoothstep(0.001,0.011,min(abs(glint.x),abs(glint.y+0.019)));
    let flash=pin(length(glint+vec2f(0.187,-0.061)),0.043);
    color+=VI_PEARL*(0.71*soft*muntin+1.39*flash+0.191*pin(length(glint),0.131));
    return mix(ink,color,smoothstep(-aa,aa,margin))+rim;
}

@fragment fn viDevelop(p:ViPlate)->@location(0) vec4f {
    let t=s.special.y;
    let n=p.normal;
    let seed=p.image.x;
    let show=p.image.y;
    let edge=1.-smoothstep(0.81,0.997,p.image.z);
    let tilt=sq(1.-satur(n.z));
    let crack=p.light.y;
    let scatter=p.light.z;
    let attack=p.song.z;
    let power=0.53*p.song.x+0.379*p.song.y+0.791*attack+0.313*p.song.w;
    let paper=p.paper+0.023*n.xy*(1.-edge);
    let aa=max(0.0013,1.7/s.view.y);
    let curtain=smoothstep(0.391,0.613,show);
    var color=vec3f(0.);
    if curtain<1. { color=viCity(paper,power,aa); }
    if curtain>0. { color=mix(color,viEye(paper,power,aa),curtain); }
    let hot=mix(VI_ROSE,VI_GOLD,p.image.w);
    let cold=mix(VI_BLUE,VI_AQUA,seed);
    let slant=0.731*n.y-0.319*n.x;
    let strip=pin(slant+0.43,0.131)+0.43*pin(slant-0.91,0.091);
    let glow=mix(hot,cold,0.5+0.5*sin(0.31*t+3.11*seed));
    let shine=glow*(0.039+0.53*strip+0.379*tilt);
    let border=(VI_PEARL*0.27+glow)*(0.83+0.37*slant);
    let seam=crack*(0.57+0.43*seed)+0.331*scatter;
    let mercury=border*(0.071+seam*(0.37+power)+0.29*p.song.w);
    let sheen=pin(n.x+0.39*n.y-0.917,0.057);
    let flare=VI_PEARL*sheen*(0.113+0.19*power);
    let pane=color*(0.893+0.29*power)+shine*(0.219+scatter+0.791*power)+flare;
    let edgeLight=mercury+VI_PEARL*0.291*strip;
    let silver=mix(pane,edgeLight,edge*(0.391+0.609*crack));
    let ring=glow*(0.091*power+0.211*p.song.w+0.219*p.light.x);
    return vec4f(silver+ring*(0.17+crack+0.49*edge),1.);
}

@fragment fn viAfterglow(p:Pixel)->@location(0) vec4f {
    let q=vec2f((2.*p.uv.x-1.)*s.view.x/s.view.y,1.-2.*p.uv.y);
    let t=s.special.y;
    let radius=length(q);
    let arch=turn(q,0.039*t);
    let fog=noise2(2.1*arch+0.23*t)+0.391*noise2(5.417*arch);
    let star=dust(arch*17.,t);
    let key=p.uv.x;
    let pitch=sampleHistory(key,0.);
    let light=pin(q.y+0.213*q.x+0.041*sin(3.71*q.x+t),0.091);
    let flash=mix(VI_ROSE,VI_BLUE,smoothstep(0.41,1.21,radius));
    let brightness=(0.071+0.139*pitch+0.079*light)*pin(radius,1.39);
    // The light broken free of the pane makes a second, much smaller
    // lens. The aperture is visible only between the flying pieces.
    let glint=turn(q,0.17*sin(0.391*t));
    let wake=viPulse(s.marks[0],s.marks[1],0.313*radius);
    let line=glint.y+0.023*glint.x*pitch;
    let core=pin(radius,0.039);
    let ray=pin(line,0.009)*pin(glint.x,0.591);
    let iris=pin(radius-0.191-0.069*pitch-0.073*wake,0.019);
    let fibers=noise2(31.17*arch/max(0.083,radius)+31.31*radius);
    let fringe=pin(glint.x*0.79+glint.y,0.009)*pin(radius,0.191);
    let heat=0.177+0.71*pitch+0.57*wake;
    let ember=VI_AQUA*(0.17*iris+0.43*ray+0.731*fringe);
    let beads=VI_PEARL*(2.9*core+0.83*ray+0.71*fringe);
    let glass=VI_BLUE*(0.241+0.53*fibers)*pin(radius,0.63);
    let lens=ember*(0.71+heat)+beads+glass*(0.491+heat);
    return vec4f(VI_DUSK+flash*brightness*fog+VI_PEARL*star+lens,1.);
}
