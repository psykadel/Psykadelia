// A distillation of stars. The run of glass from the cap to the
// mouth of the receiver also carries the star trail. Condensate
// collects for a beat, then falls, dimpling the surface on contact.
fn alembicSpout(x:f32)->f32 {
    return 0.549-0.21*(x+0.31)-0.153*sq(x+0.31);
}
fn alembicFold(x:f32,z:f32,note:f32)->Fold {
    let u=x*1.73;
    let flame=pin(u+0.411,0.37);
    let h=-0.813+note*(0.191+0.29*flame)-0.51*z+0.053*cos(6.*u+0.29*s.orbit.x)*z;
    return Fold(vec2f(u,h),0.43+0.39*z,1.71*x+2.91*z);
}
fn alembicOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let x=0.991*u-0.313;
    let y=alembicSpout(x)+0.11+0.151*k+0.137*note+scatter;
    return vec2f(x,y);
}

fn alembicChart(p:vec2f,t:f32,aa:f32,flame:f32)->vec3f {
    let ink=vec3f(0.007,0.004,0.029);
    let indigo=vec3f(0.041,0.073,0.291);
    let amber=vec3f(1.07,0.49,0.031);
    let aqua=vec3f(0.031,0.59,0.83);
    let v=p-vec2f(-0.071,-0.061);
    let r=length(v);
    let a=atan2(v.y,v.x)-0.071*t;
    let linen=weaveCloud(p*31.);
    let sky=weaveCloud(turn(v,0.057*t)*3.1);
    let scale=smoothstep(0.941,0.997,cos(84.*a));
    let marks=scale*stroke(r-0.849,0.041,aa);
    let disc=pin(abs(r-0.849)-0.057,0.005);
    let spokes=pin(sin(6.*a)*r,0.003)*smoothstep(0.67,0.73,r);
    let wheel=pin(length(0.47*vec2f(cos(a*7.),sin(a*7.))-vec2f(r,0.))-0.49,0.003);
    let orbit=0.79+0.29*sin(a*2.+0.31*t);
    let path=pin(r-orbit,0.003+0.37*aa);
    let zodiac=0.5+0.5*cos(a*12.+1.7);
    let stars=pin(abs(r-1.131)-0.041,0.004);
    let gem=length(vec2f(0.57*sqrt(1.-zodiac),r-1.131));
    let bead=pin(gem-0.019,0.007);
    let print=(0.39*spokes+0.91*marks+disc+0.51*wheel+0.79*stars+0.71*path)*sq(linen);
    var c=ink+indigo*sq(sky)+amber*print*(0.51+0.39*flame);
    c+=amber*bead*(0.23+flame);
    c+=aqua*dust(turn(v,-0.071*t)*23.,t)*(0.73+flame);
    let deck=p.y+0.803;
    c=mix(ink+amber*0.079*linen,c,smoothstep(-aa,aa,deck));
    return c+amber*pin(deck,0.007)*(0.33+0.31*flame);
}

fn alembicBulb(p:vec2f,r:f32,level:f32,aa:f32,t:f32,vapour:f32,fire:f32,fluid:vec3f,back:vec3f)->vec3f {
    let v=p/r;
    let lens=length(v);
    let glass=vec3f(0.091,0.37,0.61);
    let pearl=vec3f(1.61,1.41,1.31);
    let shadow=vec3f(0.001,0.009,0.017);
    let shine=sqrt(satur(1.-lens*lens));
    let rim=1.-shine;
    let bubble=vec2f(v.x*(1.31-0.47*shine),v.y-0.231*t);
    let fog=weaveCloud(3.71*bubble+vec2f(0.17*sin(t),0.));
    let plume=weaveCloud(5.13*bubble+fog*0.97);
    let still=weaveCloud(17.31*bubble+plume);
    let whorl=plume*(0.173+0.71*sq(fog))+0.17*still;
    let liquid=mix(shadow,fluid,whorl*(0.39+fire)+0.29*rim);
    let flash=pin(v.y+0.81,0.071)*sq(shine)+0.51*pin(lens-0.83,0.037);
    let caustic=fluid*(flash+0.29*sq(still))*fire;
    let foam=dust(13.*bubble,t)*pearl*(fire+0.73);
    let a=v.y-level-0.039*shine;
    let cloud=back*0.49+glass*sq(rim)+fluid*sq(whorl)*(0.23+vapour);
    var c=mix(liquid+caustic+foam,cloud,smoothstep(-aa/r,aa/r,a));
    let belt=pin(a,0.023);
    let wick=pin(v.x+0.693-0.31*v.y*v.y,0.049)*pin(v.y-0.41,0.29);
    let glint=pin(length(v-vec2f(-0.491,0.681)),0.061);
    let longRay=pin(v.x-0.81+0.39*v.y*v.y,0.071)*pin(v.y,0.31);
    let spark=pearl*(glint+wick+0.41*longRay+0.47*belt)*(0.31+vapour);
    return c+spark+fluid*belt*fire;
}

