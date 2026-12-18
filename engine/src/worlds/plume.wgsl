// Plume • the same flexed fan carries the painted barbs, the spectrum
// and the flying filaments. A moving origin gives them a common hinge.
// Normalized distance below the centre. Keep room for the breast
// even at the crest of the bass lens.
const PLUME_ROOT=0.397;
struct Plume {
    count:f32, centre:vec2f, size:vec2f, spread:f32,
    sweep:f32, sway:f32, bend:f32, phase:f32
}
fn fronds()->Plume{
    let t=s.orbit.x;
    let phrase=TAU*fract(s.wheel.z/4.);
    let phase=TAU*fract(s.wheel.y/8.);
    let aspect=s.view.x/s.view.y;
    let drift=0.1*sin(t*0.37+0.31)+0.059*s.diction.w;
    let size=vec2f(0.911*clamp(aspect,1.,1.811),1.337/clamp(aspect,0.531,1.));
    let centre=vec2f(drift,-0.009+0.026*s.poise.y);
    let spread=1.371+0.21*s.pose.w+0.287*sin(phrase-0.381)+0.219*s.chapter.w;
    let sweep=0.201*sin(phase+0.421)+0.103*s.pose.x+0.071*s.diction.w;
    let sway=0.113*cos(0.379*t)+0.106*s.poise.x;
    let bend=0.354+0.161*s.melody.x;
    let count=9.+2.*f32(u32(edition(30.))%3u);
    return Plume(count,centre,size,spread,sweep,sway,bend,phase);
}
fn plumeWind(h:Plume,r:f32)->f32{
    return h.sway+h.sweep*sin(PI*r);
}
fn plumePlace(h:Plume,r:f32,u:f32,z:f32)->vec3f{
    let a=u*h.spread+plumeWind(h,r);
    let p=r*vec2f(sin(a),cos(a));
    let q=vec2f(p.x,p.y+h.bend*p.x*p.x-PLUME_ROOT);
    return vec3f(q*h.size+h.centre,0.31*cos(a)+z+0.13*r);
}
fn plumeFold(x:f32,z:f32,note:f32)->Fold{
    let h=fronds();
    let t=s.orbit.x;
    let flutes=cos(PI*((h.count-1.)*x-2.73*z)+0.79*h.sweep);
    let scallop=0.5+0.5*flutes;
    let r=0.539+0.143*scallop+0.079*sin(h.phase-5.71*x)+0.711*note;
    let angle=x+0.121*sin(PI*z)*cos(3.*x-0.61*t);
    let p=plumePlace(h,r*(1.-0.71*z),angle,0.11*scallop-0.61*z);
    return Fold(p.xy,plumeShade(h,p.xy)*(0.14+0.067*p.z+0.091*scallop),2.971*x+1.21*scallop-2.731*z);
}
fn plumeOrbit(u:f32,k:f32,note:f32)->vec2f{
    let h=fronds();
    let x=2.*u-1.;
    let r=0.391+0.341*k+0.091*cos(17.*x-h.phase+3.1*k)+0.117*note;
    return plumePlace(h,r,x,0.).xy;
}
struct TrainEye { u:f32, length:f32, note:f32, scale:f32 }
fn plumeEye(index:f32,n:f32,row:f32)->TrainEye{
    let t=s.orbit.x;
    let u=index*2./(n-1.)-1.;
    // Offset the two rows by a tritone so every edition includes all
    // twelve semitones. The held colour persists after the initial glint.
    let lane=u32(index+row*6.)%12u;
    let hold=s.notes[lane/4u][lane%4u]*s.tonality.z;
    let pluck=s.upper[lane/4u][lane%4u];
    let wave=sin(7.41*u+0.631*t+row*3.1);
    let length=(0.901-0.103*u*u+0.037*wave+0.021*hold+0.024*pluck)*(1.-0.289*row);
    return TrainEye(u,length,pluck,hold);
}
fn plumeDust(v:u32,id:u32)->Gem{
    let h=fronds();
    let t=s.orbit.x;
    let a=random(id+7709u);
    let b=random(id+9321u);
    let c=random(id+3719u);
    let d=random(id+117031u);
    let e=random(id+472103u);
    let f=random(id+1712u);
    let g=random(id+70271u);
    let row=select(0.,1.,b>0.611);
    let n=h.count-3.*row;
    let i=floor(e*n);
    let eye=plumeEye(i,n,row);
    let fly=pow(d,6.);
    let loose=pow(c,4.);
    let side=select(-1.,1.,id%2u==0u);
    let yaw=0.071*sin(h.phase-4.73*eye.u+9.1*a);
    let w=0.227+0.829*a;
    let freq=127.*a;
    let band=height(freq,0);
    let info=sampleDetail(freq,0);
    let energy=satur(0.79*band+0.616*info.z);
    let ripple=radialWake(a);
    let width=(0.111+0.916*g)*(1.-smoothstep(0.81,1.21,w));
    let climb=0.061*energy+0.069*ripple+0.037*yaw;
    let z=0.213*row+0.12*c-0.13*fly;
    let x=eye.u+side*(width+loose*yaw+fly*0.49)/(n-1.);
    let r=eye.length*(w+climb+0.029*loose*sin(13.*g+0.691*t)+0.149*fly);
    let p=plumePlace(h,r,x,z);
    let turquoise=vec3f(0.031,1.061,1.413);
    let gold=vec3f(1.73,0.731,0.139);
    let violet=vec3f(1.14,0.031,1.337);
    let light=0.51+0.49*sin(1.471*i+7.41*a+0.751*t);
    let hue=mix(turquoise,violet,light);
    let tint=mix(hue,gold,0.941*sq(f));
    // The vertical bob leaves the projected stereo position unchanged.
    let point=center()+turn(p.xy,lean())*vec2f(s.view.y/s.view.x,1.)*lensScale();
    let pan=speaker(point);
    let stereo=1.+0.87*pan*(2.*info.x-1.);
    let scale=(0.011+0.044*energy+0.053*ripple+0.097*eye.note)*stereo;
    let power=scale*(0.27+0.79*sq(f)+0.63*fly);
    let size=1.731+1.37*sq(f)+0.731*fly+0.37*energy;
    return cloudLight(v,p,tint,size,power*worldWeight(30.)*plumeShade(h,p.xy));
}
// A feather's eye remains near the node of vibration. Its loose
// barbs have much longer excursions when a cymbal sends a gust past.
fn trainFeather(bg:vec3f,h:Plume,u:f32,r:f32,row:f32,pan:f32,px:f32)->vec3f{
    let n=h.count-3.*row;
    let count=n-1.;
    let k=(u+1.)*count*0.5;
    let index=floor(k+0.5);
    if index<0. || index>count {return bg;}
    let eye=plumeEye(index,n,row);
    let y=r/eye.length;
    if y>1.17 || y<0.13 {return bg;}
    let t=s.orbit.x;
    let offset=2.*(k-index);
    let blur=px*count/max(0.151,r*h.spread);
    let fine=smoothstep(0.013,0.061,blur);
    let beat=front(0u,vec4f(0.541*r),0.221,0.474,0.61*pan);
    let hat=front(4u,abs(s.glint-abs(eye.u))*1.17+0.061*r,0.321,0.251,pan);
    let roll=front(2u,vec4f(0.311*abs(eye.u)+0.13*r),0.317,0.327,pan);
    let breeze=0.071*cos(0.733*t+11.*eye.u+6.13*y);
    let gust=0.163*hat*sin(11.3*y+index+4.177*t);
    let x=offset+(breeze+gust)*(1.-smoothstep(0.59,0.837,y));
    let d=abs(x);
    let arch=0.331+0.451*smoothstep(0.12,0.931,y)+0.111*roll;
    let plume=arch*(1.-smoothstep(0.911,1.12,y));
    let span=1.-smoothstep(plume-0.017-blur,min(0.981,plume+0.151),d);
    let edge=streakAt(d-plume,0.014,blur);
    let stem=streakAt(offset,0.023,blur);
    // V-shaped filaments and the angular shift of the reflected colour.
    let rib=28.*y-5.931*d+2.19*d*d+0.616*cos(3.1*y+3.71*eye.u+0.37*t);
    // Average fine barbs into the underlying feather colour when their
    // spacing approaches one pixel. The pitch varies across each vane.
    let pitch=length(vec2f(28.*px/eye.length,(5.931-4.38*d)*blur));
    let keep=1.-smoothstep(0.141,0.469,pitch);
    let vein=mix(0.173,streakAt(fract(rib)-0.5,0.064,0.59*pitch),keep);
    let phi=TAU*(4.*y-1.417*d+0.91*eye.u)+0.751*t+h.phase+1.13*s.diction.w;
    let change=0.51+0.49*sin(phi+1.91*gust);
    let emerald=vec3f(0.011,1.193,0.661);
    let aqua=vec3f(0.016,0.437,1.781);
    let grape=vec3f(0.921,0.017,1.197);
    let brass=vec3f(1.919,0.881,0.106);
    let ink=vec3f(0.003,0.003,0.039);
    let feather=mix(mix(aqua,emerald,change),grape,0.5+0.47*cos(2.43*eye.u+0.431*t+row*PI));
    let flash=0.056+0.367*vein+0.091*sq(change);
    let face=feather*flash*(1.+0.671*hat+0.411*eye.scale);
    let gilt=brass*(0.491*stem+0.119*edge*span+0.211*beat*vein);
    let shine=vec3f(0.917,1.416,1.63)*vein*(0.079*change+0.371*hat);
    let fade=smoothstep(0.179,0.433,y)*(1.-smoothstep(0.971,1.091,y));
    var field=mix(bg,face+gilt+shine,span*fade);
    if y<0.577 || d>0.87 {return field;}
    let tall=smoothstep(1.09,1.991,h.size.y/h.size.x);
    let dy=(y-0.869)*(6.31+5.74*tall);
    let spot=vec2f(offset*(1.71+0.391*dy),dy);
    let rim=length(spot);
    let gold=streakAt(rim-1.,0.037,blur);
    let line=streakAt(rim-0.774,0.027,blur);
    let scarlet=vec3f(1.437,0.031,0.071);
    let tint=mix(grape,scarlet,0.5+0.5*sin(1.21*eye.u+0.71*t+row));
    let hue=0.5+0.5*cos(7.71*eye.u-0.617*t+0.917*dy+2.117*row);
    let tilt=mix(mix(grape,tint,0.379+0.479*hue),mix(emerald,brass,hue),satur(0.39+0.29*dy+0.021*abs(x)));
    let teal=mix(aqua,emerald,satur(0.411+0.451*spot.x-0.33*dy));
    let inlay=mix(teal,tilt,smoothstep(0.671-1.27*blur,0.73+1.27*blur,rim));
    let shell=0.128+0.171*pin(rim-0.813,0.156+0.22*blur);
    let grain=0.681+0.193*keep*cos(TAU*rib);
    let iris=vec2f(spot.x*1.131,spot.y+0.107+0.231*abs(spot.x));
    let pupil=length(iris);
    let opening=0.401+0.111*eye.note+0.103*s.lead.w;
    let jewel=0.171+0.411*eye.scale+0.977*eye.note+0.131*hat;
    let bevel=0.069*gold+0.091*line+0.113*streakAt(pupil-opening,0.017,blur);
    let luster=0.595+0.13*beat+0.143*row+0.41*eye.scale+1.391*eye.note;
    let ray=sin(17.*atan2(iris.y,iris.x)+31.*pupil+0.31*t+3.*eye.note);
    let irisLight=pin(pupil-0.283,0.077)*(0.163+0.073*keep*ray*ray);
    let inset=ink+emerald*irisLight*(0.571+jewel+0.431*eye.note);
    let stone=inlay*shell*grain*luster;
    let highlight=pin(length(iris-vec2f(0.081+0.093*sin(h.phase),0.163)),0.059+0.273*blur);
    let centre=mix(inset,stone,smoothstep(opening-0.027-1.37*blur,opening+0.051+1.37*blur,pupil));
    let beads=0.5+0.49*(1.-fine)*cos(27.*atan2(spot.y,spot.x));
    let ornament=tint*streakAt(rim-0.87,0.041,blur)*beads*beads*0.63;
    let top=centre+brass*bevel+ornament+vec3f(1.331,1.181,1.617)*highlight*jewel;
    let cover=1.-smoothstep(1.019-0.87*blur,1.19+0.59*blur,rim);
    return mix(field,top,cover);
}
// The inner coverts and the longer flight feathers swing from the same
// shoulder, with the tips trailing the side of a snare hit.
fn shoulder(bg:vec3f,p:vec2f,pan:f32,px:f32)->vec3f{
    let side=sign(p.x);
    if abs(p.x)<0.011 || p.y>0.271 || p.y < -0.291 {return bg;}
    let t=s.orbit.x;
    let roll=front(2u,vec4f(0.193),0.237,0.314,pan);
    let angle=0.081+0.23*s.pose.y+0.23*roll+0.061*sin(0.79*t+0.531*side);
    let u=turn(vec2f(abs(p.x)-0.129,p.y-0.073),-angle);
    let v=(0.067-u.y)/0.363;
    let w=(u.x-0.049*sin(PI*v+0.213)+0.107*v*v)/0.109;
    let wing=length(vec2f(w,2.*v-1.));
    let q=w*3.73+0.231*v;
    let tile=fract(q)-0.5;
    let flute=0.51+0.49*cos(q*TAU);
    let tip=0.031*flute*smoothstep(0.47,0.93,v);
    let d=wing-1.+tip;
    if d>0.431 {return bg;}
    let upper=v+0.37*sq(w+0.23)-0.091*sq(tile);
    let jade=vec3f(0.017,0.891,0.843);
    let magenta=vec3f(1.021,0.031,0.477);
    let gold=vec3f(1.46,0.813,0.091);
    let blue=vec3f(0.017,0.143,0.71);
    let flash=0.5+0.5*cos(1.21*t+side+4.*w+7.*v);
    let tone=mix(jade,magenta,flash);
    let f=fract(upper*7.)-0.5;
    let shine=pin(f,0.081);
    let scales=blue*(0.081+0.141*flute)+tone*0.21*pin(f-0.213,0.221);
    let strip=0.071+flute*(0.27+0.23*flash);
    let band=streakAt(upper-0.571,0.017,3.*px);
    let shaft=streakAt(tile,0.031,27.*px);
    let edge=streakAt(d+0.033,0.019,7.*px);
    let tint=mix(tone,blue,0.51)*strip+gold*shaft*0.19;
    let wingColor=mix(scales+gold*shine*0.157,tint,smoothstep(0.51,0.61,upper));
    let plume=wingColor*(0.471+0.501*(1.-w*w))+gold*(0.37*band+0.29*edge)*(1.+roll);
    let shadow=bg*(0.091+0.909*smoothstep(0.017,0.38,d));
    return mix(shadow,plume,1.-smoothstep(-9.*px,9.*px,d));
}
// Pearl-edged neck rising from the hinge. The profile leans with the
// lead and its lower bill opens with the singer's articulation.
struct Peacock { root:vec2f, head:vec2f, size:f32, mirror:f32, tip:f32 }
fn court(h:Plume)->Peacock{
    let t=s.orbit.x;
    let mirror=select(1.,-1.,u32(edition(30.))%2u!=0u);
    let swing=0.057*sin(0.742*t-0.31)+0.063*s.diction.w*mirror;
    let height=0.414+0.051*s.melody.x+0.041*s.pose.y+0.041*s.lead.y;
    let size=1.+0.161*(1.-smoothstep(0.569,1.069,s.view.x/s.view.y));
    let root=h.centre+vec2f(0.,-PLUME_ROOT*h.size.y);
    let tip=0.11*sin(0.61*t)+0.167*s.melody.y;
    return Peacock(root,vec2f(0.051+swing,height),size,mirror,tip);
}
fn peacockSpace(h:Peacock,v:vec2f)->vec2f{
    return (v-h.root)*vec2f(h.mirror,1.)/h.size;
}
fn plumeShade(h:Plume,p:vec2f)->f32{
    let bird=court(h);
    let v=peacockSpace(bird,p);
    let head=(v-bird.head-vec2f(0.02,0.023))*vec2f(4.91,5.219);
    let throat=(v-vec2f(-0.031,0.129))*vec2f(4.53,3.831);
    return 0.009+0.991*smoothstep(0.59,1.291,min(dot(head,head),dot(throat,throat)));
}
fn plumeBird(bg:vec3f,pos:vec2f,h:Plume,pan:f32,px:f32)->vec3f{
    let bird=court(h);
    let p=peacockSpace(bird,pos);
    if abs(p.x)>0.46 || p.y > 0.971 || p.y < -0.371 {return bg;}
    let t=s.orbit.x;
    let ink=vec3f(0.001,0.001,0.019);
    let glass=vec3f(0.031,0.819,1.917);
    let gold=vec3f(1.731,0.957,0.17);
    let deep=vec3f(0.011,0.017,0.077);
    let blue=vec3f(0.017,0.121,1.017);
    let green=vec3f(0.017,1.021,0.647);
    let u=turn(p-bird.head,-bird.tip);
    let y=satur((p.y-0.021)/bird.head.y);
    let leg=smoothstep(0.29,0.99,y);
    let spine=mix(-0.013,bird.head.x-0.019,leg)-0.059*sin(PI*y);
    let width=0.057+0.043*sq(1.-y);
    let neck=max(abs(p.x-spine)-width,max(-p.y,p.y-bird.head.y+0.019));
    let collar=oval(p-vec2f(0.,-0.017),vec2f(0.157,0.186));
    let skull=oval(u,vec2f(0.121,0.083));
    let crown=oval(u-vec2f(-0.019,0.013),vec2f(0.079,0.073));
    let outline=roundJoin(roundJoin(neck,collar,0.097),min(skull,crown),0.057);
    let beat=front(0u,vec4f(0.193),0.237,0.429,0.51*pan);
    let hat=front(4u,vec4f(0.103),0.31,0.23,0.71*pan);
    var cloth=shoulder(bg,p,pan,px)*(0.29+0.71*smoothstep(0.01,0.057,outline));
    // Five fine crest filaments, each carrying its own bead of colour.
    let corner=u-vec2f(-0.03,0.069);
    if corner.y>0. {
        let a=atan2(-corner.x,corner.y);
        let r=length(corner);
        let drift=0.087*sin(1.381*t)+0.091*hat;
        let scale=0.241+0.041*s.diction.y+0.037*hat;
        let index=clamp(round((a-0.39-drift)/scale),-2.,2.);
        let axis=a-0.39-drift-index*scale;
        let z=0.161+0.031*s.diction.x+0.027*cos(0.519*t+index*0.673);
        let tip=vec2f(axis*r,r-z);
        let d=length(tip*vec2f(1.21,0.931));
        let stem=streakAt(r*axis,0.0021,px)*smoothstep(0.009,0.041,r)*(1.-smoothstep(z-0.025,z,r));
        let arc=streakAt(d-0.017,0.002,px);
        cloth+=gold*(0.39*stem+0.41*arc)+glass*pin(d,0.011)*(0.411+0.641*hat);
    }
    let normal=p.x-spine*smoothstep(-0.061,0.219,p.y);
    let local=normal/(width+0.061*(1.-smoothstep(0.061,0.219,p.y)));
    let dome=sqrt(satur(1.-local*local));
    let spin=0.419*sin(t*0.53)+0.217*s.pose.x;
    let light=0.51+0.491*sin(4.717*local+1.731*y+spin);
    let key=mix(blue,green,light*0.611);
    let drape=p.y+0.049*sq(local);
    let row=29.*drape;
    let lane=floor(row);
    let tile=fract(local*4.371+lane*0.5)-0.5;
    let facet=fract(row)+tile*tile*1.631;
    let spec=streakAt(facet-0.871,0.043,px*33.);
    let flake=key*(0.09+0.417*spec+0.131*sq(cos(PI*facet)));
    let rim=streakAt(outline+0.006,0.002,px);
    let shine=streakAt(local-0.391-spin,0.157,px*7.);
    let wake=pin(p.y-0.439*beat+0.131,0.047)*beat;
    let luster=0.159+0.841*dome*(0.581+0.329*light+0.239*shine);
    let gilt=gold*(0.063+0.371*wake)*spec;
    let trim=streakAt(drape-0.167,0.004,px)+0.61*streakAt(drape-0.147,0.0027,px);
    let bib=pin(drape-0.109,0.073)*sq(cos(17.*local+0.931*t));
    let metal=gold*(0.21*trim+0.031*bib);
    let throat=glass*shine*0.121+flake+gilt+metal;
    let chest=0.23*deep+throat*luster*smoothstep(-0.25,0.079,p.y);
    let hood=mix(deep*0.13,key,0.041+0.211*pin(u.y-0.046,0.021));
    let ear=u-vec2f(0.026,0.013);
    let brow=ear.y+0.197*ear.x+1.331*sq(ear.x);
    let widthEye=1.-smoothstep(0.017,0.127,abs(ear.x));
    let ivory=abs(brow-0.012)-0.033*widthEye;
    let cheek=abs(ear.y+0.037+0.107*ear.x)-0.011*widthEye;
    let mask=(1.-smoothstep(-px,px,min(ivory,cheek)))*smoothstep(0.031,0.179,widthEye);
    let white=vec3f(0.843,0.913,1.019);
    let face=mix(hood,white,mask*(0.311+0.169*light));
    var coat=mix(chest,face,smoothstep(-0.097,-0.039,u.y));
    coat+=gold*rim*0.21+glass*streakAt(outline+0.014,0.004,px)*0.083;
    let eye=length(ear*vec2f(0.931,1.119));
    let iris=length(ear-vec2f(0.002+0.003*s.diction.w,0.));
    coat=mix(coat,ink,1.-smoothstep(0.027,0.031,eye));
    coat+=gold*streakAt(eye-0.031,0.002,px)*0.61;
    coat+=gold*pin(iris-0.017,0.003)*(0.33+0.37*s.lead.y);
    coat+=white*pin(length(ear-vec2f(0.009,0.007)),0.004);
    cloth=mix(cloth,coat,1.-smoothstep(-px,px,outline));
    let beak=u-vec2f(0.091,-0.007);
    let along=satur(beak.x/0.121);
    let lip=beak.y+0.05*along*along;
    let opening=0.005+0.041*s.diction.y+0.019*s.lead.w;
    let upper=max(abs(lip)-0.029*(1.-along),max(-beak.x,beak.x-0.121));
    let lower=max(abs(lip+0.029+along*opening)-0.013*(1.-along),max(-beak.x,beak.x-0.103));
    let nose=1.-smoothstep(0.003,0.007,length(beak-vec2f(0.021,0.003)));
    let beakGold=gold*(0.136+0.411*pin(lip-0.009,0.009))*(1.-0.977*nose);
    cloth=mix(cloth,beakGold,1.-smoothstep(-px,px,min(upper,lower)));
    cloth+=gold*streakAt(upper+0.001,0.0017,px)*0.31;
    return cloth;
}
// Concentric reflected trains in the haze. Alternate the order of
// the dark, pearl and coloured edges in each row of small lenses.
fn plumeEcho(p:vec2f,h:Plume,t:f32,px:f32)->vec3f{
    let r=length(p);
    if r<0.42 {return vec3f(0.);}
    let a=atan2(p.y,p.x);
    let band=3.397*r+0.297*sin(5.*a+0.341*t)+0.173*sin(h.phase);
    let line=floor(band);
    let flip=1.-2.*(line-2.*floor(0.5*line));
    let orbit=a+flip*(0.013*t+0.147*sin(0.173*t)+0.043*sin(3.*a-r));
    let lane=orbit*(11.+4.*line)/TAU;
    let cell=fract(vec2f(lane,band))-0.5;
    let v=cell.y+0.419*flip*cell.x;
    let d=length(vec2f(cell.x*0.93,1.25*v));
    let light=smoothstep(0.319,0.43,d);
    let shift=pin(d-0.311,0.067);
    let blur=px*7.;
    let gold=streakAt(d-0.217,0.027,blur);
    let shadow=streakAt(d-0.119,0.047,blur);
    let lens=vec3f(0.491,0.19,1.43)*shift+vec3f(1.81,0.761,0.151)*gold;
    let glow=0.5+0.49*cos(band*1.041+2.*a+0.213*t);
    let opening=(0.271+0.873*glow)*smoothstep(0.487,0.91,r)*(1.-smoothstep(1.411,2.487,r));
    let halo=0.013+0.021*s.lead.y+0.013*s.tonality.z+0.031*front(0u,vec4f(0.619*r),0.217,0.427,0.);
    return (lens+vec3f(0.037,1.19,0.799)*shadow)*halo*opening*(1.-light);
}
@fragment fn plume(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,25u);
    if q.gain<=0. {return vec4f(0.);}
    let h=fronds();
    let t=s.orbit.x;
    let plane=(q.p-h.centre)/h.size;
    let p=vec2f(plane.x,plane.y+PLUME_ROOT-h.bend*plane.x*plane.x);
    let r=length(p);
    let a=atan2(p.x,p.y);
    let u=(a-plumeWind(h,r))/h.spread;
    let space=turn(q.p,0.91*r);
    let air=noise2(2.93*space+vec2f(0.071*t,0.113*t));
    let fog=vec3f(0.049,0.017,0.149)*sq(air+0.089);
    let haze=vec3f(1.13,0.019,0.39)*pin(r-0.621,0.39)*0.123*air;
    let sky=vec3f(0.007,0.005,0.043)+fog+haze;
    let pan=speaker(2.*pixel.uv-1.);
    let px=fieldPixel()/min(h.size.x,h.size.y);
    let back=q.p-h.centre;
    var fan=sky+plumeEcho(back,h,t,fieldPixel());
    if r<1.19 && abs(u)<1.21 {
        fan=trainFeather(fan,h,u,r,0.,pan,px);
        fan=trainFeather(fan,h,u,r,1.,pan,px);
    }
    return expose(q,plumeBird(fan,q.p,h,pan,fieldPixel()));
}
