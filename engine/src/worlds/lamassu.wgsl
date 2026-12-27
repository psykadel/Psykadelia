// Frontal guardian at a gate. An evocation of Assyrian palace relief:
// tiered horns rise over the human face, with jointed rows of feathers
// on both sides. The bass lifts the wings. The two channels gild them
// separately, from the innermost vanes all the way to their tips.
fn lamassuSweep(x:f32)->f32 {
    let lift=0.31+0.19*sin(0.37*s.orbit.x+1.31*edition(182.))+0.13*s.pose.z;
    return -0.37+lift*x+0.11*x*x;
}
fn lamassuFold(x:f32,z:f32,note:f32)->Fold {
    let w=1.61*x;
    let y=lamassuSweep(abs(w))-0.21-z*(0.57+0.13*cos(7.3*x))+0.47*note;
    return Fold(vec2f(w,y),0.53-0.19*z,3.17*w+2.71*z);
}
fn lamassuOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let w=(u-0.5)*3.41;
    let y=lamassuSweep(abs(w))+0.31+0.23*k+0.29*note+scatter;
    return vec2f(w,y);
}

fn lamassuWing(p:vec2f,grain:f32,side:f32,aa:f32)->vec4f {
    let x=p.x;
    let h=p.y-lamassuSweep(x);
    let slant=(h-0.11-0.37*x+0.29*x*x)/(0.39+0.83*x);
    let n=floor(8.71*slant);
    let v=fract(8.71*slant)-0.5;
    let base=0.19+0.017*n;
    let span=1.31-0.073*abs(n-1.)+0.053*cos(1.91*n);
    let u=(x-base)/span;
    let d=abs(v)-0.53+0.11*sq(u);
    let cap=length(vec2f(4.3*max(0.,u-0.91),v))-0.46;
    let quill=max(max(-u,max(d,cap)),abs(n-0.5)-5.1);
    let pitch=height(127.*satur(0.47+0.089*n),0);
    let bronze=vec3f(0.63,0.17,0.017);
    let gold=vec3f(1.37,0.71,0.17);
    let teal=vec3f(0.011,0.63,0.61);
    let clay=vec3f(0.081,0.011,0.061);
    let lift=front(4u,vec4f(satur(u)*0.73),0.23,0.29,side);
    let stripe=pin(fract(19.1*u-1.31*abs(v))-0.5,0.17);
    let shaft=pin(v,0.041);
    let edge=pin(quill,0.051);
    let light=(0.21+0.61*grain+0.47*pitch)*satur(0.73+0.57*v);
    let dye=mix(bronze,teal,smoothstep(-3.,3.,n));
    let covert=u+0.17*abs(v)+0.017*n;
    let mantle=pin(covert-0.41,0.011)+pin(covert-0.61,0.011);
    let shade=(1.-0.79*pin(covert-0.443,0.047))*(1.-0.79*pin(covert-0.647,0.047));
    let body=(clay+dye*light*(0.79+0.53*stripe))*shade;
    let rim=gold*(0.43*shaft+0.41*edge+0.73*mantle)*(0.39+lift+0.47*pitch);
    return vec4f(body+rim,1.-smoothstep(-aa*7.73,aa*7.73,quill));
}
fn lamassuCurls(p:vec2f)->vec2f {
    let id=floor(p.y);
    let tile=vec2f(p.x+0.5*id,p.y);
    let v=fract(tile)-0.5;
    let r=length(v);
    let arc=atan2(v.y,v.x);
    let curl=pin(sin(7.31*r-arc),0.23)*pin(r-0.27,0.21);
    return vec2f(pin(r-0.41,0.047)+0.73*curl,0.5+0.43*sin(arc)*pin(r-0.31,0.17));
}

