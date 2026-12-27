// A Cattleya at the scale of a landscape. The three sepals are narrow,
// the two petals face the light, the sixth tepal curls into the lip.
// Read the harmonics along the veins and the attacks out to the fringe.
fn orchidSway()->f32 {
    return 0.17*sin(0.317*s.orbit.x+1.91*edition(186.))+0.093*s.pose.x;
}
fn orchidHub()->vec2f {
    return vec2f(0.13*sin(0.21*s.orbit.x+edition(186.)),0.043+0.063*s.poise.y);
}
fn orchidFold(x:f32,z:f32,note:f32)->Fold {
    let a=3.137*x;
    let folded=cos(5.*a+0.27*sin(s.orbit.x*0.71)+1.31*z);
    let r=0.813-0.147*folded+0.31*z+0.37*note;
    let v=vec2f(1.143*sin(a),-cos(a))*r;
    return Fold(orchidHub()+turn(v,orchidSway()),0.53-0.31*z,3.*x+2.17*z-0.73*folded);
}
fn orchidOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=u*PI;
    let r=0.73+0.21*k+0.29*note+scatter;
    let p=vec2f(1.47*cos(a),0.67*sin(a)-0.11)*r;
    return orchidHub()+turn(p,orchidSway());
}

fn orchidPetal(v:vec2f,w:f32,kind:f32,base:vec3f,breed:f32,glint:f32,aa:f32)->vec3f {
    if v.y< -0.17 || v.y>1.17 || abs(v.x)>w+0.13 {return base;}
    let open=satur(v.y);
    let lip=satur(kind-1.);
    let spread=satur(kind);
    let fan=0.39+0.61*open+0.13*lip*sin(7.71*open);
    let scale=w*fan;
    let x=v.x/scale;
    let u=vec2f(x,v.y);
    let grain=weaveCloud(9.71*u+breed);
    let stem=x+0.19*sin(2.93*v.y)+0.083*grain;
    let fold=sin(11.31*stem+0.47*sin(7.31*stem)+1.73*open);
    let ruff=sin(33.*stem+4.7*open+3.11*grain);
    let scallop=0.023*fold+0.013*ruff+0.033*(grain-0.5);
    let bowl=length(vec2f(x,(v.y-0.473)*1.79))+0.19*lip*pin(x,0.31)*sq(open);
    let seam=(bowl-1.)*w+scallop*open*(0.19+spread+0.43*lip);
    let edge=1.-smoothstep(-aa,aa,seam);
    let body=pin(seam+0.013,0.017);
    let lace=pin(seam,0.005+0.43*aa);
    let ridges=sin(39.*stem+1.71*fold+grain);
    let vein=pin(ridges,0.19+aa*31.);
    let dark=vec3f(0.077,0.003,0.171);
    let iris=mix(vec3f(0.83,0.093,0.71),vec3f(0.21,0.17,1.17),breed);
    let milk=vec3f(1.61,1.11,1.53);
    let wine=vec3f(0.61,0.013,0.13);
    let honey=vec3f(1.71,0.83,0.043);
    let throat=pin(x,0.51)*pin(v.y-0.31,0.27);
    let signal=pitchLight(13.+17.*v.y+0.71*stem);
    let colour=mix(iris,wine,lip);
    let roll=0.5+0.37*fold+0.13*ruff;
    let curl=abs(x)-0.79+0.31*sin(7.91*v.y);
    let ridge=pin(curl,0.11)*pin(v.y-0.19,0.21);
    let lining=pin(x,0.63)*pin(v.y-0.21,0.13);
    let silk=0.11+0.21*open+0.47*roll+0.23*grain+0.29*signal;
    let light=0.23+0.79*spread+0.29*glint;
    let fringe=(0.57+signal+glint)*body+0.57*lace;
    let fleck=fract(vec2f(9.71*x,17.31*v.y)+1.37*grain)-0.5;
    let dots=pin(length(fleck),0.17)*pin(open-0.53,0.27);
    var c=dark+colour*sq(silk)*light;
    c+=milk*(0.13*vein+0.31*sq(open)*roll+fringe*0.47)*light;
    c=mix(c,honey*sq(1.19-0.63*vein),throat*lip);
    c=mix(c,dark,lip*0.93*lining);
    c+=milk*lip*ridge*(0.37+0.47*roll);
    c*=1.-0.93*dots*lip;
    let shade=1.-0.71*pin(seam,0.061);
    return mix(base*shade,c,edge)+colour*lace*(0.29+glint);
}

