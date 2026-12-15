// Labyrinth • enter a hall of opposed mirrors. Logarithmic distance
// provides forward motion at any radius. Facets are turned inside out
// across the same boundaries as the moving live harmonics.
struct Tunnel { eye:vec2f, spin:f32, drive:f32, count:f32, facet:f32, lean:f32, swell:f32 }
fn tunnel()->Tunnel{
    let t=s.orbit.x;
    let count=5.+floor(1.731+1.531*sin(edition(34.)*1.81));
    let drift=TAU*fract(s.wheel.z/6.);
    let eye=vec2f(0.251*sin(drift+0.16*t)+0.093*s.poise.w,0.131*cos(0.411*t)+0.039*s.pose.y);
    let spin=TAU*fract(s.wheel.x/32.)+0.071*t;
    let drive=0.125*s.wheel.x+0.113*t;
    let facet=0.107+0.051*sin(0.49*t)+0.047*s.poise.z+0.061*s.climate.y;
    let lean=0.319*sin(0.271*t)+0.143*s.pose.x;
    let swell=0.061*s.chapter.w+0.049*s.pose.z;
    return Tunnel(eye,spin,drive,count,facet,lean,swell);
}
fn tunnelShape(a:f32,h:Tunnel,r:f32)->f32{
    let t=s.orbit.x;
    let theta=a-h.spin+(0.173+0.131*s.climate.y)*sin(2.*a+0.31*t)+0.237*r;
    let flute=cos(theta*h.count)+0.34*cos(theta*2.*h.count+0.57*t);
    let side=0.109*cos(2.*theta+0.531*t);
    return 1.+h.facet*flute+side;
}
fn labyrinthFold(x:f32,z:f32,note:f32)->Fold{
    let h=tunnel();
    let t=s.orbit.x;
    let a=PI*x+h.spin+2.21*z;
    let f=0.5+0.5*cos(4.*a+4.731*z+0.52*t);
    let r=0.571+0.164*f+0.561*note+h.swell;
    let w=r*(1.-0.893*z);
    let radius=w*tunnelShape(a,h,w);
    let p=h.eye+vec2f(cos(a),sin(a))*radius;
    return Fold(p,0.547+0.31*f,a+0.97*f+2.17*z);
}
fn labyrinthOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let h=tunnel();
    let a=TAU*u+h.spin+k*0.79;
    let w=0.16+0.691*k+0.121*note;
    let radius=w*tunnelShape(a,h,w)+scatter;
    return h.eye+vec2f(cos(a),sin(a))*radius;
}
fn mazeLight(angle:f32)->vec3f{
    let c=0.5+0.5*cos(vec3f(0.,2.081,4.271)+angle);
    return c*c*c*vec3f(1.37,0.847,1.377)+vec3f(0.021,0.007,0.039);
}
fn mirroredHall(p:vec2f,h:Tunnel,t:f32,band:f32)->vec3f{
    let a=atan2(p.y,p.x);
    let r=max(0.011,length(p));
    let shape=tunnelShape(a,h,r);
    let radius=r/max(0.43,shape);
    let depth=-1.375*log(radius)+h.drive;
    let high=depth+0.057*cos(h.count*(a-h.spin)+0.31*t);
    let whirl=a-h.spin+h.lean*log(0.13+r)+0.037*sin(TAU*high);
    let step=whirl*h.count/TAU;
    let scale=fieldPixel()*(1.731+2.17*h.facet)/r;
    let shade=0.5+0.5*cos(PI*0.5*depth-0.247*t);
    let grain=0.5+0.5*sin(0.391*t+3.*a+TAU*high);
    let tile=vec2f(step,high);
    let origin=fract(tile)-0.5;
    let cell=abs(origin)*2.;
    let axis=min(cell.x,cell.y);
    let dart=max(cell.x,cell.y);
    let fold=vec2f(dart,axis);
    let blue=mazeLight(2.43+0.911*shade+0.67*s.climate.x);
    let red=mazeLight(5.61+1.39*shade+0.51*grain);
    let mica=mazeLight(5.61*shade+1.53*grain-0.61*t);
    let pearl=vec3f(1.039,0.731,0.291);
    let violet=vec3f(0.251,0.041,1.047);
    // A flute in every chamber. Its smaller leaves mirror about the
    // chamber diagonal and are removed when the pixel footprint is large.
    let breathing=sin(0.491*t+0.61*s.pose.y);
    let stem=fold.y-0.471*fold.x-0.097*sin(4.71*fold.x+0.713*breathing);
    let leaf=abs(stem)-(0.181+0.049*band)*sin(PI*fold.x);
    let mouth=length((fold-vec2f(0.637,0.281))*vec2f(1.13,1.43));
    let petal=abs(leaf)+0.041*grain;
    let facet=0.5+0.5*cos(7.291*dart+3.91*axis+band);
    let edge=thread(leaf,0.011,scale)+0.371*thread(leaf+0.043,0.007,scale);
    let center=thread(mouth-0.081-0.031*breathing,0.014,scale);
    let gild=thread(dart-axis,0.019,scale)+thread(1.-dart,0.017,scale);
    let ring=thread(stem,0.009,scale);
    let waves=sin(23.*leaf+2.21*sin(9.*dart+0.711*t));
    let gem=thread(waves,0.091,scale*31.);
    let split=0.149+0.761*smoothstep(-0.049,0.037,-leaf);
    let field=mix(blue,red,0.31+0.69*split);
    let stone=field*(0.053+0.286*split)*(0.141+0.859*facet);
    let silver=(blue*0.73+pearl*0.36)*(0.631*edge+0.793*center)+0.217*gild*red;
    let vein=pearl*0.271*ring+field*0.361*gem+violet*0.171*pin(petal-0.073,0.091);
    let path=0.5+0.49*cos(TAU*depth+1.701*sin(h.count*whirl));
    let view=0.341+0.713*sq(path)+0.347*band;
    let depthLight=0.811+0.131*grain+0.261*h.swell;
    let gate=0.083*pin(dart-0.86,0.121)*blue;
    let panel=stone+silver+vein+gate;
    let wedge=fract(high+0.067*cell.x)-0.5;
    let inner=thread(wedge,0.009,scale)+0.47*thread(wedge-0.032,0.004,scale);
    let slit=pin(wedge+0.041,0.069);
    let cavity=0.29+0.711*smoothstep(0.,0.291,abs(wedge));
    let corner=0.091*pin(wedge-0.091,0.071);
    let brass=(0.511+0.631*grain)*(0.711*inner+0.081*slit+corner);
    return panel*cavity*view*depthLight+brass*mica;
}
@fragment fn labyrinth(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,29u);
    if q.gain<=0.{return vec4f(0.);}
    let h=tunnel();
    let p=q.p-h.eye;
    let t=s.orbit.x;
    let r=length(p);
    let a=atan2(p.y,p.x);
    let pitch=0.5+0.49*cos(h.count*(a-h.spin)+0.77*r);
    let note=height(127.*pitch,0);
    let response=0.31*q.band+0.69*note;
    let scene=mirroredHall(p,h,t,response);
    let near=1.-0.39*smoothstep(0.879,1.991,r);
    let pupil=0.191-0.127*s.climate.y+0.177*h.swell+0.037*s.poise.z;
    let iris=pupil*(1.+0.087*cos(h.count*(a-h.spin)+0.371*t));
    let halo=pin(r-iris,0.071);
    let ring=pin(r-iris,0.006);
    let dawn=vec3f(1.691,0.371,0.061);
    let core=dawn*(0.143*halo+0.411*ring)+vec3f(0.071,0.187,1.037)*pin(r-iris,0.097)*0.21;
    let fade=smoothstep(iris,iris+0.417-0.151*s.climate.y,r);
    let dark=vec3f(0.003,0.001,0.014);
    let gem=mix(dark,scene*near*(1.11+0.119*s.climate.y),fade)+core*(0.569+response);
    return expose(q,gem);
}
