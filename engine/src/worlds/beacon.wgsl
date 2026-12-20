// At sea level the beam sweeps an ellipse in perspective. Its fine
// spectral rim, the prism and the reflection share a single bearing.
fn beaconSide()->f32 {
    return select(1.,-1.,u32(edition(60.))%2u==1u);
}
fn beaconLamp()->vec2f {
    return vec2f(-0.561+0.103*sin(0.19*s.orbit.x),0.307);
}
fn beaconAxis()->vec2f {
    let a=0.25*TAU*s.wheel.z+0.63+1.27*edition(60.);
    return vec2f(cos(a),0.147*sin(a)+0.027*s.poise.y);
}
fn beaconGlass(x:f32,z:f32,note:f32)->vec2f {
    let axis=beaconAxis();
    let d=axis*(x*(2.11-0.54*z));
    let dist=abs(x);
    let swell=0.241*sin(5.7*x+2.8*z+0.63*s.orbit.x);
    let spray=vec2f(0.103*cos(4.*z+x*2.6),swell-0.42)*z;
    let q=beaconLamp()+d+spray+dist*vec2f(0.21*note,0.86*note+0.17*z);
    return vec2f(q.x*beaconSide(),q.y);
}
fn beaconFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(beaconGlass(x,z,note),0.56+0.19*x,3.47*x+1.91*z);
}
fn beaconOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    return beaconGlass(cos(TAU*u),0.17*k,0.127*note+scatter)+vec2f(0.,0.079*sin(TAU*u));
}
fn prismTower(q:Joint,key:vec3u)->Joint {
    let sweep=0.25*TAU*s.wheel.z+0.63+1.27*edition(60.);
    let t=s.orbit.x;
    let i=f32(key.y);
    var j=q;
    switch key.x {
        case 1u: {
            let w=0.071*sin(0.617*t+i*PI*0.25)+0.073*s.kit.y;
            j.p.y+=w*smoothstep(-0.17,0.391,j.p.y);
            j.glow=pitchLight(i+6.)*0.473;
        }
        case 2u: {j=rotateJoint(j,vec3f(0.,sweep,0.));j.glow=0.471+s.lead.z;}
        case 3u: {j=rotateJoint(j,vec3f(0.,-0.167*t,0.));j.glow=0.091+0.491*s.kit.z;}
        case 4u: {
            let k=2.*i-1.;
            let tilt=k*(0.431+0.171*sin(0.317*t));
            j=rotateJoint(j,vec3f(tilt,k*sweep,0.));
            j.glow=0.931*s.rhythm.z;
        }
        case 5u: {
            j=rotateJoint(j,vec3f(0.,sweep,0.));
            j.glow=0.317*s.tone.x+0.447*pitchLight(i);
        }
        default: {}
    }
    // Fill more of the projection with the narrow silhouette.
    j.p*=1.187;
    return j;
}
@fragment fn beacon(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,55u);
    if q.gain<=0.{return vec4f(0.);}
    let p=q.p*vec2f(beaconSide(),1.);
    let d=p-beaconLamp();
    let aa=fieldPixel();
    let t=s.orbit.x;
    let axis=beaconAxis();
    let amber=vec3f(1.62,0.677,0.169);
    let mist=vec3f(0.336,0.591,1.);
    let moon=vec2f(0.647+0.061*cos(0.21*t),0.207+0.031*s.poise.y);
    let r=length(p-moon);
    let cloud=weaveCloud(p*vec2f(1.86,4.41)+vec2f(0.087*t,0.));
    let dark=vec3f(0.024,0.057,0.163);
    let haze=amber*(0.379+0.341*cloud)*pin(r,0.514);
    var f=dark+mist*cloud*cloud*0.51+haze+amber*0.27*pin(p.y+0.26,0.18);
    let air=vec3f(0.043,0.739,0.717);
    let lunar=p-moon;
    let crater=weaveCloud(lunar*8.31+vec2f(0.13*t,0.213));
    let terminator=smoothstep(-0.27,0.193,lunar.x-0.209*crater);
    let flyby=length(lunar+vec2f(0.151+0.097*sin(0.31*t),0.127));
    let umbra=1.-smoothstep(0.227,0.231,flyby);
    let lunarLight=mix(vec3f(0.17,0.31,0.346),amber,0.171+0.81*terminator);
    let eclipse=lunarLight*(0.47+1.17*crater)*(1.-0.96*umbra);
    f+=eclipse*(1.-smoothstep(0.333,0.338,r));
    f+=air*pin(r-0.344,0.021)*(0.109+0.319*umbra);
    let sky=p.y-0.613+0.111*sin(3.37*p.x+0.41*t)+0.071*sin(7.71*p.x-0.31*t);
    let veil=sin(43.*p.x+9.31*sky*sky+4.61*cloud+0.51*t);
    let plume=pin(sky+0.137*crater,0.149)*(0.59+0.417*veil);
    f+=mix(air,mist,crater)*plume*(0.171+0.431*s.lead.y+0.219*s.poise.z);
    let clouds=weaveCloud(5.*p*vec2f(1.,3.)+vec2f(0.243*t,1.7));
    f*=1.-0.85*smoothstep(0.45,0.71,0.48*cloud+0.52*clouds);
    let coast=abs(d.x-0.031)+0.171*sin(4.*p.x);
    let crag=weaveCloud(10.3*p);
    let sea=p.y+0.313;
    let shoal=sea-0.286+0.861*coast+(crag-0.5)*0.24;
    let rippleAxis=(d.x-0.017)*6.1/max(0.317,0.63-p.y);
    let erosion=sin(rippleAxis+0.93*crag+0.11*t);
    let lava=pin(erosion-0.2*cloud,0.033+0.019*crag);
    let seam=(0.126+0.17*s.rhythm.x)*lava*pin(p.y+0.397,0.461);
    let stone=vec3f(0.023,0.026,0.063)*crag+amber*0.064*crag*crag+air*seam;
    f=mix(f,stone,1.-smoothstep(-aa,aa,shoal));
    if abs(d.x)<0.481 && sea>0. && d.y<0.643 {
        let art=inlay(d*1.347,55u,f);
        let foot=smoothstep(0.043,0.261,sea+0.141*(crag-0.5));
        f=mix(f,art,foot);
    }
    if sea<0.014 {
        let water=vec2f(p.x,sea)/max(0.119,0.13-sea);
        let a=noise2(water*vec2f(3.17,46.9)+vec2f(-0.451*t,1.21*t));
        let b=noise2(p*vec2f(6.,131.)+vec2f(0.33*t,4.9*t));
        let ripple=0.55*a+0.45*b;
        let low=0.43*s.tone.x+0.51*s.chapter.w;
        let path=pin(p.x-moon.x+0.213*(a-0.5),0.103-0.316*sea);
        let white=pow(0.009+smoothstep(0.33,0.961,ripple),2.);
        let teal=vec3f(0.024,0.443,0.461);
        let edge=pin(shoal-0.051+0.107*a,0.018+0.019*low);
        let surf=teal*(0.41+low)*ripple+mist*(edge+white*0.49);
        let flash=pin(d.x+0.19*(a-0.51),0.094)*0.91;
        let glint=amber*white*(2.86*path+flash);
        let foam=dark+surf+glint;
        let line=sea+0.016*(b-0.51);
        f=mix(f,foam,(1.-smoothstep(-aa,aa,line))*smoothstep(-0.031,0.027,shoal+0.131+0.096*a));
    }
    let normal=normalize(vec2f(-axis.y,axis.x));
    let beam=dot(d,normal);
    let radius=length(d);
    let cone=pin(beam,0.017+0.117*radius);
    let ray=pin(beam-0.103*radius,0.003)+pin(beam+0.103*radius,0.003);
    let flare=0.791+0.29*s.kit.y+0.291*s.tone.z;
    let falloff=pin(radius,0.29+1.714*abs(axis.x));
    let lamp=mix(vec3f(1.31,0.817,0.257),air,0.47+0.41*axis.x);
    f+=lamp*flare*(1.91*pin(radius,0.046)+(0.19*ray+(0.317+cloud*0.393)*cone)*falloff);
    return expose(q,f/(1.+0.127*f));
}
