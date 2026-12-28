// Whorl. Follow the ridges of a luminous print as the ink cools
// into shelves of travertine. Z is elevation throughout the flight.
const WH_NIGHT=vec3f(0.007,0.013,0.053);
const WH_INK=vec3f(0.027,0.073,0.117);
const WH_SHELL=vec3f(1.571,1.271,0.81);
const WH_YELLOW=vec3f(1.479,0.711,0.013);
const WH_COPPER=vec3f(0.793,0.117,0.031);
const WH_CRIMSON=vec3f(1.437,0.019,0.183);
const WH_WATER=vec3f(0.031,0.93,0.713);
const WH_OCEAN=vec3f(0.009,0.271,0.713);
const WH_VIOLET=vec3f(0.317,0.057,0.591);

struct WhLens {
    t:f32, lift:f32, tilt:f32, bearing:f32, focal:f32, depth:f32,
    aim:vec3f, sun:vec2f,
}

fn whLens()->WhLens {
    let t=s.special.y;
    let aspect=s.view.x/s.view.y;
    let id=0.19*s.special.z;
    let close=1.-smoothstep(0.,7.77,t);
    let lift=smoothstep(10.29,17.437,t);
    let turnOut=smoothstep(9.317,19.131,t);
    let coast=smoothstep(16.33,25.319,t);
    let tilt=1.483*turnOut;
    let bearing=0.113*sin(id+0.373*t)+0.53*close-0.931*turnOut-0.913*coast;
    let focal=(1.917+0.411*turnOut)*min(1.,aspect*(1.067-0.227*lift));
    let depth=2.173-1.671*close+0.517*turnOut-0.571*coast;
    let aim=vec3f(close*vec2f(0.129*sin(id),0.127),0.351*lift);
    let sun=vec2f((-0.73+0.117*cos(id+0.27*t))*min(1.,0.819*aspect),0.53+0.123*coast);
    return WhLens(t,lift,tilt,bearing,focal,depth,aim,sun);
}

fn whRotate(v:vec3f,c:WhLens)->vec3f {
    let q=turn(v.xy,c.bearing);
    let w=turn(vec2f(q.y,v.z),-c.tilt);
    return vec3f(q.x,w);
}

struct WhShore {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) point:vec3f,
    @location(1) @interpolate(perspective,centroid) press:vec4f,
    @location(2) @interpolate(perspective,centroid) dye:vec4f,
    @location(3) @interpolate(perspective,centroid) land:vec4f,
    @location(4) @interpolate(perspective,centroid) normal:vec3f,
}

// A bass hit sends one hot front across the basins and out to
// sea. Preserve the previous fronts when two notes are close.
fn whSurge(r:f32)->f32 {
    let d=(s.marks[0]-0.617*r)*17.11;
    let front=dot(s.marks[1],vec4f(1.)/(1.+d*d));
    return min(1.,front);
}

@vertex fn whRaise(@location(0) point:vec4i,@location(1) normal:vec4f,
                   @location(2) codes:vec4u)->WhShore {
    let q=vec3f(point.xyz)*(2./32767.);
    let c=whLens();
    let r=f32(codes.w)/255.;
    let center=0.031*(1.-r);
    let key=satur(0.5+0.601*(q.x-center)/max(0.057,r));
    let now=sampleHistory(key,0.);
    let detail=sampleDetail(key*127.,0);
    let trail=sampleHistory(key,203.*r);
    let lag=detailHistory(key,203.*r);
    let attack=detail.z;
    let high=0.319*now+0.431*trail+0.17*attack;
    let bulge=satur(1.-r);
    // All xy stay fixed, including the shoreline. Even a vertical
    // wall can't fold over its neighbor during a full-band attack.
    let surge=whSurge(r);
    let rise=bulge*0.081*surge+q.z*(0.631+0.167*now+0.097*s.rhythm.x)+0.341*bulge*high;
    let pos=vec3f(q.xy,c.lift*rise);
    let p=whRotate(pos-c.aim,c);
    let n=whRotate(normal.xyz,c);
    let z=c.depth-p.z;
    let clip=vec4f(p.xy*c.focal/vec2f(s.view.x/s.view.y,1.),z-0.089,z);
    let press=vec4f(key,r,now,attack);
    let dye=vec4f(trail,lag.z,detail.x-0.5,detail.y);
    let land=vec4f(q.xy,pos.z,surge);
    return WhShore(clip,p,press,dye,land,n);
}