@fragment fn lamassu(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,177u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let aa=fieldPixel();
    let ink=vec3f(0.013,0.009,0.031);
    let lapis=vec3f(0.013,0.091,0.31);
    let turquoise=vec3f(0.013,0.91,0.81);
    let clay=vec3f(0.61,0.17,0.053);
    let gold=vec3f(1.31,0.67,0.13);
    let lime=vec3f(1.39,1.13,0.73);
    let side=sign(q.p.x);
    let p=vec2f(abs(q.p.x),q.p.y);
    let x=p.x;
    let y=p.y;
    let n=weaveCloud(9.11*q.p);
    let grain=weaveCloud(57.*q.p+n);
    let glint=front(4u,vec4f(0.47*x),0.21,0.23,side*0.71);
    let pulse=front(0u,vec4f(0.53*abs(y)),0.27,0.43,side*0.71);
    let arch=length(vec2f(x,max(0.,y+0.19)));
    let block=vec2f(19.*atan2(y+0.19,x)/PI,5.31*arch-0.13*t);
    let tile=abs(fract(block)-0.5);
    let bevel=pin(max(tile.x,tile.y)-0.47,0.031);
    let sky=lapis*(0.19+sq(n))+turquoise*0.079*bevel;
    var c=ink+sky+clay*pin(arch-0.97,0.061)*(0.29+glint);
    let wing=lamassuWing(p,grain,side*0.79,aa);
    c=mix(c,wing.rgb,wing.w);
    let shoulderLine=0.41+0.13*pin(y+0.37,0.27);
    let chest=max(x-shoulderLine,abs(y+0.47)-0.37);
    let flute=0.5+0.47*cos(61.*x);
    let body=clay*sq(grain)+lapis*(0.31+0.63*n)*flute;
    let shoulder=pin(chest+0.039,0.019)*pin(y+0.37,0.31);
    // In a tall frame the two forelegs lead down to a carved plinth.
    let shin=max(abs(x-0.311)-0.081-0.057*pin(y+0.79,0.27),abs(y+1.17)-0.61);
    let hoof=max(abs(x-0.311)-0.137,abs(y+1.73)-0.11);
    let leg=roundJoin(shin,hoof,0.063);
    let ring=pin(abs(y+1.19)-0.39,0.043);
    let base=y+1.83;
    let brick=pin(fract(5.71*base)-0.5,0.061);
    let step=ink+lapis*grain+gold*0.17*brick;
    c=mix(step,c,smoothstep(-aa,aa,base));
    let alabaster=body+gold*pin(x-0.37,0.031)*0.31+clay*ring;
    c=mix(alabaster,c,smoothstep(-aa,aa,leg))+gold*0.23*pin(leg,0.007);
    c=mix(body,c,smoothstep(-aa,aa,chest))+gold*shoulder*0.31;
    let cord=length(p-vec2f(0.,0.043))-0.71;
    let buckle=pin(cord,0.029)*(0.39+0.41*cos(43.*atan2(x,-y)));
    c+=gold*buckle*(0.29+0.71*pulse);
    // A wig of graduated ringlets surrounds the carved planes.
    let hair=oval(p-vec2f(0.,0.17),vec2f(0.371,0.43));
    let beard=max(x-0.29-0.091*y,abs(y+0.239)-0.397);
    let d=roundJoin(hair,beard,0.071);
    let curls=lamassuCurls(vec2f(17.3*x,15.3*y+0.17*cos(7.1*x)));
    let gilt=gold*(0.19+0.31*grain)+turquoise*(0.21+0.39*glint);
    let band=pin(fract(5.1*y+0.93*x*x)-0.5,0.039);
    let locks=ink+lapis*curls.y+gilt*curls.x*(0.27+0.53*curls.y)+gold*0.53*band;
    c=mix(locks,c,smoothstep(-aa,aa,d))+gold*0.23*pin(d,0.007);
    let stud=length(p-vec2f(0.343,0.011));
    c+=gold*(pin(stud-0.071,0.007)+pin(stud,0.021))*(0.73+glint);
    let face=oval(p-vec2f(0.,0.191),vec2f(0.253,0.29));
    let eye=turn(p-vec2f(0.121,0.219),-0.11);
    let lid=abs(eye.y)+7.11*eye.x*eye.x-0.023;
    let brow=pin(eye.y-0.081+2.71*eye.x*eye.x,0.013);
    let bridge=pin(x,0.043)*pin(y-0.191,0.17);
    let nose=pin(y-0.113,0.027)*pin(x,0.081);
    let shadow=pin(x-0.073,0.019)*pin(y-0.153,0.063);
    let moustache=pin(y-0.049+1.71*sq(x),0.027)*pin(x,0.17);
    let lip=pin(y+0.019-0.007*cos(43.*x),0.007)*pin(x,0.073);
    let nostril=pin(x-0.041,0.021)*pin(y-0.093,0.009);
    let chisel=0.41+0.47*bridge+0.31*nose-0.37*shadow-0.39*nostril+0.23*grain;
    let faceLight=0.5+0.47*sin(0.41*t+0.47*tanh(17.*q.p.x));
    var stone=mix(clay,lime,0.19+0.39*faceLight)*chisel*(0.47+0.47*pin(face+0.13,0.119));
    stone=mix(stone,ink+gold*curls.x*0.21,max(brow,moustache));
    stone=mix(stone,ink,lip);
    let iris=turquoise*(0.29+0.73*glint)*smoothstep(0.019,0.027,length(eye));
    stone=mix(iris,stone*(1.-0.93*pin(lid,0.021)),smoothstep(-aa,aa,lid));
    c=mix(stone,c,smoothstep(-aa,aa,face));
    // Stacked horns and the band of the cap.
    let v=y-0.411-0.079*x*x;
    let crown=max(x-0.341+0.11*v,abs(v-0.17)-0.191);
    let row=fract(9.73*v);
    let reed=pin(row-0.5,0.13);
    let relief=pin(cos(47.1*x)+sin(TAU*row),0.27);
    let enamel=lapis*(0.47+n)+gold*(reed+0.31*relief)*(0.57+glint);
    c=mix(enamel,c,smoothstep(-aa,aa,crown))+gold*pin(crown,0.011)*0.53;
    let curve=v-1.31*sq(x-0.17);
    let horn=abs(fract(9.73*curve)-0.5)-0.39+1.31*max(0.,x-0.19);
    let h=max(horn,max(abs(x-0.29)-0.209,abs(curve-0.153)-0.151)*11.);
    let ivory=gold*(0.21+0.47*grain)+lime*pin(horn+0.19,0.093)*0.27;
    c=mix(ivory,c,smoothstep(-aa*11.,aa*11.,h));
    let rose=p-vec2f(0.,0.573);
    let ringlet=length(rose);
    let floret=cos(9.*atan2(rose.x,rose.y));
    let petals=pin(ringlet-0.057-0.019*floret,0.011);
    let badge=ink+gold*petals+turquoise*pin(ringlet,0.023);
    c=mix(badge,c,smoothstep(0.081,0.091,ringlet));
    c+=gold*pin(ringlet-0.093,0.007)*(0.57+glint);
    return expose(q,c);
}
