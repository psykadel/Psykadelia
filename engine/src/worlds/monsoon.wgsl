// Rain on a night train window. The lights outside slip past in soft
// planes. Each drop focuses a small, inverted view of that same street;
// thin wakes linger above the larger drops and collect pinpricks of light.
fn monsoonPan()->f32 {
    return 0.19*sin(s.orbit.x*0.21+edition(147.)*2.41)+0.11*s.poise.x;
}
fn monsoonTrack(x:f32)->f32 {
    return 0.19*sin(3.1*x+0.71*s.orbit.x)+0.11*cos(4.71*x-0.37*s.orbit.x)+0.073*s.poise.y;
}
fn monsoonFold(x:f32,z:f32,note:f32)->Fold {
    let u=x*1.71+0.41*z;
    let y=monsoonTrack(u)+0.67*note-0.71*z;
    return Fold(turn(vec2f(u,y),monsoonPan()),0.67-0.31*z,3.1*x+2.3*z);
}
fn monsoonOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    let x=1.73*cos(a);
    let y=monsoonTrack(x)+(0.13+0.31*k+0.17*note)*sin(a)+scatter;
    return turn(vec2f(x,y),monsoonPan());
}

// Columns have different terminal velocities. Slow beads flatten while
// they cling to the pane, then stretch as they start travelling again.
fn monsoonRain(p:vec2f,t:f32,scale:f32)->vec4f {
    let uv=p*vec2f(1.,0.31)*scale;
    let col=floor(uv.x);
    let seed=seedAt(vec2f(col,29.17));
    let phase=t*(0.37+0.43*seed)+51.*seed;
    let drift=phase+0.87*sin(phase);
    let tick=uv.y+drift;
    let jitter=0.11*sin(4.71*uv.y+seed*41.)+0.037*sin(13.7*uv.y);
    let x=fract(uv.x)-0.5+0.19*(seed-0.5)+jitter;
    let y=(fract(tick)-0.5)/0.31;
    let size=0.089+0.16*seed;
    let stretch=1.31+0.51*cos(phase);
    let v=vec2f(x,y/stretch)/size;
    let r=length(v)+0.13*v.y;
    let aa=fieldPixel()*scale/size;
    let drop=1.-smoothstep(0.81-aa,1.03+0.23*aa,r);
    let spec=pin(length(v-vec2f(-0.37,0.43)),0.147+0.17*aa);
    let gloss=pin(r-0.81,0.093+0.21*aa)*satur(0.43-0.51*v.y);
    let trail=pin(x,size*0.43)*smoothstep(0.11,0.47,y)*(1.-smoothstep(0.47,1.51,y));
    let pearl=pin(fract(11.*uv.y+0.19*seed)-0.5,0.13);
    // Keep the refracted footprint proportional to the drop. A tiny
    // bead must not sweep an entire street across a single pixel.
    let local=1.-smoothstep(0.39,0.49,abs(fract(uv.x)-0.5));
    let shine=(spec+0.41*gloss+trail*(0.061+0.41*pearl))/(1.+1.71*aa);
    return vec4f(v*(size/scale),drop*local,shine*local);
}

fn monsoonLights(p:vec2f,t:f32,scale:f32,focus:f32)->vec3f {
    let uv=vec2f(p.x+0.73*t/scale,p.y)*scale;
    let cell=floor(uv);
    let key=seedAt(cell+vec2f(7.13,3.7)*scale);
    let offset=0.37*(fract(vec2f(93.7,41.3)*key)-0.5);
    let d=length(fract(uv)-0.5-offset);
    let radius=(0.13+0.147*key)*(1.-0.53*focus);
    let blur=0.11-0.043*focus;
    let light=1.-smoothstep(radius-blur,radius+blur,d);
    let rim=pin(d-radius,0.051);
    let blue=vec3f(0.019,0.47,1.49);
    let red=vec3f(1.57,0.019,0.31);
    let amber=vec3f(1.71,0.67,0.17);
    let color=mix(mix(blue,red,smoothstep(0.31,0.61,key)),amber,smoothstep(0.73,0.91,key));
    let power=0.11+0.61*sq(fract(57.1*key));
    let gate=1.-smoothstep(0.37,0.49,max(abs(fract(uv.x)-0.5),abs(fract(uv.y)-0.5)));
    return color*(light+0.47*rim)*gate*power*(0.57+focus);
}

fn monsoonStreet(v:vec2f,t:f32,glass:f32,focus:f32)->vec3f {
    let y=v.y-monsoonTrack(v.x);
    let street=vec2f(v.x,y);
    let distant=monsoonLights(street+0.31,t,7.31,focus);
    let mid=monsoonLights(street+0.17,t,3.91,focus);
    let close=monsoonLights(street+0.51,t,1.79,focus);
    let tint=vec3f(0.041,0.091,0.39);
    let blue=vec3f(0.079,0.79,1.47);
    let pink=vec3f(1.67,0.079,0.39);
    let mixLight=mix(blue,pink,0.5+0.49*cos(2.3*v.x+0.81*t));
    let heat=height(127.*satur(0.57*abs(v.x)),0);
    let wake=front(2u,vec4f(0.41*abs(v.x)),0.27,0.47,0.41*v.x);
    let exposure=pin(y,0.43)*(0.67+0.41*heat+0.21*wake);
    let neon=mixLight*(0.37*pin(y,0.079)+0.11*pin(y-0.31,0.053));
    let mist=weaveCloud(street*vec2f(1.73,3.71)+0.13*t);
    var c=tint*sq(mist)+neon+mixLight*sq(glass)*exposure*0.39;
    c+=(distant+mid+close)*(0.23+exposure)*(0.79+focus);
    return c;
}

@fragment fn monsoon(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,142u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=turn(q.p,-monsoonPan());
    let rain=monsoonRain(p,t*0.63,3.71);
    let spray=monsoonRain(p+3.71,t*0.27,11.3);

    let glass=weaveCloud(p*vec2f(39.,4.)+vec2f(0.,0.79*t));
    let v=p+vec2f(0.047,0.013)*(glass-0.5);
    var c=monsoonStreet(v,t,glass,0.);
    // Blend focused and unfocused light at the boundary, not the
    // coordinates of the two images. Otherwise thin rings crawl.
    if rain.z+spray.z>0. {
        let refractBy=select(spray.xy,rain.xy,rain.z>=spray.z);
        let lens=monsoonStreet(v-2.37*refractBy,t,glass,0.79);
        c=mix(c,lens,max(rain.z,spray.z));
    }
    let blue=vec3f(0.079,0.79,1.47);
    let pink=vec3f(1.67,0.079,0.39);
    let mixLight=mix(blue,pink,0.5+0.49*cos(2.3*v.x+0.81*t));
    let high=front(4u,abs(s.glint-vec4f(0.59*abs(p.x))),0.21,0.27,0.41*p.x);
    let exposure=pin(v.y-monsoonTrack(v.x),0.43);
    let light=rain.w+0.53*spray.w;
    c+=mixLight*light*(0.37+exposure+high);
    c+=vec3f(1.47,1.17,0.89)*sq(light)*(1.+s.kit.z);
    c+=blue*dust(p*21.+vec2f(0.,2.3*t),t)*(0.37+high);
    return expose(q,c);
}
