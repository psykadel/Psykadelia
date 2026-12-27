// Compression. A travelling longitudinal wave bunches up the turns
// of a single silver spring. Its radius follows the broad envelope,
// while the full spectrum and stereo attacks race along the winding.
fn compressionPoint(i:u32)->Note {
    let j=i/COMPRESSION_SIDES;
    let end=COMPRESSION_RINGS-1u;
    let u=f32(j)/f32(end);
    let x=2.*u-1.;
    let k=i%COMPRESSION_SIDES;
    let b=TAU*f32(k)/f32(COMPRESSION_SIDES);
    let variant=u32(s.solo.z);
    let t=s.orbit.x;
    let side=tanh(5.71*x);
    let f=select(u,0.5-0.49*cos(PI*x),(variant%3u)==1u);
    let q=soloTone(f,side,0.);
    let broad=shellEnergy(f,side);
    let width=soloWidth();
    let turns=f32(17u+variant%4u);
    let a=TAU*turns*u+0.47*t+0.81*s.solo.z;
    let beat=TAU*s.wheel.x/8.;
    let shoulder=0.271*s.pose.z+0.37*s.dynamics.y;
    let phase=TAU*(2.+f32(variant%2u));
    let spread=0.19+0.31*satur(s.view.w+shoulder);
    // Derivative stays positive, including at maximum compression.
    let strain=sin(phase*u-beat)+sin(beat);
    let along=width*1.581*((u-0.5)+spread*strain/phase);
    let spacing=width*1.581*(1.+spread*cos(phase*u-beat))/turns;
    let z=0.071*sin(5.17*x-t*0.53);
    let y=0.179*cos(3.71*x+0.57*t+1.39*s.solo.z);
    let hit=0.21*q.strikes.x+0.13*q.strikes.y+0.091*q.strikes.z;
    let opening=0.71+0.29*s.solo.x;
    let rim=0.137+0.513*broad/(1.+0.61*broad)+0.19*hit;
    let r=opening*rim*(0.671+0.33*s.view.w);
    let ray=vec3f(0.,cos(a),sin(a));
    let tangent=normalize(vec3f(spacing/TAU,-r*sin(a),r*cos(a)));
    let centerLine=vec3f(along,y,z)+r*ray;
    let normal=cos(b)*ray+sin(b)*cross(tangent,ray);
    let wire=min(0.37*spacing,0.023+0.011*satur(broad)+0.004*hit);
    let cap=j==0u || j==end;
    let axle=select(tangent,-tangent,j==0u);
    let point=centerLine+wire*select(normal,axle,cap);
    let pitch=soloAxis()+0.091*cos(0.271*t)+0.039*s.pose.x;
    let yaw=0.301*sin(0.21*t+0.373*s.solo.z);
    let p=pose(point,0.,yaw,pitch);
    let n=pose(select(normal,axle,cap),0.,yaw,pitch);
    let dye=mix(q.light,songMetal(s.diction.x),0.51*satur(q.lead));
    let current=1.57*hit+0.41*q.level+0.53*q.attack+0.31*q.lead+0.17*q.chord;
    return Note(p,abs(cos(b)),dye,current,n,u);
}
fn compressionFinish(m:Mirror,n:vec3f,metal:vec3f)->vec4f {
    let power=m.light.a;
    let band=m.surface.y;
    let hit=pin(sin(TAU*(2.*band-s.wheel.x/8.)),0.191);
    let fresnel=sq(shellFresnel(m.point,n));
    let frost=vec3f(0.71,0.891,1.19);
    let amber=vec3f(1.61,0.617,0.091);
    let signal=m.light.rgb;
    let silver=mix(frost,signal,0.29+0.27*satur(power));
    let wire=mix(silver,amber,0.71*hit);
    let hair=pin(m.surface.x-0.31,0.173);
    let steel=wire*metal*(0.53+0.57*power+0.39*fresnel);
    let stripe=(signal+amber*hit)*(0.139+0.61*power)*(0.17+0.57*hair);
    return vec4f(1.-exp(-steel-stripe),1.);
}

