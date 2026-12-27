// A floating fossil. Fix the hinge to the quadrate, move the mandible
// as one rigid body and share the gape between the two jaws by tipping
// the cranium upward. The teeth clear one another over this full arc.
fn tyrantGape()->f32 {
    let breath=0.5+0.5*cos(1.19*s.orbit.x+0.91*edition(224.));
    let attack=front(0u,vec4f(0.13),0.27,0.41,0.);
    let opening=0.27*breath+0.41*s.lead.w+0.31*s.gesture.z+0.39*attack;
    return 0.217+0.323*satur(opening);
}
fn tyrantFold(x:f32,z:f32,note:f32)->Fold {
    let accent=0.11*cos(5.31*x+0.47*s.orbit.x);
    let y=-0.739+accent-0.49*z+0.33*note+0.13*x;
    return Fold(vec2f(x*(1.73+0.39*z),y),0.49-0.29*z,1.79*x-1.57*z);
}
fn tyrantOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let x=2.*u-1.;
    let y=-0.731+0.13*k+0.31*note+0.119*cos(5.31*x+0.47*s.orbit.x);
    return vec2f(1.73*x,y+0.13*x+scatter);
}
fn tyrantTurn(j:Joint,key:vec3u)->Joint {
    let t=s.orbit.x;
    let gape=tyrantGape();
    var v=j;
    if key.x==1u {
        let hinge=vec2f(0.891,-0.159);
        v.p=vec3f(turn(j.p.xy-hinge,gape)+hinge,j.p.z);
        v.n=vec3f(turn(j.n.xy,gape),j.n.z);
    }
    let phase=0.377*t+1.379*edition(224.);
    let yaw=-0.139+0.661*sin(phase)+0.139*s.pose.x;
    let pitch=0.103+0.173*sin(0.53*t+1.09)+0.071*s.pose.y;
    let lift=-0.351*gape-0.053+0.073*cos(0.71*t);
    v=rotateJoint(v,vec3f(0.,0.,lift));
    v=rotateJoint(v,vec3f(pitch,yaw,0.));
    v.p*=0.831;
    v.p.y+=0.079+0.043*sin(0.713*t+phase);
    let u=satur(0.5+0.43*j.p.x);
    v.glow=height(127.*u,0)+0.43*front(2u,vec4f(0.27*u),0.23,0.37,0.);
    return v;
}

// Mineral deposits fix bands of silica, iron and azurite in place as
// the light moves across the ridges. Enamel has a much narrower sheen.
fn tyrantSkin(x:CarvedCorner,n:vec3f,r:vec3f,rim:f32)->vec3f {
    let p=x.local;
    let dark=vec3f(0.011,0.003,0.017);
    let cobalt=vec3f(0.013,0.061,0.171);
    let lapis=vec3f(0.031,0.691,0.791);
    let rust=vec3f(0.731,0.071,0.019);
    let amber=vec3f(1.37,0.613,0.093);
    let ivory=vec3f(1.31,1.17,0.89);
    let t=s.orbit.x;
    let level=x.aura;
    let key=satur(0.31+dot(n,vec3f(-0.47,0.61,0.473)));
    let broad=pin(r.y-0.531*r.x-0.617,0.23);
    let blue=pin(r.x-0.71,0.19)*lapis;
    let flash=pin(r.y+0.49*r.z+0.47,0.071);
    let plane=dot(p,vec3f(7.91,21.71,-13.37));
    let relief=sin(59.37*p.x+13.73*p.z)*cos(41.93*p.y-19.73*p.z);
    let warp=sin(17.37*p.z+2.91*sin(11.17*p.y))+0.41*relief;
    let sediment=0.5+0.5*cos(plane+3.71*warp+1.13*cos(13.57*p.x));
    let fault=sin(3.11*plane+1.37*warp+2.17*sin(17.73*p.z));
    let pores=seedAt(floor(vec2f(p.x-p.z,p.y+p.z)*173.));
    let crack=pin(fault,0.153)*(0.51+0.49*sediment);
    let vein=pin(warp+0.71*sin(plane),0.103);
    let inner=mix(cobalt,rust,0.19+0.47*sediment);
    let rock=mix(amber,ivory,sq(sediment));
    let light=ivory*broad+0.671*blue+amber*flash;
    let hollow=0.47+0.53*smoothstep(0.037,0.27,abs(p.z)+0.41*max(0.,p.y));
    let depth=hollow*(0.113+0.887*smoothstep(-0.37,0.51,x.pos.z));
    let luster=(0.47+0.41*level)*pin(r.x+0.27*r.y-0.67,0.119);
    let band=pin(1.71*p.x+p.y-1.47*cos(0.91*t),0.173);
    let highlight=0.31*rim+0.411*vein+1.79*band*crack;
    if x.finish==6u {
        let glaze=0.57+0.17*sediment+0.091*pores;
        let enamel=mix(lapis,ivory,0.39+0.57*key);
        return dark+depth*(enamel*glaze*(0.31+key)+light*(0.37+luster)+0.39*rim*lapis);
    }
    if x.finish==0u {return cobalt+0.49*light+amber*rim;}
    let shade=0.51+0.23*pores+0.21*relief-0.391*crack;
    let fill=inner*(0.39+0.21*level)+rock*sq(key)*shade;
    let fossil=fill+light*(0.081+0.23*shade+luster*vein);
    return dark+depth*fossil+lapis*highlight*(0.23+0.47*level+0.19*s.kit.z);
}

