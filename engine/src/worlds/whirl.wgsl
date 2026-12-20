// The ankle turns four times while the hem wave and reflected ripples
// make one and three turns. Wrap only when all three have come home.
fn samaraQuarter()->f32{
    return TAU*fract(s.wheel.x/48.)+0.25*(0.517*s.orbit.x+3.41*edition(125.));
}
fn samaraSpin()->f32{
    return 4.*samaraQuarter();
}
// The grounded ankle is on the axis. A lifted foot steps around it.
// The heavier outer folds lag slightly behind the fast-moving waist.
fn samaraDance(input:Joint,key:vec3u)->Joint{
    var j=input;
    let t=s.orbit.x;
    let p=input.p;
    let side=select(-1.,1.,key.y>0u);
    let swing=samaraSpin();
    if key.x==1u {
        let r=length(p.xz);
        let u=smoothstep(0.151,0.861,r);
        let flare=satur(0.311+0.213*sin(t*0.711)+0.27*s.lead.y+0.471*s.rhythm.y)-0.5;
        let a=-0.37*flare*u;
        let foot=turn(p.xz,a)*(1.+0.277*u*flare);
        let ring=atan2(foot.y,foot.x);
        let y=p.y+(0.233*flare+0.051*sin(3.*ring+swing))*u;
        j.p=vec3f(foot.x,y,foot.y);
        let n=turn(j.n.xz,a);
        j.n=vec3f(n.x,j.n.y,n.y);
        let spread=front(0u,vec4f(0.091+0.611*u),0.273,0.673,cos(ring+swing));
        let note=sampleHistory(0.5+0.49*cos(ring),27.*u);
        j.glow=0.87*spread+0.571*note;
    }else if key.x==2u || key.x>=4u {
        let pivot=select(vec3f(-0.167,0.491,0.009),vec3f(0.111,0.473,0.013),key.y>0u);
        let lift=satur(0.371+0.319*sin(0.419*t+side)+0.23*s.lead.y+0.113*s.poise.x)-0.5;
        let a=select(-0.041-0.29*lift,0.201+0.49*lift,key.y>0u);
        if key.x==2u {
            j.p-=pivot;
            j=rotateJoint(j,vec3f(0.,0.,a));
            j.p+=pivot;
            j.glow=0.271+0.83*front(4u,vec4f(length(p-pivot)),0.271,0.391,side);
        }else{
            // The tassels follow the wrist with a lag that increases
            // along their length. Higher notes sweep out to the tips.
            let lane=f32(key.x-4u);
            let u=f32(key.z)/255.;
            let lag=(1.317+0.079*lane)*u;
            let cadence=0.191*sin(6.17*u-0.731*t+1.193*lane);
            let note=sampleHistory(0.27+lane*0.113,41.*u);
            let trace=0.119*sin(9.17*u+swing+0.39*lane);
            j=rotateJoint(j,vec3f(0.,lag,0.));
            j.p-=pivot;
            j=rotateJoint(j,vec3f(0.,0.,a));
            j.p+=pivot;
            j.p.y+=u*(trace+0.21*cadence+0.137*note);
            j=rotateJoint(j,vec3f(0.,-lag,0.));
            j.glow=0.437+note+front(4u,vec4f(0.517*u),0.273,0.317,side);
        }
    }else if key.x==3u {
        let u=smoothstep(-0.01,0.8,-p.y);
        j.p.z+=0.257*sin(2.*swing)*u;
        j.p.y+=0.039*cos(2.*swing)*u;
    }else{
        j.glow=0.17+0.417*s.lead.z+0.527*s.chord.w;
    }
    j.p.x-=0.013;
    j=rotateJoint(j,vec3f(0.,swing,0.));
    j=rotateJoint(j,vec3f(0.107*sin(0.311*t),0.,0.051*s.poise.w));
    j.p*=0.951;
    // Pass the ends behind the veil as they sweep across the face. Move
    // them along the view ray, keeping the projected curve continuous.
    if key.x>=4u {
        let u=f32(key.z)/255.;
        let w=1.-0.249*j.p.z;
        let d=(j.p.xy/w-vec2f(0.,0.651))*vec2f(1.,0.817);
        let tuck=(1.-smoothstep(0.143,0.291,length(d)))*smoothstep(0.047,0.237,u);
        let z=mix(j.p.z,-0.73,tuck);
        j.p=vec3f(j.p.xy*((1.-0.249*z)/w),z);
    }
    return j;
}

