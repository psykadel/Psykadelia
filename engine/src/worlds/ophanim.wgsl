// Each carved wheel stays in its own spherical shell at every tilt.
// Recover eye coordinates on the untipped model, before it rotates.
fn ophanimLens(p:vec3f,key:vec3u)->vec3f{
    if key.x==0u {return vec3f(p.xy/vec2f(0.391,0.211),0.);}
    let a=f32(key.y)*PI/6.;
    let axis=vec2f(cos(a),sin(a));
    let r=vec3f(0.541,0.777,1.031)[key.x-1u];
    let w=vec3f(0.117,0.151,0.189)[key.x-1u];
    let h=vec3f(0.061,0.073,0.081)[key.x-1u];
    let eye=p.xy-r*axis;
    return vec3f(dot(eye,vec2f(-axis.y,axis.x))/w,dot(eye,axis)/h,f32(key.x));
}
fn turnOphanim(input:Joint,key:vec3u)->Joint{
    var j=input;
    let t=s.orbit.x;
    let k=f32(key.x);
    let lane=f32(key.y);
    let seed=2.391*edition(137.);
    if key.x==0u {
        let line=s.lead.y*(0.27+0.73*s.lead.z);
        j.glow=0.117+0.471*line+0.433*s.rhythm.y;
        j=rotateJoint(j,vec3f(-0.147*s.poise.y,0.171*sin(t*0.33),0.073*sin(0.287*t)));
    }else{
        let phase=0.229*t+k*2.319+seed;
        let bar=TAU*fract(s.wheel.z/8.)+0.931*k;
        let wind=0.417*sin(phase+0.41*cos(bar))+0.143*s.chord.y;
        let direction=select(1.,-1.,key.x==2u);
        let tilt=direction*(0.637+wind+0.111*s.poise.y);
        let orbit=(0.391-0.049*k)*direction*t+0.113*cos(bar)+seed;
        j=rotateJoint(j,vec3f(0.,0.,orbit));
        j=rotateJoint(j,vec3f(tilt,0.,phase*0.393+0.197*k));
        let note=pitchLight(lane);
        let pulse=front(0u,vec4f(0.159*k),0.271,0.741,input.p.x*0.711);
        j.glow=0.123+0.931*note+0.471*pulse;
    }
    j.p*=0.737+0.049*sin(0.173*t+seed);
    j.p.y+=0.041+0.061*cos(0.391*t+seed);
    return j;
}

