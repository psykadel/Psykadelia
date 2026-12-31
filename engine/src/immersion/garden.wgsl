// LOCAL is right handed. -Z is the audience's initial forward direction.
// Music animates the instruments, never the view or horizon.
struct Score {
    eye:vec4f, rotation:vec4f, fov:vec4f, pulse:vec4f, song:vec4f,
    world:vec4f, field:Resonance,
    listener:vec4f, phrase:vec4f, route:vec4f,
    bands:array<vec4f,128>, history:array<vec4f,512>,
}
@group(0) @binding(0) var<uniform> s:Score;
const tau = 6.2831853;
struct V {
    @builtin(position) clip:vec4f,
    @location(0) point:vec3f,
    @location(1) uv:vec2f,
    @location(2) aura:vec4f,
    @location(3) @interpolate(flat) role:u32,
}

fn rotate(q:vec4f,p:vec3f)->vec3f{
    return p+2.*cross(q.xyz,cross(q.xyz,p)+q.w*p);
}
fn hash(x:f32)->f32 {
    let k=fract(x*.1031);
    return fract(k*(k+33.33)*(k+k));
}
fn grid(id:u32,cols:u32,rows:u32)->vec2f {
    let stride=cols+1u;
    return vec2f(f32(id%stride)/f32(cols),f32(id/stride)/f32(rows));
}


fn radial(a:f32)->vec3f {return vec3f(sin(a),0.,-cos(a));}
const up=vec3f(0.,1.,0.);
fn ink(t:f32)->vec3f {
    return concertColour(s.field,t);
}

