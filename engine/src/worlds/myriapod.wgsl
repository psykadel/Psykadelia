// An enamel centipede. Opposite legs are half a beat apart. The
// longitudinal wave travels up the body, changing stride length with
// the groove. The final pair trail behind the last walking legs.
fn myriapodTilt()->f32 {
    return 0.23+0.17*sin(0.23*s.orbit.x+2.31*edition(166.))+0.057*s.poise.x;
}
fn myriapodSpine(x:f32)->f32 {
    let t=s.orbit.x;
    let u=x*(1.-0.21*smoothstep(0.53,1.43,abs(x)));
    return 0.253*sin(3.91*u+0.71*t)+0.11*cos(1.67*u-0.47*t);
}
fn myriapodFold(x:f32,z:f32,note:f32)->Fold {
    let u=x*1.37;
    let y=myriapodSpine(u)-0.23-0.57*note-z*(0.27+0.17*cos(x*9.3+0.41*s.orbit.x));
    return Fold(turn(vec2f(u,y)*0.91,myriapodTilt()),0.51-0.37*z,x*7.3+2.31*z);
}
fn myriapodOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let x=2.79*(u-0.5);
    let y=myriapodSpine(x)+0.29+0.21*k+0.29*note+scatter;
    return turn(vec2f(x,y)*0.91,myriapodTilt());
}

fn myriapodLegs(p:vec2f,clock:f32)->vec2f {
    let id=clamp(round(10.*p.x),-10.,9.);
    var d=1.;
    var stud=1.;
    for(var k=-2;k<=2;k++) {
        let i=id+f32(k);
        if i< -10. || i>9. {continue;}
        let gait=clock-i*0.71;
        let step=sign(p.y)*sin(gait);
        let lift=0.043*max(0.,sign(p.y)*cos(gait));
        let reach=step*(0.081+0.039*s.sync.z);
        let hip=vec2f(i*0.1,0.093);
        let knee=hip+vec2f(0.057+0.41*reach,0.093+lift);
        let ankle=knee+vec2f(0.57*reach-0.051,0.107-0.49*lift);
        let toe=ankle+vec2f(-0.061+0.21*reach,0.073-0.39*lift);
        let q=vec2f(p.x,abs(p.y));
        let femur=taperedStroke(q,hip,knee,0.024,0.013);
        let shin=taperedStroke(q,knee,ankle,0.017,0.009);
        let foot=taperedStroke(q,ankle,toe,0.011,0.001);
        d=min(d,min(min(femur,shin),foot));
        stud=min(stud,min(length(q-ankle),length(q-knee)));
    }
    return vec2f(d,stud);
}

