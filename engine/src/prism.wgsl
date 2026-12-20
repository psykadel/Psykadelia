// Spectral sculptures. x is a signed frequency coordinate, h is age in the
// spectrum ring. The live spectrum is h=0. Spectra bend the actual surfaces
// in view space, before perspective projection and lighting.
struct Surface {
    pos: vec3f,
    hue: f32,
    color: vec3f,
    value: f32,
}

// Painted worlds and spectral sculptures exchange light before the
// outgoing subject disappears. A separate interpolation controls position.
fn hasInlay(id:u32)->bool {
    return (id>=7u && id<=12u) || id==47u || id==40u || id==14u;
}
fn sculptureWeight()->f32 {
    let a = hasInlay(u32(s.form.x));
    let b = hasInlay(u32(s.form.y));
    if a==b {return select(0.,1.,a);}
    // The flower spans both wings, so transfer its light a little
    // earlier to keep the emerging picture visible through the middle.
    let flower=s.variant.z==0.;
    if a {return 1.-smoothstep(select(0.47,0.273,flower),select(1.,0.887,flower),s.form.z);}
    return smoothstep(select(0.,0.113,flower),select(0.53,0.727,flower),s.form.z);
}
fn shapeBlend()->f32 {
    let a = hasInlay(u32(s.form.x));
    let b = hasInlay(u32(s.form.y));
    if a && !b {return smoothstep(0.14,0.996,s.form.z);}
    if !a && b {return smoothstep(0.004,0.86,s.form.z);}
    return smoothstep(0.036,0.964,s.form.z);
}

fn pose(p:vec3f, pitch:f32, yaw:f32, roll:f32)->vec3f {
    let a = vec3f(p.x, turn(p.yz,pitch));
    let b = turn(a.xz,yaw);
    return vec3f(turn(vec2f(b.x,a.y),roll),b.y);
}

fn braid(x:f32, h:f32, note:f32, broad:f32) -> vec3f {
    // A torus knot with a helical, partially open cross-section.
    let t = s.orbit.x;
    let a = PI*x+0.091*t;
    let spoke = vec3f(cos(2.*a),sin(2.*a),0.);
    let perpendicular = vec3f(-spoke.y,spoke.x,0.);
    let z = vec3f(0.,0.,1.);
    let lobes = 3.*a+0.5*cos(t*0.24);
    let height = 0.41+0.122*s.feeling.w;
    let radius = 0.71+0.312*cos(lobes);
    let direction = normalize(perpendicular*(2.*radius)-0.936*spoke*sin(lobes)+3.*height*z*cos(lobes));
    let up = normalize(cross(spoke,direction));
    let across = cross(direction,up);
    let axis = radius*spoke+z*height*sin(lobes);
    let tube = 0.083+0.141*broad+note*0.47+0.035*cos(3.*a+1.84*h+0.44*t);
    let angle = TAU*h*0.86+4.*a+0.74*t+0.38*sin(7.*a-0.38*t);
    let p = axis+tube*(up*cos(angle)+across*sin(angle));
    return pose(p,0.58+0.33*sin(0.33*t),0.58*sin(0.21*t),-0.15*t)*0.838;
}

fn swallowtail(x:f32,h:f32,note:f32,broad:f32)->vec3f {
    let t = s.orbit.x;
    let v = abs(x);
    let b = sign(x);
    let lift = 0.35+0.58*cos(t*1.61+0.61*s.feeling.w)-0.57*s.chapter.w;
    let lobe = sin(PI*h);
    let span = 0.818+0.473*cos(1.09*PI*h)+0.66*pin(h-0.61,0.114);
    let flourish = 0.031*cos(h*54.+3.44*v)+0.071*sin(h*9.82+0.83*v-0.54*t);
    let width = v*(span+flourish+0.31*broad+note*0.36);
    let flight = (0.23+0.46*v)*lift + 0.353*cos(3.8*v+1.34*t-h*4.2);
    let tilt = (0.69-1.22*h)*v + lobe*(0.104+0.09*cos(8.3*v+0.15*t));
    let tails = -0.46*pin(h-0.826,0.048)*v;
    let y = tilt+tails+0.33*note+0.091*cos(8.1*v-0.32*t+3.9*h)+0.16*flight*v;
    let z = -0.73*width*sin(flight)+0.11*cos(h*24.-v*3.93-0.62*t);
    let p = vec3f(b*width*(0.84+0.26*cos(flight)), y*1.225-0.03, z);
    return pose(p,0.11*sin(0.54*t),0.23*sin(0.42*t),0.083*cos(0.39*t));
}

