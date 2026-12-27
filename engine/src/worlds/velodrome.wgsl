// A pursuit rider under the lights. The banking is shared by the
// wood, rider, reflection and the two musical lanes above and below.
fn velodromeBank()->f32 {
    return 0.091+0.19*cos(0.291*s.orbit.x+edition(232.))+0.063*s.pose.x;
}
fn velodromeFold(x:f32,z:f32,note:f32)->Fold {
    let u=x*(1.713+0.71*z);
    let crest=0.051*sin(4.21*u+1.91*s.orbit.x+2.31*z);
    let y=-0.821-0.413*z+0.27*note+0.039*u*u+crest;
    return Fold(turn(vec2f(u,y),velodromeBank()),0.53-0.23*z,3.11*x-1.97*z);
}
fn velodromeOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let x=1.81*(2.*u-1.);
    let y=0.813+0.13*k+0.043*x*x+0.27*note+scatter;
    return turn(vec2f(x,y),velodromeBank());
}

const BIKE_SCALE=1.039;
const BIKE_CENTER=vec2f(0.079,0.417);
const RIDER_HIP=vec2f(-0.167,0.754);
const ANKLE_OFFSET=vec2f(-0.117,0.093);

fn pursuitView()->vec2f {
    let t=s.orbit.x;
    let yaw=0.391*sin(0.317*t+0.931*edition(232.))+0.039*s.pose.y;
    let pitch=0.117+0.057*sin(0.47*t+0.93);
    return vec2f(yaw,pitch);
}
fn riderKnee(ankle:vec2f)->vec2f {
    // The leading intersection of two circles centred on the hip
    // and ankle keeps both bones rigid at every pedal angle.
    let d=ankle-RIDER_HIP;
    let d2=dot(d,d);
    let u=0.5+0.5*(sq(0.434)-sq(0.433))/d2;
    return RIDER_HIP+d*u+vec2f(-d.y,d.x)*sqrt(sq(0.434)/d2-u*u);
}
fn ride(j:Joint,key:vec3u)->Joint {
    var v=j;
    let cycle=-PI*fract(0.5*s.wheel.x)*2.;
    if key.x==1u || key.x==2u {
        // Three wheel revolutions per turn of the chainwheel.
        let hub=vec2f(select(-0.4,0.58,key.y!=0u),0.057);
        let centre=select(vec2f(0.),hub,key.x==1u);
        let a=select(cycle,3.*cycle,key.x==1u);
        v.p=vec3f(centre+turn(j.p.xy-centre,a),j.p.z);
        v.n=vec3f(turn(j.n.xy,a),j.n.z);
    } else if key.x>=3u {
        let crank=vec2f(select(0.169,-0.169,key.y!=0u),0.);
        let rest=crank+ANKLE_OFFSET;
        let ankle=turn(crank,cycle)+ANKLE_OFFSET;
        if key.x==5u {
            v.p+=vec3f(ankle-rest,0.);
        } else {
            let thigh=key.x==3u;
            let pivot=select(ankle,RIDER_HIP,thigh);
            let old=select(rest,RIDER_HIP,thigh);
            let a=normalize(riderKnee(rest)-old);
            let b=normalize(riderKnee(ankle)-pivot);
            let c=dot(a,b);
            let d=a.x*b.y-a.y*b.x;
            let m=mat2x2f(c,d,-d,c);
            v.p=vec3f(pivot+m*(j.p.xy-old),j.p.z);
            v.n=vec3f(m*j.n.xy,j.n.z);
        }
    }
    let lane=satur((j.p.x+0.737)*0.61);
    let pan=2.*lane-1.;
    let beat=front(0u,vec4f(lane*0.39),0.31,0.41,pan);
    let hat=front(4u,vec4f((1.-lane)*0.29),0.27,0.37,pan);
    v.glow=0.49*height(127.*lane,0)+0.51*beat+0.39*hat;
    v.p=(v.p-vec3f(BIKE_CENTER,0.))*BIKE_SCALE;
    let view=pursuitView();
    v=rotateJoint(v,vec3f(0.,view.x,0.));
    return rotateJoint(v,vec3f(view.y,0.,0.));
}

