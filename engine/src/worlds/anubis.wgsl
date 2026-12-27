// The jackal at the western gate. An inlaid profile turns slowly against
// a solar disk. The collar carries the bass, the eye follows the lead,
// and a separate band glitters at the end of each ray.
fn anubisTilt()->f32 {
    return 0.11*sin(0.31*s.orbit.x+1.37*edition(160.))-0.063*s.poise.y;
}
fn anubisFold(x:f32,z:f32,note:f32)->Fold {
    let a=2.39*x;
    let r=0.79+0.31*z+0.53*note;
    return Fold(turn(vec2f(sin(a),-cos(a))*r,anubisTilt()),0.57-0.27*z,4.7*x+2.31*z);
}
fn anubisOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    let r=0.91+0.11*k+0.23*note+scatter;
    return turn(vec2f(sin(a),cos(a))*r,anubisTilt());
}

fn anubisEar(p:vec2f,cant:f32)->f32 {
    let q=turn(p,-cant);
    let h=satur(q.y/0.57);
    let w=0.093*(1.-h)+0.051*sin(h*PI);
    return max(abs(q.x-0.023*sin(h*PI))-w,max(-q.y,q.y-0.57));
}
@fragment fn anubis(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,155u);
    if q.gain<=0. {return vec4f(0.);}
    let p=turn(q.p,-anubisTilt());
    let t=s.orbit.x;
    let aa=fieldPixel();
    let gold=vec3f(1.41,0.61,0.031);
    let lapis=vec3f(0.013,0.17,0.61);
    let turquoise=vec3f(0.009,0.91,0.91);
    let carnelian=vec3f(1.13,0.043,0.011);
    let obsidian=vec3f(0.013,0.009,0.037);
    let dawn=vec3f(1.43,1.07,0.31);
    let r=length(q.p);
    let a=atan2(q.p.y,q.p.x);
    let band=height(63.5*(1.-cos(a+0.19*t)),0);
    let n=weaveCloud(q.p*2.39+vec2f(0.13*t,0.));
    let sky=weaveCloud(q.p*3.91+vec2f(-0.13*t,n*2.57));
    let disk=1.-smoothstep(0.831-aa,0.831+aa,r);
    let rays=pin(sin(41.*a-0.41*t),0.13);
    let corona=pin(r-0.87,0.023);
    let pulse=front(0u,vec4f(0.47*r),0.23,0.47,0.);
    var c=obsidian+lapis*sq(n)+carnelian*sq(sky)*0.53;
    c+=mix(carnelian,gold,satur(0.47+0.61*q.p.y))*disk*(0.31+0.71*sky);
    c+=gold*(0.29*corona+pin(r-0.831,0.007)+pin(r-0.903,0.003));
    c+=dawn*rays*pin(r-0.91,0.13)*(0.21+1.17*band+pulse);
    c+=dawn*dust(q.p*13.-vec2f(0.,0.17*t),t);
    // A long squared muzzle with a separate nose, cheek, brow and
    // two inclined ears. The neck fans out into a gold gorget.
    let crown=oval(p-vec2f(0.017,0.11),vec2f(0.319,0.249));
    let brow=taperedStroke(p,vec2f(-0.13,0.21),vec2f(-0.29,0.13),0.121,0.083);
    let snout=taperedStroke(p,vec2f(-0.19,0.049),vec2f(-0.681,-0.071),0.17,0.081);
    let jaw=taperedStroke(p,vec2f(-0.079,-0.039),vec2f(-0.65,-0.131),0.117,0.051);
    let nose=oval(turn(p-vec2f(-0.739,-0.061),0.31),vec2f(0.057,0.061));
    let ear=anubisEar(p-vec2f(0.159,0.23),-0.31+0.061*sin(0.71*t));
    let rear=anubisEar(p-vec2f(-0.051,0.231),0.057+0.039*s.pose.x);
    let skull=roundJoin(min(crown,brow),min(ear,rear),0.051);
    let head=roundJoin(skull,min(min(snout,jaw),nose),0.043);
    let slope=smoothstep(0.17,1.31,-p.y);
    let throat=max(-0.103-p.x-0.51*slope,p.x-0.29-0.83*slope+0.11*p.y);
    let shape=roundJoin(head,max(throat,p.y-0.13),0.093);
    let lid=turn(p-vec2f(-0.197,0.137),-0.19);
    let almond=abs(lid.y)+0.13*abs(lid.x)+2.1*sq(lid.x)-0.039;
    let pupil=length(lid+vec2f(0.023,0.));
    let eye=1.-smoothstep(-aa,aa,almond);
    let lash=taperedStroke(lid,vec2f(0.073,0.003),vec2f(0.231,0.021),0.017,0.001);
    let line=p.y+0.11-0.13*(p.x+0.59)-0.031*pin(p.x+0.13,0.079);
    let mouth=pin(line,0.005)*pin(p.x+0.457,0.21);
    let blue=pin(lid.y-0.071+1.31*sq(lid.x),0.011)*pin(lid.x,0.147);
    let ridge=pin(ear+0.031,0.009)+pin(rear+0.031,0.009);
    let inner=1.-smoothstep(-0.039,0.,min(ear,rear));
    var face=obsidian+lapis*(0.31*sq(n)+0.23*pin(shape,0.037)+0.17*blue);
    face+=turquoise*(0.13*inner+0.37*blue+0.39*ridge);
    face+=gold*(mouth+0.39*pin(nose,0.006)+0.83*(1.-smoothstep(-aa,aa,lash)));
    face+=dawn*eye*(0.57+s.lead.z)*(1.-0.91*pin(pupil,0.017));
    face+=gold*pin(almond,0.007)+dawn*pin(pupil,0.061)*s.lead.z;
    let cord=p-vec2f(0.139,0.091);
    let v=length(cord);
    let phi=atan2(cord.x,-cord.y);
    let row=v*17.;
    let sector=phi*31.+0.5*floor(row);
    let seam=min(abs(row-round(row)),abs(sector-round(sector)));
    let inlay=mix(turquoise,carnelian,0.5+0.49*cos(3.13*floor(row)+1.57*floor(sector)));
    let gem=inlay*sq(cos(3.17*fract(sector)))*(0.19+0.37*band);
    let clasp=gold*pin(v-0.47,0.011)+gold*pin(v-0.79,0.017);
    let collar=lapis*0.21+gem+gold*pin(seam,0.091)*(0.31+0.31*pulse);
    let bib=smoothstep(0.47-aa,0.47+aa,v)*(1.-smoothstep(0.79-aa,0.79+aa,v));
    let neck=1.-smoothstep(-0.29,-0.21,p.y);
    face=mix(face,collar,bib*neck)+clasp*neck;
    let hem=pin(v-0.83,0.007)+0.49*pin(v-0.91,0.009);
    let pleat=pin(sin(31.*phi),0.19)*smoothstep(0.91,1.13,v);
    face+=neck*gold*(0.19*pleat+hem*0.57);
    let streak=taperedStroke(lid,vec2f(0.017,-0.029),vec2f(0.019,-0.171),0.013,0.003);
    let curl=taperedStroke(lid,vec2f(0.041,-0.023),vec2f(0.123,-0.119),0.011,0.004);
    face+=gold*(1.-smoothstep(-aa,aa,min(streak,curl)))*0.69;
    face=mix(face,obsidian,smoothstep(-0.29,-0.21,p.y)*(1.-smoothstep(0.17,0.27,p.y))*0.13);
    let hoop=vec2f(p.x-0.17,p.y+0.031+0.017*sin(t));
    face+=gold*(pin(length(hoop)-0.083,0.009)+pin(length(hoop),0.023));
    c=mix(face,c,smoothstep(-aa,aa,shape));
    c+=gold*pin(shape,0.007)*(0.61+0.71*band+0.47*pulse);
    return expose(q,c);
}
