// Neon • drive through a canyon of singing towers on a rain-slick street.
// The buildings are stable in world space, indexed by bay and bank. Below
// the waterline the same ray intersects a virtual city under the road.
struct Avenue { eye:vec2f, horizon:vec2f, roll:f32, march:f32, bend:f32 }
fn avenue()->Avenue {
    let t=s.orbit.x;
    let drift=TAU*fract(s.wheel.z/6.);
    let eye=vec2f(0.211*sin(drift)+0.097*s.pose.x,0.51+0.071*s.pose.y+0.049*cos(0.4*t));
    let horizon=vec2f(0.141*cos(0.38*t),-0.107+0.065*sin(0.317*t));
    let tilt=0.117*sin(drift+2.83)+0.047*s.pose.z;
    let phase=TAU*fract(s.wheel.x/24.)+2.399*edition(27.);
    let curve=0.059+(0.251+0.127*s.climate.y)*sin(phase)+0.053*s.chord.x;
    // In portrait the rays reach much higher. Keep the pole outside the frame.
    let bend=curve*s.transport.w*clamp(s.view.x/s.view.y,0.24,1.);
    return Avenue(eye,horizon,tilt,0.25*s.wheel.x+0.281*t,bend);
}
// A Möbius transform keeps the vanishing point still. Negate the bend
// to draw the spectrum and its sparks through the same lens. The third
// component is the local magnification for filtering the lights.
fn boulevard(p:vec2f,bend:f32)->vec3f {
    let r2=dot(p,p);
    let scale=1./max(0.061,1.+bend*(bend*r2-2.*p.y));
    return vec3f(vec2f(p.x,p.y-bend*r2)*scale,scale);
}
fn neonFold(x:f32,z:f32,note:f32)->Fold{
    let t=s.orbit.x;
    let city=avenue();
    let k=abs(x);
    let a=5.16*k;
    let curl=0.5+0.5*sin(0.373*t-5.012*k+1.38*z);
    let u=0.318*sin(a)+1.879*pow(k,1.63)+0.17*note*sin(a);
    let y=0.269+0.318*cos(5.91*k)+0.281*k+0.197*curl;
    let h=0.052*cos(17.3*k-3.81*z+0.61*t);
    let arch=vec2f(sign(x)*u,y+0.74*note+h);
    let p=turn(boulevard(arch/(1.+1.92*z*z),-city.bend).xy,city.roll)+city.horizon;
    return Fold(p,0.431+0.234*curl+0.217*k,2.3*x+4.761*z+curl);
}
fn neonOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let city=avenue();
    let phi=TAU*u;
    let r=0.297+0.28*k+0.09*note+0.045*s.pose.z;
    let o=vec2f(r*cos(phi),0.189*r*sin(phi)+0.014*scatter);
    let ray=turn(o,0.12*cos(0.415*s.orbit.x)+0.31)+vec2f(0.,0.221);
    return city.horizon+turn(boulevard(ray,-city.bend).xy,city.roll);
}
// Widen a luminous stroke to its projected footprint, preserving area.
fn neonTube(d:f32,width:f32,pixel:f32)->f32 {
    let filtered=sqrt(width*width+pixel*pixel*0.34);
    return width*filtered/(d*d+filtered*filtered);
}
fn billboard(screen:vec2f,pos:vec2f,depth:f32,m:f32,v:f32,side:f32,front:bool,band:f32)->vec3f{
    let c=select(pos.x,pos.y,front);
    let shade=vec3f(0.011,0.009,0.059)*select(1.,0.48,front);
    let varied=fract(v*21.181);
    let tint=0.5-0.5*cos(2.61*edition(27.));
    let cyan=mix(vec3f(0.016,0.751,1.29),vec3f(0.037,1.16,0.47),tint);
    let rose=mix(vec3f(1.46,0.037,0.523),vec3f(1.27,0.294,0.011),tint);
    let color=mix(cyan,rose,smoothstep(0.25,0.62,0.32*v+0.361+0.221*side));
    let rows=12.+floor(8.*varied);
    let cols=9.+floor(11.*fract(v*29.31));
    let key=vec2f(c,m)*vec2f(cols,rows);
    let cut=fract(key);
    let pane=seedAt(floor(key)+floor(v*11.));
    let footprint=max(screen.x*cols,screen.y*rows);
    let edge=min(min(cut.x,1.-cut.x),min(cut.y,1.-cut.y));
    // The strongest foreshortening is on the long sides of distant
    // buildings. Close windows also sweep sideways by a fraction of one
    // pane per refresh. Soften those edges in place, without a frame delay.
    let blur=select(0.116*(1.-smoothstep(1.22,3.41,depth))*s.transport.w,0.,front);
    let grid=smoothstep(0.059-footprint*0.26-blur*0.48,0.187+footprint*0.44+blur,edge);
    let lit=(0.029+0.383*smoothstep(0.493,0.783,pane))*(0.693+0.672*varied+1.36*band);
    let blue=mix(vec3f(0.091,0.139,0.781),color,0.381+0.47*v);
    let spice=smoothstep(0.617,0.907,varied)*smoothstep(0.81,0.967,pane);
    let offices=mix(blue,vec3f(1.714,0.736,0.191),spice);
    let window=mix(grid*lit,0.049+0.082*band,smoothstep(0.19,0.711,footprint));
    let faces=offices*window;
    let frame=neonTube(c,0.014,1.86*screen.x)+0.52*neonTube(1.-c,0.016,2.35*screen.x);
    let ribbon=neonTube(abs(fract(m*(0.71+varied)+v)-0.5)-0.042,0.013,screen.y*(0.71+varied)*1.71);
    let bar=pin(c-0.231,0.02);
    let signboard=pin(c-0.273,0.092)*smoothstep(0.511,0.916,v);
    let d=vec2f((c-0.272)*2.9,fract(m*1.613)-0.5);
    let texel=max(2.9*screen.x,1.613*screen.y);
    let ray=d*inverseSqrt(0.000001+dot(d,d));
    // Fifth harmonic without an angle discontinuity in the sign.
    let harmonic=ray*(5.+ray*ray*(16.*ray*ray-20.));
    let axis=vec2f(cos(1.73*s.orbit.x),sin(1.73*s.orbit.x));
    let petal=dot(harmonic,axis);
    let fine=1.-smoothstep(0.018,0.217,texel);
    let shape=0.18+0.079*fine*petal+0.043*band;
    let symbol=neonTube(length(d)-shape,0.027,texel*(1.+1.57*(1.-petal*petal)*fine));
    let glyph=signboard*(0.161+2.93*symbol);
    let rail=neonTube(m-0.519,0.012,screen.y*1.79);
    let glint=neonTube(m-0.558,0.0069,screen.y*1.79);
    let signs=vec3f(1.73,0.429,0.113)*(rail+0.49*glint)*smoothstep(0.28,0.51,varied);
    let neonLine=0.37*frame+0.659*ribbon*select(0.138,0.98,v<0.461)+0.087*bar+glyph;
    let signsLit=signs+neonLine*color*(0.893+1.371*band+0.291*s.kit.y);
    let air=1.-0.63*smoothstep(0.38,1.73,footprint);
    let trim=smoothstep(0.,max(0.021,2.47*screen.x),1.-c);
    return shade+mix(blue*0.063,faces+air*signsLit,trim);
}
// The city catches the last daylight. Beneath it the same skyline
// reflects a different hour. The pitch of the voice waxes the moon.
fn neonSky(ray:vec2f,t:f32)->vec3f{
    let sky=vec2f(ray.x,abs(ray.y));
    let dusk=smoothstep(0.019,0.176,-ray.y);
    let sun=sky-vec2f(0.,0.221+0.144*dusk);
    let r=length(sun);
    let clouds=weaveCloud(vec2f(1.78,4.93)*sky+vec2f(0.099*t,0.));
    let disk=0.251+0.011*s.pose.z-0.107*dusk;
    let light=1.-smoothstep(disk-0.004,disk+0.004,r);
    let amber=vec3f(1.187,0.201,0.054);
    let moon=vec3f(0.037,0.61,1.72);
    let tint=mix(amber,moon,dusk);
    let rays=abs(sin(15.*atan2(sun.y,sun.x)+1.7*sin(21.*r-1.371*t)));
    let west=mix(vec3f(0.013,0.009,0.09),vec3f(0.31,0.012,0.34),1.-smoothstep(0.03,0.87,sky.y));
    let skyColor=mix(west,vec3f(0.051,0.018,0.183),dusk);
    let glow=pin(r,disk*1.27);
    let cosmos=skyColor*(0.591+clouds)+(0.17+0.115*rays)*glow*tint+0.24*pin(r-disk,0.034)*tint;
    let stars=dust(sky*24.,t)*vec3f(0.41,0.61,1.)*(1.+1.78*dusk);
    let body=mix(vec3f(2.03,0.099,0.208),vec3f(2.,1.13,0.271),smoothstep(-0.19,0.21,sun.y));
    let strata=sky.y*27.+0.043*sin(1.67*t);
    let key=pitchLight(strata)*s.tonality.z;
    let gap=0.096+0.228*key;
    let stripe=1.-smoothstep(gap-0.091,gap+0.091,abs(fract(strata+0.5)-0.5));
    let cut=0.85*stripe*(1.-smoothstep(0.099,0.374,sky.y));
    let solar=mix(body,skyColor+0.181*moon,cut);
    let opening=clamp(0.089+0.211*s.poise.y+0.039*s.chord.x,0.043,0.225);
    let shift=turn(vec2f(opening,0.),-0.43+0.37*s.poise.x+0.23*sin(t*0.71));
    let shadow=sun-shift;
    let crescent=smoothstep(disk-0.004,disk+0.004,length(shadow));
    let shadowBand=pin(length(shadow)-disk,0.011);
    let mist=moon*(0.043+0.18*shadowBand)+stars;
    let lunar=mix(mist,vec3f(0.59,1.59,2.61)*(1.36+0.34*clouds),crescent);
    let veil=(0.16+0.34*clouds)*pin(r-disk,0.006)*tint;
    return mix(cosmos+stars,mix(solar,lunar,dusk),light)+veil;
}
@fragment fn neon(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,22u);
    if q.gain<=0.{return vec4f(0.);}
    let city=avenue();
    let t=s.orbit.x;
    let lens=boulevard(turn(q.p-city.horizon,-city.roll),city.bend);
    let p=lens.xy;
    let roadZ=city.eye.y/max(0.001,-p.y);
    let distance=min(42.,roadZ);
    let tx=city.eye.x+p.x*distance;
    // The full clock moves 96 bays. Both water textures, the gold
    // stripe and the buildings repeat exactly over that distance.
    let road=vec2f(tx,fract((distance/1.39+city.march)/96.));
    let wet=smoothstep(0.02,0.057,-p.y)*(1.-smoothstep(0.862,1.157,abs(tx)));
    let pool=noise2(road*vec2f(3.2,768.));
    let ripple=noise2(road*vec2f(17.81,6144.));
    let wave=vec4f(distance)-s.marks[0]*13.41;
    let strike=s.marks[1]*(1.-smoothstep(vec4f(0.),vec4f(0.41),s.marks[0]));
    let surge=dot(strike,vec4f(1.)/(1.+4.7*wave*wave))*s.transport.w;
    let rain=(0.58*(pool-0.5)+0.32*(ripple-0.5))*(0.73+0.57*surge);
    let ray=p+vec2f(0.,wet*0.029*surge)+wet*min(1.,max(0.,-p.y*2.5))*rain*vec2f(0.024,0.097);
    let side=select(1.,-1.,ray.x<0.);
    let eye=city.eye.x*side;
    let dx=max(0.001,abs(ray.x));
    let inv=1./dx;
    var hit=29.;
    var pos=vec2f(0.);
    var key=0.;
    var face=false;
    var y=0.;
    for(var bank=0;bank<2;bank++){
        if hit<22.{break;}
        let row=f32(bank);
        // Bound the intersected bays before sampling any windows.
        // A tower is shorter than its bay in Z, so the first candidate
        // is the bay that spans the nearest possible wall.
        let startX=0.99+1.813*row;
        let near=(startX-eye)*inv;
        let ceiling=3.827+row*5.623;
        let skyEnd=(ceiling-sign(ray.y)*city.eye.y)/max(0.001,abs(ray.y));
        let far=min(skyEnd,min(20.38,(startX+1.791-eye)*inv));
        if near>20.63 {break;}
        if near>far {continue;}
        let first=floor(near/1.39+fract(city.march));
        for(var i=0;i<14;i++){
            let seg=first+f32(i);
            let start=1.39*(seg-fract(city.march));
            if start>far {break;}
            let index=seg+floor(city.march);
            let id=index-32.*floor(index/32.);
            let v=seedAt(vec2f(id+4.7*edition(27.),side*6.3+3.11*row));
            let jitter=fract(v*vec4f(73.31,21.37,1.,51.814));
            let inner=startX+0.491*jitter.x;
            let outer=inner+0.67+0.63*jitter.y;
            let h=0.797+2.513*sq(jitter.z)+0.517*jitter.w+row*(2.913+2.71*jitter.z);
            let entry=max((inner-eye)/dx,start);
            let end=min((outer-eye)/dx,start+1.204+0.149*jitter.w);
            let altitude=abs(city.eye.y+entry*ray.y);
            if entry<=end && altitude<=h {
                let x=(eye+entry*dx-inner)/(outer-inner);
                pos=vec2f((entry-start)/(1.204+0.149*jitter.w),x);
                face=entry==start;
                hit=entry;
                y=altitude;
                key=v;
                break;
            }
        }
    }
    var rgb=vec3f(0.);
    if hit>6.71 {rgb=neonSky(ray,t);}
    if hit<22.{
        let pitch=0.49-0.482*cos(11.41*key+0.61*side);
        let band=height(127.*pitch,0);
        let hint=hit*fieldPixel()*lens.z;
        let aperture=1.+0.72*wet;
        let depthScale=hint*aperture;
        let screen=depthScale*select(vec2f(0.81/dx,sqrt(1.+sq(ray.y/dx))),vec2f(1.),face);
        let structure=billboard(screen,pos,hit,y,key,side,face,band);
        let haze=smoothstep(6.71,20.63,hit);
        rgb=mix(structure+vec3f(0.156,0.009,0.162)*smoothstep(1.,11.,hit),rgb,haze);
    }
    if roadZ<hit {
        let edge=abs(tx);
        let curb=pin(edge-0.901,0.009+0.012*pool);
        let line=pin(edge-0.811,0.004);
        let lamp=pin(edge-0.86,0.089);
        let tint=0.5-0.5*cos(2.61*edition(27.));
        let left=mix(vec3f(0.063,0.816,1.51),vec3f(0.083,1.29,0.433),tint);
        let right=mix(vec3f(1.51,0.037,0.421),vec3f(1.52,0.271,0.013),tint);
        let lane=mix(left,right,smoothstep(-0.07,0.07,tx));
        let ahead=abs(fract(road.y*76.)-0.5);
        let gold=pin(edge-0.039,0.005)*(1.-smoothstep(0.22,0.29,ahead))
            *(1.-smoothstep(0.74,1.13,roadZ));
        let soak=0.327+0.287*pool+0.136*ripple;
        let tracks=lane*(curb+0.696*line+0.18*lamp)*(1.27+0.721*s.kit.x);
        let push=s.weights*(vec4f(1.)-smoothstep(vec4f(0.17),vec4f(0.49),s.rings));
        let arch=vec4f(roadZ+tx*tx*0.91-0.51)-s.rings*18.1;
        let rush=dot(push,vec4f(1.)/(1.+121.*arch*arch));
        let lights=tracks+0.42*gold*vec3f(1.187,0.201,0.054)+lane*rush*0.173*lamp;
        let fade=1.-smoothstep(5.,16.,roadZ);
        rgb=mix(rgb,lights+rgb*soak+vec3f(0.034,0.017,0.063)*pool,fade);
    }
    return expose(q,rgb);
}