fn samaraSilk(x:CarvedCorner,rim:f32,r:vec3f)->vec3f{
    let t=s.orbit.x;
    let p=x.local;
    let shade=vec3f(0.021,0.011,0.073);
    let blue=vec3f(0.041,0.137,0.737);
    let silk=vec3f(0.71,0.977,1.417);
    let opal=vec3f(0.071,1.117,1.371);
    let rose=vec3f(1.397,0.083,0.19);
    let gold=vec3f(1.741,0.821,0.233);
    let shift=0.5+0.5*sin(0.417*t+3.117*p.z+1.17*r.y);
    let light=pin(r.y+0.379*r.x-0.519,0.217);
    let gleam=pin(r.z-0.871,0.089);
    let edge=0.169+0.337*light+0.417*rim;
    let fire=0.371*gleam+0.219*rim+x.aura;
    if x.finish==5u {
        let dye=mix(rose,opal,0.5+0.5*sin(4.13*p.x+3.91*p.z+0.719*t));
        let light=0.191+0.397*rim+0.291*gleam+0.711*x.aura;
        return mix(dye,gold,0.21)*light+silk*sq(x.aura)*0.279;
    }
    if x.finish==7u {
        let u=length(p.xz);
        let a=atan2(p.z,p.x)-1.13*u;
        let folds=sin(11.*a+1.71*u);
        let fold=0.51+0.471*folds;
        let thread=sin(31.*a+1.97*folds+3.31*u);
        let damask=pin(sin(21.91*u+2.73*folds),0.271);
        let hem=pin(sin(4.91*PI*u+0.17*folds),0.119);
        let brocade=pin(thread+0.417*folds,0.239);
        let dye=mix(blue,rose,0.37+0.31*sin(1.73*u+7.*a+0.43*t));
        let pearl=mix(silk,opal,shift);
        let tone=mix(dye,pearl,0.39*fold+0.471*light);
        let shadeCloth=0.237+0.317*fold+0.231*rim+0.597*x.aura;
        let border=hem+0.59*damask*brocade;
        return tone*shadeCloth+gold*border*(0.491+fire)+pearl*0.19*fire;
    }
    if x.finish==6u {return mix(blue,silk,0.593+0.317*shift)*(edge+0.673*fire);}
    if x.finish==1u {return gold*(edge+0.819*fire)+silk*gleam*0.391;}
    if x.finish==3u || x.finish==4u {return mix(opal,rose,shift)*(0.911+fire)+gold*gleam;}
    if x.finish==2u {
        let stripe=pin(sin(39.1*p.x+7.*p.z-3.1*p.y),0.33);
        return mix(blue,opal,stripe)*(edge+0.39*fire);
    }
    if x.finish==0u {return shade+gold*rim*0.377+blue*(0.17*light+0.31*gleam);}
    return mix(blue,rose,shift)*(0.473*edge+0.391*fire)+opal*0.129*rim;
}

fn samaraHem(x:f32,z:f32,note:f32)->vec2f{
    let step=samaraSpin();
    let a=PI*x+step+z*1.73;
    let wave=sin(3.*a-step+0.911*z);
    let r=1.063-0.411*z+0.101*wave+0.611*note;
    let h=0.143*sin(2.*a-samaraQuarter())+0.073*wave+0.31*z;
    return vec2f(r*cos(a),-0.597+r*0.197*sin(a)+h-0.47*note);
}
fn whirlFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(samaraHem(x,z,note),0.93-0.291*z,2.73*x+4.13*z);
}
fn whirlOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return samaraHem(2.*u-1.,0.781*k,0.319*note+scatter);
}

@fragment fn whirl(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,120u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let air=weaveCloud(p*vec2f(2.93,1.317)+0.137*t);
    let up=p-vec2f(0.,0.27);
    let a=atan2(up.y,up.x);
    let d=length(up);
    let b=sin(7.*a-0.231*t+2.371*d);
    let halo=pin(d-0.673-0.079*b,0.137);
    let lamp=pin(d,0.573);
    let sky=vec3f(0.017,0.011,0.079);
    let blue=vec3f(0.129,0.131,0.677);
    let pink=vec3f(0.873,0.029,0.139);
    let gold=vec3f(1.517,0.731,0.117);
    let veil=sin(11.31*p.x+3.1*air-1.13*p.y+0.317*t);
    let pleat=pin(veil,0.31);
    let lift=smoothstep(-0.831,0.731,p.y);
    let cove=pin(sin(23.*a+11.37*d+0.617*t),0.19);
    let sun=mix(pink,gold,air);
    var c=sky+blue*sq(air)*(0.27+pleat)*lift;
    c+=sun*(0.173+cove*0.239+s.lead.y*0.271)*halo;
    c+=gold*lamp*sq(air)*(0.31+0.437*s.chord.w);
    let floor=vec2f(p.x,(p.y+0.787)*4.137);
    let dist=length(floor);
    let line=pin(sin(23.71*dist-3.*samaraQuarter()+3.711*air),0.137);
    let stage=pin(dist,1.113)*(1.-smoothstep(-0.719,-0.39,p.y));
    c+=mix(blue,gold,air)*stage*(0.27*line+0.137*radialWake(dist));
    c+=gold*dust(7.31*p-vec2f(0.07,0.21)*t,t);
    c=inlay(1.091*p,120u,c);
    c+=blue*0.37*stage*line;
    return expose(q,c/(1.+0.27*c));
}
