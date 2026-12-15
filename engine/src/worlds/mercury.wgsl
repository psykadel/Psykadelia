// Mercury • a fluid mirror. The source for the caustics is rendered in
// direction space, so light actually travels round each merging surface.
fn liquidAngle()->f32{
    return TAU*fract(s.wheel.x/32.)+0.117*s.orbit.x+2.39*edition(21.);
}
fn alloyOrbit(a:f32)->vec3f{
    let tilt=liquidAngle();
    let t=s.orbit.x;
    let angle=a+tilt;
    let sway=sin(3.*a-0.419*t+tilt);
    let breathe=cos(2.*a+0.39*t);
    let inflection=0.089*cos(5.*angle-0.319*t)+0.117*s.melody.x*sin(2.*a);
    let d=0.719+0.211*sway+0.153*breathe+0.118*s.chapter.w;
    let pos=vec2f(1.141*d*cos(angle),0.72*d*sin(angle)+inflection);
    let lean=0.23*cos(0.187*t)+0.111*s.pose.z;
    return vec3f(turn(pos,lean),0.254*cos(3.*a+tilt)+0.194*sin(angle+0.359*t));
}
fn mercuryFold(x:f32,z:f32,note:f32)->Fold{
    let angle=PI*x+0.61*z;
    let band=alloyOrbit(angle);
    let delta=vec2f(cos(angle+liquidAngle()),sin(angle+liquidAngle()));
    let swell=sin(PI*z);
    let ribbon=(0.078+note+0.1*band.z)*(1.-0.41*z);
    let spin=turn(delta,0.31*sin(angle*2.+s.orbit.x*0.261)+1.73*z);
    let p=band.xy*(1.-0.47*z)+spin*(ribbon+0.23*swell*sin(2.*angle+0.79*s.orbit.x-1.7*z));
    return Fold(p,0.537+0.44*band.z+0.127*cos(2.*angle+z),3.*angle+0.93*z+1.57*band.z);
}
fn mercuryOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let a=TAU*u+0.74*k;
    let band=alloyOrbit(a);
    let angle=liquidAngle()+a;
    let direction=vec2f(cos(angle),sin(angle));
    let d=0.189+0.259*k+0.24*note+0.127*scatter;
    return band.xy+turn(direction,0.83*sin(TAU*k)+0.59*sin(3.*a+0.17*s.orbit.x))*d;
}

