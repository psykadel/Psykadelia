// The red-headed crane, looking down past one wing to a flooded plain.
// The wrist leads the primaries into a downstroke. The far wing shortens
// first in a bank; the neck stays outstretched while the body rolls.
struct SarusPose { tilt:f32, lift:f32, beat:f32, roll:f32, side:f32 }
fn sarusPose()->SarusPose {
    let t=s.orbit.x;
    let beat=TAU*fract(s.wheel.y/4.)+0.43*sin(t*0.49);
    let bank=0.13*sin(0.37*t)+0.047*s.poise.x;
    let side=select(1.,-1.,u32(edition(142.))%2u==1u);
    let climb=0.43*(1.-smoothstep(0.73,1.37,s.view.x/s.view.y));
    return SarusPose(0.29+bank+climb,0.057*sin(beat)+0.063*s.poise.y,beat,bank,side);
}
fn sarusWing(u:f32,side:f32,f:SarusPose)->vec3f {
    let flex=cos(f.beat-1.43*u);
    let reach=0.747+0.111*flex+0.061*s.poise.z+0.77*f.roll*side;
    let height=u*reach;
    let wrist=0.164+0.137*sin(PI*u)+0.07*sin(f.beat-u*2.7);
    let leading=wrist-0.53*sq(sq(u));
    let width=(0.43+0.147*sin(PI*u))*(1.-pow(u,7.));
    return vec3f(leading-width,leading,height);
}
fn sarusFold(x:f32,z:f32,note:f32)->Fold {
    let f=sarusPose();
    let u=abs(x);
    let w=sarusWing(u,sign(x),f);
    let v=w.x-0.57*note-z*(0.47+0.27*cos(5.*x-f.beat));
    let pos=vec2f(v,sign(x)*w.z*(1.+0.29*z)+0.17*x*note);
    let p=turn(pos,f.tilt)+vec2f(0.,f.lift);
    return Fold(p*vec2f(f.side,1.),0.58-0.24*z,3.*x+1.71*z);
}
fn sarusSun()->vec2f {
    return vec2f(0.58+0.13*cos(0.21*s.orbit.x),0.21+0.07*s.melody.x);
}
fn sarusOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=u*TAU;
    let r=0.392+0.14*k+0.17*note+scatter;
    return (sarusSun()+r*vec2f(cos(a),sin(a)))*vec2f(sarusPose().side,1.);
}

fn sarusMarsh(p:vec2f,t:f32)->vec3f {
    let sun=p-sarusSun();
    let r=length(sun);
    let wind=vec2f(p.x+0.16*t,p.y+0.069*sin(2.61*p.x+0.39*t));
    let haze=weaveCloud(wind*vec2f(1.47,7.));
    let stratus=weaveCloud(wind*vec2f(3.71,21.)+haze*2.7);
    let red=vec3f(1.37,0.054,0.039);
    let saffron=vec3f(1.61,0.61,0.19);
    let ink=vec3f(0.047,0.019,0.14);
    let ruby=vec3f(0.41,0.037,0.19);
    let disc=1.-smoothstep(0.381,0.389,r);
    let light=0.13+0.61*pin(r-0.27,0.53);
    let cloud=pin(haze-0.57,0.073)*stratus;
    var c=mix(ink,ruby,sq(haze))+red*(0.13+0.61*cloud)*light;
    c=mix(c,mix(red,saffron,satur(0.47+sun.y)),disc*(0.79+0.19*haze));
    c+=saffron*pin(r-0.386,0.013)*0.59;
    // Successive banks of mist slide at different speeds.
    for(var i=0;i<3;i++) {
        let n=f32(i);
        let u=p.x+0.093*t*(1.+n)+8.3*n;
        let ridge=0.24*weaveCloud(vec2f(1.73*u,n+0.37))+0.081*noise2(vec2f(9.*u,2.71));
        let d=p.y+0.39+0.17*n-ridge;
        let bank=mix(ink,ruby,0.38*stratus+0.19-0.14*n);
        let rim=saffron*(0.12+0.27*sq(stratus))*pin(d,0.007);
        c=mix(bank,c,smoothstep(-0.009,0.011,d))+rim+red*0.11*pin(d,0.037);
    }
    return c+saffron*dust(wind*17.,t)*(0.51+s.kit.z);
}

