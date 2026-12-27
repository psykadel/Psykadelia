// Two tramcars on one hauling rope. A return journey takes eight
// accent groups. Give each carrier a small lag as it leaves a tower.
fn alpenglowTrip()->f32 {
    return TAU*s.wheel.z/8.+2.39*edition(201.);
}
fn alpenglowCable(x:f32,near:f32)->f32 {
    return 0.537-0.29*near+(0.21+0.091*near)*x+0.071*x*x;
}
fn alpenglowFold(x:f32,z:f32,note:f32)->Fold {
    let u=1.93*x;
    let y=alpenglowCable(u,1.)+0.061+0.29*note+0.51*z;
    return Fold(vec2f(u,y),0.47-0.23*z,4.31*x-2.13*z);
}
fn alpenglowOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let x=3.71*(u-0.5);
    let y=alpenglowCable(x,0.)+0.17*k+0.13*note+scatter;
    return vec2f(x,y);
}
fn alpenglowCar(p:vec2f,near:f32,lit:f32,light:vec3f,aa:f32)->vec3f {
    let ink=vec3f(0.003,0.011,0.039);
    let metal=vec3f(0.013,0.13,0.29);
    let red=vec3f(0.79,0.031,0.013);
    let sun=vec3f(1.71,0.93,0.19);
    let pale=vec3f(1.61,1.31,0.81);
    let phase=alpenglowTrip()+PI*near;
    let x=1.071*cos(phase);
    let delta=p-vec2f(x,alpenglowCable(x,near));
    let slope=0.21+0.091*near+0.142*x;
    let run=atan(slope);
    let size=0.67+0.43*near;
    let swing=0.057*cos(phase-0.47)+0.043*sin(phase*4.);
    let v=turn(delta,-swing)/size;
    let seat=v+vec2f(0.,0.297);
    let roof=abs(seat.y-0.109)-0.017;
    let low=abs(seat.y+0.103)-0.013;
    let wide=abs(seat.x)-0.191;
    let edge=-roundJoin(-wide,0.109-abs(seat.y),0.081);
    let beam=max(wide-0.017,min(roof,low));
    let stem=taperedStroke(v,vec2f(0.),vec2f(0.,-0.181),0.013,0.011);
    let hanger=taperedStroke(vec2f(abs(v.x),v.y),vec2f(0.,-0.079),vec2f(0.107,-0.181),0.011,0.005);
    let truck=turn(delta,-run)/size;
    let wheels=length(vec2f(abs(truck.x)-0.047,truck.y))-0.021;
    let axle=max(abs(truck.x)-0.071,abs(truck.y)-0.011);
    let cord=abs(p.y-alpenglowCable(p.x,near))-0.003*size;
    let frame=min(cord,min(min(wheels,axle),min(min(stem,hanger),beam)));
    let glass=max(abs(seat.y-0.021)-0.057,abs(seat.x)-0.177);
    let cabin=seat.x*11.41;
    let line=abs(fract(cabin)-0.5);
    let id=seedAt(vec2f(floor(cabin),near));
    let rider=seat-vec2f((floor(cabin)+0.5)/11.41,-0.021);
    let lean=0.011*sin(1.71*s.orbit.x+47.*id);
    let neck=vec2f(lean,0.043+0.031*id);
    let head=length(rider-neck)-0.017;
    let coat=taperedStroke(rider,vec2f(0.,-0.011),neck-vec2f(0.,0.029),0.021,0.016);
    let passenger=select(min(head,coat),1.,id<0.13);
    let shade=0.31+0.37*near+0.19*sin(13.31*seat.x);
    let paint=mix(metal,red,near)*shade;
    let pane=mix(sun,pale,id)*(0.47+lit)*smoothstep(-aa,aa,passenger);
    let window=mix(pane,ink,smoothstep(0.39,0.47,line));
    let belt=pin(seat.y+0.067,0.007);
    let cabinPaint=mix(window,paint,smoothstep(-aa,aa,glass))+sun*belt*lit;
    var c=mix(cabinPaint,light,smoothstep(-aa,aa,edge));
    c=mix(ink,c,smoothstep(-aa,aa,frame));
    c+=pale*pin(wheels,0.003)*lit;
    return c+sun*pin(glass,0.047)*(0.13+0.21*lit);
}

