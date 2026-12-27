// From the tip of a blade of grass. The compound eyes turn together
// above two separately hinged raptorial legs. A transient on one side
// unfolds the tibia of the nearer arm, then the femur draws it back.
fn mantisSway()->f32 {
    return 0.137*sin(0.43*s.orbit.x+1.71*edition(206.))+0.079*s.pose.x;
}
fn mantisFold(x:f32,z:f32,note:f32)->Fold {
    let u=abs(x);
    let span=1.53+0.47*z;
    let h=-0.81+0.41*u+0.19*cos(11.71*x)-0.47*z+0.31*note;
    let p=turn(vec2f(x*span,h),mantisSway());
    return Fold(p,0.53-0.29*z,4.37*x+1.91*z);
}
fn mantisOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let x=2.*u-1.;
    let y=0.73+0.17*cos(3.91*x)+0.17*k+0.13*note+scatter;
    return turn(vec2f(1.31*x,y),mantisSway());
}

fn mantisEye(p:vec2f,aa:f32,t:f32,glint:f32)->vec3f {
    // Each facet facing the viewer looks dark through its own aperture.
    let ink=vec3f(0.007,0.009,0.031);
    let blue=vec3f(0.019,0.241,0.83);
    let jade=vec3f(0.013,0.93,0.57);
    let lemon=vec3f(1.47,1.07,0.057);
    let pearl=vec3f(1.57,1.61,1.41);
    let v=p/vec2f(0.117,0.151);
    let z=sqrt(satur(1.-dot(v,v)));
    let proj=v*19.31/(1.+z);
    let lattice=vec2f(proj.x+0.5*floor(1.13*proj.y),proj.y*1.13);
    let cell=fract(lattice)-0.5;
    let id=seedAt(floor(lattice));
    let fac=pin(length(cell),0.31);
    let look=vec2f(-0.31+0.29*cos(0.71*t)+0.21*s.pose.x,0.11+0.31*s.poise.y);
    let radius=length(v-look);
    let pupil=1.-smoothstep(0.237,0.371,radius+0.071*id);
    let arc=pin(v.x+0.57*v.y+0.39,0.119);
    let iris=mix(blue,mix(jade,lemon,id),0.43+0.49*fac);
    let groove=0.29+0.51*fac+0.31*id;
    let filterWidth=smoothstep(0.003,0.013,aa);
    let hue=iris*mix(groove,0.63,filterWidth)*(0.19+0.61*z);
    var c=mix(hue,ink,pupil);
    c+=lemon*pin(radius-0.37,0.039)*(0.17+glint)*id;
    c+=pearl*(arc*0.21+pin(length(v-vec2f(-0.31,0.53)),0.091))*(0.61+glint);
    return c;
}
fn mantisLeg(p:vec2f,side:f32,t:f32,aa:f32,stem:vec3f)->vec3f {
    let ink=vec3f(0.007,0.019,0.039);
    let malachite=vec3f(0.011,0.191,0.071);
    let lime=vec3f(0.47,0.87,0.017);
    let gold=vec3f(1.37,0.57,0.017);
    let blue=vec3f(0.021,0.73,0.89);
    let click=satur(front(2u,vec4f(0.131),0.21,0.31,side));
    let sweep=satur(front(2u,vec4f(0.41),0.21,0.39,side));
    let reach=0.41*click+0.59*sweep;
    let flex=sin(0.91*t+side)+0.43*side*s.pose.y;
    let hinge=vec2f(0.117,-0.119);
    let elbow=vec2f(0.571+0.093*flex+0.113*reach,-0.451+0.091*flex);
    let a=0.19+0.17*flex+0.31*reach;
    let joint=elbow+turn(vec2f(0.,0.657),-a);
    let b=0.883+0.13*flex-1.73*reach;
    let paw=joint+turn(vec2f(0.,-0.509),-b);
    let fang=paw+turn(vec2f(0.,-0.153),-b-0.57);
    let hip=taperedStroke(p,hinge,elbow,0.039,0.061);
    let bone=taperedStroke(p,elbow,joint,0.053,0.039);
    let u=turn(p-elbow,a);
    let blade=oval(u-vec2f(0.,0.347),vec2f(0.079,0.313));
    let tibia=taperedStroke(p,joint,paw,0.047,0.023);
    let claw=taperedStroke(p,paw,fang,0.023,0.003);
    let notch=abs(fract(u.y*23.7)-0.5);
    let spur=abs(u.x+0.091)+0.091*notch-0.037;
    let teeth=max(spur,abs(u.y-0.343)-0.191);
    let radius=min(length(p-elbow),length(p-joint));
    let digit=min(tibia,claw);
    let arm=min(min(hip,bone),min(digit,min(teeth,blade)));
    let d=min(arm,radius-0.051);
    let spike=pin(digit+0.017,0.007);
    let grain=weaveCloud(p*43.17);
    let ray=pin(blade+0.037,0.017)+0.43*pin(d,0.011);
    let spots=pin(notch,0.17)*pin(u.x,0.031);
    let shield=malachite+lime*sq(grain)*(0.39+ray+spots+click);
    let enamel=mix(shield,ink+blue*sq(grain),smoothstep(0.013,0.053,0.071-radius));
    let shine=gold*(0.71*spike+pin(radius-0.041,0.005))*grain;
    return mix(enamel+shine,stem,smoothstep(-aa,aa,d))+lime*pin(d,0.004)*(0.19+reach);
}

