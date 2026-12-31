// The room, actors and instruments share a single world-space depth buffer.
// Every design gets the live attacks, pan, and the same sixteen history rows.
@group(0) @binding(1) var<storage,read> sandPositions:array<u32>;

fn voiceAt(u:f32, row:u32)->f32 {
    let bin=tunnelBin(u32(round(fract(u)*256.)));
    let band=s.bands[bin];
    let power=mix(max(band.x,band.w),echoBand(row,bin),min(.87,.16*f32(row)));
    return sqrt(clamp(power*(1.+.37*sin(tau*u)*band.y),0.,1.));
}

fn ribbon(role:u32,p:vec3f,uv:vec2f,tint:vec3f,gain:f32)->V {
    var o:V;
    o.role=role;
    o.point=p;
    o.uv=uv;
    o.aura=vec4f(tint,gain);
    return o;
}

// A shared physical tangent frame keeps each luminous bead in the same
// location for both eyes. The highlight can move independently of the core.
fn billboard(p:vec3f,r:f32,uv:vec2f)->vec3f {
    let d=p+vec3f(0.,0.,s.field.drive.w);
    let tangent=normalize(vec3f(d.z+.00001,0.,-d.x));
    let vertical=normalize(cross(d,tangent));
    return p+r*(uv.x*tangent+uv.y*vertical);
}

fn pearl(id:u32,p:vec3f,r:f32,tint:vec3f,gain:f32)->V {
    let uv=2.*grid(id,1u,1u)-1.;
    let center=billboard(p,r,uv);
    return ribbon(6u,center,uv,tint,gain);
}

fn ocean(id:u32,row:u32)->V {
    let uv=grid(id,256u,1u);
    let a=tau*fract(uv.x);
    let k=f32(row);
    let lag=k/31.;
    let note=voiceAt(uv.x,row/2u);
    let t=s.pulse.x*.39;
    // Cross the crests in sequence. A deep trough runs along the route,
    // flanked by banks of luminous surf curling up the sides.
    let x=16.*(uv.x*2.-1.);
    let z=7.-k*(.72+.014*k)+.51*sin(x*.93+.4*k);
    let swell=.31*sin(3.*a+.41*k-t)+.16*sin(7.*a-.24*k+.7*t);
    let shore=smoothstep(1.,8.,abs(x));
    let level=-2.38+shore*(1.62+.54*sin(.71*k))+swell+.53*note*s.pulse.w*VR_NOTES;
    let crest=(uv.y-.5)*VR_RIBBON;
    let p=vec3f(x,level+crest*(.14+.08*lag),z+crest*.19);
    let tint=ink(.21+.22*sin(2.*a-.16*k)+.09*note);
    let foam=concertWave(s.field,p);
    return ribbon(5u,p,uv,tint+vec3f(.24*note+.13*foam),
        (.51+.33*note+.13*foam)*(1.-.53*lag)*select(.69,1.21,row==10u));
}

fn orrery(id:u32,lane:u32,u:f32,bead:bool)->V {
    let a=fract(u)*tau;
    let k=f32(lane);
    let t=s.pulse.x;
    let note=voiceAt(u,lane*2u);
    // Inclined hoops cross the route at seven distinct depths.
    let tilt=.73*cos(k*2.67);
    let axis=vec3f(cos(k*1.31),sin(k*1.31),0.);
    let lift=vec3f(-axis.y*sin(tilt),axis.x*sin(tilt),cos(tilt));
    let orbit=axis*sin(a)+cross(lift,axis)*cos(a);
    let wave=sin(a*4.+k-.47*t);
    let p=vec3f(0.,0.,3.-3.97*k)+orbit*(3.85+.66*cos(2.3*k)+.18*wave)+lift*.41*(note-.4)*s.pulse.w*VR_NOTES;
    let flare=concertWave(s.field,p);
    let tint=ink(.27+.23*sin(k*4.+a));
    if bead {
        let gem=select(.038,.087,u32(u*256.)%16u==0u);
        let radius=VR_PARTICLE*(gem+.12*note)*(.93+.21*flare);
        return pearl(id,p,radius,tint+.16*note,.61+.38*note+.12*flare);
    }
    let uv=grid(id,256u,1u);
    return ribbon(5u,p+lift*(uv.y-.5)*.086*VR_RIBBON,uv,tint,.39+.34*note);
}

fn aurora(id:u32,layer:u32)->V {
    let uv=grid(id,256u,6u);
    let a=tau*fract(uv.x);
    let v=uv.y;
    let k=f32(layer);
    let note=voiceAt(uv.x,layer*3u);
    let t=s.pulse.x*.19;
    let fold=sin(5.*a+.51*k+.81*v+t)+.34*sin(13.*a-.83*k+t);
    let wall=radial(a+.052*v*fold);
    let radius=5.+k*1.57+1.02*fold-2.73*v;
    let skirt=.78+.84*cos(3.*a+.61*k)+.41*fold-.87*note*s.pulse.w*VR_NOTES;
    let p=wall*radius*vec3f(1.,1.,2.8)+up*(skirt+v*(5.7+.39*k)+.23*k)-vec3f(0.,0.,6.4);
    // Thin rays in the facing hue of the high notes. The glowing hem
    // hangs lower on the sides so the centre stays open.
    let base=ink(.21+.18*cos(a*3.+k-.93*v)+.13*v);
    let silk=mix(base,vec3f(.12,.65,1.),smoothstep(.04,.88,v)*.89);
    return ribbon(7u,p,uv,silk+.064*concertLight(s.field,p),
        (.33+.39*note+.09*concertWave(s.field,p))/(1.+.34*k));
}

