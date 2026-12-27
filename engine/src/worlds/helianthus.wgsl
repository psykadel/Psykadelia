// Vogel's sunflower. Each floret advances by the golden angle, and the
// growing head gives each the same area. Two oppositely wound families
// of seeds catch a note at different times.
fn helianthusAngle()->f32 {
    return 0.123*s.orbit.x+0.051*sin(TAU*s.wheel.z/4.)+1.731*edition(209.);
}
fn helianthusTilt()->vec2f {
    let t=0.39*s.orbit.x;
    return vec2f(1.+0.23*sin(t),0.91+0.17*cos(t+0.31));
}
fn helianthusFold(x:f32,z:f32,note:f32)->Fold {
    let a=PI*x+helianthusAngle();
    let r=0.71+0.31*note+0.71*z+0.071*z*cos(13.*a+0.27*s.orbit.x);
    let p=vec2f(cos(a),sin(a))*r*helianthusTilt();
    return Fold(p,0.61-0.37*z,2.31*a-1.31*z);
}
fn helianthusOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u-helianthusAngle();
    let r=0.573+0.113*k+0.071*note+scatter;
    return vec2f(cos(a),sin(a))*r*helianthusTilt();
}

// In (angle, squared radius), every pair of successive Fibonacci
// numbers forms a basis of the packing. Choose a cell scaled to this
// radius and compare its four corners back in the plane. Test the
// central seed explicitly where polar coordinates wrap around it.
fn helianthusSeed(p:vec2f,a:f32)->vec4f {
    let phi=1.618034;
    let step=0.38196601125;
    let radius=dot(p,p);
    let k=floor(log(max(2.,2.37*sqrt(radius))*2.236068)/0.481211825);
    let indices=round(pow(phi,k)*vec2f(1.,phi)/2.236068);
    let angles=indices*step-round(indices*step);
    let area=angles.x*indices.y-angles.y*indices.x;
    let v=vec2f(a/TAU,radius-0.5);
    let coords=(v.x*indices.yx-v.y*angles.yx)*vec2f(1.,-1.)/area;
    let base=dot(floor(coords),indices);
    let candidates=base+vec4f(0.,indices,indices.x+indices.y);
    let theta=TAU*fract(step*candidates);
    let r=sqrt(max(vec4f(0.),candidates+0.5));
    let dx=vec4f(p.x)-r*cos(theta);
    let dy=vec4f(p.y)-r*sin(theta);
    let d=select(vec4f(1e6),dx*dx+dy*dy,candidates>=vec4f(0.));
    let core=p-vec2f(0.70710678,0.);
    var hit=vec4f(core,0.,dot(core,core));
    for(var i=0;i<4;i++) {
        if d[i]<hit.w {hit=vec4f(dx[i],dy[i],candidates[i],d[i]);}
    }
    return hit;
}

fn helianthusPetals(v:vec2f,k:f32,t:f32,beat:f32,aa:f32,sky:vec3f)->vec3f {
    let amber=vec3f(1.57,0.49,0.013);
    let lemon=vec3f(1.67,1.13,0.091);
    let scarlet=vec3f(0.87,0.077,0.003);
    let stem=vec3f(0.033,0.011,0.039);
    let r=length(v);
    let count=mix(34.,55.,k);
    let a=atan2(v.y,v.x);
    let bend=0.17*r+0.061*sin(3.*a+1.31*t)*sq(r);
    let azimuth=count*(0.5+(a+bend)/TAU)+0.13*k;
    let id=seedAt(vec2f(floor(azimuth)%count,k));
    let u=fract(azimuth)-0.5;
    let pitch=height(127.*id,0);
    let span=0.53+0.17*id-0.129*k+0.073*pitch;
    let axis=(r-0.47)/span;
    let flute=sin(31.71*u+4.37*axis+0.61*sin(31.*id+t));
    let width=sqrt(satur(axis*(1.-axis)))*(1.17-0.49*axis);
    let leaf=abs(u+0.071*axis*(id-0.5))-width;
    let tip=max(leaf*TAU*r/count,(axis-1.)*span);
    let light=pin(axis-0.79,0.23);
    let groove=pin(u,0.071)*smoothstep(0.09,0.67,axis);
    let wash=mix(scarlet,lemon,satur(0.21*axis+0.31*id+0.47*light));
    let rib=0.71+0.21*flute+0.17*pitch+0.23*beat;
    let curl=0.53+0.51*satur(1.-abs(u)*2.13)+0.31*u;
    let vein=(wash+amber*groove*0.31)*rib*sq(curl);
    let petal=mix(stem,vein,smoothstep(0.13,0.91,axis));
    let shadow=1.-0.67*pin(tip-0.019,0.023);
    return mix(petal,sky*shadow,smoothstep(-aa,aa,tip))+lemon*pin(tip,0.003)*(0.13+0.37*beat);
}

