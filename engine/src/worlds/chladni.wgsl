// Resonance • suspended sand. Coarse grains collect on the quiet lines
// of two coupled Chladni modes. Fine dust rises toward the antinodes.
// Bound the step at saddles so crossings can form and dissolve.
struct Plate { spin:f32,lean:f32,angle:f32,scale:f32,k:vec4f,shift:vec4f,weight:f32 }
fn discMode()->Plate{
    let t=s.orbit.x;
    let spin=0.061*t+TAU*fract(s.wheel.x/48.);
    let tilt=0.47*sin(0.233*t)+0.161*s.pose.z;
    let alt=2.39996*edition(45.);
    let modulate=0.431*cos(0.311*t+0.371)+0.187*s.poise.x;
    let scale=0.923+0.087*s.chapter.w+0.097*s.dynamics.y-0.067*plateFlow();
    let low=0.71*sin(0.191*t+alt)+0.31*s.poise.y;
    let x=2.719+0.991*low;
    let y=4.53+0.517*sin(0.237*t+1.57)+0.137*s.tone.x;
    let a=0.5+0.49*sin(0.13*t+0.371+alt);
    let k=PI*vec4f(x,y,y+1.171+a,x-0.913);
    let shift=vec4f(0.127*s.poise.x,-0.081*s.pose.z,modulate,modulate*0.31);
    let weight=0.571+0.391*sin(0.357*t)+0.217*s.climate.x;
    return Plate(spin,tilt,modulate,scale,k,shift,weight);
}
fn vibration(p:vec2f,h:Plate)->vec3f{
    let x=h.k*p.x+h.shift;
    let y=h.k*p.y-h.shift;
    let a=cos(x);
    let b=cos(y);
    let v=-h.k*sin(x);
    let w=-h.k*sin(y);
    let strong=vec4f(1.,-1.,h.weight,-h.weight);
    let mode=dot(a*b.yxwz,strong);
    let grad=vec2f(dot(v*b.yxwz,strong),dot(a*w.yxwz,strong));
    return vec3f(grad,mode);
}
// Lens distortion is applied after solving the vibration. The inverse
// in the field shader keeps moving grains attached to the same line.
fn plateFlow()->f32{
    let phase=0.43+0.431*cos(0.279*s.orbit.x+2.4*edition(45.));
    return satur(phase+0.291*s.climate.y+0.13*s.climate.x+0.139*s.pose.w);
}
fn plateAxes(h:Plate)->vec2f{return vec2f(1.237,1.-0.63*abs(h.lean));}
fn plateStretch(h:Plate,ray:vec2f,a:f32)->f32{
    let t=s.orbit.x;
    // Revisit as a shell with five lips or an eight-pointed star.
    let cycle=u32(edition(45.))%3u;
    let petals=select(select(6.,5.,cycle==1u),8.,cycle==2u);
    let fringe=cos(petals*a+2.*h.spin+0.173*t);
    let fold=sin(select(3.,4.,cycle==2u)*a-0.319*t+0.131*s.poise.z);
    let rise=0.119+0.053*s.chapter.w+0.051*s.poise.z;
    let stretch=1.+plateFlow()*(rise*fringe+0.061*fold);
    // Allow the outer notes to lean into the edge of the window. Preserve
    // the angle so the inverse still works for particles and reflections.
    let aspect=vec2f(s.view.y/s.view.x,1.);
    let path=turn(ray*plateAxes(h),h.angle+lean());
    let offset=focus()+vec2f(0.,0.18*s.gesture.z*s.poise.y*s.transport.w)*lensScale();
    let extent=path*aspect*(h.scale*stretch*lensScale());
    let space=0.923-0.166*s.pressure[1].w-sign(extent)*offset;
    let limit=abs(extent)/max(vec2f(0.25),space);
    let d=max(limit.x,limit.y)-1.;
    let ease=0.5*(d+sqrt(d*d+0.0137));
    return stretch/(1.+ease);
}
fn plateTwist(h:Plate,r:f32)->f32{
    return h.spin+plateFlow()*(0.93*sin(0.251*s.orbit.x)+0.41*h.weight)*(1.-r*r);
}
fn onPlate(p:vec2f,h:Plate)->vec2f{
    let xy=turn(p,plateTwist(h,length(p)));
    let v=xy*plateStretch(h,xy*inverseSqrt(max(dot(xy,xy),1e-9)),atan2(xy.y,xy.x));
    return turn(v*plateAxes(h)*h.scale,h.angle);
}
fn chladniFold(x:f32,z:f32,note:f32)->Fold{
    let h=discMode();
    let a=PI*x;
    let t=s.orbit.x;
    let theta=a+0.51*z;
    let rise=0.073*cos(6.*theta+1.371*z-0.391*t);
    let r=0.751+rise+0.391*note-0.491*z;
    let disk=vec2f(cos(theta),sin(theta))*r;
    let g=vibration(disk,h);
    let d=g.z*g.xy*(1.31/(dot(g.xy,g.xy)+111.));
    let p=onPlate(disk-d,h);
    return Fold(p,0.617+0.139*g.z,2.31*z+3.11*x+0.913*g.z);
}
fn chladniOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let h=discMode();
    let a=TAU*u;
    let rim=0.937+0.139*k+0.053*note+0.273*scatter;
    return onPlate(rim*vec2f(cos(a),sin(a)),h);
}
fn plateCool()->f32{return 0.431+0.41*sin(0.37*s.orbit.x+2.4*edition(45.));}
fn nodalDust(v:u32,id:u32)->Gem{
    let h=discMode();
    let t=s.orbit.x;
    let a=random(id+491u);
    let b=random(id+3209u);
    let c=random(id+91913u);
    let d=random(id+21173u);
    let e=random(id+12127u);
    let r=sqrt(a);
    let theta=TAU*b;
    let fly=pow(e,9.);
    let air=TAU*c+0.711*t+7.31*r;
    let wind=vec2f(cos(air),sin(air));
    let energy=height(127.*satur(r),0);
    let wake=radialWake(r);
    let loosen=0.119*wake+0.079*energy+0.053*s.kit.z;
    var p=r*vec2f(cos(theta),sin(theta));
    p+=wind*0.059*fly;
    let hard=0.61+0.39*(1.-fly);
    // A second population drifts towards the antinodes. Both follow
    // the same standing wave, in opposite directions along its gradient.
    let fine=(id/48u)%5u<2u;
    for(var i=0;i<3;i++){
        let g=vibration(p,h);
        let slide=-hard*g.z/(dot(g.xy,g.xy)+37.);
        let lift=0.00193*g.z/(0.173+abs(g.z));
        p+=g.xy*select(slide,lift,fine);
    }
    let motion=wind*(0.009+loosen*(0.34+0.58*fly))*d;
    let point=onPlate(p+motion,h);
    let pan=clamp(2.1*point.x,-0.89,0.89);
    let flicker=front(4u,1.31*abs(s.glint-r),0.24,0.243,pan);
    let shimmer=0.537+0.391*cos(0.971*t+TAU*d);
    let shine=pow(c,17.);
    let level=0.53+0.317*h.weight+0.371*energy;
    let gold=vec3f(1.97,1.61,0.113);
    let amber=vec3f(1.61,0.637,0.015);
    let ice=vec3f(0.013,1.13,1.47);
    let rose=vec3f(1.47,0.027,0.16);
    let metal=mix(mix(amber,ice,plateCool()),gold,shimmer);
    let glimmer=0.531+0.417*cos(3.51*r+5.03*p.x+0.47*t);
    let color=select(mix(metal,rose,0.37*glimmer),mix(ice,vec3f(0.57,1.61,0.42),0.47*glimmer),fine);
    let node=(0.037+0.182*shine+0.059*energy+0.269*wake)*level;
    let pearl=(0.023+0.103*shine+0.261*flicker+0.031*energy)*level;
    let glow=select(node,pearl,fine);
    let edge=1.-smoothstep(0.953,1.057,length(p));
    let size=1.887+1.97*shine+0.73*wake+0.37*flicker;
    let z=h.lean*p.y;
    return cloudLight(v,vec3f(point,z),color,size,glow*edge*worldWeight(45.));
}
@fragment fn chladni(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,40u);
    if q.gain<=0.{return vec4f(0.);}
    let h=discMode();
    let t=s.orbit.x;
    let v=turn(q.p,-h.angle)/plateAxes(h);
    // Undo the radial stretch before the twist. The unwrapped angle
    // can drive the periodic lamps directly, including over the seam.
    let angle=atan2(v.y,v.x);
    let lengthV=length(v);
    let r=lengthV/(h.scale*plateStretch(h,v/max(0.00001,lengthV),angle));
    let a=angle-plateTwist(h,r);
    let px=fieldPixel()/h.scale;
    let t0=edition(45.)*2.4;
    let thump=front(0u,vec4f(r*0.671),0.217,0.487,clamp(q.p.x*1.7,-0.67,0.67));
    let water=vec3f(0.019,0.57,1.97);
    let glass=vec3f(0.027,0.061,1.041);
    let coral=vec3f(1.917,0.086,0.029);
    let honey=vec3f(1.97,1.293,0.031);
    let sky=vec3f(0.009,0.0013,0.047)*sq(0.53+noise2(2.13*q.p-0.086*t));
    let glow=pin(r-0.99,0.089);
    let rimColor=mix(glass,coral,0.43+0.41*cos(2.*a+0.713*t+t0));
    let air=sky+rimColor*glow*(0.041+0.091*thump);
    if r>1.053 {return expose(q,air);}
    let pan=clamp(2.1*q.p.x,-0.89,0.89);
    let crack=front(2u,vec4f(0.037+0.73*abs(r-0.857)),0.15,0.327,pan);
    let gleam=front(4u,1.31*abs(s.glint-r),0.24,0.243,pan);
    let p=vec2f(cos(a),sin(a))*r;
    let g=vibration(p,h);
    let d=g.z*inverseSqrt(dot(g.xy,g.xy)+51.);
    let groove=abs(d);
    let face=normalize(vec3f(g.xy*(0.761*clamp(49.*d,-1.,1.)),11.));
    let eye=normalize(vec3f(p*0.191+vec2f(0.,h.lean),1.));
    let refl=reflect(-eye,face);
    let source=normalize(vec3f(0.39+0.17*cos(0.48*t),0.61,0.71));
    let light=satur(dot(source,face));
    let rim=1.-satur(dot(eye,face));
    let depth=0.47+0.473*cos(1.393*g.z+3.*r+0.61*t+t0);
    let order=(12.31+5.81*depth+1.13*s.tone.x+0.41*thump)*sqrt(0.49+0.51*sq(1.-rim));
    let opal=0.5+0.5*cos(vec3f(0.981,1.216,1.38)*order+vec3f(0.,0.54,1.271));
    let tint=opal*opal*opal;
    let palette=mix(glass,water,0.5+0.493*sin(0.371*t+1.93*r+g.z));
    let coat=0.17*palette+0.67*tint;
    let burn=0.071+0.27*sq(light);
    let skyLine=refl.y+0.197*refl.x+0.316;
    let line=streakAt(skyLine,0.057,px*19.);
    let strip=pin(skyLine-0.096,0.19);
    let lamp=dot(refl-source,refl-source);
    let star=pin(lamp,0.026);
    let blaze=vec3f(1.69,1.541,1.37);
    let shine=(0.111*line+0.044*strip+0.511*star)*(0.21+0.79*light);
    let mirror=coat*burn+shine*blaze+water*sq(rim)*(0.11+0.79*gleam);
    let lip=streakAt(groove-0.017,0.0023,1.32*px);
    let stria=streakAt(d,0.0027,1.13*px);
    let under=pin(d,0.029);
    let varnish=mix(coral,water,plateCool());
    let strand=mix(varnish,honey,0.47+0.44*cos(1.67*g.z+0.28*t+6.7*r));
    let ridge=strand*(0.051*under+lip*(0.17+0.23*light)+stria*(0.119+0.141*q.band+0.451*thump));
    let fill=smoothstep(0.006,0.051,groove);
    let enamel=mirror*fill+ridge;
    var ring=vec3f(0.);
    if r>0.83 {
        // Each seat listens for the same note over four octaves.
        // Extinguish the lamp inside its sector to conceal the pitch seam.
        let wheel=12.*(0.25-a/TAU);
        let sector=floor(wheel+0.5);
        let key=sector-12.*floor(sector/12.);
        let x=(wheel-sector)*0.5;
        let y=r-0.958;
        let fac=1.-smoothstep(0.16,0.248,abs(x));
        let slot=u32(key);
        let bright=s.upper[slot/4u][slot%4u];
        let chord=s.notes[slot/4u][slot%4u]*s.tonality.z;
        let live=0.037+0.29*chord+1.27*bright;
        let ceiling=0.5+0.5*cos(5.*a-0.17*t+t0);
        let rail=streakAt(y-0.053,0.0031,px)+0.61*streakAt(y+0.053,0.0027,px);
        let stone=mix(water,honey,ceiling);
        let diamond=abs(x)+2.713*abs(y);
        let core=pin(diamond,0.051);
        let iris=streakAt(diamond-0.097,0.012,px*2.);
        let jewel=stone*(core*(0.041+2.31*live)+iris*0.51*live);
        // Matching scallops flare open on either side of each stone.
        let arch=abs(y)-0.061+0.341*abs(x);
        let fillet=streakAt(arch,0.0041,px*1.7);
        let rimLight=0.11+0.17*ceiling+0.31*crack;
        let filigree=honey*(rail*rimLight+fac*(0.081+0.217*live)*fillet);
        ring=(filigree+jewel*fac)*smoothstep(0.83,0.907,r);
    }
    let mask=1.-smoothstep(0.833,0.931,r);
    return expose(q,air+mask*enamel+ring*(1.-smoothstep(1.017,1.053,r)));
}
