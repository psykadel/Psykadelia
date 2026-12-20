// Five tiers hang from the same spindle. A shift in the harmony opens
// the intervals between floors. Each gallery turns at a different rate.
fn pagodaAxis()->vec2f{
    let t=s.orbit.x;
    let w=0.213*t+1.731*edition(106.);
    return vec2f(0.19*cos(w)+0.051*s.pose.x,0.117+0.053*sin(2.*w)+0.033*s.poise.y);
}
fn pagodaTurn(input:Joint,key:vec3u)->Joint{
    var j=input;
    let t=s.orbit.x;
    let seed=edition(106.)*2.399;
    let id=key.x;
    let row=select(select(f32(key.y),0.,id==2u),4.,id==3u || id==6u);
    let level=row-2.;
    let wave=front(0u,vec4f(0.079+0.113*row),0.233,0.631,0.);
    let breath=0.5+0.5*sin(0.391*t+seed);
    let rise=clamp(0.019+0.037*sq(breath)+0.061*s.chord.w+0.031*s.poise.z,0.009,0.141);
    let unfold=0.139*sin(0.31*t+seed)+1.87*rise;
    let wind=0.197*t+seed;
    let yaw=wind+level*unfold+0.193*sin(0.411*t+row+seed);
    let pitch=0.177*cos(0.37*t+seed)+0.119*s.poise.y-0.171;
    j.glow=0.093+0.43*wave;
    if id==0u {
        j.p.y+=(j.p.y+0.083)*(4.*rise/1.56);
    }else{
        if id==4u {
            // Same upturned hip and fulcrum as in the sculpture.
            let corner=key.z;
            let side=select(1.,-1.,corner==0u || corner==3u);
            let reach=0.591-0.061*row;
            let foot=array<f32,5>(-0.681,-0.389,-0.121,0.133,0.373);
            let height=foot[u32(row)]+0.24-0.018*row;
            let pivot=vec3f(reach*side,height,select(1.,-1.,corner>1u)*reach);
            let ring=front(4u,vec4f(0.081+0.153*row),0.241,0.447,side);
            let swing=0.217*sin(t*2.11+0.63*row+f32(corner))+0.41*ring*side;
            j.p-=pivot;
            j=rotateJoint(j,vec3f(swing*side,0.,swing));
            j.p+=pivot;
            j.glow+=0.713*ring;
        }else if id==5u {
            j.glow+=1.83*pitchLight(f32(key.z)+row*5.);
        }else if id==6u {
            j.glow+=pitchLight(f32(key.y))+s.lead.y;
        }
        j=rotateJoint(j,vec3f(0.,yaw,0.));
        j.p.y+=level*rise;
    }
    j=rotateJoint(j,vec3f(pitch,0.,0.057*cos(wind)));
    j.p*=0.641-0.71*rise+0.039*cos(0.419*t+seed);
    // Use the full projection height even when the tower drifts.
    j.p=vec3f(j.p.xy*1.239,j.p.z);
    return j;
}

fn pagodaGlaze(x:CarvedCorner,c:vec3f,rim:f32,r:vec3f)->vec3f{
    let p=x.local;
    let brass=vec3f(1.671,0.557,0.089);
    let pool=vec3f(0.011,0.71,0.87);
    let night=vec3f(0.031,0.019,0.149);
    if x.finish==1u {return c*0.897+brass*(0.117+rim)+pool*0.617*x.aura;}
    if x.finish==3u {return pool*(0.47+2.713*x.aura)+brass*0.51*rim;}
    if x.finish==4u {return brass*(0.31+1.38*x.aura);}
    if x.finish==8u {
        let radius=max(abs(p.x),abs(p.z));
        let wave=sin(157.*radius+3.71*p.y);
        let tiles=pin(wave+0.43,0.29);
        let light=pin(r.x+0.53*r.z-0.19*sin(0.317*s.orbit.x),0.231);
        let sky=mix(night,pool,0.263*tiles+0.417*light+0.173*rim);
        let back=smoothstep(-0.319,0.391,x.normal.y);
        let gilt=brass*(0.213+0.991*x.aura)*tiles;
        return (sky+gilt+0.211*c+pool*x.aura)*(0.43+0.671*back)+pool*rim*0.17;
    }
    return 0.411*c+pool*0.137*rim;
}

fn pagodaCloud(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let d=abs(x);
    let roller=sin(8.47*x+0.531*t-4.31*z);
    let terrace=0.231+0.49*sq(sin(3.19*d-0.439*t));
    let swell=smoothstep(0.11,0.931,d);
    let y=-0.713+0.109*roller+0.079*cos(5.13*x-0.317*t);
    let mist=swell*(terrace+0.147*roller+0.319*z);
    let span=1.541+0.081*sin(3.81*x+0.61*t)+0.123*z;
    return pagodaAxis()*vec2f(0.39,0.311)+vec2f(span*x-0.291*note*x,y+mist+0.891*note-0.293*z);
}
fn pagodaFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(pagodaCloud(x,z,note),0.91-0.239*z,4.17*x+1.11*z);
}
fn pagodaOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return pagodaCloud(2.*u-1.,k*0.39,0.249*note+scatter);
}

