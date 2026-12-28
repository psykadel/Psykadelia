// Ziggurat. Build the four stairs out of a chord. Every brick has a
// frequency, a course and a different distance for a sound to travel.
struct ZigguratVertex {
    @builtin(position) pos:vec4f,
    @location(0) local:vec2f,
    @location(1) @interpolate(flat) light:vec3f,
    @location(2) @interpolate(flat) edge:vec3f,
    @location(3) @interpolate(flat) shade:vec4f,
}

fn zigguratFit()->f32 {
    return min(1.,0.69*s.view.x/s.view.y);
}

fn zigguratBell(age:vec4f,level:vec4f,lag:f32)->f32 {
    let d=(age-lag)*14.;
    return min(1.23,dot(level,vec4f(1.)/(1.+d*d)));
}

@vertex fn zigguratBrick(@location(0) block:vec4i,@location(1) key:vec4u,@location(2) ao:vec2u,
                        @builtin(vertex_index) v:u32,@builtin(instance_index) index:u32)->ZigguratVertex {
    let t=s.special.y;
    let phase=s.special.z*0.49;
    let base=vec3f(block.xyz);
    let part=block.w;
    let course=f32(key.z);
    let pitch=f32(key.y)/127.;
    let depth=max(abs(base.x),abs(base.z))/19.;
    let seed=random(index+101u);
    let size=f32(key.w)*0.00487;

    let now=sampleHistory(pitch,0.);
    let detail=sampleDetail(pitch*127.,0);
    var lag=5.*course+depth*8.;
    if part==1 {lag=2.*(22.-depth*19.);}
    if part==3 {lag=5.+12.*course;}
    let then=sampleHistory(pitch,lag);
    let live=satur(1.32*now+0.33*detail.w);
    let echo=satur(1.46*then);
    let note=0.59*live+0.41*echo;
    let hit=zigguratBell(s.marks[0],s.marks[1],0.23*depth);
    let clap=zigguratBell(s.marks[2],s.marks[3],0.021*course);
    let lift=zigguratBell(s.marks[4],s.marks[5],0.019*course);

    // As a new phrase opens, the courses separate into four rafts.
    // On entry each brick arrives from its own altitude. On departure
    // the foundations fall away while the higher notes rise.
    let gather=1.-smoothstep(0.13+1.51*seed,1.81+1.77*seed,t);
    let leave=smoothstep(20.5+3.7*seed,24.2+3.7*seed,t);
    let unbound=gather+leave;
    let raft=smoothstep(4.8,10.9,t)*(1.-smoothstep(13.1,18.7,t));
    let spread=raft*(0.47+0.31*s.feeling.z+0.28*s.chord.y)+0.24*s.stereo.y;
    var p=base;
    var radius=size;
    var power=live+0.42*detail.z;
    if part==3 {
        // Deep notes pull down a cluster of pendant towers. A kick runs
        // out from the keel towards the four corners.
        p.y-=0.91*hit+(0.69+0.59*course)*live+0.11*echo;
        radius*=1.-0.032*course;
        p.x+=0.31*course*(detail.x-0.5);
        power+=0.93*hit+0.84*echo;
    } else if part==0 || part==1 {
        // Every course of a wall shares the same vertical foundation.
        // Light can sweep through the joints, but two bricks must never
        // occupy the same plane when a delayed wave catches a live one.
        if part==0 {
            p.y+=0.91*live+0.73*hit+min(course,2.)*(0.24*live+0.092*hit);
        } else {
            p.y+=0.51*live+0.47*echo+0.46*hit;
        }
        p+=vec3f(base.x,0.,base.z)*(0.037*spread+0.026*hit+0.044*detail.y);
        power+=0.43*clap+0.81*echo;
    } else if part==2 {
        p.y+=1.17*s.spectrum.z+0.12*course*(0.69*s.kit.z+0.52*s.lead.w)+0.28*note;
        radius*=1.-0.009*course;
        power+=0.57*s.diction.y+1.61*note+0.75*lift;
    } else {
        p.y+=course*(0.29*s.kit.z+1.17*live+0.31*s.glint.x)+0.26*echo;
        power+=0.67*lift+0.41*detail.z;
    }
    let tier=satur(1.13*(1.-depth));
    let rise=spread*3.17*tier;
    p.y+=rise-0.72*spread;
    let spin=0.57*spread*(tier-0.41)+0.31*unbound*(seed-0.5);
    p+=vec3f(p.x,0.,p.z)*unbound*0.23;
    p.y+=unbound*(4.+seed*20.)*select(-1.,1.,base.y>=0.);
    radius*=1.-unbound*0.58;
    let yaw=0.52+0.43*sin(t*0.228-0.57+phase)+0.073*t+0.028*s.stereo.x+spin;
    let elevation=0.24+0.151*sin(0.217*t+0.43+phase)+0.037*s.feeling.w;
    let eye=vec3f(sin(yaw)*cos(elevation),sin(elevation),cos(yaw)*cos(elevation))*132.;

    // Three quads suffice. Decide the sign for each axis in the local
    // frame so the undersides remain solid as the viewpoint descends.
    let ax=v/6u;
    let tri=v%6u;
    let local=vec2f(select(-1.,1.,tri==1u || tri>=4u),select(-1.,1.,tri==2u || tri==3u || tri==5u));
    let signFace=select(-1.,1.,eye[ax]>p[ax]);
    var normal=vec3f(0.);
    normal[ax]=signFace;
    var corner=normal;
    corner[(ax+1u)%3u]=local.x;
    corner[(ax+2u)%3u]=local.y;
    p+=radius*corner;
    let camera=turn(p.xz,yaw);
    let vertical=turn(vec2f(p.y,camera.y),elevation);
    let w=1.-vertical.y/132.;
    let zoom=zigguratFit()*(0.0374+0.0013*sin(0.38*t)+0.00074*s.feeling.w);
    let screenPos=vec2f(camera.x,vertical.x+0.86+0.23*sin(1.1*t))*zoom;
    let clip=vec4f(screenPos*vec2f(s.view.y/s.view.x,1.),0.43-vertical.y*0.009,w);

    let sun=vec3f(-0.61,0.73,0.31);
    let view=normalize(eye-base);
    let polish=pin(1.-max(0.,dot(normal,normalize(sun+view))),0.034);
    let facing=dot(normal,sun);
    let light=vec3f(0.21,0.24,0.49)+vec3f(1.51,1.44,1.38)*max(facing,0.)
        +vec3f(0.54,0.041,0.31)*max(-facing,0.);
    let warm=vec3f(1.56,0.49,0.037);
    let cool=vec3f(0.007,0.87,1.54);
    var glaze=vec3f(0.034,0.139,0.46);
    if key.x==1u {glaze=cool;}
    if key.x==2u {glaze=warm;}
    if key.x==3u {glaze=vec3f(1.57,0.87,0.23);}
    if key.x==4u {glaze=vec3f(0.009,0.67,0.64);}
    if key.x==5u {glaze=vec3f(0.073,0.017,0.17);}
    let variation=0.72+0.39*seed;
    let zodiac=u32(abs(block.x+block.z+block.y))%12u;
    let chord=s.notes[zodiac/4u][zodiac%4u];
    let north=mix(cool,vec3f(0.89,0.003,1.62),satur(0.17+0.53*detail.y+0.4*cos(phase+pitch*8.+t*0.21)));
    let resonant=mix(north,warm,satur(0.2+0.47*chord+0.46*detail.z));
    let volume=(0.32+0.67*max(facing,0.)+0.49*seed)*power;
    let rim=select(0.15,0.7,key.x==2u);
    let gild=select(0.,1.,key.x==3u);
    let molten=0.56+0.5*cos(0.97*base.y-2.1*t+1.13*echo);
    let wash=0.27+0.87*satur(0.71*live+0.89*echo);
    let sky=vec3f(0.061,0.35,0.89)*sq(1.-dot(view,normal))*(1.+0.17*chord);
    var color=glaze*light*variation*(0.7+0.54*note)+sky
        +resonant*volume*(0.06+0.19*seed)+vec3f(1.3,0.93,0.59)*rim*polish;
    color+=gild*warm*(0.76+2.26*volume);
    if part==2 {
        color+=warm*(0.43+0.62*s.lead.w)*pin(base.y-11.8,1.9)*wash;
    }
    if part==3 {
        let flow=0.2+0.8*sq(satur(0.7*molten+0.47*seed));
        color=color*0.29+north*sq(note)*flow*(0.74+0.48*hit)+vec3f(0.29,0.007,0.093)*hit;
    }
    let face=2u*ax+u32(signFace>0.);
    let mask=ao[face/4u]>>((face%4u)*8u);
    let shade=vec4f((vec4u(mask)>>vec4u(0u,2u,4u,6u))&vec4u(3u));
    let opening=satur(0.97*unbound+0.22*spread+0.18*note);
    let edge=glaze*(0.15+rim*0.37)+resonant*(0.17*note+0.21*echo+0.13*clap);
    return ZigguratVertex(clip,local,color,edge,shade*(0.235-0.23*opening)*(1.-gild*0.68));
}

