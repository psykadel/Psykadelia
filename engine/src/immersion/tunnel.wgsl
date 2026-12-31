// The z axis points behind the listener. Each cross-section has one
// continuous spectrum from the floor to the ceiling on each side.
fn echoBand(row:u32, bin:u32)->f32 {
    return s.history[row*32u+bin/4u][bin%4u];
}

fn tunnelBin(column:u32)->u32 {
    return min(127u,min(column,256u-column));
}

fn tubeSection(a:f32,z:f32)->vec2f {
    let shape=s.field.section;
    let flute=shape.w*cos(shape.z*a+.37*sin(z*.7));
    let crest=.12*sin(3.*a+.47*z);
    return shape.xy+flute+crest;
}

// Two free-standing leading edges follow the same cross-section. Neither
// has to wait for a history row before showing a newly arriving note.
fn spectrumLip(id:u32, back:bool)->V {
    let uv=grid(id,256u,1u);
    let a=tau*fract(uv.x);
    let direction=vec2f(sin(a),-cos(a));
    let band=s.bands[tunnelBin(u32(uv.x*256.))];
    let pan=1.+.34*direction.x*band.y;
    let note=sqrt(clamp(max(band.x,band.w)*pan,0.,1.));
    let edge=clamp(band.z,0.,1.);
    let z=select(-4.2,4.2,back);
    let depth=z+sin(3.*a)*.16;
    let base=.83*tubeSection(a,z);
    let width=.12+.12*note;
    let r=base-.48*note*s.pulse.w+width*(uv.y-.24);
    var o:V;
    o.role=4u;
    o.point=vec3f(direction*r,depth);
    o.uv=uv;
    let tint=concertColour(s.field,.25+.24*cos(a)+.09*note);
    o.aura=vec4f(tint+.16*note,.35+.41*note+.13*edge+.12*concertWave(s.field,o.point));
    return o;
}

fn tunnelVertex(id:u32)->V {
    let column=id%257u;
    let ring=id/257u;
    let u=f32(column)/256.;
    let z=(f32(ring)-32.)*.75;
    let a=tau*fract(u);
    let direction=vec2f(sin(a),-cos(a));
    let bin=tunnelBin(column);
    let band=s.bands[bin];
    let delay=min(15.,abs(z+4.2)*.85);
    let first=u32(delay);
    let echo=mix(echoBand(first,bin),echoBand(min(first+1u,15u),bin),fract(delay));
    let live=max(band.x,band.w);
    let pan=1.+.34*direction.x*band.y;
    let energy=sqrt(clamp(mix(live,echo,.54)*pan,0.,1.));
    // Keep the section around the listener steady. Only distant panels
    // breathe with sustained bass. Short attacks travel on isolated fibres.
    let swell=(.10*s.phrase.x-.20*energy)*s.pulse.w*smoothstep(1.8,6.,abs(z));
    let point=vec3f(direction*(tubeSection(a,z)+swell),z);
    let fibre=streak(sin(5.*a+.8*s.field.sound.w),.23);
    let wave=concertWave(s.field,point)*fibre;
    let hue=.29+.21*cos(a)+.08*sin(z*.71+2.*a)+.06*s.field.sound.w;
    let pigment=concertColour(s.field,hue);
    var o:V;
    o.role=2u;
    o.point=point;
    o.uv=vec2f(u,f32(ring));
    let spark=min(1.,live+.41*band.z);
    o.aura=vec4f(pigment*(.59+.54*energy)+vec3f(.45*wave+.1*spark),
        .48+.39*energy+.46*wave);
    return o;
}

// Filter the emissive lattice over a pixel footprint. Dissolve unresolved
// detail into a tinted haze before the far end of the tube.
fn filament(cycle:f32, core:f32)->f32 {
    let footprint=max(.0001,fwidth(cycle));
    let offset=abs(fract(cycle+.5)-.5);
    let width=max(core,.57*footprint);
    let coverage=min(1.,core/width)*(1.-smoothstep(.18,.6,footprint));
    return coverage*streak(offset,width);
}

fn tunnelLight(o:V, gain:f32)->vec4f {
    let u=o.uv.x;
    let ring=o.uv.y;
    let z=abs(ring-32.)*.75;
    let angle=u*tau;
    let ridges=ring*.5+.13*cos(angle*s.field.section.z);
    let warp=sin(angle*3.+ring*.32);
    let strands=u*32.+.39*warp;
    let filamentA=filament(strands,.024);
    let filamentB=filament(strands*2.+.26*sin(ring*.83),.022);
    let rim=filament(ridges,.039);
    let glow=filament(ridges,.148);
    let lace=filament(strands+ring*.5,.031)*filament(strands-ring*.5,.14);
    // The lattice stays put. Small pools of light travel along individual
    // threads, with separate depths for the near and distant currents.
    let flow=cos(7.*angle+ring*.53-s.world.w*.36);
    let flashes=.5+.5*cos(angle*13.-ring*1.13+s.world.w*.57);
    let knots=streak(flow-.97,.085)*(.32+.68*flashes);
    let vapor=.024+.031*warp*warp;
    let tracery=.34*rim+.13*glow+.15*filamentB+.21*lace;
    let light=vapor+tracery+(.33+.46*knots)*filamentA;
    let fog=1.-smoothstep(12.,24.,z);
    let intensity=min(.74,light*gain)*fog;
    let colour=o.aura.rgb+vec3f(.27*knots*filamentA+.16*rim);
    return vec4f(colour*s.eye.w,intensity);
}