fn nautilus(x:f32,age:f32,loud:f32,broad:f32)->vec3f {
    // Two logarithmic flutes share their lowest note at the throat.
    // The lips trace independent spectra, the coiled flanks their history.
    let t = s.orbit.x;
    let u = abs(x);
    // Pointed spires close the upper end of each shell.
    let tip=1.-smoothstep(0.941,1.,u);
    let h=age*tip;
    let note=loud*tip;
    let side = sign(x);
    let join = smoothstep(0.,0.041,u);
    let curve = log(0.113+u);
    let flare = sin(0.34*t+3.*h);
    let pitch=3.61+0.41*cos(t*0.24)+0.12*s.melody.x;
    let swirl = pitch*curve+0.263*t+0.57+0.13*note;
    let axis = vec2f(cos(swirl),sin(swirl))*side;
    let rib = 73.*u - 2.17*sin(3.1*u+1.74*h) - 0.47*t;
    let m=TAU*age+0.41*cos(6.*u+0.23*t);
    let growth = smoothstep(0.012,0.84,u);
    let fade = 1.-smoothstep(0.826,1.,u);
    let ridge = cos(rib+0.73*cos(3.*m));
    let section=(0.083+0.136*growth)*(0.88+0.21*ridge+0.19*broad+0.26*note);
    let chamber=fade*section;
    let rad=(0.05+u*1.16+chamber*cos(m)+0.088*flare*growth);
    let lip = note*(0.43+0.13*u)*(1.-0.43*h);
    let r=join*(rad+lip-0.076*smoothstep(0.79,1.,u));
    let depth=chamber*1.9*sin(m)+0.15*sin(4.19*curve+0.4*t)+0.121*cos(rib)*growth;
    let p=vec3f(r*axis,join*depth);
    let twist=pose(p,0.256*sin(0.4*t),0.381*cos(0.242*t),-0.054*t);
    return twist*vec3f(1.29,0.97,1.);
}

fn magnolia(x:f32,h:f32,note:f32,broad:f32)->vec3f {
    let t = s.orbit.x;
    let a = PI*x;
    let b = a+1.51*h+0.148*t;
    let r = cos(a*6.+2.91*h+0.34*t);
    let blade = 0.5+0.5*r;
    let secondary = sin(a*12.+1.07*t-2.5*h);
    let edge = 0.049*cos(30.*a+1.6*sin(9.*a+h*4.)-0.81*t);
    let cup = 0.378+0.267*cos(0.47*t);
    let rad = (0.377+0.564*blade+0.26*broad+edge+0.53*note)*(1.-0.89*h);
    let depth = 0.189*cos(7.*h+2.*r+0.48*t)+cup*(rad*rad-0.692)-0.334*h+0.083*secondary;
    let p=vec3f(vec2f(cos(b),sin(b))*rad,depth);
    return pose(p,0.27+0.288*cos(t*0.27),-0.369*sin(0.14*t),-0.08*t)*vec3f(1.156,0.964,1.);
}

fn currents(x:f32,h:f32,note:f32,broad:f32)->vec3f {
    let t = s.orbit.x;
    let pitch = 0.44*sin(t*0.26);
    let bend = 2.41*x-2.1*h+0.31*t;
    let curl = 6.39*x+0.53*t+4.4*h;
    let line = vec3f(1.46*x,0.35*sin(bend),0.24*cos(bend));
    let twist = 5.07*x+2.74*h-0.38*t+0.47*sin(curl);
    let spread = 0.481*(1.-2.*h)+0.29*broad+0.96*note+0.157*sin(curl+2.5*h);
    let v = vec3f(0.16*sin(1.131*twist)+0.07*cos(curl),cos(twist),sin(twist));
    let p = line + v*spread+vec3f(0.,-0.62*h+0.31,0.28*sin(1.81*t+5.9*x));
    return pose(p,pitch,-0.22*sin(t*0.524),0.43*sin(t*0.231));
}

