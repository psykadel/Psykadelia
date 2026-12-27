// Intact plumes are attached to the frequency and age of a real strike.
// A vertex is evaluated directly from its acoustic timestamp. No trail
// buffer, history of displayed pixels or per-frame particle integration.
@vertex fn eject(@builtin(vertex_index) vertex:u32,@builtin(instance_index) id:u32)->Wire {
    let slot=id/64u;
    let strike=(s.strikes[slot/4u]>>(8u*(slot%4u)))&255u;
    let group=strike/4u;
    let index=strike%4u;
    let age=s.marks[2u*group][index];
    let velocity=s.marks[2u*group+1u][index];
    let span=PLUME_SPANS[group];
    let phase=age/span;
    if phase>=1. || velocity<=0. || s.transport.w<0.5 {
        return Wire(vec4f(-2.,-2.,0.,1.),vec3f(0.),0.,0.,0.);
    }
    let strand=id%64u;
    let side=select(-1.,1.,strand%2u==1u);
    let seed=strand/2u+group*32u;
    let bloom=seed/4u;
    let a=random(bloom+117u);
    let b=random(bloom+941u);
    let c=random(seed+3791u);
    let pan=s.side[group][index];
    let snare=group==1u;
    let metal=group==2u;
    let vein=seed%4u;
    let inner=snare && vein>=2u;
    // Keep all four strokes of each snare or cymbal on a shared arc.
    let branch=select(0.,f32(vein)/3.-0.5,group==0u);
    let arc=0.77*random(bloom+47u)+0.211*select(b,c,group==0u);
    let local=fract(f32(bloom)*0.381966);
    let treble=min(s.glint[index]*0.85+0.037,0.831)+0.153*a;
    // The onset centroid determines ray angle, reach and colour.
    let shine=satur((s.glint[index]-0.831)*7.07);
    let q=select(0.019+0.201*a,select(0.409+0.278*a,treble,metal),group>0u);
    let k=u32((1.+side*(q+branch*0.024))*0.5*f32(STEPS)+0.5);
    let ratio=vec2f(s.view.y/s.view.x,1.);
    // Invert the quadratic time coordinate used by tide() so particles
    // march with the original stroke as its note recedes into the fold.
    let lag=age*60./(218.*max(s.style.w,0.28));
    let col=(sqrt(0.147*0.147+3.412*lag)-0.147)/1.706*f32(ROWS-1u);
    let anchor=k+u32(col)*ROW_WIDTH;
    let start=knots[anchor];
    let next=knots[anchor+ROW_WIDTH];
    var origin=mix(start.pos,next.pos,fract(col));
    // A folded treble band can fall entirely on one side or outside
    // the viewport. Reflect a few rays across the vertical axis and
    // draw their anchor in from the rim so either channel still reads.
    if metal && (bloom&1u)==1u {
        let edge=max(abs(origin.x),abs(origin.y));
        let at=origin*min(1.,0.649/max(0.001,edge));
        origin=vec2f(side*sqrt(at.x*at.x+0.0181),at.y);
    }
    let power=mix(start.pad,next.pad,fract(col));
    let relative=(origin-center())/ratio;
    let horizontal=side*(0.53+0.41*b);
    let aim=relative+vec2f(horizontal,0.18+0.21*sin(TAU*b));
    let curl=1.01+0.57*velocity+0.37*s.sync.z+0.52*(b-0.5);
    let twist=select(2.37,select(-curl,0.42,metal),group>0u);
    let spread=select(1.41,1.53+0.55*s.sync.w,snare);
    let tilt=side*(spread*(local-0.5)+0.257*s.tone.w+0.416*branch)
        +select(0.,0.17*pan+0.19*s.pose.x,snare);
    var scatter=0.;
    var pitch=0.;
    if metal {
        scatter=sin(0.941*s.orbit.x+17.91*a+3.17*shine-2.71*age);
        pitch=(shine-0.491)*(0.39+0.531*b)+0.171*scatter;
    }
    let angle=tilt+side*pitch+side*twist*(0.44+0.56*arc)*phase;
    var direction=turn(aim,angle)*inverseSqrt(0.086+dot(aim,aim));
    var bend=side*twist*(0.91-0.38*b-0.19*branch);
    // Eject from the live wire away from the cave's vanishing point.
    let cave=smoothstep(0.41,0.93,worldWeight(46.));
    if cave>0. {
        let g=gyroidFlight();
        let lift=vec2f(0.,0.18*s.gesture.z*s.poise.y*s.transport.w);
        let centerLine=turn(-g.lens*g.sway,g.tilt+lean());
        let ray=relative-(centerLine+lift)*lensScale();
        let radial=ray*inverseSqrt(0.0029+dot(ray,ray));
        let sweep=select(0.73,select(-1.09,0.71,metal),group>0u);
        let bias=side*(sweep*(0.41+phase*0.39)+0.69*(local-0.5)+0.23*branch);
        direction=mix(direction,turn(radial,bias),cave);
        bend=mix(bend,-1.49*side*sweep*(0.49+0.729*b),cave);
    }
    let normal=vec2f(-direction.y,direction.x);
    let along=f32(vertex/2u)/18.;
    let reach=phase*(1.39-0.39*phase)+select(0.,0.54*phase*(1.-phase),snare);
    let distance=(0.451+0.591*arc)*(0.41+0.67*velocity)*(1.+0.34*branch);
    let tail=select(select(0.63,0.87,metal)+0.11*b,0.92+0.08*b,snare);
    // Two outer arcs open like a feather. A second, shorter pair traces
    // an eye along its spine. Use the curve derivative for even line width.
    let travel=select(along,0.34+0.53*along,inner);
    let step=1.-tail*(1.-travel);
    let sweep=step*reach*distance;
    let rim=select(-1.,1.,(vein&1u)!=0u);
    let fan=0.46+0.65*velocity+0.47*a+0.27*phase;
    let wing=select(0.,side*rim*fan,snare);
    let lobe=along*(1.-along);
    let lift=wing*lobe*select(along,0.245,inner);
    let curve=sweep*(1.-step)*bend+reach*distance*lift;
    let slope=(1.-2.*step)*bend+(wing/tail)
        *select(along*(2.-3.*along),(0.245/0.53)*(1.-2.*along),inner);
    var tangent=direction+slope*normal;
    var offset=direction*sweep+normal*curve;
    var taper=0.;
    var bead=0.;
    // Each cymbal glint lives on one bent thread. The other three
    // strips share its anchor, direction and acoustic age.
    if metal {
        let d=reach*distance;
        let shimmer=0.59+0.41*sin(7.21*phase+17.*a);
        let extent=(0.113+0.093*b+0.139*shine*shimmer)*(0.61+0.441*velocity);
        let cut=0.781+0.107*a+0.079*scatter;
        let socket=direction*cut+normal*(cut*(1.-cut)*bend);
        let slant=0.41*scatter+0.377*side*(1.-2.*phase);
        let flare=direction+normal*slant;
        let across=normal-direction*slant;
        let x=2.*along-1.;
        let sparkle=1.-abs(x);
        if vein==0u{
            let fleck=1.-abs(2.*fract(3.7*along+0.51*b)-1.);
            bead=0.267+0.317*fleck+0.471*pin(step-cut,0.085);
        }else if vein==1u{
            tangent=across;
            offset=d*(socket+x*extent*across);
            taper=0.81*sparkle;
            bead=0.131+0.81*sq(sparkle);
        }else{
            // The outer rays open into facets as the strike decays.
            // Their tangent keeps the line width steady through the turn.
            let prism=smoothstep(0.09,0.69,phase)*(0.141+0.837*shine);
            let dy=0.79*rim*sq(sparkle);
            let ray=0.81*flare+rim*0.59*across;
            tangent=mix(ray,flare-1.58*rim*sign(x)*sparkle*across,prism);
            offset=d*(socket+extent*mix(x*ray,x*flare+dy*across,prism));
            taper=0.43*sparkle;
            bead=0.119+0.543*sparkle;
        }
    }
    let axis=vec2f(-tangent.y,tangent.x)*inverseSqrt(max(0.00001,dot(tangent,tangent)));
    let xy=origin+offset*ratio;
    let tip=smoothstep(0.82,0.941,along)*(1.-smoothstep(0.941,1.,along));
    let jewel=select(tip,bead,metal);
    let accentWidth=select(0.,1.35*lobe,snare && !inner)+0.71*taper;
    let width=(0.387+0.612*along+1.43*jewel*b+accentWidth)*clamp(s.view.y/1180.,0.79,2.);
    let edge=select(-1.,1.,vertex%2u==1u)*(3.9*width+0.64);
    let pos=xy+axis*edge*2./s.view.xy;
    let attack=mix(velocity,sqrt(velocity),select(0.,0.49,group>0u));
    let route=speaker(xy)*pan;
    let amplitude=attack*(1.+0.91*route)*select(1.,1.+0.379*route,metal);
    let fade=smoothstep(0.,select(0.16,0.125,snare),phase)*(1.-smoothstep(0.28,1.,phase));
    let fadeOut=1.-smoothstep(0.88,1.06,max(abs(xy.x),abs(xy.y)));
    let light=(1.+1.31*cave)*(0.106+0.19*power+0.12*b)*(0.31+0.68*along+0.89*jewel)*(0.51+0.49*c);
    let core=select(vec3f(1.67,0.47,0.026),vec3f(0.092,1.27,1.46),snare);
    let iris=mix(vec3f(0.71,0.26,1.51),vec3f(1.57,0.51,0.036),velocity);
    let glaze=mix(vec3f(1.74,0.36,0.049),vec3f(0.137,1.13,1.74),satur(shine+0.259*rim+0.161*scatter));
    let color=mix(select(select(core,iris,inner),glaze,metal),vec3f(1.39,1.23,1.64),0.54*jewel);
    let vignette=smoothstep(0.,select(0.47,0.21,group>0u),along)*(1.-smoothstep(0.89,1.,along));
    let accent=select(1.,select(1.65,1.14,inner),snare);
    let weight=select(accent,0.27+2.31*jewel+0.301*taper,metal);
    let gain=fade*fadeOut*amplitude*light*s.orbit.z*vignette*weight;
    return Wire(camera(pos),pigment(color)*gain,edge,width,0.);
}

@fragment fn ember(w:Wire) -> @location(0) vec4f {
    let x=w.offset/(w.width+0.189);
    let glow=exp(-1.71*x*x)+0.137*exp(-0.217*x*x);
    return vec4f(1.-exp(-1.49*w.rgb*glow),0.)*(1.-s.solo.x);
}
