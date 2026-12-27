fn talbotSkew()->f32 {
    let swap=select(0.,PI*0.5,(u32(edition(221.))%2u)==1u);
    return swap+0.213*sin(0.271*s.orbit.x)+0.071*s.pose.x;
}
fn talbotFold(x:f32,z:f32,note:f32)->Fold {
    let v=0.51+0.59*z+0.39*note+0.057*cos(TAU*x*4.);
    return Fold(turn(vec2f(1.91*x,-v),talbotSkew()),0.53-0.27*z,2.79*x+1.71*z);
}
fn talbotOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let x=2.*u-1.;
    let h=0.717+0.17*k+0.31*note+scatter;
    return turn(vec2f(1.93*x,h),talbotSkew());
}

fn talbotProduct(a:vec2f,b:vec2f)->vec2f {
    return vec2f(a.x*b.x-a.y*b.y,a.x*b.y+a.y*b.x);
}
fn talbotUnit(a:f32)->vec2f {
    return vec2f(cos(a),sin(a));
}
struct TalbotWave { field:vec2f, slope:vec2f }

// Fresnel diffraction of a periodic grating. x counts slit spacings
// and z counts Talbot lengths (2 d² / wavelength). Order m advances
// by m² turns per image. Consecutive phase steps differ by two turns
// per image, so only the initial angles need trigonometric functions.
fn talbotCarpet(x:f32,z:f32,fall:f32,spread:vec2f)->TalbotWave {
    let cell=talbotUnit(TAU*x);
    let first=talbotUnit(-TAU*z);
    let second=talbotProduct(first,first);
    var ratio=talbotProduct(first,second);
    var shift=first;
    var slit=cell;
    var sum=vec2f(1.,0.);
    var dx=vec2f(0.);
    var dz=vec2f(0.);
    for(var i=1;i<=12;i++) {
        let m=f32(i);
        let power=m*m;
        let pitch=s.notes[u32(i-1)/4u][u32(i-1)%4u];
        // Suppress orders which wind by more than half a turn within
        // the footprint of one pixel. The low orders remain in focus.
        let width=m*spread.x+power*spread.y;
        let transmission=(1.73+0.89*pitch)*exp(-fall*power-1.79*width*width);
        let beam=shift*transmission;
        let pair=slit.x*beam;
        sum+=pair;
        dx-=m*slit.y*beam;
        dz+=power*vec2f(pair.y,-pair.x);
        slit=talbotProduct(slit,cell);
        shift=talbotProduct(shift,ratio);
        ratio=talbotProduct(ratio,second);
    }
    let slope=vec2f(dot(sum,dx),dot(sum,dz));
    return TalbotWave(sum,slope);
}

@fragment fn talbot(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,216u);
    if q.gain<=0. {return vec4f(0.);}
    let p=turn(q.p,-talbotSkew());
    let t=s.orbit.x;
    let pan=tanh(p.x);
    let level=height(127.*(0.5+0.47*pan),0);
    let kick=front(0u,vec4f(0.49*abs(p.y)),0.31,0.41,pan);
    let snare=front(2u,vec4f(0.51*abs(p.x)),0.31,0.39,pan);
    let hat=front(4u,vec4f(0.31*abs(0.51-p.y)),0.29,0.31,pan);
    let wave=sin(p.x*3.71-0.47*t);
    let bow=cos(2.71*p.y-0.37*t+0.57*s.chord.x);
    let zoom=1.31+0.211*sin(0.17*t)+0.11*s.pose.y;
    let focus=0.291+0.017*s.gesture.z;
    var x=zoom*p.x+0.211*bow-0.079*t;
    var z=focus*p.y+0.039*wave+0.029*cos(0.37*t)+0.021*t;
    let width=fieldPixel();
    var footprint=width*vec2f(zoom+0.39,focus+0.11);
    let radius=length(p);
    let polar=u32(edition(221.))%3u==0u;
    if polar {
        let angle=atan2(p.y,p.x);
        x=angle*(9./TAU)+0.27*wave-0.19*t;
        z=focus*radius+0.029*bow+0.021*t;
        footprint.x=width*9./(TAU*max(0.001,radius));
    }
    let pitch=0.037-0.013*satur(s.view.w+0.39*level);
    let field=talbotCarpet(x,z,pitch,footprint);
    let intensity=dot(field.field,field.field);
    let magnitude=sqrt(intensity+0.0001);
    let phase=field.field/magnitude;
    let slope=field.slope;
    let normal=normalize(vec3f(0.113*slope.x,0.023*slope.y,1.71+0.031*intensity));
    let shine=pin(1.-dot(normal,vec3f(-0.691,0.53,0.491)),0.13);
    let spacing=pin(magnitude-3.31,0.47);
    let bright=1.-exp(-0.021*intensity);
    let stress=0.17+0.31*s.rhythm.x+0.31*level;
    let power=0.631+0.27*level+0.49*kick+0.31*snare;
    let dusk=vec3f(0.003,0.007,0.033);
    let blue=vec3f(0.041,0.119,0.731);
    let green=vec3f(0.039,1.13,0.931);
    let flare=vec3f(1.67,0.057,0.231);
    let gold=vec3f(1.71,0.791,0.119);
    let pearl=vec3f(1.57,1.41,1.19);
    let silk=mix(blue,green,0.5+0.5*phase.x);
    let honey=mix(flare,gold,0.5+0.5*phase.y);
    let spectrum=0.5+0.5*cos(1.71*p.x+0.47*t+0.51*wave);
    let veil=sq(0.37+0.63*abs(cos(1.71*p.x-2.71*p.y+0.39*t)));
    let tint=smoothstep(-0.53,0.69,phase.y+0.211*bow+1.19*spectrum-0.57);
    let light=mix(silk,honey,tint);
    let thread=spacing*stress+0.71*shine*(0.37+hat);
    var c=dusk+light*bright*power;
    c+=pearl*(0.23*thread+sq(bright)*stress*0.37)+silk*0.019*sq(phase.x);
    c+=gold*pin(phase.y-0.113,0.071)*bright*(0.41+0.39*hat);
    let floor=0.137+0.907*veil;
    let aperture=1.-0.43*pin(p.y+0.371,0.397);
    c*=floor*aperture;
    c+=light*sq(bright)*0.391;
    if polar {c+=pearl*pin(radius,0.053);}
    return expose(q,c);
}
