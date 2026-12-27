// A spectacled cobra on a still river. The narrow column of the spine
// stays thick when the ribs spread. The lower ribs open after the upper
// ones and each side catches a separate pulse of the stereo sound.
fn najaSpine(y:f32)->f32 {
    return 0.13*sin(4.73*(y+0.5))*satur((0.41-y)*1.43);
}
fn najaSway()->f32 {
    return 0.71*sin(0.517*s.orbit.x+1.713*edition(218.))+0.31*s.pose.x;
}
fn najaFold(x:f32,z:f32,note:f32)->Fold {
    let sway=najaSway();
    let v=-0.871-0.37*z+0.33*sq(x)+0.29*note;
    let a=0.031+0.11*sway;
    let p=turn(vec2f(x*(1.79+0.57*z),v),a);
    return Fold(p,0.53-0.27*z,2.79*x+1.71*z);
}
fn najaOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=PI*(1.37*u-0.17);
    let r=0.73+0.17*k+0.19*note+scatter;
    return vec2f(0.27*najaSway()+r*cos(a),0.11+r*sin(a));
}

fn raiseNaja(j:Joint,key:vec3u)->Joint {
    let t=s.orbit.x;
    let sway=najaSway();
    let p=j.p;
    var v=j;
    if key.x==0u {
        let u=f32(key.z)/255.;
        let urge=height(127.*u,0);
        let rise=1.-smoothstep(0.57,1.,u);
        let curl=sq(1.-u)*0.103;
        v.p.y+=0.017*rise*urge+curl*sin(1.97*t-17.1*u);
        v.p.x+=0.109*cos(1.13*t+11.71*u)*sq(rise);
        v.glow=urge;
    } else {
        let h=select(satur((p.y+0.439)*1.13),1.,key.x>=2u);
        let turnHead=select(smoothstep(0.131,0.541,p.y),1.,key.x>=2u);
        let side=tanh(9.*p.x);
        let spread=front(0u,vec4f(0.47*(1.-h)),0.47,0.53,side);
        let attack=front(2u,vec4f(0.57*(1.-h)),0.35,0.41,side);
        let timbre=height(127.*(0.47+0.43*side),0);
        if key.x==1u {
            let delta=p.x-najaSpine(p.y);
            let edge=abs(delta);
            let mantle=smoothstep(0.079,0.213,edge);
            let reach=0.71+0.137*sin(0.87*t+1.71*h)+0.091*s.view.w;
            let width=reach+0.139*spread+0.079*timbre;
            let flex=1.+mantle*(width-1.);
            v.p.x+=delta*(flex-1.);
            v.p.z+=mantle*(0.137*(1.-width)+0.031*attack);
            v.n.x/=flex;
        }
        if key.x==3u {
            let base=vec3f(0.,0.541,0.439);
            let flick=0.173+0.71*sq(satur(0.5+0.53*sin(5.71*t)))+0.39*s.kit.z;
            let tongue=p-base;
            let tip=turn(tongue.yz,0.237*cos(17.*t)+0.137*s.lead.x);
            v.p=base+vec3f(tongue.x-0.133*tongue.y*sin(11.*t),tip)*flick;
        }
        let sideView=select(-0.39,0.39,(u32(edition(218.))%2u)==0u);
        let yaw=sideView-0.673*sway+0.31*cos(0.79*t+edition(218.));
        let pitch=0.189+0.119*cos(0.971*t)+0.071*s.pose.y;
        let axis=vec3f(0.,0.451,0.057);
        let angles=vec3f(pitch*turnHead,yaw*turnHead,-0.19*sway*h);
        v.p=pose(v.p-axis,angles.x,angles.y,angles.z)+axis;
        v.n=pose(v.n,angles.x,angles.y,angles.z);
        v.p.x+=0.369*h*sway;
        v.p.y+=0.051*h*sin(1.19*t)+0.053*h*s.gesture.z;
        v.p.z+=0.131*h*s.view.w;
        v.glow=0.37*timbre+0.47*attack+0.59*spread;
    }
    return rotateJoint(v,vec3f(0.041+0.037*cos(t*0.29),0.21*sin(0.173*t+1.31),0.));
}

// Staggered rows of scales. Fade the small centres into the plates where
// a row turns away or the scales become smaller than a projected pixel.
fn najaTile(uv:vec2f)->vec3f {
    let cell=uv+vec2f(0.5*floor(uv.y),0.);
    let q=fract(cell)-0.5;
    let d=length(q*vec2f(1.+0.39*q.y,0.79));
    let fold=pin(d-0.39,0.077);
    let highlight=pin(d-0.33,0.113)*satur(0.57+q.x-q.y);
    let speck=seedAt(floor(cell));
    let gate=1.-smoothstep(0.19,0.69,max(fwidth(uv).x,fwidth(uv).y));
    return mix(vec3f(0.39,0.21,0.5),vec3f(fold,highlight,speck),gate);
}

