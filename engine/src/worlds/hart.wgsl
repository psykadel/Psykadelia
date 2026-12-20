// A flooded grove. The bank and the wire share the same waterline.
// Each of the twelve pendants carries one pitch, independently of the
// slower, root-to-tip sweep of the antlers on a bass hit.
fn hartBearing()->vec3f{
    let t=s.orbit.x;
    let seed=2.317*edition(90.);
    let head=0.457*sin(0.267*t+seed)+0.141*sin(0.619*t)+0.089*s.poise.w;
    let bow=0.053*sin(0.612*t+seed)+0.001-0.183*s.poise.y;
    return vec3f(bow,head,0.061*cos(0.387*t+seed)+0.047*s.poise.x);
}
fn raiseHart(input:Joint,key:vec3u)->Joint{
    var j=input;
    let t=s.orbit.x;
    let angle=hartBearing();
    let side=select(-1.,1.,key.z!=0u);
    let u=length(j.p.xy);
    let wave=front(0u,vec4f(u*0.49),0.229,0.539,sign(j.p.x));
    j.glow=0.071+0.47*wave+0.11*s.lead.y;
    if key.x==1u {
        j.glow+=0.341*pitchLight(f32(key.y)+select(5.,0.,side<0.));
    }else if key.x==2u {
        let root=vec3f(0.141*side,-0.018,-0.074);
        let hear=front(2u,vec4f(0.137),0.317,0.527,side);
        let swivel=0.19*cos(1.7*t+1.317*side)+0.187*hear;
        j.p-=root;
        j=rotateJoint(j,vec3f(0.,side*swivel,side*(0.41*swivel-0.109)));
        j.p+=root;
    }else if key.x==3u {
        let tone=pitchLight(f32(key.y));
        let anchor=f32(key.z)/255.;
        let hang=anchor-j.p.y;
        let swing=0.091*sin(2.519*t+0.329*f32(key.y))+angle.z;
        let pull=0.114*cos(1.939*t+0.57*f32(key.y))+angle.x;
        j.p.x+=swing*hang;
        j.p.y+=(0.5*(swing*swing+pull*pull)+0.071*tone)*hang;
        j.p.z-=pull*hang;
        j.glow=0.071+1.73*tone+0.217*wave;
    }
    j=rotateJoint(j,angle);
    let breath=0.024*cos(0.794*t)+0.032*s.feeling.z;
    j.p=j.p*(0.769+breath)+vec3f(0.,0.001+0.021*s.poise.y,0.);
    return j;
}

// Iridescent enamel in the ruff and a map of the grove in the silver.
// Shade in rest space so the chased patterns turn with the face.
fn hartGilt(x:CarvedCorner,c:vec3f,rim:f32,r:vec3f)->vec3f{
    let p=vec3f(abs(x.local.x),x.local.yz);
    let gold=vec3f(1.71,0.623,0.117);
    let ice=vec3f(0.097,0.937,1.21);
    if x.finish==3u {
        return c*(0.317+0.721*x.aura)+gold*rim;
    }
    if x.finish==1u {
        let band=sin(107.*p.y+71.*p.x+1.97*r.x);
        return c*(0.719+0.371*sq(band))+vec3f(0.069,0.827,0.771)*x.aura+gold*rim;
    }
    if x.finish==0u {return c*0.24;}
    if x.finish==4u {return c*1.41+gold*0.67;}
    let vein=sin(31.*p.y+4.71*sin(15.4*p.x+4.61*p.z+3.1*p.y));
    let stroke=pin(sin(57.*p.x+9.7*p.y+2.1*vein),0.17);
    let leaf=pin(vein,0.17);
    let veinGold=(0.191*leaf+0.59*leaf*stroke+stroke*0.117)*gold;
    let verdigris=vec3f(0.029,0.191,0.111);
    let silver=vec3f(0.327,0.547,0.679);
    let glaze=select(silver,verdigris,x.finish==2u);
    let porcelain=glaze*(0.141+0.337*max(0.,x.normal.y)+0.311*sq(vein));
    return c*0.51+porcelain+veinGold+ice*(rim+x.aura*(0.53*leaf+0.371*stroke));
}

fn hartWater(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let d=abs(x);
    let h=0.71*sin(8.41*x-0.81*t-4.1*z)+0.23*sin(19.7*x+1.91*t);
    let crest=0.513*smoothstep(0.26,1.,d)*sq(sin(0.441*t+3.379*d));
    let current=x*(1.591+0.19*z)+0.087*sin(6.31*x+0.37*t+3.7*z);
    let amplitude=d*(0.131+0.371*z)+0.071;
    let y=-0.766+0.161*d+crest+h*amplitude+0.401*z*(d-0.313);
    return vec2f(current+0.103*note,y+note*(0.726+0.417*d));
}
fn hartFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(hartWater(x,z,note),0.937-0.29*z,3.61*x+1.57*z);
}
fn hartOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return hartWater(2.*u-1.,0.073+k*0.213,0.317*note+scatter);
}