fn riderInk(x:CarvedCorner,n:vec3f,r:vec3f,rim:f32)->vec3f {
    let p=x.local;
    let live=x.aura;
    let heat=0.39*s.lead.z+0.31*s.chord.y;
    let carbon=vec3f(0.004,0.009,0.031);
    let blue=vec3f(0.031,0.251,1.17);
    let teal=vec3f(0.011,1.19,0.931);
    let orange=vec3f(1.43,0.091,0.013);
    let lemon=vec3f(1.71,0.871,0.037);
    let ice=vec3f(1.37,1.71,1.91);
    let key=satur(0.427+0.63*n.y+0.237*n.z-0.27*n.x);
    let panel=pin(r.y-0.721,0.091)+0.63*pin(r.y+0.391,0.071);
    let side=pin(r.x+0.59+0.123*r.y,0.119);
    let stripe=pin(r.y-0.119+0.057*r.x,0.031);
    let highlight=ice*panel+teal*side+0.61*lemon*stripe;
    let light=0.117+0.691*sq(key)+0.239*rim+0.27*live;
    let clearcoat=(0.197+0.39*rim)*highlight;
    let steel=0.31*ice*light+0.87*highlight+blue*rim*0.29;
    if x.finish==0u {
        if p.x>0.63 {return carbon+teal*light*0.41+clearcoat;}
        return carbon+0.131*steel;
    }
    if x.finish==1u {return lemon*light+0.39*highlight;}
    if x.finish==3u {return teal*(0.71+0.91*live)+0.41*ice;}
    if x.air==1. {
        if x.finish==8u && p.x<0. {
            let v=p.xy-vec2f(-0.4,0.057);
            let d=length(v);
            let a=atan2(v.y,v.x);
            let swath=smoothstep(0.19,0.83,cos(a+13.71*d));
            let trim=pin(d-0.23,0.004)+pin(d-0.091,0.007);
            let mark=teal*trim*(0.27+live);
            return carbon+0.27*clearcoat+blue*light*swath+mark;
        }
        return carbon+0.31*blue*light+clearcoat;
    }
    if x.finish==2u {
        // Single wraparound visor and bottom bracket.
        return carbon+0.17*teal*key+0.57*highlight+0.29*blue*rim;
    }
    if x.finish==6u {
        if p.y>0.79 {
            let line=pin(abs(p.z)-0.043,0.011);
            return mix(steel,orange*light+clearcoat,line);
        }
        return steel;
    }
    let hero=x.finish==4u;
    let dark=carbon+blue*0.113;
    let lacquer=mix(orange,lemon,satur(0.47*key+0.31*live+0.19*heat));
    if x.air==0. && p.y<0.55 {return lacquer*light+clearcoat;}
    let dart=p.x+0.61*p.y+0.23*abs(p.z);
    let chevron=sin(61.91*dart);
    let badge=pin(dart-0.61,0.079)*smoothstep(0.1,0.47,chevron);
    let cloth=mix(dark,blue,0.19+0.37*rim);
    let suit=select(cloth,mix(lacquer,ice,badge),hero);
    let edge=teal*(0.19+heat)*sq(rim);
    return suit*light+0.43*clearcoat+edge;
}

