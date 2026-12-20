fn iris(p:vec2f,t:f32,source:vec3f,ring:vec3f,band:f32)->vec3f{
    let r=length(p);
    let phi=atan2(p.y,p.x);
    let k=phi+0.025*sin(7.*phi-3.*r+t*0.52)+0.044*cos(4.*phi+t*0.38);
    let flutes=sin(k*27.+0.7*sin(phi*6.-r*8.));
    let streak=0.5+0.5*cos(132.*k-2.5*r+1.11*flutes);
    let coarse=sin(71.*k+4.*r+1.4*sin(3.*phi+r*8.));
    let around=cos(31.*r+2.1*flutes+1.01*coarse);
    let pupil=select(0.,0.31*s.flight.z,s.flight.x==1.)+0.291+0.148*s.chapter.w+0.049*sin(t*1.15)+0.052*s.feeling.w;
    let near=smoothstep(pupil-0.003,pupil+0.044,r);
    let far=1.-smoothstep(0.81,1.06,r);
    let zone=0.41+0.114*flutes+0.126*coarse+0.080*around+0.19*streak*streak;
    let gold=vec3f(1.37,0.57,0.11);
    let color=mix(ring,source,smoothstep(0.37,0.71,r+0.052*flutes));
    let flare=pin(r-pupil-0.053,0.013)*gold*0.68;
    let end=pin(r-0.91,0.008)*source;
    let crystal=pin(length(p-vec2f(-0.33,0.43)),0.079)*1.92+pin(length(p-vec2f(-0.14,0.56)),0.036)*1.33;
    let fill=(1.-0.41*p.y)*(1.+0.41*band);
    return (color*zone*fill+flare)*near*far+end+crystal*vec3f(1.36,1.13,0.81);
}

fn oracle(p:vec2f,time:f32,band:f32)->vec3f {
    let t=0.57*time;
    let shift=0.5+0.5*sin(t*0.43+s.style.y);
    let gold=vec3f(1.93,0.69,0.112);
    let turquoise=mix(vec3f(0.004,0.94,0.81),vec3f(0.022,0.31,1.42),shift);
    let ring=mix(vec3f(0.145,0.052,0.86),vec3f(1.27,0.019,0.395),shift);
    let gaze=0.055*sin(0.89*t)+0.071*s.stereo.x;
    let centering=select(0.,s.flight.z,s.flight.x==1.);
    let axis=turn(p,0.15*sin(t*0.39))+vec2f(gaze,0.042)*centering;
    let uv=vec2f(abs(axis.x),axis.y-0.042);
    let y=uv.y+0.031*sin(4.*uv.x-0.41*t);
    let z=vec2f(uv.x,y);
    let r=length(z);
    let a=atan2(z.y,z.x);
    let lens=0.57+0.061*sin(0.78*t)-0.052*s.feeling.w-0.025*s.chapter.w;
    let lid=length(vec2f(uv.x,abs(y)+lens))-0.84;
    let q=vec2f(uv.x,abs(y)+0.57*uv.x);
    let fan=atan2(q.y,q.x-0.41);
    let rd=length(q-vec2f(0.4,0.));
    let shawl=0.5+0.5*sin(13.*a+2.46*r+t*0.62+1.91*sin(4.*a-r*2.1));
    let lattice=fan+0.81*r+0.12*sin(4.3*r+0.31*t);
    let arc=0.5+0.5*sin(28.*lattice);
    let ornate=pow(arc,11.)*(0.65+0.35*sin(157.*r+1.8*fan));
    let fringe=pow(0.5+0.5*cos(47.*rd+1.8*sin(lattice*12.)),9.);
    let glow=0.29*pin(lid-0.131,0.024)+0.41*pin(lid-0.082,0.009);
    let heat=0.5+0.5*cos(lattice*7.-0.43*t+2.7*r);
    let veil=mix(turquoise,ring,heat);
    let thin=pin(lid,0.007)+0.42*pin(lid-0.044,0.003);
    let gemline=pin(lid-0.102-0.041*cos(23.*fan+r*8.1+t*0.61),0.006);
    let goldleaf=pin(lid-0.159,0.046)*pow(arc,3.)+0.51*gemline;
    let flare=pin(lid-0.13,0.22)*(0.31+ornate*0.8+0.17*fringe);
    var q0=turn(vec2f(z.x,z.y+0.13*cos(3.*r))-vec2f(0.81,0.26),0.39*sin(t*0.56))*1.12;
    var feathers=vec3f(0.);
    var fade=1.;
    for(var i=0;i<6;i++){
        let n=f32(i);
        let bend=sin(2.92*q0.x+0.57*t+q0.y*1.34);
        let co=cos(1.4*q0.y+0.41*t);
        q0=turn(vec2f(abs(q0.x),q0.y),1.17+0.052*n+0.41*co)*1.44/clamp(0.76+dot(q0,q0),0.52,2.13)
            +vec2f(-0.34+0.27*bend,-0.76)+0.24*uv;
        let u=length(q0);
        let v=u-0.421-0.02*sin(9.*atan2(q0.y,q0.x)+0.41*t);
        let contour=pin(v,0.007)+0.42*pin(v-0.085,0.005);
        let stripes=pow(0.5+0.5*sin(74.*u+1.67*bend),6.);
        let gem=0.31*pin(v,0.075)*(0.34+stripes);
        let accent=mix(veil,turquoise,0.5+0.5*cos(2.74*n+q0.x+t*0.34));
        feathers+=fade*(accent*(gem+contour*0.36+0.042*pin(q0.y,0.081))+gold*0.142*contour);
        fade*=0.83;
    }
    let plume=0.17*shawl*shawl*veil+feathers;
    var col=plume*(0.43+0.69*flare)+veil*(0.36*flare+glow)+gold*0.152*fringe*ornate;
    col*=0.37+0.63*smoothstep(0.,0.28,lid);
    let jewel=iris(vec2f(axis.x-gaze,uv.y)/0.263,t,turquoise,ring,band);
    let sclera=pin(lid,0.12)*0.13*veil+ring*0.071*pow(arc,6.);
    col=mix(jewel+sclera,col,smoothstep(-0.012,0.013,lid));
    col+=goldleaf*mix(gold,ring,heat)*0.66+thin*mix(gold,turquoise,0.31+0.23*sin(6.*fan+0.48*t));
    return col;
}
