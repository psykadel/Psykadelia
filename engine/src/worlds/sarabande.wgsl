// A penchée in canon. Build each silhouette up from the planted toe.
// The lifted leg counterbalances the reaching arm as the spine tips,
// and the two ends of the live spectrum stay with toe and fingertips.
struct SarabandePose {
    foot:vec2f, ankle:vec2f, knee:vec2f, hip:vec2f,
    thigh:vec2f, heel:vec2f, toe:vec2f, waist:vec2f, chest:vec2f,
    elbow:vec2f, palm:vec2f, tip:vec2f, nape:vec2f, tilt:f32, breath:f32,
}
fn sarabandePose(offset:f32)->SarabandePose {
    let t=s.orbit.x;
    let phrase=TAU*s.wheel.z/4.+1.37*edition(178.)-offset;
    let breath=0.5+0.49*cos(phrase);
    let open=0.43+1.69*breath+0.17*s.poise.y;
    let tilt=0.17+0.79*sq(breath)+0.053*s.pose.x;
    let bend=0.23*(1.-breath)+0.057*s.pose.z;
    let lift=0.31+0.11*sin(0.31*t)+0.071*s.lead.z;
    let foot=vec2f(0.039,-0.791);
    let ankle=foot+turn(vec2f(0.,0.147),0.19+0.43*bend);
    let knee=ankle+turn(vec2f(0.,0.331),-bend);
    let hip=knee+turn(vec2f(0.,0.357),bend+0.17*breath);
    let thigh=hip+turn(vec2f(0.,-0.357),-open);
    let heel=thigh+turn(vec2f(0.,-0.331),-open-0.091-0.23*(1.-breath));
    let toe=heel+turn(vec2f(0.,-0.147),-open+0.11);
    let waist=hip+turn(vec2f(0.,0.193),-tilt-0.039);
    let chest=waist+turn(vec2f(0.,0.211),-tilt+0.13);
    let nape=chest+turn(vec2f(0.,0.173),-tilt-0.17);
    let reach=lift-tilt*0.79+0.13*sin(phrase);
    let elbow=chest+turn(vec2f(0.243,0.),reach-0.093);
    let palm=elbow+turn(vec2f(0.213,0.),reach+0.13);
    let tip=palm+turn(vec2f(0.141,0.),reach+0.27);
    return SarabandePose(foot,ankle,knee,hip,thigh,heel,toe,waist,chest,
                         elbow,palm,tip,nape,tilt,breath);
}
fn sarabandeFold(x:f32,z:f32,note:f32)->Fold {
    let a=sarabandePose(0.);
    let u=0.5+0.5*x;
    let centre=bezierTrail(a.toe,a.hip-vec2f(0.21,0.73),a.hip-vec2f(-0.57,1.31),a.tip,u);
    let pull=vec2f(0.47*x,-0.47-0.19*cos(4.31*x+0.37*s.orbit.x))*z;
    let p=centre+pull+vec2f(0.29*x,-0.37)*note;
    return Fold(p,0.59-0.27*z,5.31*x+1.37*z);
}
fn sarabandeOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=sarabandePose(0.);
    let v=bezierTrail(a.toe,vec2f(-1.91,0.89),vec2f(0.61,1.47),a.tip,u);
    return v+vec2f(0.,0.31*k+0.17*note+scatter);
}
fn sarabandeLimb(p:vec2f,hip:vec2f,knee:vec2f,heel:vec2f,toe:vec2f,w:f32)->f32 {
    let calf=mix(knee,heel,0.39);
    let thigh=taperedStroke(p,hip,knee,0.097*w,0.041*w);
    let upper=taperedStroke(p,knee,calf,0.039*w,0.047*w);
    let shin=taperedStroke(p,calf,heel,0.047*w,0.021*w);
    let shoe=taperedStroke(p,heel,toe,0.029*w,0.017*w);
    return roundJoin(roundJoin(thigh,upper,0.031),min(shin,shoe),0.017);
}
fn sarabandeArm(p:vec2f,root:vec2f,elbow:vec2f,palm:vec2f,tip:vec2f)->f32 {
    let arm=taperedStroke(p,root,elbow,0.051,0.027);
    let wrist=taperedStroke(p,elbow,palm,0.031,0.017);
    let hand=taperedStroke(p,palm,tip,0.023,0.004);
    let finger=mix(palm,tip,0.63)+vec2f(0.,0.013);
    let thumb=taperedStroke(p,palm,finger,0.013,0.004);
    return roundJoin(roundJoin(arm,wrist,0.023),min(hand,thumb),0.013);
}
fn sarabandeFigure(p:vec2f,a:SarabandePose)->f32 {
    let support=sarabandeLimb(p,a.hip,a.knee,a.ankle,a.foot,1.);
    let extension=sarabandeLimb(p,a.hip,a.thigh,a.heel,a.toe,1.);
    let legs=roundJoin(support,extension,0.039);
    let back=taperedStroke(p,a.hip,a.waist,0.117,0.073);
    let torso=taperedStroke(p,a.waist,a.chest,0.071,0.091);
    let neck=taperedStroke(p,a.chest,a.nape,0.053,0.037);
    let body=roundJoin(min(back,torso),neck,0.039);
    let spine=roundJoin(legs,body,0.053);
    let face=turn(p-a.nape,a.tilt*0.53-0.17);
    let head=oval(face-vec2f(-0.009,0.017),vec2f(0.083,0.089));
    let chin=oval(face-vec2f(0.043,-0.051),vec2f(0.033,0.043));
    let mouth=oval(face-vec2f(0.073,-0.047),vec2f(0.011,0.013));
    let nose=taperedStroke(face,vec2f(0.061,0.019),vec2f(0.093,-0.023),0.013,0.004);
    let knot=length(face-vec2f(-0.083,0.063))-0.043;
    let jaw=roundJoin(head,min(chin,mouth),0.019);
    let skull=roundJoin(jaw,min(nose,knot),0.011);
    let arm=sarabandeArm(p,a.chest,a.elbow,a.palm,a.tip);
    let arc=0.91-0.81*a.breath;
    let elbow=a.chest+turn(vec2f(-0.243,0.),arc);
    let palm=elbow+turn(vec2f(-0.213,0.),arc-0.53);
    let tip=palm+turn(vec2f(-0.141,0.),arc-0.91);
    let far=sarabandeArm(p,a.chest,elbow,palm,tip);
    return roundJoin(roundJoin(skull,spine,0.037),min(arm,far),0.027);
}