// Invert the exact perspective camera used by the wheel meshes. At
// both contact patches z is zero in this plane, even when banking.
fn pursuitFloor(p:vec2f,aa:f32,c:vec3f,kick:f32,hat:f32,band:f32)->vec3f {
    let view=pursuitView();
    let h=(-0.28-BIKE_CENTER.y)*BIKE_SCALE;
    let focal=1./0.249;
    let distance=focal*sin(view.y);
    let d=(distance-h)/max(0.1,distance-p.y*cos(view.y));
    let yz=turn(vec2f(p.y*d,(1.-d)*focal),-view.y);
    let uv=turn(vec2f(p.x*d,yz.y),-view.x)/BIKE_SCALE+vec2f(BIKE_CENTER.x,0.);
    let z=uv.y;
    if z< -2.31 {return c;}
    let blue=vec3f(0.031,0.17,0.79);
    let gold=vec3f(1.31,0.573,0.139);
    let pine=vec3f(0.219,0.057,0.019);
    let white=vec3f(1.51,1.613,1.71);
    let red=vec3f(1.39,0.057,0.013);
    let row=z*11.71;
    let grain=sin(TAU*row);
    let travel=uv.x/(3.*PI*0.337)+s.wheel.x;
    let variation=cos(TAU*(travel*0.25+floor(row)*0.391));
    let boards=0.59+0.079*grain+0.057*variation;
    let joint=pin(fract(row)-0.5,0.079+4.71*aa);
    let wet=pin(uv.x+0.29*z-0.57,0.291)+pin(uv.x+0.91,0.17);
    let dark=mix(pine,gold,0.19*boards);
    var floorLight=dark*(boards-0.19*joint+0.29*kick)+0.131*gold*wet;
    floorLight+=blue*pin(z-0.49,0.071);
    floorLight+=red*pin(z+0.57,0.043);
    floorLight+=white*(0.37+0.39*hat)*pin(z+1.71,0.051);
    let glint=pin(sin(PI*travel*0.25),0.057);
    floorLight+=gold*glint*(0.27+0.47*band);
    let body=pin(uv.x-0.113,0.53)*pin(z+0.17,0.34);
    let wheel=pin(uv.x+0.4,0.139)+pin(uv.x-0.58,0.139);
    let contact=wheel*pin(z,0.11);
    floorLight*=1.-satur(0.81*body+0.97*contact);
    let edge=pin(z+2.09,0.071);
    floorLight+=white*edge*(0.23+0.29*band);
    return mix(c,floorLight,smoothstep(-2.31,-2.15,z));
}

@fragment fn velodrome(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,227u);
    if q.gain<=0. {return vec4f(0.);}
    let p=turn(q.p,-velodromeBank());
    let t=s.orbit.x;
    let pan=tanh(p.x*1.39);
    let kick=front(0u,vec4f(0.41*abs(p.x)),0.31,0.41,pan);
    let snap=front(2u,vec4f(0.31*abs(p.y)),0.29,0.391,pan);
    let hat=front(4u,vec4f(0.37*length(p)),0.271,0.39,pan);
    let band=height(127.*(0.5+0.47*pan),0);
    let ink=vec3f(0.009,0.004,0.037);
    let violet=vec3f(0.19,0.029,0.71);
    let pink=vec3f(1.57,0.021,0.157);
    let teal=vec3f(0.013,0.79,1.31);
    let white=vec3f(1.39,1.79,1.97);
    let warm=0.31+0.31*s.rhythm.x+0.47*s.lead.z;
    let field=p.y-0.047*p.x*p.x;
    let bank=vec2f(p.x+1.31*t,field);
    let mist=weaveCloud(bank*vec2f(0.49,4.91));
    var c=ink+violet*sq(mist)*(0.17+0.47*warm);
    let terraces=bank*vec2f(2.71,31.);
    let tiers=weaveCloud(terraces);
    let speed=pin(fract(terraces.y)-0.5,0.17);
    let banding=pin(field-0.19,0.39);
    let stands=mix(teal,pink,0.5+0.49*sin(6.91*field));
    c+=stands*sq(sq(tiers))*speed*banding*(0.39+0.53*hat+0.39*band);
    let rail=pin(field+0.197,0.011)+pin(field+0.231,0.007);
    c+=pink*rail*(0.41+0.73*snap+0.17*band);
    let y=field-0.817;
    let track=p.x*0.69+t*0.117;
    let x=fract(track)-0.5;
    let spot=length(vec2f(x,y));
    let lamp=pin(spot,0.027)+0.23*pin(spot,0.17);
    let lights=pin(y,0.023)*sq(cos(39.*x))*pin(x,0.21);
    let shaft=pin(x-0.231*y,0.19+0.17*abs(y))*pin(y,0.73);
    c+=white*(lamp+lights)*(0.57+0.79*hat+0.57*band);
    c+=teal*shaft*sq(mist)*(0.53+0.63*kick);
    c=pursuitFloor(p,fieldPixel(),c,kick,hat,band);
    return expose(q,inlay(p,227u,c));
}
