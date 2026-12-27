// Inspired by the Thirteen Towers of Chankillo, in Peru's Casma
// Valley. From the western observing point, the rising sun marks
// the year against gaps in a north-south ridge of stone buildings.
fn casmaRidge(x:f32)->f32 {
    let u=x+0.217;
    return 0.109-0.19*u*u+0.031*sin(5.71*x)-0.047*x;
}
fn chankilloFold(x:f32,z:f32,note:f32)->Fold {
    let p=x*(1.61+0.53*z);
    let y=-0.591-0.53*z+0.191*note;
    let dune=0.11*cos(3.71*p+1.37*z+0.17*s.orbit.x);
    return Fold(vec2f(p,y+dune),0.47-0.17*z,3.73*x+4.37*z);
}
fn chankilloOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let x=u*2.-1.;
    let y=-0.57+0.11*cos(5.97*x+0.17*s.orbit.x);
    return vec2f(1.61*x,y+0.13*k+0.17*note+scatter);
}

fn casmaTrails(v:vec2f,t:f32,aa:f32)->f32 {
    // Star trails. Give each band its own exposure time. Choose an
    // integer number of fields on the circumference to close the sky.
    let p=v-vec2f(-0.591,1.171);
    let r=length(p);
    let band=floor(69.*r);
    let seed=seedAt(vec2f(band,17.7));
    let a=atan2(p.y,p.x);
    let h=fract(69.*r)-0.21-0.57*seed;
    let streak=fract((a+0.051*t)*9./TAU+17.31*seed);
    let age=streak/(0.061+0.231*seed);
    let core=pin(h/69.,0.0017+0.39*aa);
    let trail=smoothstep(0.,0.041,age)*sq(satur(1.-age));
    return smoothstep(0.53,0.83,seed)*core*trail;
}

fn casmaClouds(v:vec2f,t:f32)->f32 {
    let p=v*vec2f(1.17,6.71);
    let drift=weaveCloud(p-vec2f(0.071*t,0.));
    return weaveCloud(2.79*p+1.31*drift-0.17*t);
}

