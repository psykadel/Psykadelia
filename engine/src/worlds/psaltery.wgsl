// Twenty-four courses of three strings, after the trapezoidal qanun.
// Each pair of bridges has its own speaking length, with the lower
// notes strung across the wide end. A pluck leaves both bridges fixed.
fn psalteryTilt()->f32 {
    return -0.23+0.19*sin(0.23*s.orbit.x+1.91*edition(181.))+0.071*s.poise.x;
}
fn psalteryBridge(y:f32)->f32 {
    return -0.87+0.81*y+0.11*sin(3.71*y);
}
fn psalteryFold(x:f32,z:f32,note:f32)->Fold {
    let y=0.91*x+0.13*z;
    let w=psalteryBridge(y)+0.41*note-0.81*z;
    return Fold(turn(vec2f(w,y),psalteryTilt()),0.57-0.23*z,5.31*x-0.71*z);
}
fn psalteryOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let y=1.71*(u-0.5);
    let x=1.07+0.19*k+0.21*note+scatter;
    return turn(vec2f(x,y),psalteryTilt());
}
fn psalteryRose(p:vec2f,radius:f32,live:f32)->vec3f {
    let q=p/radius;
    let r=length(q);
    if r>1.21 {return vec3f(0.);}
    let angle=atan2(q.y,q.x);
    let cuts=0.71+0.23*cos(9.*angle);
    let rosette=pin(r-cuts,0.037)+pin(r-0.31*cuts,0.027);
    let trim=pin(r-1.,0.021)+0.37*pin(r-1.11,0.031);
    let lace=pin(sin(17.*r-0.71*cos(13.*angle)),0.19)*pin(r-0.53,0.27);
    let spin=0.53+0.41*cos(3.*angle+0.41*s.orbit.x);
    let shell=vec3f(0.11,1.13,0.91)*sq(spin)+vec3f(1.27,0.79,0.27);
    return shell*(trim+rosette+0.51*lace)*(0.19+live);
}
@fragment fn psaltery(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,176u);
    if q.gain<=0. {return vec4f(0.);}
    let p=turn(q.p,-psalteryTilt());
    let aa=fieldPixel();
    let t=s.orbit.x;
    let ink=vec3f(0.019,0.007,0.029);
    let ebony=vec3f(0.137,0.019,0.043);
    let rosewood=vec3f(0.61,0.093,0.027);
    let honey=vec3f(1.37,0.61,0.079);
    let nacre=vec3f(1.39,1.19,0.81);
    let mint=vec3f(0.11,1.37,1.31);
    let jade=vec3f(0.011,0.33,0.39);
    let x=p.x;
    let y=p.y;
    let wood=weaveCloud(p*vec2f(1.71,11.3));
    let grain=weaveCloud(p*vec2f(7.31,113.)+wood);
    let edge=max(abs(y)-0.879,max(x-1.27,psalteryBridge(y)-0.19-x));
    let hi=front(4u,vec4f(0.47*abs(y)),0.19,0.29,tanh(x));
    let beat=front(0u,vec4f(0.37*abs(x)),0.23,0.43,tanh(x));
    let key=pin(x-0.53*cos(0.37*t),0.39);
    let shine=0.23+0.37*key+0.19*grain;
    let curl=pin(sin(29.*y-6.73*wood+2.71*x),0.23);
    var c=ink+jade*sq(wood)*(0.31+0.39*curl);
    let bowl=mix(ebony,rosewood,sq(0.37*grain+0.61*wood));
    c=mix(bowl*(0.47+0.71*shine),c,smoothstep(-aa,aa,edge));
    c+=honey*(pin(edge,0.013)+pin(edge+0.041,0.004))*shine;
    c+=psalteryRose(p-vec2f(0.371,0.247),0.31,0.13+beat);
    c+=psalteryRose(p-vec2f(-0.21,-0.29),0.39,0.17+hi);
    c+=psalteryRose(p-vec2f(0.671,-0.461),0.17,s.lead.z);
    let rail=min(abs(x-1.057),abs(x-psalteryBridge(y)));
    let bridge=ebony+rosewood*grain+honey*pin(rail-0.039,0.011)*shine;
    if abs(y)<0.81 {
        c=mix(bridge,c,smoothstep(0.037,0.061,rail));
    }
    let course=y*15.+11.5;
    let row=round(course);
    if row<0. || row>=24. {return expose(q,c);}
    let h=(row-11.5)/15.;
    let left=psalteryBridge(h);
    let atBridge=min(x-left,1.057-x);
    let u=satur((x-left)/(1.057-left));
    let pitch=39.+round(12.*row/7.);
    let bin=(pitch-23.623683)*(128./109.62851)-0.5;
    let live=height(bin,0);
    let detail=sampleDetail(bin,0);
    let tone=pitchLight(pitch);
    let strength=satur(0.71*live+0.47*tone+0.41*detail.z);
    let mass=0.53+0.47*sin(5.17*row+1.31*t);
    let phase=t*(5.71+0.31*row);
    let deflect=sin(PI*u)*sin(phase)+0.39*sin(TAU*u)*cos(2.*phase);
    let swing=0.007*strength*deflect;
    let dy=y-h-swing;
    let span=max(abs(dy)-0.021,-atBridge-0.073);
    let gut=min(abs(dy),abs(abs(dy)-0.013));
    let line=gardenPin(gut,0.0011+0.0009*strength,0.47*aa);
    let pegs=length(vec2f(atBridge+0.073+0.41*dy,dy));
    let pad=pin(pegs-0.019,0.004);
    let tint=mix(honey,nacre,mass);
    let pluck=0.31+0.67*strength+0.31*hi;
    let pan=0.5+0.5*(2.*detail.x-1.)*(2.*u-1.);
    let voice=mix(tint,mint,satur(strength*pan+0.13*beat));
    c+=tint*pad*shine+mint*pin(pegs,0.009)*strength;
    c+=voice*line*pluck*(1.-smoothstep(-aa,aa,span));
    c+=voice*pin(y-h,0.021)*sq(strength)*sin(PI*u)*0.31;
    return expose(q,c);
}