@fragment fn alpenglow(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,196u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let aa=fieldPixel();
    let p=q.p;
    let pan=tanh(p.x);
    let ink=vec3f(0.009,0.007,0.039);
    let deep=vec3f(0.031,0.031,0.19);
    let indigo=vec3f(0.13,0.071,0.49);
    let lilac=vec3f(0.57,0.31,0.91);
    let rose=vec3f(1.19,0.17,0.19);
    let copper=vec3f(1.49,0.57,0.19);
    let ivory=vec3f(1.51,1.17,0.91);
    let near=0.73*cos(alpenglowTrip());
    let body=front(0u,vec4f(0.51*abs(p.x)),0.31,0.43,pan);
    let glow=front(4u,vec4f(0.47*abs(p.y)),0.23,0.29,pan);
    let snare=front(2u,vec4f(0.39*abs(p.x-near)),0.29,0.33,pan);
    let note=height(127.*satur(0.51+0.31*p.x),0);
    let cloud=weaveCloud(p*vec2f(2.71,13.71)-vec2f(0.17*t,0.));
    let spectrum=pin(p.x+0.71,0.63);
    let sky=mix(indigo,rose,pin(p.y-0.39,0.47));
    var c=deep+sky*sq(0.39+cloud)+copper*spectrum*cloud;
    c+=ivory*dust(11.37*p,t)*(0.41+glow);
    let drift=0.21*sin(0.11*t+edition(201.));
    for(var i=0;i<5;i++) {
        let n=f32(i);
        let x=p.x+(0.29+n*0.43)*drift;
        let span=0.91+0.37*n;
        let u=x/span+n*1.73;
        let id=seedAt(vec2f(floor(u),n));
        let w=(fract(u)-0.5)*span;
        let ridge=weaveCloud(vec2f(7.31*x,n*3.71));
        let crags=weaveCloud(vec2f(31.71*x,n*2.71));
        // Each ridge ends in the same pass as its neighbour, even when
        // the higher peak lies outside the screen.
        let adjacent=seedAt(vec2f(floor(u)+sign(w),n));
        let bank=1.-smoothstep(0.29,0.5,abs(fract(u)-0.5));
        let summit=0.41+0.41*mix(0.5*(id+adjacent),id,bank)-0.223*n;
        let top=summit-(0.79-0.077*n)*abs(w)+0.33*(ridge-0.5)+0.081*(crags-0.5);
        let fog=pin(p.y-top,0.13);
        let edge=p.y-top;
        let height=max(0.,summit-p.y);
        let index=w+0.29*height+0.47*height*(ridge-0.5);
        let facet=weaveCloud(vec2f(index*9.3,1.93*height));
        let sun=1.-smoothstep(-0.023,0.011,index+0.17*sq(height)+0.17*(facet-0.5));
        let snow=1.-smoothstep(0.17,0.37,height+0.61*(facet-0.5));
        let light=mix(rose,ivory,snow)*sq(0.41+0.71*facet);
        let dark=mix(deep,lilac,snow*facet);
        let local=mix(dark,light,sun)*(1.-0.179*n);
        let valley=ink+mix(deep*(0.27+cloud),local,bank);
        let mask=1.-smoothstep(-aa,aa,edge);
        let haze=0.47*sq(1.-0.25*n)*cloud*pin(p.y,0.31);
        c=mix(c,valley+rose*haze,mask);
        c+=ivory*bank*pin(edge,0.007)*snow*(0.13+0.23*note+0.31*glow);
        c+=copper*bank*fog*sq(cloud)*sun*0.13;
    }
    let lowMist=weaveCloud(p*vec2f(1.31,13.71)+vec2f(0.17*t,0.));
    c+=lilac*sq(lowMist)*pin(p.y+0.677,0.179)*(0.47+0.37*body);
    c=alpenglowCar(p,0.,0.41*glow+0.37*note,c,aa);
    c=alpenglowCar(p,1.,0.47*snare+0.37*body,c,aa);
    for(var i=0;i<3;i++) {
        let n=f32(i);
        let u=(p.x+drift*(1.73+n))*7.31+n*2.;
        let id=seedAt(vec2f(floor(u),n));
        let x=abs(fract(u)-0.5);
        let top=-0.91-0.21*n+0.37*id+0.19*abs((floor(u)+0.5-n*2.)/7.31);
        let h=top-p.y;
        let width=0.41*satur(h*2.71)*(0.47+0.53*fract(h*11.71));
        let tip=min(max((x-width)*0.137,-h),p.y+0.93+0.17*n-0.13*abs(p.x));
        let forest=mix(deep,ink,0.31+0.31*n);
        c=mix(forest,c,smoothstep(-aa,aa,tip));
        c+=lilac*pin(tip,0.005)*(0.031+0.091*body);
    }
    c+=ivory*dust(p*7.71+vec2f(-0.31*t,0.57*t),t)*(0.41+glow);
    return expose(q,c);
}