@fragment fn chankillo(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,223u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let aa=fieldPixel();
    let p=q.p;
    let season=0.193*t+1.391*edition(228.);
    let blue=vec3f(0.013,0.13,0.391);
    let ink=vec3f(0.006,0.003,0.019);
    let purple=vec3f(0.131,0.021,0.213);
    let jade=vec3f(0.031,0.71,0.91);
    let rust=vec3f(0.69,0.097,0.019);
    let gold=vec3f(1.91,0.571,0.079);
    let white=vec3f(1.91,1.57,0.971);
    let pan=tanh(1.17*p.x);
    let sub=s.rhythm.x;
    let level=height(127.*(0.5+0.47*pan),0);
    let kick=front(0u,vec4f(0.39*abs(p.x)),0.31,0.47,pan);
    let clap=front(2u,vec4f(0.41*abs(p.y)),0.29,0.43,pan);
    let hat=front(4u,vec4f(0.37*abs(p.x-p.y)),0.271,0.39,pan);
    let x=1.241*sin(season);
    let y=casmaRidge(x)+0.123+0.147*cos(0.637*t)+0.051*s.lead.z;
    let disc=p-vec2f(x,y);
    let r=length(disc);
    let theta=atan2(disc.y,disc.x);
    let radius=0.229+0.027*sub;
    let mist=casmaClouds(p,t);
    let corona=weaveCloud(11.*disc+0.071*t);
    let pulse=sin(37.*theta+0.37*t+5.17*corona);
    let rays=sq(satur(pulse))*(0.51+0.49*sin(17.*theta-0.91*t));
    let aridity=0.17*s.chord.x;
    let dawn=exp(-1.73*abs(p.y+0.17));
    let sky=mix(blue,ink,smoothstep(0.09,1.57,p.y));
    var c=sky+purple*mist*(0.93+aridity)+rust*dawn*(0.43+mist);
    c+=jade*casmaTrails(p,t,aa)*(0.53+0.87*hat+0.49*level);
    c+=white*dust(p*31.71,t)*(0.37+0.41*hat);
    let glare=0.53+0.17*clap+0.39*kick;
    let halo=pin(r-radius,0.19+0.13*corona);
    c+=gold*glare*halo*(0.39+0.41*corona+0.57*rays);
    let fire=mix(gold,white,0.29+0.29*corona+0.27*s.lead.z);
    let discLight=fire*(0.71+0.47*corona+0.27*sub);
    c=mix(discLight,c,smoothstep(-aa,aa,r-radius));
    c+=white*pin(r-radius,0.011)*(0.71+0.41*clap);
    c+=gold*pin(r-1.39*radius,0.004)*(0.19+0.33*s.lead.z);
    c=mix(c,purple+mist*gold*0.29,0.69*smoothstep(0.53,0.89,mist));
    // The foothills are several depths behind the calendar.
    for (var i=0;i<3;i++) {
        let z=f32(i);
        let lane=0.391*sin(0.081*t)+0.49*z;
        let at=vec2f(1.71*p.x+lane,7.31*z);
        let broken=weaveCloud(at)+0.13*noise2(at*19.19);
        let elevation=0.391*broken+0.11*abs(p.x)-0.23-0.11*z;
        let dustLight=0.17+0.79*pin(p.x-x,0.49);
        let wall=purple*(1.-0.29*z)+rust*sq(broken)*dustLight;
        c=mix(wall,c,smoothstep(-aa,aa,p.y-elevation));
    }
    let cam=vec2f(0.071*sin(0.131*t),0.043*cos(0.17*t));
    let v=p+cam;
    let bed=casmaRidge(v.x);
    let space=0.189;
    let tower=clamp(round(v.x/space),-6.,6.);
    let anchor=tower*space;
    let unit=seedAt(vec2f(tower,1.71));
    let f=(tower+6.)/12.;
    let music=height(127.*f,0);
    let grain=weaveCloud(v*vec2f(19.3,53.79));
    let w=0.061+0.011*unit;
    let top=casmaRidge(anchor)+0.077+0.057*unit;
    let side=v.x-anchor;
    let slope=abs(side)-w+0.047*(v.y-top);
    let step=0.013*floor((top-v.y)/0.013);
    let tread=max(0.,step)*0.21;
    let chip=0.0071*(grain-0.5);
    let stairs=max(slope-min(0.017,tread),v.y-top)+chip;
    let face=v.y-bed-0.029*(grain-0.5);
    let outline=min(face,stairs);
    let glow=pin(v.x-x,0.317);
    let width=satur(0.5+0.49*side/w);
    let gap=pin(abs(side)-0.47*space,0.019);
    let solar=0.37+0.71*glow;
    let key=satur((x-anchor)*side*19.);
    let stone=noise2(vec2f(floor(width*11.+0.37*step),floor((top-v.y)*117.)));
    let texture=0.19+1.47*stone;
    let edge=pin(slope,0.011)*key;
    let terrace=pin(fract((top-v.y)/0.013)-0.47,0.17);
    let masonry=rust*texture*(0.071+0.51*key)*grain;
    let lintel=gold*(edge+0.19*terrace*key);
    let brick=masonry+lintel;
    let row=0.47*pin(v.y-top,0.009)+0.19*pin(stairs,0.005);
    let gate=ink+brick*(0.37+0.67*solar)*smoothstep(-0.031,0.051,face);
    let apron=abs(side)-(top-v.y)*0.091;
    let rocks=weaveCloud(v*vec2f(27.,3.71)+0.53*grain);
    let shade=smoothstep(w-0.021,w+0.039,apron-0.057*(rocks-0.5));
    let foot=(0.11+0.89*shade)*(0.31+0.69*grain)*smoothstep(-0.531,-0.031,face);
    let rock=ink+purple*0.73*grain*rocks+rust*foot*(0.39+0.47*glow);
    let crown=gold*(0.51+0.61*music+0.57*clap)*row;
    let earth=mix(rock,gate+crown,smoothstep(-0.029,0.019,face-0.047*(rocks-0.5)));
    c=mix(earth,c,smoothstep(-aa,aa,outline));
    let line=white*pin(outline,0.0047)*(0.091+0.271*glow+0.137*level);
    let slit=pin(face-0.057,0.13);
    let shaft=gap*slit*smoothstep(-0.19,0.017,face);
    c+=line+gold*shaft*(0.047+glow)*(0.79+0.53*kick);
    // Trails left by the day. The nearest ridges move independently.
    for (var i=0;i<3;i++) {
        let h=f32(i);
        let d=v.x+0.231*cos(0.317*t)+0.031*h*t;
        let rockFace=weaveCloud(vec2f(d*2.713,h*7.71))+0.041*noise2(vec2f(d*63.7,19.*h));
        let ledge=-0.49-h*0.23+0.37*rockFace+0.17*cos(d*2.31-3.17*h);
        let rise=p.y-ledge;
        let dark=ink+blue*sq(0.53-0.17*h)*rockFace+purple*0.13;
        let sand=weaveCloud(p*vec2f(7.71,53.19)+rockFace+cam.x);
        let seam=pin(rise+0.029-0.037*sand,0.021);
        let gleam=pin(sand-0.71,0.071)*(0.19+0.51*clap);
        let flint=rust*sq(sand)*(0.317-0.11*h)+gold*seam*gleam+rust*pin(rise,0.037)*0.27;
        c=mix(dark+flint,c,smoothstep(-aa,aa,rise));
    }
    return expose(q,c);
}
