// Intact plumes are attached to the frequency and age of a real strike.
// A vertex is evaluated directly from its acoustic timestamp. No trail
// buffer, history of displayed pixels or per-frame particle integration.
@vertex fn eject(@builtin(vertex_index) vertex:u32,@builtin(instance_index) id:u32)->Wire {
    let group=id/256u;
    let index=(id/64u)%4u;
    let age=s.marks[2u*group][index];
    let velocity=s.marks[2u*group+1u][index];
    let span=select(0.401,select(0.317,0.217,group==2u),group>0u);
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
    let branch=f32(seed%4u)/3.-0.5;
    let arc=0.77*random(bloom+47u)+0.211*c;
    let local=fract(f32(bloom)*0.381966);
    let treble=min(s.glint[index]*0.85+0.037,0.831)+0.153*a;
    let q=select(0.019+0.201*a,select(0.409+0.278*a,treble,group==2u),group>0u);
    let k=u32((1.+side*(q+branch*0.024))*0.5*f32(STEPS)+0.5);
    let ratio=vec2f(s.view.y/s.view.x,1.);
    // Invert the quadratic time coordinate used by tide() so particles
    // march with the original stroke as its note recedes into the fold.
    let lag=age*60./(218.*max(s.style.w,0.28));
    let col=(sqrt(0.147*0.147+3.412*lag)-0.147)/1.706*f32(ROWS-1u);
    let anchor=k+u32(col)*ROW_WIDTH;
    let start=knots[anchor];
    let next=knots[anchor+ROW_WIDTH];
    let origin=mix(start.pos,next.pos,fract(col));
    let power=mix(start.pad,next.pad,fract(col));
    let relative=(origin-center())/ratio;
    let horizontal=side*(0.53+0.41*b);
    let aim=relative+vec2f(horizontal,0.18+0.21*sin(TAU*b));
    let fast=select(0.,1.,group==2u);
    let twist=select(2.37,select(-1.48,0.42,group==2u),group>0u);
    let tilt=side*(1.41*(local-0.5)+0.257*s.tone.w+0.416*branch);
    let angle=tilt+side*twist*(0.44+0.56*arc)*phase;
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
        let sweep=select(0.73,select(-1.09,0.71,group==2u),group>0u);
        let bias=side*(sweep*(0.41+phase*0.39)+0.69*(local-0.5)+0.23*branch);
        direction=mix(direction,turn(radial,bias),cave);
        bend=mix(bend,-1.49*side*sweep*(0.49+0.729*b),cave);
    }
    let normal=vec2f(-direction.y,direction.x);
    let along=f32(vertex/2u)/18.;
    let reach=phase*(1.39-0.39*phase);
    let distance=(0.451+0.591*arc)*(0.41+0.67*velocity)*(1.+0.34*branch);
    let tail=0.63+0.24*fast+0.11*b;
    let step=1.-tail*(1.-along);
    let sweep=step*reach*distance;
    let curve=sweep*(1.-step)*bend;
    let tangent=direction+(1.-2.*step)*bend*normal;
    let axis=vec2f(-tangent.y,tangent.x)*inverseSqrt(max(0.00001,dot(tangent,tangent)));
    let offset=direction*sweep+normal*curve;
    let xy=origin+offset*ratio;
    let jewel=smoothstep(0.82,0.941,along)*(1.-smoothstep(0.941,1.,along));
    let width=(0.387+0.612*along+1.43*jewel*b)*clamp(s.view.y/1180.,0.79,2.);
    let edge=select(-1.,1.,vertex%2u==1u)*(3.9*width+0.64);
    let pos=xy+axis*edge*2./s.view.xy;
    let pan=s.side[group][index];
    let amplitude=velocity*(1.+0.91*side*pan);
    let fade=smoothstep(0.,0.16,phase)*(1.-smoothstep(0.28,1.,phase));
    let fadeOut=1.-smoothstep(0.88,1.06,max(abs(xy.x),abs(xy.y)));
    let light=(1.+1.31*cave)*(0.106+0.19*power+0.12*b)*(0.31+0.68*along+0.89*jewel)*(0.51+0.49*c);
    let core=select(vec3f(1.67,0.47,0.026),select(vec3f(0.092,1.27,1.46),vec3f(0.71,0.281,1.58),group==2u),group>0u);
    let color=mix(core,vec3f(1.39,1.23,1.64),0.54*jewel);
    let vignette=smoothstep(0.,0.47,along)*(1.-smoothstep(0.89,1.,along));
    let gain=fade*fadeOut*amplitude*light*s.orbit.z*vignette;
    return Wire(camera(pos),pigment(color)*gain,edge,width,0.);
}

@fragment fn ember(w:Wire) -> @location(0) vec4f {
    let x=w.offset/(w.width+0.189);
    let glow=exp(-1.71*x*x)+0.137*exp(-0.217*x*x);
    return vec4f(1.-exp(-1.49*w.rgb*glow),0.);
}