@vertex fn vertex(@builtin(vertex_index) id:u32,@builtin(instance_index) instance:u32)->V {
    var o:V;
    let time=s.pulse.x;
    let f=s.fov;
    if instance==0u || instance==9399u {
        o.role=select(0u,16u,instance==9399u);
        let q=vec2f(f32((id<<1u)&2u),f32(id&2u));
        o.clip=vec4f(2.*q-1.,select(1.,0.,instance==9399u),1.);
        o.point=rotate(s.rotation,vec3f(mix(f.xz,f.yw,q),-1.));
        return o;
    }
    let world=u32(s.world.x);
    var p:vec3f;
    if instance<=24u {
        // Build in path coordinates. The stereo rig travels from z=0
        // to about -13 m. The sky above has no translation.
        o.role=1u;
        let uv=grid(id,96u,6u);
        let k=f32(instance-1u);
        let u=uv.x;
        let v=uv.y*2.-1.;
        let a=fract(u)*tau;
        let arc=radial(a);
        let side=select(-1.,1.,instance%2u==0u);
        let band=s.bands[tunnelBin(u32(round(256.*u)))];
        let level=band.x+.33*band.z;
        var tint=k*.086+u;
        var gain=1.;
        switch world {
            case 0u: {
                // Undulating mantle fins. A pair of tidal shelves on each
                // side of the water column, striated like the cuttlefish.
                let i=floor(k*.5);
                let w=sin(3.*a+i*.61+.18*time)+.38*sin(8.*a+i*.77-.29*time);
                let r=4.8+.86*i+.51*w+v*.29;
                let y=side*(2.84+.22*i+.37*w+.24*cos(5.*a)+.075*level);
                p=arc*r*vec3f(1.,1.,1.65)+up*(y+.047*v);
                p.z-=6.4;
                tint=.38+.33*cos(2.*a+i*.31);
                gain=.8;
            }
            case 1u: {
                // Gilded bands continue the nested wheels around the listener.
                let axis=radial(k*.2617994);
                let bank=1.11*cos(k*2.13);
                let pole=up*cos(bank)+cross(axis,up)*sin(bank);
                let theta=a+.19*k;
                let ring=axis*cos(theta)+pole*sin(theta);
                let width=select(.064,.25,instance%3u==0u);
                p=ring*(6.+.137*k+.05*cos(theta*12.))+cross(axis,pole)*v*width;
                p+=up*(.68*sin(k*3.7))+cross(axis,pole)*1.8;
                p.z=p.z*1.9-6.4;
                tint=.09+.041*sin(theta*9.)+.47*floor(fract(k*.5)*2.);
                gain=.65;
            }
            case 2u: {
                // Long fluted cloud banks ringing the valley at different depths.
                let w=sin(3.*a+k*.38)+.48*cos(7.*a+.27*k)+.15*sin(11.*a-k);
                let r=4.+k*.67+v*.42;
                p=arc*r+up*(-2.4+.082*k+.72*w+.11*v+.07*sin(a*16.+.37*time));
                p.z=p.z*2.2-6.4;
                tint=.061*k;
                gain=.51;
            }
            case 3u: {
                // Cloisonné feathers radiate from the solar disk and sweep
                // over the viewer. The longitudinal rib remains still.
                let b=k*tau/24.;
                let wing=vec3f(cos(b),sin(b),0.);
                let radius=4.7+1.47*sin(u*15.71)+.44*cos(b*6.);
                let barb=sin(3.141593*u)*(.49+.26*cos(b*6.));
                p=wing*radius+cross(wing,vec3f(0.,0.,1.))*v*barb;
                p.z=-27.+41.*u+.13*v*v;
                tint=.33+.18*cos(6.*b)+.12*sin(15.*u);
            }
            default: {
                // Banked oval rails below, repeated stadium ribs above.
                if instance<=14u {
                    let lane=(k-5.+v*.5)*.237;
                    p=arc*(4.18+lane)*vec3f(1.6,1.,4.8)+up*(-1.55+.075*lane*lane+.04*lane);
                    p.z-=6.4;
                    gain=1.34;
                } else {
                    let angle=(u-.5)*3.94;
                    p=vec3f(6.5*sin(angle),5.*cos(angle),3.4*(k-18.5)-6.4+v*.098);
                }
                tint=.47+.44*cos(k*.76);
            }
        }
        o.uv=uv;
        // Let the same crest catch the ribs and fronds as it passes
        // the foreground. Pitch lights a narrow group of nearby layers.
        let light=concertLight(s.field,p);
        let lead=s.field.sound.z*streak(k-23.*s.phrase.z,1.65);
        let voice=lead*(1.+.63*s.phrase.w*clamp(.28*p.x,-1.,1.));
        o.aura=vec4f(ink(tint+.08*voice)+light*.71,gain*(.62+.69*level+.48*voice));
    } else if instance==25u {
        o=tunnelVertex(id);
        p=o.point;
    } else if instance<=27u {
        o=spectrumLip(id,instance==27u);
        p=o.point;
    } else if instance>=4300u && instance<10000u {
        if instance<4320u {
            o=canopy(id,instance-4300u);
        } else if instance<4400u {
            o=fringe(id,instance-4320u);
        } else if instance<6000u {
            o=nearNotes(id,instance-4400u);
        } else if instance<6200u {
            o=currentVertex(id,instance-6000u,false);
        } else if instance<6400u {
            o=braidVertex(id,instance-6200u,false);
        } else if instance<7000u {
            o=braidVertex(id,instance-6400u,true);
        } else if instance<9400u {
            o=currentVertex(id,instance-7000u,true);
        } else {
            // A single continuous passage spans the old and new coordinate
            // systems. Cancel only the chapter offset, preserving true IPD
            // and physical head translation on both sides of the splice.
            let uv=grid(id,96u,1u);
            let k=f32(instance-9400u);
            let a=k*tau/32.;
            let z=16.*uv.x-8.+.4*s.route.w;
            let bend=.37*sin(2.*a+.61*z);
            let angle=a+bend;
            let ray=vec3f(cos(angle),sin(angle),0.);
            let side=vec3f(-ray.y,ray.x,0.);
            let b=s.bands[(instance-9400u)*4u];
            let level=sqrt(clamp(max(b.x,b.w),0.,1.));
            let hub=ray*(2.91+.56*cos(3.*a+.73*z)+.32*level*s.pulse.w);
            let point=hub+side*(uv.y-.5)*(.34+.48*level)+vec3f(0.,0.,z-s.field.drive.w);
            let tint=.55+.44*cos(vec3f(0.,2.09,4.19)+a*2.+s.song.x);
            o=ribbon(15u,point,uv,tint,(.48+.71*level)*(1.-smoothstep(5.,7.8,abs(z))));
        }
        p=o.point;
    } else if instance>=1600u {
        o=spaceVertex(id,instance);
        p=o.point;
    } else {
        // Fixed points in a long volume, fading at the near and far
        // limits. No respawn plane and no particle motion tied to gaze.
        o.role=3u;
        let uv=2.*grid(id,1u,1u)-1.;
        let k=f32(instance);
        let l=hash(k+19.);
        let center=vec3f((hash(k+7.)-.5)*15.,hash(k+41.)*12.-6.,hash(k+83.)*38.-25.);
        let delta=center+vec3f(0.,0.,s.field.drive.w);
        let radius=length(delta);
        let window=smoothstep(1.32,1.98,radius)*(1.-smoothstep(7.,11.,radius));
        let level=s.bands[instance%128u].x;
        let wave=concertWave(s.field,center);
        let size=(.025+.062*l*l)*(.91+.35*level+.49*wave);
        p=billboard(center,size,uv);
        o.aura=vec4f(ink(l)+.13+.58*concertLight(s.field,center),
            window*(.36+.38*l+.38*level+.42*wave));
        o.uv=uv;
    }
    o.point=p-s.eye.xyz;
    let q=s.rotation;
    let v=rotate(vec4f(-q.xyz,q.w),o.point);
    let z=-v.z;
    let xy=(2.*v.xy-z*(f.yw+f.xz))/(f.yw-f.xz);
    // The bridge is an additive dissolve over the entire fading stage.
    // Keep its tracked projection but ignore occlusion by the outgoing rig.
    o.clip=vec4f(xy,select(concertDepth(z),0.,o.role==15u),z);
    return o;
}

