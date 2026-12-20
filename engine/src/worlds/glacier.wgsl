// A low viewpoint, just above the river. Keep the four seconds of
// spectral history in perspective between the camera and the cave mouth.
fn glacierGate()->vec2f{
    let t=s.orbit.x;
    let v=edition(116.)*1.941;
    return vec2f(0.271*sin(0.217*t+v)+0.141*s.poise.x,
                 -0.237+0.039*sin(0.319*t+v)+0.071*s.poise.y);
}
fn glacierLine(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let door=glacierGate();
    let k=1./(1.+2.131*z);
    let ripple=0.037*sin(9.3*x+6.17*z+t)*k;
    let swell=0.071*sin(3.41*x-0.51*t+2.731*z);
    let xoff=-0.27*door.x+0.113*cos(0.531*t+2.31*z);
    return door+k*vec2f(1.261*x+xoff,-0.491+ripple+swell+1.077*note+0.147*x*x);
}
fn glacierFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(glacierLine(x,z,note),0.917-0.531*z+0.073*x,2.31*x-1.171*z);
}
fn glacierOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return glacierLine(2.*u-1.,0.97*k,0.51*note+scatter);
}

// Return the normal of the nearest melt pocket and width to the next
// one. The intervening lips catch the soft backlight through the roof.
fn scallop(p:vec2f)->vec3f{
    let cell=floor(p);
    let local=fract(p);
    var best=vec2f(9.);
    var normal=vec2f(0.);
    for(var y=-1;y<=1;y++){
        for(var x=-1;x<=1;x++){
            let k=vec2f(f32(x),f32(y));
            let h=seedAt(k+cell);
            let center=0.5+vec2f(h-0.5,fract(h*73.)-0.5)*0.731;
            let v=local-k-center;
            let d=dot(v,v);
            if d<best.x {
                best=vec2f(d,best.x);
                normal=v;
            }else{best.y=min(best.y,d);}
        }
    }
    return vec3f(normal,best.y-best.x);
}

fn glacialIce(p:vec2f,detail:f32)->vec3f{
    let t=s.orbit.x;
    let v=0.71*edition(116.);
    let turnpoint=vec2f(p.x*0.781,p.y*1.17);
    let angle=atan2(turnpoint.x,max(0.013,turnpoint.y));
    let d=length(turnpoint);
    let drift=0.191*t+v;
    let axial=1.13/(d+0.191);
    let a=angle+0.161*sin(1.911*axial+drift);
    let coord=vec2f(2.131*a,drift+axial);
    let sheet=weaveCloud(coord*1.27);
    let band=coord+vec2f(0.317*sheet,0.19*sin(2.79*a)+0.131*sheet);
    let folds=noise2(band*vec2f(1.417,4.37));
    let glaze=weaveCloud(band*vec2f(5.217,3.147)+folds*0.191);
    let bead=scallop(band*vec2f(4.31,5.21)+0.193*glaze);
    let texel=fieldPixel()*(3.171*axial*axial+4.)/detail;
    let edge=1.-smoothstep(0.039,0.167,texel);
    let lip=pin(bead.z,0.037+texel);
    let grain=noise2(band*vec2f(41.7,17.13));
    let bend=0.171*sin(3.317*a+drift)+0.093*(glaze-0.5);
    let hard=folds*0.591+0.573*sheet+0.11*glaze;
    let dark=vec3f(0.003,0.013,0.043);
    let violet=vec3f(0.123,0.091,0.451);
    let blue=vec3f(0.031,0.319,0.973);
    let day=vec3f(0.079,1.031,1.471);
    let snow=vec3f(1.147,1.437,1.771);
    let amber=vec3f(2.031,0.771,0.241);
    let rim=pin(hard-0.63-0.013*bead.x,0.041);
    let cavity=0.113+smoothstep(0.417,0.911,hard);
    let sky=0.157+0.73*pin(a+0.43+bend,0.611);
    let ice=mix(dark,blue,min(1.,grain*0.21+0.81*hard*hard));
    let bright=cavity*(0.417*sky+0.211*glaze+0.339*pin(d-0.391,0.271));
    let light=bright*(0.713+0.211*s.chord.w+0.321*s.poise.y);
    var c=ice*light+day*(sq(bright)+0.11*rim)+violet*0.117*sheet;
    let reflection=bead.y-0.271*bead.x+0.113*sin(7.79*a)+0.31*grain;
    let glint=pin(reflection-0.373,0.079+texel);
    let shade=satur(0.677-0.59*reflection);
    let frost=0.043+0.57*light;
    c*=1.+edge*(shade-0.71);
    c+=snow*frost*(0.719*glint+0.411*lip+0.113*grain)*edge;
    let fault=12.*band.x-7.33*band.y+2.731*glaze+0.93*folds;
    let cracks=pin(sin(fault),0.057+texel);
    c+=day*edge*cracks*sq(grain)*0.291;
    let window=0.219+0.079*cos(3.31*angle+drift)+0.067*sheet;
    let glow=pin(d-window,0.197);
    let exit=1.-smoothstep(0.019,0.171,d-window+0.113*glaze);
    let horizon=pin(p.y,0.111);
    let sun=mix(snow,amber,0.79*horizon);
    let heat=0.137+0.23*s.lead.z+0.271*s.chord.w;
    var distant=sun;
    if exit>0. {
        let horizonX=p.x+0.057*sin(0.17*t+v);
        let ridge=noise2(vec2f(13.71*horizonX,v));
        let stone=noise2(vec2f(horizonX*31.7,v+31.));
        let crag=0.101*ridge+0.037*stone+0.099*abs(horizonX);
        let back=mix(blue,violet,ridge)*0.49+amber*0.13;
        let beam=pin(length(vec2f(horizonX,p.y-0.113)),0.093);
        let rose=mix(blue,sun,0.417+0.5*horizon);
        let cliff=mix(back,rose*(0.517+heat),smoothstep(-0.011,0.011,p.y-crag));
        distant=cliff+amber*(0.211*pin(p.y-crag,0.027)+0.69*beam)+snow*sq(beam);
    }
    let breath=0.21*radialWake(d)*grain;
    c+=day*(glow*0.209*glaze+breath)*cavity;
    return mix(c,distant,exit)+sun*(0.031+0.161*horizon)*glow;
}

@fragment fn glacier(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,111u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=q.p-glacierGate();
    let r=max(0.,-p.y);
    let wave=vec2f(p.x*7.1,49.*r-t*0.91);
    let gust=noise2(wave+1.91*noise2(wave*0.41)+0.271*radialWake(1.49*r));
    let splash=noise2(wave*vec2f(2.,2.1)-0.31*t);
    let mirror=smoothstep(-0.021,0.013,-p.y);
    let ripple=(0.09+0.19*r)*(gust-0.5)+0.041*(splash-0.5);
    let shift=mirror*vec2f(0.311*ripple,ripple);
    let hit=vec2f(p.x,abs(p.y))+shift;
    let sky=glacialIce(hit,1.-0.411*mirror);
    let c=sky*mix(1.,0.179+0.37*gust,mirror);
    let shine=pin(p.x+0.121*ripple,0.153+0.25*r);
    let seam=vec3f(1.719,0.637,0.313)*shine*sq(splash)*mirror*0.531;
    let frost=dust(q.p*12.13+vec2f(t*0.09,t*0.23),t);
    let mist=vec3f(0.319,0.737,1.113)*(0.991+0.213*s.kit.z)*frost;
    let out=c+seam+mist+vec3f(0.031,0.093,0.143)*sky*gust;
    return expose(q,out/(1.+0.397*out));
}
