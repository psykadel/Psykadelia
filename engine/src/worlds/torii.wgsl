// Tide at Miyajima. The four smaller supports stand in front of and
// behind two camphor trunks. Project the timbers into the water a
// second time, breaking up the reflection with both stereo channels.
fn toriiSea()->f32 {
    return -0.349+0.031*s.pose.y+0.041*cos(0.23*s.orbit.x);
}
fn toriiFold(x:f32,z:f32,note:f32)->Fold {
    let u=x*(1.71+0.79*z);
    let y=toriiSea()-0.193-0.69*z+0.29*note;
    let wake=0.091*sin(2.73*u+s.orbit.x-3.71*z);
    return Fold(vec2f(u,y+wake),0.41+0.29*z,2.79*x+4.71*z);
}
fn toriiOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let x=2.*u-1.;
    let y=toriiSea()-0.191+0.091*sin(4.71*x+s.orbit.x);
    return vec2f(1.91*x,y+0.17*k+0.23*note+scatter);
}
fn toriiPlane(v:vec2f,rot:vec2f,z:f32)->vec2f {
    let x=(v.x*(1.-0.29*z*rot.x)-z*rot.y)/max(0.17,rot.x-0.29*v.x*rot.y);
    let d=1.+0.29*(x*rot.y-z*rot.x);
    return vec2f(x,(v.y-0.137)*d+0.137);
}
fn toriiPillar(v:vec2f,aux:bool,aa:f32,light:f32,sky:vec3f)->vec3f {
    let night=vec3f(0.009,0.004,0.013);
    let red=vec3f(1.53,0.059,0.007);
    let gold=vec3f(1.57,0.671,0.091);
    let halfWidth=select(0.117-0.031*v.y,0.049,aux);
    let spine=0.437-0.051*v.y;
    let knots=noise2(vec2f(9.71*v.y,sign(v.x)));
    let side=(abs(v.x)-spine+0.011*(knots-0.5))/halfWidth;
    let d=(abs(side)-1.)*halfWidth;
    let h=select(0.937,0.487,aux);
    let joint=max(d,v.y-h);
    let brace=pin(v.y-h+0.047,0.009)+pin(v.y-0.057,0.013);
    let grain=noise2(vec2f(31.*side+knots,11.71*v.y));
    let key=satur(0.37-0.79*side);
    let shine=pin(side+0.771,0.113);
    let wear=pin(v.y-0.139+0.021*grain,0.027);
    let wet=0.19+0.81*smoothstep(0.017,0.139,v.y+0.021*grain);
    let wood=red*(0.047+0.67*key+0.071*grain)*(0.57+0.39*light);
    let tint=0.37*shine+0.17*brace+0.091*wear;
    let post=night+wood*wet*(1.-0.67*brace)+gold*tint*light;
    let zero=min(joint,max(abs(v.y-h)-0.013,d-0.013));
    return mix(post,sky,smoothstep(-aa,aa,zero));
}
fn toriiGate(v:vec2f,rot:vec2f,aa:f32,power:f32,sky:vec3f)->vec3f {
    let ink=vec3f(0.007,0.003,0.017);
    let teal=vec3f(0.009,0.093,0.141);
    let red=vec3f(1.37,0.053,0.007);
    let gold=vec3f(1.67,0.791,0.141);
    let frontPost=toriiPlane(v,rot,0.301);
    let backPost=toriiPlane(v,rot,-0.301);
    let p=toriiPlane(v,rot,0.);
    let x=abs(p.x);
    let y=p.y;
    var c=toriiPillar(backPost,true,aa,power*0.57,sky);
    let crossBeam=max(abs(y-0.741)-0.043,x-0.669);
    let vermilion=red*(0.57+0.39*power);
    c=mix(vermilion*(0.53+0.31*pin(y-0.763,0.011)),c,smoothstep(-aa,aa,crossBeam));
    c=toriiPillar(p,false,aa,power,c);
    c=toriiPillar(frontPost,true,aa,power,c);
    // The shorter tie beams run perpendicular to the lintel.
    for(var i=0;i<2;i++) {
        let pos=select(-0.417,0.417,i==1);
        let z=(v.x*(1.+0.29*pos*rot.y)-pos*rot.x)/max(0.173,rot.y+0.29*v.x*rot.x);
        let h=(v.y-0.137)*(1.+0.29*(pos*rot.y-z*rot.x))+0.137;
        let tie=max(abs(h-0.411)-0.017,(abs(z)-0.431)*0.37);
        let slat=vermilion*(0.43+0.39*pin(h-0.417,0.007));
        let bolt=length(vec2f((z-0.317)*0.39,h-0.411));
        c=mix(slat,c,smoothstep(-aa,aa,tie))+gold*pin(bolt,0.011)*0.31*power;
    }
    let frame=max(abs(y-0.863)-0.091,x-0.043);
    let plaque=mix(ink,gold,pin(frame,0.007));
    c=mix(plaque,c,smoothstep(-aa,aa,frame));
    let beam=max(abs(y-0.931)-0.043,x-0.759);
    let curve=0.983+0.167*sq(sq(x));
    let end=0.943+0.31*(y-curve);
    let roof=max(abs(y-curve)-0.057,x-end);
    let seam=y-curve-0.041;
    let tile=ink+teal*pin(seam,0.033);
    let rim=pin(seam+0.057,0.007);
    let copper=tile+gold*(0.29+0.37*power)*rim;
    let joint=pin(y-0.969,0.017);
    c=mix(vermilion*(0.51+0.39*joint),c,smoothstep(-aa,aa,beam));
    c=mix(copper,c,smoothstep(-aa,aa,roof));
    c+=gold*power*(0.29*pin(roof,0.005)+0.17*pin(beam,0.007));
    return c;
}

