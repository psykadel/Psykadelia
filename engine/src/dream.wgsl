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
    let fall=s.descent.x*vec2f(0.19*s.descent.z*sin(4.7*s.descent.w),-0.221+0.19*s.descent.w);
    return fall+vec2f(0.,0.027)+s.camera.xy*vec2f(min(1.,s.view.y/s.view.x),1.)+s.transport.w*(orbit+sway)*(1.-0.61*worldWeight(13.));
}
fn lean()->f32 {
    let phrase=s.gesture.z;
    let sway=0.036*s.pose.x+0.057*s.pose.z+0.015*s.tone.w*s.sync.z;
    return s.camera.w+s.transport.w*(0.13*s.poise.x+0.069*phrase*(s.poise.z-0.31)+sway);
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
    return (0.881+(0.103*s.feeling.w+expression)*s.transport.w+0.067*s.chapter.w)*fit*(1.+s.camera.z);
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
fn crestBand(angle:f32,time:f32)->f32 {
    let u=0.5-0.49*cos(3.*angle+0.29*time);
    return height(127.*u,0);
}
struct Gate { share:f32, spin:f32, relief:f32, light:vec3f, band:f32 }
fn opening(delta:vec2f, point:vec2f, angle:f32, time:f32, stage:f32, incoming:bool)->Gate {
    let tilt=s.variant.w;
    let k=u32(s.variant.z);
    let v=turn(delta,0.61*tilt);
    let r=length(delta);
    let a=angle-tilt;
    let yaw=sign(tilt);
    let travel=mix(-0.106,1.106,stage);
    let beat=s.chapter.w;
    let response=0.118*s.climate.z+0.127*s.climate.w+0.056*beat;
    var line=a;
    var gate=0.;
    var torque=yaw*0.111;
    var edge=0.044;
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
        edge=0.038;
    }else if k==2u{
        // A three-armed, flaring spiral is drawn through the sub-bass.
        line=3.*a-yaw*(r*8.7+time*0.73);
        let ray=smoothstep(0.,0.4,r);
        gate=0.091+0.571*r+ray*(0.139*sin(line)+0.041*sin(2.*line+0.58));
        torque=0.229*yaw;
        edge=0.051;
    }else if k==3u{
        // A call on one side is answered by a countercurrent on the other.
        let coil=sin(4.5*v.y-time*0.52+tilt);
        line=3.9*v.y+1.6*v.x;
        gate=0.509+yaw*0.34*v.x+0.067*coil+0.037*sin(9.8*v.y+time);
        torque=-yaw*0.141*coil;
        edge=0.058;
    }else if k==4u{
        // The facets grow from a common centre, like a crystal seed.
        let tiled=turn(v,0.15*time*0.247)*3.43;
        let p=abs(fract(tiled)-0.5);
        let crystal=abs(p.x-p.y)+0.27*max(p.x,p.y);
        line=6.*a;
        gate=0.094+0.49*r+0.253*crystal;
        torque=yaw*(0.097+0.047*cos(line));
        edge=0.033;
        strength=0.74;
    }else if k==5u{
        // A refrain folds the borders inwards around the old silhouette.
        line=4.*a+yaw*(3.23*r+0.275*time);
        let arch=0.158*sin(line)+0.09*cos(2.*line+0.57*time);
        gate=0.914-0.569*r*(1.+arch);
        torque=-0.153*yaw;
    }else if k==6u{
        // Organ reeds rise on a syncopated ripple. Keep the faces flat
        // enough to recognise the incoming picture between adjacent slats.
        let x=v.x*5.3;
        let col=floor(x);
        let side=smoothstep(0.823,0.997,fract(x));
        let seq=col*2.39+0.41*time;
        let high=mix(cos(seq),cos(seq+2.39),side);
        gate=0.481-0.317*v.y+0.204*high+0.097*yaw*v.x;
        line=x+0.71*high;
        torque=0.097*high;
        strength=0.73;
        edge=0.051;
    }else if k==7u{
        // Nested echo fronts, with a separate moving rim on each ring.
        let wave=r*12.11+0.47*cos(3.*a+time*0.33)*smoothstep(0.,0.31,r);
        let pulse=cos(wave-0.41*time);
        gate=0.319+0.213*r+0.197*pulse;
        line=3.*a+wave;
        torque=yaw*0.117*pulse;
        strength=0.73;
        edge=0.071;
    }else if k==8u{
        // Offset rows of bubbles expand and meet. Use the nearer centre
        // from the two sublattices so no grid divisions are visible.
        let tile=v*3.13+vec2f(0.17*sin(0.51*time),0.143*time);
        let p=fract(tile)-0.5;
        let q=abs(p)-0.5;
        let distance=sqrt(min(dot(p,p),dot(q,q)));
        gate=0.039+1.09*distance+0.191*r+0.053*sin(7.*v.x+time*0.37);
        line=6.*a+5.31*distance;
        strength=0.557;
        torque=0.047*yaw;
        edge=0.081;
    }else if k==9u{
        // Swing opens opposite vanes around the axis of the same pinwheel.
        line=2.*a+0.81*yaw*r+0.34*time;
        let radial=smoothstep(0.,0.31,r);
        gate=0.449+0.311*cos(line)*radial+0.077*r;
        torque=yaw*0.211*radial;
        edge=0.073;
    }else if k==10u{
        // A paper concertina unfolds from a zigzag across the page.
        let fold=2.*abs(fract(2.137*v.y+0.217*cos(time*0.39))-0.5)-0.5;
        let page=yaw*v.x+0.791*fold;
        gate=0.119+0.539*abs(page)+0.079*v.y;
        line=v.y*9.13+page*3.;
        torque=0.071*sin(13.43*v.y+time*0.371);
        edge=0.063;
        strength=0.83;
    }else if k==11u{
        // Wet ink spreading up the paper. The deeper dye sinks first.
        let w=turn(v,0.29)*vec2f(2.91,1.61);
        let cloud=weaveCloud(w+vec2f(time*0.057,-time*0.173));
        gate=0.451+0.329*v.y+0.627*(cloud-0.43);
        line=3.7*v.x+5.63*cloud;
        torque=0.163*(cloud-0.5);
        edge=0.082;
        strength=0.63;
    }else if k==12u{
        // Two ripples meet. Trace both channels along the same line of
        // interference so that a stereo phase change splits the seam.
        let ears=vec2f(0.42+0.21*s.stereo.y,0.);
        let left=length(v+ears);
        let right=length(v-ears);
        let lane=0.5+0.49*sin(2.7*v.y+0.31*time);
        let index=lane*255.;
        let i=u32(index);
        let pens=mix(bands.waveform[i],bands.waveform[i+1u],fract(index));
        line=6.4*(left-right)+0.54*time;
        let fringe=sin(line+0.47*(pens.x-pens.y));
        gate=0.073+0.34*(left+right)+0.147*fringe+0.052*tilt*v.y;
        torque=0.139*fringe;
        strength=0.82;
        edge=0.047;
    }else{
        // Keep both worlds visible between the turns of a logarithmic
        // spiral. Release successive turns as the chord opens.
        let reach=smoothstep(0.,0.24,r);
        let winding=2.88*log(0.1+r)+0.36*time;
        line=4.*a+yaw*winding;
        let blade=cos(line+0.68*sin(2.*a-winding));
        let glint=cos(9.2*winding-0.4*blade+0.87*s.chord.w);
        gate=0.35+0.18*r+reach*(0.255*blade+0.069*glint);
        torque=yaw*(0.12*blade+0.13);
        strength=0.67;
        edge=0.057;
    }
    // Preserve each crossing's character around the outside. At the
    // throat, reveal the next material through the live wire surface.
    if s.flight.z>0. {
        let radius=length(point);
        var contour=radius*(1.+0.13*sin(3.*angle-6.*radius+tilt));
        var lock=0.57;
        if s.flight.x==1. {
            contour=radius;
            lock=0.96;
            line=angle*6.+radius*13.;
        }
        if s.flight.x==2. {
            let spiral=angle+3.91*radius*s.flight.y;
            contour=radius*(1.+0.19*cos(6.*spiral)+0.21*cos(2.*spiral));
            line=2.*spiral;
            lock=0.84;
        }
        if s.flight.x==3. {
            let bay=abs(point*vec2f(1.29,1.));
            contour=mix(max(bay.x,bay.y),radius,0.41+0.53*s.flight.y);
            line=angle*4.;
            lock=0.91;
        }
        gate=mix(gate,0.277+0.76*contour,lock*smoothstep(0.,0.71,s.flight.z));
        edge+=0.026*s.flight.z;
    }
    let start=smoothstep(0.,0.184,stage)*(1.-smoothstep(0.815,1.,stage));
    // Feather the moving boundary most where the two worlds intertwine.
    // Narrow it again at the ends so each world arrives fully intact.
    edge=0.044+0.68*edge+0.068*start;
    // The crest can move by at most 0.011 * 1.31 + 0.007. The
    // soft ends below never cross the shoulder. Skip both spectrum
    // lookups only where the entire displaced band is already hidden.
    let shoulder=0.303;
    let reach=0.022;
    if (incoming && min(gate-reach,0.5+shoulder)>travel+edge)
      || (!incoming && max(gate+reach,0.5-shoulder)<travel-edge) {
        return Gate(0.,0.,0.,vec3f(0.),0.);
    }
    // Sample a band along the crest. A panned note lights its
    // own side, passing through a neutral region at the centre.
    let dye=0.5+0.493*cos(line+0.23*time+0.491*s.melody.x);
    let detail=sampleDetail(127.*dye,0);
    let bank=clamp(delta.x*3.71,-1.,1.)*(2.*detail.x-1.);
    let live=satur((0.91*detail.w+0.37*detail.z)*(1.+0.67*bank));
    let crest=sin(2.*line-0.48*time)*live;
    let level=crestBand(angle,time);
    let resonance=0.011*min(level,1.31)+0.007*crest;
    // Roll off the extremes instead of clamping all four corners to
    // the same arrival time. The range (0.024,0.976) leaves room for
    // the widest overlap at both endpoints of the transition.
    let signedGate=gate+resonance*start-0.5;
    let over=max(0.,abs(signedGate)-shoulder);
    let d=0.5+signedGate-sign(signedGate)*over*over/(0.173+over)-travel;
    let t=1.-smoothstep(-edge,edge,d);
    let share=select(1.-t,t,incoming);
    if share<=0. {return Gate(0.,0.,0.,vec3f(0.),0.);}
    let arc=start*pin(d,0.178);
    // Two colours straddle the shadow. Percussion and emphasis on
    // the lead open them apart, then a chord release changes the hue.
    let fringe=gem(line*2.+0.24*time+1.37*dye+0.91*s.chord.w,0.87);
    let depth=pin(d,0.024);
    let space=0.014+0.008*beat+0.006*s.melody.z;
    let key=pin(d+space,0.007);
    let echo=pin(d-space,0.006);
    let luster=0.063*pin(d,0.069)+0.073*depth;
    let hollow=1.-depth*(0.17*start*strength);
    let pair=fringe*(key+luster)+fringe.brg*echo*0.493;
    let radiance=pair*(0.029+0.24*live+0.046*level+0.49*response)*start*strength;
    return Gate(share*hollow,torque*arc,(0.077+0.043*live)*arc,radiance,level);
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
    let timeMix=s.chapter.z;
    var step=timeMix;
    if s.chapter.y==7. {step=smoothstep(0.085,1.,timeMix);}
    if s.chapter.x==7. {step=smoothstep(0.,0.915,timeMix);}
    let incoming=u32(s.chapter.y);
    let current=u32(s.chapter.x);
    var gate=Gate(1.,0.,0.,vec3f(0.),0.);
    if incoming!=current {
        gate=opening(delta,xy,a,time,step,id!=current);
        if gate.share<=0. {return Domain(vec2f(0.),0.,0.,vec3f(0.));}
    } else {
        gate.band=crestBand(a,time);
    }
    let band=gate.band;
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
    var spin=gate.spin+0.017*front-tip;
    if s.flight.z>0. {
        // Radial parallax keeps the throat steady while the outer material
        // sweeps past. Sample outgoing and incoming worlds in one space.
        let bend=s.flight.z*smoothstep(0.12,1.03,radius);
        spin+=0.54*bend*s.variant.w;
        if s.flight.x==2. {
            spin+=1.87*bend*(s.flight.y-0.26);
        }
    }
    let warped=turn(landscape*(1.+gate.relief-ripple),spin);
    let edge=exp(-0.39*dot(uv,uv));
    let bottom=1.-0.42*smoothstep(0.74,1.16,abs(uv.y));
    let scale=(0.112+0.888*bottom)*edge*(0.084+1.026*life);
    var light=gate.light;
    if s.flight.x>=2. && s.flight.z>0. {
        // Hold the heart of the flower or the distant lamp in view
        // while the surrounding material changes hands.
        let lamp=pin(length(landscape),0.042);
        light+=s.flight.z*vec3f(1.73,0.81,0.27)*lamp*(0.84+band);
    }
    return Domain(warped,scale*gate.share*(1.+refraction+0.12*high),band,light);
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
    return expose(q,lotus(q.p,s.orbit.x,q.band));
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

// Two staggered rows of projecting niches. The next arch hides a
// different depth of glass on each side as you pass under the crown.
fn passageHall(d:f32,a:f32,t:f32,band:f32)->vec3f {
    if d<=0.153 {return vec3f(0.);}
    let e=edition(12.);
    let n=passageOrder(e);
    let hand=passageHand(e);
    let z=log2(d/0.148);
    let spiral=hand*(0.013*t+0.034*z+0.005*cos(2.7*z-0.47*t))+0.137*e;
    let theta=a/TAU+spiral;
    let x=2.*fract(n*theta+0.5)-1.;
    let w=abs(x);
    let angle=0.5+0.5*cos(3.*a-0.34*t+1.91*z);
    let key=pitchLight(12.*fract(theta))*s.tonality.z;
    let course=0.772*z-0.25*s.wheel.z-0.051*t;
    let width=0.241+0.05*s.chord.x;
    // Alternate rows sit half a cell apart. Measure both faces from
    // the same arch so their bevels meet at the same height.
    let v0=width*(1.-w)*(0.93-0.19*w);
    let v1=0.5+width*w*(0.74+0.19*w);
    let f=fract(course-v0);
    let span=v1-v0;
    let layer=f>span;
    let tall=select(span,1.-span,layer);
    let h=select(f,f-span,layer);
    let k=h/tall;
    let u=select(x,x-select(-1.,1.,x>=0.),layer);
    let b=abs(u);
    let pixel=fieldPixel()/d;
    let px=min(0.13,pixel*1.79);
    // The intrados falls into shadow. The upper bevel catches the light of
    // the next row, with a second, narrower reflection inside each recess.
    let skew=u*(1.-smoothstep(0.73,1.,b));
    let face=0.5+0.5*skew/(0.12+abs(skew));
    let seam=min(k,1.-k);
    let rib=min(h,tall-h);
    let wall=max(0.88*b+0.57*abs(k-0.59),abs(k-0.59)+0.37*b)-0.314;
    let inner=smoothstep(-0.087,0.012,wall);
    let crown=thread(wall,0.012,2.*px);
    let inset=thread(wall+0.079,0.008,1.73*px);
    let arc=thread(rib,0.008,1.33*px);
    let rim=thread(seam-0.081,0.013,1.64*px);
    let fret=thread(wall-0.056,0.013,1.62*px);
    let cut=abs(0.8-k-0.49*b);
    let shoulder=thread(cut,0.017,2.2*px)*smoothstep(0.14,0.19,b);
    let d2=abs(k-0.591)+0.711*b;
    let jewel=thread(d2,0.071,1.81*px);
    let shade=smoothstep(0.,0.29,k)*(1.-smoothstep(0.77,1.,k));
    let plane=0.5+0.5*cos(1.87*z+3.*a-0.21*t+1.9*skew);
    let panel=smoothstep(-0.096,0.073,0.531*b+0.29-k);
    let under=0.029+0.971*sq(1.-smoothstep(0.12,0.973,b));
    let lip=pin(wall-0.055,0.082);
    let gem=thread(0.62*abs(b-0.642)+abs(k-0.41),0.059,1.83*px);
    let gleam=sq(sq(plane));
    let blue=mix(vec3f(0.104,0.011,0.37),vec3f(0.023,0.11,0.39),angle);
    let sun=vec3f(1.27,0.177,0.051);
    let ice=vec3f(0.023,1.43,1.38);
    let dye=mix(ice,vec3f(0.16,0.032,1.191),angle);
    let lit=0.14+0.86*sq(angle);
    // The kick reaches each facet from the vanishing point. Use the
    // stereo position of that strike even if the next one has arrived.
    let beat=front(0u,vec4f(0.13*z+0.079),0.21,0.63,cos(a))*s.transport.w;
    let molten=0.21+1.27*key+0.29*band+0.57*beat;
    let edge=mix(sun,dye,0.49+0.471*cos(5.*a-0.41*t+5.*z));
    let tile=blue*(0.013+0.27*panel*face+0.193*sq(lip))+0.217*dye*gleam*face*under;
    let recess=ice*0.07*face+0.26*edge*inset;
    let rimlight=(edge*0.581*arc+ice*0.114*rim)*(0.24+0.51*lit+0.61*key+0.21*beat);
    let facet=0.19*shoulder+0.26*crown+0.19*fret+0.41*gem;
    let glint=(sun*facet+sq(jewel)*1.13*(ice+0.65*sun))*molten;
    let relief=shade*(mix(recess,tile,inner)+glint);
    let edgeFade=1.-0.48*smoothstep(0.79,1.69,d);
    return (rimlight+relief)*smoothstep(0.153,0.382,d)*edgeFade;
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
    // Skyward and Passage supply complete skies of their own.
    // Keep the third backdrop out of a direct crossing between them.
    let direct=(s.form.x==11. && s.form.y==12.) || (s.form.x==12. && s.form.y==11.);
    if tunnel<0.999 && !direct {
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
        color+=tunnel*(passageHall(d,angle,t,q.band)*1.42+lamp+vec3f(0.19,0.72,0.99)*pin(d,0.043));
    }
    if sanctuary>0. {
        color=mix(color,skyward(q.p,t,q.band),sanctuary);
    }
    return expose(q,color);
}
