// Intaglio. An upright pinscreen with a reversible impression.
// +Y along the rows, +Z out of the board. Even during an inversion a
// pin only slides in its bore. The camera moves in a horizontal arc.
struct Intaglio {
    @builtin(position) pos:vec4f,
    @location(0) @interpolate(perspective,centroid) uv:vec2f,
    @location(1) @interpolate(perspective,centroid) foil:vec3f,
    @location(2) @interpolate(perspective,centroid) sides:vec3f,
}

fn itChime(when:vec4f,power:vec4f,seconds:f32)->f32 {
    let h=(when-seconds)*14.;
    return dot(power,vec4f(1.)/(1.+h*h));
}

@vertex fn intaglioPin(@location(0) cell:vec4i,@location(1) mask:vec4f,
                      @location(2) corner:vec2i)->Intaglio {
    let g=vec2f(cell.xy)/52.;
    let slope=vec2f(1./(59./52.-0.61),3.79);
    let edge=max(vec2f(0.),abs(g)-vec2f(0.61,0.79))*slope;
    let q=g+vec2f(sign(g.x)*0.44*sq(edge.x),0.);
    let a=abs(q);
    let skin=mask.y;
    let t=s.special.y;
    let phase=0.39*s.special.z;
    let key=clamp(0.51+0.491*q.y+0.031*sin(q.x*3.71),0.,1.);
    let live=sampleHistory(key,0.);
    let detail=sampleDetail(key*127.,0);
    let stereo=1.+0.93*clamp(3.1*q.x,-1.,1.)*(2.*detail.x-1.);
    let light=satur((live*1.61+detail.z*0.47)*stereo);
    let lag=11.+78.*a.x;
    let ripple=sampleHistory(key,lag);
    let r=length(q);
    let pulse=itChime(s.marks[0],s.marks[1],0.371*r);
    let ring=sin(23.*r-2.41*t-0.91*phase);
    // Twelve sectors are pitched in chromatic order. Notes lift
    // two nested rims of pins all the way around the mask.
    let aspect=s.view.x/s.view.y;
    let zoom=0.989*min(1.,1.17*aspect);
    let frame=q*vec2f(max(0.973,1.271*zoom/aspect),1.119);
    let orbit=length(frame);
    let wheel=atan2(frame.y,frame.x+0.0001)*(12./TAU)+12.;
    let cue=u32(wheel+0.5)%12u;
    let held=s.notes[cue/4u][cue%4u];
    let arc=1.-smoothstep(0.317,0.47,abs(fract(wheel+0.5)-0.5));
    let lock=pin(orbit-1.019,0.023)+0.71*pin(orbit-1.079,0.021);
    let chord=arc*held*lock;
    let enter=smoothstep(0.61,3.37,t-1.91*r);
    let dip=smoothstep(6.81,10.71,t-1.49*r);
    let rise=smoothstep(14.53,17.41,t-1.731*r);
    let leave=1.-smoothstep(19.41,23.39,t-1.23*r);
    let fold=(1.-2.*(dip-rise))*enter*leave;
    let relief=fold*(0.97+0.061*s.chord.x);
    let song=satur(s.lead.z*s.lead.w+s.diction.y*0.31+s.rhythm.w*0.17);
    let bed=(0.031+0.063*ripple)*(1.-skin*0.81);
    let punch=skin*abs(fold);
    let thrust=(0.112-0.097*punch)*light+0.017*detail.y;
    let parted=smoothstep(0.73-0.52*song,0.94-0.431*song,mask.w);
    let breath=(0.027+0.137*song)*parted;
    let depth=mask.x*(255./317.)-breath;
    let z=depth*relief+thrust+bed*ring+(0.071-0.057*punch)*pulse+0.071*chord;

    // The edges of adjacent heads delimit the exposed wall. Let the
    // metal between them lengthen and shorten with the local relief.
    let yaw=0.537*sin(0.47*t+phase)+0.071*s.stereo.x;
    let cs=cos(yaw);
    let sn=sin(yaw);
    // Ease out the pitch in the margins to fill tall and wide views.
    let delta=max(vec2f(0.),vec2f(aspect/cs+0.12,1.)/zoom-vec2f(1.53,1.04));
    let halfStep=(0.476/52.)*(1.+2.*edge*slope*(delta+vec2f(0.44,0.)));
    let plate=q+sign(q)*edge*edge*delta;
    let local=vec2f(corner);
    let xy=plate+halfStep*local;
    let turnX=vec2f(cs*xy.x+sn*z,cs*z-sn*xy.x);
    let uv=vec2f(f32(cell.x)+local.x*0.25,local.y);
    let screen=vec2f(turnX.x/aspect,xy.y)*zoom;
    let pos=vec4f(screen,0.5-0.173*turnX.y,1.);

    // Reverse the raking light with the impression. The motion parallax
    // disagrees with the shading during the concave half of the visit.
    let u=vec2f(cell.zw)/127.;
    let n=normalize(vec3f(u*relief,sqrt(max(0.003,1.-dot(u,u)))));
    let keyLight=normalize(vec3f(-0.791*fold,0.67*fold,0.421));
    let glow=satur(dot(n,keyLight));
    let eye=vec3f(-sn,0.,cs);
    let sheen=pin(dot(n,normalize(eye+keyLight))-1.,0.047);
    let reflection=reflect(-eye,n);
    let stripe=pin(reflection.y+0.157-0.371*reflection.x,0.151);
    let bronze=vec3f(1.41,0.617,0.187);
    let orchid=vec3f(0.719,0.013,0.771);
    let green=vec3f(0.069,0.91,0.57);
    let pearl=vec3f(1.113,0.783,0.519);
    let cobalt=vec3f(0.031,0.087,0.451);
    let azure=vec3f(0.013,0.773,1.41);
    let hue=0.5+0.5*cos(5.73*key-0.311*t+phase);
    let inlay=mix(orchid,green,hue);
    let paint=mix(pearl,green,0.49*(dip-rise));
    let lit=paint*(0.047+0.87*glow*glow)+pearl*(0.791*sheen+0.27*stripe);
    let mouth=vec3f(0.79,0.031,0.053)*(0.11+0.471*song+0.21*light);
    let enamel=mix(mix(lit,mouth,mask.w),cobalt*0.021,parted);
    let lift=satur(0.51*s.lead.y+0.41*s.rhythm2.y+0.731*light);
    let iris=vec2f(abs(q.x-0.037*s.diction.w)-0.249,q.y-0.119);
    let lid=smoothstep(0.37-0.17*lift,0.571-0.27*lift,lift+0.197*fold*fold);
    let ringEye=pin(length(iris)-0.039,0.011);
    let eyeLight=mix(cobalt,azure,lift)*(0.073+0.81*light+0.31*detail.z);
    let eyeInk=(eyeLight+pearl*(0.33+1.247*lift)*ringEye)*(0.121+0.879*lid);
    let marble=mix(enamel,eyeInk,mask.z);
    let sky=cobalt*0.057+inlay*(0.007+0.097*ripple+0.029*ring);
    let halo=bronze*(0.051*lock+chord*(0.57+0.81*light))*enter*leave;
    let top=mix(max(sky,vec3f(0.)),marble,punch);
    let color=top+halo+inlay*(0.179*light+0.27*pulse+0.19*ripple)*(1.-0.857*punch);
    let wall=mix(cobalt,bronze,skin)*(0.071+0.69*light+0.151*ripple);
    return Intaglio(pos,uv,color,wall);
}

@fragment fn intaglioBrass(p:Intaglio)->@location(0) vec4f {
    let d=vec2f((fract(p.uv.x+0.5)-0.5)*4.,p.uv.y);
    let edge=max(abs(d.x),abs(d.y));
    let a=(1.27-0.67*edge)+0.41*pin(d.x+d.y-0.27,0.33);
    let b=(0.61+0.31*abs(d.x))*(0.369+0.61*sq(1.-abs(d.y)));
    return vec4f(select(p.sides*b,p.foil*a,abs(d.x)<=1.),1.);
}

@fragment fn intaglioBed(p:Pixel)->@location(0) vec4f {
    return vec4f(0.003,0.005,0.021,1.);
}