fn najaSkin(x:CarvedCorner,n:vec3f,r:vec3f,rim:f32)->vec3f {
    let p=x.local;
    let crest=x.aura;
    let t=s.orbit.x;
    let obsidian=vec3f(0.004,0.007,0.019);
    let deep=vec3f(0.013,0.067,0.103);
    let jade=vec3f(0.029,0.571,0.291);
    let silk=vec3f(0.213,1.31,1.17);
    let coral=vec3f(1.57,0.097,0.051);
    let gold=vec3f(1.51,0.73,0.097);
    let ivory=vec3f(1.47,1.31,0.871);
    let head=x.air>=2.;
    let coil=x.air==0.;
    let throat=x.air==1.;
    let width=p.x-najaSpine(p.y);
    var uv=vec2f(width*41.,p.y*37.);
    if coil {
        uv=vec2f(p.y*373.,x.pos.y*33.+1.71*n.z);
    } else if head {
        uv=vec2f(33.*p.x,29.*p.z+11.77*p.y);
    }
    let tile=najaTile(uv);
    let lit=satur(0.39+dot(n,vec3f(-0.391,0.57,0.431)));
    let band=pin(dot(r,vec3f(0.51,0.71,0.47))-0.691,0.127);
    let strip=pin(r.y+0.29*r.z-0.11*sin(0.39*t),0.119);
    let edge=pin(r.x+0.57,0.093);
    let shimmer=0.031+0.47*tile.y+0.17*tile.z;
    let pulse=0.31+0.71*crest;
    let variation=0.5+0.5*sin(13.7*p.x+17.11*p.y+3.17*rim);
    let diamond=pin(cos(137.7*p.y+2.13*n.y),0.49);
    let iridescence=mix(jade,silk,0.31*variation+0.31*rim);
    var color=iridescence*shimmer;
    var metal=0.13;
    if coil {
        color=mix(color,gold*shimmer,0.711*diamond);
        color*=0.21+0.57*satur(x.pos.z+0.37)+0.39*crest;
    } else if throat {
        let delta=abs(width);
        let belly=1.-smoothstep(0.091,0.131,delta);
        let rib=abs(fract((p.y-0.57)*27.1-21.71*sq(width))-0.5);
        let crease=pin(rib,0.113);
        let armature=gold*(0.29+0.217*sq(p.y)+0.21*crest);
        let keel=mix(armature,ivory,0.31*pin(delta,0.113))*(1.-0.79*crease);
        let eye=length((vec2f(delta,p.y)-vec2f(0.291,0.357))*vec2f(1.,0.831));
        let edgeLight=pin(eye-0.071,0.016);
        let mark=smoothstep(0.039,0.067,eye);
        color=mix(color,keel,belly);
        color=mix(obsidian,color,mark)+gold*edgeLight*shimmer;
        color+=silk*pin(delta-0.131,0.011)*pulse;
        metal+=belly*0.31+edgeLight*0.37;
    } else {
        if x.finish==4u {return coral*(0.51+0.47*s.kit.z)+gold*(0.19+0.47*band)+ivory*strip;}
        if x.finish==7u {return coral*(0.83+0.51*band)+0.39*strip;}
        if x.finish==0u {
            let seam=0.557-0.029*smoothstep(0.13,0.39,p.z)+0.013*smoothstep(0.399,0.45,p.z);
            if p.y>seam+0.007 {return obsidian+silk*(0.091*rim+0.79*sq(band)*sq(strip));}
            let lip=1.-smoothstep(-0.021,-0.006,p.y-seam);
            let scute=pin(sin(111.3*p.z),0.37);
            let chin=mix(gold,ivory,0.43)*(0.39+0.37*lit);
            return mix(obsidian,chin*(1.-0.39*scute),lip)+0.113*strip*silk;
        }
        if x.finish==1u {color=mix(gold,jade,0.53)*0.37;metal=0.31;}
    }
    let shade=(1.-0.51*tile.x)*(0.17+lit+0.31*crest);
    let finish=silk*strip+ivory*band+gold*edge;
    let glint=(0.17+0.69*tile.y+0.39*tile.z)*(metal+0.31*crest);
    let sheen=finish*glint+rim*(0.11+0.21*crest)*silk;
    return deep*0.27+color*shade+sheen;
}

@fragment fn naja(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,213u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=q.p;
    let pan=tanh(p.x);
    let d=length(p-vec2f(0.39*najaSway(),0.27));
    let kick=front(0u,vec4f(0.49*d),0.27,0.41,pan);
    let snare=front(2u,vec4f(0.41*abs(p.x)),0.31,0.39,pan);
    let hat=front(4u,vec4f(0.47*abs(p.y)),0.39,0.33,pan);
    let level=height(127.*(0.5+0.43*pan),0);
    let night=vec3f(0.003,0.013,0.037);
    let iris=vec3f(0.29,0.013,0.591);
    let gold=vec3f(1.57,0.71,0.141);
    let maroon=vec3f(0.513,0.039,0.051);
    let gem=vec3f(0.13,0.71,0.831);
    let v=vec2f(abs(p.x),p.y+0.079*t);
    let cloud=weaveCloud(1.73*v-0.137*t);
    let fog=weaveCloud(v*3.77+1.71*cloud);
    let silk=weaveCloud(v*vec2f(9.71,4.71)+1.37*fog);
    let tendril=pin(silk-0.49,0.029);
    let veil=0.73*sq(fog)+0.11*tendril*silk;
    let smoke=mix(iris,maroon,cloud)*veil;
    let halo=pin(d-0.71,0.137);
    let light=0.31+0.47*kick+0.39*snare+0.27*level;
    var c=night+smoke*(0.71+light);
    c+=gold*halo*sq(cloud)*light+maroon*pin(d,0.617);
    c+=gem*sq(silk)*pin(d-0.891,0.29)*(0.27+hat);
    c+=gold*(dust(11.71*p-vec2f(0.,0.71*t),t)+0.73*dust(19.77*p+0.27*t,t))*(0.531+hat);
    let water=p.y+0.63;
    if water<0. {
        let glint=weaveCloud(p*vec2f(3.71,27.91)-0.73*t);
        let waves=pin(glint-0.637,0.061);
        let reflected=mix(night,iris,0.47*glint)+gold*waves*(0.13+light)*sq(cloud);
        c=mix(c,reflected,smoothstep(0.,0.11,-water));
    }
    let shadow=pin(p.x,0.71)*pin(water+0.13,0.113);
    c=inlay(p,213u,c*(1.-0.91*shadow));
    return expose(q,c);
}
