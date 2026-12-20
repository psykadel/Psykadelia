// Draco • an illuminated river guardian. One channel runs down the crest,
// the other spirals off the snout. The breath gathers around a floating pearl.
struct Wyrm { roll:f32, yaw:f32, rise:f32, flex:f32, tail:f32, head:vec2f, jewel:vec2f }
// On a later visit the guardian can swim from the other bank. Use the
// same reflection for the scales, spectrum, particles and foreground.
fn dragonBank()->vec2f{
    return vec2f(select(1.,-1.,(u32(edition(28.))&1u)!=0u),1.);
}
fn riverDragon()->Wyrm{
    let t=s.orbit.x;
    let pulse=TAU*fract(s.wheel.y/8.);
    // Follow the singer relative to their resting note. The head turns
    // a little way toward the pearl, leaving the eye to lead the gesture.
    let climb=0.263*s.melody.x+0.137*s.poise.y+0.061*s.melody.y;
    let poseY=0.065*sin(pulse)+0.18*climb;
    let yaw=0.091*sin(0.741*t)+0.09*s.poise.x+0.071*s.pose.y+0.41*climb;
    let rise=0.059*cos(0.47*t)+0.074*s.chapter.w;
    let flex=0.084*sin(pulse+2.67)+0.041*s.pose.z;
    let tail=0.124*cos(pulse-1.52)+0.093*sin(0.717*t);
    let vertical=1.-smoothstep(0.61,1.31,s.view.x/s.view.y);
    let tilt=0.081*cos(0.37*t)+0.046*s.pose.x+1.18*vertical;
    let head=vec2f(-0.067+0.047*sin(0.47*t),0.147+poseY);
    let room=smoothstep(1.04,1.49,s.view.x/s.view.y);
    let reach=0.819+0.101*room+0.052*cos(0.52*t)+0.081*s.melody.z+0.031*s.poise.w;
    let pitch=0.079*sin(0.713*t)+0.036*s.poise.z+climb;
    let jewel=vec2f(reach,0.158+0.409*pitch*inverseSqrt(0.169+pitch*pitch));
    return Wyrm(tilt,yaw,rise,flex,tail,head,jewel);
}
struct DragonArc { p:vec2f, a:vec2f, b:vec2f, q:vec2f }
fn dragonArc(k:f32,f:Wyrm)->DragonArc{
    let high=vec2f(-0.983+0.47*f.flex,0.263+f.rise);
    let deep=vec2f(-0.371,-0.384+f.flex);
    let back=vec2f(0.695,-0.616+0.76*f.tail);
    if k<1.{
        return DragonArc(f.head,f.head+vec2f(-0.337,0.183),high+vec2f(0.21,0.381),high);
    }
    if k<2.{
        return DragonArc(high,high-vec2f(0.21,0.381),deep-vec2f(0.39,0.08),deep);
    }
    if k<3.{
        return DragonArc(deep,deep+vec2f(0.39,0.08),back-vec2f(0.317,-0.021),back);
    }
    return DragonArc(back,back+vec2f(0.317,-0.021),vec2f(1.331,-0.41),vec2f(1.423,0.171+f.tail));
}
fn serpent(u:f32,f:Wyrm)->vec2f{
    let k=u*4.;
    if k<1.{
        let c=dragonArc(0.,f);
        return bezierTrail(c.p,c.a,c.b,c.q,k);
    }
    if k<2.{
        let c=dragonArc(1.,f);
        return bezierTrail(c.p,c.a,c.b,c.q,k-1.);
    }
    if k<3.{
        let c=dragonArc(2.,f);
        return bezierTrail(c.p,c.a,c.b,c.q,k-2.);
    }
    let c=dragonArc(3.,f);
    return bezierTrail(c.p,c.a,c.b,c.q,k-3.);
}
fn dracoWidth(u:f32)->f32{
    return max(0.007,0.193*(1.-pow(u,1.63))+0.029*sin(PI*u));
}
fn dracoFold(x:f32,z:f32,note:f32)->Fold{
    let f=riverDragon();
    let t=s.orbit.x;
    let u=abs(x);
    let k=cos(15.67*u+2.11*z-0.79*t);
    let origin=f.head+vec2f(0.,dracoWidth(0.));
    var p=origin;
    if x<0.{
        let tangent=normalize(serpent(u+0.001,f)-serpent(u-0.001,f));
        let n=vec2f(tangent.y,-tangent.x);
        let ridge=dracoWidth(u)*(1.04+0.106*k)+0.517*note;
        let arc=serpent(u,f)+n*(ridge+0.081*z+0.227*z*z);
        p=mix(origin,arc,smoothstep(0.,0.061,u));
    }else{
        let phi=PI*0.82-6.81*(u-0.421)+1.81*z;
        let r=0.181+0.221*(1.-u)+0.119*z*k+0.49*note;
        let loopback=f.jewel+vec2f(cos(phi),sin(phi))*r;
        let breath=origin+turn(vec2f(1.23*u,0.19*sin(7.23*u)+(0.51*note+0.301*z)*smoothstep(0.,0.061,u)),f.yaw);
        p=mix(breath,loopback,smoothstep(0.261,0.563,u));
    }
    let weight=smoothstep(0.,0.061,u);
    p.y+=(1.-weight)*(0.461*note+0.301*z);
    return Fold(dragonBank()*turn(p,f.roll),0.573+0.196*k+0.21*s.melody.z,2.19*x+4.41*z+1.037*k);
}
fn dracoOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let f=riverDragon();
    let a=TAU*u+0.71*s.orbit.x;
    let r=0.142+0.143*k+0.066*note+0.037*sin(3.*a+1.91*k);
    let point=f.jewel+vec2f(cos(a),sin(a))*r+vec2f(0.014*scatter,0.);
    return dragonBank()*turn(point,f.roll);
}
struct Plumage { jade:vec3f, deep:vec3f, gilt:vec3f, fire:vec3f }
fn jadeStone()->Plumage{
    let visit=u32(edition(28.))%3u;
    if visit==1u {
        return Plumage(vec3f(0.013,0.343,1.57),vec3f(0.011,0.004,0.079),vec3f(0.241,0.691,1.19),vec3f(1.931,0.707,0.127));
    }
    if visit==2u {
        return Plumage(vec3f(1.371,0.045,0.093),vec3f(0.061,0.003,0.027),vec3f(1.327,0.187,0.004),vec3f(0.171,1.33,1.07));
    }
    return Plumage(vec3f(0.004,0.719,0.706),vec3f(0.002,0.011,0.063),vec3f(1.434,0.341,0.029),vec3f(1.669,0.913,0.296));
}
fn dragonSkin(p:vec2f,band:f32,l:Plumage)->vec3f{
    let row=floor(p.y);
    let offset=fract(row*0.5);
    let tile=fract(vec2f(p.x+offset,p.y));
    let edge=tile.x-0.18-0.291*sq(tile.y*2.-1.);
    let lip=pin(edge,0.083);
    let pearl=pin(edge-0.101,0.158)*sin(tile.y*PI);
    let body=0.061+0.126*sq(cos(0.61*p.y+0.29*p.x));
    let grain=seedAt(vec2f(floor(p.x+offset),row));
    return l.deep+body*l.jade*(0.41+grain)+l.jade*pearl*(0.213+band)+l.gilt*lip*0.271;
}
fn dracoBody(p:vec2f,w:Wyrm,l:Plumage,under:vec3f)->vec3f{
    var closest=99.;
    var u=0.;
    // Project first onto a coarse chord and then onto the spline itself.
    // The refinement keeps the scale rows smooth across the joints.
    for(var n=0;n<4;n++){
        let c=dragonArc(f32(n),w);
        // The control hull contains the entire cubic. A chord here can
        // win only within reach of the scales or the surrounding glow.
        let lo=min(min(c.p,c.a),min(c.b,c.q));
        let hi=max(max(c.p,c.a),max(c.b,c.q));
        let gap=p-clamp(p,lo,hi);
        if dot(gap,gap)>min(0.47*0.47,closest) {continue;}
        var a=c.p;
        for(var j=1;j<=5;j++){
            let i=n*5+j;
            let b=serpent(f32(i)*0.05,w);
            let v=b-a;
            let h=satur(dot(p-a,v)/dot(v,v));
            let d=p-a-v*h;
            let d2=dot(d,d);
            if d2<closest{
                closest=d2;
                u=(f32(i-1)+h)*0.05;
            }
            a=b;
        }
    }
    // Max body radius is 0.222, halo 0.14. The outer 0.10
    // leaves ample room for curvature between the coarse chords.
    if closest>0.47*0.47 {return under;}
    var across=0.;
    for(var j=0;j<2;j++){
        let spline=serpent(u,w);
        let tangent=500.*(serpent(u+0.001,w)-serpent(u-0.001,w));
        let step=dot(p-spline,tangent)/max(0.001,dot(tangent,tangent));
        u=satur(u+clamp(step,-0.018,0.018));
        across=sign((p.x-spline.x)*tangent.y-(p.y-spline.y)*tangent.x);
    }
    let delta=p-serpent(u,w);
    closest=dot(delta,delta);
    let radius=dracoWidth(u);
    let dist=sqrt(closest);
    let rim=dist-radius;
    if rim>0.14{return under;}
    let h=dist*across/radius;
    let rib=fract(u*42.);
    let crest=pow(max(0.,sin(PI*rib)),1.21)*satur(h)*radius*0.386;
    let flame=pin(rim-crest,0.006)*l.fire*satur(h)+pin(rim,0.027)*l.gilt;
    let near=mix(under,l.gilt*0.211,0.786*(1.-smoothstep(crest,crest+0.009,rim)));
    let tendril=pin(rim-0.51*crest,0.0041)*l.gilt*satur(h);
    let outColor=near+0.349*flame+0.349*tendril;
    if rim>=0.004 {return outColor+0.41*pin(rim,0.004)*l.gilt;}
    let band=height(127.*u,0);
    // Approach a cylinder near the flanks. A low strike rolls the
    // highlights down the back, independently of the dragon's motion.
    let clock=s.marks[0];
    let pulse=vec4f(1.)-smoothstep(vec4f(0.02),vec4f(0.114),abs(2.561*clock-u));
    let crestLight=satur(dot(s.marks[1],pulse));
    let belly=asin(clamp(0.937*h,-0.97,0.97));
    let sway=sin(13.*u-0.647*s.orbit.x)+0.377*sin(9.*u+0.531*s.orbit.x);
    let scale=vec2f(58.*u-0.173*s.orbit.x,4.18*belly+0.47*sway+0.071*crestLight);
    let armour=dragonSkin(scale,band,l);
    let surface=sqrt(max(0.,1.-h*h));
    let lighting=0.087+0.713*surface+0.18*h;
    let shimmer=0.5+0.49*cos(14.*u+6.*belly-0.73*s.orbit.x+0.41*s.poise.y);
    let lacquer=mix(l.jade,l.gilt,0.17+0.63*shimmer);
    let sheen=pin(h-0.29-0.16*sway,0.159);
    let ribs=l.fire*0.351*pin(h+0.763,0.119)*(0.49+0.51*sin(421.*u));
    let fleck=l.fire*pin(h-0.46-0.14*sway,0.041)*(0.11+0.47*crestLight);
    let underglow=mix(l.jade,l.fire,0.25)*pin(h+0.42,0.31)*(0.049+0.311*crestLight);
    let relief=l.gilt*pin(h-0.641-0.067*sin(91.*u),0.023);
    let skin=0.29*relief+armour*(max(0.07,lighting)+0.51*crestLight)+lacquer*sheen*(0.291+0.619*band)+fleck+underglow;
    let v=1.-smoothstep(-0.011,0.004,rim);
    return mix(outColor,skin+ribs,v)+0.41*pin(rim,0.004)*l.gilt;
}
// Project the head in its own local frame. Roll, reflection and the river
// itself are applied after the projection, so the hinge follows the throat.
fn dracoAngles()->vec3f {
    let t=s.orbit.x;
    let yaw=0.23+0.097*cos(0.31*t)+0.129*s.diction.w;
    let pitch=0.173+0.11*sin(0.417*t)+0.103*s.poise.y;
    return vec3f(pitch,yaw,0.);
}
fn singDraco(q:Joint,key:vec3u)->Joint {
    var j=q;
    let syllable=satur(0.96*s.poise.z+0.317*s.diction.y*s.lead.z+0.091*s.gesture.z);
    if key.x==1u {
        let hinge=vec3f(0.093,-0.117,0.);
        j.p-=hinge;
        j=rotateJoint(j,vec3f(0.,0.,-0.039-0.413*syllable));
        j.p+=hinge;
    }
    if key.x==2u {j.glow=0.11+0.761*s.rhythm.x+0.33*s.kit.z;}
    if key.x==3u {j.glow=0.171+0.713*s.melody.z+0.33*s.diction.y;}
    if key.x==4u {
        let w=riverDragon();
        let look=normalize(turn(w.jewel-w.head,-w.yaw)-vec2f(0.184,0.057));
        j.p+=vec3f(0.017*look.x,0.029*look.y,0.);
    }
    if key.x==5u {j.p.y-=0.026*s.melody.w;}
    j=rotateJoint(j,dracoAngles());
    j.p*=1.61;
    return j;
}
fn dragonNose(local:vec2f)->vec2f {
    let a=dracoAngles();
    let p=1.61*pose(vec3f(local,0.),a.x,a.y,a.z);
    return p.xy/((1.-0.249*p.z)*1.61);
}
fn dracoHead(p:vec2f,l:Plumage,under:vec3f)->vec3f {
    if p.x< -0.891 || p.x>0.81 || abs(p.y)>0.779 {return under;}
    let t=s.orbit.x;
    let mane=p-vec2f(-0.123,0.041);
    let theta=atan2(mane.y,-mane.x);
    let locks=cos(21.*theta+14.61*length(mane)-0.683*t);
    let hair=0.39+0.079*locks+0.061*sin(9.*theta-0.437*t);
    let radius=length(mane*vec2f(0.839,1.219));
    let fire=0.083*pin(radius-hair,0.017)+0.171*pin(locks-0.536,0.117);
    let curls=cos(73.*theta+27.*length(mane)+3.1*locks-1.1*t);
    let colour=l.deep+l.gilt*(0.033+fire+0.163*pin(curls+0.76,0.143))+l.jade*(0.131+0.129*locks);
    let base=mix(under,colour,smoothstep(-0.037,0.14,-mane.x)*(1.-smoothstep(hair-0.013,hair,radius)));
    let whisker=abs(p.y+0.187+0.139*sin(5.76*p.x-0.71*t));
    let bristle=smoothstep(0.01,0.33,-p.x)*(1.-smoothstep(0.631,0.757,-p.x));
    let curl=abs(p.y+0.178+0.297*sin(6.01*p.x-0.71*t+0.611));
    let whiskers=0.437*pin(whisker,0.006)+0.234*pin(curl,0.0037);
    return inlay(1.61*p,23u,base+l.fire*whiskers*bristle);
}

