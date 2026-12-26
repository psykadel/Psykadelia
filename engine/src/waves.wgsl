// Each frame starts with the warped, fading pigment of the last submitted
// frame. Only these brushes can write into the loop. The display lens,
// room lights, tone mapping and the other scene never feed their own output.
@group(0) @binding(15) var waveLight:texture_2d<f32>;

fn waveScale()->vec2f {
    return 2.*vec2f(s.view.x,-s.view.y)/min(s.view.x,s.view.y);
}
fn waveOrigin()->vec2f {
    return vec2f(0.5)+vec2f(0.043*s.stereo.x,-0.028*s.poise.y);
}
fn waveSample(uv:vec2f)->vec3f {
    let outside=max(abs(uv-0.5)-0.5,vec2f(0.));
    let edge=1.-smoothstep(0.,0.0016,dot(outside,outside));
    return edge*textureSampleLevel(waveLight,linearClamp,1.-abs(1.-abs(uv)),0.).rgb;
}

@fragment fn waveDrift(pixel:Pixel)->@location(0) vec4f {
    let dt=s.currents[0].x;
    if dt<0. || s.orbit.z<0.035 || s.style.w<=0. {return vec4f(0.);}
    if dt==0. {return textureLoad(waveLight,vec2i(pixel.pos.xy),0);}
    let t=s.orbit.x;
    let o=waveOrigin();
    let scale=waveScale();
    let p=(pixel.uv-o)*scale;
    let r=length(p);
    let a=atan2(p.y,p.x+0.00001);
    let beat=s.currents[2].x;
    let high=s.kit.z;
    let curl=vec2f(-p.y,p.x);
    // A fluted cone, two counter-rotating scrolls and a standing wave.
    // Interpolate velocities, never the coordinates of unrelated strokes.
    let rib=sin(6.*a-4.9*r+0.67*t);
    let cone=p*(0.58+0.28*rib)+curl*(0.39+0.42*cos(4.6*r+0.59*t)+0.23*rib);
    let d=vec2f(abs(p.x)-0.72,p.y-0.18*sin(0.53*t));
    let spin=vec2f(-d.y*smoothstep(-0.17,0.17,p.x),d.x)/(0.14+dot(d,d));
    let scroll=0.63*spin+0.18*p+vec2f(0.,0.32*s.lead.y);
    let swell=vec2f(0.34*sin(4.7*p.y+0.51*t),0.76*sin(2.8*p.y+0.39*sin(3.*p.x-0.61*t)));
    let flow=cone*s.waves.x+scroll*s.waves.y+swell*s.waves.z;
    let shock=p*(1.35*beat-0.24*s.rhythm.x)+curl*(0.62*s.kit.y+0.13*s.stereo.x);
    let back=p-dt*(flow+shock)/(1.+0.17*r*r);
    var c=waveSample(o+back/scale);

    // Fold older strokes back towards the centre. A snare opens the
    // second reflection. The weighted mix and exponential loss bound RGB.
    let roll=0.17*t+0.34*r;
    let sector=abs(fract((a-roll)*(3./PI)+0.5)-0.5)*(PI/3.);
    let prism=turn(vec2f(r,0.),sector+roll);
    let mirror=mix(turn(back,0.72+0.16*s.poise.x),prism,s.waves.x);
    let image=waveSample(o+mirror*(1.41-0.27*s.lead.y)/scale);
    let scatter=1.-exp(-dt*(0.49+3.8*s.kit.y+1.3*high));
    c=mix(c,max(c,image.gbr*0.88),scatter);
    let halfLife=(0.27+0.15*s.lead.y+0.10*s.climate.w)*s.style.w;
    let peak=max(c.r,max(c.g,c.b));
    let fade=0.69315/halfLife+1.74*(1.-c/(peak+0.001));
    return vec4f(c*exp(-dt*fade),0.);
}

struct WaveNib {
    @builtin(position) pos:vec4f,
    @location(0) tint:vec3f,
    @location(1) side:f32,
    @location(2) weight:f32,
}

