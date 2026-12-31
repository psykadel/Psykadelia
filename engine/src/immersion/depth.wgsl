// Distant planes above and below the route.
// All coordinates are in metres. The same design follows its spectroscope
// when a new scene supplies the palette, lighting and surrounding sculpture.
fn canopy(id:u32,lane:u32)->V {
    let uv=grid(id,256u,1u);
    let a=fract(uv.x)*tau;
    let k=f32(lane);
    let side=select(-1.,1.,lane%2u==0u);
    let n=floor(.5*k);
    let edge=uv.y-.5;
    let echo=voiceAt(uv.x,lane);
    let lead=s.field.sound.z*streak(k-15.*s.phrase.z,1.3)*(1.+.54*s.phrase.w*sin(a));
    let bloom=s.phrase.x*s.pulse.w*VR_BASS;
    let crest=s.pulse.w*VR_NOTES*(echo*.41+lead*.62);
    let ray=radial(a);
    var p:vec3f;
    var hue=.25+.18*cos(3.*a+.41*k);
    var power=.38;
    switch u32(s.listener.w) {
        case 0u: {
            // Ocean. A canopy of refracted caustics. As the shelves
            // recede the last breakers continue into the open water.
            if lane<12u {
                let bell=cos(7.*a+.16*k)+.29*sin(14.*a-.31*k);
                let r=3.2+2.02*k+(1.1+.1*k)*bell+bloom+edge*1.75;
                p=ray*r+up*(16.+.61*k+(3.1+.21*k)*bell+crest+1.23*edge);
                hue=.23+.19*cos(a*2.+k*.34);
                power=.57;
            } else {
                let bank=k-12.;
                let foam=sin(a*4.+bank)+.57*sin(11.*a-.7*bank);
                p=ray*(17.+bank*7.+edge)+up*(-2.4+foam*(.54+bank*.27)+crest+edge*1.48);
                power=.57;
            }
        }
        case 1u: {
            // Orrery. The distant astrolabe has opposing toothed dials
            // above and below, each dial tilted on its own fixed axle.
            let tooth=cos(16.*a+.54*n);
            let r=4.+n*3.7+edge*2.28+tooth*(.52+crest);
            p=radial(a+.12*n*side)*r+up*(side*(19.+n+1.3*bloom)+.24*r*sin(a));
            hue=.07+.41*fract(.5*k);
            power=.45;
        }
        case 2u: {
            // Aurora. The curtains gather into a spiral overhead. Their
            // inverted folds paint a dark glacial lake below the balloons.
            let fold=sin(5.*a-.83*n)+.34*cos(10.*a+.6*n);
            let r=4.3+3.48*n+(2.1+.56*n)*fold+edge*2.9;
            p=ray*r+up*(side*(18.+n*.7+2.6*fold+crest+bloom));
            hue=.27+.21*sin(2.*a+.46*n);
            power=select(.53,.35,side>0.);
        }
        case 3u: {
            // Vault. Eight petals close the arch above each rank of
            // pipes, with a second rose window deep beneath the floor.
            let rose=cos(8.*a);
            let r=3.5+2.95*n+(1.52+.42*n+bloom)*rose+edge*(1.41+.74*rose);
            p=ray*r+up*(side*(21.+1.01*n+2.4*rose+crest));
            hue=.26+.23*cos(a*8.+.37*n);
            power=.69;
        }
        case 4u: {
            // Tunnel. Extend both ends past the near lattice.
            let z=side*(19.+n*(3.1+.69*n));
            let r=tubeSection(a,z)+edge*.52+crest*.27;
            p=vec3f(vec2f(sin(a),-cos(a))*r,z);
            hue=.29+.21*cos(a)+.08*sin(z*.71+2.*a);
            power=.81-.06*n;
        }
        default: {
            // Chladni. Six-fold translucent nodal curves behind the sand.
            let phase=6.*a+.36*n;
            let petal=cos(phase)+.24*sin(phase*2.-.41*n);
            let r=6.+2.3*n+(2.3+.35*n)*petal+edge*2.2;
            p=ray*r+up*(side*(19.+1.3*n+3.4*petal+bloom+crest));
            hue=.25+.23*side;
            power=.29;
        }
    }
    p.z-=6.4;
    let tint=ink(hue)+vec3f(.09*echo+.23*lead);
    let gain=power*(.47+.8*echo+.32*s.phrase.y+.86*lead);
    return ribbon(9u,p,uv,tint,gain);
}

