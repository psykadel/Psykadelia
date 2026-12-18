// Lotus • a water garden under a glass sun. The outer whorls follow
// the circle of fifths, the inner six petals take every other note.
struct Lily { open:f32, turn:f32, pitch:f32, bend:f32, curl:f32 }
fn lilyForm()->Lily {
    let t=s.orbit.x;
    let arc=TAU*fract(s.wheel.z/8.);
    let e=edition(4.);
    let wave=sin(arc+2.39*e);
    // Let tension close the bloom and let the return to consonance
    // light the centre. A high lead leans the flower up toward the lens.
    let relief=satur(2.36*s.chord.w);
    let open=satur(0.49+0.16*wave+0.311*s.chord.x-0.535*(s.chord.y-0.33)+0.089*relief+0.23*s.poise.y);
    let spin=0.068*t+0.203*sin(0.321*t+1.41*e)+0.085*s.poise.x;
    let pitch=0.846+0.117*cos(arc+2.*e)+0.093*s.poise.y;
    let bend=0.127*sin(t*0.37+0.61*e);
    let curl=cos(2.41*e);
    return Lily(open,spin,pitch,bend,curl);
}
fn lilyPoint(l:Lily,q:vec2f)->vec2f {
    return turn(q*vec2f(1.,l.pitch)/(1.+l.bend*q.y),l.turn);
}
// The seam curls from the live outer lip to the centre through
// the same projection as the petals beneath it.
fn petalTilt(l:Lily,r:f32,j:f32)->f32 {
    return 0.259*j+0.117*sin(s.orbit.x*0.43+1.75*j)+l.curl*0.617*r*(0.92-l.open);
}
fn lotusFold(a:f32,z:f32,note:f32)->Fold {
    let l=lilyForm();
    let lip=0.5+0.5*cos(6.*a);
    let bloom=(0.49+0.519*lip+0.062*cos(12.*a))*(0.84+0.26*l.open);
    let r=bloom*(1.-0.72*z)+note*(0.396-0.21*z);
    let angle=a+petalTilt(l,r,2.33*z);
    let pt=lilyPoint(l,vec2f(cos(angle),sin(angle))*r);
    return Fold(pt,0.48+0.45*lip,2.51*abs(a)/PI+0.59*lip+2.11*z-1.03);
}
fn lotusOrbit(a:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let l=lilyForm();
    let r=(0.207+0.759*k+0.072*note+scatter)*(0.81+0.183*cos(12.*a));
    let angle=a+petalTilt(l,r,2.*(1.-k));
    return lilyPoint(l,vec2f(cos(angle),sin(angle))*r);
}
fn lotusPool(xy:vec2f,r:f32,a:f32,t:f32)->vec3f {
    let flow=sin(1.31*r-0.29*t+3.*a)+0.37*sin(9.*a+0.61*t-3.74*r);
    let ripple=sin(26.*r+5.31*flow-1.37*t);
    let bed=noise2(2.79*xy+vec2f(0.23*flow,0.107*t));
    let blue=mix(vec3f(0.032,0.017,0.148),vec3f(0.011,0.351,0.51),bed);
    let caustic=pin(ripple+0.813*flow,0.193);
    let pool=pin(r-1.113,0.731)*(0.33+0.47*bed);
    var c=blue*(0.14+pool*(0.41+0.193*ripple+0.31*caustic));
    let trail=2.81*vec4f(r)+0.071*flow-10.4*s.marks[0];
    let touch=s.marks[1]*(1.-smoothstep(vec4f(0.20),vec4f(0.49),s.marks[0]));
    let wave=dot(touch,vec4f(1.)/(1.+64.*trail*trail));
    let gold=vec3f(0.736,0.211,0.019);
    c+=pool*(0.211*wave+0.112*caustic)*gold+0.67*dust(xy*13.,t)*blue;
    let echo=0.5+0.5*cos(6.*a+0.83*t+4.23*r);
    c+=vec3f(0.063,0.013,0.134)*pool*sq(echo);
    return c;
}
fn lotus(p:vec2f,t:f32,band:f32)->vec3f {
    let l=lilyForm();
    let flat=turn(p,-l.turn);
    let xy=flat/max(0.47,l.pitch-l.bend*flat.y)*vec2f(l.pitch,1.);
    let r=length(xy)+0.00001;
    let a=atan2(xy.y,xy.x);
    let release=satur(2.36*s.chord.w);
    var c=lotusPool(xy,r,a,t);
    let white=vec3f(1.47,1.12,0.729);
    let sun=vec3f(1.72,0.532,0.042);
    let cobalt=vec3f(0.028,0.013,0.986);
    let jade=vec3f(0.011,0.98,1.49);
    let plum=vec3f(1.417,0.061,0.189);
    let extent=0.921+0.161*l.open;
    let pixel=fieldPixel();
    for(var i=0;i<3;i++){
        let j=f32(i);
        let root=0.124+0.063*l.open-0.039*j;
        let span=extent-j*(0.246+0.026*l.open);
        if r>root+span+0.095 {continue;}
        let u=(r-root)/span;
        let k=satur(u);
        let tilt=petalTilt(l,r,j);
        let group=select(1.,2.,i==2);
        let sectors=(a-tilt)*(12./TAU)/group;
        let arm=floor(sectors+0.5);
        let v=2.*(sectors-arm);
        // Keep phase and pitch periodic across the atan seam.
        let index=arm*group;
        let chord=pitchLight(7.*(index+12.));
        let high=0.5+0.5*cos(index*(3.*TAU/12.)+0.41*t+0.47*j);
        let b=u/(0.911+0.091*high+0.061*chord);
        let wing=4.*b*(1.-b);
        let width=wing*(0.907+0.063*l.open-0.039*k);
        let d=width-abs(v)*(0.991+0.13*k);
        // Convert the projected pixel to radial and angular coverage.
        // Fade the rim out before the adjacent petal takes over.
        let pixelV=min(0.37,pixel*(3.81/(r*group)+3.31/span));
        let lip=1.-smoothstep(0.871,1.,abs(v));
        let edge=smoothstep(-pixelV,pixelV,d)*lip;
        let mask=smoothstep(-0.37,0.043,d);
        let axis=v/max(width,0.197);
        let spine=pin(v,0.017+0.27*pixelV);
        let rim=pin(d-0.024,0.018+0.21*pixelV);
        let rim2=pin(d-0.117,0.012+0.29*pixelV);
        let facet=0.5+0.5*cos(3.75*axis+7.14*k+0.67*j+1.361*high);
        let film=0.5+0.5*sin(1.97*axis+4.811*k-1.11*j+0.337*t+0.37*sin(4.*v+3.81*k));
        let dye=mix(mix(cobalt,jade,film),plum,(1.-film)*k);
        let rib=0.5+0.5*cos(62.*b-11.*abs(v)-4.1*sq(v)+1.34*sin(31.*b));
        let rays=pow(rib,6.)*smoothstep(0.02,0.36,d);
        let strand=(0.21*spine+0.71*rim+0.21*rim2)*(0.723+1.54*chord);
        let ember=0.5+0.5*cos(12.*k-1.4*t+4.*v+2.*high);
        let glint=pow(facet,10.)*(0.061+0.321*sq(ember));
        let glass=(0.043+0.52*sq(facet)+0.089*rays+0.14*chord)*dye;
        let lining=mix(jade,white,0.031+0.827*chord);
        let grille=0.5+0.5*cos(31.*axis+2.7*high+0.729*sin(19.*k-1.33*t));
        let fleck=0.5+0.5*cos(97.*b-4.*abs(axis));
        let honey=pow(grille,6.)*sq(fleck)*smoothstep(0.21,0.71,d);
        let inner=pin(length(vec2f(1.8*(k-0.69),v*0.721))-0.123,0.013);
        let pollen=(0.071+0.347*chord)*honey+(0.096+0.46*chord)*inner;
        let glaze=pin(axis-0.36*sin(1.13*t+2.63*k+high),0.103)*pin(k-0.71,0.17);
        let ink=glass+lining*(glint+0.88*strand+0.23*rays*(0.21+chord))
            +white*pollen+sun*(0.13+0.81*chord)*glaze;
        let warmth=sun*(0.027+0.177*release)*pin(b-0.19,0.147);
        let vane=(ink+warmth)*(0.53+0.71*high)*(0.44+0.56*max(0.,wing));
        c=mix(c*(1.-0.911*mask*lip),vane,edge)+lining*0.061*pin(d,0.071)*lip;
    }
    if r>0.36 {return c*(0.82+0.511*band);}
    let star=sq(cos(6.*a-0.29*t));
    let heart=0.067+0.071*l.open+0.006*star;
    let ray=0.017*star+0.112+0.071*l.open;
    let stamen=sin(12.*a-5.*r+0.14*cos(6.*a+0.14*t)-0.18*t);
    let crown=pin(stamen,0.139)*pin(r-ray,0.039);
    // Intersect two opposing spiral families on the sun. Suppress
    // the fine points before they crowd the centre or a small window.
    let radius=r/heart;
    let theta=a+0.113*t+TAU*fract(s.wheel.x/48.);
    let spiral=vec2f(5.*theta-14.*radius,8.*theta+9.*radius);
    let grain=0.5+0.5*cos(spiral);
    let seed=grain.x*grain.y;
    let haze=smoothstep(3.5,11.,r/pixel);
    let inside=1.-smoothstep(0.69,1.11,radius);
    let light=mix(0.23,0.061+1.16*sq(seed),haze);
    c=mix(c,light*sun*(0.81+1.03*release)+0.096*plum,inside);
    let dawn=pin(r-heart,0.0057)*sun+0.71*crown*white+0.261*pin(r-ray,0.005)*jade;
    return c*(0.82+0.511*band)+dawn*(0.67+0.731*release+0.12*s.kit.x)*(1.-smoothstep(0.251,0.36,r));
}