@fragment fn orchid(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,181u);
    if q.gain<=0. {return vec4f(0.);}
    let p=turn(q.p-orchidHub(),-orchidSway());
    let t=s.orbit.x;
    let aa=fieldPixel();
    let breed=0.5+0.49*cos(2.317*edition(186.)+0.11*t);
    let indigo=vec3f(0.023,0.019,0.17);
    let leaf=vec3f(0.013,0.37,0.29);
    let jade=vec3f(0.13,1.27,0.67);
    let light=vec3f(1.63,1.21,0.39);
    let silk=vec3f(1.37,0.79,0.63);
    let x=abs(p.x);
    let side=sign(p.x);
    let r=length(p);
    let air=weaveCloud(q.p*3.31+vec2f(0.,0.19*t));
    let stem=q.p.x-0.47*sq(q.p.y)+0.17*sin(1.73*q.p.y);
    let blade=pin(sin(3.31*stem+0.71*air+0.11*t),0.43);
    let water=weaveCloud(13.11*q.p+air);
    var c=indigo*air+leaf*blade*air*water+jade*sq(air)*sq(water)*blade;
    let vapour=dust(q.p*4.31+vec2f(-0.071*t,0.11*t),t);
    c+=jade*vapour+leaf*pin(stem,0.023);
    let breath=sin(0.731*t+1.39*breed);
    let kick=front(0u,vec4f(0.67*r),0.31,0.43,side*0.71);
    let flash=front(4u,vec4f(0.77*abs(0.71-r)),0.23,0.29,side*0.71);
    let note=height(119.*satur(0.97*r),0);
    let shine=0.71*flash+0.51*kick+0.31*note;
    let leafPair=vec2f(x,p.y);
    let high=vec2f(p.x+0.091*p.y*breath,p.y*1.29);
    let low=turn(leafPair,2.27+0.057*breath);
    c=orchidPetal(high,0.231,0.,c,breed,shine,aa);
    c=orchidPetal(low,0.19,0.,c,breed,shine,aa);
    let tilt=1.29-0.13*breath-0.13*s.lead.z+side*(0.063*breath+0.039);
    let broad=turn(leafPair,tilt);
    let flounce=0.433+0.039*breath+0.033*s.poise.z;
    c=orchidPetal(broad,flounce,1.,c,breed,shine,aa);
    let forward=0.67+0.041*breath+0.053*s.lead.z;
    let lip=vec2f(p.x+0.091*sq(p.y)*breath,-p.y/forward+0.063);
    c=orchidPetal(lip,0.41,2.,c,breed,shine,aa);
    let post=vec2f(p.x-0.029*breath,p.y-0.017);
    let column=oval(post,vec2f(0.047,0.107));
    let hood=oval(post+vec2f(0.,0.091),vec2f(0.079,0.043));
    let gold=length(vec2f(abs(post.x)-0.033,post.y+0.113));
    let stalk=roundJoin(column,hood,0.019);
    let shade=satur(0.47+2.39*post.y+0.43*pin(post.x+0.027,0.023));
    c=mix(silk*shade,c,smoothstep(-aa,aa,stalk))+light*pin(stalk,0.005)*0.23;
    c+=light*pin(gold,0.017)*(1.31+kick)+silk*pin(r,0.11)*s.lead.z*0.19;
    c+=light*dust(p*17.-vec2f(0.11*t,0.71*t),t)*pin(r-0.71,0.47)*(0.71+flash);
    return expose(q,c);
}