@fragment fn alembic(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,208u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=q.p;
    let aa=fieldPixel();
    let pan=tanh(p.x);
    let a=p-vec2f(-0.411,-0.199);
    let b=p-vec2f(0.677,-0.479);
    let air=vec3f(0.017,0.53,0.87);
    let gold=vec3f(1.63,0.671,0.049);
    let rose=vec3f(1.07,0.031,0.091);
    let jade=vec3f(0.011,1.13,0.49);
    let white=vec3f(1.61,1.71,1.39);
    let ink=vec3f(0.007,0.011,0.023);
    let hit=front(0u,vec4f(0.53*length(a)),0.27,0.41,pan);
    let strike=front(2u,vec4f(0.51*length(b)),0.23,0.31,pan);
    let chime=front(4u,vec4f(0.47*abs(p.y-alembicSpout(p.x))),0.19,0.27,pan);
    let tone=height(127.*satur(0.5+0.43*p.y),0);
    let stage=fract(s.wheel.y*0.5+0.25*floor(edition(213.)%4.));
    let fall=satur((stage-0.49)/0.31);
    let lip=alembicSpout(0.677);
    let h=mix(lip-0.031,-0.479,sq(fall));
    let weight=smoothstep(0.,0.479,stage)*(1.-smoothstep(0.79,0.83,stage));
    let wave=fract(stage+0.2);
    let travel=wave*0.93;
    let ripple=sin((abs(b.x)-travel)*49.)*pin(abs(b.x)-travel,0.091);
    let level=0.13*ripple*smoothstep(0.,0.027,wave)*(1.-smoothstep(0.39,0.81,wave));
    let swell=0.091*sin(3.7*a.x+2.13*t)+0.079*s.pose.x;
    let bulb=length(a)-0.491;
    let top=oval(a-vec2f(0.,0.719),vec2f(0.211,0.237));
    let collar=max(abs(a.x)-0.109,abs(a.y-0.49)-0.13);
    let jar=roundJoin(roundJoin(bulb,collar,0.047),top,0.031);
    let beak=max(abs(p.y-alembicSpout(p.x))-0.067+0.037*(p.x+0.31),abs(p.x-0.182)-0.497);
    let still=roundJoin(jar,beak,0.031);
    let flask=max(length(b)-0.313,-0.313-b.y);
    let neck=max(abs(b.x)-0.127,abs(b.y-0.301)-0.119);
    let vase=roundJoin(flask,neck,0.031);
    let glass=min(still,vase);
    let base=alembicChart(p,t,aa,0.57*chime+0.31*hit);
    var c=base;
    if glass<aa {
        let charge=0.57+0.43*tone+0.39*hit;
        let head=0.39+0.61*chime;
        let heat=weaveCloud(vec2f(17.*p.x+0.29*t,23.*p.y-0.79*t));
        let curl=0.19*sin(3.71*p.x-1.61*t);
        let rays=pin(p.y-alembicSpout(p.x)+0.029*curl,0.021);
        let stars=dust(27.*p-vec2f(1.81*t,-0.91*t),t);
        let vapour=air*heat*(rays+0.39)*(0.41+head)+white*stars;
        let vat=alembicBulb(a,0.491,swell,aa,t,head,charge,rose+gold*0.21,base);
        let dew=alembicBulb(b,0.313,level,aa,t,head,0.37+strike,jade,base);
        let chamber=mix(vat,base*0.41+vapour,smoothstep(-0.019,0.009,bulb));
        let receiver=mix(dew,base*0.61+air*0.13*heat,smoothstep(-0.019,0.009,flask));
        let tint=select(chamber,receiver,still>vase);
        c=mix(tint,base,smoothstep(-aa,aa,glass));
    }
    let rays=0.5+0.47*cos(7.31*p.x+9.7*p.y-0.37*t);
    c+=(air+white*rays)*pin(glass,0.007+0.39*aa)*(0.391+0.31*chime);
    c+=gold*pin(glass+0.021,0.004)*(0.31+hit)*rays;
    // Copper collars, a pierced burner and three support fingers
    // visible through the flasks. Let the flame show through the vents.
    let ring=max(abs(a.y-0.481)-0.027,abs(a.x)-0.143);
    let cuff=max(abs(b.y-0.377)-0.021,abs(b.x)-0.137);
    let gap=abs(a.y+0.539);
    let foot=max(gap-0.053,abs(a.x)-0.37-3.71*sq(gap));
    let arc=abs(length(a)-0.497)-0.019;
    let cradle=max(arc,a.y+0.33);
    let spur=length(vec2f(abs(a.x)-0.37,a.y+0.333))-0.031;
    let support=max(abs(length(b)-0.311)-0.013,b.y+0.265);
    let metal=min(min(min(ring,cuff),foot),min(min(cradle,support),spur));
    let alloy=0.51+0.29*sin(49.*p.x)+0.19*sin(131.*p.x);
    let slot=abs(fract(a.x*12.31+0.5)-0.5)/12.31;
    let vent=max(slot-0.023,gap-0.029+0.17*slot);
    let bars=max(vent,foot+0.011);
    let flame=weaveCloud(vec2f(33.71*p.x,13.91*p.y-3.11*t));
    let hearth=pin(a.x,0.171)*pin(a.y+0.479,0.051);
    let copper=ink+gold*(0.031+0.19*sq(alloy));
    let lamp=mix(rose,gold,flame)*(0.37+0.61*tone+hit);
    let brass=mix(lamp,copper,smoothstep(-aa,aa,bars));
    c=mix(brass,c,smoothstep(-aa,aa,metal));
    c+=gold*(0.39*pin(metal,0.005)+hearth*(0.47+hit));
    c+=white*pin(spur,0.009)*(0.31+chime);
    let point=vec2f(b.x,p.y-h);
    let drop=oval(point,vec2f(0.029,0.039+0.017*fall)*max(0.011,weight));
    c+=weight*(jade*pin(drop,0.057)+white*pin(drop,0.006))*(0.63+chime+strike);
    return expose(q,c);
}
