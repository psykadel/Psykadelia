// Watch from the high seats. Twelve flights of stone divide the lower
// fan. The upper bank carries twice as many wedges. A voice from the
// orchestra climbs the tiers, with room for the echo at the cross aisle.
fn odeonFloor()->vec2f {
    return vec2f(0.21*cos(0.17*s.orbit.x+edition(189.)),0.043+0.047*s.pose.y);
}
fn odeonRise()->f32 {
    return 0.49+0.097*cos(0.23*s.orbit.x+edition(189.));
}
fn odeonFold(x:f32,z:f32,note:f32)->Fold {
    let a=1.73*x;
    let r=1.13+0.61*z-0.47*note;
    let p=vec2f(r*sin(a),-r*odeonRise()*cos(a));
    return Fold(odeonFloor()+p,0.61-0.29*z,6.31*x-2.71*z);
}
fn odeonOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let w=2.*u-1.;
    let a=w*1.71;
    let r=0.57+0.21*k+0.31*note+scatter;
    return odeonFloor()+vec2f(sin(a),-odeonRise()*cos(a))*r;
}

fn odeonChorus(v:vec2f,t:f32,aa:f32)->f32 {
    let sector=v.x*11.71+0.5;
    let id=floor(sector);
    let pose=2.31*t+0.71*id;
    let leader=select(0.,1.,abs(id)<0.5);
    let foot=vec2f((fract(sector)-0.5)/11.71,v.y+0.053-0.0063*sq(id)+0.031*leader);
    let sway=0.0081*cos(pose);
    let h=0.089+0.029*leader;
    let shoulder=vec2f(sway,h);
    let body=taperedStroke(foot,vec2f(0.),shoulder,0.019,0.009);
    let open=0.029*sin(pose)+0.013*s.lead.z;
    let first=taperedStroke(foot,shoulder,vec2f(-0.037,h+open),0.007,0.003);
    let other=taperedStroke(foot,shoulder,vec2f(0.037,h+0.043*leader-open),0.007,0.003);
    let head=length(foot-shoulder-vec2f(0.,0.017))-0.013;
    let mask=1.-smoothstep(-aa,aa,min(min(first,other),min(body,head)));
    return select(0.,mask,abs(id)<=3.);
}