fn mantisFace(p:vec2f,t:f32,light:f32,shine:f32,aa:f32,behind:vec3f)->vec3f {
    let ink=vec3f(0.009,0.017,0.039);
    let bronze=vec3f(0.531,0.151,0.009);
    let lemon=vec3f(1.57,0.91,0.139);
    let lime=vec3f(0.57,0.91,0.017);
    let jade=vec3f(0.013,0.37,0.191);
    let x=abs(p.x);
    let y=p.y;
    let v=vec2f(x,y);
    let side=sign(p.x);
    let blade=x-0.237-0.843*y;
    let mask=max(max(blade,-y-0.197),y-0.179+0.531*sq(x));
    let groove=pin(x-0.071-0.49*y,0.013)*pin(y-0.041,0.137);
    let cheek=pin(blade+0.053,0.037);
    let grain=weaveCloud(p*37.71);
    let brow=pin(y-0.141+1.21*x*x,0.009);
    let shell=mix(jade,lime,0.31+0.39*tanh(17.*y)+0.31*cheek);
    let crest=shell*sq(grain+0.31)+lemon*(groove+brow)*grain*0.57;
    let lip=oval(turn(v-vec2f(0.039,-0.171),-0.47),vec2f(0.047,0.071));
    let hook=taperedStroke(v,vec2f(0.069,-0.179),vec2f(0.029,-0.267),0.021,0.003);
    let jaw=min(lip,hook);
    let tooth=ink+bronze*sq(grain)+lemon*pin(jaw,0.009)*light;
    let fang=mix(tooth,crest,smoothstep(-aa,aa,jaw));
    let height=min(mask,jaw);
    var c=mix(fang,behind,smoothstep(-aa,aa,height));
    c+=lemon*pin(height,0.004)*(0.19+shine);
    let eye=turn(v-vec2f(0.259,0.067),0.43);
    let socket=oval(eye,vec2f(0.117,0.151));
    if socket<0.037 {
        let jewel=mantisEye(eye,aa,t,shine);
        c=mix(jewel,c,smoothstep(-aa,aa,socket));
        c+=lemon*pin(socket,0.005)*(0.43+light);
    }
    let run=x-0.109;
    let wave=0.51+0.11*cos(0.91*t+side);
    let arc=0.119+wave*(1.-exp(-4.31*max(0.,run)));
    let feeler=max(abs(y-arc+0.273*sq(run))-0.004+0.003*run,max(-run,run-0.971));
    let root=length(v-vec2f(0.109,0.119))-0.029;
    let eyelet=length(v-vec2f(0.051,0.097))-0.011;
    let knot=min(root,eyelet);
    c=mix(ink,c,smoothstep(-aa,aa,min(knot,feeler)));
    c+=lime*pin(knot,0.004)+lemon*pin(feeler,0.003+0.27*aa)*(0.37+light)*(1.-satur(run));
    return c;
}

