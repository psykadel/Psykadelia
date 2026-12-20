// The fingers close on the return stroke, out of phase with the
// shoulder. The ankle and inner edge of the membrane stay together.
fn chiropteraBeat()->f32{
    return TAU*fract(0.5*s.wheel.x)+0.271*sin(0.531*s.orbit.x);
}
fn chiropteraHunt()->vec2f{
    let angle=0.371*s.orbit.x+1.731*edition(117.);
    return vec2f(0.217*sin(angle)+0.071*s.poise.x,
        0.093+0.117*cos(1.53*angle)-0.073*sin(chiropteraBeat())+0.043*s.poise.y);
}
fn batFlight(input:Joint,key:vec3u)->Joint{
    var j=input;
    let t=s.orbit.x;
    let ed=edition(117.)*1.31;
    let span=abs(j.p.x);
    let beat=chiropteraBeat();
    if key.x==1u {
        let side=select(-1.,1.,key.y>0u);
        let power=0.449+0.551*satur(0.71*s.tone.y+0.593*s.lead.z+0.19*s.diction.y);
        let hinge=smoothstep(0.51,0.751,span);
        let wrist=vec3f(0.63*side,0.,0.053);
        let arm=vec3f(0.15*side,0.,0.031);
        let fold=0.553*power*cos(beat-0.419);
        j.p-=wrist;
        j=rotateJoint(j,vec3f(0.,side*fold*hinge,0.));
        j.p+=wrist;
        j.p.y-=0.091*(1.-cos(beat))*power*max(0.,span-0.631);
        let slope=0.677*power*sin(beat)*smoothstep(0.151,0.319,span);
        j.p-=arm;
        j=rotateJoint(j,vec3f(0.,side*slope,0.));
        j.p+=arm;
        let extent=satur(span*0.611);
        let note=sampleHistory(extent,extent*14.);
        let strike=front(2u,vec4f(extent),0.17,0.371,side);
        let glint=front(4u,vec4f(1.-extent),0.113,0.391,side);
        j.glow=0.071+0.471*note+0.793*strike+0.539*glint;
    }else{
        j.glow=0.11+0.39*s.diction.y+0.531*s.lead.y;
    }
    let lunge=0.331*t+ed;
    let tilt=0.617+0.211*sin(lunge)+0.071*s.poise.z;
    let bank=0.217*cos(1.13*lunge)+0.139*s.poise.w;
    let yaw=0.279*sin(0.79*lunge)+0.091*s.poise.x;
    j=rotateJoint(j,vec3f(tilt,yaw,bank));
    j.p*=0.67+0.063*sin(0.431*t+ed);
    return j;
}

fn bloodGlass(x:CarvedCorner,c:vec3f,rim:f32,r:vec3f)->vec3f{
    let p=vec2f(abs(x.local.x),x.local.y);
    let gold=vec3f(1.431,0.663,0.169);
    let ruby=vec3f(1.37,0.021,0.079);
    let flame=vec3f(1.931,0.271,0.013);
    let silk=vec3f(0.49,0.019,0.73);
    let smoke=vec3f(0.031,0.019,0.087);
    let garnet=pin(dot(r.xy,vec2f(0.63,-0.79))+0.291,0.113);
    if x.finish==7u {
        let d=p-vec2f(0.63,0.393);
        let v=atan2(d.x,-d.y);
        let u=length(d)*1.61;
        let a=31.*v+1.917*sin(4.73*u+4.*v);
        let branches=pin(sin(a+1.17*cos(13.*u)),0.219);
        let cells=cos(31.7*u+1.71*sin(11.*v+1.13*u));
        let vein=0.51*pin(cells-0.743,0.091)+0.721*branches;
        let travel=pin(sin(4.73*p.x-chiropteraBeat()-0.47*cells),0.291);
        let shadow=0.071+0.139*rim+0.039*garnet;
        let green=vec3f(0.013,0.961,0.779);
        let under=mix(silk,ruby,0.5+0.5*sin(7.*v-2.31*u+0.39*s.orbit.x));
        let opal=pin(cos(11.31*u-5.*v+1.13*cells+0.471*s.orbit.x)-0.73,0.191);
        let stained=mix(under,green,0.47*opal);
        let jewel=(0.271+1.171*x.aura)*(0.211+0.613*travel+1.131*vein);
        return smoke+shadow*stained+jewel*(stained+0.399*gold*travel)+gold*garnet*0.091;
    }
    if x.finish==4u {return flame*(1.31+1.31*x.aura)+0.61*c;}
    if x.finish==1u || x.finish==6u {
        let glint=pin(r.x+0.219*r.z+0.317*r.y-0.53,0.131);
        let cut=0.41+0.591*sq(sin(p.x*73.31+17.7*p.y));
        return c*0.29+gold*cut*(0.193+0.39*rim+0.43*garnet)+ruby*0.397*x.aura+glint*0.59;
    }
    return 0.53*c+smoke+silk*rim*0.271;
}