// A flock crosses the moon in a long, shallow V. Leave the leading
// bird's wings extended while its neighbours are starting a downstroke.
fn toriiFlock(v:vec2f,t:f32,aa:f32)->f32 {
    let phase=fract(t*0.0271+0.11+0.39*edition(222.));
    let center=vec2f(6.*phase-2.37,0.61+0.189*sin(t*0.31));
    let q=v-center;
    if abs(q.y)>0.37 || abs(q.x+0.39)>0.53 {return 0.;}
    var d=1.;
    for(var i=-4;i<=3;i++) {
        let k=f32(i);
        let u=abs(k);
        let flutter=0.5+0.5*cos(0.57*t+1.31*k);
        let pace=cos(t*5.13+3.71*k);
        let pos=vec2f(0.019*k-0.137*u,0.047*k+0.021*sin(1.71*t+2.11*k));
        let wing=turn(q-pos,-0.091+0.19*cos(0.97*t+3.11*k));
        let a=0.059+0.007*flutter;
        let w=satur(abs(wing.x)/a);
        let edge=a*w*(0.69+0.71*pace*flutter-0.79*w);
        let stroke=length(vec2f(abs(wing.x)-a*w,wing.y-edge))-0.009*(1.-w);
        d=min(d,min(stroke,oval(wing,vec2f(0.009,0.013))));
    }
    return 1.-smoothstep(-aa,aa,d);
}

