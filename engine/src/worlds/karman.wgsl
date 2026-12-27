// A von Kármán street seen from orbit. Wind spills around an
// island, shedding alternating eddies. The two rows sit about
// 0.28 periods apart and are staggered by half a period.
fn karmanHeading()->f32 {
    let climb=1.-smoothstep(0.63,1.07,s.view.x/s.view.y);
    return -0.21+1.37*climb+0.23*sin(0.17*s.orbit.x+1.13*edition(231.))+0.079*s.pose.x;
}
fn karmanFold(x:f32,z:f32,note:f32)->Fold {
    let u=x*(1.73+0.39*z);
    let phase=TAU*(u/0.97-s.wheel.y*0.25);
    let crest=0.113*cos(phase+1.91*z);
    let p=vec2f(u,-0.63-0.61*z+crest+0.31*note);
    return Fold(turn(p,karmanHeading()),0.61-0.27*z,3.17*x+2.13*z);
}
fn karmanOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let x=1.71*(2.*u-1.);
    let y=0.641+0.14*sin(TAU*(x/0.97-0.25*s.wheel.y)+0.71*k);
    return turn(vec2f(x,y+0.137*k+0.29*note+scatter),karmanHeading());
}

// Backtrace through a pair of regularised vortices. Angular speed
// tends to a finite limit in the core and falls as 1/r² outside.
// Truncate before the nearest centre can change to the next one.
fn karmanBacktrace(p:vec2f,travel:f32,core:f32,power:f32)->vec2f {
    var point=p;
    for (var j=0;j<2;j++) {
        let side=1.-2.*f32(j);
        let lane=travel+0.5*f32(j);
        let x=round(point.x-lane)+lane;
        let distance=x-0.173;
        let growth=smoothstep(0.,0.83,distance);
        let delta=point-vec2f(x,side*0.14027);
        let r2=dot(delta,delta);
        let taper=1.-smoothstep(0.121,0.239,r2);
        let scaled=r2/sq(core);
        let rate=select((1.-exp(-scaled))/max(0.0001,scaled),1.,scaled<0.0001);
        let age=1.+0.39*min(3.,max(0.,distance));
        let spin=side*growth*taper*power*rate*age;
        point+=turn(delta,spin)-delta;
    }
    return point;
}

fn karmanIsland(p:vec2f,mist:f32,heat:f32,aa:f32,water:vec3f)->vec3f {
    let ocean=vec3f(0.003,0.131,0.271);
    let turquoise=vec3f(0.093,1.31,0.973);
    let basalt=vec3f(0.017,0.009,0.019);
    let ochre=vec3f(0.97,0.231,0.057);
    let sun=vec3f(1.79,0.79,0.271);
    let v=p*vec2f(0.91,1.17);
    let a=atan2(v.y,v.x);
    let d=length(v);
    let coast=weaveCloud(19.71*v+0.41*mist);
    let peak=weaveCloud(v*7.71);
    let r=d+0.091*(coast-0.5)-0.071*peak;
    let edge=r-0.19;
    let valley=pin(sin(17.*a+0.97*r+1.39*coast),0.391);
    let light=satur(0.47+0.53*sin(a-0.71)+0.39*(coast-0.5));
    let sulfur=pin(r-0.031,0.019);
    let shadow=pin(length(v-vec2f(0.113,-0.041)),0.23);
    let stone=basalt+ochre*coast*sq(light)*(1.-0.71*valley);
    let cone=stone+sun*(0.071+0.27*heat)*sulfur*peak;
    let beach=turquoise*(0.071+0.53*coast)*pin(edge,0.041);
    let surf=turquoise*sq(coast)*pin(edge-0.007,0.005);
    let deep=mix(water,ocean,0.61*shadow);
    return mix(cone,deep+beach+surf,smoothstep(-aa,aa,edge));
}

@fragment fn karman(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,226u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let aa=fieldPixel();
    let pan=tanh(q.p.x);
    let origin=vec2f(-0.907+0.093*cos(0.23*t),0.057*s.pose.y);
    let p=(turn(q.p,-karmanHeading())-origin)/0.97;
    let travel=s.wheel.y*0.25;
    let core=0.103+0.017*s.view.w+0.009*s.chord.y;
    let strength=5.71+1.19*s.rhythm.x+0.91*s.lead.z;
    let v=karmanBacktrace(p,travel,core,strength);
    let dist=length(p);
    let near=smoothstep(0.19,0.59,p.x);
    let side=tanh(4.37*v.y);
    let kick=front(0u,vec4f(0.29*abs(p.x)),0.31,0.39,pan);
    let clap=front(2u,vec4f(0.39*abs(v.y)),0.29,0.37,side);
    let hat=front(4u,vec4f(0.31*abs(v.x)),0.271,0.41,pan);
    let band=height(127.*(0.5+0.47*pan),0);
    let ink=vec3f(0.003,0.013,0.057);
    let blue=vec3f(0.009,0.13,0.53);
    let mint=vec3f(0.031,1.19,0.79);
    let orange=vec3f(1.53,0.31,0.037);
    let white=vec3f(1.31,1.49,1.57);
    let water=weaveCloud(1.71*p+0.029*t);
    let current=weaveCloud(5.71*p+2.19*water-vec2f(0.091*t,0.13));
    var c=ink+blue*sq(water)*(0.41+0.51*current);
    let opening=0.031*sin(11.*p.x-1.17*t)*near;
    let path=vec2f(v.x-0.41*t,v.y+opening);
    let fog=weaveCloud(path*vec2f(4.71,9.31));
    let cloud=weaveCloud(path*vec2f(13.71,37.1)+0.93*fog);
    let width=0.141+0.093*sq(fog);
    let mist=abs(path.y+0.113*(fog-0.5));
    let line=pin(mist-width,0.051+0.047*cloud);
    let smoke=pin(mist-width,0.237);
    let foam=pin(mist-width-0.031*cloud,0.019);
    let frontEdge=smoothstep(0.11,0.37,p.x+0.17*fog);
    let currentLight=0.51+0.71*clap+0.49*band+0.29*kick;
    let dye=mix(orange,mint,smoothstep(-0.13,0.13,v.y));
    let plume=dye*(0.17*smoke+line*currentLight+0.13*clap);
    let glint=white*foam*sq(cloud)*(0.31+0.71*hat);
    let lace=0.59+0.71*cloud-0.33*sq(fog);
    c+=(plume*lace+glint)*frontEdge;
    let edge=smoothstep(0.29,0.79,mist);
    let sky=weaveCloud(3.71*path+1.73*fog);
    let wake=pin(sky-0.69,0.079)*(0.47+0.71*hat);
    let bank=mix(blue,mint,0.13+0.31*current)*sky+white*0.29*wake;
    c+=edge*sq(fog)*bank;
    c+=white*dust(p*29.17,t)*0.17*current;
    if dist<0.57 {
        let island=karmanIsland(p,water,kick,aa,c);
        c=mix(island,c,smoothstep(0.439,0.57,dist));
    }
    return expose(q,c);
}