fn canopyLight(o:V,gain:f32)->vec4f {
    let v=o.uv.y-.5;
    let u=o.uv.x;
    let thread=filament(u*64.,.085);
    let flute=cos(tau*16.*u);
    let vein=streak(v-.23*flute,.087);
    let glint=streak(v+.23*flute,.065);
    let envelope=1.-smoothstep(.31,.5,abs(v));
    var trim=.54*vein+.31*glint+.18*thread+.31*streak(v,.31);
    switch u32(s.listener.w) {
        case 0u: { trim+=.37*streak(v-.18*cos(7.*tau*u),.14); }
        case 1u: { trim=(trim+.36*thread)*smoothstep(.03,.25,abs(flute)); }
        case 2u: { trim=.54*streak(v,.27)+thread*.63+.13*glint; }
        case 4u: { trim=.82*streak(v,.21)+.39*glint; }
        default: {}
    }
    return vec4f(s.eye.w*(o.aura.rgb+.19*vein),gain*trim*envelope);
}

// Broken contours cross the gap between the bead sprays and the distant
// instrument. Place them in pairs at different depths, with open sightlines.
fn fringe(id:u32,lane:u32)->V {
    let uv=grid(id,96u,1u);
    let k=f32(lane/2u);
    let side=select(-1.,1.,lane%2u==0u);
    let u=uv.x;
    let tip=sin(3.14159265*u);
    let edge=(uv.y-.5)*tip;
    let note=voiceAt(.5+.47*side*u,lane/2u);
    let t=.19*s.pulse.x;
    let z=4.-3.14*k+.68*side;
    var p:vec3f;
    switch u32(s.listener.w) {
        case 0u: {
            // Kelp blades curl up from the waves, presenting the broad
            // side of each frond before the tip disappears overhead.
            let sway=sin(6.*u+k+t);
            p=vec3f(side*(2.72+.53*sway+.64*edge),-2.5+5.4*u,z+1.9*u+.38*edge);
        }
        case 1u: {
            let a=2.4*k+side*1.57+(u-.5)*2.1;
            p=vec3f(vec2f(sin(a),cos(a))*(2.47+.32*edge),z+1.19*sin(a+k));
        }
        case 2u: {
            let fold=sin(8.*u+.93*k+t);
            p=vec3f(side*(4.-4.87*u),.37+2.79*u+.41*fold+.97*edge,z+1.35*fold);
        }
        case 3u: {
            let a=1.59*u;
            p=vec3f(side*2.7*cos(a),-1.9+4.9*sin(a),z-.68*side+.48*edge);
            p*=vec3f(vec2f(1.+.069*edge),1.);
        }
        default: {
            let a=side*1.57+.6*(u-.5)+.72*cos(k*3.);
            p=vec3f(vec2f(sin(a),cos(a))*(2.24+.27*edge),z+2.3*u);
        }
    }
    // The middle distance buckles in alternating directions as the
    // foreground twists. Keep the endpoints of each arch in place.
    let bend=tip*(.14*sin(.24*s.pulse.x+k*2.7)+.17*side*sin(4.*u+k));
    p=vec3f(p.x*cos(bend)-p.y*sin(bend),p.y*cos(bend)+p.x*sin(bend),p.z);
    let wave=concertWave(s.field,p);
    let tint=ink(.25+.22*sin(k*2.+u*3.+side))+.23*note;
    let gain=tip*(.43+.66*note+.78*wave)*(1.-smoothstep(5.,12.,abs(p.z+s.field.drive.w)));
    return ribbon(10u,p,uv,tint,gain);
}

fn fringeLight(o:V,gain:f32)->vec4f {
    let u=o.uv.x;
    let v=o.uv.y-.5;
    let spine=streak(v-.18*sin(12.*u),.058);
    let ribs=filament(u*24.+v*v*1.9,.08);
    let edge=streak(abs(v)-.41,.049);
    let glow=.34*edge+.48*spine+.19*ribs+.11*streak(v,.28);
    return vec4f(s.eye.w*(o.aura.rgb+.23*spine),gain*glow);
}