fn vault(id:u32,column:u32)->V {
    let uv=grid(id,12u,10u);
    let u=f32(column)/128.;
    let a=tau*u;
    let group=fract(8.*u);
    let crown=sin(group*3.14159265);
    let v=uv.y;
    let note=voiceAt(u,0u);
    let radius=6.4+.87*cos(a*8.)-3.45*v*v*v;
    let angle=fract(uv.x)*tau;
    // Paired ranks flank an open nave. Each arch has its own height.
    let side=select(-1.,1.,column>=64u);
    let z=10.-.53*f32(column%64u);
    let base=vec3f(side*(radius-1.33),-3.9+v*(7.3+2.89*crown+1.42*note*s.pulse.w*VR_NOTES),z);
    let inlay=.116+.031*sin(3.141593*v);
    let normal=radial(a+angle);
    let p=base+normal*inlay;
    let key=max(0.,-side*normal.x);
    let tint=mix(ink(.05+.43*crown),vec3f(1.,.78,.31),v*v);
    return ribbon(8u,p,uv,tint+vec3f(.19*key,.14*key,.07*key),
        (.37+.31*note+.14*concertWave(s.field,p))*(.23+.77*key));
}

// Reproject the original Chladni solver onto a folded central flower and
// two shells around the listener. Each band lifts a different set of grains.
fn chladni(id:u32,serial:u32)->V {
    let count=arrayLength(&sandPositions);
    let i=serial%count;
    let layer=serial/count;
    let grain=unpack2x16unorm(sandPositions[i]);
    let blue=i%8u==7u;
    let bin=u32(grain.x*127.);
    let note=sqrt(clamp(s.bands[bin].w,0.,1.));
    let t=.34*s.pulse.x;
    let a=tau*grain.x;
    let lift=(note*.34*VR_NOTES+.14*sin(9.*a+t))*s.pulse.w;
    var p:vec3f;
    var size=.047;
    if layer==0u {
        let lat=asin(1.96*grain.y-.98);
        let petal=cos(6.*a+.84*sin(t))*cos(lat);
        let radius=1.13+.24*petal+.18*cos(6.*lat)+lift;
        let height=sin(lat);
        // Open the flower along the path. The lobes sweep past the
        // listener while the next folds remain visible through the centre.
        let around=vec3f(cos(a),sin(a),0.);
        let throat=1.72+.54*petal+.25*cos(6.*lat)+lift;
        p=around*throat+vec3f(0.,0.,-4.4+5.9*height+radius*cos(3.*a));
        size=.044;
    } else {
        let k=f32(layer);
        // Equal-area latitude avoids bright poles. Tilt each shell on a
        // fixed axis so coincident nodes do not stack on the horizon.
        let lat=asin(1.98*grain.y-.99);
        let shell=radial(a+1.24*k)*cos(lat)+up*sin(lat);
        let tilt=select(-.64,.79,layer==1u);
        let basis=vec3f(shell.x*cos(tilt)-shell.y*sin(tilt),
                        shell.x*sin(tilt)+shell.y*cos(tilt),shell.z);
        p=basis*vec3f(1.,1.,1.94)*(3.8+k*2.17+lift+.53*cos(4.*a)*cos(lat*6.))-vec3f(0.,0.,4.4);
        size=.056+.014*k;
    }
    let wave=concertWave(s.field,p);
    let amber=mix(s.field.low.rgb,vec3f(1.,.19,.047),.48+.39*sin(9.*grain.y+2.*a+t));
    let colour=select(amber,s.field.high.rgb,blue);
    return pearl(id,p,size*VR_PARTICLE*(1.+.47*wave+.31*note),colour+vec3f(.17*note),
        (.39+.28*note+.22*wave)*select(1.,1.55,blue));
}

fn spaceVertex(id:u32,instance:u32)->V {
    if instance<1700u { return ocean(id,instance-1600u); }
    if instance<1800u { return orrery(id,instance-1700u,grid(id,256u,1u).x,false); }
    if instance<4000u {
        let i=instance-1800u;
        return orrery(id,i/256u,f32(i%256u)/256.,true);
    }
    if instance<4100u { return aurora(id,instance-4000u); }
    if instance<10000u { return vault(id,instance-4100u); }
    return chladni(id,instance-10000u);
}

fn spaceLight(o:V,gain:f32)->vec4f {
    let uv=o.uv;
    let fade=s.eye.w;
    let c=o.aura.rgb;
    if o.role==5u {
        let core=streak(uv.y-.5,.108);
        let sheen=.11*filament(uv.x*128.,.18);
        return vec4f((c+.23*core)*fade,gain*(.69*core+.25*streak(uv.y-.5,.36)+sheen));
    }
    if o.role==6u || o.role==12u {
        let r=length(uv);
        let pearlCore=1.-smoothstep(.17,.38,r);
        let glint=streak(length(uv-vec2f(-.1,.1)),.12);
        let halo=streak(r,.41)*(1.-smoothstep(.37,1.,r));
        return vec4f((c+vec3f(.43*glint))*fade,gain*(.63*pearlCore+.35*halo));
    }
    if o.role==7u {
        let v=uv.y;
        let ray=filament(uv.x*128.,.09);
        let hem=streak(v-.042,.034);
        let fold=.5+.49*cos(uv.x*tau*22.+.62*sin(v*5.));
        let cloth=(.056+.16*ray+.060*fold)*(1.-smoothstep(.1,.94,v));
        return vec4f((c+.16*hem)*fade,gain*(cloth+.42*hem));
    }
    let channel=.5+.5*cos(uv.x*tau*4.);
    let gleam=streak(uv.y-.94,.019)+streak(uv.y-.093,.018);
    let note=filament(uv.y*7.,.12);
    return vec4f((c+vec3f(.23*gleam))*fade,
        gain*(.12+.31*channel+.38*gleam+.13*note));
}