// Ink peaks emerge in three distances. Vertical grain fades into a
// separate crosswind so the saddles disappear before the crags.
fn pagodaStone(p:vec2f)->f32{
    let q=mat2x2f(1.62,1.23,-1.23,1.62)*p+vec2f(11.13,13.72);
    return 0.537*noise2(p)+0.264*noise2(q)+0.0995;
}
fn pagodaPeaks(p:vec2f,k:f32,light:vec3f,sky:vec3f)->vec3f{
    let t=s.orbit.x;
    let pan=0.427*sin(0.193*t+edition(106.))*(0.49+k);
    let x=p.x*(1.53-0.631*k)+pan+3.47*k;
    let distance=abs(p.x-0.173*sin(0.211*t));
    let steep=smoothstep(0.39,1.467,distance);
    let cliff=pagodaStone(vec2f(x*1.9,k*11.37));
    let edge=noise2(vec2f(x*17.1,p.y*4.1));
    let mist=noise2(p*vec2f(1.27,13.31)+vec2f(0.12*t,k));
    let top=0.511-0.931*k+0.671*steep+1.213*(cliff-0.691)+0.101*edge;
    let cut=p.y-top;
    let cloud=pin(0.031+p.y+0.431*k+0.309*mist-0.331*steep,0.211);
    let vapor=light*cloud*sq(mist)*(0.441-0.211*k);
    if cut>0.019 {return sky+vapor;}
    let peak=1.-smoothstep(-0.017,0.019,cut);
    let crag=pagodaStone(vec2f(17.41*x+0.73*p.y,p.y*3.1));
    let ridge=pin(cut,0.039)*sq(crag);
    let black=vec3f(0.011,0.013,0.049);
    let lapis=vec3f(0.031,0.151,0.331);
    let rock=mix(lapis,black,k)*(0.417+0.93*crag+0.313*edge);
    let glaze=light*(0.179*ridge+0.29*sq(1.-k)*crag*crag);
    return mix(sky,rock+glaze,peak)+vapor;
}

@fragment fn pagoda(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,101u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=q.p;
    let seed=edition(106.)*2.399;
    let d=p-pagodaAxis();
    let r=length(d);
    let drift=0.153*cos(t*0.31+seed);
    let silk=vec2f(2.713*p.x+t*0.067+seed,4.119*p.y+drift);
    let cloud=weaveCloud(silk+0.227*noise2(silk*2.13));
    let vapour=weaveCloud(2.31*silk+vec2f(0.093*t,cloud));
    let shaft=pin(d.x+0.187*drift+0.171*cloud,0.271+0.411*r);
    let brass=vec3f(1.413,0.491,0.113);
    let dusk=vec3f(0.293,0.041,0.331);
    let blue=vec3f(0.047,0.171,0.441);
    let light=mix(brass,vec3f(1.347,0.911,0.673),0.671*cloud);
    let sky=mix(blue,dusk,cloud)+light*(0.219+0.719*shaft)*sq(vapour+0.21);
    var c=pagodaPeaks(p,0.,light,sky);
    c=pagodaPeaks(p,0.49,light,c);
    c=pagodaPeaks(p,1.,light,c);
    let ray=vec2f(p.x-0.171*sin(0.31*t+seed),p.y);
    let stream=pin(noise2(vec2f(ray.x*9.71+0.71*cloud,seed+0.17*t))-0.537,0.081);
    let wake=radialWake(r);
    let flare=light*shaft*(0.291+0.173*stream+0.17*wake)*pin(d.y-0.39,0.471);
    let jet=d.y-0.557-0.31*sin(2.3*d.x+t*0.113+seed)+0.327*cloud;
    let brush=pin(jet+0.101*vapour,0.031)+0.57*pin(jet-0.177*vapour,0.071);
    let curve=pin(jet-0.171,0.371)*sq(vapour)*shaft;
    c+=light*(0.211+0.171*s.lead.z)*brush*sq(vapour);
    c+=mix(dusk,light,stream)*curve*(0.31+0.891*s.chord.w);
    c=inlay(d*1.239,101u,c+flare);
    let canal=pin(p.y+0.679+0.391*(cloud-0.5),0.119);
    c+=blue*canal*sq(0.431+vapour);
    let afloat=p*10.137-vec2f(0.131*t+drift,0.473*t);
    let ash=dust(afloat,t)+0.431*dust(afloat*1.871+0.13*t,t+19.);
    c+=light*(0.671+1.631*s.kit.z)*ash;
    return expose(q,c/(1.+0.317*c));
}
