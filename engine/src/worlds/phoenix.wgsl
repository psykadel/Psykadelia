// Firebird • a single wing surface for each channel. The outer quills
// read the live spectrum. Moving inward to the shoulder crosses older
// notes in order. Contour and colour both follow the sound.
struct Ash { offset:vec2f, head:vec2f, sweep:f32, tilt:f32, surge:f32, breath:f32, size:f32, stroke:f32 }
fn risingBird()->Ash{
    let t=s.orbit.x;
    // Keep the two-bar phase continuous at the clock wrap.
    let phase=TAU*fract(s.wheel.z/2.);
    let wind=0.371*sin(0.331*t)+0.17*s.pose.z;
    let flap=0.619*sin(phase)+0.261*sin(2.*phase+0.137*t);
    // The global focus already follows the stereo balance. Bank the
    // wings with the sound and leave lateral travel to the lead.
    let cant=0.09*cos(0.291*t)+0.047*s.pose.x-0.029*s.stereo.x-0.091*s.poise.w;
    let reach=0.39*s.poise.z+0.173*s.melody.x+0.237*s.chapter.w;
    let lift=0.097*flap+0.073*s.poise.y+0.057*s.chapter.w;
    let point=vec2f(0.119*sin(t*0.33)+0.051*s.poise.w,0.011+lift);
    let head=vec2f(0.037*s.poise.x+0.159+0.051*wind,0.33+0.113*reach);
    let spread=0.937+0.091*s.pose.w;
    return Ash(point,head,flap+wind,cant,reach,s.lead.z,spread,phase);
}
fn greatWing(h:Ash,u:f32,side:f32,z:f32,note:f32)->vec3f{
    let t=s.orbit.x;
    let f=1.-z;
    let k=PI*u;
    // The wrist lifts first. Let the primaries trail the elbow, then
    // turn through the top of the upstroke with the live edge.
    let outer=smoothstep(0.29,1.,u);
    let lift=sin(h.stroke-0.891*outer-0.571*f);
    let pitch=cos(h.stroke-1.23*outer-0.613*f);
    let bin=13.*u+0.207*sin(4.*k);
    let quill=cos(TAU*bin);
    let gap=sq(0.5-0.49*quill);
    let fringe=(0.062+0.023*outer)*gap;
    let pulse=0.071*h.sweep+0.061*s.pose.y;
    let elbow=0.179*sin(k);
    let wingbone=vec2f(0.071+0.887*u,0.104+0.433*u+elbow+pulse+0.091*outer*lift);
    let dip=0.114*sin(3.16*u+t*0.731)+0.057*h.surge;
    let bend=0.131*h.sweep+0.159*outer*lift+0.063*s.poise.y;
    let span=1.134-0.083*pitch-0.041*h.surge;
    let tip=vec2f(0.189+u*span+0.317*note-fringe, -0.51+1.063*pow(u,1.71)+dip+bend);
    let area=mix(wingbone,tip,f);
    let relief=sin(PI*f);
    let wind=relief*(0.081+0.047*sin(k+t*0.91))*smoothstep(0.011,0.237,u);
    let hinge=-0.059+0.157*h.sweep+0.013*s.poise.z;
    let flick=0.097*outer*pitch*f;
    let sweep=0.111*relief*(u+0.091)+0.247*note;
    let along=vec2f(area.x+wind,area.y+flick-sweep+fringe*f);
    let p=turn(along,hinge);
    let zed=0.319*relief+0.019*quill+0.131*sin(1.7*k+0.789*t)*side;
    let point=vec2f(p.x*side,p.y)*(h.size*3.27/(3.27-zed));
    // Sweep the tips back gradually at the top of a stroke. Coordinate
    // this in the bird's frame so the sparks share the same moving edge.
    let pos=h.offset+turn(point,h.tilt);
    let y=max(0.,pos.y-0.519);
    let x=max(0.,abs(pos.x)-1.073);
    let flex=y*y/(0.313+y);
    let tuck=x*x/(0.369+x);
    return vec3f(pos-vec2f(side*(tuck-0.069*flex),flex),zed);
}
fn phoenixWing(x:f32,z:f32,note:f32,info:vec4f)->Surface{
    let h=risingBird();
    let t=s.orbit.x;
    let u=abs(x);
    let side=select(-1.,1.,x>=0.);
    let point=greatWing(h,u,side,z,note);
    let fire=vec3f(1.711,0.067,0.009);
    let gold=vec3f(1.891,0.731,0.073);
    let sky=vec3f(0.003,1.173,1.101);
    let ruby=vec3f(0.191,0.013,0.671);
    let ripple=sin(6.711*u+2.317*z+0.379*t+0.193*side);
    let blue=0.63+0.37*ripple;
    let pitch=0.5+0.49*sin(16.39*u-0.71*t-1.47*z+0.31*info.z);
    let lacquer=mix(fire,gold,0.13+0.76*pitch);
    let peacock=mix(ruby,sky,smoothstep(0.11,0.91,blue));
    let heat=smoothstep(0.07,1.01,z+0.171*s.melody.x+0.69*note+0.21*sin(17.1*u+t));
    let color=mix(peacock,lacquer,heat)*vec3f(0.961,0.941,1.041);
    let key=smoothstep(0.013,0.037,u);
    let strength=(0.34+0.151*pitch+0.137*blue+0.421*note+0.183*z)*key;
    return Surface(point,8.279*u+4.143*z+blue,color,strength);
}
fn phoenixPlumes(uv:vec2f,foot:vec2f)->Inlay{
    let u=abs(uv.x);
    let z=uv.y;
    let t=s.orbit.x;
    let phase=13.*u+0.207*sin(4.*PI*u)+0.113*z*sin(2.737*z+3.1*u+0.37*t)+0.5;
    let d=fract(phase+0.5)-0.5;
    let barb=0.5+0.49*cos(TAU*phase);
    let px=15.71*foot.x+1.1*foot.y;
    let shaft=thread(d,0.039,px);
    let opal=0.269+0.041*sin(u*17.+0.311*t)+0.049*s.melody.z;
    let side=thread(abs(d)-0.379,0.023,px);
    let brooch=length(vec2f(d,(z-opal)*1.89));
    let rim=thread(brooch-0.241,0.027,px+2.1*foot.y);
    let vane=sin(79.31*z+13.*abs(d)-2.31*sin(3.11*z+7.11*u));
    let split=thread(vane,0.179,79.3*foot.y+13.*px);
    let star=thread(brooch-0.107,0.049,px+2.1*foot.y);
    let needle=pin(d,0.317);
    let gild=thread(brooch-0.307,0.011,px+1.89*foot.y);
    let edge=(0.677+0.431*split)*needle;
    let spine=thread(sin(15.91*z+0.41*t+1.33*barb),0.079,16.*foot.y+8.33*px);
    return Inlay(0.093+edge+0.243*barb,0.397*shaft+0.733*rim+0.319*side+0.131*split+0.37*gild,1.147*star+0.361*rim+0.33*spine,barb);
}
fn phoenixOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let h=risingBird();
    let a=TAU*u;
    let r=0.571+k*0.53+0.049*note+scatter;
    return h.offset+r*vec2f(cos(a),sin(a));
}
// A single fan projects the field and the sparks. The two sides
// hear the same frequency bands from opposite stereo channels.
fn tailCurl(r:f32,h:Ash,t:f32)->f32{
    return 0.17*sin(t*0.71-6.*r)+0.083*h.sweep;
}
fn tailWidth(r:f32)->f32{
    return (0.439+0.89*smoothstep(0.,0.61,r))/5.71;
}
fn tailSound(x:f32)->f32{
    let note=sampleDetail(5.+116.*satur(abs(x)),0);
    let reach=1.+0.53*sign(x)*(2.*note.x-1.);
    return satur((0.89*note.w+0.39*note.z)*reach);
}
fn tailLength(bin:f32,power:f32,h:Ash,t:f32)->f32{
    return 0.629+0.121*cos(2.31*bin-0.711*t)+0.183*power+0.109*h.surge;
}
fn cometTail(h:Ash,x:f32,u:f32,power:f32,t:f32)->vec2f{
    let bin=6.*x;
    let r=u*tailLength(bin,power,h,t);
    let theta=bin*tailWidth(r)-tailCurl(r,h,t);
    let p=vec2f(r*sin(theta),-0.179-r*cos(theta));
    return h.offset+turn(p,h.tilt);
}
fn phoenixDust(v:u32,id:u32)->Gem{
    let t=s.orbit.x;
    let h=risingBird();
    let a=random(id+2313u);
    let b=random(id+983u);
    let c=random(id+97217u);
    let d=random(id+5113u);
    let e=random(id+19007u);
    let f=random(id+532931u);
    let wing=id>=32768u;
    let side=select(-1.,1.,id%2u!=0u);
    let x=(f32(id%13u)-6.)/6.;
    let u=fract(0.179*t+0.0625*s.wheel.y+a);
    var power=0.;
    if wing {power=height(127.*a,0);}
    else {power=tailSound(x);}
    let puff=radialWake(u*0.91);
    let hot=pow(c,9.);
    let bloom=0.036+0.049*power+0.049*puff;
    let curl=TAU*b+13.371*u-0.79*t;
    let spread=(bloom+0.073*hot)*sqrt(f);
    let mist=spread*vec2f(sin(curl),cos(curl));
    let gold=vec3f(1.917,0.639,0.071);
    let flame=vec3f(1.731,0.031,0.041);
    let purple=vec3f(0.039,0.296,1.34);
    let light=mix(flame,gold,satur(0.5+0.37*cos(7.136*x-0.711*t)+0.217*power));
    let tint=mix(light,purple,0.917*sq(0.5+0.49*sin(6.131*u+2.71*x+0.31*t)));
    let size=2.113+2.17*hot+1.11*pow(d,17.);
    let glint=0.49+0.27*sin(0.74*t+TAU*e);
    let bright=0.091+0.113*hot+0.196*power+0.197*puff;
    let pulse=glint*bright*smoothstep(0.011,0.313,u)*(1.-smoothstep(0.731,1.,u))*worldWeight(47.);
    if wing {
        let edge=greatWing(h,a,side,0.,0.291*power);
        let leave=0.27*u*vec2f(side,0.611+0.31*d);
        return cloudLight(v,edge+vec3f(mist+leave,0.),tint,size,pulse*0.83);
    }
    let p=cometTail(h,x,u,power,t)+mist;
    return cloudLight(v,vec3f(p,e),tint,size,pulse);
}
// Split widening streamers carry the tail into the warm fog. The
// midrib tracks the bass, and upper partials ornament the outer tips.
fn fanOfFlame(p:vec2f,h:Ash,t:f32)->vec3f {
    let pt=vec2f(p.x,-p.y-0.179);
    if pt.y< -0.36 || dot(pt,pt)>1.21 {return vec3f(0.);}
    let r=length(pt);
    let swing=tailCurl(r,h,t);
    let a=atan2(pt.x,pt.y)+swing;
    let n=a/tailWidth(r);
    if abs(n)>=6.5 || r<=0.043 {return vec3f(0.);}
    let bin=floor(n+0.5);
    let u=n-bin;
    let phi=abs(bin)/6.;
    let note=tailSound(bin/6.);
    let end=tailLength(bin,note,h,t);
    let z=r/end;
    let cover=smoothstep(0.043,0.341,r)*(1.-smoothstep(0.83,1.04,z))
             *(1.-smoothstep(0.413,0.5,abs(u)));
    if cover<=0. {return vec3f(0.);}
    let bond=length(vec2f(u*1.84,(z-0.83)*7.41));
    let pearl=pin(bond-0.518,0.073)+0.511*pin(bond-0.283,0.071);
    let shaft=pin(u,0.041)*(1.-smoothstep(0.64,0.77,z));
    let twine=sin(71.*z-14.*abs(u)+2.17*bin+0.31*t);
    let plumes=pin(u,0.241)*(0.17+0.137*twine);
    let blue=vec3f(0.013,0.57,1.519);
    let gold=vec3f(1.731,0.731,0.019);
    let flare=vec3f(0.93,0.017,0.231);
    let hue=mix(flare,blue,0.47+0.46*cos(3.143*phi-7.13*r+0.21*t));
    // A real drum hit travels along its own plume. The four slots
    // keep successive strokes distinct during fills and rolls.
    let lane=select(0u,select(1u,2u,phi>0.73),phi>0.291);
    let speed=3.13+f32(lane);
    let age=s.marks[lane*2u];
    let velocity=s.marks[lane*2u+1u];
    let stroke=velocity*(1.-smoothstep(vec4f(0.031),vec4f(0.159),abs(z-age*speed)));
    let charge=satur(dot(stroke,vec4f(1.)+0.77*sign(bin)*s.side[lane]));
    let sheen=0.277+0.617*note+0.173*h.surge+0.913*charge;
    let blaze=1.-smoothstep(0.471,0.53,bond);
    let stone=mix(hue,blue,0.691*blaze);
    let light=gold*(0.871*shaft+0.893*pearl)+stone*(1.31*pin(bond,0.253)+plumes);
    return light*cover*sheen*(1.-smoothstep(5.71,6.5,abs(n)));
}
fn fireCrown(p:vec2f,h:Ash,t:f32,bg:vec3f)->vec3f{
    if abs(p.x)>0.91 || p.y< -0.571 || p.y>1.121 {return bg;}
    let v=p-h.head;
    let gold=vec3f(1.83,0.717,0.141);
    let ice=vec3f(0.023,0.673,1.631);
    let red=vec3f(1.711,0.017,0.073);
    let lapis=vec3f(0.009,0.027,0.221);
    let head=oval(turn(v,-0.13),vec2f(0.152,0.117));
    let neck=taperedStroke(p,h.head-vec2f(0.037,0.031),vec2f(-0.049,0.131),0.103,0.129);
    let chest=vec2f(p.x+0.021*sin(9.*p.y),p.y);
    let breast=oval(chest,vec2f(0.171,0.297));
    let keel=taperedStroke(p,vec2f(0.,-0.137),vec2f(0.,-0.359),0.121,0.013);
    let vane=vec2f(abs(p.x),p.y);
    let arc=turn(vec2f(vane.x,vane.y-0.489*vane.x)-vec2f(0.103,0.056+0.087*h.sweep),-0.13*h.sweep);
    let shoulder=oval(arc,vec2f(0.193,0.139));
    let wing=roundJoin(neck,roundJoin(breast,keel,0.071),0.049);
    let body=roundJoin(roundJoin(head,wing,0.043),shoulder,0.031);
    var bill=1.;
    if abs(v.x-0.191)<0.173 && abs(v.y+0.06)<0.147 {
        let upper=taperedStroke(v,vec2f(0.071,-0.026),vec2f(0.199,-0.041+0.019*h.breath),0.069,0.043);
        let curve=taperedStroke(v,vec2f(0.198,-0.036+0.019*h.breath),vec2f(0.237,-0.126+0.031*h.breath),0.046,0.003);
        let drop=0.038*s.poise.z+0.009*s.melody.z;
        let nose=taperedStroke(v,vec2f(0.083,-0.057),vec2f(0.186,-0.097-drop),0.041,0.011);
        bill=min(roundJoin(upper,curve,0.029),nose);
    }
    var front=bg;
    // The silhouette radiates beyond the feathers. Shade the plumage
    // and the bill only where they contribute to the foreground.
    if body<0.007 || bill<0.003 {
        let neckLine=0.159+0.033*cos(p.x*21.)+0.271*abs(p.x);
        let pos=turn(v-vec2f(0.036,0.017),0.29);
        let grain=weaveCloud(7.71*p-vec2f(0.,0.139*t));
        let feather=sin(41.*p.y+7.1*cos(p.x*9.31)+1.71*grain);
        let dye=mix(red,gold,0.311+0.227*feather);
        let shawl=vec2f(p.x*(1.+0.73*abs(p.y)),-p.y+0.117*abs(p.x)+0.049*cos(13.*p.x));
        let scales=downFeathers(shawl*vec2f(13.,16.),t,dye,1.09);
        let mantle=pin(p.y-neckLine+0.077,0.131);
        let jewel=pin(p.y-neckLine+0.047,0.011);
        let glisten=pin(p.y-neckLine+0.089,0.013)*sq(cos(p.x*61.));
        let ruff=mix(scales,lapis+ice*0.27*glisten+0.097*scales.gbr,mantle);
        let chestnut=0.173+0.153*cos(13.*p.x-7.1*p.y);
        let enamel=ruff+gold*(jewel*0.41+glisten*0.31)+lapis*chestnut;
        let cover=1.-smoothstep(-0.133,-0.081,shoulder-breast);
        let filaments=pin(sin(71.*vane.x+23.*vane.y+0.4*t),0.341);
        let bright=pin(shoulder+0.019,0.031);
        let seal=mix(lapis+ice*0.137,dye*0.219,grain)+gold*(0.131+0.29*bright)*filaments;
        let collar=mix(enamel,seal,cover);
        let cheek=cos(33.*v.y-17.*v.x+3.37*cos(13.*v.x+0.151*t));
        let blaze=pin(pos.y+0.067+0.61*pos.x-0.91*pos.x*pos.x,0.011)*pin(pos.x+0.117,0.123);
        let brow=pin(pos.y-0.056-0.57*pos.x*pos.x,0.008)*pin(pos.x+0.017,0.107);
        let line=pin(pos.y+0.016+0.137*pos.x,0.043);
        let stripe=taperedStroke(pos,vec2f(-0.021,-0.021),vec2f(-0.107,-0.111),0.041,0.001);
        let kohl=1.-smoothstep(0.,0.014,stripe);
        let mask=max(kohl,satur(line+0.29*brow));
        let skin=mix(red*(0.129+0.117*cheek)+gold*0.071*grain,0.31*lapis,mask)+gold*(0.217*blaze+0.51*brow);
        let irisPoint=pos-vec2f(0.003,-0.013*s.melody.x);
        let eye=length(irisPoint);
        let lid=max(oval(pos,vec2f(0.073,0.046)),pos.y+0.319*pos.x-0.041+0.019*s.melody.w);
        let iris=0.371*ice*pin(eye-0.031,0.006)+gold*0.41*pin(eye-0.037,0.004);
        let pupil=vec3f(1.19)*pin(length(irisPoint-vec2f(0.016,0.017)),0.0061);
        let lens=lapis*0.091+pupil+iris*smoothstep(0.017,0.023,eye);
        let gaze=mix(skin,lens,1.-smoothstep(-0.004,0.003,lid))+gold*0.537*pin(lid,0.0037);
        let plumage=mix(collar,gaze,smoothstep(-0.189,-0.103,v.y));
        let beak=gold*(0.141+0.139*grain+0.371*pin(bill,0.007))+red*pin(v.y+0.049,0.014);
        let base=mix(bg,beak,1.-smoothstep(-0.003,0.003,bill));
        front=mix(base,plumage,1.-smoothstep(-0.007,0.007,body));
    }
    let outer=(gold*pin(body,0.0029)*0.453+red*pin(body,0.017)*0.091)*(1.-smoothstep(0.09,0.191,body));
    let crest=v-vec2f(-0.071,0.041);
    let r=length(crest);
    if r>0.591 {return front+outer;}
    let a=atan2(crest.y,-crest.x);
    let theta=a+1.211*r+0.073*sin(0.47*t+8.*r);
    if theta<=-0.29 || theta>=1.69 {return front+outer;}
    let reach=0.25+0.069*cos(7.*theta)+0.117*s.poise.z+0.036*s.melody.z;
    let ray=pin(sin(17.*theta),0.141)*pin(r-0.241,0.143);
    let fade=smoothstep(-0.29,0.087,theta)*(1.-smoothstep(1.117,1.69,theta))*(1.-smoothstep(0.53,0.591,r));
    let d=length(vec2f((r-reach)*1.57,sin(17.*theta)*0.059));
    let plume=pin(d-0.021,0.004)*pin(r-reach,0.071);
    let feathers=mix(gold,red,0.5+0.49*sin(17.*r+1.37*t));
    let accent=mix(feathers,ice,0.371+0.329*sin(r*11.+1.73*t));
    return front+outer+fade*(feathers*ray+accent*0.419*plume)*(0.61+0.49*h.surge);
}
@fragment fn phoenix(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,42u);
    if q.gain<=0.{return vec4f(0.);}
    let h=risingBird();
    let p=turn(q.p-h.offset,-h.tilt);
    let t=s.orbit.x;
    let sky=p+0.427*h.offset-vec2f(0.,0.089);
    let cloud=weaveCloud(2.3*sky+vec2f(0.,-0.21*t));
    let dustLight=dust(9.17*sky+vec2f(0.,-0.71*t),t);
    let visit=u32(edition(47.))%3u;
    let count=select(17.,select(9.,21.,visit==2u),visit!=0u);
    let slant=select(0.631,select(-0.273,0.21,visit==2u),visit!=0u);
    let r=length(sky);
    let flare=s.pose.w*0.063+0.093*s.poise.z;
    let halo=0.583+0.051*s.melody.x+0.039*s.pose.w;
    let sun=vec3f(1.81,0.491,0.037);
    let rim=vec3f(0.007,0.659,1.199);
    let dome=vec3f(0.019,0.031,0.167)*sq(cloud+0.193);
    let stars=dome+sun*0.473*dustLight;
    let radius=r-halo;
    let light=pin(radius,0.267);
    let back=smoothstep(-0.693,0.147,sky.y);
    let bronze=light*0.101*cloud;
    var skyLight=stars+sun*bronze;
    if radius> -0.297 && radius<0.931 && back>0. {
        // The two fans drift together or against one another as
        // the phrase bends. A change of harmony opens the gap.
        let a=atan2(sky.y,sky.x);
        let ray=count*(a-slant*radius)-0.747*t+0.91*cloud;
        let opposite=21.*a+4.31*sin(0.343*t)+1.47*s.poise.x+0.71*cloud-5.73*radius;
        let sector=fract(ray/TAU+0.5)-0.5;
        let vane=abs(sector);
        let edge=sin(opposite);
        let end=0.347+flare+0.079*s.chord.w+0.041*edge;
        let x=radius/end;
        let row=length(vec2f(sector*1.83,(x-0.507)*1.91));
        let blade=pin(row-0.91,0.041)+0.371*pin(row-0.739,0.037);
        let line=pin(vane,0.021)*pin(x-0.5,0.341);
        let fillet=sin(31.7*x+17.3*vane+2.3*edge);
        let stone=length(vec2f(vane-0.01,0.53*(x-0.531)));
        let bezel=pin(stone-0.129,0.017)+0.351*pin(stone,0.051);
        let rays=pin(edge,0.097)*pin(radius-0.271,0.329);
        let disk=pin(radius,0.006)+0.283*pin(radius+0.031,0.011);
        let gold=sun*(0.219*disk+0.097*rays+blade*0.113+line*0.061);
        let penumbra=rim*(0.247*bezel+pin(row-0.37,0.237)*(0.043+0.039*fillet));
        let edgeFade=smoothstep(-0.297,-0.123,radius)*(1.-smoothstep(0.619,0.931,radius));
        skyLight+=(gold+penumbra)*(back*edgeFade);
    }
    return expose(q,fireCrown(p,h,t,skyLight+fanOfFlame(p,h,t)));
}
