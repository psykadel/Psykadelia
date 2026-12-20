// A seed clock at night. Each tuft has one opportunity to leave during
// four seconds of music. Carry the exact strength of the note that freed
// it until the end of its flight, then grow it back inside the globe.
fn zephyrDirection()->f32{
    return select(1.,-1.,u32(edition(100.))%2u==1u);
}
fn zephyrRoot()->vec2f{
    let t=s.orbit.x;
    let phase=0.421*t+edition(100.)*2.119;
    return vec2f(-0.461+0.123*cos(phase)+0.089*s.poise.x,
                 0.125+0.061*sin(0.59*phase)+0.093*s.poise.y);
}
fn zephyrAxis(i:f32)->vec3f{
    let y=1.-1.8*(i+0.5)/112.;
    let a=2.39996323*i;
    let r=sqrt(1.-y*y);
    return vec3f(cos(a)*r,y,sin(a)*r);
}
fn hangSeed(v:vec3f,axis:vec3f,up:vec3f)->vec3f{
    let turnAxis=cross(axis,up);
    let side=cross(turnAxis,v);
    return v+side+cross(turnAxis,side)/(1.+dot(axis,up));
}
fn driftSeed(input:Joint,key:vec3u)->Joint{
    var j=input;
    let i=f32(key.y);
    let t=s.orbit.x;
    let root=zephyrRoot();
    let note=pitchLight(i);
    let series=edition(100.);
    if key.x!=0u {
        let axis=zephyrAxis(i);
        let wind=seedAt(vec2f(i+3.31,series+1.));
        let offset=seedAt(vec2f(i+11.39,2.731));
        let one=fract(0.113*i+0.517);
        let kick=front(0u,vec4f(0.33+0.317*axis.x),0.31,0.417,axis.x);
        let pulse=0.113*note+0.091*kick+0.071*s.diction.y;
        let sway=0.17*sin(t*0.661+0.291*series)+0.079*s.poise.w;
        let turnHead=0.137*t+0.511*series;
        let angles=vec3f(0.087*cos(0.37*t),turnHead,sway);
        let stem=pose(axis,angles.x,angles.y,angles.z);
        j=rotateJoint(j,angles);
        j.p+=stem*(length(input.p)-0.123)*pulse;
        j.glow=0.13+0.471*note+0.417*kick;
        if wind>0.691 && s.transport.w>=0.5 {
            // Subtracting the moving cursor from the lag inside
            // sampleHistory holds a fixed row, even as the ring wraps.
            let slot=f32((key.y*73u)%240u);
            let age=(s.transport.x+s.transport.y+240.-slot)%240.;
            let u=age/240.;
            let launch=sampleHistory(0.13+0.769*one,age+1.);
            if launch>0.101 && u<0.97 {
                let velocity=0.34+0.57*offset+0.73*launch;
                let bend=smoothstep(0.,0.43,u);
                let fade=1.-smoothstep(0.549,0.707,u);
                let rejoin=smoothstep(0.721,0.967,u);
                let fly=select(1.,0.,u>0.713);
                let anchor=stem*(0.119+0.411*fly);
                let floatTime=min(0.711,u);
                let tilt=0.417*sin(0.673*t+57.1*one)+0.27*offset;
                let hang=smoothstep(-0.69,-0.281,stem.y);
                let rise=normalize(vec3f(tilt*hang,1.,0.219*hang*cos(t+31.*one)));
                let up=normalize(mix(stem,rise,bend*fly));
                let breeze=vec3f(2.371*velocity*floatTime,
                       (0.591+0.511*offset)*floatTime-0.47*floatTime*floatTime
                           +0.129*bend*sin(1.771*t+27.*wind),
                       bend*(offset-0.57));
                // The umbrella flares as the fruit lifts, then hangs
                // below the moving air instead of rolling with the head.
                let q=j.p-anchor;
                let along=stem*dot(q,stem);
                let spread=q+bend*fly*(0.53*(q-along)-0.19*along);
                j.p=anchor+fly*breeze+(fade+rejoin)*hangSeed(spread,stem,up);
                j.n=hangSeed(j.n,stem,up);
                j.glow+=fade*bend*(0.93+0.71*launch);
            }
        }
    }
    j.p+=vec3f(root*(1.-0.249*j.p.z),0.);
    return j;
}

fn zephyrPearl(x:CarvedCorner,c:vec3f,rim:f32)->vec3f{
    let gold=vec3f(1.573,0.773,0.139);
    let teal=vec3f(0.039,0.71,0.617);
    let pink=vec3f(0.881,0.131,0.31);
    let depth=smoothstep(-0.551,0.31,x.pos.z);
    let light=0.451+0.549*depth;
    let face=0.5+0.5*cos(3.17*x.local.z+0.619*s.orbit.x+1.41*x.local.y);
    let pearl=mix(teal,pink,face);
    if x.finish==6u {
        // A drop of light on the ends of the bristles. The rest radius
        // follows each seed even after it has drifted off the flower.
        let tips=smoothstep(0.549,0.591,length(x.local));
        let silk=mix(pearl,vec3f(0.249,0.511,1.931),0.73*tips);
        let sheen=(0.91+1.73*tips)*(0.681+0.831*x.aura);
        return light*(0.331+sheen*silk+0.679*x.aura*gold+0.29*rim);
    }
    if x.finish==3u {
        return light*(0.141+pearl*(0.419+1.59*x.aura)+gold*rim*0.193);
    }
    if x.finish==1u {return light*(0.317*c+0.391*gold)*(0.417+x.aura);}
    return c*0.51+0.11*teal*rim;
}

