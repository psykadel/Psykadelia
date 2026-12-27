// A side-pouring ladle above a runner of incandescent iron. Anchor the
// arc to the lip. As the ladle tips the pool moves across the mould and
// the spray below it follows a new family of ballistic paths.
fn foundryPivot()->vec2f {
    return vec2f(-0.773+0.071*sin(0.31*s.orbit.x),0.531+0.053*s.pose.y);
}
fn foundryTilt()->f32 {
    return -0.71-0.23*cos(0.47*s.orbit.x+1.31*edition(199.))-0.13*s.lead.z;
}
fn foundrySpout()->vec2f {
    return foundryPivot()+turn(vec2f(0.491,0.131),foundryTilt());
}
fn foundryPool()->vec2f {
    let p=foundrySpout();
    return vec2f(p.x+0.51*sqrt(0.53+p.y),-0.53);
}
fn foundryFold(x:f32,z:f32,note:f32)->Fold {
    let u=abs(x);
    let height=u*(1.-u)*(1.31+0.71*z);
    let p=foundryPool()+vec2f(1.47*x,height+0.47*note-0.39*z);
    return Fold(p,0.61-0.31*z,2.79*x-1.47*z);
}
fn foundryOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let x=(u-0.5)*3.91;
    let y=-0.73-0.13*k+0.11*note+scatter+0.071*x;
    return vec2f(x,y);
}