@fragment fn zigguratGlaze(p:ZigguratVertex)->@location(0) vec4f {
    let side=abs(p.local);
    let rim=max(side.x,side.y);
    let brush=fwidth(p.local);
    let px=clamp(0.34*(brush.x+brush.y),0.027,0.72);
    let line=1.-smoothstep(0.,0.081+px,abs(rim-0.84));
    let bevel=0.89+0.15*(p.local.y-0.43*p.local.x)-0.43*smoothstep(0.84-px,1.+px,rim);
    let st=saturate(0.5+0.5*p.local);
    let shadow=mix(p.shade.xy,p.shade.zw,st.y);
    let pigment=(p.light*max(0.13,bevel)+p.edge*line*min(1.,0.26/px))*(1.-mix(shadow.x,shadow.y,st.x));
    return vec4f(pigment,1.);
}

// Hinges of a second city silhouetted against the lower clouds.
// Give the two depths independent parallax and different musical delays.
fn zigguratPiers(q:vec2f,t:f32,layer:f32,light:vec3f)->vec4f {
    let x=q.x*(13.+layer*9.)-t*(0.83+0.45*layer);
    let z=floor(x);
    let i=bitcast<u32>(i32(z)+i32(layer)*79);
    let seed=random(i+6717u);
    let pitch=0.017+0.22*seed;
    let sound=sampleHistory(pitch,25.*layer+3.);
    let climb=q.y+0.82-0.093*layer+0.089*sin(0.9*q.x+t*0.13);
    let top=0.033+seed*(0.34+0.057*layer)+0.21*sound;
    let a=abs(fract(x)-0.5);
    let spire=top+0.17*seed*(1.-smoothstep(0.,0.096,a));
    let width=0.17+0.29*random(i+321u);
    let alpha=0.74*smoothstep(-0.007,0.007,spire-climb)
       *(1.-smoothstep(width-0.17,width+0.021,a));
    let lantern=pin(a,0.043)*pin(climb-top-0.16*seed,0.007);
    let glint=pin(a-0.7*width,0.05)*(1.-smoothstep(0.04,0.34,abs(climb-top)));
    return vec4f(light*(2.1*lantern+0.27*glint)*(0.39+sound)*alpha,alpha);
}

