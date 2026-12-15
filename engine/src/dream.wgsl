// Spectral Tide • procedural worlds. HDR relief and soft atmosphere are
// sampled separately from native-resolution geometry. No past colour frames.

fn turn(v:vec2f,a:f32)->vec2f {
    let c=cos(a);
    let b=sin(a);
    return vec2f(c*v.x-b*v.y,b*v.x+c*v.y);
}
fn sq(x:f32)->f32 { return x*x; }
fn satur(x:f32)->f32 {return clamp(x,0.,1.);}
fn pin(d:f32,w:f32)->f32 {
    return 1./(1.+sq(d/w));
}
fn worldWeight(id:f32)->f32 {
    let a=select(0.,1.,s.form.x==id);
    let b=select(0.,1.,s.form.y==id);
    return mix(a,b,shapeBlend());
}
fn focus()->vec2f {
    let t=s.orbit.x;
    let orbit=vec2f(0.123*sin(t*0.251)+0.067*s.stereo.x,0.042*cos(0.28*t)+0.044*(s.feeling.x-0.35));
    let sway=vec2f(0.033*s.pose.x,0.011*s.pose.y+0.017*s.pose.z);
    return vec2f(0.,0.027)+s.transport.w*(orbit+sway)*(1.-0.61*worldWeight(13.));
}
fn lean()->f32 {
    let phrase=s.gesture.z;
    let sway=0.036*s.pose.x+0.057*s.pose.z+0.015*s.tone.w*s.sync.z;
    return s.transport.w*(0.13*s.poise.x+0.069*phrase*(s.poise.z-0.31)+sway);
}
fn lensScale()->f32 {
    let aspect=s.view.x/s.view.y;
    // Leave breathing space for asymmetric silhouettes. In a thin window
    // the bird climbs on a diagonal, trading width for vertical headroom.
    let normal=clamp(aspect,0.24,1.)*s.form.w;
    let portrait=1.-smoothstep(0.57,1.34,aspect);
    let flight=clamp(aspect/(1.527-0.187*portrait),0.332,0.948);
    let fit=mix(normal,flight,worldWeight(13.));
    let expression=0.083*s.pose.w+0.011*s.pose.y;
    return (0.881+(0.103*s.feeling.w+expression)*s.transport.w+0.067*s.chapter.w)*fit;
}
@vertex fn world_surface(@builtin(vertex_index) i:u32,@builtin(instance_index) id:u32)->Pixel {
    let uv=vec2f(f32((i<<1u)&2u),f32(i&2u));
    if id!=u32(s.chapter.x) && id!=u32(s.chapter.y) {
        return Pixel(vec4f(-2.,-2.,0.,1.),uv);
    }
    return Pixel(vec4f(uv*vec2f(2.,-2.)+vec2f(-1.,1.),0.,1.),uv);
}
struct Domain { p:vec2f, gain:f32, band:f32, edge:vec3f }
fn expose(q:Domain,rgb:vec3f)->vec4f{
    return vec4f((rgb+q.edge)*q.gain,1.);
}
// A handoff bends both materials through the same lens. Its leading edge
// carries a spectrum contour. Keep the entire crest inside the frame interval
// so neither surface is exposed before the first or after the last frame.
struct Gate { share:f32, spin:f32, relief:f32, light:vec3f }
fn opening(delta:vec2f, angle:f32, time:f32, stage:f32, level:f32)->Gate {
    let tilt=s.variant.w;
    let k=u32(s.variant.z);
    let v=turn(delta,0.61*tilt);
    let r=length(delta);
    let a=angle-tilt;
    let yaw=sign(tilt);
    let beat=s.chapter.w;
    let response=0.118*s.climate.z+0.127*s.climate.w+0.056*beat;
    var line=a;
    var gate=0.;
    var torque=yaw*0.111;
    var edge=0.083;
    var strength=1.;
    if k==0u {
        // A flower which opens petal by petal. The centre opens first.
        let order=select(5.,7.,abs(tilt)>0.54);
        let fluted=cos(order*a-time*0.39);
        let ripple=cos(2.*order*a+0.24*time);
        line=order*a;
        gate=0.094+0.57*r*(1.+0.19*fluted+0.07*ripple);
    }else if k==1u{
        // Two lips of a sung interval unfurl into a sheet of light.
        let sweep=0.191*sin(3.6*v.x+0.77*time)+0.082*sin(v.x*8.7-time*0.39);
        let tide=v.y+0.54*sweep+0.07*tilt+0.11*s.poise.y;
        gate=0.096+0.57*abs(tide)+0.17*v.x*v.x;
        line=v.x*6.21;
        torque=0.116*sin(3.9*v.x-0.5*time);
        edge=0.071;
    }else if k==2u{
        // A three-armed, flaring spiral is drawn through the sub-bass.
        line=3.*a-yaw*(r*8.7+time*0.73);
        let ray=smoothstep(0.,0.4,r);
        gate=0.091+0.571*r+ray*(0.139*sin(line)+0.041*sin(2.*line+0.58));
        torque=0.229*yaw;
        edge=0.097;
    }else if k==3u{
        // A call on one side is answered by a countercurrent on the other.
        let coil=sin(4.5*v.y-time*0.52+tilt);
        line=3.9*v.y+1.6*v.x;
        gate=0.509+yaw*0.34*v.x+0.067*coil+0.037*sin(9.8*v.y+time);
        torque=-yaw*0.141*coil;
        edge=0.11;
    }else if k==4u{
        // The facets grow from a common centre, like a crystal seed.
        let tiled=turn(v,0.15*time*0.247)*3.43;
        let p=abs(fract(tiled)-0.5);
        let crystal=abs(p.x-p.y)+0.27*max(p.x,p.y);
        line=6.*a;
        gate=0.094+0.49*r+0.253*crystal;
        torque=yaw*(0.097+0.047*cos(line));
        edge=0.062;
        strength=0.74;
    }else{
        // A refrain folds the borders inwards around the old silhouette.
        line=4.*a+yaw*(3.23*r+0.275*time);
        let arch=0.158*sin(line)+0.09*cos(2.*line+0.57*time);
        gate=0.914-0.569*r*(1.+arch);
        torque=-0.153*yaw;
    }
    let start=smoothstep(0.,0.184,stage)*(1.-smoothstep(0.815,1.,stage));
    let dye=0.5+0.5*cos(line+0.23*time+1.91*level);
    let live=height(127.*dye,0);
    let crest=sin(2.*line-0.48*time)*live;
    let resonance=0.041*level+0.031*crest;
    let travel=mix(-0.059,1.059,stage);
    let d=clamp(gate+resonance*start,0.068,0.932)-travel;
    let t=1.-smoothstep(-edge,edge,d);
    let arc=start*pin(d,0.126);
    let flash=0.27*pin(d,0.049)+0.55*pin(d,0.006)+0.18*pin(d+0.027,0.0031);
    let fringe=gem(line*2.+0.24*time+1.37*dye,0.87);
    let radiance=fringe*flash*(0.044+0.235*live+0.127*level+response)*start*strength;
    return Gate(t,torque*arc,(0.077+0.043*live)*arc,radiance);
}