// Preserve the phase between the two pens. Only smooth in space, so
// a short transient can change the contour on its first analysis hop.
fn wavePoint(i:u32,family:u32,channel:u32,nib:f32)->vec2f {
    let u=f32(i)/255.;
    let a=TAU*u;
    let t=s.orbit.x;
    let dir=f32(channel)*2.-1.;
    let v=bands.waveform[i];
    let l=bands.waveform[max(i,2u)-2u];
    let h=bands.waveform[min(i+2u,255u)];
    let signal=0.5*v+0.25*(l+h);
    let fine=(v-signal)[channel];
    let note=signal[channel]+0.39*fine;
    let bow=sin(PI*u);
    let spread=0.058*nib+0.097*s.currents[2].x;
    let shape=0.157*note+0.029*nib*sin(5.*a+0.45*t);
    if family==0u {
        // Interlocking coronas. Taper the audio at the join of each loop.
        let theta=a+0.31*dir+0.23*t+0.054*nib;
        let bell=cos(6.*theta-0.67*t+dir*(0.6+0.71*s.poise.z));
        let star=sin(3.*theta+0.21*t)+0.67*sin(9.*theta+0.82*t);
        let petal=s.style.x*mix(bell,star,0.5+0.5*sin(0.33*t));
        let radius=0.49+0.067*dir+spread+0.13*petal+bow*shape;
        return turn(vec2f(radius,0.),theta+0.12*petal);
    }
    if family==1u {
        // One ear per channel. Draw from the shared spine to the tip
        // and roll the two outside edges into opposing logarithmic curls.
        let radius=(0.65+spread)*(1.-0.87*u)+bow*shape;
        let theta=u*(8.9+2.7*u)*(0.5+0.5*s.style.x)+0.42*sin(0.61*t)+0.09*nib;
        let looped=turn(vec2f(-radius,0.),-theta);
        return vec2f(dir*(0.65+looped.x),looped.y+0.15*sin(t*0.33));
    }
    // Two open strings, with the polyphonic middle lifted by the lead.
    let x=(2.*u-1.)*1.68;
    let arch=sin(2.*a-0.44*t+dir*0.81)+0.43*sin(3.*a+0.69*t);
    return vec2f(x,dir*(bow*(0.29*arch*s.style.x+0.15+spread)+shape)+0.16*s.poise.y);
}

@vertex fn wavePen(@builtin(vertex_index) vertex:u32,@builtin(instance_index) id:u32)->WaveNib {
    let family=id/8u;
    let channel=id%2u;
    let nib=f32((id/2u)%4u);
    let weight=s.waves[family];
    let dt=s.currents[0].x;
    if weight<=0.001 || dt==0. {
        return WaveNib(vec4f(-2.,-2.,0.,1.),vec3f(0.),0.,0.);
    }
    let i=vertex>>1u;
    let side=select(-1.,1.,(vertex&1u)==1u);
    let p=wavePoint(i,family,channel,nib);
    let tangent=wavePoint(min(i+1u,255u),family,channel,nib)-wavePoint(max(i,1u)-1u,family,channel,nib);
    let normal=vec2f(-tangent.y,tangent.x)*inverseSqrt(max(dot(tangent,tangent),1e-9));
    let u=f32(i)/255.;
    let level=abs(bands.waveform[i][channel]);
    let width=(0.024+0.016*level+0.007*s.kit.z)/(1.+0.17*nib);
    let uv=waveOrigin()+(p+normal*side*width)/waveScale();
    let tone=0.24*s.orbit.x+2.51*f32(channel)+0.16*nib+0.63*sin(TAU*u)+s.style.y;
    let cool=mix(vec3f(0.04,0.93,1.),vec3f(0.48,0.08,1.),0.5+0.5*sin(tone));
    let fire=mix(vec3f(1.,0.07,0.63),vec3f(1.,0.78,0.11),0.5+0.5*cos(tone));
    let tint=mix(cool,fire,smoothstep(-0.55,0.55,sin(tone+1.52)));
    let pressure=(0.47+0.72*level+0.18*s.kit.z)/(1.+0.46*nib);
    let tip=select(1.,smoothstep(0.,0.13,sin(PI*u)),family!=0u);
    let amount=1.-exp(-select(dt,0.025,dt<0.)*35.*weight*tip*pressure);
    return WaveNib(vec4f(uv*vec2f(2.,-2.)+vec2f(-1.,1.),0.,1.),tint*tint,side,amount);
}
@fragment fn waveInk(n:WaveNib)->@location(0) vec4f {
    let x=abs(n.side);
    let core=1.-smoothstep(0.,0.39,x);
    let halo=sq(1.-x);
    let alpha=n.weight*(0.71*core+0.29*halo);
    let light=n.tint*(1.1+2.1*core)+0.14*core*core;
    return vec4f(light*alpha,alpha);
}