fn foundrySparks(v:vec2f,t:f32,aa:f32)->f32 {
    let side=sign(v.x);
    let x=abs(v.x);
    if x>1.53 || v.y>1.13 || v.y< -0.23 {return 0.;}
    var sparks=0.;
    for(var i=0;i<11;i++) {
        let n=f32(i);
        let id=seedAt(vec2f(n,side));
        let high=0.17+0.79*id;
        let longArc=0.19+1.31*fract(id*13.71);
        let u=x/longArc;
        let y=4.*high*u*(1.-u);
        let slope=4.*high*(1.-2.*u)/longArc;
        let d=(v.y-y)/sqrt(1.+slope*slope);
        let seed=fract(1.71*u-t*1.31/sqrt(high)+n*1.71);
        let head=pin(seed-0.71,0.019+aa);
        let embers=head+0.39*pin(seed-0.61,0.079);
        let edge=smoothstep(0.,0.057,u)*(1.-smoothstep(0.71,1.,u));
        sparks+=edge*pin(d,aa+0.0017)*embers;
    }
    return sparks;
}
@fragment fn foundry(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,194u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let aa=fieldPixel();
    let t=s.orbit.x;
    let pan=tanh(p.x);
    let spout=foundrySpout();
    let pool=foundryPool();
    let v=p-pool;
    let h=spout.y-p.y;
    let dt=sqrt(max(0.,h));
    let x=p.x-spout.x-0.51*dt;
    let r=length(v);
    let ink=vec3f(0.003,0.011,0.019);
    let steel=vec3f(0.031,0.093,0.19);
    let haze=vec3f(0.017,0.41,0.47);
    let rust=vec3f(0.37,0.017,0.003);
    let fire=vec3f(1.61,0.13,0.003);
    let hot=vec3f(1.73,0.61,0.039);
    let white=vec3f(1.73,1.47,0.79);
    let bass=front(0u,vec4f(0.53*r),0.29,0.43,pan);
    let clang=front(2u,vec4f(0.51*abs(v.x)),0.29,0.37,pan);
    let spark=front(4u,vec4f(0.61*abs(h)),0.31,0.29,pan);
    let voice=height(127.*satur(1.11*dt),0);
    let smoke=weaveCloud(vec2f(3.31*p.x,2.31*p.y-0.31*t));
    let heat=pin(x,0.29)*pin(h-0.31,0.57);
    let air=weaveCloud(vec2f(4.71*p.x,3.71*p.y-0.53*t)+1.37*smoke);
    let warp=p.x+0.071*heat*(air-0.5);
    let rib=pin(fract(warp*2.31)-0.5,0.053);
    let bars=pin(fract(1.37*p.y)-0.5,0.043);
    let brace=pin(fract(1.37*p.y+2.31*warp)-0.5,0.039);
    let bay=(1.-rib)*(1.-bars)*(1.-brace);
    let soot=weaveCloud(p*23.71);
    var c=ink+haze*bay*sq(smoke)*sq(air)+steel*sq(soot)*0.37;
    c+=rust*smoke*pin(v.y,0.63)*0.39;
    c+=hot*dust(p*11.71-vec2f(0.,0.31*t),t)*smoke;
    // A pair of chains and a circular trunnion carry the crucible.
    let axis=p-foundryPivot();
    let chain=abs(axis.x+0.17)-0.119;
    let link=vec2f(chain*1.71,(fract(9.71*axis.y)-0.5)*0.117);
    let cable=max(abs(length(link)-0.047)-0.011,-axis.y);
    c=mix(ink,c,smoothstep(-aa,aa,cable))+haze*pin(cable,0.007)*(0.27+soot);
    let vat=turn(axis,-foundryTilt());
    let belly=length(vec2f(vat.x,min(vat.y,0.)))-0.373;
    let body=max(vat.y-0.151,belly);
    let lip=taperedStroke(vat,vec2f(0.291,0.071),vec2f(0.491,0.13),0.077,0.013);
    let d=min(body,lip);
    let rim=pin(vat.y-0.117,0.023)+0.37*pin(vat.y+0.043,0.011);
    let pinR=length(axis);
    let metal=ink+steel*soot*sq(air)+rust*sq(soot)*(0.31+rim+spark);
    let bolt=length(vec2f((fract(11.31*vat.x)-0.5)/11.31,vat.y-0.079));
    let shell=metal+hot*pin(d,0.007)*(0.13+0.21*clang)+hot*pin(bolt,0.009)*soot;
    c=mix(shell,c,smoothstep(-aa,aa,d));
    c+=hot*pin(vat.y-0.139,0.011)*pin(vat.x-0.29,0.21);
    let lever=taperedStroke(axis,vec2f(0.),vec2f(-0.171,0.237),0.051,0.031);
    let pinFoot=max(abs(axis.x+0.17)-0.147,abs(axis.y-0.237)-0.029);
    let yoke=min(min(lever,pinFoot),pinR-0.111);
    let zinc=ink+steel*sq(soot)+rust*pin(pinR-0.079,0.009);
    c=mix(zinc,c,smoothstep(-aa,aa,yoke))+hot*pin(yoke,0.006)*(0.11+0.21*soot);
    c+=fire*pin(pinR-0.057,0.009)*(0.31+0.41*clang);
    let stream=weaveCloud(vec2f(29.31*x,9.71*(dt-1.11*t)));
    let width=0.071/(1.+dt)+0.019*stream+0.011*voice;
    let arc=max(abs(x)-width,max(-h,-v.y));
    let liquid=mix(hot,white,sq(stream+0.11))*(0.83+0.31*bass+0.47*voice);
    c+=fire*pin(arc,0.093)*sq(0.53+smoke);
    c=mix(liquid,c,smoothstep(-aa,aa,arc))+white*pin(arc,0.005)*(0.53+spark);
    let groove=0.071*v.x+0.057*sin(3.71*v.x);
    let flow=weaveCloud(vec2f(4.71*abs(v.x)-1.31*t,19.31*v.y));
    let channel=abs(v.y-groove)-0.063;
    let surface=hot*sq(flow+0.31)+fire*flow;
    let rail=ink+steel*soot+rust*sq(flow)*pin(v.y-groove,0.29);
    c=mix(rail,c,smoothstep(-0.23,0.031,v.y-groove));
    c=mix(surface,c,smoothstep(-aa,aa,channel));
    c+=white*pin(channel,0.009)*sq(flow)*(0.53+clang);
    c+=hot*pin(r,0.14)*(0.71+0.73*bass)+white*pin(r,0.057);
    c+=fire*heat*air*0.39;
    c+=white*foundrySparks(v,t,aa)*(0.73+0.57*bass+0.93*clang);
    c+=hot*dust(v*vec2f(9.31,21.31)-vec2f(0.,1.71*t),t)*pin(r,0.73)*(0.71+spark);
    return expose(q,c);
}