// Tesseract. Choose a free bit for an edge, then insert zero and one
// into the other three bits to recover its two corners. All four
// incident edges share the same rotation and projected endpoint.
fn fourthCorner(id:u32)->vec4f {
    let bit=(vec4u(id)>>vec4u(0u,1u,2u,3u))&vec4u(1u);
    return vec4f(bit)*2.-1.;
}
fn fourthProjection(p:vec4f,t:f32)->vec3f {
    let phi=t*0.49+0.27*s.pose.z;
    let tilt=0.39*sin(0.41*t)+0.37*s.lead.z+0.091*s.chord.y;
    let xw=turn(p.xw,phi);
    let zw=turn(vec2f(p.z,xw.y),0.53*cos(0.29*t)+0.231*s.pose.x);
    let yw=turn(vec2f(p.y,zw.y),tilt);
    let v=vec3f(xw.x,yw.x,zw.x)/(1.-0.313*yw.y);
    return pose(v,0.39*sin(t*0.39),0.23*t,0.17*t+0.13*s.pose.y);
}
fn tesseract(i:u32)->Note {
    let n=TESSERACT_STEPS+1u;
    let edge=(i/n)%32u;
    let arm=(i/n)/32u;
    let beam=arm==0u;
    let sign=select(-1.,1.,arm==2u);
    let axis=1u<<(edge/8u);
    let mask=axis-1u;
    let k=edge%8u;
    let first=(k&mask)|((k&(~mask))<<1u);
    let last=first|axis;
    let u=f32(i%n)/f32(n-1u);
    let t=s.orbit.x+0.39*s.solo.z;
    let a=fourthProjection(fourthCorner(first),t);
    let b=fourthProjection(fourthCorner(last),t);
    let p=mix(a,b,u);
    let f=(f32(edge)+u)/32.;
    let side=tanh(2.31*p.x);
    let q=soloTone(f,side,0.);
    let energy=0.41*q.level+0.17*q.mass+0.39*q.lead+0.31*q.chord;
    let surge=dot(q.strikes,vec3f(0.51,0.37,0.41));
    let span=0.297+0.041*s.view.w+0.051*s.dynamics.y;
    let open=0.63+0.37*s.solo.x;
    let bridge=4.*u*(1.-u);
    let v=f32(edge);
    // A bright spine holds the geometry while the two finer strands
    // spring away from it. Their excursions are zero at each junction.
    let d=b-a;
    let across=vec3f(-d.y,d.x,0.27*d.z)/max(0.17,length(d));
    let coil=sin(11.71*u+1.73*t+v);
    let wave=cos(5.71*u-1.31*t+v*0.79)+0.39*coil;
    let bend=0.011+0.037*energy+0.039*surge;
    let width=select(sign*(0.041+0.31*q.attack+0.053*energy+0.51*bend*coil),0.,beam);
    let shift=(across*(wave*bend+width)+p*0.17*q.pan*bend)*bridge;
    let pos=(p*span+shift)*open;
    let jewel=pin(min(u,1.-u),0.037);
    let beat=TAU*s.wheel.y/8.;
    let trace=pin(sin(PI*u-2.*beat+v*0.37),0.21);
    let cobalt=vec3f(0.071,0.271,1.57);
    let ruby=vec3f(1.61,0.041,0.371);
    let mint=vec3f(0.041,1.39,0.89);
    let ivory=vec3f(1.19,1.31,1.51);
    let face=select(cobalt,mint,(first&8u)!=0u);
    let dye=mix(select(face,ruby,axis==8u),q.light,0.27);
    let color=dye+ivory*(0.31*jewel+0.33*trace+0.41*q.attack+select(0.,0.17,beam));
    let depth=clamp(0.913+0.69*pos.z,0.37,1.31);
    let intensity=(0.871+0.71*energy+0.87*surge+0.61*trace)*depth*select(0.413,1.23,beam);
    let size=select(0.39,1.19,beam)+0.413*depth+0.791*jewel+0.39*trace+0.39*q.attack;
    return tracePoint(pos,size,color,intensity);
}

