// A moving handscroll. Ink in the foreground, falling water in the
// middle distance and blue-green pinnacles behind two bands of mist.
// Each plane travels at its own speed. The boat follows the live bank.
fn karstBend()->f32 {
    return 0.11*sin(0.31*s.orbit.x+edition(162.)*2.3)+0.09*s.pose.x;
}
fn karstRill(x:f32)->f32 {
    return -0.54+0.047*sin(3.77*x+0.47*s.orbit.x)+0.083*x;
}
fn karstFold(x:f32,z:f32,note:f32)->Fold {
    let u=1.61*x-0.31+z*0.29;
    let slope=0.39*sin(3.71*u-2.13*z+0.39*s.orbit.x);
    let v=karstRill(u)-0.13-z*(0.37+slope)+0.49*note;
    return Fold(vec2f(u,v),0.61-0.41*z,2.7*x+z*5.3);
}
fn karstOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    let reach=0.31+0.23*k+0.27*note+scatter;
    let x=reach*cos(a)+karstBend()-0.49;
    return vec2f(x,-0.31+0.13*reach*sin(a)+0.071*x);
}

fn karstFerry(p:vec2f,aa:f32)->f32 {
    let hull=abs(p.y-0.61*p.x*p.x)+0.111*abs(p.x)-0.021;
    let hut=max(length(p-vec2f(-0.034,0.))*0.91-0.063,-p.y);
    let crown=max(abs(p.x-0.093)+1.73*p.y-0.251,0.118-p.y);
    let cloak=taperedStroke(p,vec2f(0.081,0.039),vec2f(0.093,0.113),0.026,0.009);
    let pole=taperedStroke(p,vec2f(0.04,-0.063),vec2f(0.179,0.147),0.004,0.003);
    let d=min(min(hull,hut),min(min(crown,cloak),pole));
    return 1.-smoothstep(-aa,aa,d);
}

fn karstPine(p:vec2f,aa:f32)->vec2f {
    // Knotted pine growing out of the right-hand bank. Narrow terraces
    // of needles break up the ink line at the ends of the branches.
    let base=vec2f(0.19,-0.27);
    let fork=vec2f(0.039,0.17);
    let crook=vec2f(-0.103,0.21);
    let tip=vec2f(-0.061,0.47);
    let bark=noise2(p*47.)-0.5;
    var d=taperedStroke(p,base,fork,0.077,0.037);
    d=min(d,taperedStroke(p,fork,crook,0.037,0.024));
    d=min(d,taperedStroke(p,crook,tip,0.028,0.011));
    d+=0.021*bark;
    let v=weaveCloud(p*vec2f(41.,71.));
    var tuft=1.;
    for(var i=0;i<6;i++) {
        let k=f32(i);
        let u=k*0.2;
        let side=select(-1.,1.,i%2==1);
        let eye=select(mix(fork,crook,u*4.),mix(crook,tip,(u-0.25)/0.75),u>0.25);
        let arm=side*(0.28-0.17*u+0.067*sin(k*7.39));
        let joint=eye+vec2f(arm*0.67,0.047);
        let fan=eye+vec2f(arm,0.097+0.053*u);
        d=min(d,taperedStroke(p,eye,joint,0.017,0.009));
        d=min(d,taperedStroke(p,joint,fan,0.009,0.003));
        let sprig=turn(p-fan,side*0.073);
        let leaf=oval(sprig,vec2f(0.213-0.079*u,0.041));
        tuft=min(tuft,leaf+(0.41-v)*0.14);
    }
    let light=smoothstep(0.47,0.79,v)*pin(tuft,0.031);
    return vec2f(1.-smoothstep(-aa,aa,min(d,tuft)),light);
}