@fragment fn zigguratVault(p:Pixel)->@location(0) vec4f {
    let t=s.special.y;
    let phase=0.49*s.special.z;
    let q=(p.uv-0.5)*vec2f(2.*s.view.x/s.view.y,-2.);
    let fit=zigguratFit();
    let uv=q/sqrt(fit);
    let stars=dust(q*23.+vec2f(t*0.17,0.),t)+0.53*dust(q*48.+vec2f(t*0.09,2.1),t*0.81);
    let river=vec2f(0.87*q.x-0.083*t,3.7*(q.y+0.19*q.x)+0.17*sin(5.*q.x+t*0.23));
    let haze=weaveCloud(river+phase);
    let billow=weaveCloud(river*2.7+3.6*haze+vec2f(0.,t*0.23));
    let dusk=0.5+0.5*cos(phase+0.13*t);
    let underneath=smoothstep(-0.68,0.16,-q.y);
    let aurora=mix(vec3f(0.71,0.029,0.098),vec3f(0.42,0.017,0.31),dusk);
    let sapphire=vec3f(0.025,0.056,0.33);
    var sky=mix(vec3f(0.017,0.006,0.071),vec3f(0.014,0.021,0.106),underneath);
    let glow=pin(q.y+0.142*q.x+0.57*(haze-0.5),0.31);
    sky+=(sapphire*(0.4+0.6*haze)+aurora*(0.36+0.32*s.chord.y))
        *(0.19+1.69*sq(billow))*glow;
    sky+=mix(aurora,sapphire,billow)*0.81*sq(haze)*(0.31+billow);
    sky+=stars*vec3f(1.,0.78,0.68)*(0.71+1.1*s.rhythm2.y);

    // A dark sun in a moving corona, with the upper octaves arranged
    // around its limb and the last few notes travelling outwards.
    let r=uv-vec2f(0.,0.31+0.037*sin(0.47*t));
    let radial=length(r);
    let angle=atan2(r.x,r.y)/TAU;
    let limb=0.523+0.024*s.lead.w+0.019*s.spectrum.z;
    let d=radial-limb;
    let band=0.987-0.31*abs(angle*2.);
    let voice=sampleHistory(band,0.);
    let corona=sampleHistory(band,clamp(d*193.,0.,127.));
    let sun=mix(vec3f(1.36,0.77,0.16),vec3f(2.2,0.29,0.026),dusk);
    let flare=0.16+sq(haze+0.21*billow)+0.64*voice;
    let flame=0.45+0.94*billow+1.6*corona;
    let limbLight=sun*pin(d,0.141)*flare*flame;
    let px=2./(s.view.y*sqrt(fit));
    sky+=limbLight*0.71;
    sky=mix(vec3f(0.046,0.018,0.12)+0.18*billow*aurora+0.21*stars+0.34*limbLight,sky,smoothstep(-px,px,d));
    sky+=sun*(0.52+flare)*(0.87*pin(d,0.016)+3.7*pin(d,max(px,0.0057)));
    let ticks=abs(fract(192.*angle+t*0.22)-0.5);
    let ray=0.043+0.067*voice+0.079*corona;
    sky+=sun*stroke(d-0.046,0.0013,px)*0.71;
    sky+=sun*stroke(d-0.12,0.001,px)*0.27;
    let fine=smoothstep(0.0014,0.009,px);
    let rayInk=mix(1.-smoothstep(0.06,0.21+0.16*fine,ticks),0.31,fine*fine);
    sky+=sun*rayInk*stroke(d-0.065,ray*0.43,0.004+px)*0.33;
    let riverX=q.x+0.29*sq(q.y+0.1)+0.069*cos(t*0.31)+0.043*(haze-0.5);
    let veil=noise2(vec2f(riverX*14.,0.3*t));
    let sweep=0.21*sin(riverX*3.8+t*0.4)+0.31*haze;
    let pitch=0.07+0.87*(1.-abs(2.*fract(0.39*riverX)-1.));
    let level=sampleHistory(pitch,39.*abs(q.y-0.1));
    let beam=vec3f(0.01,0.28,0.8)*pow(veil,3.)+vec3f(0.41,0.019,0.76)*sq(1.-veil);
    let cloth=smoothstep(0.24,0.97,abs(uv.x)+0.33*abs(uv.y));
    sky+=cloth*beam*pin(q.y-sweep-0.19,0.2+0.2*level)*(0.36+level)*billow;
    sky+=cloth*aurora*(0.57+0.59*s.rhythm.x)*pin(q.y+0.38+0.23*(haze-0.5),0.117)*(0.56+0.64*billow);
    let city=zigguratPiers(q,t,1.,sun);
    let dark=zigguratPiers(q,t,0.,sun.zyx);
    sky=mix(sky,vec3f(0.063,0.021,0.142),city.w)+city.rgb;
    sky=mix(sky,vec3f(0.031,0.017,0.093),dark.w)+dark.rgb;
    sky+=vec3f(0.29,0.071,0.62)*pin(q.y+0.77+0.09*(billow-0.5),0.11)*sq(haze);
    let edge=dot(q,q);
    return vec4f(sky/(1.+0.32*edge),1.);
}
