// Silk lit from the burner, layered across three planes of the sky.
// The nearest balloon carries the bass. The others answer the lead
// and the cymbals, with a smaller, slower drift in the distance.
fn aerostatWind()->f32{
    return select(1.,-1.,u32(edition(135.))%2u==1u);
}
fn aerostatDrift(input:Joint,key:vec3u,flight:u32)->Joint{
    var j=input;
    let p=j.p;
    let t=s.orbit.x;
    let i=f32(flight);
    let seed=1.917*edition(135.);
    let a=0.219*t+1.71*i+seed;
    let side=aerostatWind();
    var x=0.133+0.251*cos(a*0.617);
    var y=0.081+0.093*sin(a);
    var scale=0.671+0.079*cos(0.157*t+seed);
    var fire=0.511*s.rhythm.y+0.891*s.rhythm.z;
    if flight==1u {
        x=-0.891+0.211*cos(a*0.57);
        y=0.211+0.261*sin(a*0.73);
        scale=0.401+0.057*sin(0.179*t);
        fire=s.lead.y*(0.37+0.63*s.lead.z)+0.193*s.poise.y;
    }else if flight==2u {
        x=1.093+0.127*sin(a*0.61);
        y=0.391+0.223*cos(a*0.79);
        scale=0.227+0.043*cos(a);
        fire=s.rhythm.w+0.411*s.kit.z;
    }
    if key.x==1u || key.x==2u {
        let angle=0.121*cos(0.821*t+i)+0.027*s.poise.x;
        let pivot=vec3f(0.,-0.501,0.);
        if key.x==2u {
            j.p.y=-0.661+(p.y+0.661)*(0.391+0.69*fire);
        }
        j.p-=pivot;
        j=rotateJoint(j,vec3f(0.,0.,angle));
        j.p+=pivot;
    }else if key.x==3u {
        let anchor=vec3f(0.634*sin(PI*f32(key.y)/6.),0.223,0.634*cos(PI*f32(key.y)/6.));
        j.p-=anchor;
        j=rotateJoint(j,vec3f(0.139*cos(a+2.17*p.z),0.,0.219*sin(1.73*a+3.17*p.x)));
        j.p+=anchor;
    }
    let yaw=t*(0.217-0.041*i)+seed+1.731*i;
    j=rotateJoint(j,vec3f(0.111*sin(a),yaw,0.079*cos(1.11*a)));
    let z=0.071-0.511*i;
    j.p*=scale;
    j.p+=vec3f(vec2f(side*x,y+0.043*s.poise.y)*(1.-0.249*z),z);
    j.glow=fire;
    return j;
}

fn aerostatSilk(x:CarvedCorner,rim:f32,r:vec3f)->vec3f{
    let p=x.local;
    let i=x.air;
    let glow=x.aura;
    let dark=vec3f(0.009,0.007,0.033);
    let silk=vec3f(0.073,0.091,0.671);
    let rose=vec3f(1.071,0.031,0.291);
    let tide=vec3f(0.019,0.717,0.711);
    let brass=vec3f(1.671,0.619,0.059);
    let flame=vec3f(1.919,1.379,0.437);
    let gold=pin(r.y-0.31*r.x-0.43,0.24);
    let lit=satur(dot(x.normal,vec3f(-0.73,0.29,0.371)));
    let light=0.173+0.371*lit+0.319*rim+0.21*gold;
    if x.finish==4u {return mix(tide,flame,smoothstep(-0.677,-0.61,p.y))*(0.791+glow);}
    if x.finish==1u {return brass*light+flame*(0.197*gold+0.271*glow);}
    if x.finish==3u {return tide*(0.219+light+glow)+flame*gold*0.19;}
    if x.finish==7u {return rose*light+flame*(0.37+glow);}
    if x.finish==2u {
        let wick=pin(sin(157.*p.y),0.29);
        return dark+brass*(0.191*wick+0.271*light);
    }
    let a=atan2(p.x,p.z);
    let u=cos(12.*a);
    let y=p.y;
    let ripple=cos(21.31*y+1.77*u);
    let crown=pow(abs(sin(6.*a)),3.);
    let diadem=pin(y-0.693+0.101*crown,0.021);
    let plumage=pin(y+0.019+0.191*crown,0.017);
    let medallion=length(vec2f(0.117*cos(6.*a),y-0.361));
    let sun=pin(medallion-0.079,0.013)+0.89*pin(medallion,0.039);
    let stripe=0.5+0.5*cos(6.*a+i*PI+0.39*ripple);
    let cloth=mix(mix(silk,tide,stripe),rose,smoothstep(0.29,1.679,i));
    let flare=pin(y+0.27-0.17*glow,0.211+0.071*glow);
    let edge=diadem+plumage+sun+0.319*pin(ripple,0.139);
    let paint=cloth*(0.033+light+0.119*ripple)+brass*(0.319+0.37*lit)*edge;
    return dark+paint+mix(rose,brass,stripe)*flare*(0.37+1.39*glow);
}

fn aerostatSwell(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let mist=0.119*sin(5.71*x+0.311*t+1.137*z)+0.071*cos(8.91*x-0.57*t+2.17*z);
    let bank=0.319*x*x-0.671+mist;
    let wind=aerostatWind();
    return vec2f(1.579*x+0.311*z*wind,bank-0.371*z+note*0.637);
}
fn aerostatFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(aerostatSwell(x,z,note),0.911-0.39*z,1.73*x+2.311*z);
}
fn aerostatOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return aerostatSwell(2.*u-1.,k,0.471*note+scatter);
}

@fragment fn aerostat(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,130u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let sky=vec2f(p.x*aerostatWind(),p.y);
    let cloud=vec2f(sky.x+0.037*t,sky.y-0.071*sin(1.91*sky.x+0.13*t));
    let dusk=vec3f(0.011,0.029,0.117);
    let rose=vec3f(0.537,0.039,0.257);
    let gold=vec3f(1.671,0.491,0.119);
    let haze=weaveCloud(cloud*vec2f(1.317,3.73));
    let roll=weaveCloud(cloud*vec2f(3.41,5.71)+vec2f(haze,1.-haze)*1.717);
    let d=length(sky-vec2f(-0.519+0.21*cos(0.11*t),-0.07));
    let rim=pin(d-0.43,0.009)+0.31*pin(d-0.53,0.019);
    let ray=smoothstep(-0.431,0.11,sky.y);
    let wind=sky.y+0.481-0.37*roll-0.189*haze;
    let smoke=pin(wind,0.141);
    let glow=pin(d,0.741);
    let line=pin(roll+0.391*haze-0.731,0.041);
    let horizon=pin(sky.y+0.13,0.419);
    let high=mix(vec3f(0.041,0.191,0.379),rose,horizon);
    var c=dusk+high*(glow*0.511+0.27*line+0.31*sq(haze))*ray;
    c+=gold*(smoke*(0.39+0.61*haze)+glow*(0.213+0.477*rim+0.17*line))*ray;
    c+=gold*dust(9.17*cloud,t);
    c=inlay(p,130u,c);
    let wisps=weaveCloud(vec2f(4.31*sky.x+0.249*t,9.13*sky.y)+roll);
    let cloudbank=smoothstep(0.041,0.227,-wind-0.419+0.47*wisps);
    let plume=pin(wind+0.53-0.47*wisps,0.037);
    let veil=sq(wisps)*pin(wind+0.311,0.179);
    c=mix(c,dusk+gold*(0.139*plume+0.19*wisps)*roll,0.537*cloudbank);
    c=mix(c,dusk+rose*(0.173+0.719*wisps),veil);
    return expose(q,c/(1.+0.317*c));
}