// Two systems of waves meet below the core. The ridges in the
// middle curl around a double spiral, while the waves above form
// arches. Branches and breaks stay attached to the ink.
fn whRidges(q:vec2f)->vec2f {
    let x=q.x-0.157*q.y+0.019*sin(q.y*7.79);
    let y=q.y-0.137-0.071*x+0.029*sin(5.81*x+q.y);
    let z=vec2f(x,0.773*y);
    let d=length(z);
    let arch=length(vec2f(x,0.731*max(0.,y+0.119)));
    let orbit=mix(d,arch,smoothstep(0.287,0.611,d));
    let base=y+0.619+0.41*x*x;
    let seam=0.031*sin(19.43*y-3.71*x)+0.049*cos(7.37*y+9.17*x);
    let angle=atan2(z.y,z.x+0.0001);
    let spiral=2.*angle/TAU;
    let top=orbit*29.73+spiral+seam;
    let low=27.31*base+0.31*cos(x*9.33)+seam;
    return vec2f(select(low,top,base>0.),base);
}

fn whTide(p:WhShore,c:WhLens)->vec3f {
    let q=p.land.xy;
    let f=p.press.x;
    let r=p.press.y;
    let now=p.press.z;
    let trail=p.dye.x;
    let v=0.531*now+0.731*trail+0.43*p.dye.y;
    // Deposit an attack along a few ridges at a time. Broad strikes
    // leave a travelling pulse even in the extreme close-up.
    let impact=p.press.w*(0.393+0.607*p.land.w);
    let energy=v+0.203*impact;
    let weave=noise2(q*27.13);
    let grain=noise2(q*173.71);
    let torn=noise2(q*57.13+0.47*weave);
    let mark=whRidges(q);
    let offset=0.173*weave+0.071*torn+0.017*grain;
    let stereo=0.211*now*p.dye.z+0.171*trail*p.dye.w;
    let phase=mark.x+offset+0.151*energy+0.119*sin(1.17*c.t+7.*r)+stereo;
    let distance=abs(fract(phase)-0.5);
    // Measure across the branch cut modulo a whole ridge.
    let d=vec2f(dpdx(phase),dpdy(phase));
    let px=clamp(0.51*length(d-round(d)),0.013,0.391);
    let nib=0.173+0.131*torn+0.021*grain+0.063*v;
    let stroke=1.-smoothstep(nib-px,nib+px,distance);
    let chip=0.81+0.19*smoothstep(0.13,0.39,grain);
    let breaks=0.171+0.829*smoothstep(0.033,0.231,weave);
    let valley=smoothstep(0.001,0.031,abs(mark.y));
    let stamp=stroke*chip*breaks*valley;
    let margin=1.-smoothstep(0.837+0.113*weave,1.,r);
    let haze=mix(WH_OCEAN,WH_WATER,f);
    let base=mix(WH_NIGHT,haze,0.027+0.041*weave);
    let glow=0.41+0.33*sin(3.7*r-c.t*0.731);
    let shift=smoothstep(-0.19,0.631,glow-0.471*r+0.31*p.dye.z);
    let dark=mix(WH_OCEAN,WH_VIOLET,satur(f+0.19*p.dye.w));
    let lightInk=mix(WH_WATER,WH_SHELL,smoothstep(0.291,0.873,f+0.213*glow));
    let ink=mix(dark,lightInk,shift);
    let heat=satur(0.091+0.231*p.land.w+0.851*trail+1.31*p.dye.y);
    let shifted=mix(ink,WH_CRIMSON,heat);
    let light=shifted*(0.421+0.371*glow+energy)+WH_YELLOW*(0.219*now+0.193*impact);
    let paper=base+WH_INK*grain;
    let print=paper+haze*0.093*energy+light*stamp;
    return mix(WH_NIGHT,print,margin);
}

