// Manyfold • a hyperbolic mosaic. Repeated mirror inversions fit a
// hand-cut feather into the (2,4,6) triangle. The feather and the bright
// contour use opposite directions through one moving Möbius lens.
struct Lens { center:vec2f,spin:f32,size:f32,tilt:f32,breath:f32 }
fn manyEyes()->Lens{
    let t=s.orbit.x;
    let alt=2.39996*edition(43.);
    let arc=TAU*fract(s.wheel.z/8.);
    let eye=vec2f(0.193*sin(0.27*t+alt)+0.079*s.pose.x,0.173*cos(arc)+0.039*s.pose.z);
    let spin=TAU*fract(s.wheel.x/48.)+0.073*t;
    let tide=0.5+0.49*cos(arc+1.491+0.41*sin(0.221*t));
    let size=0.883+0.551*sq(tide)+0.071*s.poise.z+0.046*s.chapter.w;
    let tilt=0.43*sin(0.319*t+alt)+0.113*s.poise.x;
    let breath=0.19*s.lead.z+0.21*s.poise.z+0.14*s.chapter.w;
    return Lens(eye,spin,size,tilt,breath);
}
fn discMove(p:vec2f,c:vec2f)->vec2f{
    let d=vec2f(1.+dot(p,c),c.x*p.y-c.y*p.x);
    return complexProduct(p+c,vec2f(d.x,-d.y))/dot(d,d);
}
fn reverseDisc(h:Lens,p:vec2f)->vec2f{
    let v=turn(discMove(turn(p,-h.tilt),h.center),-h.spin);
    return h.size*v*inverseSqrt(max(0.017,1.-dot(v,v)));
}
fn mirrorFold(x:f32,z:f32,note:f32)->Fold{
    let h=manyEyes();
    let a=PI*x+0.19*z;
    let k=0.5+0.5*cos(6.*a);
    let radius=0.217+0.241*sq(k)+0.317*note+0.11*z;
    let angle=a+0.061*sin(12.*a)*(0.71+0.29*z);
    let p=vec2f(cos(angle),sin(angle))*radius;
    let tint=2.491*k+0.31*cos(3.*a)+z*2.77+0.19*s.orbit.x;
    return Fold(reverseDisc(h,p),0.481+0.263*k,tint);
}
fn mirrorOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let h=manyEyes();
    let a=TAU*u;
    let radius=0.477+0.19*k+0.09*cos(6.*a)+0.041*note+scatter;
    return reverseDisc(h,vec2f(cos(a),sin(a))*radius);
}
fn sixWay(p:vec2f)->vec2f{
    // The first reflection reduces 0..90 degrees to 0..60.
    let lo=vec2f(-0.8660254,0.5);
    let hi=vec2f(-0.5,0.8660254);
    let v=abs(p);
    let q=v-2.*lo*max(0.,dot(v,lo));
    return q-2.*hi*max(0.,dot(q,hi));
}
fn featherCell(p:vec2f)->vec3f{
    var q=p;
    let c=vec2f(1.41421356,0.);
    var weight=1.;
    for(var i=0;i<12;i++){
        let a=sixWay(q)-c;
        let d=dot(a,a);
        if d>=1. {return vec3f(a+c,weight);}
        q=a/d+c;
        weight/=d;
    }
    return vec3f(sixWay(q),weight);
}
fn featherEye(p:vec2f,h:Lens,px:f32,note:f32,t:f32,tone:f32)->vec3f{
    let u=p*2.41421356;
    let radius=length(u);
    let a=atan2(u.y,u.x);
    let axis=0.533*radius-u.y;
    let turnheel=TAU*fract(s.wheel.z/8.);
    let wind=0.391*sin(3.7*radius-0.431*t+1.17*note);
    let opening=0.671+0.471*h.breath+0.171*cos(turnheel+wind)+0.113*note;
    let seed=u-vec2f(0.679,0.);
    let x=seed.x;
    let y=seed.y;
    let pupil=vec2f(x,y/(0.69+0.27*opening));
    let r=length(pupil);
    let phi=atan2(pupil.y,pupil.x);
    let rise=0.183+0.041*sin(4.1*radius+wind);
    let lid=abs(y)-rise*opening*(1.-sq(x/0.311));
    let iris=r-0.127-0.031*note;
    let shell=1.-smoothstep(-px,px,lid);
    let cut=length(pupil*vec2f(1.61,1.))-0.089-0.027*note;
    let pupilShape=1.-smoothstep(-px,px,cut);
    let black=vec3f(0.004,0.001,0.013);
    let turquoise=vec3f(0.019,1.317,1.019);
    let azure=vec3f(0.013,0.079,1.219);
    let rose=vec3f(1.53,0.019,0.129);
    let ruby=vec3f(0.211,0.017,0.83);
    let amber=vec3f(1.917,0.589,0.043);
    let gold=vec3f(1.839,1.197,0.297);
    let glint=vec3f(1.79,1.63,1.307);
    let color=0.51+0.49*cos(7.13*radius+0.291*t+3.*a+1.41*note);
    let cobalt=mix(azure,turquoise,color);
    let flame=mix(ruby,rose,smoothstep(0.27,0.77,color));
    let shifts=0.5+0.49*cos(vec3f(0.,2.113,4.163)+tone+0.91*radius+0.37*note);
    let dye=1.631*shifts*shifts+0.007;
    let pupilColor=mix(dye,glint,0.017);
    let angle=0.5+0.5*cos(24.*phi+13.37*r+2.137*sin(4.*phi+0.71*t));
    let vein=streakAt(angle-0.21,0.111,px*24./(r+0.011));
    let sphere=pin(iris+0.041,0.057);
    let thin=streakAt(iris,0.0067,px);
    let edge=streakAt(cut,0.0031,px);
    let shine=pin(length(pupil-vec2f(-0.063,0.049)),0.014);
    let arc=pin(r-0.073,0.013);
    let clarity=1.-smoothstep(0.007,0.031,px);
    let lens=(0.331+0.487*angle*clarity+0.151*(1.-clarity))*sphere;
    let irisGlow=pupilColor*(0.043+0.113*vein+0.871*lens);
    let eye=mix(irisGlow+mix(dye,amber,0.41)*(0.39*thin+0.117*arc),black,pupilShape);
    let living=eye+glint*(0.113*edge+0.741*shine);
    let cusp=streakAt(lid,0.0061,px)+0.413*streakAt(lid-0.021,0.0047,px);
    let fan=31.81*radius-7.37*a+3.93*sin(5.1*radius+2.17*a+0.13*t);
    let vane=sin(21.*a+8.73*radius+0.791*wind);
    let stitch=streakAt(sin(fan+1.7*vane+0.43*t),0.071,px*41.);
    let pulse=0.51+0.48*cos(fan-1.091*t+3.43*vane);
    let goldLine=streakAt(axis-0.017,0.0047,px)+0.471*streakAt(axis-0.057,0.0037,px);
    let looped=streakAt(0.19-abs(y-0.19)-0.113*sq(1.-radius),0.0067,px);
    let twill=0.041+0.229*sq(pulse)+0.23*stitch;
    let base=mix(cobalt,flame,0.5+0.489*sin(6.*a+8.79*radius+wind));
    let curl=0.53*looped+0.73*goldLine;
    let bead=pin(length(vec2f(axis-0.03,radius-0.31)),0.017);
    let metal=mix(gold,dye,0.361)*(0.271*curl+0.417*stitch*sq(pulse))+glint*bead;
    let necklace=streakAt(radius-0.136-0.031*note,0.0091,px);
    let heart=mix(azure,rose,color)*pin(radius,0.173)+gold*necklace*0.39;
    let fronds=mix(base,dye,0.43)*twill+metal+0.417*heart;
    return mix(fronds,living,shell)+mix(dye,amber,0.371)*cusp*0.479;
}
@fragment fn mirror(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,38u);
    if q.gain<=0.{return vec4f(0.);}
    let h=manyEyes();
    let p=turn(q.p/h.size,h.spin);
    let id=p*inverseSqrt(1.+dot(p,p));
    let v=turn(discMove(id,-h.center),h.tilt);
    let cell=featherCell(v);
    let px=2.41421356*fieldPixel()*cell.z/h.size*sqrt(1.-dot(id,id));
    let t=s.orbit.x;
    let direction=atan2(v.y,v.x);
    let note=height(127.*(0.5+0.491*cos(3.*direction+0.19*t)),0);
    let tone=0.219*t+4.71*length(v)+0.671*sin(2.*direction+0.21*t)+2.137*s.climate.x+2.191*v.x;
    let color=featherEye(cell.xy,h,px,note,t,tone);
    let pulse=0.437+0.359*note+0.137*q.band+0.331*radialWake(length(v)*1.371);
    let weight=0.211+0.789*(1.-smoothstep(0.437,0.943,length(v)));
    let dark=vec3f(0.011,0.003,0.029);
    let fade=1.-smoothstep(0.093,0.191,px);
    return expose(q,mix(dark,color,pulse*weight*fade));
}