fn vanishingPoint(t:f32)->vec2f {
    return vec2f(0.39*sin(0.37*t),0.184*cos(0.43*t+0.71))*select(1.,1.-s.flight.z,s.flight.x==3.);
}

fn passageOrder(e:f32)->f32 {
    let visit=u32(e)%3u;
    return select(select(8.,12.,visit==1u),6.,visit==2u);
}

fn passageHand(e:f32)->f32 {
    return select(1.,-1.,fract(0.25*e)>=0.5);
}
// The same relief bends the spectrum and places the enamel on its ridges.
// Five courses slide past as the beat groups advance.
fn passageCell(x:f32,h:f32,count:f32)->vec3f {
    let local=2.*fract(x*count*0.5+0.5)-1.;
    let mark=abs(local);
    let wall=mark*(0.53+0.47*mark);
    return vec3f(local,wall,h*5.-s.wheel.z-0.39*wall);
}

fn through(x:f32,h:f32,note:f32,broad:f32)->vec3f {
    // The new spectrum lies inside the smallest lantern. Each panel
    // carries that ridge toward us, through successive courses of arches.
    let t=s.orbit.x;
    let e=edition(12.);
    let count=passageOrder(e);
    let hand=passageHand(e);
    let a=PI*x;
    let corkscrew=sin(4.51*h-0.37*t+e);
    let b=a+hand*(1.77*h-0.119*t+0.24*corkscrew)+0.37*e;
    let cell=passageCell(x,h,count);
    let arch=0.114*(0.39-cell.y)+0.039*cos(2.*count*a+11.*h-0.42*t);
    let r=1.+arch+0.08*broad+0.39*note;
    let pulse=1.+0.054*cos(TAU*cell.z)+0.058*sin(4.*a+13.*h-0.56*t);
    let radius=(0.187+0.313*h+2.301*h*h+0.49*note*(1.-h))*r*pulse;
    let xy=vec2f(cos(b),sin(b))*radius;
    let pov=-0.49+1.56*h;
    let focusPt=vanishingPoint(t-1.747*h)*(1.-h);
    return vec3f(xy+focusPt*(1.-pov/3.28),pov);
}

// Each pigment has a cool shadow, a saturated midtone and a warm edge.
fn glaze(id:u32,light:f32,foil:f32)->vec3f {
    let f=0.5+0.5*cos(light+0.94*s.style.y);
    var a=vec3f(0.008,0.034,0.96);
    var b=vec3f(0.92,0.005,0.288);
    var c=vec3f(1.81,0.726,0.059);
    switch id {
        case 8u:{
            a=vec3f(0.091,0.002,0.51);
            b=vec3f(0.007,0.61,1.13);
            c=vec3f(2.03,0.316,0.006);
        }
        case 10u:{
            a=vec3f(0.061,0.007,0.69);
            b=vec3f(1.26,0.017,0.41);
            c=vec3f(1.95,0.93,0.51);
        }
        case 11u:{
            a=vec3f(0.124,0.013,0.631);
            b=vec3f(0.002,0.911,0.783);
            c=vec3f(1.36,0.057,0.61);
        }
        case 12u:{
            a=vec3f(0.024,0.073,0.51);
            b=vec3f(0.581,0.031,1.61);
            c=vec3f(0.019,2.061,0.93);
        }
        default:{}
    }
    return mix(mix(a,b,smoothstep(0.04,0.61,f)),c,smoothstep(0.57,1.2,f+0.39*foil));
}

