// An optically thin shroud surrounds a hot tilted disc. One sky direction
// can see the top and the underside of the same disc, half a turn apart.
@group(0) @binding(18) var lightPath:texture_2d<f32>;

fn accretionAxis()->f32 {
    return 0.27*sin(0.173*s.orbit.x+2.13*edition(216.))+0.131*s.pose.x;
}
fn accretionScale()->f32 {
    return 0.137+0.013*s.rhythm.x+0.013*sin(0.37*s.orbit.x);
}
fn accretionFold(x:f32,z:f32,note:f32)->Fold {
    // History follows the outer arc of the upper image.
    let v=x*1.8*(1.+0.47*z);
    let r=accretionScale()*(3.39+1.13*note+2.31*z);
    let y=1.071*r*exp(-1.13*sq(v/r))+0.157*sqrt(0.091+v*v)+0.29*z;
    return Fold(turn(vec2f(v,y),accretionAxis()),0.53-0.37*z,2.31*x+2.71*z);
}
fn accretionOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u+0.43*s.orbit.x;
    let r=accretionScale()*(2.61+0.39*k+0.39*note)+scatter;
    return r*vec2f(cos(a),sin(a));
}

// See geodesics.rs. Two inverse radii and the sine and cosine of the
// distant sky angle. Manual interpolation works on unfilterable float
// textures and preserves precision in narrow strands at the inner edge.
struct OrbitFootprint { path:vec4f, width:vec2f }
fn lensOrbit(b:f32,phi:f32,aa:f32,slope:f32)->OrbitFootprint {
    let db=b-2.598076211;
    let x=137.+85.*sign(db)*sqrt(abs(db));
    let coord=clamp(vec2f(x,phi*(128./PI)),vec2f(0.),vec2f(511.,128.));
    let ij=min(vec2i(coord),vec2i(510,127));
    let uv=coord-vec2f(ij);
    let a=textureLoad(lightPath,ij,0);
    let b0=textureLoad(lightPath,ij+vec2i(1,0),0);
    let c=textureLoad(lightPath,ij+vec2i(0,1),0);
    let d=textureLoad(lightPath,ij+vec2i(1,1),0);
    let path=mix(mix(a,b0,uv.x),mix(c,d,uv.x),uv.y);
    // How much of a radial strand does one screen pixel cover?
    // Reuse the four texels to differentiate both distorted images.
    let dx=mix(b0.xy-a.xy,d.xy-c.xy,uv.y);
    let dy=mix(c.xy-a.xy,d.xy-b0.xy,uv.x);
    let dbu=abs(dx)*(42.5*inverseSqrt(max(0.0001,abs(db))));
    let dphi=abs(dy)*(128./PI*slope/b);
    let width=aa*(dbu+dphi)/max(vec2f(0.001),path.xy*path.xy);
    return OrbitFootprint(path,width);
}

// Differential rotation. The flow speeds up as r^(-3/2). Overlap
// two short exposures so the texture cannot wind up indefinitely.
fn gasSwirl(unit:vec2f,r:f32,phase:f32)->vec2f {
    let speed=29.7/(r*sqrt(r));
    let flow=turn(unit,(phase-0.5)*speed+0.73*r);
    let pos=flow*r;
    let whirl=noise3(vec3f(1.37*flow,2.31*r));
    let eddy=noise3(vec3f(2.71*flow,4.13*r+1.47*whirl));
    let stream=0.73*whirl+0.53*eddy-0.53;
    let line=noise3(vec3f(0.81*pos,r*9.11+2.31*stream));
    let fire=pin(line-0.617,0.093);
    return vec2f(0.61*eddy+0.39*whirl,fire);
}