@fragment fn sarabande(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,173u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let aa=fieldPixel();
    let a=sarabandePose(0.);
    let ink=vec3f(0.009,0.003,0.033);
    let indigo=vec3f(0.13,0.031,0.51);
    let rose=vec3f(0.93,0.057,0.17);
    let apricot=vec3f(1.31,0.51,0.17);
    let pearl=vec3f(1.39,1.19,0.79);
    let ice=vec3f(0.071,0.61,1.19);
    let stage=q.p.y-a.foot.y;
    let grain=weaveCloud(q.p*vec2f(7.31,71.)+vec2f(0.,0.31*t));
    let echo=smoothstep(0.,0.11,-stage);
    let p=vec2f(q.p.x+0.071*(grain-0.5)*echo,abs(stage)+a.foot.y);
    let shaft=p.x+0.39*p.y+0.17*cos(0.41*t);
    let cloud=weaveCloud(3.37*p+vec2f(-0.21*t,0.31));
    let wave=sin(17.1*shaft+3.13*cloud+0.61*t);
    let silk=weaveCloud(vec2f(9.11*shaft+0.17*wave,p.y));
    let beam=pin(shaft,0.47);
    let light=pin(length(p-a.chest),0.59);
    let key=front(0u,vec4f(0.39*abs(shaft)),0.29,0.51,tanh(p.x));
    let note=height(127.*satur(0.79*abs(p.x)),0);
    var c=ink+indigo*sq(silk)+rose*sq(cloud)*(0.37+0.53*beam);
    c+=apricot*beam*silk*(0.31+0.71*key)+pearl*light*(0.31+0.47*cloud);
    c+=ice*pin(wave,0.21)*sq(silk)*(0.21+note);
    c+=pearl*dust(13.*p+vec2f(0.19*t,0.37*t),t)*(0.43+1.71*note);
    // Two smaller figures perform the same line one and two bars
    // behind. Their pools of light answer the corresponding channel.
    let x=abs(p.x);
    if x>0.31 {
        let side=sign(p.x);
        let lag=select(0.5*PI,PI,side>0.);
        let pair=sarabandePose(lag);
        let scale=0.57+0.043*side;
        let v=vec2f(1.11-x,p.y+0.037)/scale;
        let call=front(2u,vec4f(0.37*abs(x-1.11)),0.31,0.47,0.81*side);
        let pan=0.5+0.47*side*s.stereo.x;
        let spot=pin(length(v),0.87);
        let floorLine=pin(v.y-pair.foot.y,0.031);
        let dd=sarabandeFigure(v,pair);
        let fill=1.-smoothstep(-aa,3.1*aa,dd);
        let screen=smoothstep(0.31,0.53,x);
        let colour=mix(ice,apricot,0.5+0.37*side);
        let pool=spot*colour*(0.39+0.29*pan+0.47*call+0.39*floorLine);
        let edge=colour*pin(dd,0.013)*(0.21+0.37*call+0.19*pan);
        c=mix(c,mix(c+pool,ink+indigo*0.071,0.83*fill)+edge,screen);
    }
    let d=sarabandeFigure(p,a);
    let edge=pin(d,0.004+0.31*aa);
    c=mix(ink+indigo*0.17*sq(silk),c,smoothstep(-aa,aa,d));
    c+=mix(ice,pearl,beam)*edge*(0.29+0.53*note);
    // The hem trails one gesture behind the hip. Its loose threads
    // brighten from the waist down in response to high percussion.
    let u=a.hip-p;
    let drag=u.y+0.63*u.x*a.breath-0.13*sin(5.3*u.x+0.49*t)*u.x;
    let r=length(u);
    let width=0.11+0.53*r;
    let along=(u.x-0.57*drag)/width;
    let panel=max(abs(along)-1.,-drag-0.057);
    let limit=0.49+0.17*along+0.073*sin(7.31*along-0.71*t);
    let pleat=0.5+0.47*sin(17.*along+11.3*r-0.47*t);
    let gown=smoothstep(-0.019,0.03,limit-r)*(1.-smoothstep(-0.11,0.073,panel));
    let strike=front(4u,vec4f(0.83*r),0.19,0.29,tanh(p.x));
    c+=gown*(rose+indigo*pleat)*(0.23+0.21*pleat+0.61*strike);
    c+=pearl*gown*pin(limit-r,0.011)*(0.41+note);
    c+=apricot*pin(stage,0.007)*(0.17+key);
    return expose(q,c*mix(1.,0.13+0.47*grain,echo));
}