fn surface(id:u32, x:f32, z:f32, pressure:f32, info:vec4f)->Surface {
    if id==40u {return ballGown(x,z,pressure,info);}
    if id==47u {return phoenixWing(x,z,pressure,info);}
    if id==14u {return cantusRibbon(x,z,pressure,info);}
    if !hasInlay(id) {
        let f=foldShape(id,x,z,pressure);
        return Surface(vec3f(f.xy,0.),f.hue,vec3f(0.),f.depth);
    }
    let t = s.orbit.x;
    let a = PI*x;
    let h = z;
    let broad=info.w;
    let hit=info.z;
    let note=pressure;
    var p = vec3f(0.);
    switch id {
        case 7u:{p=braid(x,h,note,broad);}
        case 8u:{p=swallowtail(x,h,note,broad);}
        case 9u:{p=nautilus(x,h,note,broad);}
        case 10u:{p=magnolia(x,h,note,broad);}
        case 11u:{p=currents(x,h,note,broad);}
        default:{p=through(x,h,note,broad);}
    }
    let perspective = 3.28/max(3.28-p.z,1.12);
    var viewport = p.xy*perspective;
    if id!=12u {
        // Wide-angle roll-off preserves the silhouette on strong sustained
        // passages. The inner field and the full immersion view are unchanged.
        let lens = lensScale();
        let ar = s.view.x / s.view.y;
        let delta = (1.-abs(center())) * vec2f(ar,1.) / lens;
        let dist = viewport/delta;
        // A rounded shoulder avoids telegraphing the rectangular window in
        // circular silhouettes and keeps the shading normal continuous.
        let d = mix(sqrt(sqrt(dot(dist*dist,dist*dist))),length(dist),select(0.,0.68,id==9u));
        let knee = 0.746;
        let excess = max(0.,d-knee);
        viewport *= 1.-excess*excess/(max(0.01,d)*(0.256+excess));
    }
    if id==11u {
        // Drape the spectrum into the sky. The outer crests curl down
        // past the suspended islands while the centre clears the spire.
        let vault=exp(-3.11*sq(viewport.x));
        let scale=0.736-0.236*vault;
        let altitude=0.104+0.367*vault+scale*viewport.y;
        let excess=max(altitude-0.61,0.);
        viewport.y=altitude-excess*excess/(0.327+excess);
    }
    let screen = vec3f(viewport,p.z);
    let f = 2.*cos(4.*a-3.5*h+0.22*t)+5.*h+0.31*t+1.58*broad+0.068*cos(a*10.);
    let light = 0.5+0.5*cos(7.*a-2.7*h-0.521*t);
    var color = glaze(id,f,0.44*light+0.51*hit);
    if id==9u {
        let warm=smoothstep(-0.042,0.042,x);
        let shadow=mix(vec3f(0.113,0.024,1.07),vec3f(0.887,0.005,0.573),warm);
        let flare=mix(vec3f(0.002,1.397,1.661),vec3f(2.32,0.257,0.01),warm);
        let sheen=smoothstep(-0.84,1.03,cos(2.8*abs(a)-6.*h+0.33*t)+0.25*hit);
        color=mix(shadow,flare,sheen);
    }
    let value = (0.536+0.38*light+0.47*note)*(0.84+0.27*clamp(p.z,-1.7,1.7));
    return Surface(screen,f,color,value);
}

