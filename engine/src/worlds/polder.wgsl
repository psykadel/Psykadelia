// The low horizon at Kinderdijk. Each lattice sail clears the ground
// by a narrow margin. The surface of the canal carries the two stereo
// waves away in the broken reflection of the sails.
fn polderWater(x:f32)->f32 {
    return -0.291+0.021*s.pose.y+0.037*x;
}
fn polderFold(x:f32,z:f32,note:f32)->Fold {
    let u=1.87*x*(1.+0.39*z);
    let wave=0.069*z*sin(7.19*u-0.71*s.orbit.x);
    let y=polderWater(u)+wave-0.81*z+0.37*note;
    return Fold(vec2f(u,y),0.41+0.37*z,1.71*x+2.51*z);
}
fn polderOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let angle=TAU*u+TAU*s.wheel.y/12.;
    let r=0.57+0.17*k+0.29*note+scatter;
    return vec2f(-0.529,polderWater(-0.529)+0.607)+r*vec2f(cos(angle),sin(angle));
}

fn polderMill(pos:vec2f,id:f32,aa:f32,light:f32,sky:vec3f)->vec3f {
    let night=vec3f(0.003,0.004,0.013);
    let blue=vec3f(0.033,0.049,0.137);
    let red=vec3f(0.391,0.059,0.017);
    let gold=vec3f(1.71,0.781,0.133);
    let pale=vec3f(1.57,1.33,1.11);
    let t=s.orbit.x;
    let x=abs(pos.x);
    let y=pos.y;
    let wall=x-(0.19-0.067*y);
    let bonnet=max(0.981-y,max(x-0.149,y+0.61*x-1.173));
    let tower=min(bonnet,max(wall,y-0.987));
    let edge=min(tower,max(abs(y-0.979)-0.013,x-0.181));
    let mullion=min(abs(pos.x+0.029),abs(y-0.73));
    let window=max(abs(pos.x+0.029)-0.031,abs(y-0.73)-0.053);
    let door=max(abs(pos.x-0.037)-0.044,y-0.159-0.41*sqrt(max(0.,0.0019-sq(pos.x-0.037))));
    let timber=0.21+0.71*weaveCloud(pos*vec2f(17.,61.));
    let lightSide=0.5+0.47*sin(pos.x*11.);
    let key=height(23.+21.*id,0);
    let lit=pin(window,0.021)+smoothstep(-aa,aa,mullion-0.003)*(1.-smoothstep(-aa,aa,window));
    let amber=gold*(0.43+0.71*light+0.57*key);
    let brick=night+(red*0.19+blue*0.27)*lightSide*timber;
    let body=brick+amber*(lit+0.53*pin(door,0.009));
    var c=mix(body,sky,smoothstep(-aa,aa,edge));
    c+=gold*pin(edge,0.009)*(0.11+0.17*light)*lightSide;
    let clock=TAU*s.wheel.y*(32.-id)/384.+id*1.031+1.57*edition(210.);
    let v=turn(pos-vec2f(0.,1.),-clock);
    // Rotate into the nearest quadrant. All four sails are on the
    // trailing side of their stock, with a different amount of canvas.
    let vertical=abs(v.y)>abs(v.x);
    let along=max(abs(v.x),abs(v.y));
    let pitch=select(v.y*sign(v.x),-v.x*sign(v.y),vertical);
    let radius=length(v);
    let bar=max(abs(pitch)-0.019,along-0.947);
    let box=max(abs(pitch+0.081)-0.099,abs(along-0.59)-0.35);
    let g=vec2f(pitch*17.2,along*19.31);
    let gap=abs(fract(g)-0.5);
    let rung=min(gap.x,gap.y);
    let slat=1.-smoothstep(0.083,0.153+aa*8.,rung);
    let cloth=smoothstep(0.29,0.31,along)*smoothstep(-0.137+id*0.021,-0.119+id*0.021,pitch);
    let glint=pin(pitch+0.11,0.079)*sq(timber);
    let silk=(blue+red*0.59)*(0.17+0.69*glint)+amber*(0.13*key+0.17*light)*glint;
    let cut=1.-smoothstep(-aa,aa,box);
    c=mix(c,mix(silk,night,slat),cut*max(slat,cloth));
    let frame=min(min(bar,radius-0.073),abs(box)-0.007);
    let shaft=night+blue*pin(radius,0.091)+pale*pin(radius-0.047,0.007)*0.41;
    c=mix(shaft,c,smoothstep(-aa,aa,frame));
    c+=amber*pin(box,0.005)*(0.13+0.23*glint);
    return c;
}