// A revolving pearl threaded with coloured flame. The inner spiral
// opens on a syllable and the displaced outer lip trails its release.
fn flamingPearl(delta:vec2f,r:f32,l:Plumage,voice:f32,under:vec3f)->vec3f {
    if r>0.54 {return under;}
    let t=s.orbit.x;
    let size=0.103+0.016*s.poise.z+0.019*s.chapter.w+0.013*s.melody.w;
    let q=delta/size;
    let d=r/size;
    let a=atan2(q.y,q.x);
    let peak=0.26+0.391*voice+0.371*s.melody.z;
    let whirl=3.*a+4.17*d+0.31*sin(5.*a-t)-1.16*t;
    let wave=sin(whirl);
    let rim=1.+0.043*wave;
    let glass=1.-smoothstep(rim-0.041,rim+0.033,d);
    let stripe=cos(2.*whirl-7.*d+3.*wave+0.423*t);
    let soft=mix(l.jade,l.gilt,smoothstep(-0.58,0.38,wave+0.21*stripe));
    let flame=1.27+(0.17+0.26*voice)*wave+0.11*stripe;
    let lip=pin(d-flame,0.041);
    let filigree=pin(d-flame+0.211,0.069)+0.51*pin(d-flame-0.137,0.051);
    let sparks=soft*(lip+0.41*filigree)*(0.311+0.91*voice);
    let rimLight=l.fire*pin(d-rim,0.053);
    let curve=0.5+0.5*sin(19.*d+2.*whirl+1.3*wave);
    let shell=mix(l.deep*0.381,soft,0.027+0.159*curve);
    let body=shell+l.fire*(pin(d,0.313)*peak+0.279*pin(d-0.773,0.071));
    let star=pin(length(q-vec2f(-0.316,0.417)),0.093);
    let shine=pin(q.y,0.073)*pin(q.x,2.731);
    let flash=(l.fire*shine+0.213*l.gilt*pin(d,1.31))*(0.126+0.36*s.kit.x+0.53*s.melody.w);
    let color=mix(under+sparks,body+vec3f(2.6)*star,glass)+rimLight+flash;
    return mix(color,under,smoothstep(0.39,0.54,r));
}
// Ink scrolls in front of the tail. The bass lifts the whole bank.
fn riverScroll(p:vec2f,l:Plumage,t:f32,n:f32,under:vec3f)->vec3f {
    let vertical=1.-smoothstep(0.61,1.31,s.view.x/s.view.y);
    let edge=0.86+0.47*vertical-0.29*smoothstep(0.27,1.54,abs(p.x));
    let gap=p.y+edge-0.061*sin(p.x*4.7+0.21*t)-0.121*s.pose.w;
    if gap>0.299 {return under;}
    let x=(p.x-0.079*t-0.181*edition(28.))*1.93;
    let id=floor(x);
    let cell=vec2f(fract(x)-0.5,gap*2.7);
    let turner=0.5+0.49*cos(3.73*id);
    let delta=cell-vec2f(0.049,0.161*turner-0.19);
    let cone=length(delta);
    let rim=cone-0.417;
    let wave=0.159*cos(TAU*cell.x)-0.11;
    let dist=roundJoin(rim,cell.y-wave,0.081);
    let a=atan2(delta.y,delta.x);
    let foam=pin(dist,0.017)+0.32*pin(dist+0.089,0.029);
    let spin=sin(a-24.17*cone+0.29*t);
    let ink=pin(spin,0.143)*smoothstep(0.011,0.19,cone)*(1.-smoothstep(0.28,0.433,cone));
    let cover=1.-smoothstep(-0.013,0.023,dist);
    let shadow=0.249*l.deep+0.026*l.jade;
    let metal=mix(l.gilt,l.jade,0.387+0.291*n);
    let relief=0.517+0.441*cos(a+24.17*cone-0.29*t);
    let lip=pin(dist+0.038,0.036);
    let reflection=mix(l.jade,l.gilt,0.13+0.73*relief)*lip*0.059;
    let lines=metal*(0.411*foam+0.24*ink);
    return mix(under,shadow,0.641*cover)+reflection+lines*(0.57+0.29*s.poise.z+0.171*s.pose.w);
}
@fragment fn draco(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,23u);
    if q.gain<=0.{return vec4f(0.);}
    let w=riverDragon();
    let l=jadeStone();
    let t=s.orbit.x;
    let screenPoint=q.p*dragonBank();
    let p=turn(screenPoint,-w.roll);
    let delta=p-w.jewel;
    let r=length(delta);
    let mist=weaveCloud(p*vec2f(2.07,5.11)+vec2f(0.134*t,sin(p.x*3.33+0.41*t)));
    let cold=vec3f(0.019,0.137,0.395);
    let dusk=mix(vec3f(0.371,0.077,0.217),cold,smoothstep(0.11,0.71,l.jade.x+l.jade.z-0.7));
    let sky=vec3f(0.041,0.027,0.196)*sq(mist+0.13)+dusk*pin(p.y+0.017,0.731)*mist;
    let embers=dust(p*19.+vec2f(-0.13,0.34)*t,t)*l.fire;
    var rgb=dracoBody(p,w,l,sky+embers);
    rgb=riverScroll(screenPoint,l,t,mist,rgb);
    let head=turn(p-w.head,-w.yaw);
    let nose=w.head+turn(dragonNose(vec2f(0.589,-0.093)),w.yaw);
    let toward=w.jewel-nose;
    let space=length(toward);
    let air=turn(p-nose,-atan2(toward.y,toward.x));
    let v=satur(air.x/max(0.01,space));
    let strength=satur(0.737*s.gesture.z+0.36*s.melody.z+0.217*s.diction.y);
    let width=0.021+strength*0.038;
    let wave=sin(11.21*v-2.481*t+s.gesture.x);
    let plume=air.y-wave*(0.043+0.057*s.poise.z)*sin(PI*v);
    let spark=pin(plume,width)*sin(PI*v);
    rgb+=l.gilt*spark*strength+0.49*l.fire*pin(plume,0.006)*strength*sin(PI*v);
    rgb=dracoHead(head,l,rgb);
    let whisker=head-dragonNose(vec2f(0.579,0.093));
    let u=satur(whisker.x/0.713);
    let hook=whisker.y-0.193*sin(5.67*u+0.117)-0.151*sin(0.73*t+2.71*u)*u;
    let hairs=pin(hook,0.004)+0.61*pin(hook-0.037*u,0.004);
    rgb+=l.fire*hairs*smoothstep(0.,0.097,u)*(1.-smoothstep(0.43,0.91,u));
    rgb=flamingPearl(delta,r,l,strength,rgb);
    return expose(q,rgb);
}
