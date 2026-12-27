// Two illuminated hands keep a liquid star suspended between them.
// The fingers bend at three joints in sequence. One hand closes as
// the other opens, without reversing the light in the drop.
fn alkahestTurn()->f32 {
    return 0.37*sin(0.24*s.orbit.x+1.61*edition(164.))+0.11*s.poise.x;
}
fn alkahestAxis()->vec2f {
    return vec2f(0.071*sin(0.63*s.orbit.x),0.057*s.melody.y);
}
fn alkahestFold(x:f32,z:f32,note:f32)->Fold {
    let a=PI*x+alkahestTurn();
    let r=0.291+0.19*z+0.51*note;
    let curl=0.31*z*sin(5.*a-0.61*s.orbit.x);
    let orbit=turn(vec2f(r*(1.+0.37*z)+curl,0.),a+1.31*z);
    return Fold(alkahestAxis()+orbit,0.41+0.13*cos(a)-0.21*z,3.*x+z*3.);
}
fn alkahestOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    let r=0.97+scatter+0.16*k+0.19*note;
    return turn(vec2f(1.43*cos(a),sin(a))*r,alkahestTurn());
}

fn alkahestHand(p:vec2f,side:f32,sky:vec3f,aa:f32)->vec3f {
    if p.y>0.29 || p.x>0.73 {return sky;}
    let t=s.orbit.x;
    let gold=vec3f(1.21,0.41,0.071);
    let ink=vec3f(0.007,0.004,0.039);
    let shell=vec3f(0.37,0.029,0.061);
    let opal=vec3f(0.039,0.79,1.17);
    let aqua=vec3f(0.011,0.073,0.29);
    let wrist=vec2f(-0.63,-0.53);
    let heel=vec2f(-0.391,-0.51);
    let arch=vec2f(-0.15,-0.533);
    let arm=taperedStroke(p,vec2f(-2.57,-1.37),wrist,0.331,0.131);
    let palm=taperedStroke(p,heel,arch,0.189,0.21);
    let root=taperedStroke(p,wrist,heel,0.131,0.193);
    var d=roundJoin(arm,min(root,palm),0.073);
    let pulse=sin(0.87*t+side*1.61);
    let pad=heel+vec2f(-0.119,0.247);
    let tip=pad+vec2f(0.053+0.039*pulse,0.183);
    let thumb=min(taperedStroke(p,heel,pad,0.143,0.077),taperedStroke(p,pad,tip,0.073,0.043));
    d=roundJoin(d,thumb,0.097);
    let bead=length(p-pad);
    var rings=pin(bead-0.113,0.011);
    var nails=oval(p-tip+vec2f(0.,0.017),vec2f(0.031,0.043));
    var flash=0.;
    for(var i=0;i<4;i++) {
        let f=f32(i);
        let bend=0.11*sin(0.87*t+1.61*side-0.67*f)+0.13*s.poise.y;
        let base=arch+vec2f(-0.023*sq(f-1.13),0.15-0.101*f);
        let curl=0.33+0.21*cos(t*0.53+1.3*f)+0.09*s.lead.y;
        let arc=0.057-0.11*f+bend;
        let scale=1.-0.081*sq(f-1.13);
        let knuckle=base+turn(vec2f(0.289*scale,0.),arc);
        let joint=knuckle+turn(vec2f(0.193*scale,0.),arc+curl);
        let end=joint+turn(vec2f(0.157*scale,0.),arc+curl+0.273);
        let bone=taperedStroke(p,base,knuckle,0.067,0.051);
        let finger=min(bone,taperedStroke(p,knuckle,joint,0.051,0.039));
        d=roundJoin(d,min(finger,taperedStroke(p,joint,end,0.041,0.026)),0.019);
        let nail=turn(p-end,-arc-curl-0.273);
        nails=min(nails,oval(nail+vec2f(0.021,0.),vec2f(0.041,0.017)));
        let band=turn(p-mix(base,knuckle,0.61),-arc);
        let ring=pin(abs(band.x)-0.013,0.004)*pin(band.y,0.063);
        rings+=ring+0.27*pin(length(p-joint),0.033);
        let live=height(17.+29.*f,0);
        flash+=pin(length(p-end),0.037)*(0.31+live+0.71*s.kit.z);
    }
    if d>0.127 {return sky;}
    let cord=turn(p-wrist,-0.41);
    let cuff=pin(cord.x,0.041)+pin(cord.x+0.089,0.009)+pin(cord.x-0.061,0.011);
    let stone=length(vec2f(cord.x,fract(cord.y*13.1)-0.5)*vec2f(1.,0.081));
    let back=p-mix(heel,arch,0.43);
    let a=atan2(back.y,back.x);
    let r=length(back);
    let sweep=0.39+0.39*cos(11.*a-13.*r+0.13*t);
    let petals=pin(r-0.093-0.089*sweep,0.006);
    let foil=sin(41.*r-3.13*sweep-0.21*t);
    let sleeve=smoothstep(0.13,0.19,-cord.x);
    let glass=fract(cord*vec2f(9.31,11.79))-0.5;
    let ruby=abs(glass.x)+abs(glass.y);
    let hem=pin(ruby-0.53,0.079);
    let surge=front(2u,vec4f(0.59*abs(p.x+0.57)),0.31,0.39,side*0.61);
    var c=ink+shell*(0.073+0.19*pin(d,0.063))+aqua*(0.17+0.079*foil);
    c+=sleeve*(shell*pin(ruby,0.37)+gold*(0.13+0.17*foil)*hem);
    c+=gold*(0.61*rings+0.47*petals+0.29*cuff+0.37*pin(r-0.073,0.007));
    c+=opal*(pin(r,0.031)+pin(stone,0.017)+0.37*pin(nails,0.007))*(0.53+surge);
    c+=gold*pin(d+0.031,0.003)*(0.31+0.19*foil);
    let rim=pin(d,0.006)*(0.49+0.61*surge);
    let bloom=0.37*(1.-smoothstep(0.011,0.123,d))*flash;
    return mix(c,sky,smoothstep(-aa,aa,d))+gold*rim+opal*bloom;
}