fn sarusFeathers(p:vec2f,f:SarusPose,under:vec3f)->vec3f {
    // Invert the span with two short corrections. The airfoil is broader
    // at the wrist; the last flight feathers separate on the upstroke.
    let side=sign(p.y);
    var u=satur(abs(p.y)/0.81);
    for(var i=0;i<2;i++) {
        let dy=abs(p.y)-sarusWing(u,side,f).z;
        u=satur(u+1.07*dy);
    }
    let w=sarusWing(u,side,f);
    let span=sarusWing(1.,side,f).z;
    let v=(w.y-p.x)/max(0.03,w.y-w.x);
    let tip=smoothstep(0.49,0.93,u);
    let quill=17.*u-1.97*tip*v-0.61*v;
    let slit=abs(fract(quill)-0.5);
    let fringe=0.57*sq(sq(2.*slit))*(0.079+0.41*tip);
    let d=max(max(p.x-w.y,w.x-p.x+fringe),abs(p.y)-span);
    if d>0.076 {return under;}
    let night=vec3f(0.019,0.014,0.071);
    let silk=vec3f(1.19,1.21,0.97);
    let pearl=vec3f(0.29,0.68,0.87);
    let rachis=pin(slit,0.031);
    let line=pin(slit-0.47,0.061);
    let comb=0.5+0.5*cos(97.*v-17.*slit);
    let shade=0.31+0.47*(1.-slit)+0.16*comb+0.28*rachis;
    let cover=fract(4.1*v+0.89*sq(2.*slit));
    let barbs=0.49+0.43*cover+0.13*comb;
    let plumage=mix(silk,pearl,satur(0.47+0.61*sin(7.31*u+3.71*v)));
    let primaries=night+pearl*(0.079*shade+0.26*rachis+0.27*line);
    let border=v-0.73+0.47*tip+0.09*sq(2.*slit);
    let color=mix(plumage*shade*barbs,primaries,smoothstep(-0.057,0.017,border));
    let note=height(u*127.,0);
    let flash=front(2u,vec4f(0.67*u),0.19,0.47,0.57*side);
    let edge=silk*(0.17+note+flash)*(0.41*pin(d,0.004)+0.31*pin(border,0.024));
    return mix(color,under,smoothstep(-0.004,0.003,d))+edge;
}

@fragment fn sarus(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,137u);
    if q.gain<=0. {return vec4f(0.);}
    let f=sarusPose();
    let sky=q.p*vec2f(f.side,1.);
    let t=s.orbit.x;
    let p=turn(sky-vec2f(0.,f.lift),-f.tilt);
    var c=sarusMarsh(sky,t);
    let gold=vec3f(1.71,0.83,0.33);
    let silver=vec3f(1.23,1.21,1.04);
    let black=vec3f(0.017,0.009,0.049);
    let red=vec3f(1.49,0.037,0.019);
    for(var i=0;i<2;i++) {
        let side=2.*f32(i)-1.;
        let foot=vec2f(-1.11-0.043*side,0.053*side+0.057*sin(f.beat-1.73));
        let knee=vec2f(-0.69,0.039*side+0.041*sin(f.beat-1.19));
        let shin=taperedStroke(p,vec2f(-0.19,0.047*side),knee,0.024,0.009);
        let toe=min(taperedStroke(p,foot,foot-vec2f(0.117,0.029*side),0.012,0.002),
                    taperedStroke(p,foot,foot-vec2f(0.086,-0.016*side),0.009,0.002));
        let leg=min(toe,min(shin,taperedStroke(p,knee,foot,0.011,0.006)));
        c=mix(black,c,smoothstep(-0.002,0.003,leg))+gold*0.34*pin(leg,0.002);
    }
    c=sarusFeathers(p,f,c);
    let glide=0.041*cos(f.beat-0.41)+0.071*s.melody.y;
    let head=vec2f(0.89,glide);
    let bill=taperedStroke(p,head,head+vec2f(0.31,0.009),0.029,0.001);
    c=mix(black,c,smoothstep(-0.003,0.003,bill))+gold*0.57*pin(bill,0.003);
    let curve=smoothstep(0.17,0.92,p.x);
    let y=p.y-glide*curve-0.037*sin(TAU*curve);
    let neck=taperedStroke(vec2f(p.x,y),vec2f(0.13,0.),vec2f(0.89,0.),0.061,0.031);
    let crest=oval(p-head,vec2f(0.089,0.049));
    let breast=oval(p-vec2f(0.017,0.),vec2f(0.287,0.107));
    let tail=taperedStroke(p,vec2f(-0.103,0.),vec2f(-0.49,0.),0.091,0.029);
    let torso=roundJoin(breast,tail,0.037);
    let body=roundJoin(roundJoin(crest,neck,0.049),torso,0.071);
    let mantle=mix(silver,vec3f(0.11,0.19,0.37),smoothstep(-0.17,0.14,p.y));
    let stripes=0.61+0.13*cos(93.*p.x+71.*abs(y))+0.09*sin(219.*y);
    let bodyInk=mix(black,mantle*stripes,smoothstep(-0.47,-0.24,p.x+0.017*sin(209.*y)));
    let bib=mix(black,red,smoothstep(0.696,0.73,p.x));
    let ruby=mix(bodyInk,bib,smoothstep(0.59,0.63,p.x));
    c=mix(ruby,c,smoothstep(-0.003,0.003,body))+silver*0.43*pin(body,0.003);
    let eye=length(p-head-vec2f(0.031,-0.011));
    c=mix(black,c,smoothstep(0.011,0.019,eye))+gold*pin(eye-0.017,0.003);
    return expose(q,c);
}