fn chiropteraWake(x:f32,z:f32,note:f32)->vec2f{
    let chase=chiropteraHunt();
    let sweep=0.193*cos(4.31*x+0.173*s.orbit.x+2.11*z);
    let dip=0.131*sin(chiropteraBeat())*x*x;
    let y=-0.433-0.127*z+0.239*x*x-dip+0.471*sweep-0.611*note;
    return vec2f(1.271*x,y)+0.37*chase;
}
fn chiropteraFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(chiropteraWake(x,z,note),0.831-0.231*z+0.043*x,2.317*x+1.471*z);
}
fn chiropteraOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return chiropteraWake(2.*u-1.,0.71*k,0.311*note+scatter);
}

@fragment fn chiroptera(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,112u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let v=0.371*t+1.731*edition(117.);
    let moon=vec2f(-0.217*sin(v),0.197+0.051*s.poise.y);
    let ray=p-moon;
    let d=length(ray);
    let angle=atan2(ray.y,ray.x);
    let width=0.627+0.053*s.chord.w+0.061*cos(v);
    let r=d-width;
    let across=vec2f(0.217*cos(0.519*v),-0.107+0.091*sin(0.37*v));
    let night=vec3f(0.019,0.007,0.057);
    let mauve=vec3f(0.573,0.049,0.271);
    let ember=vec3f(1.57,0.079,0.009);
    let gold=vec3f(1.79,0.913,0.219);
    let cirrus=p*vec2f(1.73,6.71)+vec2f(0.19*t,0.043*t);
    let cloud=weaveCloud(cirrus);
    let drift=weaveCloud(cirrus*2.337+1.791*cloud);
    let glow=pin(r,0.193);
    let petals=sin(7.*angle+v+2.71*cloud);
    let haze=glow*(0.173+0.39*drift+0.119*s.rhythm.z);
    var sky=night+mauve*sq(cloud)*0.337+ember*haze;
    let ash=weaveCloud(7.731*ray+0.17*v);
    let shadow=1.-smoothstep(-0.091,0.073,length(ray-across)-width+0.029*ash);
    let disk=1.-smoothstep(-0.009,0.009,r);
    let rock=mix(ember,gold,ash)*sq(ash+0.21);
    let corona=pin(r,0.057)*pin(sin(17.*angle+2.31*ash-0.71*v),0.23);
    let fire=(pin(r,0.017)+0.47*corona)*(0.431+0.11*petals+0.611*s.chord.y);
    let maria=night+mauve*(0.071+0.39*ash*drift)+ember*(0.171*glow);
    sky=mix(sky,mix(rock,maria,shadow),disk)+gold*fire;
    sky+=mauve*drift*cloud*0.21+gold*sq(cloud)*haze*0.41;
    sky+=gold*dust(11.3*p+vec2f(0.111*t,-0.317*t),t)*0.71;
    let cover=chiropteraHunt();
    let flight=1.109+0.157*cos(v-0.379)+0.073*s.lead.y;
    var c=inlay((p-cover)/flight,112u,sky);
    let vapor=pin(p.y+0.57-0.231*cloud,0.271);
    c+=ember*vapor*sq(drift)*0.147;
    return expose(q,c/(1.+0.297*c));
}