@fragment fn alkahest(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,159u);
    if q.gain<=0. {return vec4f(0.);}
    let aa=fieldPixel();
    let t=s.orbit.x;
    let p=turn(q.p,-alkahestTurn());
    let dusk=vec3f(0.051,0.009,0.113);
    let wine=vec3f(0.47,0.017,0.101);
    let gold=vec3f(1.71,0.71,0.079);
    let teal=vec3f(0.019,0.91,0.93);
    let milk=vec3f(1.37,1.61,1.31);
    let r=length(p);
    let a=atan2(p.y,p.x);
    let wind=weaveCloud(p*3.41+vec2f(0.071*t,0.17*t));
    let scroll=weaveCloud(p*7.91-0.61*wind+1.21*sin(4.*a+0.31*t));
    let drop=q.p-alkahestAxis();
    let h=length(drop);
    let beat=front(0u,vec4f(0.57*h),0.21,0.53,0.);
    let lens=sin(9.*r+0.47*t+1.93*scroll);
    let ray=pin(sin(27.*a+1.3*r+0.21*t),0.27);
    var c=dusk+wine*sq(scroll)*(0.39+0.37*lens)+gold*ray*sq(wind)*pin(r-0.53,0.19);
    c+=gold*0.24*(pin(r-0.81,0.004)+pin(r-0.853,0.009)+pin(r-1.31,0.007));
    c+=gold*dust(p*19.+wind,t)*(0.61+s.kit.z);
    let lift=0.059*sin(0.87*t)+0.089*s.poise.z;
    c=alkahestHand(p+vec2f(0.,lift),-1.,c,aa);
    c=alkahestHand(-p+vec2f(0.,lift),1.,c,aa);
    let phi=atan2(drop.y,drop.x);
    let wave=cos(3.*phi+0.61*t)+0.57*sin(5.*phi-0.71*t);
    let d=h-0.213-0.017*wave-0.041*s.lead.y-0.019*beat;
    let pool=weaveCloud(drop*9.17+vec2f(0.71*sin(0.31*t),-0.47*t));
    let fire=pin(h-0.13*pool-0.029*wave,0.019);
    let star=pin(drop.x,0.007)*pin(drop.y,0.29)+pin(drop.y,0.007)*pin(drop.x,0.29);
    let tar=teal*sq(sq(pool))+wine*0.29*(1.-pool)+gold*fire*(0.43+0.39*beat);
    c=mix(tar,c,smoothstep(-aa,aa,d))+teal*pin(d,0.037)*(0.23+0.31*beat);
    c+=milk*pin(d,0.007)*0.51+gold*star*(0.39+0.71*s.lead.z);
    return expose(q,c);
}