@fragment fn torii(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,217u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let aa=fieldPixel();
    let p=q.p;
    let water=p.y-toriiSea();
    let pan=tanh(p.x);
    let kick=front(0u,vec4f(0.39*abs(p.x)),0.31,0.47,pan);
    let clap=front(2u,vec4f(0.37*abs(p.x-0.51)),0.29,0.37,pan);
    let hat=front(4u,vec4f(0.49*abs(water)),0.231,0.313,pan);
    let level=height(127.*(0.5+0.47*pan),0);
    let black=vec3f(0.003,0.003,0.011);
    let night=vec3f(0.007,0.013,0.071);
    let azure=vec3f(0.013,0.171,0.69);
    let jade=vec3f(0.019,0.97,0.71);
    let rose=vec3f(1.17,0.093,0.17);
    let gold=vec3f(1.57,0.731,0.141);
    let white=vec3f(1.57,1.73,1.91);
    let heading=0.489+0.171*sin(0.191*t+1.37*edition(222.));
    let rot=vec2f(cos(heading),sin(heading));
    let shift=0.191*cos(0.137*t)+0.071*s.pose.x;
    let tide=0.017*cos(0.29*t)+0.017*s.pose.z;
    let energy=0.39+0.67*kick+0.39*s.lead.z;

    let uv=vec2f(p.x*(1.-0.19*water),water);
    let wave=weaveCloud(uv*vec2f(8.17,81.7)+vec2f(0.43,-0.71)*t)-0.5;
    let curl=noise2(uv*vec2f(11.3,113.7)-0.73*t)-0.5;
    let surface=smoothstep(0.,0.039,-water);
    var v=vec2f(p.x,abs(water));
    if water<0. {
        let f=255.*(0.5+0.491*pan);
        let i=u32(f);
        let stereo=mix(bands.waveform[i],bands.waveform[i+1u],fract(f));
        let ripple=vec2f(0.139*wave+0.031*curl,0.237*wave-0.091*curl);
        let ruffled=ripple+0.079*stereo;
        v+=ruffled*surface*smoothstep(0.,0.49,-water);
    }
    let curtain=weaveCloud(vec2f(v.x-0.119*t,0.23*v.y));
    let field=vec2f(v.x+0.19*v.y+1.97*curtain-0.031*t,0.073*v.y);
    let silk=weaveCloud(field*vec2f(17.3,11.7));
    let base=0.731+0.651*curtain+0.191*cos(2.91*v.x+0.171*t);
    let edge=pin(v.y-base,0.171+0.37*silk);
    let light=smoothstep(-0.21,0.17,v.y-base+0.19)*edge;
    let sky=azure*sq(curtain)+jade*sq(silk)*(0.71+0.71*clap+0.51*level);
    var c=night+sky*light;
    c+=white*dust(v*31.7,t)*(0.53+0.39*hat);
    let moon=vec2f(0.27*sin(0.137*t+0.71),0.431+0.139*sin(0.177*t+0.91));
    let m=v-moon;
    let d=length(m);
    let radius=0.317+0.021*s.lead.z;
    let disc=weaveCloud(11.71*m+vec2f(0.017*t,1.37));
    let dark=weaveCloud(5.19*m-1.73*disc);
    let shadow=smoothstep(-0.31,0.19,m.x+0.31*m.y-0.071*disc);
    let marble=white*(0.19+0.31*dark+0.53*disc)+jade*0.071;
    c+=azure*pin(d,0.47)*(0.57+0.67*kick);
    c=mix(marble*(0.23+0.71*shadow),c,smoothstep(-aa,aa,d-radius));
    c+=(0.37+0.51*hat)*(white*pin(d-radius,0.007)+azure*pin(d-1.59*radius,0.011));
    let cloud=weaveCloud(v*vec2f(3.71,23.91)-vec2f(0.137*t,1.37));
    let fog=pin(v.y-0.239,0.19+0.13*cloud);
    c=mix(c,rose*(0.31+0.193*clap),0.71*fog*sq(cloud));
    for(var i=0;i<3;i++) {
        let k=f32(i);
        let x=v.x-0.019*t*(1.+k);
        let high=weaveCloud(vec2f(1.71*x,k*11.37));
        let ridge=0.091+0.21*satur(abs(v.x))*(1.-0.19*k)+0.071*k;
        let h=ridge*high+0.037*noise2(vec2f(39.71*x,k*11.37));
        let peak=0.093-0.037*k+(1.71-0.53*k)*h;
        let pine=night+azure*sq(0.391-0.173*k)+rose*sq(high)*0.13;
        c=mix(pine,c,smoothstep(-aa,aa,v.y-peak));
    }
    c=mix(c,black,toriiFlock(v,t,aa));
    let local=v+vec2f(shift,tide);
    c=toriiGate(local,rot,aa,energy,c);
    let shimmer=pin(wave+0.31*curl-0.23,0.053);
    let channel=pin(p.x-moon.x,0.17+0.37*abs(water));
    let reflection=c*(0.37+0.67*wave)+azure*(0.019+0.13*sq(curl+0.49));
    let gleam=white*shimmer*channel*(0.053+0.27*hat);
    c=mix(c,reflection+gleam,surface);
    c+=gold*pin(water,0.007)*(0.11+0.17*clap)*(0.57+wave);
    return expose(q,c);
}
