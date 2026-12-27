// In the hours after a giant impact, a second molten body pulls away.
// A stream of debris winds towards the new moon. The hot side of each
// satellite faces the incandescent limb of the larger body.
fn theiaTilt()->f32 {
    return 0.17*sin(0.31*s.orbit.x+1.37*edition(207.))+0.13*s.pose.x;
}
fn theiaNeck(x:f32)->f32 {
    let bend=0.71+0.13*sin(TAU*s.wheel.z/8.);
    return -0.237+0.29*x+bend*cos(1.93*(x-0.13));
}
fn theiaMoon()->vec2f {
    let x=0.731+0.173*cos(0.37*s.orbit.x+edition(207.));
    return vec2f(x,theiaNeck(x));
}
fn theiaFold(x:f32,z:f32,note:f32)->Fold {
    let u=1.43*x+0.31;
    let d=theiaNeck(u)+0.13+0.31*note+0.57*z;
    let p=turn(vec2f(u,d),theiaTilt());
    return Fold(p,0.57-0.39*z,2.31*x-1.71*z);
}
fn theiaOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    let r=0.23+0.17*k+0.13*note+scatter;
    let p=theiaMoon()+vec2f(r*cos(a),0.87*r*sin(a));
    return turn(p,theiaTilt());
}

// Cracks between cooling rafts. Track the two closest moving patches
// and expose magma where their edges meet.
fn theiaRafts(v:vec2f)->vec2f {
    let cell=floor(v);
    var near=vec2f(7.);
    for(var j=-1;j<=1;j++) {
        for(var i=-1;i<=1;i++) {
            let p=cell+vec2f(f32(i),f32(j));
            let id=seedAt(p);
            let offset=0.19+0.61*fract(vec2f(137.31,53.71)*id);
            let delta=p+offset-v;
            let d=dot(delta,delta);
            near=vec2f(min(near.x,d),min(near.y,max(near.x,d)));
        }
    }
    return sqrt(near);
}

// A rolling crust. The smaller body stays molten while the surface
// of the larger one breaks apart along its cooling fronts.
fn theiaBody(p:vec2f,r:f32,sun:vec2f,t:f32,brightness:vec3f,aa:f32,behind:vec3f)->vec3f {
    let ink=vec3f(0.003,0.007,0.029);
    let night=vec3f(0.021,0.041,0.191);
    let rock=vec3f(0.241,0.033,0.019);
    let red=vec3f(1.53,0.051,0.003);
    let warm=vec3f(1.73,0.39,0.013);
    let fire=vec3f(1.71,1.17,0.41);
    let off=length(p)-r;
    let v=p/r;
    let light=satur(0.37+0.73*dot(v,sun));
    let halo=pin(off,r*0.091);
    let fall=pin(off,r*0.319);
    let sky=behind+red*halo*light*(0.21+brightness.x)+night*fall;
    if off>aa {return sky;}
    let z=sqrt(satur(1.-dot(v,v)));
    let tilt=turn(vec2f(v.x,z),0.13*t);
    let pos=vec2f(tilt.x-0.51*tilt.y,v.y+0.47*tilt.y);
    let crust=weaveCloud(3.71*pos-0.037*t);
    let island=weaveCloud(7.31*pos+crust+vec2f(0.071*t,0.));
    let tear=weaveCloud(21.31*pos+1.73*island);
    let stone=weaveCloud(67.31*pos+1.13*tear);
    let ridge=0.61*island+0.39*crust+0.119*(tear-0.5);
    let hit=brightness.x;
    let small=1.-smoothstep(0.31,0.53,r);
    let molten=1.-smoothstep(0.31,0.49,ridge-0.11*sq(light)-0.017*hit-0.117*small);
    let pair=theiaRafts(5.71*pos+0.53*vec2f(island,crust)+0.119*tear);
    let seam=pin(pair.y-pair.x,0.021+0.47*aa/r);
    let crack=seam*(0.47+0.57*hit)*sq(0.19+tear)*(1.-small);
    let heat=pin(ridge-0.437,0.013);
    let lava=mix(red,mix(warm,fire,small),tear)*sq(0.31+stone)*(0.43+0.31*hit);
    let terminator=0.41+0.17*small+0.67*light-0.091*z;
    let ash=ink+night*sq(stone)+rock*sq(tear);
    let fissure=fire*heat*sq(tear)*(0.31+0.47*brightness.y);
    let erupt=mix(ash,lava,molten)+fissure+warm*crack;
    let rim=pin(off,0.009*r+aa);
    let corona=mix(night,red,light)*sq(1.-z);
    let surface=erupt*sq(terminator)+corona+fire*rim*sq(light)*(0.71+brightness.z)+fire*sq(crack)*0.47;
    return mix(surface,sky,smoothstep(-aa,aa,off));
}

