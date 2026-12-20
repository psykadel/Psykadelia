// An inclined ring plane and a gas giant. A moon stirs the near edge.
// Light grazes the bands, casting a slanted shadow across the night side.
struct Giant { center:vec2f, radius:f32, tilt:f32, sine:f32, moon:f32 }
fn ringSystem()->Giant {
    let t=s.orbit.x;
    let ed=edition(59.)*2.39;
    let u=sin(0.263*t+ed);
    let r=0.626+0.053*cos(0.36*t+ed)+0.036*s.tone.x;
    let pos=vec2f(0.33*u+0.073*s.pose.x,-0.071+0.079*sin(0.37*t));
    let tilt=0.36*cos(0.31*t+ed)+0.16;
    let sine=0.326+0.094*sin(0.371*t)+0.061*s.poise.y;
    return Giant(pos,r,tilt,sine,0.57*t+ed);
}
fn ringWake(a:f32,g:Giant)->f32{
    let offset=a-g.moon;
    let surge=0.081*s.chapter.w+0.073*s.tone.x;
    let crest=pin(sin(0.5*offset),0.168);
    return (0.109+surge)*crest*sin(13.*offset)+0.049*sin(3.*a-0.56*s.orbit.y);
}
fn icyRing(g:Giant,a:f32,r:f32,z:f32,note:f32)->vec2f {
    let d=vec2f(cos(a),g.sine*sin(a));
    let p=r*d+vec2f(0.,ringWake(a,g)-note*(0.48-0.49*sin(a))+0.117*z);
    return g.center+turn(p*g.radius,g.tilt);
}
fn cassiniFold(x:f32,z:f32,note:f32)->Fold{
    let g=ringSystem();
    let a=x*PI-PI*0.5+0.311*sin(0.31*s.orbit.x);
    let orbit=2.04-0.78*z+note*0.79;
    let pos=icyRing(g,a,orbit,z,note);
    let back=smoothstep(-0.07,0.41,sin(a))*(1.-smoothstep(0.58,1.04,abs(cos(a)*orbit)));
    return Fold(pos,0.711-0.639*back,0.71+2.91*x+1.71*z);
}
fn cassiniOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let g=ringSystem();
    let a=-PI*u+0.021;
    return icyRing(g,a,1.56+0.46*k+scatter,0.21*k,note*0.47);
}
fn iceBands(r:f32,a:f32)->vec2f{
    let ice=0.09+0.73*noise2(vec2f(79.31*r,77.))
        +0.17*cos(151.*r+a)+0.094*cos(311.*r);
    let bounds=smoothstep(1.147,1.24,r)*(1.-smoothstep(2.13,2.169,r));
    let gap=0.96*stroke(r-1.841,0.056,0.021)+0.81*stroke(r-1.42,0.014,0.009);
    return vec2f(satur(ice),bounds*(1.-gap));
}
fn gasBands(n:vec3f,axis:vec3f,sun:vec3f,g:Giant)->vec3f{
    let t=s.orbit.x;
    let y=dot(n,axis);
    let spin=vec2f(n.x-0.31*t,7.*y);
    let plume=weaveCloud(spin*vec2f(2.51,3.11));
    let storm=vec2f(0.58*sin(0.41*t),0.239);
    let delta=(vec2f(n.x,y)-storm)*vec2f(0.39,1.);
    let swirl=pin(length(delta),0.087);
    let drift=y+0.086*plume+0.056*swirl*sin(119.*length(delta)+1.21*t);
    let band=0.41+0.293*cos(23.7*drift)+0.109*cos(84.1*drift+0.67)
        +0.139*noise2(vec2f(247.*drift,18.3));
    let ink=mix(vec3f(0.291,0.077,0.298),vec3f(1.46,0.647,0.221),satur(band));
    let foam=vec3f(1.343,1.037,0.61)*smoothstep(0.61,0.84,band);
    let spot=vec3f(0.949,0.106,0.083)*swirl;
    let lambert=max(0.,dot(n,sun));
    let grazing=sq(1.-n.z);
    let shadowDistance=-y/dot(sun,axis);
    let crossing=n+sun*shadowDistance;
    let shade=iceBands(length(crossing),0.);
    let occlusion=shade.y*(0.26+0.67*shade.x)*smoothstep(0.,0.07,shadowDistance);
    let amber=(ink+foam+spot)*(0.063+lambert*(1.-occlusion));
    let blue=vec3f(0.103,0.479,0.943);
    return amber+blue*(0.63*grazing+0.146*plume)+vec3f(0.919,0.613,0.271)*grazing*lambert;
}
@fragment fn cassini(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,54u);
    if q.gain<=0.{return vec4f(0.);}
    let g=ringSystem();
    let t=s.orbit.x;
    let p=turn(q.p-g.center,-g.tilt)/g.radius;
    let sun=normalize(vec3f(-0.87,0.461,0.24));
    let r=length(p);
    let axis=vec3f(0.,sqrt(1.-g.sine*g.sine),g.sine);
    let n=vec3f(p,sqrt(max(0.,1.-r*r)));
    let aa=fieldPixel()/g.radius;
    let v=q.p+vec2f(0.013*t,0.);
    let dusts=dust(v*26.,t)+0.69*dust(v*41.3,t);
    let gas=weaveCloud(v*vec2f(1.77,3.18));
    let space=vec3f(0.071,0.037,0.183)*gas+vec3f(0.131,0.158,0.426)*gas*gas;
    let shell=1.-smoothstep(1.-aa,1.+aa,r);
    var f=space+vec3f(1.41,1.514,1.87)*dusts;
    if shell>0. {f=mix(f,gasBands(n,axis,sun,g),shell);}
    f+=vec3f(0.279,0.516,1.21)*pin(r-1.,0.031)*(0.19+max(0.,dot(n,sun)));
    // Front fragments occlude the equator. The back ring and satellite
    // pass behind it. A cast shadow travels through the icy particles.
    if p.y<0. || r>=1. {
        let plane=vec2f(p.x,p.y/g.sine);
        let a=atan2(plane.y,plane.x);
        let rr=length(plane);
        let w=ringWake(a,g);
        let warp=rr-w*sin(a)/g.sine;
        let icy=iceBands(warp,a);
        let at=vec3f(plane.x,g.sine*plane.y,-axis.y*plane.y);
        let alignment=dot(-at,sun);
        let drop=length(at+sun*max(0.,alignment));
        let lit=0.13+0.87*smoothstep(0.91,1.119,drop);
        let sparks=0.17*noise2(p*211.)+0.071*radialWake(p.x*0.591);
        let gold=vec3f(1.69,0.791,0.234);
        let blue=vec3f(0.481,0.793,1.71);
        let loops=mix(gold,blue,satur(warp-1.09))*(0.26+0.71*icy.x+sparks);
        f=mix(f,loops*lit,icy.y*0.89);
        let moon=p-vec2f(1.846*cos(g.moon),g.sine*1.846*sin(g.moon)+ringWake(g.moon,g));
        let d=length(moon);
        let shade=max(0.,dot(normalize(vec3f(moon,0.061)),sun));
        f=mix(f,blue*(0.063+0.89*shade),1.-smoothstep(0.076,0.081,d));
        f+=blue*pin(d-0.079,0.009)*(0.21+0.53*shade);
    }
    return expose(q,f);
}
