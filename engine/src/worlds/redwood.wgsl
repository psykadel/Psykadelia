// Lie beneath the trees. Every trunk has the same vanishing point but
// the two groves pass overhead at different distances.
fn redwoodSky()->vec2f{
    let t=s.orbit.x;
    let a=edition(121.)*TAU;
    return vec2f(0.273*sin(0.217*t+a)+0.073*s.poise.x,0.131*cos(0.311*t-a)+0.09*s.poise.y);
}
fn sequoiaHalo(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let a=PI*x+0.391*t+0.937*z;
    let wave=sin(5.*a-1.71*z-0.619*t);
    let u=0.417+0.057*wave+0.051*cos(3.*a+3.1*z+0.211*t);
    let r=u*(1.-0.479*z)+(0.79+0.119*wave)*note;
    return redwoodSky()+turn(vec2f(r,0.),a);
}
fn redwoodFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(sequoiaHalo(x,z,note),0.941-0.281*z,1.73*x+3.93*z);
}
fn redwoodOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return sequoiaHalo(2.*u-1.,k*0.617,0.419*note+scatter);
}

fn liftSequoia(input:Joint,key:vec3u,id:u32)->Joint{
    var j=input;
    let t=s.orbit.x;
    let shot=edition(121.);
    let outer=id>=7u;
    let seed=vec2f(f32(id),shot*97.+13.);
    let breadth=seedAt(seed);
    let height=seedAt(seed+11.71);
    let cant=seedAt(seed+27.81);
    let phase=TAU*(f32(id)+0.31*breadth)/select(7.,16.,outer);
    let a=phase+0.117*t+3.71*shot;
    let ray=vec2f(cos(a),sin(a));
    let root=ray*select(0.871+0.29*cant,1.679+0.791*cant,outer);
    let walk=vec2f(0.129*sin(t*0.247),0.177*cos(t*0.211+shot));
    let u=(j.p.y+1.81)/3.61;
    let drift=sin(0.397*t+TAU*height);
    let breeze=u*u*vec2f(0.139*drift+0.173*s.poise.x,0.149*cos(phase+0.417*t));
    let side=ray.x;
    let seedTone=pitchLight(floor(12.*height)+f32(key.y));
    let high=front(4u,vec4f(0.311*length(j.p.xz)+0.23*u),0.25,0.39,side);
    let low=front(0u,vec4f(0.719*u),0.33,0.631,side);
    j.glow=0.713*low+0.393*seedTone+select(0.,0.713*high,key.x==1u);
    let tilt=5.77*height+a;
    let wood=turn(j.p.xz,tilt)*((0.891+0.411*breadth)*(1.-0.39*smoothstep(0.179,0.679,u)));
    let d=0.041+u*(0.79+0.413*height);
    let floorPoint=root+wood+walk+breeze;
    let plane=redwoodSky()+floorPoint*(0.407/d);
    let depth=2.61-4.17*d;
    j.p=vec3f(plane*0.583*(1.-0.249*depth),depth);
    j.n=vec3f(turn(j.n.xz,tilt),-j.n.y);
    return j;
}