// Four depths from just two staggered groves, seen through mist and
// reflected in the lake. Fold the trunks into low forks near the canopy.
fn hartGrove(p:vec2f,z:f32,seed:f32)->vec2f{
    let u=p.x*(2.419+1.487*z)+seed+0.201*p.y*p.x;
    let cell=floor(u);
    let pick=seedAt(vec2f(cell,z));
    let v=p.y+0.971*pick-0.427;
    let x=fract(u)-0.5+0.091*sin(v*3.1+pick*23.)+0.13*(pick-0.5);
    let y=fract(2.19*v+pick);
    let bark=0.011*sin(37.*p.y+11.*pick)+0.007*sin(81.*p.y+4.1*pick);
    let r=0.057+0.137*sq(pick)+0.147*pin(p.y+0.557,0.127)+bark;
    let trunk=abs(x)-r*(1.-0.29*satur(p.y+0.21));
    let branch=select(x,-x,fract(21.*pick)>0.5);
    let fork=abs(branch-0.369*y)-0.07*(1.-y)-bark+smoothstep(0.71,1.,y)*0.117;
    let tree=min(trunk,fork+0.17*(1.-smoothstep(-0.39,0.33,v)));
    let cut=1.-smoothstep(0.35,0.49,abs(fract(u)-0.5));
    let veil=0.5+0.5*smoothstep(-0.27,0.41,p.y);
    return vec2f(stroke(max(0.,tree),0.,0.029),pin(tree,0.021))*cut*veil;
}

@fragment fn hart(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,85u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=q.p;
    let seed=edition(90.)*3.379;
    let y=p.y+0.539;
    let water=1.-smoothstep(-0.013,0.009,y);
    let wave=radialWake(length(vec2f(p.x*0.61,y*2.013)));
    let chop=noise2(p*vec2f(4.1,87.)-vec2f(0.21,1.31)*t)-0.5;
    let ripple=(chop+0.141*sin(136.*y+2.41*t))*(0.331+0.113*wave)*water;
    let v=vec2f(p.x+0.61*ripple,abs(y)-0.539+ripple-0.83*y*water);
    let tendril=0.029*cos(4.1*v.y+2.41*v.x+0.291*t+seed);
    let treetops=smoothstep(0.17,1.07,v.y)*smoothstep(0.657,1.41,abs(v.x));
    let moon=v-vec2f(0.109*sin(t*0.307+seed),0.342+0.043*s.poise.y);
    let r=length(moon);
    let a=atan2(moon.y,moon.x);
    let haze=weaveCloud(v*vec2f(2.41,4.13)+vec2f(t*0.049,seed));
    let drift=sin(0.157*t+seed);
    let grove=hartGrove(v+vec2f(0.61*tendril,0.),1.,0.29*drift+seed+11.);
    let near=hartGrove(v+vec2f(-tendril,0.),0.,0.47*drift+seed+33.);
    let foliage=noise2(v*vec2f(23.31,5.)+vec2f(t*0.091,0.));
    let shade=smoothstep(0.413,1.079,abs(v.x))+0.09*haze;
    let shafts=sq(0.5+0.5*sin(15.*v.x-3.1*v.y+2.*foliage+0.27*t));
    let ice=vec3f(0.071,0.919,0.753);
    let night=vec3f(0.041,0.079,0.269);
    let brass=vec3f(1.37,0.497,0.071);
    let forest=ice*(0.11+0.39*shafts)*pin(v.y,0.873);
    var c=(forest+night)*haze*(1.-0.73*grove.x);
    c+=ice*(0.059*grove.y+0.119*foliage)*shade;
    let fog=pin(v.y+0.451,0.371)*sq(haze+0.31);
    c+=ice*fog*(0.49+0.31*s.chord.w);
    c*=1.-0.89*near.x*shade;
    c+=(night+brass*0.13)*near.y*shade;
    let jade=weaveCloud(17.*v+vec2f(37.*tendril,0.031*t));
    let leaves=treetops*smoothstep(0.39,0.69,jade+0.191*foliage);
    c=mix(c,night*0.21,leaves);
    c+=ice*pin(jade+0.19*foliage-0.487,0.063)*treetops*(0.079+0.133*s.lead.z);
    let circle=0.261+0.031*s.poise.z;
    let facets=cos(31.*a+3.11*r+0.34*t+0.91*sin(9.*a-0.21*t));
    let ring=pin(r-circle,0.017)+0.47*pin(r-circle-0.051,0.007);
    let mask=1.-smoothstep(circle-0.011,circle,r);
    let moonlight=ring+pin(r-circle,0.21)*(0.37+0.271*facets*facets+0.27*wave);
    c=mix(c,night*0.43+ice*0.21*haze*haze,mask);
    c+=brass*(0.671+0.29*s.lead.y)*moonlight*(1.-mask);
    c+=ice*pin(sin(41.*r-0.47*t+0.51*facets),0.11)*mask*0.33;
    c=mix(c,c*vec3f(0.51,0.39,0.67)+ice*wave*0.27,water);
    c+=brass*pin(y,0.013)*sq(haze);
    c=inlay(p,85u,c);
    let motes=dust(9.*p-vec2f(0.21,0.417)*t,t)+0.47*dust(17.*p+vec2f(0.41,-0.53)*t,t+7.);
    c+=brass*motes*(1.07+1.79*s.kit.z);
    return expose(q,c/(1.+0.219*c));
}
