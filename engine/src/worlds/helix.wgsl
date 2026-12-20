// Helix • twinned serpents. The rungs, moving glints and inlaid scales
// share a section through the same two coils. Ease the tangent to zero
// at either end so the heads sway without being stretched by the twist.
struct Helical { roll:f32, span:f32, skew:f32, spin:f32, bend:f32, arc:f32, swell:f32, fit:f32, temples:vec2f }
fn doubleSpiral()->Helical {
    let t=s.orbit.x;
    let phrase=TAU*fract(s.wheel.z/6.);
    let aspect=s.view.x/s.view.y;
    let portrait=1.-smoothstep(0.57,1.33,aspect);
    let roll=0.073+0.231*sin(phrase+0.393)+0.101*s.poise.x+portrait*1.377;
    let span=1.137+0.849*(1.-smoothstep(0.59,1.071,aspect))+0.373*smoothstep(1.04,1.86,aspect);
    let skew=0.187*sin(0.413*t+2.4*edition(29.))+0.061*s.pose.x;
    let beat=TAU*fract(s.wheel.x/8.);
    let spin=beat+0.21*t+0.33*s.pose.z;
    let bend=0.188*cos(0.51*t+0.379)+0.111*s.poise.z;
    let winding=select(1.,-1.,u32(edition(29.))%4u>=2u);
    let arc=winding*(10.751+1.731*cos(2.413*edition(29.))+0.791*s.climate.y);
    let swell=0.333+0.087*s.pose.y+0.057*s.chapter.w;
    var h=Helical(roll,span,skew,spin,bend,arc,swell,1.,vec2f(0.));
    // Follow both heads through the roll, leaving room for bass push.
    let lens=lensScale();
    let axis=vec2f(lens*s.view.y/s.view.x,lens);
    let lift=0.18*s.gesture.z*s.poise.y*s.transport.w;
    let centre=focus()+vec2f(0.,lift*lens);
    let limit=0.869-0.063*s.pressure[1].w;
    let right=helixSection(0.68,h);
    let left=helixSection(-0.68,h);
    h.temples=vec2f(left.z-swell*left.x,right.z+swell*right.x);
    let a=helixReach(1.,h,axis,centre,limit);
    let b=helixReach(-1.,h,axis,centre,limit);
    let extra=max(a,b)-1.;
    h.fit=1./(1.+0.5*(extra+sqrt(extra*extra+0.006)));
    return h;
}
// cos, sin, height and derivative of the winding angle.
fn helixSection(x:f32,h:Helical)->vec4f{
    let t=s.orbit.x;
    let ramp=satur((abs(x)-0.391)/0.249);
    let k=sign(x)*(min(0.391,abs(x))+0.249*ramp*(1.-0.5*ramp));
    let wave=4.2*k-0.459*t;
    let a=h.arc*k+h.spin+0.671*sin(wave)+2.873*k*k*sin(t*0.611);
    let speed=(h.arc+2.818*cos(wave)+5.746*k*sin(t*0.611))*(1.-ramp);
    let lift=h.bend*sin(5.31*k+0.31*t)+0.241*(0.291-k*k*2.31)*sin(t*0.771);
    return vec4f(cos(a),sin(a),lift,speed);
}
fn helixPlane(x:f32,y:f32,h:Helical)->vec2f{
    return vec2f((x+h.skew)/(1.+h.skew*x)*h.span,y*(1.-h.skew*x));
}
fn helixPoint(x:f32,h:Helical,y:f32,z:f32)->vec3f{
    let ring=helixSection(x,h);
    let point=helixPlane(x,ring.z+y*ring.x-z*ring.y,h);
    return vec3f(turn(point*h.fit,h.roll),ring.y*y+ring.x*z);
}
fn helixReach(side:f32,h:Helical,axis:vec2f,centre:vec2f,limit:f32)->f32{
    let x=side*0.788;
    let y=select(h.temples.x,h.temples.y,side>0.);
    let point=helixPlane(x,y,h);
    let p=turn(point,h.roll+lean())*axis;
    let bounds=(abs(p)+axis*0.201)/max(vec2f(0.31),limit-sign(p)*centre);
    return max(bounds.x,bounds.y);
}
fn helixFold(x:f32,z:f32,note:f32)->Fold{
    let h=doubleSpiral();
    let wave=cos(0.57*s.orbit.x+12.71*x-5.13*z);
    let front=radialWake(x);
    let y=h.swell+0.069*front+0.337*note;
    let radius=y+0.061*wave*sin(PI*z);
    let theta=0.97*z+0.29*z*wave;
    let p=helixPoint(x*0.593,h,radius*cos(theta),radius*sin(theta));
    return Fold(p.xy,0.231+0.197*p.z+0.093*front,2.17*x+0.867*wave+4.971*z);
}
fn helixOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let h=doubleSpiral();
    let x=2.*u-1.;
    let ripple=cos(x*19.11+6.*k-0.571*s.orbit.x);
    let radius=h.swell+0.19*note+0.108*radialWake(x)+0.09*k*ripple;
    return helixPoint(x*0.593,h,-radius,(k-0.5)*0.351+scatter).xy;
}
fn helixDust(v:u32,id:u32)->Gem{
    let h=doubleSpiral();
    let t=s.orbit.x;
    let a=random(id+7u);
    let b=random(id+1351u);
    let c=random(id+5114u);
    let d=random(id+19430u);
    let e=random(id+31001u);
    let f=random(id+94037u);
    let g=random(id+417251u);
    let rung=id<28672u;
    let node=id>=28672u && id<38912u;
    let strand=select(-1.,1.,id%2u==0u);
    let disk=vec2f(cos(TAU*c),sin(TAU*c));
    // Each particle stays on its own rung until the entire pair has
    // faded. 24 rungs and a quarter-step divide the beat clock exactly.
    let lane=f32((id/2u)%24u);
    let march=lane+0.25*s.wheel.y+0.31*t;
    let x0=0.665*select(a*2.-1.,2.052*(fract(march/24.)-0.5),node||rung);
    let x=x0+select(0.0053,0.031,node)*(f-0.5);
    let freq=127.*satur(abs(x)/0.665);
    let level=height(freq,0);
    let detail=sampleDetail(freq,0);
    let power=satur(0.791*level+0.391*detail.z);
    let wave=radialWake(x);
    let distance=h.swell+0.083*wave+0.071*power;
    let along=select(1.,b,rung);
    // Opening pairs of opals on the vibrating rungs catch the twelve
    // pitch classes. Their order wraps with the same 24-rung conveyor.
    let locus=u32(lane)%12u;
    let key=s.notes[locus/4u][locus%4u]*s.tonality.z;
    let pluck=s.upper[locus/4u][locus%4u];
    let pearl=rung && e>0.594;
    let crest=0.383+0.114*pluck+0.089*cos(TAU*fract(s.wheel.y/4.)-x*6.453);
    let neck=along+select(0.,crest-along,pearl);
    let coil=distance*neck*strand;
    let haze=pow(d,7.);
    let shell=0.037+0.16*haze+0.047*power;
    let radius=select(shell,0.013+0.028*haze,rung);
    let pillar=select(select(radius,0.041+0.023*power,node),0.008+0.01*haze,pearl);
    let jitter=pillar*disk*mix(sqrt(g),0.833+0.121*g,select(0.,1.,node));
    let flutter=sin(0.74*t+TAU*b+19.*x)*haze;
    let y=coil+jitter.x+0.037*flutter;
    let z=jitter.y+0.049*flutter;
    let bud=0.013+0.021*key+0.033*pluck+0.009*power;
    let r=select(0.,bud,pearl);
    let phi=6.283*g;
    let shellX=r*cos(phi);
    let shellY=r*sin(phi);
    let p=helixPoint(x+shellX*0.491,h,y+shellY*disk.x,z+shellY*disk.y);
    let tint=0.5+0.5*strand;
    let light=0.49+0.49*cos(8.*x+0.771*t+3.*e);
    let cyan=mix(vec3f(0.017,0.413,1.197),vec3f(0.017,1.63,0.671),light);
    let violet=mix(vec3f(1.123,0.031,0.71),vec3f(1.473,0.179,0.063),light);
    let hue=mix(cyan,violet,tint);
    let aqua=mix(vec3f(0.031,0.911,1.349),vec3f(0.141,1.371,0.091),light);
    let honey=mix(vec3f(1.917,0.423,0.031),vec3f(1.017,1.39,0.43),light);
    let swap=select(tint,1.-tint,lane%2.==1.);
    let ray=mix(aqua,honey,swap);
    let color=select(hue,ray,rung);
    let metal=mix(vec3f(1.819,0.761,0.123),color,0.79*along);
    let shine=pow(e,21.);
    let glitter=mix(metal,vec3f(1.431,1.107,0.627),0.181*shine+0.201*select(0.,1.,node));
    let gem=select(glitter,ray,pearl);
    let focus=pin(p.z-0.127-0.417*s.pose.z,0.761);
    let size=select(1.73+1.83*shine+1.49*(1.-focus)+0.437*power,2.187+0.721*pluck,pearl);
    let flash=0.41+0.58*sq(cos(7.3*c+0.571*t));
    let brightness=(0.093+0.157*power+0.084*wave+0.149*shine+0.051*detail.z)*flash;
    let fog=(0.376+0.621*focus)*(0.681+0.437*satur(0.5+0.45*p.z));
    let fade=1.-smoothstep(0.441,0.611,abs(x));
    let strength=select(select(0.97,0.731,rung),0.171+0.937*key+6.971*pluck,pearl);
    let front=0.291+0.71*smoothstep(-0.29,0.23,p.z);
    // As the braid rolls, light remains on the side heard in the mix.
    let pan=turn(p.xy,lean()).x+center().x*s.view.x/(s.view.y*lensScale());
    let stereo=1.+clamp(3.1*pan,-0.93,0.93)*(2.*detail.x-1.);
    let energy=stereo*strength*brightness*fog*fade*worldWeight(29.)*select(front,1.,rung);
    return cloudLight(v,p,gem,size,energy);
}
fn cellMist(p:vec2f,t:f32,q:f32)->vec3f{
    let id=floor(p);
    let seed=seedAt(id);
    let angle=TAU*seed+0.31*t;
    let d=fract(p)-0.5-0.093*vec2f(cos(angle),sin(angle));
    let shape=0.046+0.219*sq(seed);
    let r=length(d);
    let hollow=pin(r-shape,0.014+0.056*(1.-seed));
    let glow=pin(r,0.141)*0.49+hollow*0.311;
    let fade=1.-smoothstep(0.331,0.401,r);
    let bright=0.061+0.139*seed*seed+0.076*q;
    let color=mix(vec3f(0.037,0.211,1.341),vec3f(1.413,0.067,0.137),seed);
    return glow*color*fade*bright;
}
// The two tubes cast alternating shadows where they cross. Let the
// struck side pick out a moving row of coloured facets inside the spine.
fn helixSkin(bg:vec3f,x:f32,y:f32,h:Helical,w:vec4f,side:f32,pan:f32,px:f32)->vec3f{
    let u=x*side;
    if u < -0.683 || u>0.664 {return bg;}
    let t=s.orbit.x;
    let tail=smoothstep(-0.683,-0.411,u);
    let depth=w.y*side;
    let y0=w.z+side*w.x*h.swell;
    let slope=-depth*h.swell*w.w/h.span;
    let width=0.081*(1.+0.373*depth)*tail;
    let neck=0.089+0.026*smoothstep(0.511,0.68,u);
    let end=smoothstep(0.461,0.59,u);
    let support=mix(width*sqrt(1.+0.47*slope*slope),neck,end);
    let v=(y-y0)/max(support,0.009);
    let light=0.5+0.5*depth*(1.-end);
    let foot=1.-smoothstep(0.583,0.664,u);
    let distance=abs(v);
    if distance>2.44 || support<0.002 {return bg;}
    let blur=px*sqrt(1.+slope*slope)/max(support,0.01);
    let back=mix(vec3f(0.008,0.011,0.091),vec3f(0.079,0.017,0.063),light);
    let flame=vec3f(1.53,0.016,0.173);
    let jade=vec3f(0.011,1.19,1.317);
    let gilt=vec3f(1.71,0.971,0.139);
    let base=select(jade,flame,side>0.);
    let low=select(vec3f(0.011,0.037,0.917),vec3f(0.917,0.031,0.61),side>0.);
    let snake=mix(base,low,0.391+0.319*sin(t*0.51+TAU*x));
    let pulse=front(0u,vec4f(0.77*abs(x)),0.24,0.52,0.711*pan);
    let roll=front(2u,vec4f(0.013+0.479*abs(abs(x)-0.313)),0.181,0.313,pan);
    let hit=front(4u,1.66*abs(s.glint-abs(x)),0.33,0.24,pan);
    let dome=sqrt(satur(1.-v*v));
    let band=sampleDetail(127.*satur(abs(x)/0.707),0);
    let tone=1.+pan*(2.*band.x-1.);
    let tint=satur(0.711*band.z+0.37*band.w);
    let m=v*2.34;
    let row=floor(m+0.5);
    let f=24.*u-0.411*t+0.5*row;
    let tile=vec2f(fract(f)-0.5,m-row);
    let scale=tile.x+1.93*tile.y*tile.y;
    let rim=streakAt(scale-0.357,0.074,blur*2.91);
    let grain=0.5+0.49*cos(TAU*scale);
    let key=0.29+0.211*grain;
    let spec=streakAt(v-0.413,0.141,blur);
    let bevel=streakAt(distance-0.861,0.043,blur);
    let reflected=vec3f(1.37,1.27,1.13)*spec*(0.147+0.477*roll);
    let facets=mix(low,snake,grain)*key*sq(0.21+0.789*dome);
    let scales=gilt*(rim*(0.14+0.41*hit)+bevel*(0.31+0.41*pulse));
    var skin=back+(facets+reflected+scales)*(0.111+0.817*light);
    skin+=tone*tint*(snake*(0.121+0.691*rim)+gilt*0.41*spec);
    let arc=streakAt(v+0.491,0.117,blur);
    skin+=snake*(0.049+roll*0.43)*arc;
    let body=1.-smoothstep(1.-blur,1.+blur,distance);
    let air=bg+snake*pin(distance-1.,0.371)*foot*tail*0.017;
    let dark=mix(air,air*0.067,(1.-smoothstep(0.89,1.47,distance))*tail*foot);
    return mix(dark,skin,body*foot*tail);
}
// Fine flutes behind each temple open from the cheek on a cymbal hit.
// A closed outer outline keeps the changing highlights inside the hood.
fn helixCrown(x:f32,y:f32,h:Helical,pan:f32,px:f32)->vec3f{
    let side=sign(x);
    let u=abs(x);
    let anchor=select(h.temples.x,h.temples.y,side>0.);
    let d=vec2f((0.709-u)*1.327,y-anchor);
    let r=length(d);
    if r>0.471 || r<0.053 {return vec3f(0.);}
    let k=front(4u,vec4f(max(0.,r-0.091)*1.73),0.241,0.247,pan);
    let a=atan2(d.y,d.x);
    let arch=satur(0.5+0.5*cos(a-0.37));
    let teeth=select(13.,9.,u32(edition(29.))%3u==0u);
    let theta=a*teeth+0.231*sin(0.41*s.orbit.x)+3.73*r;
    let crest=0.5+0.5*cos(theta);
    let bias=0.183+0.811*arch;
    let span=(0.333+0.027*s.poise.z+0.041*s.diction.x)*bias;
    let tip=span*(0.87+0.134*crest+0.073*satur(k));
    let end=1.-smoothstep(tip-px,tip+px,r);
    let rib=pow(crest,7.);
    let face=smoothstep(0.057,0.131,r)*end;
    let gilt=vec3f(1.69,0.913,0.117);
    let hue=select(vec3f(0.01,0.91,1.531),vec3f(1.43,0.031,0.371),side>0.);
    let panel=hue*(0.027+0.067*crest+0.179*rib);
    let crack=front(2u,vec4f(0.791*abs(r-0.111)),0.193,0.329,pan);
    let eyelet=streakAt(r-0.21*crest*span-0.53*span,0.004,px*2.1);
    let bevel=streakAt(r-tip+0.009,0.0043,px);
    let frieze=streakAt(r-0.71*span,0.005,px);
    return face*(panel*(0.91+0.771*k)+gilt*(0.051*rib+0.171*bevel+0.121*frieze+0.116*k+eyelet*(0.21+0.43*crack)));
}
// Both temples use the same projection. Transform the sampling position
// by the live end of each coil so the attachment survives a change of hand.
fn viperFlare(q:Joint,key:vec3u)->Joint{
    let t=s.orbit.x;
    let angle=0.117+0.121*sin(0.391*t+1.67*edition(29.))+0.071*s.poise.x;
    let rise=0.123*sin(0.371*t)+0.117*s.lead.y;
    var j=q;
    if key.x==1u {
        j.glow=0.229*s.kit.z+0.187*s.lead.y;
    }
    if key.x==2u {
        let stripe=0.431*f32(key.y)-0.693*t+0.759*s.chord.x;
        j.glow=0.29*sq(cos(stripe))+0.671*radialWake(0.117*f32(key.y));
    }
    if key.x==3u {
        let swing=0.137*s.tone.z+0.19*s.kit.y;
        let socket=vec3f(-0.217-0.103*f32(key.y),0.,0.);
        j.p-=socket;
        j=rotateJoint(j,vec3f(0.,0.,-swing));
        j.p+=socket;
        j.glow=0.417*s.rhythm.z;
    }
    return rotateJoint(j,vec3f(rise,angle,0.051*s.poise.y));
}
fn scaledViper(x:f32,y:f32,h:Helical,bg:vec3f,pan:f32)->vec3f {
    let reach=abs(x);
    let right=x>0.;
    let axis=select(h.temples.x,h.temples.y,right);
    let local=vec2f((reach-0.694)*5.139,(y-axis)*3.551);
    if reach<0.477 || any(abs(local)>vec2f(1.41,1.071)) {return bg;}
    let space=length(local-vec2f(0.091,0.107));
    let pulse=front(4u,vec4f(0.141),0.291,0.239,pan);
    let ink=select(vec3f(0.39,0.981,1.31),vec3f(1.31,0.613,0.329),right);
    let shadow=pin(space,0.879);
    let base=bg*(1.-0.49*shadow);
    let face=inlay(local,24u,base);
    let bias=mix(vec3f(1.),ink,0.419);
    let edge=0.473*pin(local.y,0.331)*pin(local.x+0.317,0.513);
    let glare=ink*(0.19+0.427*pulse)*edge;
    let glaze=max(vec3f(0.),face-base);
    let finish=face+glaze*((1.+0.27*pulse)*bias-1.)+glare;
    let clip=(1.-smoothstep(0.91,1.063,abs(local.y)))*(1.-smoothstep(1.07,1.297,space));
    return mix(bg,finish,smoothstep(0.477,0.59,reach)*clip);
}
@fragment fn helix(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,24u);
    if q.gain<=0.{return vec4f(0.);}
    let h=doubleSpiral();
    let t=s.orbit.x;
    let local=turn(q.p,-h.roll)/h.fit;
    let axial=clamp(local.x/h.span,-1.3,1.3);
    let x=(axial-h.skew)/(1.-axial*h.skew);
    let p=vec2f(local.x,local.y/(1.-h.skew*x));
    let cloud=noise2(p*vec2f(1.31,2.73)+vec2f(0.147*t,0.617*sin(p.x*2.73+0.41*t)));
    let fog=vec3f(0.031,0.057,0.214)*sq(cloud+0.076);
    let bokeh=cellMist(p*1.971+vec2f(0.091*t,0.117*t),t,q.band);
    let field=vec3f(0.009,0.006,0.039)+0.43*fog+bokeh*sq(p.y*0.617+0.371);
    let haze=0.019+0.11*cloud;
    let color=mix(vec3f(0.267,0.031,1.316),vec3f(1.19,0.011,0.193),0.53+0.47*sin(2.791*p.x-0.31*t));
    let tide=pin(p.y-h.bend*sin(p.x*1.91+0.31*t),0.516);
    let vortex=turn(p,0.313*sin(0.21*t));
    let filament=weaveCloud(vortex*vec2f(1.731,4.239)+vec2f(0.073*t,-0.173*t));
    let fork=2.13*filament+1.37*sin(2.73*vortex.x+0.37*t);
    let delta=sin(7.31*length(vortex)+2.17*fork+0.19*t);
    let aureole=pin(delta,0.173)*pin(abs(p.y)-0.47,0.29);
    let dusting=dust(21.3*p+vec2f(-0.213*t,0.27*t),t);
    var bg=field+color*tide*haze;
    bg+=color*sq(filament)*(0.131+0.313*aureole+0.139*s.tone.y);
    bg+=vec3f(0.51,0.691,1.071)*dusting*(0.19+0.317*filament);
    if abs(x)>1.023 {return expose(q,bg);}
    let w=helixSection(x,h);
    if u32(edition(29.))%2u!=0u {
        // Three sine waves displaced by a third of a turn can look like
        // a single twisting column. Keep the outer edges in register.
        let a=h.arc*x-h.spin+TAU*fract(s.wheel.y/24.);
        let phase=vec3f(a,a+2.094395,a-2.094395);
        let radius=0.613+0.061*cos(2.73*x-0.751*t)+0.071*s.pose.z;
        let ribbon=p.y-w.z+radius*cos(phase);
        let light=0.51+0.49*sin(phase);
        let width=0.013+0.026*light;
        let edge=ribbon/width;
        let curls=(0.31+0.731*light)/(1.+edge*edge);
        let reveal=1.-smoothstep(0.431,0.741,abs(x));
        let brightness=0.053+0.107*s.tonality.z*(1.-s.rhythm2.y);
        bg+=reveal*brightness*(curls.x*vec3f(0.061,1.21,1.37)+curls.y*vec3f(1.39,0.11,0.041)+curls.z*vec3f(0.73,0.14,1.37));
    }
    let px=fieldPixel()/h.fit;
    let pan=clamp(6.3*(pixel.uv.x-0.5)*s.view.x/(s.view.y*lensScale()),-0.93,0.93);
    if abs(x)>0.349 {bg+=helixCrown(x,p.y,h,pan,px);}
    let side=select(-1.,1.,w.y>0.);
    let bottom=helixSkin(bg,x,p.y,h,w,-side,pan,px);
    let body=helixSkin(bottom,x,p.y,h,w,side,pan,px);
    return expose(q,scaledViper(x,p.y,h,body,pan));
}