fn whCliff(p:WhShore,c:WhLens)->vec3f {
    let q=p.land.xy;
    let surge=p.land.w;
    let r=p.press.y;
    let z=p.land.z;
    let pulse=p.press.z;
    let wet=p.dye.x;
    let section=r*31.875;
    let pool=1.-smoothstep(0.639,0.789,fract(section));
    let joint=pin(fract(section)-0.749,0.093);
    let block=weaveCloud(q*17.71);
    let vein=noise2(q*139.);
    let ripple=sin(q.y*177.+7.71*block+c.t*1.179);
    let rough=0.237*vein+0.691*block+0.071*ripple;
    let light=normalize(vec3f(c.sun.x,0.579,0.39));
    let facet=cross(dpdy(p.point),dpdx(p.point));
    let aligned=facet/max(1e-9,length(facet));
    let n=normalize(0.613*aligned+0.387*p.normal);
    let sun=satur(dot(n,light));
    let eye=normalize(vec3f(0.,0.,c.depth)-p.point);
    let ice=pin(1.-satur(dot(n,normalize(light+eye))),0.043);
    let oxide=satur(0.061+0.573*rough+0.419*z);
    let stone=mix(WH_INK,WH_COPPER,smoothstep(0.03,0.53,oxide));
    let rock=mix(stone,WH_SHELL,smoothstep(0.371,0.81,oxide));
    let water=mix(WH_OCEAN,WH_WATER,satur(rough+0.351*wet));
    // A reflection runs down the pools on the louder side. Let
    // difference energy open a second channel across the shelves.
    let bank=0.61*s.stereo.x+0.31*pulse*p.dye.z;
    let difference=max(0.,s.stereo.y-0.49*abs(s.stereo.x));
    let delta=0.417*difference+0.119*pulse*p.dye.w;
    let stream=p.point.x-bank+0.081*(rough-0.5)+0.033*sin(section*0.613-1.917*c.t);
    let run=pin(abs(stream)-delta,0.053+0.043*rough);
    let spray=mix(WH_SHELL,vec3f(0.219,1.471,1.491),smoothstep(-0.13,0.13,stream+0.47*bank));
    let spring=run*spray*(0.113+0.951*pool+0.931*joint)*(0.43+pulse*0.53+wet*0.471);
    let shelf=mix(rock,water,pool);
    let hue=mix(WH_CRIMSON,WH_YELLOW,satur(0.619*z+0.57*rough));
    let edge=joint*(0.037+0.211*pulse+0.637*wet+0.571*p.dye.y);
    let depth=0.057+0.271*z;
    let density=smoothstep(0.,0.331,z);
    let irradiance=depth+0.591*sun+0.261*pulse;
    let warm=hue*(0.131*sun+1.119*edge);
    let white=WH_SHELL*(0.413*ice+0.091*joint+0.281*p.press.w);
    let cloud=WH_VIOLET*0.119*(1.-sun);
    let seam=0.139+0.619*sq(1.-satur(z));
    let strata=0.571+0.217*sin(53.31*z+0.71*rough)+0.21*sin(q.y*93.73+q.x*49.31);
    let shade=1.-seam*strata;
    let mist=pin(r-0.93,0.041)*pin(rough-0.511,0.139);
    let runoff=pin(rough-0.517,0.103)*(0.171+0.573*wet);
    let flood=mix(WH_OCEAN,WH_WATER,satur(wet+0.29*vein));
    let div=0.121+0.571*(1.-density);
    let soil=shelf*irradiance*shade+warm+white+cloud+WH_WATER*mist*0.11;
    let deposit=mix(soil,flood,div*runoff);
    let flow=surge*(0.081+0.677*pool+0.457*joint);
    let crest=mix(WH_WATER,WH_SHELL,0.11+0.53*wet);
    let loam=pin(fract(section)-0.41,0.143);
    let patina=0.793+0.207*loam;
    return spring+flow*crest+deposit*(0.139+0.861*smoothstep(0.,0.139,z))*patina+flood*pool*(0.117+0.93*wet);
}

@fragment fn whMineral(p:WhShore)->@location(0) vec4f {
    let c=whLens();
    if c.lift>=0.863 {return vec4f(whCliff(p,c),1.);}
    let stamp=whTide(p,c);
    if c.lift<=0.037 {return vec4f(stamp,1.);}
    let cliff=whCliff(p,c);
    let plate=mix(stamp,cliff,smoothstep(0.037,0.863,c.lift));
    return vec4f(plate,1.);
}