// Mix after the scene's exposure, before the native strands. A trail may
// build up in the feedback buffer without ever setting the scene's black
// level. The music controls opacity, the picture limits the available light.
fn waveDuet(uv:vec2f,scene:vec3f)->vec3f {
    if s.waves.w<=0. {return scene;}
    let luma=dot(scene,vec3f(0.2126,0.7152,0.0722));
    let peak=max(scene.r,max(scene.g,scene.b));
    let limit=min(0.5*luma,0.15)*(1.-smoothstep(0.52,0.97,peak));

    let dye=pigment(waveSample(uv));
    let strength=max(dye.r,max(dye.g,dye.b));
    let tint=mix(dye/max(strength,0.001),scene/max(peak,0.001),0.28);
    let opacity=s.waves.w*strength/(strength+0.52);
    return scene+(1.-scene)*tint*(limit*opacity);
}

fn waveGlass(uv:vec2f)->vec3f {
    let ink=waveSample(uv);
    let l=dreamValue(ink);
    // A narrow succession of interference fringes follows the receding
    // peaks. Keep the bright primary strokes and the gaps between them.
    let phase=17.*sqrt(l)+0.73*s.orbit.x;
    let ridges=sq(0.5+0.5*cos(phase));
    let thin=vec3f(0.54)+0.46*cos(vec3f(0.,2.1,4.2)+phase*0.57);
    let film=(0.029+0.28*ridges)*thin*smoothstep(0.,0.18,l);
    return ink*(0.45+0.57*ridges+0.41*smoothstep(0.085,0.56,l))+film;
}

@fragment fn waveSolo(pixel:Pixel)->@location(0) vec4f {
    var lamp:LightWave;
    if s.hueLight.a>0. {lamp=roomWave(pixel.pos.xy/s.view.xy);}
    let origin=waveOrigin();
    let p=pixel.uv-origin;
    let uv=origin+p*(1.-0.09*s.pressure[1].w)-lamp.shift;
    let ink=waveGlass(uv);
    // A spiral lens inside the rosette repeats the aperture at half
    // scale. Outside, six flutes stretch the same notes into the dark.
    let scale=waveScale();
    let q=(uv-origin)*scale;
    let r=length(q);
    let angle=atan2(q.y,q.x+0.00001);
    let turntable=0.27*s.orbit.x+0.46*r;
    let ray=abs(fract((angle-turntable)*3./PI+0.5)-0.5)*PI/3.;
    let folded=turn(vec2f(r,0.),ray+turntable);
    let iris=waveSample(origin+turn(q,0.38+s.poise.x)*2.16/scale);
    let beads=waveSample(origin+turn(folded,-0.41)*4.78/scale);
    let vault=waveSample(origin+folded*0.54/scale);
    let pearl=max(iris.brg,beads.gbr*0.74)*s.waves.x*(1.-smoothstep(0.21,0.58,r));
    let mist=waveSample(uv-0.028*p)+waveSample(uv+0.028*p);
    let light=ink+0.12*s.style.z*mist;
    let shroud=0.61*smoothstep(0.39,1.38,r)*vault;
    let field=light+(pearl+shroud)*(1.-smoothstep(0.,0.21,dreamValue(light)));
    let art=pigment(field)*smoothstep(0.035,0.45,s.orbit.z);
    return vec4f(1.-exp(-art-lamp.glow),1.);
}
