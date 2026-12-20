// Inkfall. Two currents of suspended pigment meet on a diagonal. The same
// two paths carry the large folds of the live edge and the grain within.
fn inkAxis()->f32 {
    let a=0.213*s.orbit.x+2.11*edition(74.);
    return 0.471*sin(a)-0.271+0.371*s.pose.x;
}
fn inkStroke(y:f32)->f32 {
    let t=s.orbit.x;
    let span=0.431+0.217*s.stereo.y;
    return span*sin(y*3.27-0.39*sin(0.317*t))+0.139*sin(5.13*y-0.317*t);
}
fn inkLine(x:f32,z:f32,note:f32)->vec2f {
    let t=s.orbit.x;
    let y=1.097*x*(1.-0.23*z);
    let u=inkStroke(y)+0.237*sin(7.7*y+0.579*t-1.13*z);
    let shear=cos(3.31*y-0.331*t+1.911*z);
    let v=u+shear*(note+0.53*z)-0.319*z;
    return turn(vec2f(v,y+0.233*note),inkAxis());
}
fn inkfallFold(x:f32,z:f32,note:f32)->Fold {
    return Fold(inkLine(x,z,note),0.711+0.169*sin(3.*x-1.7*z),2.197*x+1.411*z);
}
fn inkfallOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    return inkLine(cos(a),0.271*k+0.47*sin(a),0.117*note+scatter);
}
fn inkPlume(p:vec2f,side:f32,t:f32,heat:f32)->vec3f{
    let height=1.131-side*p.y;
    let spread=smoothstep(-0.137,1.671,height);
    let pos=p.x-inkStroke(p.y);
    let dip=side*(0.067+0.341*cos(3.131*height-0.313*t+side*0.271));
    let body=0.871*spread*spread;
    let center=pos+dip;
    let phase=0.511*t+side*2.471;
    var k=vec2f(center,height);
    // Alternate X and Y shears. Each has unit area scale, letting one
    // line draw out into threads instead of dissolving into static.
    k.y+=body*0.311*sin(7.13*k.x+0.473*phase);
    k.x+=body*0.391*cos(6.319*k.y-0.81*phase);
    k.y+=body*0.183*sin(11.73*k.x-0.531*phase);
    k.x+=body*0.117*cos(14.13*k.y-0.817*phase);
    // Tiny counter-rotating vortices breathe in the slower plume.
    let curl=0.239*spread;
    let offset=k-vec2f(0.211*sin(phase*0.761),1.121+0.367*sin(phase));
    k+=turn(offset,side*2.49*pin(length(offset),0.031+curl))-offset;
    let uv=k*vec2f(4.31,2.13)-vec2f(0.,phase);
    let billow=weaveCloud(uv)-0.5;
    let grain=weaveCloud(uv*vec2f(2.91,1.79)+0.913*billow)-0.5;
    let r=0.041+0.277*spread+0.079*heat;
    let line=k.x+(0.011+0.47*spread)*(billow+0.271*grain);
    let depth=line/r;
    let veil=pin(depth,0.731);
    let tip=pin(depth,0.091);
    let fringe=pin(abs(depth)-0.721,0.117);
    let cloud=0.51+0.691*billow+0.413*grain;
    let minor=1.-smoothstep(0.0031,0.0091,fieldPixel());
    let lint=pin(sin(12.91*depth+4.31*billow+2.31*k.y),0.391)*minor;
    let pigment=0.43*sq(cloud)+0.131*lint+0.117*tip;
    let pulse=select(radialWake(0.611*height),pin(height-0.941,0.413)*s.diction.y,side>0.);
    let hue=0.491+0.481*cos(3.31*depth+4.71*cloud+0.31*t);
    let wine=mix(vec3f(1.741,0.033,0.113),vec3f(1.731,0.361,0.017),hue);
    let blue=mix(vec3f(0.117,0.067,1.613),vec3f(0.061,1.037,1.447),hue);
    let dye=select(wine,blue,side>0.);
    let pearl=mix(dye,vec3f(1.11,0.837,0.933),0.53+0.167*lint);
    let milk=1.013*veil*pigment+0.239*fringe*sq(cloud);
    let fade=1.-smoothstep(1.391,2.047,height);
    let power=0.61+0.831*heat+0.631*pulse;
    let silver=0.391*sq(veil)*sq(cloud+0.27*lint)+0.21*tip+0.477*fringe*sq(grain+0.5);
    return (dye*milk*2.19+pearl*silver)*fade*power;
}
@fragment fn inkfall(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,69u);
    if q.gain<=0.{return vec4f(0.);}
    let p=turn(q.p,-inkAxis());
    let t=s.orbit.x;
    let top=inkPlume(p,1.,t,0.747*s.lead.y+0.457*s.kit.y);
    let bottom=inkPlume(p,-1.,t,0.827*s.rhythm.x+0.437*s.kit.x);
    let d=abs(p.x-inkStroke(p.y));
    let haze=weaveCloud(3.31*p+vec2f(0.,-0.031*t));
    let grit=dust(p*31.11-vec2f(0.371*t,-0.317*t),t);
    let ground=vec3f(0.014,0.009,0.037)+vec3f(0.051,0.033,0.139)*sq(haze);
    let veil=0.37+0.289*sin(4.731*p.y+0.61*t);
    let f=ground+top/(1.+veil*bottom)+bottom/(1.+(0.77-veil)*top);
    let light=f/(1.+0.349*f);
    return expose(q,light+grit*(0.11+0.73*pin(d,0.33)));
}
