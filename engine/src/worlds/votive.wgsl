// A rack of votive lights. Look into the wick of the nearest flame.
// Keep a blue hollow at its base. The bright tip follows the moving
// air farther than the incandescent pool just above the wax.
fn votivePan()->f32 {
    return 0.31*sin(0.27*s.orbit.x+1.91*edition(184.))+0.071*s.poise.x;
}
fn votiveWick()->vec2f {
    return vec2f(votivePan(),-0.19+0.037*sin(0.71*s.orbit.x));
}
fn votiveFold(x:f32,z:f32,note:f32)->Fold {
    let u=x*1.67;
    let w=u-votivePan();
    let h=votiveWick().y-0.071-0.47*z+0.13*w*w+0.47*note;
    return Fold(vec2f(u,h),0.51-0.23*z,u*5.3+z);
}
fn votiveOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let x=(u-0.5)*2.91;
    let y=0.67-0.17*cos(3.71*x)+0.19*k+0.31*note+scatter;
    return vec2f(x,y);
}

fn votiveLights(p:vec2f,plane:f32,t:f32)->vec3f {
    let depth=1./(1.+0.61*plane);
    let pitch=0.61*depth;
    let travel=p.x-0.47*depth*votivePan();
    let x=travel/pitch+1.31*plane;
    let cell=floor(x);
    let id=seedAt(vec2f(cell,plane));
    let u=fract(x)-0.5;
    let y=(p.y-0.029*plane)/pitch-0.11*plane-0.79*id+0.11;
    let soft=0.039+0.053*plane;
    let live=height(127.*id,0);
    let pan=tanh(p.x);
    let roll=front(2u,vec4f(0.47*abs(p.x)),0.23,0.37,pan);
    let sway=sin(1.39*t+TAU*id+plane);
    let w=0.057*sway+0.053*pan;
    let d=length(vec2f(u-w,y-0.31));
    let radius=0.071+0.027*plane;
    let dot=1.-smoothstep(radius-0.51*soft,radius+0.71*soft,d);
    let rim=pin(d-radius,0.43*soft);
    let edge=1.-smoothstep(0.37,0.5,abs(u));
    let wick=max(abs(u)-0.19,y);
    let flame=vec3f(1.39,0.37,0.033);
    let blue=vec3f(0.079,0.19,0.91);
    let violet=vec3f(0.31,0.013,0.079);
    let heat=0.37+0.29*sway+0.41*live+0.53*roll;
    let colour=mix(flame,blue,0.69*sq(id));
    var c=colour*pin(d,0.27)*(0.19+0.21*heat);
    c+=flame*(dot+0.61*rim+0.19*pin(d,0.093))*heat;
    c+=violet*(1.-smoothstep(-soft,soft,wick))*pin(y,0.71);
    return c*edge*depth;
}

@fragment fn votive(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,179u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let aa=fieldPixel();
    let p=q.p-votiveWick();
    let night=vec3f(0.011,0.003,0.039);
    let grape=vec3f(0.17,0.011,0.31);
    let indigo=vec3f(0.031,0.071,0.87);
    let blue=vec3f(0.17,0.93,1.43);
    let rose=vec3f(0.61,0.031,0.057);
    let hot=vec3f(1.51,0.29,0.013);
    let sun=vec3f(1.67,1.07,0.13);
    let white=vec3f(1.71,1.53,0.93);
    let breath=sin(0.71*t+2.3*p.y);
    let flame=0.713+0.061*breath+0.11*s.lead.z;
    let h=p.y/flame;
    let air=0.11*sin(2.31*t-3.13*h)+0.053*sin(3.17*t-4.71*h);
    let flex=air+0.13*s.pose.x+0.037*sin(0.31*t);
    let x=p.x-flex*sq(satur(h));
    let smoke=weaveCloud(p*vec2f(9.11,3.17)-vec2f(0.,0.31*t));
    let haze=pin(x+0.11*breath,0.27)*pin(p.y-0.91,0.79);
    let temp=q.p+0.031*haze*vec2f(smoke,breath);
    var c=night+grape*sq(smoke)*0.31;
    for(var i=0;i<4;i++) {
        c+=votiveLights(temp,f32(i),t);
    }
    let kick=front(0u,vec4f(0.63*satur(h)),0.31,0.43,tanh(p.x));
    let treble=front(4u,vec4f(0.73*abs(p.x)),0.23,0.27,tanh(p.x));
    let note=height(127.*satur(h),0);
    let edge=abs(p.x)-0.247;
    let grain=weaveCloud(p*vec2f(71.,13.3));
    let lip=-0.097+0.031*sin(11.71*p.x)+0.013*grain;
    let wax=max(edge,p.y-lip);
    let cup=pin(p.y-lip,0.021);
    let melt=p.y-lip+0.29*pin(p.x+0.093,0.031)+0.11*pin(p.x-0.131,0.029);
    let run=pin(melt,0.013)+0.31*pin(melt-0.031,0.017);
    let light=pin(p.y+0.093,0.23)*(0.37+0.57*grain+0.51*kick);
    let candle=night+rose*light+hot*cup+sun*run*light*0.47;
    c=mix(candle,c,smoothstep(-aa,aa,wax))+hot*pin(wax,0.007)*light;
    let bottom=sqrt(satur(h+0.039));
    let width=0.31*bottom*max(0.,1.-h)*(0.79+0.093*smoke+0.13*kick);
    let d=max(abs(x)-width,max(-h-0.021,h-1.)*0.37);
    let blueZone=pin(h,0.17);
    let core=pin(h-0.13,0.19)*pin(x,0.043);
    let plume=mix(sun,blue,blueZone);
    let inside=mix(plume,white,smoothstep(0.13,0.43,h));
    let heat=0.61+0.37*note+0.31*kick;
    c+=hot*pin(d,0.13)*heat+indigo*pin(d,0.31)*smoke*0.21;
    c=mix(c,inside*heat,1.-smoothstep(-0.019,0.023,d));
    c+=plume*pin(d,0.013)*(0.47+treble);
    c=mix(c,indigo*0.43,core);
    let stem=taperedStroke(p,vec2f(0.,-0.103),vec2f(0.017,0.057),0.013,0.009);
    c=mix(night,c,smoothstep(-aa,aa,stem));
    c+=sun*pin(length(p-vec2f(0.017,0.057)),0.011)*(0.61+treble);
    c+=hot*dust(p*17.-vec2f(0.,0.71*t),t)*haze;
    return expose(q,c);
}
