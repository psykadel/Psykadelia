fn nebula(st:vec2f,t:f32)->vec3f {
    // Refractive eddies in a continuously advected flow.
    var q=st;
    var w=1.;
    var intensity=0.;
    var tint=0.;
    var cloud=0.;
    for(var i=0;i<5;i++){
        let id=f32(i);
        let delta=0.38*sin(q*1.62+t*vec2f(0.35,-0.24)+id*0.45);
        q=turn(q,1.34)+delta;
        let wave=sin(q.x+1.4*sin(q.y+0.28*t)+0.25*t);
        let noise=sin(q.y+0.4*t+0.4*wave);
        intensity+=w*wave;
        tint+=w*noise;
        cloud+=w*abs(wave+0.81*noise);
        q=1.92*q+2.8;
        w*=0.59;
    }
    return vec3f(intensity,tint,cloud);
}
fn starfire(p:vec2f,time:f32,band:f32)->vec3f{
    let t=0.86*time;
    let lens=0.317+0.073*cos(t*0.36)+0.039*s.feeling.w+0.012*s.chapter.w;
    let roll=0.38*sin(0.39*t)+0.26;
    let view=turn(p,roll);
    let xy=view;
    let r=length(xy)+0.00001;
    let u=xy/r;
    let a=atan2(xy.y,xy.x);
    let warp=(r-lens)/lens;
    let height=0.209+0.118*cos(0.43*t)+0.041*s.feeling.z;
    let orbit=xy*vec2f(1.,1./height);
    let rad=length(orbit);
    let cone=atan2(orbit.y,orbit.x);
    let inflow=1.1*log(rad+0.22);
    let swirl=0.22*t-3.66*inflow;
    let polar=turn(orbit/max(rad,0.00001),swirl);
    let noisy=nebula(polar*(1.87+rad*1.5)+inflow*0.74,time*0.84);

    let b=rad+0.073*noisy.x+0.023*noisy.y;
    let gas=exp(-1.74*abs(b-0.67))*smoothstep(0.21,0.55,rad);
    let zone=0.07+0.93*smoothstep(-0.93,0.37,noisy.x*0.7+noisy.y*0.4);
    let thread=0.5+0.5*cos(89.*b+noisy.z*4.8+0.21*t);
    let flow=pow(0.5+0.5*cos(27.*b+noisy.y*2.7+sin(6.*cone-0.87*t)),3.);
    let dust=0.41*thread*thread+0.74*flow;
    let tide=0.5+0.5*cos(0.14*t+s.style.y);
    let shift=0.5+0.5*cos(0.13*t+3.56*u.x+noisy.x*1.44+1.39*b+s.style.y);
    let sun=mix(vec3f(1.95,0.34,0.061),vec3f(1.56,0.043,0.261),tide);
    let cold=mix(vec3f(0.047,0.65,1.71),vec3f(0.058,1.14,0.92),tide);
    let lilac=vec3f(0.37,0.035,0.88);
    let heated=mix(mix(cold,lilac,smoothstep(0.04,0.55,shift)),sun,smoothstep(0.44,0.86,shift));
    let vapour=heated*gas*zone*(0.17+dust+0.21*noisy.z);
    let flare=0.5+0.5*cos(5.*a+t*0.81+5.*log(r)+1.43*sin(a*4.-t*0.35));
    let spin=a+warp*1.4+0.48*t;
    let vort=nebula(2.4*vec2f(cos(spin),sin(spin))+warp*0.69,t*0.58);
    let glow=warp-0.024*vort.x-0.025*vort.y;
    let cloud=0.64+0.31*vort.x+0.16*vort.y;
    let fabric=pow(0.5+0.5*cos(37.*glow+vort.z*1.3+vort.x*1.7),3.);
    let shine=(pin(glow,0.051)+0.37*pin(glow-0.14,0.027)+0.18*pin(glow-0.44,0.036));
    let glint=pin(warp,0.012)+0.22*pin(warp-0.091-0.024*band,0.009);
    let jets=exp(-abs(glow)*2.73)*(0.19+0.57*fabric+0.24*flare);
    let corona=(0.73*shine+jets)*cloud;
    let atlas=mix(mix(cold,sun,0.5+0.5*sin(a+0.22*t+0.42*vort.z)),lilac,0.35*flare);
    let mist=exp(-0.82*abs(glow))*(0.031+0.054*flare)*vort.z*smoothstep(-0.32,0.36,warp);
    let core=atlas*(corona*(0.74+0.85*band+0.29*s.rhythm.z)+mist)+vec3f(1.75,0.84,0.26)*glint;
    let front=(1.-smoothstep(-0.16,0.,xy.y))*0.77+0.008;
    let veil=mix(front,1.,smoothstep(-0.03,0.36,warp));
    let pulse=0.091*pow(0.5+0.5*sin(5.7*log(r)+t*1.41+vort.x),4.);
    let ribbons=pow(max(0.,cos(14.*r-3.*a+0.41*t+vort.x*1.3)),5.)*0.066;
    let field=(pulse+ribbons)*atlas*max(0.,vort.z*0.6-0.32)*smoothstep(0.,0.56,warp);
    return 0.81*vapour*veil+core+field;
}