fn sequoiaBark(x:CarvedCorner,rim:f32,r:vec3f)->vec3f{
    let p=x.local;
    let t=s.orbit.x;
    let high=smoothstep(-1.57,1.89,p.y);
    let air=smoothstep(-1.337,1.93,x.pos.z);
    let dark=vec3f(0.029,0.013,0.059);
    let mist=vec3f(0.111,0.093,0.789);
    let sun=vec3f(1.93,0.773,0.197);
    let fire=vec3f(1.171,0.211,0.037);
    let moss=vec3f(0.017,1.31,0.257);
    let light=0.5+0.5*sin(0.337*t+0.971*r.y+3.41*high);
    let n=normalize(x.normal);
    let wash=satur(0.5+0.49*dot(n,vec3f(0.711,0.751,-0.071)));
    let cloud=mist*(0.057+0.131*light);
    var c=dark;
    if x.finish<=1u {
        let grain=73.11*p.x+67.7*p.z+3.1*sin(7.3*p.y);
        let band=sin(grain+1.29*sin(137.*p.z+1.93*p.y));
        let line=sin(3.11*grain+9.17*p.y+0.73*band);
        let mossy=pin(band-0.439*line,0.39);
        let ember=pin(line-0.681,0.17)*sq(band);
        let bark=mix(dark,fire,0.129+0.101*band)*wash;
        c+=bark+sun*(0.17*ember+0.239*sq(rim)+0.021)*wash;
        let vein=pin(line-0.39*band,0.129)*pin(band,0.61);
        let spark=pin(sin(13.71*p.y-1.73*t+3.41*band),0.191);
        let sap=mix(vec3f(0.077,0.471,1.771),moss,light)*vein*(0.119+1.71*spark+0.439*x.aura);
        c+=sap+sun*sq(x.aura)*(0.113+1.33*mossy);
    }else{
        let leaf=0.5+0.49*sin(2.73*x.pos.x-3.93*x.pos.y+1.937*high+0.79*t);
        let nectar=mix(vec3f(0.319,0.019,0.579),vec3f(0.019,0.937,1.19),leaf);
        let gold=mix(moss,sun,select(0.07,0.479,x.finish==8u));
        let needles=sq(sin(117.*p.z+77.*p.x-69.*p.y));
        let tint=mix(nectar,gold,smoothstep(0.49,0.881,wash));
        c+=tint*(0.119+0.71*needles+1.39*x.aura)*(0.31+0.431*wash+0.49*rim);
    }
    return mix(cloud,c,0.739+0.261*air);
}

@fragment fn redwood(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,116u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let d=p-redwoodSky();
    let h=length(d);
    let ray=d/max(0.007,h);
    let fog=weaveCloud(2.73*p+vec2f(0.083,-0.17)*t);
    let layers=weaveCloud(7.71*p+2.93*fog+0.117*t);
    let gold=vec3f(1.817,0.491,0.091);
    let blue=vec3f(0.191,0.051,0.711);
    let green=vec3f(0.019,0.739,0.571);
    let roll=turn(ray,0.119*t+0.091*fog);
    let gleam=noise2(19.3*roll+0.137*t);
    let narrow=noise2(37.1*roll+0.237*t);
    let rays=sq(gleam)*(0.117+0.793*narrow);
    let glow=pin(h,0.879);
    let dawn=pin(h,0.117);
    let sky=mix(blue,green,smoothstep(0.413,0.619,layers));
    var c=sky*(0.171+fog)*(0.311+0.739*glow)+gold*dawn*(1.493+s.lead.y);
    c=inlay(0.583*p,116u,c);
    // Integrate light through the runtime crown. Each shaft moves with
    // the gap that cast it as we drift beneath different trees.
    let layer=select(1,0,116u==u32(min(s.chapter.x,s.chapter.y)));
    let axis=vec2f(0.2915,-0.2915)/PLATE;
    let start=0.5+redwoodSky()*axis;
    let stem=0.379*d*axis;
    var open=0.;
    for(var i=0;i<8;i++){
        let tap=start+stem*(0.231+0.193*f32(i));
        open+=1.-textureSampleLevel(projections,tileGrid,tap,layer,0.).a;
    }
    let shaft=glow*(0.11+0.857*fog)*(0.39*rays+(0.079+gleam)*open*0.091);
    let fringe=pin(h-0.211-0.039*(roll.x+2.*roll.y),0.069);
    let crown=pin(h-0.291+0.071*fog,0.063);
    c+=green*0.27*fog*crown+blue*fringe*0.511+gold*(0.37+rays)*pin(h,0.071);
    let violet=vec3f(0.493,0.013,1.113);
    let prism=mix(violet,gold,smoothstep(0.251,0.79,gleam));
    c+=prism*(0.41+0.611*s.lead.y)*(shaft+0.17*dawn)+sky*glow*fog*0.137;
    c+=green*dust(p*7.73+vec2f(0.27,-0.419)*t,t)*(0.911+1.37*s.kit.z);
    let flare=glow*smoothstep(0.11,0.71,s.view.w);
    let circle=pin(h-0.397,0.217);
    let shade=(1.-0.31*flare)*(1.-0.47*circle);
    return expose(q,c*shade/(1.+(0.291+0.247*flare)*c));
}
