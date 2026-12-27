// A suspended city and its broken reflection. The two towers hold the
// spectrum by the ends. The highest notes run along the hanger cables.
fn skybridgeSpan()->f32 {
    return 0.77+0.071*sin(0.27*s.orbit.x)+0.051*s.poise.z;
}
fn skybridgeRoad(x:f32)->f32 {
    return -0.21-0.037*x*x+0.019*s.pose.y;
}
fn skybridgeCable(x:f32)->f32 {
    let v=abs(x)/skybridgeSpan();
    let arch=max(0.,1.-abs(v-1.));
    return skybridgeRoad(x)+0.093+(0.59+0.051*s.lead.z)*sq(arch);
}
fn skybridgeFold(x:f32,z:f32,note:f32)->Fold {
    let u=skybridgeSpan()*x*(1.+0.47*z);
    let y=skybridgeCable(u)+0.37*z+0.73*note;
    return Fold(vec2f(u,y),0.53-0.21*z,4.31*x+2.71*z);
}
fn skybridgeOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    let x=1.97*cos(a);
    let y=skybridgeRoad(x)+(0.073+0.079*k+0.19*note+scatter)*sin(a);
    return vec2f(x,y);
}

fn skybridgeCity(p:vec2f,layer:f32,base:vec3f,aa:f32)->vec3f {
    let count=8.-1.71*layer;
    let x=p.x*count+layer*71.+0.31*sin(0.27*s.orbit.x+2.47*edition(157.));
    let key=seedAt(vec2f(floor(x),layer));
    let u=abs(fract(x)-0.5);
    let top=0.027+0.69*sq(key)-0.23*layer;
    let w=0.31+0.17*key;
    let d=max((u-w)/count,p.y-top);
    let spire=max(u/count-0.003,p.y-top-0.13*key);
    let mask=1.-smoothstep(-aa,aa,min(d,spire));
    let cyan=vec3f(0.019,0.57,1.13);
    let vermilion=vec3f(1.31,0.083,0.017);
    let pane=vec2f(x*7.,39.*p.y+key);
    let id=seedAt(floor(pane));
    let light=mix(cyan,vermilion,sq(key));
    let power=height(127.*key,0);
    let g=abs(fract(pane)-0.5);
    let gate=1.-smoothstep(0.19-aa*23.,0.31+aa*23.,max(g.x,g.y));
    let lit=gate*smoothstep(0.53,0.93,id)*(0.21+key+power);
    let shade=vec3f(0.009,0.011,0.061)*(3.-layer);
    let face=shade+light*lit*(1.-smoothstep(-0.027,0.,d));
    let tint=mix(base,face,0.47+layer*0.23);
    var result=mix(base,tint,mask);
    let tip=vec2f(u/count,p.y-top-0.13*key);
    result+=vermilion*pin(length(tip),0.009)*key*key;
    return result;
}
@fragment fn skybridge(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,152u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let h=q.p.y+0.49;
    let aa=fieldPixel();
    let v=vec2f(q.p.x*7.71,93.*h);
    let wave=weaveCloud(v+vec2f(-0.47,0.71)*t)-0.5;
    let surf=smoothstep(0.,0.17,-h);
    let wet=wave*surf;
    let p=vec2f(q.p.x+0.23*wet,abs(h)-0.49+0.49*wet);
    let rose=vec3f(1.19,0.041,0.21);
    let ink=vec3f(0.011,0.007,0.051);
    let ice=vec3f(0.041,0.83,1.31);
    let gold=vec3f(1.43,0.69,0.11);
    let sun=p-vec2f(-0.41+0.17*sin(0.19*t+2.13*edition(157.)),0.29);
    let mist=weaveCloud(p*vec2f(2.7,13.)+vec2f(0.19*t,0.));
    let r=length(sun);
    var c=ink+rose*pin(p.y-0.13,0.31)*(0.37+sq(mist));
    c+=mix(rose,gold,0.5+0.49*sin(5.71*sun.y))*(1.-smoothstep(0.43,0.43+aa,r));
    c+=gold*(0.31*pin(r,0.57)+pin(r-0.47,0.007));
    c+=ice*dust(p*19.,t)*1.71;
    c=skybridgeCity(p,0.,c,aa);
    c=skybridgeCity(p,1.,c,aa);
    c=skybridgeCity(p,2.,c,aa);
    let x=abs(p.x);
    let road=p.y-skybridgeRoad(x);
    let cable=p.y-skybridgeCable(x);
    let u=x/skybridgeSpan();
    let pillar=abs(x-skybridgeSpan())-0.039+0.017*road;
    let tower=max(pillar,road-0.91);
    let girder=abs(road)-0.027;
    let line=abs(fract(17.*u+0.5)-0.5)/23.;
    let hanger=max(line-0.002,max(cable,-road));
    let d=min(min(girder,tower),min(hanger,abs(cable)-0.009));
    let rush=front(4u,abs(vec4f(0.53*x)-s.glint),0.21,0.23,0.);
    let shine=height(127.*satur(0.57*x),0);
    c=mix(ink,c,smoothstep(-aa,aa,d));
    let bead=pin(line,0.007)*pin(cable,0.013);
    let rim=pin(tower,0.004)+pin(cable,0.005);
    c+=ice*(bead*(0.71+1.73*shine+1.11*rush)+rim*(0.29+0.19*rush));
    let train=fract(0.37*p.x+0.41*t);
    let ribbon=pin(road-0.027,0.009);
    c+=gold*ribbon*(0.49+2.13*pin(train-0.51,0.057));
    c+=rose*pin(road+0.023,0.011)*(0.49+1.31*sq(cos(7.37*p.x-3.1*t)));
    c*=mix(1.,0.51+0.93*wave,surf);
    c+=gold*surf*pow(satur(0.5+wave),7.)*(0.57+shine);
    return expose(q,c);
}
