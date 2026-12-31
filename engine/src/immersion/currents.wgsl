// A field of translucent filaments close to the route. Their shape comes
// from the palette and their colour from the live band, with no scene IDs.
// One 96-segment ribbon and 32 independent droplets share each curve.
fn currentVertex(id:u32,serial:u32,drop:bool)->V {
    let lane=select(serial,serial/32u,drop);
    let k=f32(lane);
    let seed=hash(k+57.);
    let uv=grid(id,96u,1u);
    let u=select(uv.x,(f32(serial%32u)+.5)/32.,drop);
    let tip=sin(3.14159265*u);
    let v=2.*u-1.;
    let handed=select(-1.,1.,seed>.5);
    // Each curl turns about its own centre. Neighbours turn in opposite
    // directions and never rotate the horizon.
    let spin=.25*sin(.23*s.pulse.x+2.1*k)+.48*v;
    let angle=k*2.39996+.53*sin(k*7.3)+s.field.section.z*.24+handed*spin;
    let axis=vec3f(cos(angle),sin(angle),0.);
    let tangent=vec3f(-axis.y,axis.x,0.);
    let z=5.8-.35*k+.28*seed;
    let t=s.pulse.x*.32;
    let phase=k*3.7+t+u*(4.8+.33*s.field.section.z);
    let bin=(lane*29u)%128u;
    let band=s.bands[bin];
    let pitch=f32(bin)/127.;
    let level=sqrt(clamp(max(band.x,band.w)*(1.+.58*axis.x*band.y),0.,1.));
    let lead=s.field.sound.z*streak(pitch-s.phrase.z,.095)*(1.+.63*axis.x*s.phrase.w);
    let drive=s.field.drive;
    let wave=concertWave(s.field,axis*1.3+vec3f(0.,0.,z+v));
    let bass=drive.x*(.5-.5*axis.y);
    let snap=drive.y*tip;
    let sparkle=drive.z*streak(pitch-s.world.w,.22);
    // Bass unfurls the lower curls. A snare fans the threads apart.
    // The contour stays continuous across the full span of each lane.
    let arc=.32*sin(phase)+handed*v*(.36+.49*seed);
    let width=tip*(.098+.13*seed+VR_ATTACK*(.19*wave+.21*snap+.12*lead))*VR_RIBBON;
    let radius=.69+.97*hash(k+13.)+.14*cos(phase)+VR_BASS*(.13*bass+.077*wave);
    var p=axis*radius+tangent*(arc+tip*(.18*level*s.pulse.w*VR_NOTES+.14*snap*VR_ATTACK));
    p.z=z+v*(.82+.69*seed)+.27*cos(phase);
    let along=abs(p.z+drive.w);
    let envelope=(1.-smoothstep(3.,6.3,along))*tip;
    let hue=.24+.19*cos(angle+1.4*u)+.18*level+.09*lead;
    let tint=ink(hue)+vec3f(.09+.19*lead+.18*wave);
    let power=.45+.45*level+.53*lead+.74*wave+.48*bass+.39*snap;
    if drop {
        let speck=hash(f32(serial)+37.);
        let scatter=min(.79,width*(.32+.71*speck+1.3*sparkle));
        p+=tangent*scatter*sin(phase+speck*31.)+axis*.14*cos(speck*43.+t);
        p=partGrains(p,tangent,v);
        let size=(.009+.022*speck*speck)*(.94+.83*level+1.7*sparkle+.94*wave);
        let visibleSize=min(VR_PARTICLE*size,.062*length(p+vec3f(0.,0.,drive.w)));
        var bead=pearl(id,p,visibleSize,tint+.26+.51*sparkle,
            envelope*min(1.38,power+.85*sparkle+.41*band.z));
        bead.role=12u;
        return bead;
    }
    let normal=tangent*cos(phase*.61)+axis*sin(phase*.61);
    p+=normal*width*(uv.y-.5);
    return ribbon(11u,partGrains(p,tangent,v),uv,tint,envelope*power);
}

fn currentLight(o:V,gain:f32)->vec4f {
    let u=o.uv.x;
    let v=o.uv.y-.5;
    let curve=v-.19*sin(16.*u);
    let silk=filament(3.*curve,.082);
    let veins=filament(23.*u+.74*cos(8.*v),.07);
    let edge=1.-smoothstep(.31,.5,abs(v));
    let core=streak(curve,.063);
    let glow=edge*(.085+.22*silk+.12*veins+.43*core);
    return vec4f(s.eye.w*(o.aura.rgb+.22*core),min(.81,gain*glow));
}