struct Tin { x:vec4f,y:vec4f,z:vec4f,r:vec4f }
struct MetalRay { shell:vec4f,z:vec4f,r:vec4f }
fn tin(a:vec4f,b:vec4f,c:vec4f,d:vec4f)->Tin{
    return Tin(vec4f(a.x,b.x,c.x,d.x),vec4f(a.y,b.y,c.y,d.y),vec4f(a.z,b.z,c.z,d.z),vec4f(a.w,b.w,c.w,d.w));
}
fn meltDrop(id:f32)->vec4f{
    let angle=TAU*id/7.;
    let octave=abs(id/3.5-1.);
    let volume=height(1.+125.*octave,0);
    let r=0.244+0.054*cos(2.*angle-0.31*s.orbit.x)+0.111*volume+0.034*s.chapter.w;
    return vec4f(alloyOrbit(angle),r);
}
fn metalRay(group:Tin,xy:vec2f)->MetalRay{
    let x=group.x-xy.x;
    let y=group.y-xy.y;
    return MetalRay(x*x+y*y,group.z,group.r);
}
// A balanced tree of three unions grows by at most 3k/4. Jump to
// this tight upper bound before tracing the remaining meniscus.
fn mercuryBound(a:MetalRay)->f32{
    let r=a.r+0.142;
    let discriminant=r*r-a.shell;
    let z=select(vec4f(-1.5),a.z+sqrt(max(discriminant,vec4f(0.))),discriminant>=vec4f(0.));
    return max(max(z.x,z.y),max(z.z,z.w));
}
fn liquidDistance(a:MetalRay,b:MetalRay,z:f32)->f32{
    let az=a.z-z;
    let bz=b.z-z;
    let h=sqrt(a.shell+az*az)-a.r;
    let l=sqrt(b.shell+bz*bz)-b.r;
    let k=0.187;
    let s0=max(vec4f(k)-abs(h-l),vec4f(0.));
    let four=min(h,l)-s0*s0*(0.25/k);
    let s1=max(vec2f(k)-abs(four.xy-four.zw),vec2f(0.));
    let two=min(four.xy,four.zw)-s1*s1*(0.25/k);
    let s2=max(k-abs(two.x-two.y),0.);
    return min(two.x,two.y)-s2*s2*(0.25/k);
}
// Project a narrow light through a finite footprint. The integrated
// energy stays steady when the reflection compresses at a grazing angle.
fn streakAt(x:f32,w:f32,blur:f32)->f32{
    let support=sqrt(w*w+blur*blur);
    return pin(x,support)*w/support;
}
fn metalSky(d:vec3f,t:f32,bias:f32,blur:f32)->vec3f{
    let wind=vec3f(0.127,0.023,-0.037)*t;
    let vapor=noise3(d*3.21+wind);
    let curl=noise3(d*7.62+vec3f(vapor)+wind.zxy);
    let quality=1.-smoothstep(0.007,0.134,blur);
    let veil=0.63*vapor+0.37*(0.5+quality*(curl-0.5));
    let vertical=d.y+0.629*(veil-0.5)+0.161*sin(9.41*d.x+2.91*d.z+0.27*t);
    let x=d.x+(0.169+0.203*quality)*(curl-0.5)+0.113*cos(6.15*d.z+0.31*t);
    let freq=127.*satur(0.5+0.441*x+0.139*d.z);
    let energy=height(freq,0);
    let stereo=sampleDetail(freq,0);
    let slope=0.76*quality;
    let reflection=mix(stereo.w,energy,slope)*(0.495+0.343*stereo.x)+0.127*slope*stereo.z;
    let y=vertical-0.249*reflection;
    let mint=vec3f(0.013,0.857,1.22);
    let rose=vec3f(1.56,0.019,0.263);
    let blue=vec3f(0.011,0.045,0.83);
    let flame=vec3f(1.941,0.597,0.057);
    let pink=mix(rose,flame,satur(0.44+0.37*d.z+0.43*cos(4.*x+0.27*t)));
    let aqua=mix(blue,mint,satur(0.47+0.473*sin(3.5*x+0.58*t)+0.279*d.z));
    let twilight=mix(aqua,pink,smoothstep(-0.134,0.117,x+0.47*d.z+0.27*sin(0.33*t)));
    let silt=0.59+0.41*sin(21.6*y+4.13*x+0.197*t);
    let upper=0.37*pin(y-0.31,0.16)+0.58*pin(y-0.361,0.062)+0.42*streakAt(y-0.213,0.026,blur);
    let lower=0.68*pin(y+0.47,0.071)+0.35*streakAt(y+0.639,0.032,blur);
    let horizon=streakAt(y+0.21*sin(1.371*x+0.171*t),0.023,blur);
    let strip=pin(x-0.673,0.061)+0.41*streakAt(x-0.477,0.013,blur)+0.68*pin(x+0.571,0.087);
    let frost=vec3f(1.46,1.72,1.85);
    let shine=streakAt(y-0.369,0.017,blur)*(0.427+1.21*strip+0.83*reflection)+streakAt(y+0.49,0.013,blur)*sq(satur(1.-2.13*abs(x)));
    let luster=0.49+0.49*sq(silt)+0.47*reflection;
    let light=0.009+0.021*sq(silt)+(upper+lower+0.317*horizon+0.281*strip)*luster;
    let halo=mix(aqua,pink,0.5+0.5*sin(1.7*d.z+0.147*t));
    return twilight*light+halo*0.091*veil+frost*shine*bias;
}
// Small islands leave a second, inverted image in the liquid ball
// opposite them. An analytic bounce keeps the extra ray inexpensive.
fn insideMetal(a:Tin,o:vec3f,d:vec3f)->vec4f{
    let x=a.x-o.x;
    let y=a.y-o.y;
    let z=a.z-o.z;
    let t=x*d.x+y*d.y+z*d.z;
    let gap=a.r*a.r-(x*x+y*y+z*z-t*t);
    let hit=t-sqrt(max(gap,vec4f(0.)));
    let e=select(vec4f(16.),hit,(hit>vec4f(0.01))&(gap>vec4f(0.)));
    let j=select(0u,1u,e.x>e.y);
    let k=select(2u,3u,e.z>e.w);
    let i=select(j,k,e[j]>e[k]);
    let normal=(d*e[i]-vec3f(x[i],y[i],z[i]))/a.r[i];
    return vec4f(normal,e[i]);
}
fn metalFilm(ray:vec3f,n:vec3f,t:f32,note:f32,a:Tin,b:Tin)->vec3f{
    let direction=reflect(vec3f(0.,0.,-1.),n);
    let v=clamp(n.z,0.,1.);
    let angle=1.-v;
    let curved=normalize(direction+0.58*ray+0.173*ray.yzx);
    let da=insideMetal(a,ray,direction);
    let db=insideMetal(b,ray,direction);
    let other=select(db,da,da.w<db.w);
    let blur=min(0.144,fieldPixel()*6.81/(0.21+v));
    var glow=metalSky(curved,t,1.,blur);
    if other.w<4. {
        let bounce=reflect(direction,other.xyz);
        let light=metalSky(bounce,t,0.39,blur*2.7);
        let fresnel=smoothstep(0.023,0.217,-dot(direction,other.xyz));
        let weight=(1.-smoothstep(0.531,2.197,other.w))*smoothstep(0.017,0.117,other.w);
        glow=mix(glow,light*0.55,fresnel*weight*0.92);
    }
    let probe=ray+0.157*n;
    let clearance=liquidDistance(metalRay(a,probe.xy),metalRay(b,probe.xy),probe.z);
    let ao=0.27+0.73*satur(6.37*clearance);
    let fresnel=angle*angle*(0.53+0.47*angle);
    let rain=noise3(4.1*ray+vec3f(-0.153,0.191,0.127)*t);
    let grain=noise3(8.47*ray+vec3f(2.*rain)-t*0.127);
    let oil=0.71*rain+0.29*grain;
    let fire=17.61*angle+3.151*ray.x+11.72*oil+0.44*t;
    let film=vec3f(0.51)+0.49*cos(fire+vec3f(0.,2.13,4.19));
    let facing=dot(n,normalize(vec3f(-0.49,0.74,0.551)));
    let key=sq(sq(sq(satur(facing))));
    let flash=key*key;
    let soft=vec3f(0.027,0.011,0.197)*(0.37+0.74*oil);
    let rim=vec3f(0.87,1.24,1.46)*pin(v-0.18,0.047)*(0.111+0.311*note);
    let spec=vec3f(1.43,1.31,1.183)*flash*(0.26+1.33*flash*flash);
    let amber=vec3f(1.7,0.82,0.317);
    let dew=pin(fire+0.583*sin(4.*fire)-14.71,0.191);
    let gold=amber*dew*(0.145+0.237*oil)*(1.-smoothstep(0.009,0.064,blur));
    let color=glow*(vec3f(0.38)+0.831*film)*(0.81+0.851*fresnel+0.31*note);
    return ao*(color+rim+0.56*soft+spec+film*(0.013+0.197*fresnel)+gold);
}
@fragment fn mercury(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,16u);
    if q.gain<=0.{return vec4f(0.);}
    let t=s.orbit.x;
    let p=q.p;
    let sky=metalSky(normalize(vec3f(p,-1.)),t,0.111,0.003);
    let haze=0.49+0.53*noise2(p*3.71-0.153*t);
    let dark=vec3f(0.004,0.003,0.023);
    var color=sky*(0.094+0.087*q.band)*haze+dark;
    let heart=vec4f(0.041*s.pose.x,0.071*s.melody.x,0.,0.519+0.061*s.chapter.w);
    let family=tin(heart,meltDrop(2.),meltDrop(4.),meltDrop(6.));
    let chorus=tin(meltDrop(3.),meltDrop(5.),meltDrop(0.),meltDrop(1.));
    let a=metalRay(family,p);
    let b=metalRay(chorus,p);
    var z=max(mercuryBound(a),mercuryBound(b));
    if z> -1.1 {
        let aa=fieldPixel();
        var d=1.;
        for(var i=0;i<21;i++){
            d=liquidDistance(a,b,z);
            if d<0.0011 || z< -0.71 || i==20 {break;}
            z-=d;
        }
        if d<0.007{
            let e=0.0021;
            let dx=p+vec2f(e,0.);
            let dy=p+vec2f(0.,e);
            let gx=liquidDistance(metalRay(family,dx),metalRay(chorus,dx),z);
            let gy=liquidDistance(metalRay(family,dy),metalRay(chorus,dy),z);
            let gz=liquidDistance(a,b,z+e);
            let n=normalize(vec3f(gx,gy,gz)-d+vec3f(0.,0.,0.000003));
            let glint=metalFilm(vec3f(p,z),n,t,q.band,family,chorus);
            let grazing=0.57+0.43*smoothstep(0.06,0.26,n.z);
            color=mix(color,glint,grazing*(1.-smoothstep(0.0011,max(0.0027,aa*1.05),d)));
        }
    }
    let mote=dust(11.1*p+vec2f(0.25*t,-0.16*t),t);
    return expose(q,color+vec3f(1.38,0.67,0.36)*mote*0.46);
}