// Evaluate clouds on a unit direction. No longitude seam, poles or
// eye-relative screen coordinates, including directly overhead.
fn cloud(p:vec3f)->f32{
    var q=p;
    var sum=0.;
    var amp=.28;
    for(var i=0;i<4;i++){
        let g=sin(q)*cos(q.zxy);
        sum+=amp*(g.x+g.y+g.z);
        q=q.yzx*2.11+g.zxy*.73+vec3f(3.5,1.9,4.3);
        amp*=.54;
    }
    return sum*.64+.5;
}
fn streak(x:f32,width:f32)->f32{
    let a=x/width;
    return 1./(1.+a*a);
}
fn sky(d:vec3f)->vec3f{
    let t=s.pulse.x*.043;
    let bass=s.pulse.y;
    let noise=cloud(d*3.8+vec3f(.1,t,0.));
    let mist=cloud(d*vec3f(5.,13.,5.)+noise*2.3);
    let halo=length(d.xy);
    let edge=streak(mist+noise*.26-.71,.036);
    let az=atan2(d.x+.00001,-d.z);
    let a=atan2(d.y+.00001,d.x);
    let veil=.34+.8*noise*noise;
    var c=vec3f(.018,.024,.082);
    switch u32(s.world.x) {
        case 0u: {
            let caustic=streak(noise+.18*mist-.63,.026);
            let shaft=streak(sin(12.*az+3.*noise),.35)*smoothstep(-.67,.91,d.y);
            let cell=.17+.21*d.y+.21*mist+.23*shaft*length(d.xz);
            c+=vec3f(.017,.58,.69)*cell*veil;
            c+=vec3f(.27,.92,.92)*caustic*max(0.,d.y)*(.23+.09*bass);
            c+=vec3f(.43,.058,.37)*edge*mist*.42;
        }
        case 1u: {
            let ray=sin(12.*a+2.6*mist+t);
            let fire=streak(halo-.66-.11*ray,.19);
            c+=mix(vec3f(.17,.08,.58),vec3f(.95,.21,.06),noise)*(.17+.7*fire+.32*edge)*veil;
            c+=vec3f(.82,.47,.13)*streak(ray,.19)*fire*(.26+.17*bass)*halo;
        }
        case 2u: {
            let haze=streak(d.y+.09,.43);
            let sun=streak(length(d-vec3f(.58,.14,-.8)),.22);
            let bank=smoothstep(-.19,.21,mist-.41+.46*d.y);
            c+=mix(vec3f(.14,.28,.6),vec3f(.96,.22,.39),haze)*(.07+.68*bank)*veil;
            c+=vec3f(1.,.69,.33)*(.73*sun+.15*edge+.3*mist*haze);
        }
        case 3u: {
            let flare=streak(halo-.41,.17);
            let disc=streak(halo-.41,.009)+.54*streak(halo-.45,.004);
            let rays=.51+.49*cos(48.*a+noise*1.7);
            c+=vec3f(.02,.53,.55)*(.22+.36*edge)*veil;
            c+=vec3f(.97,.52,.09)*(.59*disc+flare*(.13+.57*rays*halo)+.24*mist*mist);
        }
        case 5u: {
            let line=streak(mist+.17*noise-.67,.04);
            c=vec3f(.008,.006,.029)+vec3f(.12,.037,.31)*(.16+edge*.34+mist*noise*.71);
            c+=vec3f(.08,.32,.44)*line*veil*.29;
        }
        default: {
            let bank=d.y+.13*sin(az*2.);
            let lamp=streak(sin(az*8.),.16)*streak(bank-.46,.054);
            let tiers=streak(sin(bank*48.),.21)*streak(bank,.13);
            c+=ink(bank+.33)*(.28*tiers+.46*streak(bank+.11,.018)+.15*mist*mist);
            c+=vec3f(.34,.71,1.)*(lamp+.21*edge*veil+.19*streak(bank-.46,.17));
        }
    }
    return c/(.86+.46*c);
}

