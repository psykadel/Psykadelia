// A vibrating magnetic field raises staggered rows of liquid. Model the
// cross section of each peak directly, then light only the front surface.
fn ferriteRoll()->f32{
    return 0.19*sin(0.31*s.orbit.x+2.37*edition(61.))+0.084*s.pose.x;
}
fn alloyCurve(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let u=1.371*x;
    let wave=0.13*cos(5.1*u-0.63*t)+0.057*sin(11.*u+4.31*z-0.81*t);
    let point=pin(sin(8.43*u+0.63*t+3.31*z),0.352);
    let v=wave-0.327+0.647*z+point*(0.22+0.111*s.pose.w);
    return turn(vec2f(u,v+note*1.31),ferriteRoll());
}
fn ferrofluidFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(alloyCurve(x,z,note),0.487+0.168*cos(5.*x),2.73*x+3.921*z);
}
fn ferrofluidOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let a=TAU*u;
    return alloyCurve(cos(a),0.33+0.31*sin(a),0.19*note+0.13*k+scatter);
}
fn ferriteLamps(n:vec3f,gain:f32,key:f32)->vec3f{
    let eye=normalize(vec3f(0.,0.279,0.947));
    let r=reflect(-eye,n);
    let roll=0.37*s.orbit.x+1.31*edition(61.);
    let sky=r.y+0.171*cos(3.117*r.z+roll);
    let steel=vec3f(0.418,0.539,0.729);
    let streak=pin(sky-0.311,0.119)+0.31*pin(sky-0.577,0.064);
    let core=pin(r.x+0.41,0.164)*pin(r.z-0.344,0.56);
    let hue=0.5+0.5*cos(1.9*r.x+1.23*r.y+key+0.71*roll);
    let chrome=mix(vec3f(1.031,0.053,0.29),vec3f(0.011,0.521,1.41),hue);
    let warm=vec3f(1.67,0.679,0.061);
    let strip=pin(r.x-0.61+0.191*r.y,0.144)*pin(r.y-0.093,0.591);
    let bottom=pin(sky+0.497,0.114)+0.69*pin(sky+0.353,0.054);
    let oil=chrome*(0.049+0.137*abs(r.x)+bottom*(0.34+gain));
    return oil+steel*(0.041+0.446*streak+core*2.616)+warm*strip*(0.927+gain);
}
@fragment fn ferrofluid(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,56u);
    if q.gain<=0.{return vec4f(0.);}
    let t=s.orbit.x;
    let p=turn(q.p,-ferriteRoll());
    let field=0.103*sin(3.71*p.x+0.63*t)+0.079*s.pose.z;
    let aa=fieldPixel();
    let air=weaveCloud(1.23*p+vec2f(0.096*t,0.));
    let blue=vec3f(0.089,0.291,0.743);
    let cherry=vec3f(0.77,0.091,0.063);
    let horizon=pin(p.y-0.311-field,0.366);
    let sky=(blue*pin(p.x+0.69,0.718)+cherry*pin(p.x-0.73,0.873))*(air+0.49);
    let f=vec3f(0.043,0.019,0.091)+sky*horizon+blue*dust(p*21.,t);
    let phase=TAU*s.wheel.x;
    let pole=0.93*sin(0.61*t+edition(61.))+0.29*s.pose.x;
    let strength=satur(0.71*s.rhythm.x+0.66*s.rhythm.z+0.58*s.tone.z);
    // Work front to back. A silhouette partially covers the row behind.
    // Mix their reflections, never their normals. Stop at the first solid.
    var metal=vec3f(0.);
    var through=1.;
    for(var i=7;i>=0;i--){
        let row=f32(i);
        let size=0.249+0.033*row;
        let spacing=0.053+0.11*size;
        let base=0.209-field-0.097*row-0.018*row*row;
        let y=p.y-base;
        if y>4.5*size {continue;}
        let shift=0.107*sin(0.41*t+0.337*row);
        let v=(p.x+shift)/size+0.5*row;
        let col=floor(v+0.5);
        let x=v-col;
        // Even the tallest possible peak narrows towards the tip.
        if (abs(x)*size-2.2*aa)*(1.+0.29*y/size)>size*0.5 {continue;}
        let seed=seedAt(vec2f(col,row));
        let drive=0.5+0.5*sin(phase-0.71*row-1.731*col);
        let tap=min(1.25,amplitude(i32(2.+seed*120.),0));
        let dist=(col-0.5*row)*size-pole;
        let surge=0.51+0.49*cos(2.26*dist+0.649*row-0.571*t);
        let pulse=0.61*drive*s.wheel.w+0.91*tap+0.47*s.chapter.w;
        let magnet=0.179+surge*(0.361+0.39*seed+0.66*pulse)+0.35*pulse;
        let lift=size*(magnet+strength*(0.336+0.693*surge));
        let h=clamp(y/lift,0.,1.);
        let slope=1.37+0.86*satur(magnet)+0.93*strength;
        let taper=1./(1.+slope*h);
        let radius=0.5*taper*sqrt(max(0.,1.-h*h));
        if y>0. && abs(x)>radius+2.2*aa/size {continue;}
        let u=x/max(radius,0.019);
        let z=sqrt(max(0.041,1.-u*u));
        let dy=0.5*taper*(slope*taper*(1.-h*h)+h)/sqrt(max(0.001,1.-h*h));
        let edge=max((abs(x)-radius)*size,y-lift);
        let pad=aa*(1.1+min(1.,dy));
        let mask=1.-smoothstep(-pad,pad,edge);
        let lip=smoothstep(-spacing,0.03,y);
        let w=mask*(1.-smoothstep(0.021,0.091,-y));
        let normal=vec3f(u,dy*size/lift,z);
        let n=normalize(mix(vec3f(0.,1.,0.),normal,lip));
        let occlude=1.-smoothstep(-spacing*0.34,0.,y);
        let weight=max(occlude,w);
        if weight>0. {
            let light=ferriteLamps(n,magnet*lip,seed*1.13*lip*mask+row*0.21);
            let shade=0.139+0.068*row+0.39*h;
            metal+=light*(weight*through*shade);
            through*=1.-weight;
            if through<0.001 {break;}
        }
    }
    return expose(q,metal+through*f);
}
