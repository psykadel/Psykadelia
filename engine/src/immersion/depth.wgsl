// A secondary instrument plane, well beyond the 4.2 m focal subject.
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
    let bloom=s.phrase.x*s.pulse.w;
    let crest=s.pulse.w*(echo*.29+lead*.38);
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
            // Tunnel. Carry both ends beyond the near lattice, all the
            // way to the vanishing points. Only the inlaid lights travel.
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
    let tint=ink(hue)+vec3f(.09*echo+.23*lead);
    let gain=power*(.47+.58*echo+.24*s.phrase.y+.59*lead);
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

// Only nearby motes yield. A lean parts each spray along its tangent,
// with a soft return to its rest pose as the listener moves away.
// Never consult an individual eye or the direction the listener faces.
fn partGrains(p:vec3f,tangent:vec3f,fan:f32)->vec3f {
    let delta=p-s.listener.xyz;
    let proximity=1.-smoothstep(1.45,2.68,length(delta));
    let reach=clamp(dot(s.listener.xyz,normalize(p))*2.5,0.,1.);
    let force=proximity*reach*s.pulse.w;
    return p+force*(.26*fan*tangent+.16*normalize(p));
}

// Sixteen sprays at about two metres. Float the notes on a
// curved stave, deliberately leaving open space around the main subject.
fn nearNotes(id:u32,i:u32)->V {
    let lane=i/24u;
    let j=i%24u;
    let n=f32(lane);
    let u=f32(j)/23.;
    let v=2.*u-1.;
    let side=select(-1.,1.,lane%2u==0u);
    let theta=tau*(floor(n*.5)+.5)/8.+.14*side;
    let axis=radial(theta);
    let right=cross(axis,up);
    let bin=(lane*8u+j/3u)%128u;
    let band=s.bands[bin];
    let note=sqrt(clamp(max(band.x,band.w)*(1.+.41*axis.x*band.y),0.,1.));
    let t=s.pulse.x*.23;
    let height=.51+.21*sin(3.*theta+.67*n)+.048*sin(t+n)*s.pulse.w;
    let flutter=note*.049*s.pulse.w;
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
    let direction=normalize(axis+up*side*(height+curve.y)+right*curve.x);
    let radius=2.07+.24*hash(n+47.)+.057*note*s.pulse.w;
    var p=direction*radius;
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
    let size=(.016+.019*tip+.014*note+.006*wave)*(.68+.49*hash(f32(i)));
    let tint=ink(f32(bin)/256.)+vec3f(.13+.19*note);
    let open=smoothstep(.26,.56,length(normalize(p).xy));
    let gain=open*(.24+.39*note+.14*wave+.22*band.z)*(.42+.58*tip);
    return pearl(id,p,size,tint,gain);
}