// Only nearby motes yield. A lean parts each spray along its tangent,
// with a soft return to its rest pose as the listener moves away.
// Never consult an individual eye or the direction the listener faces.
fn partGrains(p:vec3f,tangent:vec3f,fan:f32)->vec3f {
    let delta=p-s.listener.xyz;
    let proximity=1.-smoothstep(1.55,3.35,length(delta));
    // Remove the route offset so only a physical lean parts the notes.
    let along=vec3f(0.,0.,s.field.drive.w);
    let direction=normalize(p+along);
    let reach=clamp(dot(s.listener.xyz+along,direction)*2.5,0.,1.);
    let force=proximity*reach*s.pulse.w;
    return p+force*(.26*fan*tangent+.16*direction);
}

// Stagger the sprays along the route. At first they read as foreshortened
// lines. They open into separate notes as they pass above and beside us.
fn nearNotes(id:u32,i:u32)->V {
    let lane=i/24u;
    let j=i%24u;
    let n=f32(lane);
    let u=f32(j)/23.;
    let v=2.*u-1.;
    let side=select(-1.,1.,lane%2u==0u);
    let rank=floor(.5*n);
    let theta=rank*2.4+side*1.57+.32*sin(n*3.1);
    let axis=vec3f(sin(theta),cos(theta),0.);
    let right=vec3f(axis.y,-axis.x,0.);
    let bin=(lane*8u+j/3u)%128u;
    let band=s.bands[bin];
    let note=sqrt(clamp(max(band.x,band.w)*(1.+.41*axis.x*band.y),0.,1.));
    let t=s.pulse.x*.23;
    let height=.18*sin(3.*theta+.67*n)+.048*sin(t+n)*s.pulse.w;
    let flutter=note*.049*s.pulse.w*VR_NOTES;
    var curve:vec2f;
    switch u32(s.listener.w) {
        // Whitecaps, inclined orbits, hanging prisms and arch tracery.
        case 0u: { curve=vec2f(.35*v,.11*sin(3.*v+n)+flutter); }
        case 1u: { curve=vec2f(.34*v,side*v*.23+.087*v*v+flutter); }
        case 2u: { curve=vec2f(.09*sin(v*3.+n),.28*v+flutter); }
        case 3u: { curve=vec2f(.21*v,.29*(1.-abs(v))+flutter); }
        // Follow the tunnel axis, keeping the inner passage clear.
        case 4u: { curve=vec2f(.064*sin(v*3.+n),.082*v+flutter); }
        default: { curve=vec2f(.22*v,.17*sin(5.*v+n)); }
    }
    let radius=1.12+.43*hash(n+47.)+.12*note*s.pulse.w;
    let z=2.6-1.48*rank+.32*side+.56*v;
    var p=axis*(radius+height+curve.y)+right*curve.x*1.83+vec3f(0.,0.,z);
    if u32(s.listener.w)==4u {
        p+=vec3f(0.,0.,v*.78);
    } else if u32(s.listener.w)==5u {
        // Embed a sample of the same live plate in the foreground.
        let grain=unpack2x16unorm(sandPositions[(i*17u)%arrayLength(&sandPositions)]);
        p+=(right*(grain.x-.5)+up*(grain.y-.5))*.43*s.pulse.w;
    }
    p=partGrains(p,right,v);
    let tip=1.-v*v;
    let wave=concertWave(s.field,p);
    let size=(.023+.027*tip+.033*note+.024*wave)*(.68+.49*hash(f32(i)));
    let tint=ink(f32(bin)/256.)+vec3f(.13+.19*note);
    let open=1.-smoothstep(4.,9.,abs(p.z+s.field.drive.w));
    let gain=open*(.45+.53*note+.43*wave+.46*band.z)*(.42+.58*tip);
    var bead=pearl(id,p,min(size*VR_PARTICLE,.073*length(p+vec3f(0.,0.,s.field.drive.w))),tint,gain);
    bead.role=12u;
    return bead;
}
