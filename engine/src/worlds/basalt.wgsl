// The tide runs up a diagonal fault through an organ of jointed basalt.
// Keep each six-sided cap, waterline and shaft in one projected column.
// The nearest bank follows the live low register. The farther banks
// carry progressively older tones out towards the sea.
fn basaltShore(y:f32)->f32 {
    let u=0.13*s.orbit.x+1.57*edition(194.);
    return 0.67*y+0.17*sin(4.1*y+u)+0.37*cos(u);
}
fn basaltFold(x:f32,z:f32,note:f32)->Fold {
    let y=0.71*x-0.37+0.11*z;
    let u=basaltShore(y)+0.27*sin(4.37*x+0.21*s.orbit.x)*z;
    return Fold(vec2f(u+0.61*z-0.43*note,y),0.57-0.29*z,4.31*x-2.13*z);
}
fn basaltOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let x=3.71*(u-0.5);
    let y=0.41+0.17*sin(3.31*x+0.13*s.orbit.x)+0.21*k+0.29*note+scatter;
    return vec2f(x,y);
}

@fragment fn basalt(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,189u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let px=fieldPixel();
    let p=q.p;
    let night=vec3f(0.003,0.009,0.031);
    let blue=vec3f(0.031,0.13,0.61);
    let reed=vec3f(0.013,0.31,0.39);
    let sea=vec3f(0.031,0.73,0.73);
    let ice=vec3f(0.61,1.37,1.53);
    let rust=vec3f(0.51,0.079,0.031);
    let lava=vec3f(1.53,0.23,0.031);
    let gold=vec3f(1.71,1.07,0.17);
    let x=p.x;
    let y=p.y;
    let pan=tanh(x);
    let horizon=0.331;
    let r=y-horizon;
    let track=basaltShore(y);
    let lower=abs(x-track);
    let kick=front(0u,vec4f(0.51*lower),0.31,0.43,pan);
    let snap=front(2u,vec4f(0.47*abs(y)),0.31,0.39,pan);
    let spark=front(4u,vec4f(0.61*abs(r)),0.23,0.29,pan);
    let wind=0.17*t;
    let mist=weaveCloud(vec2f(3.71*x+wind,9.71*r));
    let fire=pin(r,0.131)*mist;
    let veil=pin(r-0.37*mist,0.079);
    let sun=pin(x-basaltShore(horizon),0.37);
    var c=night+blue*sq(mist)*0.47+rust*veil+lava*fire+gold*sun*sq(fire);
    c+=gold*dust(13.71*p,t)*(0.43+spark)+lava*pin(r,0.013);
    let wave=weaveCloud(vec2f(x*7.31+wind,49.13*y-1.21*t));
    let chop=weaveCloud(vec2f(31.37*x,93.13*y-0.71*t)+wave);
    let channel=pin(lower,0.31);
    let current=weaveCloud(vec2f(17.13*(x-track),3.17*y+0.57*t));
    let rapid=pin(current-0.53,0.051)*channel;
    let spray=pin(wave-0.63,0.057)*pin(lower-0.31,0.23);
    let reflection=pin(x-basaltShore(horizon)+0.13*wave,0.17+0.39*abs(r));
    var water=night+reed*sq(wave)+sea*rapid*sq(chop)*(0.31+kick);
    water+=ice*sq(chop)*spray*(0.71+spark);
    water+=mix(lava,gold,wave)*reflection*sq(chop)*pin(r,0.27);
    c=mix(water,c,smoothstep(-px,px,r));
    let grain=weaveCloud(p*61.39);
    let flutes=weaveCloud(p*vec2f(39.11,3.71));
    for(var i=0;i<10;i++) {
        let n=f32(i);
        let bed=0.31-0.097*n-0.0093*n*n;
        let pitch=0.147+0.013*n;
        let top=pitch*(0.49+0.013*n);
        if y<bed-top {continue;}
        let cam=0.17*cos(0.19*t+n*0.11);
        let offset=n*0.5+cam;
        let index=x/pitch+offset;
        let axis=(floor(index)+0.5-offset)*pitch;
        let id=seedAt(vec2f(floor(index),n+edition(194.)));
        let v=fract(index)-0.5;
        let lip=0.577*top*(1.-abs(v));
        let dist=abs(axis-basaltShore(bed));
        let bridge=smoothstep(0.19,0.71,dist+0.17*(id-0.5));
        let rise=0.11+0.57*id+0.17*sin(3.1*axis+0.37*t+n);
        let level=sampleHistory(0.79*id+0.19*fract(n*0.19),11.*(9.-n));
        let cap=bed+bridge*(rise+0.21*level)-0.17*(1.-bridge);
        let h=y-cap;
        if h>lip+px*2. || y<bed-lip-px*2. {continue;}
        let ledge=abs(h)-lip;
        let face=select(0.37,0.97,v<0.);
        let shadow=0.31+0.31*id+0.41*flutes+0.19*grain;
        let stria=pin(fract(13.31*y+0.17*grain+id)-0.5,0.093);
        let crease=pin(0.5-abs(v),0.039+px);
        let rift=pin(v,0.039+px);
        let ridge=pin(ledge,0.003+0.37*px);
        let ember=0.29+0.43*level+0.63*snap+0.53*kick;
        let rim=0.11+0.29*grain+0.39*spark;
        let color=mix(blue,reed,id);
        let side=night+color*sq(shadow)*face*0.39+rust*stria*flutes*0.19;
        let fissure=crease*sq(flutes)*lava*ember+rift*sea*sq(grain)*rim;
        let roof=sea*(0.11+0.43*level+0.17*id)+ice*sq(grain)*0.27;
        let rock=mix(roof,side+fissure,smoothstep(-px,px,ledge));
        let shore=pin(y-bed+lip,0.029)*wave;
        let foam=ice*sq(shore)*(0.43+kick+spark);
        let edge=max(h-lip,bed-y-lip);
        let tile=rock+mix(gold,ice,id)*ridge*rim+foam;
        let blend=1.-smoothstep(-px,px,edge);
        c=mix(c,tile,blend*smoothstep(0.13,0.41,bridge));
    }
    c+=ice*dust((p-vec2f(track,-0.31*t))*17.13,t)*rapid;
    return expose(q,c);
}