fn ophanimWatch(x:CarvedCorner,rim:f32,r:vec3f)->vec3f{
    let t=s.orbit.x;
    let k=x.local.z;
    let center=k==0.;
    let ink=vec3f(0.009,0.003,0.019);
    let sky=vec3f(0.051,0.13,0.791);
    let jade=vec3f(0.019,1.137,0.681);
    let pearl=vec3f(1.871,1.473,1.219);
    let gold=vec3f(1.773,0.691,0.107);
    let ruby=vec3f(1.493,0.013,0.057);
    let glint=pin(r.x+0.417*r.y+0.119,0.151);
    let lit=satur(dot(x.normal,vec3f(-0.571,0.417,0.711)));
    let light=0.149+0.231*lit+0.311*rim+0.313*glint;
    let glow=x.aura;
    if x.finish==1u {return gold*(light+glow*0.291)+pearl*glint*0.29;}
    if x.finish==2u {
        let a=atan2(x.local.y,x.local.x);
        let tick=pin(sin(36.*a),0.217);
        return ink+jade*(0.173*light+0.119*tick)+gold*rim*0.391;
    }
    if x.finish==4u {return ruby*light+gold*glow+pearl*0.217*glint;}
    if x.finish==7u {return ruby*(light+0.731*glow)+gold*glint;}
    let v=x.local.xy;
    let phase=1.317*k+1.91*x.air+0.73*edition(137.);
    let dx=0.291*sin(0.415*t+phase)+0.311*s.diction.w;
    let dy=0.077*sin(0.317*t+phase)+0.531*(s.lead.x-0.5)*s.lead.y;
    let p=vec2f(v.x*(1.837+0.163*k)-dx,v.y-dy);
    let d=length(p);
    let a=atan2(p.y,p.x);
    let ray=sin(19.*a+2.317*d+0.713*sin(5.*a-9.731*d));
    let tilt=sin(11.*a+17.31*d+0.39*t);
    let groove=sin(37.*a+5.1*tilt+0.731*t);
    let etch=select(0.27+0.11*tilt,0.23+0.119*ray+0.09*groove,center);
    let pupil=0.237+0.191*s.rhythm.y+0.139*glow;
    let band=pin(d-0.671,0.039);
    let inner=pin(d-pupil,0.071);
    let heat=0.5+0.5*cos(phase+0.419*t);
    let ice=mix(jade,sky,heat);
    let fire=mix(ruby,gold,heat);
    let iris=mix(fire,ice,smoothstep(0.23,0.719,d))*(etch+0.51*glow);
    let border=pin(d-0.719,0.021);
    // Slip a crescent of reflected sky over the bulging surface. Keep
    // the smallest lenses broad, with finer detail in the central one.
    let crescent=pin(r.y+0.217*r.x-0.419,0.189);
    let veil=0.391+0.609*satur(1.-v.x*v.x-sq(v.y));
    let vein=pin(sin(19.*v.y+1.331*sin(11.*v.x)+1.39*tilt),0.179);
    let web=select(0.,0.217*vein*abs(v.x),center);
    let white=(pearl*(0.027+0.29*light)+ice*0.319+fire*web)*veil;
    var eye=mix(iris,white,smoothstep(0.689,0.839,d))+gold*band*0.479+sky*border;
    eye=mix(ink,eye,smoothstep(pupil-0.051,pupil+0.017,d));
    eye+=gold*inner*(0.41+0.391*glow);
    let reflection=pin(length(p-vec2f(-0.373,0.311)),0.11);
    eye+=pearl*0.791*reflection+ice*0.277*crescent+sky*pin(length(p-vec2f(0.39,-0.21)),0.067);
    let blink=cos(0.713*t+phase+0.291*sin(1.37*t+0.31*k));
    let lid=1.-0.961*smoothstep(0.969,0.999,blink);
    let open=(1.-v.x*v.x)*satur(lid+select(0.27*glow,0.,center));
    let lash=abs(v.y)-open;
    let surface=ink+gold*(0.391*light+0.271*pin(lash,0.071));
    return mix(eye,surface,smoothstep(-0.091,0.,lash));
}
fn ophanimVeil(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let a=x*2.517;
    let w=1.151+0.231*z+0.119*sin(3.*a+0.513*t)+0.411*note;
    let fall=0.689+0.157*z+0.137*cos(2.*a-0.719*t)+0.473*note;
    let edge=vec2f(sin(a)*w,-cos(a)*fall-0.109+0.071*sin(7.17*x-4.31*z+0.417*t));
    return turn(edge,0.313*sin(0.237*t)+0.11*s.poise.w);
}
fn ophanimFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(ophanimVeil(x,z,note),0.891-0.43*z,1.37*x+2.17*z);
}
fn ophanimOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return ophanimVeil(2.*u-1.,k,note*0.41+scatter);
}

@fragment fn ophanim(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,132u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let v=p-vec2f(0.,0.047);
    let a=atan2(v.y,v.x);
    let d=length(v);
    let deep=vec3f(0.019,0.003,0.057);
    let flame=vec3f(1.231,0.049,0.019);
    let lapis=vec3f(0.119,0.031,0.831);
    let amber=vec3f(1.791,0.511,0.049);
    let cloud=weaveCloud(turn(v,0.311*d+0.137*t)*2.17);
    let path=vec2f(abs(v.x),v.y-0.097*t);
    let air=weaveCloud(path*vec2f(6.371,3.737)+vec2f(1.319*cloud,0.91*cloud));
    let beams=sin(12.*a+0.317*t+1.371*air);
    let rays=pin(beams,0.241)*pin(d-0.719,0.37);
    let edge=pin(air+0.173*cloud-0.673,0.073);
    let halo=pin(d-0.719-0.113*beams,0.191);
    let signal=radialWake(d);
    let fire=0.391*halo+0.211*edge+0.217*signal;
    var c=deep+mix(lapis,flame,cloud)*fire*sq(air);
    c+=amber*rays*(0.061+0.371*sq(air));
    c+=amber*dust(9.73*p-vec2f(0.,0.69*t),t);
    c=inlay(p,132u,c);
    return expose(q,c/(1.+0.259*c));
}