// Ornaments are painted in the material's frequency/age coordinates. Both
// the narrow inlay and its glint fade at grazing angles and subpixel scale.
struct Inlay {
    dye: f32,  // Local translucency of the pigment
    vein: f32, // Fine luminous details
    pearl: f32,// White/gold specular inclusion
    prism: f32 // Cooler iridescence
}
fn thread(distance:f32,width:f32,pixel:f32)->f32 {
    let w = width+pixel*0.52;
    return pin(distance,w)*(width/w);
}
// Four tones cut into a vein. The crest of a facet and the narrow shadow
// beneath it are a single feature so both fade together at oblique angles.
fn engraving(uv:vec2f,foot:vec2f,ink:vec3f,prism:f32,bright:f32)->vec4f {
    let t=s.orbit.x;
    let u=PI*uv.x;
    let h=uv.y;
    let cat=worldWeight(12.);
    let wing=worldWeight(8.);
    let shell=worldWeight(9.);
    let scrolled=cat+0.61*shell+0.27*wing;
    // The integer order is fixed as the mesh changes shape. Animating this
    // count would rush the entire pattern across the seam during a handoff.
    let x=16.*u+0.84*sin(9.*h+4.*u+0.193*t)+1.1*h;
    let y=(13.71+2.9*scrolled)*h+0.381*sin(5.*u-0.19*t)+0.15*t;
    // Leaves inside leaves. Their axes follow the larger dance of each
    // world, so the glass and the fine threads move as one.
    let a=x+0.71*sin(3.*y+0.68*sin(x)-0.15*t);
    let b=y+0.371*cos(x+0.121*t);
    let petal=cos(a)*sin(2.*b);
    let eye=sin(x-0.34*t)*sin(3.*y);
    let stone=0.77*petal+0.23*eye;
    let shellLine=sin(7.*stone+2.91*eye+0.14*t);
    let size=foot.x*51.+foot.y*(29.+5.*scrolled);
    let feather=max(fwidth(stone),0.57*size);
    let dp=max(fwidth(shellLine),2.1*size);
    let edge=thread(abs(stone)-0.439,0.025,feather);
    let shadow=thread(abs(stone)-0.508,0.071,feather);
    let halo=thread(abs(stone)-0.285,0.011,feather);
    let tracery=thread(shellLine,0.073,dp);
    let pupil=thread(abs(stone)-0.714,0.025,feather);
    let quality=1.-smoothstep(0.09,0.57,size);
    let carving=(1.-0.82*shadow)*(1.-0.73*smoothstep(0.48,0.673,abs(stone)));
    let pearl=mix(vec3f(0.017,0.88,1.43),vec3f(1.23,0.087,0.28),smoothstep(0.23,0.74,prism));
    let rim=mix(ink*1.51,pearl,0.47);
    let leaf=sin(7.*a+1.6*cos(9.*y-2.81*x+0.39*t)+1.08*sin(4.3*b+0.17*t));
    let quill=sin(18.*b+3.73*leaf+2.3*stone);
    let fire=thread(leaf,0.119,max(fwidth(leaf),4.7*size));
    let spark=thread(quill,0.133,max(fwidth(quill),14.1*size));
    let crest=fire*(0.116+1.57*spark+0.46*tracery);
    let ember=(edge+0.57*halo+0.24*tracery)*rim+pupil*(ink.brg*1.31+0.44*pearl);
    let glint=crest*(0.16+1.91*smoothstep(0.09,0.86,abs(stone)))*(pearl+vec3f(0.31,0.21,0.09));
    let strength=0.29+0.71*cat+0.27*shell+0.31*wing;
    let amount=quality*strength;
    return vec4f((ember+glint)*(0.32+0.46*bright)*amount,mix(1.,carving,amount));
}
fn gild(id:u32,uv:vec2f,foot:vec2f)->Inlay {
    let u=uv.x;
    let z=uv.y;
    let a=PI*u;
    let t=s.orbit.x;
    let life=s.feeling.z;
    let phase=t*0.268;
    let w=foot.x*PI;
    let b=foot.y;
    switch id {
        case 40u:{return tulle(uv,foot);}
        case 47u:{return phoenixPlumes(uv,foot);}
        case 14u:{return cantusSilk(uv,foot);}
        case 7u:{
            // A band of fire-opal cabochons with hand-cut channels.
            let theta=3.*a+4.21*z+0.73*sin(6.*a+t*0.34);
            let s1=7.*a+theta+0.372*sin(theta)+phase;
            let s2=8.8*z+1.34*cos(theta-0.49*t)+0.62*sin(3.*a-0.68*t);
            let swell=cos(s1)*cos(s2);
            let pixel=11.*w+9.*b;
            let zone=swell+0.29*sin(19.*a+8.1*z-phase)*sin(s2*1.6);
            let vein=thread(zone-0.23,0.029,pixel)+0.52*thread(abs(zone+0.182)-0.096,0.033,pixel);
            let knot=thread(swell-0.794,0.052,pixel);
            let hair=thread(sin(4.*s2+1.14*cos(s1+phase)),0.084,4.14*pixel);
            return Inlay(0.42+0.93*smoothstep(-0.61,0.9,swell),vein+0.51*hair,knot+0.351*pin(zone-1.,0.082),0.5-0.49*cos(s2*0.91+s1));
        }
        case 8u:{
            // Peacock eyes, progressively smaller toward the root of the wing.
            let v=abs(u);
            let q=13.*z+1.8*sin(2.*a+0.41*t);
            let rib=sin(q);
            let wave=3.*sin(7.9*v-1.43*z+0.23*t);
            let cell=cos(13.83*v+wave+0.51*rib-0.17*t);
            let tip=cos(q+0.31*sin(4.*a-phase));
            let iris=0.61*cell+0.39*tip;
            let veil=13.*b+21.*foot.x;
            let quill=thread(rib,0.064,veil);
            let pupil=thread(iris-0.76,0.045,veil);
            let lash=thread(iris-0.39,0.021,veil)+0.51*thread(iris-0.497,0.03,veil);
            let feather=thread(sin(88.*z+7.*cell+0.73*cos(17.31*v+t*0.35)),0.1,7.7*veil);
            let centre=1.-0.91*smoothstep(0.61,0.96,iris);
            let color=centre*(0.21+0.897*sq(0.5+0.5*tip)+0.48*cell*cell);
            return Inlay(color,0.83*quill+1.31*lash+0.67*feather,1.21*pupil+0.24*quill,0.5+0.5*sin(6.*iris+3.*a));
        }
        case 9u:{
            // History forms the ribs running around the shell. Twin rows of
            // glowing nacre mark the curling lip, with a dark bevel between.
            let v=abs(u);
            let rib = 73.*v - 2.17*sin(3.1*v+1.74*z) - 0.47*t;
            let m=TAU*z+0.41*cos(6.*v+0.23*t);
            let fan=0.37*cos(3.*m)+0.615*sin(2.*m+v*7.);
            let scale=0.5*rib+fan;
            let rosette=0.5+0.5*cos(scale*2.);
            let lid=sin(2.17*m+0.623*sin(0.5*rib+phase));
            let hood=cos(scale)*cos(scale)+0.87*lid*lid;
            let small=pin(hood,0.082);
            let pixel=48.*foot.x+16.*b;
            let ring=thread(hood-0.356,0.046,1.37*pixel);
            let bezel=thread(hood-0.504,0.025,1.47*pixel);
            let ripple=thread(cos(3.*scale+2.94*lid),0.072,3.*pixel);
            let pearl=thread(hood-0.14,0.055,pixel);
            let flute=thread(lid+0.58*rosette-0.31,0.073,pixel);
            let glow=0.18+0.45*rosette+0.44*sq(lid)+0.26*small;
            let edge=1.03*ring+0.79*bezel+0.37*ripple+0.28*flute;
            let iris=0.18*small+0.641*pearl+0.079*edge;
            return Inlay(glow,edge,iris,0.5+0.5*cos(scale+m+v*2.31));
        }
        case 10u:{
            // Stamens branch along the creases of the petals.
            let axis=sin(3.*a+0.79*z+0.17*t);
            let bulge=1.-0.61*z;
            let side=abs(axis)*bulge;
            let rib=sin(26.*z+7.*side+0.72*sin(5.*side-0.32*t));
            let curl=sin(12.*side+3.*z+0.49*rib+2.*cos(a*6.+0.25*t+4.*z));
            let pw=w*3.+1.23*b;
            let primary=thread(axis,0.046,pw);
            let hair=thread(rib,0.051,26.*b+7.*pw);
            let split=thread(curl,0.08,12.*pw+8.*b);
            let pollen=thread(side-0.21,0.063,pw)*sq(1.-abs(rib));
            return Inlay(0.385+0.82*sq(curl)+0.39*abs(axis),0.84*split+0.92*hair+primary,pollen+0.33*primary,0.5+0.5*axis);
        }
        case 11u:{
            let wave=0.68*cos(5.*a+0.52*t+0.39*sin(39.*u-0.44*t))+0.28*cos(12.*a-0.19*t);
            let phi=7.12*z+4.1*wave-0.38*t;
            let bend=sin(4.*a+3.86*z+0.81*sin(phi)+0.53*t);
            let silk=sin(phi+bend);
            let fin=sin(4.92*phi+3.14*bend);
            let pix=17.*w+9.*b;
            let rub=thread(silk,0.092,pix);
            let fine=thread(fin,0.09,4.*pix);
            let stroke=thread(bend,0.043,0.58*pix);
            return Inlay(0.41+0.91*abs(silk),0.86*rub+0.48*fine+0.77*stroke,rub*(fine+0.37*stroke),0.5+0.5*bend);
        }
        default:{
            let count=passageOrder(edition(12.));
            let p=passageCell(u,z,count);
            let x=abs(p.x);
            let skew=p.x*(1.-smoothstep(0.763,1.,x));
            let y=fract(p.z);
            let d=0.5-abs(y-0.5);
            let span=foot.x*count+5.*foot.y;
            let shade=smoothstep(0.,0.24,y)*(1.-smoothstep(0.61,1.,y));
            let facet=0.54+0.46*smoothstep(-0.081-span,0.081+span,skew);
            let trim=thread(d,0.019,span);
            let rail=thread(x-0.964,0.013,span);
            let gem=abs(y-0.48)+0.53*abs(x-0.49);
            let bevel=thread(gem-0.201,0.019,span);
            let gold=thread(d-0.083,0.011,span);
            let lancet=abs(y-0.51)+0.39*x;
            let crown=thread(lancet-0.207,0.014,span);
            let canopy=sin(18.*(lancet+0.32*p.y)+0.14*t);
            let light=thread(canopy,0.14,18.*span);
            let glass=0.189+shade*facet*(0.72+0.34*sq(canopy));
            let wire=0.37*trim+0.53*rail+0.67*bevel+0.46*crown+0.11*light*shade;
            let jewel=thread(gem,0.067,span);
            return Inlay(glass,wire,1.07*trim+0.32*gold+0.84*jewel,0.53+0.37*skew);
        }
    }
}
fn patina(uv:vec2f,foot:vec2f)->Inlay {
    let x=u32(s.form.x);
    let y=u32(s.form.y);
    if x==y || !hasInlay(y) {return gild(x,uv,foot);}
    if !hasInlay(x) {return gild(y,uv,foot);}
    let u=gild(x,uv,foot);
    let v=gild(y,uv,foot);
    let w=shapeBlend();
    return Inlay(mix(u.dye,v.dye,w),mix(u.vein,v.vein,w),mix(u.pearl,v.pearl,w),mix(u.prism,v.prism,w));
}
// Pearls peel away along the two lips. Twelve short plumes per side
// inherit the level and position of the current fold. A bend in pitch
// carries the two trains of glints apart, with an echo at the octave.
fn nacreDust(v:u32,id:u32)->Gem{
    let k=id/1024u;
    let side=select(-1.,1.,k>=12u);
    let a=random(id+2031u);
    let b=random(id+4093u);
    let c=random(id+17u);
    let d=random(id+9731u);
    let e=random(id+234u);
    let t=s.orbit.x;
    let phase=fract(s.wheel.x/4.);
    let cycle=fract(a+phase);
    let f=(f32(k%12u)+0.38+0.12*cycle+0.05*(b-0.5))/12.;
    let u=(0.5+0.5*side*f)*f32(STEPS);
    let column=u32(u);
    let origin=mix(knots[column].pos,knots[column+1u].pos,fract(u));
    let tone=mix(knots[column].pad,knots[column+1u].pad,fract(u));
    let ratio=vec2f(s.view.y/s.view.x,1.);
    let relative=(origin-center())/ratio;
    let glow=pin(f-s.gesture.w,0.071)+0.81*pin(f-s.gesture.w-0.11039,0.031);
    let voice=s.lead.z*glow;
    let hit=0.51*s.kit.x*(1.-f)+0.37*s.kit.y+0.31*s.kit.z*f;
    let flight=cycle*(1.46-0.46*cycle);
    let arc=side*(3.78*flight+0.31*sin(t+9.*f)+voice*s.melody.y*0.63+2.41*sq(b-0.5));
    let body=relative*inverseSqrt(0.059+dot(relative,relative));
    let curl=turn(body,arc);
    let grain=vec2f(c-0.5,d-0.5)*(0.013+0.157*e*e)*flight;
    let reach=(0.237+0.272*f+0.211*voice+0.24*tone+0.23*hit);
    let point=origin+(curl*flight*reach+grain)*ratio;
    let sparkle=pow(e,13.);
    let hue=mix(vec3f(0.097,0.93,1.61),vec3f(2.16,0.51,0.079),0.5+0.5*side);
    let light=mix(hue,vec3f(1.73,1.61,1.43),0.37*sparkle+0.29*voice);
    let weight=0.157+0.411*tone+0.83*voice+0.51*hit;
    let radius=(1.42+1.23*b+2.73*sparkle)*clamp(s.view.y/1240.,0.611,2.13);
    let life=worldWeight(9.)*s.orbit.z*sq(sin(PI*cycle))*(0.51+0.77*sparkle);
    let uv=2.*vec2f(f32(v&1u),f32(v>>1u))-1.;
    let alpha=1.-smoothstep(0.92,1.02,max(abs(point.x),abs(point.y)));
    return Gem(vec4f(point+uv*2.*radius/s.view.xy,0.,1.),pigment(light)*(weight*life*alpha),uv,pointCore(sq(radius)));
}
