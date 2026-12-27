// A grazing view of the chromosphere. In this plane a magnetic arcade is
// a bundle of ellipses. The wire and the fragmented hot loops share their
// footpoints, even as the singer stretches the field above the limb.
fn prominenceTilt()->f32 {
    return 0.24*cos(0.17*s.orbit.x+2.4*edition(138.))+0.09*s.pose.x;
}
fn prominenceLimb(x:f32)->f32 {
    return -0.34-0.14*x*x+0.04*s.poise.y;
}
fn prominenceSize()->vec2f {
    let beat=TAU*fract(s.wheel.z/8.);
    return vec2f(0.73+0.12*cos(beat),0.82+0.11*sin(beat)+0.12*s.melody.x+0.08*s.tone.x);
}
fn prominenceWind(h:f32)->f32 {
    return h*(0.17+0.31*sin(0.39*s.orbit.x+1.31*h)+0.17*s.poise.x);
}
fn prominenceArc(a:f32,r:f32)->vec2f {
    let v=prominenceSize()*vec2f(sin(a),cos(a))*r;
    return turn(vec2f(v.x+prominenceWind(v.y),v.y+prominenceLimb(v.x)),prominenceTilt());
}
fn prominenceFold(x:f32,z:f32,note:f32)->Fold {
    let a=1.71*x+0.18*z;
    let pulse=sin(8.*a+5.*z-1.1*s.orbit.x);
    let r=0.94-0.43*z+0.051*pulse+0.86*note;
    return Fold(prominenceArc(a,r),0.8-0.38*z,3.3*x+2.4*z+0.5*pulse);
}
fn prominenceOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    let x=1.67*cos(a);
    let y=prominenceLimb(x)+0.08*sin(a)+0.13*note+0.19*k+scatter;
    return turn(vec2f(x,y),prominenceTilt());
}

@fragment fn prominence(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,133u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=turn(q.p,-prominenceTilt());
    let h=p.y-prominenceLimb(p.x);
    let x=p.x-prominenceWind(h);
    let v=vec2f(x,p.y-prominenceLimb(x))/prominenceSize();
    let a=atan2(v.x,max(v.y,0.0001));
    let r=length(v);
    let band=height(127.*abs(a)/1.58,0);
    let heat=front(0u,vec4f(0.05+0.51*abs(a)),0.24,0.48,0.47*x);
    let flare=front(4u,abs(s.glint-vec4f(abs(a)*0.63)),0.18,0.24,0.);
    let blood=vec3f(1.25,0.022,0.038);
    let amber=vec3f(1.75,0.42,0.033);
    let core=vec3f(2.37,1.71,0.61);
    let cold=vec3f(0.23,0.09,0.98);
    let granule=weaveCloud(vec2f(7.*p.x-0.27*t,5.*h-0.64*t));
    let magnet=pin(abs(x)-0.69,0.19);
    let spire=weaveCloud(vec2f(65.*x+3.*granule,6.*h-1.73*t));
    let brush=pin(h-0.09*sq(spire),0.027+0.12*sq(granule));
    var c=vec3f(0.014,0.005,0.061)+cold*(0.21*sq(granule)+0.19*pin(r-1.27,0.26));
    c+=blood*(0.24*pin(h,0.29)+1.8*brush*spire);
    c+=amber*(0.49+2.4*magnet)*brush*sq(spire);
    if h> -0.06 {
        // Advection along the arch is much faster than across it.
        let plasma=vec2f(3.7*a-1.5*t,11.*r+1.27*granule);
        let w=weaveCloud(plasma);
        let arc=r+0.085*(w-0.5)+0.052*sin(5.*a-0.8*t+6.*r)-0.096*band;
        let floss=weaveCloud(vec2f(9.*a-2.8*t,71.*arc));
        let streak=pin(sin(73.*arc+3.*w),0.43);
        let jet=pin(arc-0.96,0.095)+0.21*pin(arc-0.63,0.036);
        let tail=pin(arc-1.18,0.047)*sq(granule);
        let live=jet*(sq(floss)+streak*0.39)*(0.51+1.64*w+heat+band);
        c+=blood*(jet*w+1.3*live)+amber*(0.59+flare)*live;
        c+=core*(1.7*live*sq(floss)+0.57*pin(arc-0.97,0.013)*(w+band));
        c+=cold*tail*(0.91+2.7*flare);
        c+=core*dust(vec2f(21.*a-2.5*t,27.*r),t)*(0.36+jet+flare);
    }
    if h<0.04 {
        // Foreshortened convection cells are dark at the centre and split
        // along the hotter ridges. Keep the small cells off the horizon.
        let depth=sqrt(max(0.,-h)+0.012);
        let uv=vec2f(12.*p.x-0.57*t,20.*depth);
        let boil=weaveCloud(uv+2.7*granule);
        let edge=pin(boil-0.51,0.055);
        let fines=noise2(uv*4.+vec2f(0.31*t,boil));
        let spots=0.17+0.83*smoothstep(0.28,0.57,granule+0.17*boil);
        var face=blood*(0.16+0.63*boil)+amber*spots*(edge+sq(fines)+0.47*granule);
        face+=core*magnet*pin(h,0.11)*(0.45+spire+heat);
        face*=0.37+0.86*pin(h,0.29);
        c=mix(face,c,smoothstep(-0.014,0.012,h+0.023*(0.5-spire)));
    }
    c+=core*pin(h+0.012*(0.5-spire),0.009)*(0.47+magnet+sq(spire));
    return expose(q,c/(1.+0.17*c));
}