fn zephyrBreeze(x:f32,z:f32,note:f32)->vec2f{
    let root=zephyrRoot();
    let t=s.orbit.x;
    let wind=zephyrDirection();
    let arc=0.391*sin(x*2.41-0.339*t+1.21*z);
    let f=smoothstep(-0.51,0.791,x);
    let height=mix(root.y-0.519+0.19*arc,0.019+arc,f);
    let curl=0.083*sin(7.91*x-1.33*t+4.73*z);
    return vec2f(1.489*x*wind,height+curl+0.83*note-0.239*z);
}
fn zephyrFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(zephyrBreeze(x,z,note),0.879-0.319*z+0.041*x,1.6*x+0.97*z);
}
fn zephyrOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return zephyrBreeze(2.*u-1.,0.79*k,0.23*note+scatter);
}

fn zephyrMeadow(p:vec2f,t:f32,rate:f32)->vec2f{
    let u=turn(p,0.199*rate)*rate-vec2f(0.171,0.039)*t;
    let cell=floor(u);
    let key=seedAt(cell);
    let v=fract(u)-0.5+0.449*(fract(key*vec2f(57.31,29.71))-0.5);
    let r=length(v);
    let size=0.059+0.179*fract(key*41.347);
    let blur=1.-smoothstep(0.27*size,size+0.091,r);
    let edge=abs(fract(u)-0.5);
    let alpha=1.-smoothstep(0.369,0.499,max(edge.x,edge.y));
    return vec2f(blur,0.33*pin(r-size,0.043))*smoothstep(0.631,1.,key)*alpha;
}
fn zephyrGrass(p:vec2f,t:f32)->vec2f{
    let y=max(0.,p.y+0.997);
    if y<=0. || y>=0.652 {return vec2f(0.);}
    let wind=0.17*y*(0.71+sin(2.13*p.x-0.737*t));
    let u=16.7*(p.x-wind)+0.319*t;
    let id=seedAt(vec2f(floor(u),7.91));
    let limit=0.573*sq(id)+0.079;
    let h=satur(y/limit);
    let bow=0.33*sin(h*2.91)*cos(6.21*id);
    let x=abs(fract(u)-0.5+bow);
    let w=0.169*(1.-h);
    let soft=smoothstep(0.,0.073,y)*(1.-smoothstep(0.81,1.,h))*(1.-smoothstep(0.371,0.499,abs(fract(u)-0.5)));
    return vec2f(1.-smoothstep(w,w+0.131,x),pin(x-w,0.061)*id)*soft;
}
@fragment fn zephyr(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,95u);
    if q.gain<=0. {return vec4f(0.);}
    let p=vec2f(q.p.x*zephyrDirection(),q.p.y);
    let root=zephyrRoot();
    let t=s.orbit.x;
    let d=length(p-root);
    let opal=vec3f(0.039,0.717,0.539);
    let gold=vec3f(1.739,0.793,0.141);
    let blue=vec3f(0.031,0.071,0.317);
    let cloud=weaveCloud(2.417*p-vec2f(0.093,0.029)*t);
    let near=zephyrMeadow(p+0.073*cloud,t,3.297);
    let far=zephyrMeadow(p+0.033*cloud,t,6.39);
    let rays=sin(19.*p.y+2.317*p.x+2.9*cloud);
    let breeze=pin(p.y-0.39+0.137*rays,0.67);
    var c=blue*0.21*cloud;
    c+=opal*sq(cloud)*breeze*(0.34+0.271*s.poise.z+0.139*rays);
    c+=opal*0.37*(near.x+near.y)+gold*0.193*(far.x+far.y);
    c+=gold*(0.29+0.179*s.lead.y)*pin(d,0.23);
    c+=opal*pin(d-0.59,0.131)*(0.067+0.091*radialWake(d));
    c=inlay(p,95u,c);
    let blades=zephyrGrass(p,t);
    let ground=1.-smoothstep(-0.937,-0.671,p.y+0.071*cloud);
    c=mix(c,blue*(0.017+0.147*cloud),max(ground,0.869*blades.x));
    c+=opal*blades.y*0.107*cloud+gold*pin(p.y+0.431,0.347)*cloud*0.019;
    let pollen=dust(p*11.07-vec2f(0.53,0.29)*t,t);
    c+=gold*pollen*(0.57+s.kit.z);
    return expose(q,c/(1.+0.29*c));
}