fn theiaDust(p:vec2f,t:f32,aa:f32)->vec2f {
    var chunks=vec2f(0.);
    for(var i=0;i<6;i++) {
        let n=f32(i);
        let count=5.71+2.31*n;
        let speed=0.093+0.057*n;
        let w=count*(p.x-speed*t)+n*1.37;
        let id=seedAt(vec2f(floor(w),n));
        let v=fract(w)-0.5;
        let x=p.x-v/count;
        let bias=(0.39+0.093*n)*(id-0.5);
        let center=theiaNeck(x)+bias+0.071*cos(1.73*t+31.7*id);
        let local=turn(vec2f(v/count,p.y-center),2.71*t+71.*id);
        let u=abs(local);
        let radius=(0.41+id)*0.139/count;
        let chip=max(0.61*u.x+0.91*u.y,0.91*u.x+0.29*u.y)-radius;
        let outline=1.-smoothstep(-aa,aa,chip);
        let edge=pin(chip,0.31*radius+0.43*aa);
        let tint=0.39+0.691*smoothstep(-radius,radius,local.x);
        let fade=1.-smoothstep(0.31,0.5,abs(v));
        chunks+=vec2f(outline,edge*tint)*fade;
    }
    return chunks;
}

@fragment fn theia(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,202u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let aa=fieldPixel();
    let p=turn(q.p,-theiaTilt());
    let pan=tanh(p.x);
    let ink=vec3f(0.003,0.007,0.027);
    let blue=vec3f(0.019,0.131,0.39);
    let purple=vec3f(0.21,0.019,0.291);
    let rust=vec3f(0.57,0.031,0.011);
    let red=vec3f(1.61,0.119,0.003);
    let gold=vec3f(1.77,0.671,0.047);
    let light=vec3f(1.67,1.51,1.23);
    let sun=vec2f(-0.673,-0.471);
    let moon=theiaMoon();
    let impact=vec2f(-0.337,theiaNeck(-0.337));
    let d=length(p-impact);
    let x=p.x-impact.x;
    let y=p.y-theiaNeck(p.x);
    let u=vec2f(x,y);
    let fire=front(0u,vec4f(0.57*d),0.27,0.39,pan);
    let hit=front(2u,vec4f(0.61*abs(x)),0.31,0.39,pan);
    let dustHit=front(4u,vec4f(0.53*abs(y)),0.23,0.27,pan);
    let note=height(127.*satur(0.5+0.37*p.x),0);
    let power=vec3f(fire+0.21*note,hit,dustHit);
    let cloud=weaveCloud(2.31*p+vec2f(0.031*t,0.));
    let veil=weaveCloud(4.71*p+cloud);
    var c=ink+(blue*cloud+purple*veil)*sq(veil);
    c+=light*(dust(11.73*p,t)+0.53*dust(23.71*p,t))*(0.53+dustHit);
    let smoke=weaveCloud(vec2f(3.17*x-0.39*t,11.71*y));
    let flow=weaveCloud(vec2f(5.71*x-1.13*t,17.31*y)+1.37*smoke);
    let storm=weaveCloud(vec2f(7.31*x-2.13*t,59.31*y)+0.79*flow);
    let spread=0.051+0.091*sq(cos(2.71*x))+0.043*note;
    let edge=y+0.237*(smoke-0.5)+0.091*(flow-0.5);
    let sheet=pin(edge,spread);
    let filament=pin(edge+0.11*(storm-0.5),0.013);
    let fade=smoothstep(-0.23,0.13,x)*(1.-smoothstep(1.39,2.29,x));
    c+=(red*sheet+gold*filament)*(0.47+0.53*fire+0.31*hit)*sq(0.29+storm)*fade;
    c+=rust*pin(y,0.391)*smoke*fade;
    let clasts=theiaDust(p,t,aa)*fade;
    c=mix(c,ink,satur(clasts.x));
    c+=gold*clasts.y*(0.53+dustHit);
    c=theiaBody(p-sun,0.77,normalize(impact-sun),t,power,aa,c);
    c=theiaBody(p-moon,0.211,normalize(impact-moon),-t,power,aa,c);
    let scar=pin(d,0.149)*(0.83+hit+fire);
    let flare=pin(p.y-impact.y,0.007)*pin(x,0.57);
    c+=light*scar*sq(0.47+flow)+gold*flare*(0.39+fire);
    c+=light*dust(u*vec2f(21.31,43.71)-vec2f(11.37*t,0.),t)*pin(y,0.19)*(0.53+dustHit);
    return expose(q,c);
}