@fragment fn myriapod(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,161u);
    if q.gain<=0. {return vec4f(0.);}
    let aa=fieldPixel();
    let t=s.orbit.x;
    let v=turn(q.p,-myriapodTilt())/0.91;
    // Lay the plates across the tangent of the spine. A partial shear
    // keeps legs from folding over one another inside the tightest turn.
    let tangent=(myriapodSpine(v.x+0.019)-myriapodSpine(v.x-0.019))/0.038;
    let dy=v.y-myriapodSpine(v.x);
    let x=v.x+0.73*dy*tangent/(1.+tangent*tangent);
    let p=vec2f(x,dy*inverseSqrt(1.+0.71*sq(tangent)));
    let y=abs(p.y);
    let clock=TAU*fract(0.5*s.wheel.y)+0.29*t;
    let black=vec3f(0.011,0.004,0.041);
    let emerald=vec3f(0.011,0.31,0.13);
    let blue=vec3f(0.013,0.061,0.31);
    let sea=vec3f(0.013,1.29,0.89);
    let fire=vec3f(1.71,0.061,0.007);
    let gold=vec3f(1.71,0.97,0.11);
    let leaf=vec2f(v.x+0.17*t,v.y);
    let mist=weaveCloud(leaf*3.73);
    let bark=weaveCloud(leaf*vec2f(5.11,19.3)+3.79*mist);
    let vein=pin(sin(mist*8.31+bark*2.57),0.17);
    var c=black+emerald*(0.23+0.49*vein)*sq(bark)+blue*sq(mist)*0.37;
    let veinlet=pin(sin(27.3*mist+2.73*bark),0.19);
    c+=sea*veinlet*sq(mist)*0.19+fire*pin(bark-0.63,0.071)*vein*0.089;
    c+=gold*dust(21.*leaf,t)*(0.37+s.kit.z);
    if y>0.47 || abs(x)>1.71 {return expose(q,c);}
    let shade=1.-smoothstep(0.31,0.47,y);
    c*=1.-0.89*shade*pin(y,0.27)*(1.-smoothstep(1.19,1.69,abs(x)));
    let legs=myriapodLegs(p,clock);
    let stroke=front(2u,vec4f(0.49*abs(x)),0.17,0.37,0.53*x);
    let band=height(123.*satur(abs(x)),0);
    let gloss=0.67+0.31*cos(clock-7.1*x);
    let shell=mix(fire,gold,gloss*0.31)*gloss*0.57;
    c=mix(shell,c,smoothstep(-aa,aa,legs.x));
    c+=gold*(0.17+stroke+band)*pin(legs.y,0.013);
    // Tapered antennae and last legs. Cross the last articulations with
    // alternating bright and dark chitin rings.
    let long=satur((abs(x)-0.97)/0.59);
    let splay=0.19+0.089*cos(0.71*t+sign(p.y));
    let curve=0.069+long*splay+0.049*sin(PI*long+0.47*t);
    let probe=max(abs(y-curve)-mix(0.031,0.003,long),abs(abs(x)-1.26)-0.31);
    let stripes=0.27+0.41*sq(sin(41.*long));
    c=mix(fire*stripes,c,smoothstep(-aa,aa,probe))+gold*pin(probe,0.004)*0.43;
    // The raised tergites overlap. Bend each seam back at its sides.
    let spine=x-1.41*y*y;
    let u=fract(10.*spine+0.5);
    let seam=min(u,1.-u);
    let taper=1.-0.37*sq(sq(min(abs(x),1.)));
    let width=taper*(0.161-0.013*cos(TAU*u));
    let body=max(y-width,abs(x+0.031)-1.047);
    let crest=0.39+0.43*cos(y*13.1-0.29);
    let shine=pin(y-0.067*taper,0.017)+0.41*pin(y,0.009);
    let facet=0.5-0.49*cos(PI*u);
    let hue=0.51+0.47*sin(x*3.71+0.29*t+2.13*s.chord.x);
    let enamel=mix(emerald,blue,hue)*(0.31+facet)*crest;
    let rim=pin(body,0.007);
    let nail=pin(seam-0.11,0.053)+0.37*pin(seam-0.27,0.039);
    let stud=length(vec2f(0.1*(u-0.53),y-0.093*taper))-0.019;
    var plate=black+enamel+sea*shine*facet*(0.37+band+stroke);
    plate+=gold*(0.31*nail+0.53*pin(stud,0.004));
    plate+=fire*pin(stud+0.017,0.009)*(0.31+1.31*gloss);
    c=mix(plate,c,smoothstep(-aa,aa,body))+gold*rim*0.29;
    let mask=oval(p-vec2f(1.043,0.),vec2f(0.137,0.143));
    let spot=length(vec2f(x-1.113,y-0.081));
    let fang=taperedStroke(vec2f(x,y),vec2f(1.11,0.081),vec2f(1.23,0.029),0.033,0.001);
    c=mix(fire,c,smoothstep(-aa,aa,fang));
    let trim=pin(y+0.69*(x-1.141),0.005)+pin(y-0.019,0.003);
    let socket=1.-smoothstep(0.023-aa,0.023+aa,spot);
    let crown=black+fire*(0.13+0.39*pin(mask+0.031,0.007)+0.13*shine)+gold*0.31*trim;
    let head=mix(crown,black,socket)+sea*pin(spot,0.009);
    c=mix(head,c,smoothstep(-aa,aa,mask))+gold*(0.39*pin(mask,0.007)+0.49*pin(spot-0.024,0.003));
    return expose(q,c);
}