fn plasmaDisc(sky:vec3f,u:f32,foot:f32,dir:vec2f,beat:vec3f,t:f32,energy:f32)->vec3f {
    if u>=0.37 || u<=0.051 {return sky;}
    let r=1./u;
    let inward=smoothstep(0.051,0.193,u);
    let fade=smoothstep(0.051,0.081,u)*(1.-smoothstep(0.317,0.37,u));
    let f=fract(t/5.39);
    let a=gasSwirl(dir,r,f);
    let b=gasSwirl(dir,r,fract(f+0.5));
    let w=vec2f(5.13,14.31)*foot;
    let transfer=1./(vec2f(1.)+w*w);
    let gas=mix(vec2f(0.47,0.131),mix(a,b,sq(cos(PI*f))),transfer);
    let doppler=1./(1.+0.79*dir.x*sqrt(0.5/(r-1.)));
    let stream=gas.y*(0.37+0.63*inward);
    let flare=pin(r-3.271,0.093+0.39*foot)*transfer.x;
    let red=vec3f(1.27,0.107,0.011);
    let saffron=vec3f(1.91,0.691,0.091);
    let ice=vec3f(1.57,1.47,1.379);
    let dye=mix(red,saffron,satur(0.61*gas.x+0.61*inward+0.23*dir.y));
    let color=mix(dye,vec3f(0.71,1.19,1.67),0.61*inward*smoothstep(1.19,1.51,doppler));
    let current=0.141+0.37*inward+0.51*stream+0.239*flare;
    let heat=ice*(flare+stream)*sq(gas.x)*(0.51+beat.z);
    let shock=1.+0.61*beat.x+0.73*beat.y+0.31*energy;
    let plasma=(color*current*sq(0.27+gas.x)+heat)*sq(doppler)*shock;
    return mix(sky,plasma,fade);
}

@fragment fn accretion(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,211u);
    if q.gain<=0. {return vec4f(0.);}
    let scale=accretionScale();
    let p=turn(q.p,-accretionAxis())/scale;
    let b=max(0.0001,length(p));
    let to=p/b;
    let tilt=0.221+0.107*sin(0.23*s.orbit.x+1.71*edition(216.))+0.039*s.chord.x;
    let inclination=sin(tilt);
    let angle=atan2(inclination,-to.y*cos(tilt));
    let radial=vec2f(to.x*inclination,-to.y);
    let unit=radial*inverseSqrt(max(1e-7,dot(radial,radial)));
    let aa=fieldPixel()/scale;
    let slope=inclination*cos(tilt)*abs(to.x)/max(0.0001,dot(radial,radial));
    let ray=lensOrbit(b,angle,aa,slope);
    let path=ray.path;
    let t=s.orbit.x;
    let delta=b-2.598076211;
    let pan=tanh(p.x*scale);
    let level=height(127.*(0.5+0.47*pan),0);
    let kick=front(0u,vec4f(0.069*abs(delta)),0.31,0.43,pan);
    let snare=front(2u,vec4f(0.37-0.29*to.y),0.29,0.39,pan);
    let glint=front(4u,vec4f(0.57*abs(to.x)),0.31,0.31,pan);
    let strike=vec3f(kick,snare,glint);
    let night=vec3f(0.001,0.002,0.019);
    let violet=vec3f(0.111,0.057,0.291);
    let cyan=vec3f(0.067,0.39,0.531);
    let hot=vec3f(1.71,0.31,0.069);
    let white=vec3f(1.71,1.27,0.79);
    var c=night;
    if delta>0. {
        let sky=to*(2.21*path.z+0.57*path.z*path.w+0.051*b);
        let knots=weaveCloud(sky*3.17+0.071*t);
        let cloud=weaveCloud(sky*6.71+knots);
        let filaments=pin(cloud-0.39,0.117);
        let stars=dust(13.71*sky,t)+0.57*dust(23.71*sky,t);
        let veil=smoothstep(0.,2.13,delta);
        c+=(violet*cloud+cyan*sq(knots)*filaments)*sq(knots)*veil;
        c+=vec3f(0.793,1.17,1.47)*stars*sq(veil)*(0.81+glint);
    }
    c=plasmaDisc(c,path.y,ray.width.y,-unit,strike,t,level);
    c=plasmaDisc(c,path.x,ray.width.x,unit,strike,t,level);
    let ring=pin(delta,0.013+aa*0.53);
    let rays=pin(delta,0.17)*smoothstep(-0.091,0.173,delta);
    let occult=1.-0.91*smoothstep(-0.07,0.13,-to.y);
    let light=occult*(0.63-0.33*to.x+0.37*s.kit.z+0.47*level);
    c+=(white*ring+hot*rays*0.53)*light*(0.71+kick+glint);
    return expose(q,c);
}