// The incoming world opens through a moving, refractive iris. Only pixels
// along the soft join evaluate two surfaces. The clock is in musical time.
fn domain(p:Pixel,id:u32)->Domain {
    let uv=(p.uv-0.5)*vec2f(2.,-2.);
    let aspect=s.view.x/s.view.y;
    let time=s.orbit.x;
    let life=s.orbit.z;
    let delta=uv-focus();
    let xy=delta*vec2f(aspect,1.)/lensScale();
    let a=atan2(xy.y,xy.x);
    let u=0.5-0.49*cos(3.*a+0.29*time);
    let band=height(127.*u,0);
    // Sound waves push a localized deformation through the current material.
    // A low note moves more mass, a high note lights a narrow filament.
    let radius=length(xy);
    // A second strike can arrive while the first wave is still traversing
    // the viewport. Keep its tail moving, so a new onset never snaps the
    // existing displacement back to zero. Lifetimes fit four 134 ms slots.
    let age=s.rings;
    let deltaR=vec4f(radius-0.074)-age*2.79;
    let wavefront=s.weights*(vec4f(1.)-smoothstep(vec4f(0.17),vec4f(0.516),age))
        *smoothstep(vec4f(0.),vec4f(0.056),age)*s.transport.w;
    let q2=deltaR*deltaR;
    let lens=1.-0.753*worldWeight(14.)-0.417*worldWeight(13.);
    let front=lens*dot(wavefront,vec4f(1.)/(1.+q2*31.21));
    let high=s.rhythm2.y*(0.28+0.72*band);
    // Glides move the surrounding material with the same bend as the front.
    let phrase=s.gesture.z*s.transport.w;
    let tip=lean();
    let lift=0.18*phrase*s.poise.y;
    let scaleNote=1.+0.037*s.poise.z*cos(a*3.+time*0.41)*s.transport.w;
    let landscape=(xy-vec2f(0.,lift))*scaleNote;
    let ripple=0.054*front;
    let refraction=0.15*smoothstep(0.12,0.21,radius)*dot(wavefront,vec4f(1.)/(1.+q2*207.11));
    let timeMix=s.chapter.z;
    var step=timeMix;
    if s.chapter.y==7. {step=smoothstep(0.085,1.,timeMix);}
    if s.chapter.x==7. {step=smoothstep(0.,0.915,timeMix);}
    let incoming=u32(s.chapter.y);
    let current=u32(s.chapter.x);
    var gate=Gate(0.,0.,0.,vec3f(0.));
    if incoming!=current {
        gate=opening(delta,a,time,step,band);
    }
    let warped=turn(landscape*(1.+gate.relief-ripple),gate.spin+0.017*front-tip);
    let share=select(1.-gate.share,gate.share,id!=current);
    let edge=exp(-0.39*dot(uv,uv));
    let bottom=1.-0.42*smoothstep(0.74,1.16,abs(uv.y));
    let scale=(0.112+0.888*bottom)*edge*(0.084+1.026*life);
    return Domain(warped,scale*share*(1.+refraction+0.12*high),band,gate.light);
}
@fragment fn wings(p:Pixel)->@location(0) vec4f {
    let q=domain(p,0u);
    if q.gain<=0. {return vec4f(0.);}
    return expose(q,seraph(q.p,s.orbit.x,q.band));
}
@fragment fn palace(p:Pixel)->@location(0) vec4f {
    let q=domain(p,1u);
    if q.gain<=0. {return vec4f(0.);}
    return expose(q,paradise(q.p,s.orbit.x,q.band)*0.83);
}
@fragment fn disk(p:Pixel)->@location(0) vec4f {
    let q=domain(p,2u);
    if q.gain<=0. {return vec4f(0.);}
    return expose(q,starfire(q.p,s.orbit.x,q.band)*0.91);
}
@fragment fn jellies(p:Pixel)->@location(0) vec4f {
    let q=domain(p,3u);
    if q.gain<=0. {return vec4f(0.);}
    return expose(q,drift(q.p,s.orbit.x,q.band));
}
@fragment fn flower(p:Pixel)->@location(0) vec4f {
    let q=domain(p,4u);
    if q.gain<=0. {return vec4f(0.);}
    return expose(q,dahlia(q.p,s.orbit.x,q.band));
}
@fragment fn vision(p:Pixel)->@location(0) vec4f {
    let q=domain(p,5u);
    if q.gain<=0. {return vec4f(0.);}
    return expose(q,oracle(q.p,s.orbit.x,q.band));
}
@fragment fn turbulence(p:Pixel)->@location(0) vec4f {
    let q=domain(p,6u);
    if q.gain<=0. {return vec4f(0.);}
    return expose(q,seaGlass(q.p,s.orbit.x,q.band)*0.91);
}