@fragment fn karst(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,157u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let drift=karstBend();
    let x=q.p.x;
    let y=q.p.y;
    let aa=fieldPixel();
    let soot=vec3f(0.007,0.012,0.047);
    let stone=vec3f(0.011,0.064,0.143);
    let jade=vec3f(0.013,0.39,0.31);
    let pollen=vec3f(1.71,0.671,0.171);
    let red=vec3f(1.71,0.047,0.021);
    let fog=vec3f(0.57,0.91,0.73);
    let paper=vec3f(1.31,1.19,0.71);
    let fibres=noise2(q.p*vec2f(137.,79.));
    let wind=vec2f(x-0.097*t,y);
    let veil=weaveCloud(wind*vec2f(2.41,8.31));
    let sky=weaveCloud(wind*vec2f(4.13,29.1)+veil*1.17);
    let sun=q.p-vec2f(0.42+0.091*cos(0.21*t),0.49+0.089*s.poise.y);
    let disk=length(sun)-0.171;
    let solar=pin(length(sun),0.49);
    let haze=pin(y-0.33,0.41)*(0.61+0.47*veil);
    var c=mix(stone,fog,haze*0.81)+paper*sq(sky)*0.47+solar*pollen*0.31;
    c=mix(red*(0.73+0.57*sky)+pollen*0.21,c,smoothstep(-aa,aa,disk));
    c+=pollen*0.57*pin(disk,0.005)+paper*pin(disk-0.11,0.003)*s.lead.z;
    c+=red*pin(sky+0.29*y-0.93,0.037)*solar*0.37;
    // Vertical pigment streaks are carried with the cliff they describe.
    // Shrinking strokes lose their contrast before they start to flicker.
    let bank=-0.311+0.057*x;
    let nearX=x-drift+0.47;
    let bottom=y-bank;
    let glint=front(4u,vec4f(abs(x+0.31)*0.41),0.27,0.23,tanh(2.*x));
    for(var i=0;i<3;i++) {
        let layer=f32(i);
        let speed=0.021+0.013*layer;
        let rock=vec2f(x+speed*t+17.3*layer,y);
        let u=select(rock.x,nearX,i==2);
        let ink=weaveCloud(vec2f(u*7.9,2.13*y+17.*layer));
        let streak=weaveCloud(vec2f(u*39.+0.31*ink,4.3*y));
        let strata=0.23*ink+0.073*streak;
        let peak=noise2(vec2f(u*(2.13+1.07*layer),13.1*layer));
        let edge=0.21-0.267*layer+0.57*peak;
        let raised=0.51*pin(nearX+0.19,0.37)+0.37*pin(nearX,0.079);
        let last=-0.51+raised+0.61*pin(x-1.51-drift,0.27);
        let valley=pin(sun.x,0.51);
        let top=select(edge-0.57*valley,last,i==2)+strata+0.011*fibres;
        let d=y-top;
        let face=mix(stone,jade,sq(streak)+0.11*ink);
        let hatching=pin(sin(u*131.+1.17*ink+4.93*streak),0.29);
        let dark=stone*(0.11+0.67*ink)+jade*0.47*sq(streak);
        let mineral=mix(dark,face,0.19+0.81*sq(ink));
        let ridge=mix(mineral,fog,0.37-0.183*layer)+jade*0.23*hatching*(1.-smoothstep(0.011,0.023,aa));
        let moss=pin(d,0.073)*sq(ink);
        let stroke=mix(paper,jade,streak)*(0.37*pin(d,0.011)+0.71*moss)*streak;
        let distance=pin(bottom-0.37+0.13*layer+0.37*(veil-0.5),0.091+0.043*(2.-layer));
        let over=mix(ridge+stroke,fog,distance*(0.77-0.31*layer));
        c=mix(over,c,smoothstep(-0.011,0.013,d));
        c+=pollen*pin(d,0.013)*glint*sq(streak);
    }
    // A long note draws a silver thread from the high pass to the water.
    let rockX=nearX+0.031*sin(y*6.3)+0.039*y;
    let hit=front(2u,vec4f(max(0.,0.31-y)*0.89),0.37,0.49,-0.29);
    let fall=weaveCloud(vec2f(rockX*137.,y*9.+t*7.91));
    let drop=smoothstep(-0.037,0.013,bottom)*(1.-smoothstep(0.17,0.31,y+0.073*sky));
    let plume=pin(rockX,0.047+0.017*s.lead.y)+0.49*pin(rockX+0.109,0.019);
    c+=fog*drop*plume*(0.39+sq(fall)*1.31+hit+0.37*s.lead.y);
    c+=paper*sq(sky)*pin(nearX,0.29)*pin(bottom,0.119)*(0.81+hit);
    if bottom<0. {
        let wash=weaveCloud(vec2f(x*9.31,bottom*69.+1.39*t));
        let ripple=pin(wash-0.69,0.079);
        let reed=noise2(vec2f(x*3.13+0.41*wash,bottom*17.1+0.31*t));
        let path=pin(sun.x+0.31*(wash-0.5),0.13-0.21*bottom);
        let pool=mix(stone,jade,0.31*wash)+fog*sq(reed)*pin(bottom,0.13);
        let reflection=mix(red,pollen,ripple)*path*(0.17+0.93*sq(wash));
        let live=height(127.*satur(abs(x)*0.61),0);
        c=pool+reflection+fog*ripple*(0.13+live+glint)*sq(reed);
    }
    let xBoat=0.337*sin(0.21*t+1.37*edition(162.))+0.21;
    let boat=q.p-vec2f(xBoat,karstRill(xBoat)+0.053);
    c=mix(c,soot,karstFerry(boat,aa));
    c+=pollen*pin(length(boat-vec2f(-0.031,0.037)),0.017)*(0.83+s.lead.z);
    // A dark bank of pines crosses the near edge of the scroll.
    let cliff=0.61*abs(x-0.13*drift)-0.53+0.17*veil;
    let branch=weaveCloud(vec2f(11.9*x,27.*y)+0.31*sky);
    let near=y+1.067-cliff-0.17*branch;
    let leaves=smoothstep(0.51,0.81,branch);
    let lower=soot+jade*(0.39*sq(branch)+0.31*leaves)*pin(near,0.19);
    c=mix(lower,c,smoothstep(-0.024,0.031,near));
    c+=red*pin(near,0.119)*leaves+pollen*dust(17.*wind,t)*(0.31+glint);
    if x>0.29 && x<1.99 && y<0.59 {
        let p=q.p-vec2f(1.179+0.53*drift,-0.393);
        let tree=karstPine(p,aa);
        c=mix(c,soot+0.27*jade*tree.y+0.39*red*leaves*tree.y,tree.x);
    }
    return expose(q,c*(0.83+0.23*fibres));
}