@fragment fn odeon(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,184u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let aa=fieldPixel();
    let p=q.p-odeonFloor();
    let ink=vec3f(0.009,0.003,0.039);
    let lapis=vec3f(0.017,0.11,0.47);
    let dusk=vec3f(0.41,0.063,0.61);
    let lake=vec3f(0.013,0.39,0.53);
    let baked=vec3f(0.43,0.11,0.029);
    let flame=vec3f(1.53,0.43,0.093);
    let ivory=vec3f(1.51,1.17,0.71);
    let mist=vec3f(0.31,1.19,1.63);
    let x=p.x;
    let y=p.y;
    let side=tanh(x);
    let v=p/vec2f(1.,odeonRise());
    let radius=length(v);
    let angle=atan2(v.x,-v.y);
    let range=max(0.,radius-0.41);
    let tail=front(2u,vec4f(range*0.39),0.31,0.37,side);
    let pulse=front(0u,vec4f(0.49*range),0.23,0.51,side);
    let light=front(4u,vec4f(abs(x)*0.43),0.29,0.27,side);
    let clouds=weaveCloud(p*vec2f(2.31,11.71)-vec2f(0.13*t,0.));
    let horizon=pin(y-0.41,0.31);
    let disk=length(p-vec2f(0.53*cos(0.17*t),0.61+0.11*sin(0.29*t)));
    let crescent=max(disk-0.131,0.111-length(p-vec2f(0.53*cos(0.17*t)-0.057,0.647+0.11*sin(0.29*t))));
    var c=ink+lapis*sq(horizon)+dusk*sq(clouds)*horizon;
    c+=ivory*dust(p*17.,t)*0.71+flame*pin(disk,0.31)*clouds;
    c+=ivory*(1.-smoothstep(-aa,aa,crescent));
    for(var i=0;i<3;i++) {
        let n=f32(i);
        let u=vec2f(x*2.93+11.31*n+0.17*n*sin(0.31*t),1.93);
        let ridge=weaveCloud(u);
        let edge=y-0.21-0.49*ridge+0.093*n;
        let far=mix(dusk,lake,n*0.39);
        c=mix(ink+far*(0.43-0.13*n)*sq(0.43+ridge),c,smoothstep(-aa,aa,edge));
        c+=flame*pin(edge,0.019)*ridge*(0.39+light);
    }
    // Fluted stone stage building and breaks in the colonnade.
    let index=x*7.31+0.5;
    let id=floor(index);
    let u=fract(index)-0.5;
    let plinth=0.023*smoothstep(0.53,0.67,abs(x));
    let tier=y-0.147;
    let entablature=0.271-plinth;
    let col=max(abs(u)*0.137-0.023+0.013*tier,abs(tier-0.129)-0.129);
    let slab=max(abs(x)-1.17,abs(tier-entablature)-0.023);
    let cornice=max(abs(u)*0.137-0.043,abs(tier-0.237)-0.009);
    let steps=max(abs(x)-1.29,abs(tier)-0.031);
    let slope=tier-0.413+abs(x)*0.21;
    let gable=max(slope,0.273-tier);
    let architecture=min(gable,min(steps,min(slab,min(col,cornice))));
    let grain=weaveCloud(37.3*p);
    let reed=0.71+0.19*cos(61.31*u)-0.37*u;
    let note=height(127.*satur(abs(id)*0.117),0);
    let sun=0.11+0.53*note+0.21*light;
    let carved=pin(slope,0.007)+0.71*pin(slope+0.029,0.007);
    let stone=baked*reed*(0.17+grain)+flame*sun*pin(architecture,0.009)+ivory*carved*0.57;
    let wall=1.-smoothstep(-aa,aa,architecture);
    c=mix(c,stone,wall*(1.-smoothstep(1.13,1.17,abs(x))));
    let stage=0.49;
    let plaza=flame*(0.11+0.33*grain+0.19*pulse)+ivory*pin(radius,0.191)*(0.23+0.53*s.lead.z);
    let circle=pin(radius-0.39,0.013)+pin(radius-0.441,0.007);
    c=mix(plaza+ivory*circle*(0.23+light),c,smoothstep(stage-aa,stage+aa,radius));
    let dancers=odeonChorus(p,t,aa);
    let ring=pin(radius-0.31,0.029)*(0.21+s.lead.z+light);
    c+=mist*ring*0.37+flame*pin(radius,0.13)*pulse;
    c=mix(c,ink,dancers);
    // Map the two banks separately so the cross aisle has a real width.
    let aisle=range-0.93;
    let seats=34.1*(range-0.091*smoothstep(0.,0.091,aisle));
    let tierId=floor(seats);
    let track=fract(seats);
    let divisions=select(1.,2.,aisle>0.047);
    let sector=angle*(6.*divisions/1.73);
    let flight=abs(fract(sector+0.5)-0.5);
    let stair=1.-smoothstep(0.031,0.053,flight);
    let passage=1.-smoothstep(0.037,0.051,abs(aisle-0.047));
    let lamp=pin(flight-0.057,0.019)*sq(0.63+grain);
    let line=pin(track-0.19,0.091)*smoothstep(0.67,1.73,0.017/aa);
    let profile=0.13+0.71*smoothstep(0.11,0.47,track)*(1.-smoothstep(0.61,0.91,track));
    let singing=pitchLight(29.+floor(sector));
    let chant=phraseAt(max(0.,tierId)*1.71);
    let echo=satur(0.69*chant.y+0.23*singing+0.13*chant.w);
    let marble=mix(baked,lapis,0.43+0.37*cos(3.1*angle+0.31*t));
    let lamps=flame*lamp*(0.31+0.53*light+0.57*echo);
    let rowLight=mist*(pulse+0.51*tail+0.63*echo);
    let seating=marble*grain*(profile+0.31*stair)+lamps+rowLight*(0.11+line*0.57);
    let bank=mix(ink+seating,baked*grain+ivory*0.11,passage);
    let wallEdge=max(stage-radius,v.y-0.21*abs(v.x));
    c=mix(bank,c,smoothstep(-2.*aa,2.*aa,wallEdge));
    c+=flame*pin(wallEdge,0.017)*(0.37+0.39*tail)*grain;
    return expose(q,c);
}