@fragment fn tyrant(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,219u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let pan=tanh(p.x);
    let hit=front(0u,vec4f(0.37*abs(p.x)),0.27,0.37,pan);
    let clap=front(2u,vec4f(0.39*abs(p.y)),0.31,0.43,pan);
    let hat=front(4u,vec4f(0.21*length(p)),0.33,0.39,pan);
    let level=height(127.*(0.5+0.451*pan),0);
    let dark=vec3f(0.007,0.003,0.021);
    let night=vec3f(0.013,0.071,0.137);
    let red=vec3f(0.791,0.017,0.029);
    let iron=vec3f(0.151,0.017,0.037);
    let yellow=vec3f(1.51,0.37,0.039);
    let white=vec3f(1.73,1.49,1.19);
    let horizon=-0.47+0.039*s.pose.y;
    let h=p.y-horizon;
    let mist=weaveCloud(vec2f(1.77,2.91)*p+vec2f(0.131*t,-0.097*t));
    let cloud=weaveCloud(4.13*p+2.71*mist+0.071*t);
    let smoke=weaveCloud(9.17*p+3.17*cloud+0.073*t);
    let fire=0.17+0.47*hit+0.31*clap+0.53*level;
    let back=pin(h,0.39+0.17*mist);
    let gas=sq(cloud+0.17*smoke);
    var c=dark+night*(0.17+gas);
    c+=red*gas*(0.131+back)*(0.41+fire);
    c+=yellow*pin(h,0.131)*sq(mist)*(0.73+fire);
    // Two showers cross different layers of ash.
    let ray=turn(p,-0.931-0.17*sin(0.13*t));
    for(var i=0;i<2;i++) {
        let v=f32(i);
        let uv=ray*vec2f(9.17+7.71*v,0.79+0.39*v)+vec2f(0.,t*(0.53+0.39*v));
        let id=seedAt(floor(uv));
        let w=fract(uv)-vec2f(0.19+0.61*id,0.11);
        let head=pin(w.x,0.051)*pin(w.y,0.017);
        let tail=pin(w.x,0.061)*pin(w.y,0.23)*smoothstep(0.,0.013,w.y);
        let fade=smoothstep(0.,0.11,fract(uv.y))*(1.-smoothstep(0.59,0.97,fract(uv.y)));
        let heat=smoothstep(0.67,0.97,id)*fade*(0.071+0.29*hat+0.21*level);
        c+=heat*(head*white+tail*yellow);
    }
    let hills=weaveCloud(vec2f(3.71*p.x-0.073*t,3.11));
    let ridge=0.47*hills-0.231;
    let cut=1.-smoothstep(-0.013,0.037,h-ridge);
    c=mix(c,dark+iron*gas*(0.29+0.41*back),cut);
    let flow=weaveCloud(p*vec2f(4.37,17.71)+0.43*t+2.37*smoke);
    let fault=pin(flow-0.59,0.037);
    c+=red*cut*fault*sq(hills)*(0.21+fire);
    c+=yellow*dust(11.71*p-vec2f(0.17,0.57)*t,t)*(0.49+hat);
    return expose(q,inlay(p,219u,c));
}