// Weave around the travel axis in world metres. Four adjacent 3 m
// sections cover the visible interval. Recycle only beyond the fade,
// using absolute depth for the winding, texture and lighting.
fn braidVertex(id:u32,serial:u32,bead:bool)->V {
    let uv=grid(id,96u,1u);
    let path=select(serial/3u,serial/4u,bead);
    let lane=path%8u;
    let strand=select(serial%3u,0u,bead);
    let k=f32(lane);
    let drive=s.field.drive;
    let section=floor(drive.w/3.)+f32(path/8u)-1.;
    let knot=(f32(serial%4u)+.5+.27*sin(k*4.71))/4.;
    let depth=(section+select(uv.x,knot,bead))*3.;
    let range=abs(depth-drive.w);
    let hand=select(-1.,1.,lane%2u==0u);
    let lobes=s.field.section.z;
    let time=.24*s.pulse.x;
    let offset=2.4*k+.73*lobes;
    let fold=depth*(1.21+.035*lobes)+offset;
    let roll=sin(.71*depth+offset+time);
    let turn=k*tau/8.+hand*(.37*roll+.24*sin(fold-time))+.23*lobes;
    let axis=vec3f(cos(turn),sin(turn),0.);
    let tangent=vec3f(-axis.y,axis.x,0.);
    // Each path dips within reach and rises back into the scenery.
    // Offset the turns so they never form a single spinning tube.
    let petal=.5+.5*cos(fold+.34*roll);
    let radius=.61+.93*petal*petal+.105*sin(2.*fold-time);
    let hub=axis*radius+vec3f(0.,0.,-depth);
    let bin=lane*16u+strand*5u;
    let band=s.bands[bin];
    let note=sqrt(clamp(max(band.x,band.w)*(1.+.51*axis.x*band.y),0.,1.));
    let wave=concertWave(s.field,hub);
    let bloom=wave*.037*VR_ATTACK+note*.039*s.pulse.w*VR_NOTES;
    let spin=hand*(depth*(3.6+.11*lobes)+.83*roll+time)+tau*f32(strand)/3.;
    let twist=axis*sin(spin)+tangent*cos(spin);
    let normal=axis*cos(spin)-tangent*sin(spin);
    let width=VR_RIBBON*(select(.045,.128,strand==0u)*(.71+.57*petal)+.46*bloom);
    let p=hub+twist*(.068+.063*petal+bloom)+normal*width*(uv.y-.5);
    let clear=partGrains(p,tangent,.32*sin(spin));
    let hue=.25+.21*sin(spin*.42+offset)+.084*note;
    let tint=ink(hue)+vec3f(.11*wave+.086*note);
    let intensity=(.46+.39*note+.31*wave+.15*band.z)*select(.61,1.,strand==0u);
    let fade=1.-smoothstep(1.3,2.95,range);
    if bead {
        // Derive positions from the same curve on both sides of a section
        // boundary. A change of draw slot cannot change the bead's shape.
        let center=partGrains(hub+twist*(.068+.063*petal+bloom),tangent,.32*sin(spin));
        let size=min(.069*length(center+vec3f(0.,0.,drive.w)),VR_PARTICLE*(.036+.015*cos(depth*5.+k)+.015*note+.012*wave));
        var gem=pearl(id,center,size,tint,fade*(.78+.18*note+.19*wave));
        gem.role=14u;
        return gem;
    }
    return ribbon(13u,clear,vec2f(depth,uv.y),tint,intensity*fade);
}

fn braidLight(o:V,gain:f32)->vec4f {
    let u=o.uv.x;
    let v=o.uv.y-.5;
    let thread=filament(v*4.+.38*sin(u*12.),.084);
    let ribs=filament(u*14.+v*v*2.5,.072);
    let edge=streak(abs(v)-.39,.061);
    let film=.5+.5*cos(vec3f(0.,2.09,4.19)+v*7.+sin(4.*u+.28*s.pulse.x)*2.);
    let tint=o.aura.rgb*(.74+.38*film)+.19*film+.16*edge;
    let light=(.1+.27*edge+.23*thread+.18*ribs)*(1.-smoothstep(.4,.5,abs(v)));
    return vec4f(tint*s.eye.w,min(.57,gain*light));
}

// Pearlescent knots on the luminous strands. The highlight and the
// refracted colour move over a curved surface as the eye passes it.
fn opalLight(o:V,gain:f32)->vec4f {
    let uv=o.uv;
    let r=length(uv);
    let z=sqrt(max(0.,1.-r*r));
    let view=normalize(-o.point);
    let tangent=normalize(vec3f(-view.z+.00001,0.,view.x));
    let upAxis=cross(tangent,view);
    let normal=normalize(view*z+tangent*uv.x+upAxis*uv.y);
    let reflected=reflect(-view,normal);
    let light=normalize(vec3f(-.48,.75,.52));
    let glint=streak(1.-dot(light,reflected),.052);
    let rim=streak(r-.85,.065);
    let spiral=.5+.5*cos(9.*reflected.y+3.*reflected.x+.45*s.pulse.x);
    let film=mix(o.aura.rgb,ink(.4*spiral),.58);
    let tint=film*(.16+.56*spiral+.39*rim)+.68*glint+vec3f(.21,.26,.32)*rim;
    return vec4f(tint*s.eye.w,gain*(1.-smoothstep(.9,1.,r)));
}