// Skyline. The front rank is live. Each street behind it samples the
// same 33 bands nine frames earlier, a 2.4 s walk into the past.
fn skylineBand(i:u32)->Note {
    let ix=i%33u;
    let iz=i/33u;
    let x=f32(ix)/16.-1.;
    let z=f32(iz)/8.-1.;
    let age=9.*f32(iz);
    let side=tanh(5.71*x);
    let wrap=u32(s.solo.z)%3u;
    let across=select(0.5+0.5*x,0.5-0.5*x,wrap==2u);
    let u=select(across,abs(x),wrap==0u);
    // An attack can be shorter than the time between streets. Filter
    // the past over the width of one street, leaving the front row
    // instantaneous. Paired samples see the same moment on average.
    let live=iz==0u;
    let count=select(5u,1u,live);
    var peak=0.;
    var heat=0.;
    var attack=0.;
    var glass=vec3f(0.);
    var window=0.;
    for (var n=0u;n<count;n++) {
        let delta=select(2.*f32(n)-4.,0.,live);
        let w=select(vec3f(0.375,0.25,0.0625)[u32(abs(delta))/2u],1.,live);
        let q=soloTone(u,side,age+delta);
        peak+=w*(0.431*q.level+0.39*q.mass+0.21*q.lead+0.17*q.chord);
        heat+=w*dot(q.strikes,vec3f(0.31,0.23,0.137));
        attack+=w*q.attack;
        window+=w*(0.39+0.37*q.level+0.53*q.attack+0.51*q.lead+0.41*q.chord);
        glass+=w*q.light;
    }
    let history=1.-0.51*f32(iz)/16.;
    let note=peak+heat+0.17*attack;
    let tall=smoothstep(0.93,1.41,s.view.y/s.view.x);
    let width=mix(min(1.69,s.view.x/s.view.y*0.667),0.637,tall);
    let depth=0.53+0.11*tall;
    let xStep=width/16.;
    let zStep=depth/8.;
    let shade=1.-0.37*sq(z)-0.27*sq(x);
    let lift=0.71+0.29*s.view.w;
    let height=0.039+1.79*shade*lift*note/(1.+0.59*note);
    let ground=vec3f(width*x,-0.331+0.043*sq(x),-depth*z);
    let ice=vec3f(0.019,1.13,1.17);
    let flare=vec3f(1.39,0.17,0.051);
    let glow=mix(ice,flare,smoothstep(0.23,0.71,peak+0.19*heat));
    let color=mix(glass,glow,0.39+0.43*satur(attack+0.47*peak));
    let sizes=vec3f(0.43*xStep,height,0.419*zStep);
    return Note(ground,history,color,window+heat,sizes,0.);
}
fn skylineLathe(id:u32,i:u32)->Mirror {
    let q=scoreView[i];
    let row=id/SKYLINE_SIDES;
    let side=(id%SKYLINE_SIDES)/2u;
    let normal=array<vec3f,4>(vec3f(1.,0.,0.),vec3f(0.,0.,1.),vec3f(-1.,0.,0.),vec3f(0.,0.,-1.))[side];
    let up=vec3f(0.,1.,0.);
    let u=f32(id%2u)*2.-1.;
    let corner=normal+cross(normal,up)*u;
    let y=vec4f(0.,q.axis.y-0.017,q.axis.y,q.axis.y)[min(row,3u)];
    let w=select(select(1.,0.89,row>=2u),0.,row==4u);
    let n=select(select(normal,normalize(0.37*up+normal),row==1u),up,row>=2u);
    let point=q.position+q.axis*corner*w+y*up;
    let t=s.orbit.x;
    let pitch=0.391+0.131*sin(0.39*t)+0.033*s.pose.y;
    let yaw=(0.417-0.127*soloAxis())*sin(0.27*t+0.79*s.solo.z);
    let roll=0.039*s.pose.x;
    let p=pose(pose(point,0.,yaw,0.),pitch,0.,roll);
    let facing=pose(pose(n,0.,yaw,0.),pitch,0.,roll);
    let light=vec4f(q.color,q.light*q.size);
    let surface=vec2f(u*w,q.axis.y-y);
    return Mirror(solidProject(p),facing,p,light,surface);
}
fn skylineFinish(m:Mirror,n:vec3f,metal:vec3f)->vec4f {
    let height=m.surface.y;
    let heat=m.light.a;
    let blue=vec3f(0.013,0.071,0.19);
    let steel=vec3f(0.31,0.61,0.81);
    let dye=mix(m.light.rgb,steel,0.091);
    let visible=smoothstep(0.31,0.91,n.y);
    let side=abs(m.surface.x);
    let rim=pin(side-0.91,0.117);
    let ledge=0.23*rim+0.87*visible+0.91*pin(height,0.009);
    let spacing=height*27.;
    let size=fwidth(spacing);
    let focus=1.-smoothstep(0.29,0.87,size);
    let lines=pin(fract(spacing)-0.5,0.133);
    let glazing=mix(0.31,lines,focus)*smoothstep(0.019,0.091,height);
    let warm=(0.41+0.59*heat)*glazing*(1.-0.47*side);
    let lamp=ledge*(0.61+0.79*heat);
    let face=(dye*0.19+blue)*metal*(0.17+0.31*heat);
    let patina=dye*(warm+lamp)+blue*glazing+face+steel*0.137*lamp;
    return vec4f(1.-exp(-patina),1.);
}
