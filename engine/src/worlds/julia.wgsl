// Evergarden • an evolving quadratic Julia set. The bright native
// contour is a preimage of a sounding circle. Applying three square roots
// in a co-rotating frame keeps the branches sewn as the music turns.
struct Garden { c:vec2f, pivot:vec2f, tilt:f32, zoom:f32, tendril:f32, order:f32 }
fn complexProduct(a:vec2f,b:vec2f)->vec2f{
    return vec2f(a.x*b.x-a.y*b.y,a.x*b.y+a.y*b.x);
}
fn gardenBasis()->Garden{
    let t=s.orbit.x;
    let rotation=TAU*fract(s.wheel.z/16.);
    let u=rotation+t*0.053+2.399*edition(26.);
    let phi=2.011+0.791*cos(u+0.09*sin(0.11*t))+0.047*s.poise.y;
    let lambda=(1.101+0.053*sin(0.131*t+u))*vec2f(cos(phi),sin(phi));
    let raw=0.5*lambda-0.25*complexProduct(lambda,lambda);
    let c=raw*(0.739/max(0.739,length(raw)));
    let tilt=0.213*sin(t*0.333)+0.387*cos(u+0.91)-0.227+0.079*s.pose.z;
    let drift=vec2f(0.071*s.pose.x,0.053*sin(t*0.331));
    let zoom=0.926+0.121*cos(0.29*t+0.57)+0.061*s.chapter.w;
    let twist=0.461*sin(0.163*t)+0.31*s.tone.x;
    let order=1.+floor(fract(0.611+0.381966*edition(26.))*4.);
    return Garden(c,drift,tilt,zoom,twist,order);
}
fn petalPreimage(g:Garden,a:f32,d:f32)->vec2f{
    var theta=8.*a*g.order;
    var r=d;
    for(var i=0;i<3;i++){
        let value=vec2f(r,0.)-turn(g.c,-theta);
        theta=0.5*(theta+atan2(value.y,value.x));
        r=sqrt(length(value));
    }
    let polar=(theta+0.84*r-g.tendril)/g.order;
    return r*vec2f(cos(polar),sin(polar));
}
fn juliaFold(x:f32,z:f32,note:f32)->Fold{
    let g=gardenBasis();
    let t=s.orbit.x;
    let a=PI*x+0.047*t-0.371*z;
    let root=petalPreimage(g,a,2.731+1.179*note);
    let r=length(root);
    let tail=0.511+0.481*cos(5.*a-4.217*z+0.371*t);
    let wave=1.-0.41*z-0.241*tail*z;
    let swell=0.847+0.087*tail-0.557*note;
    let ang=0.117*z+0.061*sin(3.11*z+4.*a-0.31*t);
    let p=turn(root*(wave*swell),ang+g.tilt)*(0.61+0.39/g.zoom);
    return Fold(g.pivot+g.zoom*p,0.627+0.171*tail+0.124*r,4.*a-2.39*z+0.117*t+1.37*r);
}
fn juliaOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let g=gardenBasis();
    let angle=TAU*u+g.tilt;
    let ray=vec2f(cos(angle),sin(angle));
    let r=0.169+0.147*k+0.081*cos(4.*angle+g.tendril)+0.29*note+0.13*scatter;
    return g.pivot+g.zoom*(turn(g.c,g.tilt)*0.217+ray*r);
}
fn orbitPin(d:f32,w:f32,pixelArea:f32)->f32{
    let area=w*w+pixelArea;
    return w*sqrt(area)/(area+d*d);
}
fn gardenPin(d:f32,w:f32,pixel:f32)->f32{
    return orbitPin(d,w,pixel*pixel);
}
fn fern(a:vec2f,g:Garden,band:f32,t:f32)->vec3f{
    let spin=vec2f(cos(g.tendril+0.131*t),sin(g.tendril+0.131*t));
    var point=a;
    // A full pixel in the folded plane spans several in a single Julia
    // copy. Bound the time derivative near a bifurcation separately.
    let footprint=fieldPixel()*(0.47+0.94*g.order)/g.zoom;
    let scaleSquared=vec2f(footprint*footprint,0.0011*0.0011);
    var change=vec2f(0.);
    var w=vec2f(1.,0.);
    var decay=1.;
    var cloud=0.;
    var trap=vec4f(0.);
    var silk=vec3f(0.);
    var count=0.;
    for(var layer=0;layer<34;layer++){
        let z=point;
        let r2=dot(z,z);
        let span=vec2f(dot(w,w),dot(change,change));
        if r2>121. || max(span.x,span.y)>100000000. {break;}
        let pixelSize=scaleSquared*span;
        let area=max(pixelSize.x,pixelSize.y);
        let square=complexProduct(z,z);
        // Beyond this filter width the orbit contributes exactly zero
        // pigment. Continue the orbit for the final distance estimate.
        if area<0.611*0.611 {
            let r=sqrt(r2);
            let q=complexProduct(square,spin)/(r2+0.001);
            let ray=complexProduct(q,q);
            let green=0.51+0.477*q.y;
            let line=0.571+0.179*ray.x+0.117*q.y;
            let glow=0.51+0.487*ray.y;
            let flare=0.5+0.497*q.x;
            let droplet=length(vec2f(abs(z.x)-0.491,z.y+0.171*q.y));
            let shell=orbitPin(r-line,0.011,area)+0.51*orbitPin(r-line-0.073,0.007,area);
            let rim=orbitPin(r-line+0.039,0.014,area);
            let cut=orbitPin(droplet-0.24,0.013,area)+orbitPin(droplet,0.027,area);
            let iris=orbitPin(abs(z.y)-r*0.281,0.011,area)*pin(r-0.431,0.261);
            let stroke=0.81*shell+0.54*cut+0.417*iris;
            let fog=orbitPin(r-line,0.093,area);
            let fade=decay*(1.-smoothstep(0.139,0.611,sqrt(area)));
            let lives=fade*(0.63+0.371*flare);
            let pearl=vec4f(stroke*green,rim*sq(glow),iris+cut,stroke*(1.-green));
            let lit=vec3f(shell,0.61*rim+0.38*cut,0.19*iris*glow)*lives;
            trap=max(trap,pearl*lives);
            silk+=lit;
            cloud+=fade*fog;
        }
        decay*=0.887;
        change=2.*complexProduct(change,z)+vec2f(1.,0.);
        w=2.*complexProduct(w,z);
        point=square+g.c;
        count+=1.;
    }
    let v=length(point);
    let differential=length(w);
    let angle=complexProduct(point,vec2f(w.x,-w.y))/max(0.0001,v*differential);
    let lightSource=satur(0.16+0.841*abs(dot(angle,vec2f(0.713,0.661))));
    let h=0.5*log(max(2.,v*v));
    let dist=v*h/max(0.001,differential);
    let spread=max(footprint,0.0011*length(change)/max(0.0001,differential));
    let pixels=dist/max(0.0001,spread);
    let detail=smoothstep(0.71,5.,pixels);
    let lighting=mix(0.57,lightSource,detail);
    let edge=count-log2(h);
    let contour=sin(0.81*edge+0.173*t);
    let shine=0.5+0.49*cos(1.27*edge+0.281*t);
    let slope=pin(contour,0.217);
    let warmth=0.5+0.49*cos(0.23*t+0.881*cloud+3.311*a.x);
    let gold=vec3f(1.791,0.637,0.073);
    let green=vec3f(0.001,1.183,0.491);
    let ice=vec3f(0.019,0.617,1.631);
    let pink=vec3f(1.241,0.017,0.289);
    let plum=vec3f(0.211,0.017,1.31);
    let cyan=mix(ice,green,warmth);
    let hot=mix(pink,gold,0.31+0.69*warmth);
    let tone=0.5+0.461*cos(0.641*edge+0.137*t);
    let recess=mix(plum,cyan,tone);
    let glint=0.311*sq(lighting)+0.397*pow(lighting,5.);
    let gemstone=mix(recess,hot,0.06+0.616*shine);
    let foil=noise2(vec2f(0.71*edge,0.091*t));
    let metal=gemstone*(0.019+0.671*glint+0.14*slope)*(0.371+0.51*foil);
    let suture=gardenPin(dist-0.063,0.0067,spread)+0.47*gardenPin(dist-0.141,0.013,spread);
    let rim=mix(gold,cyan,sq(warmth))*gardenPin(dist-0.021,0.0131,spread)+0.72*hot*suture*sq(lighting);
    let body=trap.x*cyan+trap.y*plum+trap.z*gold+trap.w*hot;
    let halo=silk.x*mix(pink,ice,0.57)+silk.y*plum+silk.z*ice;
    let thin=plum*cloud*(0.003+0.006*band);
    let film=0.043*halo+0.241*body;
    let fade=1.-smoothstep(0.051,0.381,dist);
    let visible=smoothstep(0.17,2.57,pixels)*smoothstep(1.73,11.,v);
    let surface=fade*(metal+0.53*rim)*visible;
    let live=0.671+0.841*band;
    return (film+surface)*live+thin;
}
@fragment fn julia(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,21u);
    if q.gain<=0.{return vec4f(0.);}
    let g=gardenBasis();
    let t=s.orbit.x;
    let p=turn(q.p-g.pivot,-g.tilt)/g.zoom;
    let r=length(p);
    let edge=1.671;
    let scale=select(1.,edge*edge/max(0.01,r*r),r>edge);
    let outer=smoothstep(1.37,1.941,r);
    let theta=atan2(p.y,p.x)*g.order-0.84*r*scale+g.tendril;
    let off=0.113+0.071*cos(0.191*t);
    let center=g.c*off;
    let a=vec2f(cos(theta),sin(theta))*r*scale+center;
    let activeBand=q.band*smoothstep(0.019,0.193,r);
    var inside=vec3f(0.);
    if r>0.117 {inside=fern(a,g,activeBand,t);}
    let shadow=(0.913-0.63*outer)*smoothstep(0.117,0.283,r);
    let black=vec3f(0.003,0.001,0.019);
    let stars=dust(q.p*17.11-vec2f(0.041,-0.173)*t,t);
    // Twisted ovary. The sub register opens its aperture. Reserve the
    // middle of the picture for the beat ring and the voice particles.
    let ink=vec3f(0.013,0.719,1.37);
    let amber=vec3f(1.913,0.651,0.059);
    let pulse=0.097+0.037*s.chapter.w;
    let line=2.*theta+0.279*t+6.31*r;
    let tendril=0.51+0.47*cos(line);
    let valance=pulse+0.041*tendril;
    let thread=gardenPin(r-valance,0.0041,fieldPixel()*1.47);
    let arc=pin(r-valance-0.017,0.016)*sq(tendril);
    let shade=mix(ink,amber,0.517+0.437*sin(line+7.1*r));
    let c=shade*(0.137*thread+0.131*arc)+ink*pin(r-pulse,0.061)*0.057;
    return expose(q,black+c+shadow*inside+vec3f(1.191,0.613,0.261)*stars);
}