// A few reed heads close to the eye move together in a gust. Keep
// their stems in silhouette, with the sun just catching the down.
fn polderReeds(p:vec2f,t:f32,aa:f32,high:f32,back:vec3f)->vec3f {
    let ink=vec3f(0.003,0.004,0.013);
    let rust=vec3f(0.217,0.041,0.009);
    let light=vec3f(1.39,0.57,0.19);
    let side=sign(p.x);
    let v=vec2f(abs(p.x),p.y);
    var c=back;
    for(var i=0;i<6;i++) {
        let j=f32(i);
        let id=seedAt(vec2f(j+0.39,side));
        let root=1.09+j*0.13+0.11*id;
        let wave=0.171*side*sin(1.13*t-1.73*root*side+0.37*id);
        let h=-0.991+0.379*id+0.093*side;
        let y=v.y-h;
        let x=v.x-root+(0.191+wave+0.13*id)*sq(v.y+1.51);
        let stalk=max(abs(x)-0.004,y-0.043);
        let head=length(vec2f(x,max(0.,abs(y)-0.071)))-0.021;
        let blade=abs(x-0.173*y)-0.017*smoothstep(0.071,0.29,-y);
        let reed=min(min(stalk,head),max(blade,y+0.093));
        let fibre=noise2(vec2f(37.*x,97.*y));
        let rim=pin(head,0.009+aa);
        let fuzz=light*fibre*rim*(0.19+0.31*high);
        let inside=ink+rust*fibre*pin(head,0.011);
        c=mix(inside,c,smoothstep(-aa,aa,reed))+fuzz;
    }
    return c;
}

@fragment fn polder(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,205u);
    if q.gain<=0. {return vec4f(0.);}
    let aa=fieldPixel();
    let t=s.orbit.x;
    let p=q.p;
    let h=p.y-polderWater(p.x);
    let shore=abs(h);
    let night=vec3f(0.007,0.009,0.051);
    let blue=vec3f(0.027,0.21,0.59);
    let lilac=vec3f(0.391,0.073,0.43);
    let rose=vec3f(0.79,0.101,0.141);
    let gold=vec3f(1.73,0.61,0.091);
    let white=vec3f(1.79,1.51,1.31);
    let pan=tanh(p.x);
    let hit=front(0u,vec4f(0.57*abs(p.x+0.39)),0.29,0.419,pan);
    let clap=front(2u,vec4f(0.71*shore),0.29,0.337,pan);
    let wash=front(4u,vec4f(0.41*abs(0.39-p.x)),0.23,0.291,pan);
    let u=clamp(0.5+0.23*p.x,0.,0.9999);
    let wave=u*255.;
    let j=u32(wave);
    let stereo=mix(bands.waveform[j],bands.waveform[j+1u],fract(wave));
    let flow=weaveCloud(vec2f(9.31*p.x,119.*h)+vec2f(t,-1.51*t))-0.5;
    let skew=flow*vec2f(0.17,0.093)+(0.023+0.11*hit)*stereo.xy;
    let surface=smoothstep(0.,0.271,-h);
    let v=vec2f(p.x,shore)+skew*surface;
    let haze=weaveCloud(v*vec2f(1.71,6.51)-vec2f(0.093*t,0.17));
    let clouds=weaveCloud(v*vec2f(3.73,17.81)-vec2f(0.21*t,haze));
    let sunset=pin(v.y-0.137,0.33+0.19*haze);
    var c=night+blue*sq(haze)*0.31+lilac*sq(clouds)*haze;
    c+=mix(rose,gold*0.79,pin(v.y-0.071,0.171))*sunset*(0.27+sq(clouds)+0.29*clap);
    let sun=v-vec2f(0.39+0.091*cos(0.23*t),0.69+0.11*sin(0.17*t));
    let disk=length(sun);
    let r=0.253+0.017*s.lead.z;
    let rim=pin(disk-r,0.009);
    let land=weaveCloud(sun*14.91+vec2f(t*0.089,0.));
    let mirror=mix(rose,white,land)*(0.27+0.31*haze+0.37*hit);
    c+=rose*pin(disk,0.39)*(0.67+wash);
    c=mix(mirror,c,smoothstep(r-aa,r+aa,disk));
    c+=gold*(rim+0.37*pin(disk-r-0.091,0.004))*(0.43+0.47*wash);
    c+=white*dust(23.*v,t)*(0.41+wash);
    let gust=noise2(vec2f(11.*v.x+7.31,0.13*t));
    let trees=0.037+0.093*sq(gust)+0.029*noise2(vec2f(63.*v.x,0.47*t));
    c=mix(night+0.13*lilac,c,smoothstep(-aa,aa,v.y-trees));
    for(var i=3;i>=0;i--) {
        let f=f32(i);
        let size=0.607/(1.+0.91*f);
        let center=-0.529+2.231*f/(1.+0.91*f);
        let local=(v-vec2f(center,0.017))/size;
        if abs(local.x)<0.99 && local.y<1.99 {
            c=polderMill(local,f,aa/size,hit+wash,c);
        }
    }
    let edge=0.041+0.043*gust+0.009*noise2(vec2f(p.x*173.-0.23*t,0.91*t));
    c=mix(night*0.37,c,smoothstep(-aa,aa,shore-edge));
    let glitter=pin(flow-0.147,0.027)*pin(p.x-0.391,0.073+0.31*shore);
    let canal=c*(0.49+flow)+blue*sq(flow)*0.27+gold*glitter*(0.23+wash+clap);
    c=mix(c,canal,surface);
    c+=gold*pin(h,0.003)*(0.091+clap)*(0.71+flow);
    if p.y< -0.361 && abs(p.x)>0.473 {
        c=polderReeds(p,t,1.43*aa,wash,c);
    }
    return expose(q,c);
}