@fragment fn mantis(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,201u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=turn(q.p,-mantisSway());
    let pan=tanh(p.x);
    let aa=fieldPixel();
    let ink=vec3f(0.003,0.013,0.039);
    let red=vec3f(0.37,0.013,0.071);
    let green=vec3f(0.013,0.39,0.193);
    let lime=vec3f(0.57,0.87,0.031);
    let gold=vec3f(1.47,0.71,0.071);
    let plum=vec3f(0.13,0.031,0.271);
    let hit=front(0u,vec4f(0.41*abs(p.y)),0.29,0.53,pan);
    let flash=front(4u,vec4f(0.47*abs(p.x)),0.21,0.29,pan);
    let snap=front(2u,vec4f(0.57*abs(p.x)),0.23,0.31,pan);
    let note=height(127.*satur(0.51+0.47*p.x),0);
    let haze=weaveCloud(3.71*q.p+vec2f(0.19*t,0.));
    let sun=pin(length(p-vec2f(-0.71,0.57)),0.53);
    var c=ink+mix(plum,red,haze)*sq(haze)+gold*sun*haze*(0.39+flash);
    for(var i=0;i<4;i++) {
        let n=f32(i);
        let a=0.67*sin(1.71*n)+0.073*cos(0.43*t+n);
        let w=turn(q.p,a);
        let u=w.x*1.71+3.37*n;
        let id=seedAt(vec2f(floor(u),n));
        let height=w.y-0.37+0.37*n+0.91*(id-0.5);
        let offset=fract(u)-0.5+0.071*sin(3.17*w.y+0.537*t+27.*id);
        let width=pin(height+0.67,0.53);
        let d=abs(offset)-0.113*width;
        let leaf=max(height,d);
        let softness=0.19-0.043*n;
        let mist=mix(ink,green,haze*id);
        c=mix(mist,c,smoothstep(-softness,softness,leaf));
        c+=lime*pin(leaf,softness)*id*(0.013+0.019*flash);
    }
    let v=vec2f(abs(p.x),p.y);
    let x=v.x;
    let h=p.y;
    let abdomen=oval(p+vec2f(0.,0.773),vec2f(0.237,0.47));
    let wing=oval(turn(v-vec2f(0.119,-0.787),-0.079),vec2f(0.141,0.511));
    let keel=pin(x-0.019,0.009);
    let vein=pin(sin(139.*h+41.71*x),0.19);
    let pellicle=green*sq(0.39+haze)*(0.31+0.57*vein+note);
    c=mix(pellicle+lime*keel*haze,c,smoothstep(-aa,aa,min(wing,abdomen)));
    c+=lime*pin(wing,0.005)*(0.31+hit);
    let chest=0.091+0.047*pin(h+0.403,0.091)+0.043*pin(h-0.051,0.113);
    let trunk=max(x-chest,abs(h+0.049)-0.431);
    let chitin=weaveCloud(p*vec2f(37.71,17.31));
    let ridge=pin(x-0.043+0.031*sin(h*11.31),0.019);
    let line=pin(h+0.23+1.71*x*x,0.013);
    let shell=sq(0.43+chitin)*(0.31+ridge)*(1.-0.91*line);
    let jade=green*sq(haze)+lime*shell*(0.29+hit);
    c=mix(jade,c,smoothstep(-aa,aa,trunk))+gold*pin(trunk,0.005)*0.43;
    let shoulder=vec2f(0.013,-0.273);
    for(var i=0;i<2;i++) {
        let n=f32(i);
        let knee=vec2f(0.57+0.271*n,-0.19-0.29*n-0.13*cos(0.43*t+n));
        let toe=vec2f(0.91+0.37*n,-0.911);
        let femur=taperedStroke(v,shoulder-vec2f(0.,0.091*n),knee,0.031,0.017);
        let tarsus=taperedStroke(v,knee,toe,0.017,0.009);
        let leg=max(0.81*chest-x,min(min(femur,tarsus),length(v-knee)-0.033));
        c=mix(ink+green*sq(haze),c,smoothstep(-aa,aa,leg))+lime*pin(leg,0.003)*(0.37+snap);
    }
    c=mantisLeg(v,sign(p.x),t,aa,c);
    let swivel=0.173*sin(0.61*t+0.21*sin(1.21*t))+0.13*s.pose.x;
    let face=turn(p-vec2f(0.09*swivel,0.311),-swivel);
    c=mantisFace(face,t,hit+0.31*note,flash,aa,c);
    c+=gold*dust(17.71*q.p+vec2f(-0.19*t,0.37*t),t)*(0.31+flash);
    return expose(q,c);
}