// Far field in a different depth plane from the directly sampled spectrum.
struct Vapour { q:vec2f, strength:f32, fog:vec3f, ice:vec3f }
fn wake(id:u32, xy:vec2f,t:f32,r:f32,a:f32)->Vapour {
    switch id {
        case 7u: {
            let ring=0.42+0.23*cos(3.*a+0.26*t)+0.11*cos(6.*a-0.13*t);
            let p=turn(xy,-0.24*t-0.13*r)*(1.+0.33*ring);
            let q=p+0.29*vec2f(sin(1.78*p.y+0.19*t),cos(1.78*p.x-0.21*t));
            return Vapour(q,0.51+0.43*pin(r-ring-0.71,0.22),vec3f(0.63,0.043,0.21),vec3f(0.27,0.24,1.31));
        }
        case 8u: {
            let q=vec2f(abs(xy.x),xy.y-0.33*xy.x*xy.x)+vec2f(-0.72,0.51);
            return Vapour(turn(q,0.21*cos(t*0.371)),0.92+0.54*pin(q.y+0.39,0.37),vec3f(0.048,0.43,0.48),vec3f(1.57,0.22,0.21));
        }
        case 9u: {
            let w=1.47*log(0.29+r)-0.06*t;
            let lobe=0.51+0.33*cos(a+w*2.31-0.34*t);
            let q=turn(xy,w+0.82*lobe);
            return Vapour(q,0.33+0.91*lobe,vec3f(0.008,0.39,0.37),vec3f(0.81,0.39,0.163));
        }
        case 10u: {
            let radius=0.11*cos(6.*a+0.54*t);
            let q=turn(xy*(1.+radius),r*0.71+0.13*t);
            return Vapour(q,0.58+0.54*pin(r-1.08+radius,0.28),vec3f(0.37,0.019,0.48),vec3f(0.95,0.15,0.37));
        }
        case 11u: {
            let q=vec2f(xy.x-0.783*sin(0.184*t),xy.y-0.26*cos(xy.x*2.3+0.31*t));
            return Vapour(q*vec2f(0.68,1.32),0.57+1.1*pin(abs(q.y)-0.73,0.28),vec3f(0.026,0.17,0.52),vec3f(0.09,0.69,1.27));
        }
        default: {
            return Vapour(xy,0.,vec3f(0.04,0.02,0.091),vec3f(0.14,0.07,0.49));
        }
    }
}
fn vapourField(p:vec2f, r:f32, a:f32, band:f32)->vec3f {
    let t=s.orbit.x;
    let fromScene=select(s.form.y,s.form.x,s.chapter.x==7.);
    let toScene=select(s.form.x,s.form.y,s.chapter.y==7.);
    var field=wake(u32(fromScene),p,t,r,a);
    if fromScene!=toScene {
        let into=wake(u32(toScene),p,t,r,a);
        let h=shapeBlend();
        field=Vapour(mix(field.q,into.q,h),mix(field.strength,into.strength,h),mix(field.fog,into.fog,h),mix(field.ice,into.ice,h));
    }
    let q=field.q;
    let near=1.+0.051*s.feeling.w;
    var x=1.63*q*near;
    var mist=0.;
    var vein=0.;
    var w=1.;
    for (var k=0;k<4;k++){
        let index=f32(k);
        let a0=sin(x.yx+vec2f(1.19,0.37)*x+vec2f(-0.107*t,0.133*t));
        let v=x+0.857*a0;
        let line=cos(v.x+0.21*t)+sin(v.y+0.127*t);
        mist+=w*pin(line,0.39);
        vein+=w*(pin(line,0.058)+0.91*pin(abs(line)-0.117,0.024));
        x=vec2f(v.x+v.y,v.y-v.x)*1.146+vec2f(1.76,0.64);
        w*=0.71;
    }
    let scatter=0.5+0.5*cos(3.3*r-0.38*t+1.61*sin(3.*a+t*0.119));
    let lattice=0.052*mist*mist+0.065*vein;
    let tint=mix(field.fog,field.ice,0.366*scatter+0.234*mist);
    let depth=field.strength*(0.32+0.68*smoothstep(0.39,1.024,r));
    let pulse=0.63+0.46*band+0.21*s.rhythm2.x;
    return tint*(lattice*pulse*depth);
}