// Intersect the camera ray with the sea. Undo the bends in
// shore() at r=1 so the wash clings to the same line from above
// and almost at water level.
fn whSea(q:vec2f,c:WhLens,h:f32)->vec3f {
    let a=cos(c.tilt);
    let b=sin(c.tilt);
    let dist=(a*c.depth+c.aim.z)/max(0.009,a*c.focal-b*q.y);
    let world=turn(vec2f(q.x*dist,(a*q.y+b*c.focal)*dist-b*c.depth),-c.bearing);
    let u=world.x;
    var v=world.y;
    v=world.y-0.037*sin(5.3*u+0.379*v)-0.013*sin(8.7*u+3.9*v);
    let x=u-0.051*sin(3.711*v+0.839*u)-0.009*sin(11.3*v-3.57*u);
    let r=length(vec2f(x/(0.832-0.069*clamp(v,-1.5,1.5)),v))-1.;
    let t=c.t;
    let w=noise2(world*27.31+t*0.513);
    let crest=max(0.,r)+0.013*w;
    let ray=satur(0.5+0.437*u);
    let movement=0.089*amplitude(i32(127.*ray),0);
    let foam=pin(crest-0.051-movement,0.013+0.031*w);
    let scatter=pin(crest-0.173-movement,0.009+0.023*w);
    let near=pin(crest,0.43);
    let bank=0.5+0.5*sin(31.31*crest-1.317*t);
    let wash=0.43+0.57*noise2(world*71.13+0.471*t);
    let shell=WH_WATER*(foam+0.47*scatter+0.19*bank)*wash;
    let glint=noise2(q*vec2f(13.31,173.71)-0.711*t);
    let spec=pin(q.x-c.sun.x,0.119+0.167*glint);
    let shine=WH_YELLOW*spec*sq(glint)*smoothstep(0.017,0.373,r);
    let water=mix(WH_VIOLET,WH_OCEAN,0.59+0.41*pin(h+0.13,0.37));
    let spray=whSurge(min(1.93,1.+crest))*near;
    let sea=WH_NIGHT+water*(0.031+0.269*glint)+shine;
    let wave=near*shell*(0.19+0.39*glint+0.33*w+0.273*s.rhythm.z);
    return sea*(1.-0.839*near)+wave+WH_WATER*spray*wash*0.493;
}

@fragment fn whAir(p:Pixel)->@location(0) vec4f {
    let c=whLens();
    let q=(2.*p.uv-1.)*vec2f(s.view.x/s.view.y,-1.);
    let t=c.t;
    // Once the ink is gone, the sea covers the cloud layer below the horizon.
    let h=q.y-c.focal*cos(c.tilt)/max(0.01,sin(c.tilt));
    if c.lift==1. && h<0. {return vec4f(whSea(q,c,h),1.);}
    let ui=turn(q,0.311);
    let clouds=weaveCloud(ui*vec2f(1.71,5.713)+vec2f(0.071*t,1.13));
    let night=WH_NIGHT+WH_OCEAN*(0.061*clouds)*pin(length(q)-0.831,0.37);
    if c.lift==0. {return vec4f(night,1.);}
    if h<0. {return vec4f(mix(night,whSea(q,c,h),c.lift),1.);}
    let shore=q.x+0.193*c.bearing;
    let wind=0.19*weaveCloud(vec2f(shore*3.71,7.31))
            +0.059*noise2(vec2f(shore*21.73,3.));
    let far=1.-smoothstep(0.013+wind,0.019+wind,h);
    let m=0.091+0.213*pin(h,0.137);
    let hills=mix(WH_VIOLET,WH_COPPER,clouds)*m;
    if far==1. {return vec4f(mix(night,hills,c.lift),1.);}
    let star=dust(q*17.13,0.29*t);
    let sky=mix(WH_NIGHT,WH_VIOLET,0.139+0.53*clouds);
    let horizon=WH_COPPER*0.91*pin(h,0.31);
    // The last impression is in the sky. A sung line follows the
    // spiral out through successive rings around the disk.
    let solar=q-c.sun;
    let scale=min(1.,1.137*s.view.x/s.view.y);
    let orbit=length(solar)/scale;
    let alpha=atan2(solar.y,solar.x+0.0001);
    let core=solar/max(0.001,orbit*scale);
    let band=0.5+0.49*core.x;
    let activity=sampleHistory(band,max(0.,orbit-0.217)*97.);
    let now=sampleHistory(band,0.);
    let curl=TAU*(6.33*orbit-0.169*t+0.331*activity)+alpha*2.;
    let halo=(0.517+0.483*cos(curl+0.731*clouds))*pin(orbit-0.411,0.531);
    let spot=0.213+0.021*activity+0.017*now;
    let disk=1.-smoothstep(spot,spot+0.009,orbit);
    let ring=pin(orbit-0.269-0.037*now,0.013);
    let glow=WH_CRIMSON*(0.431*halo+0.39*ring)*(0.39+0.711*activity);
    let sun=mix(WH_YELLOW,WH_CRIMSON,0.33*sq(cos(0.5*curl)))
           *(disk+0.711*pin(orbit,0.277))+glow;
    let letter=WH_SHELL*0.237*halo*disk*(0.47+0.831*now);
    let haze=WH_CRIMSON*0.31*pin(orbit,0.391);
    let sunset=sky+horizon+sun+haze+letter+WH_SHELL*star*(1.-disk);
    return vec4f(mix(night,mix(sunset,hills,far),c.lift),1.);
}