@fragment fn light(o:V)->@location(0) vec4f {
    let fade=s.eye.w;
    if o.role==16u {
        let d=normalize(o.point);
        let dusk=vec3f(.048,.035,.12)+vec3f(.055,.13,.19)*streak(d.y,.41);
        return vec4f(dusk*s.route.z,1.);
    }
    if o.role==0u {return vec4f(sky(normalize(o.point))*fade,1.);}
    let distance=length(o.point);
    // Only the fine, translucent foreground gets close. Keep solid
    // geometry and bright architectural surfaces at their usual clearance.
    let close=o.role>=11u && s.pulse.w>0.;
    // Both eyes fade a given strand together, including during a lean.
    let headDistance=length(o.point+(s.eye.xyz-s.listener.xyz));
    // Give the original instrument or Special space in the new rooms.
    var balance=1.;
    if s.route.x>=0. {
        if o.role==1u {balance=.54;}
        if o.role==3u || (o.role>=11u && o.role<=14u) {
            // Reserve the sightline for the live scene. Fade by position
            // along the route, independent of where the wearer looks.
            let ray=o.point+s.eye.xyz+vec3f(0.,0.,s.field.drive.w);
            let lateral=length(ray.xy)/max(.01,length(ray));
            balance=.19+.58*smoothstep(.2,.83,lateral);
        }
        if o.role>=2u && o.role<=10u && o.role!=3u {
            balance=select(.51,.79,s.listener.w==5.);
        }
        if s.route.x>0. && o.role!=15u {balance*=.53;}
    }
    let gain=balance*o.aura.w*select(smoothstep(.97,1.8,distance),smoothstep(.38,.61,headDistance),close);
    let uv=o.uv;
    let v=abs(uv.y*2.-1.);
    if o.role==15u {
        let filamentLight=.17+.62*streak(v-.48,.13)+.24*streak(v,.34);
        return vec4f(s.route.z*o.aura.rgb,gain*(1.-smoothstep(.74,1.,v))*filamentLight);
    }
    if o.role==14u {return opalLight(o,gain);}
    if o.role==13u {return braidLight(o,gain);}
    if o.role==11u {return currentLight(o,gain);}
    if o.role==10u {return fringeLight(o,gain);}
    if o.role==9u {return canopyLight(o,gain);}
    if o.role>=5u {return spaceLight(o,gain);}
    if o.role==1u {
        let phase=uv.x*tau*24.;
        let detail=1.-smoothstep(.13,.6,fwidth(phase));
        let enamel=streak(v-.83,.067)+.54*streak(v,.086);
        let glint=streak(abs(cos(phase))-v,.13)*detail;
        let thread=.27+.27*cos(phase*2.+s.pulse.x*.46);
        let sheen=.13+.19*enamel+.35*glint+.31*thread*detail;
        if s.world.x==0. {
            let wake=streak(v-.57-.22*sin(phase*.5+s.pulse.x*.67),.08);
            let scales=.5+.5*cos(phase*2.+v*4.);
            let c=o.aura.rgb*gain*(.17+.51*wake+.21*scales*detail);
            return vec4f(fade*c,.37+.28*wake);
        }
        if s.world.x==2. {
            let gold=streak(v-.22,.14);
            let c=o.aura.rgb*gain*(.51+.29*gold+.18*cos(phase*.25+v));
            return vec4f(fade*c,.35+.23*gold);
        }
        if s.world.x==4. {
            let stripe=streak(v-.79,.14);
            let light=streak(sin(phase),.21)*detail;
            let c=o.aura.rgb*gain*(.12+.61*stripe+.23*light);
            return vec4f(fade*c,.88);
        }
        let c=o.aura.rgb*sheen*gain+vec3f(.12*glint*enamel);
        return vec4f(fade*c,clamp(.38+enamel*.32+glint*.39,0.,1.));
    }
    if o.role==2u {
        return tunnelLight(o,gain);
    }
    if o.role==4u {
        let core=streak(uv.y-.24,.104);
        let silk=streak(uv.y-.38,.28);
        let threads=filament(uv.x*128.,.095)*smoothstep(.28,.67,uv.y);
        let trace=.67*core+.23*silk+.23*threads;
        return vec4f(fade*(o.aura.rgb+vec3f(.35*core)),gain*trace);
    }
    let r=length(uv);
    let pin=(1.-smoothstep(.03,1.,r))*(.18+.82*streak(r,.19));
    return vec4f(fade*o.aura.rgb,pin*gain);
}
