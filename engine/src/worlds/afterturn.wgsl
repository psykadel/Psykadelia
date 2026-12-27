// Radial motion alone. The orientation of the local Gabor wavelets
// alternates between +45 and -45 degrees on neighbouring circles.
// This is the Pinna–Brelstaff illusion, with the push of the bass
// replacing the movement of the observer.
fn afterturnScale()->f32 {
    let phase=TAU*s.wheel.x/4.+PI*floor(edition(211.)%2.);
    return 1.+s.transport.w*(0.157*cos(phase)+0.069*s.pose.w);
}
fn afterturnFold(x:f32,z:f32,note:f32)->Fold {
    let a=PI*x;
    let r=(0.787+0.91*z+0.47*note)*afterturnScale();
    return Fold(r*vec2f(cos(a),sin(a)),0.53-0.31*z,a+1.71*z);
}
fn afterturnOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    let r=(0.183+0.073*k+0.17*note+scatter)*afterturnScale();
    return r*vec2f(cos(a),sin(a));
}

@fragment fn afterturn(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,206u);
    if q.gain<=0. {return vec4f(0.);}
    let size=afterturnScale();
    let p=q.p/size;
    let t=s.orbit.x;
    let aa=fieldPixel()/size;
    let r=length(p);
    let theta=atan2(p.y,p.x);
    let side=tanh(p.x*1.7);
    let hit=front(0u,vec4f(0.59*r),0.31,0.47,side);
    let snap=front(2u,vec4f(0.61*abs(r-0.79)),0.23,0.33,side);
    let hat=front(4u,vec4f(0.47*abs(0.391-r)),0.29,0.27,side);
    let ink=vec3f(0.011,0.007,0.057);
    let blue=vec3f(0.013,0.091,0.47);
    let cyan=vec3f(0.017,0.913,1.39);
    let violet=vec3f(0.191,0.019,0.47);
    let cherry=vec3f(1.19,0.031,0.193);
    let brass=vec3f(1.49,0.71,0.047);
    let snow=vec3f(1.91,1.61,1.79);
    let spacing=0.219;
    let lane=max(1.,floor(r/spacing));
    let row=lane+0.5;
    let ring=(r/spacing-row);
    let positive=fract(lane*0.5)>0.1;
    let slope=select(-1.,1.,positive);
    let count=row*8.;
    let u=fract(theta*count/TAU+0.317*lane)-0.5;
    let b=vec2f(ring,u*(TAU/8.));
    let bell=exp(-19.71*dot(b,b));
    let pitch=0.5+0.491*cos(theta*3.);
    let band=height(pitch*127.,0);
    let palette=select(mix(brass,cherry,0.37),cyan,positive);
    let shade=select(violet,blue,positive);
    let f=(b.x+slope*b.y)*13.71;
    let gabor=0.5+0.5*cos(f);
    let armour=0.47+0.37*cos(0.73*t-4.71*r);
    let radial=pin(ring,0.29);
    let light=mix(palette,snow,0.67*sq(gabor));
    let ringLight=(0.17+0.43*band+0.53*hit+0.53*hat);
    let power=(0.53+ringLight)*bell;
    let pane=1.-smoothstep(0.331,0.5,abs(ring));
    let base=ink+shade*sq(pane)*0.49+palette*0.047*radial;
    var c=mix(base,ink,bell);
    c+=light*power*sq(gabor);
    c+=palette*pin(abs(ring)-0.441,0.019+aa)*(0.059+0.051*armour+0.27*snap);
    let glint=pin(abs(f)-6.283,0.37+aa*37.)*bell;
    c+=snow*glint*(0.11+0.33*hat);
    let iris=0.171+0.011*s.lead.z;
    let pupil=pin(r,0.093);
    let ray=0.5+0.5*cos(39.*theta+sin(theta*11.+0.47*t));
    let star=0.5+0.5*cos(8.*theta+0.73*sin(8.*theta));
    let flare=0.079+0.089*sq(star);
    let gem=ink*0.31+blue*(0.33+ray)*pin(r-iris+0.039,0.031);
    let sun=brass*sq(pin(r,flare))*(0.31+hit)+snow*sq(pupil)*(0.47+snap);
    c=mix(gem+sun,c,smoothstep(0.17,0.241,r));
    c+=cyan*pin(r-iris,0.005+0.37*aa)*(0.47+0.67*hat);
    return expose(q,c);
}