// Indigo void and an animated diffraction pattern seen through the live opening.
@fragment fn nocturne(p:Pixel)->@location(0) vec4f {
    let q=domain(p,7u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let sanctuary=worldWeight(11.);
    if sanctuary>=1. {return expose(q,skyward(q.p,t,q.band));}
    let r=length(q.p)+0.00001;
    let a=atan2(q.p.y,q.p.x);
    let st=sin(5.*a+1.49*r+0.17*t);
    let centerMist=exp(-0.91*r*r)*vec3f(0.019,0.021,0.084);
    let edge=(0.071+0.85*q.band)*(0.017+0.023*st*st)*pin(r-0.839,0.38);
    var color=centerMist+vec3f(0.86,0.26,0.92)*edge;
    let tunnel=mix(select(0.,1.,s.form.x==12.),select(0.,1.,s.form.y==12.),smoothstep(0.085,0.92,s.form.z));
    if tunnel<0.999 {
        color+=vapourField(q.p,r,a,q.band);
    }
    if tunnel>0. {
        let uv=q.p-vanishingPoint(t);
        let d=length(uv)+0.00001;
        let angle=atan2(uv.y,uv.x);
        let star=0.5+0.5*cos(angle*8.+0.39*t+3.18*sqrt(d));
        let curl=d*(1.+0.16*star+0.062*sin(angle*16.-0.54*t));
        let ring=pin(curl-0.086-0.56*s.chapter.w*0.017,0.009);
        let eye=pin(d,0.096)*(0.43+0.61*sq(star));
        let ray=pin(sin(angle*4.+0.27*t+0.83*sqrt(d)),0.082);
        let shaft=(0.36+0.64*q.band)*ray*pin(d,0.242);
        let lamp=vec3f(1.87,0.19,0.073)*ring+vec3f(0.981,0.119,0.391)*(eye+0.81*shaft);
        color+=tunnel*(lamp+vec3f(0.19,0.72,0.99)*pin(d,0.043));
    }
    if sanctuary>0. {
        color=mix(color,skyward(q.p,t,q.band),sanctuary);
    }
    return expose(q,color);
}