@fragment fn helianthus(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,204u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=q.p;
    let v=turn(p/helianthusTilt(),-helianthusAngle());
    let r=length(v);
    let aa=fieldPixel();
    let pan=tanh(p.x);
    let warm=vec3f(1.71,0.71,0.019);
    let light=vec3f(1.73,1.49,0.61);
    let blood=vec3f(0.731,0.041,0.003);
    let green=vec3f(0.11,0.53,0.019);
    let jade=vec3f(0.011,0.79,0.531);
    let blue=vec3f(0.041,0.21,0.59);
    let ink=vec3f(0.007,0.009,0.039);
    let kick=front(0u,vec4f(r*0.61),0.23,0.41,pan);
    let crack=front(2u,vec4f(abs(r-0.53)*0.81),0.31,0.37,pan);
    let flash=front(4u,vec4f(abs(p.x)*0.57),0.23,0.29,pan);
    var c=ink;
    let radius=0.611+0.013*s.poise.y;
    let rim=r-radius;
    if rim> -0.037 {
        let haze=weaveCloud(vec2f(p.x*2.71,p.y*2.31-0.13*t));
        let leaves=weaveCloud(vec2f(p.x*2.37+t*0.071,p.y*3.71)+haze);
        let shade=blue*sq(haze)*0.53+green*sq(leaves)*haze;
        c+=shade+light*dust(p*9.71-vec2f(0.069*t,0.23*t),t)*(0.53+flash);
        if r<1.39 {
            c=helianthusPetals(v,0.,t,crack,aa,c);
            c=helianthusPetals(v,1.,t,kick,aa,c);
        }
    }
    if rim<0.037 {
        let a=atan2(v.y,v.x);
        let count=23.+3.*cos(3.71*edition(209.));
        let seed=helianthusSeed(v*(count/radius),a);
        let index=seed.z;
        let id=seedAt(vec2f(index,23.7));
        let angle=TAU*fract(index*0.38196601125);
        let dist=sqrt(index+0.5)/count;
        let local=turn(seed.xy,-angle);
        let d=length(local*vec2f(0.91,1.071));
        let norm=sqrt(satur(1.-1.61*d*d));
        let shine=pin(length(seed.xy-vec2f(-0.19,0.17)),0.17);
        let seam=pin(local.y+0.071*local.x,0.091);
        let band=height(127.*satur(dist),0);
        let pitchEnergy=pitchLight(index%12.);
        let u=cos(13.*angle+4.31*dist-0.91*t);
        let w=cos(21.*angle-1.91*dist+1.37*t);
        let pulse=pin(1.-u,0.23)*(0.23+kick+0.31*pitchEnergy);
        let solar=pin(1.-w,0.19)*(0.29+flash+0.47*band);
        let shell=mix(ink,blood,0.039+0.57*dist*id);
        let dye=mix(shell,green,0.31*id*dist);
        let colour=dye+warm*solar+mix(jade,blue,id)*pulse;
        let hue=colour*sq(norm)*(0.41+0.37*id+0.31*seam);
        let star=light*shine*sq(id)*(0.41+crack+pitchEnergy);
        let depth=1.-smoothstep(0.73,0.951,d);
        let floret=ink+(hue+star)*depth;
        let pollen=smoothstep(0.73,1.07,dist)*pin(d-0.41,0.113);
        let heart=floret+warm*pollen*(0.53+flash);
        let mask=smoothstep(-0.021,0.019,rim);
        c=mix(heart,c,mask)+light*pin(rim,0.004)*sq(id)*(0.31+crack);
    }
    return expose(q,c);
}
