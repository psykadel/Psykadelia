// A conversation across an oil-lit cotton screen. Two original cut
// silhouettes inspired by Javanese wayang kulit. Project the wrist rods
// along with the forearms. Daylight showing through punched rawhide
// makes the decoration move with the figure as a single piece.
fn kelirSwing()->f32 {
    return TAU*s.wheel.z/4.+2.31*edition(195.);
}
fn kelirFold(x:f32,z:f32,note:f32)->Fold {
    let u=x*1.71;
    let y=-0.73+0.43*note+0.053*cos(5.31*u+kelirSwing())-0.43*z;
    let v=vec2f(u,y+0.11*u*u);
    return Fold(v,0.47-0.27*z,4.37*x+1.91*z);
}
fn kelirOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let x=3.17*(u-0.5);
    let y=0.893-0.057*x*x+0.21*k+0.17*note+scatter;
    return vec2f(x,y);
}

fn kelirPierce(p:vec2f,r:f32,width:f32,teeth:f32)->f32 {
    let a=atan2(p.y,p.x);
    let lengthwise=abs(fract(a*teeth/TAU)-0.5)*r*TAU/teeth;
    return length(vec2f(lengthwise,length(p)-r))-width;
}
// The upper arm turns about a disc at the shoulder. The relatively
// longer lower arm has its own timing, with a halo at each brass pin.
fn kelirRod(p:vec2f,root:vec2f,a:f32,b:f32,gesture:f32,aa:f32)->vec2f {
    let joint=root+turn(vec2f(0.,-0.281),a);
    let hand=joint+turn(vec2f(0.331,0.),b);
    let upper=taperedStroke(p,root,joint,0.039,0.019);
    let lower=taperedStroke(p,joint,hand,0.021,0.013);
    let palm=turn(p-hand,-gesture);
    let pad=oval(palm-vec2f(0.033,0.),vec2f(0.061,0.021));
    let thumb=taperedStroke(palm,vec2f(0.023,0.009),vec2f(0.061,0.041),0.011,0.004);
    let indexFinger=taperedStroke(palm,vec2f(0.031,0.009),vec2f(0.153,0.013),0.013,0.003);
    let littleFinger=taperedStroke(palm,vec2f(0.057,-0.009),vec2f(0.13,-0.019),0.013,0.003);
    let finger=min(pad,min(littleFinger,min(indexFinger,thumb)));
    let pinA=length(p-joint);
    let pinB=length(p-root);
    let pinC=length(p-hand);
    let hinge=min(min(pinA-0.029,pinB-0.049),pinC-0.023);
    let pole=taperedStroke(p,hand,hand+vec2f(-0.17,-1.31),0.004,0.007);
    let d=min(min(finger,pole),min(min(upper,lower),hinge));
    let join=pin(min(pinA,min(pinB,pinC)),0.009);
    let band=pin(hinge+0.009,0.003+aa);
    return vec2f(1.-smoothstep(-aa,aa,d),join+0.39*band);
}

fn kelirShadow(v:vec2f,side:f32,flash:f32,light:vec3f,aa:f32)->vec3f {
    let phase=kelirSwing();
    let t=s.orbit.x;
    let f=0.5+0.5*side;
    let sway=sin(phase+2.71*f);
    let cue=0.47+0.47*cos(2.*phase-2.31*f);
    let lean=0.13*sway+0.039*s.poise.x;
    let pivot=vec2f(-0.673+0.097*sway,-0.679);
    let p=turn(v-pivot,lean)/mix(1.,0.89,f)+vec2f(0.,-0.679);
    let ink=vec3f(0.019,0.003,0.011);
    let ruby=vec3f(0.37,0.011,0.017);
    let gold=vec3f(1.47,0.63,0.053);
    let grain=weaveCloud(57.3*p);
    let joint=vec2f(0.017,0.139);
    let rear=kelirRod(p,joint,0.39*sway-1.13,3.53+0.69*cue,2.71,aa);
    let lead=kelirRod(p,joint,0.27+0.91*cue,0.19+0.71*sway+0.19*s.lead.z,0.37+0.81*cue,aa);
    let u=p.x;
    let y=p.y;
    let ankleA=vec2f(0.223,-0.659);
    let ankleB=vec2f(-0.259,-0.659);
    let legA=taperedStroke(p,vec2f(0.091,-0.371),ankleA,0.061,0.021);
    let legB=taperedStroke(p,vec2f(-0.131,-0.317),ankleB,0.063,0.023);
    let shoeA=taperedStroke(p,ankleA,ankleA+vec2f(0.131,0.),0.029,0.009);
    let shoeB=taperedStroke(p,ankleB,ankleB+vec2f(0.123,0.),0.029,0.009);
    let staff=taperedStroke(p,vec2f(0.,0.27),vec2f(0.,-1.71),0.009,0.013);
    let stand=min(staff,min(min(shoeA,shoeB),min(legA,legB)));
    let hip=vec2f(-0.071,-0.147);
    let coat=oval(turn(p-hip,0.29),vec2f(0.169,0.159));
    let shoulder=oval(turn(p-vec2f(0.011,0.091),-0.23),vec2f(0.131,0.109));
    let waist=taperedStroke(p,joint,hip,0.093,0.079);
    let torso=roundJoin(waist,min(coat,shoulder),0.039);
    let throat=taperedStroke(p,joint,vec2f(0.051,0.319),0.057,0.051);
    let hem=-0.517+0.17*u+0.71*sq(u)+0.017*cos(29.*u);
    let skirt=max(max(abs(u+0.039)-0.11+0.41*y,y+0.141),hem-y);
    let robe=min(torso,skirt);
    let skirtEye=length(fract(turn(p,0.69)*vec2f(13.,21.))-0.5)-0.217;
    let lace=pin(skirt+0.027,0.006)+pin(torso+0.019,0.005);
    let pierced=kelirPierce(p-hip,0.103,0.011,17.);
    let rosette=kelirPierce(p-joint,0.093,0.009,13.);
    let cut=min(min(pierced,rosette),max(skirtEye/17.,skirt+0.041));
    let leather=max(robe,-cut);
    let head=turn(p-vec2f(0.061,0.371),0.17-0.17*f+0.063*sway);
    let brow=oval(head,vec2f(0.141,0.149));
    let cheek=oval(head-vec2f(0.081,-0.093),vec2f(0.093,0.087));
    let nose=taperedStroke(head,vec2f(0.11,0.043),vec2f(0.29,-0.079),0.051,0.004);
    let lip=taperedStroke(head,vec2f(0.131,-0.099),vec2f(0.191,-0.119),0.023,0.007);
    let profile=min(min(nose,lip),roundJoin(cheek,brow,0.027));
    let temple=turn(head-vec2f(-0.013,0.091),0.41+0.21*f);
    let crest=taperedStroke(temple,vec2f(0.),vec2f(0.,0.37),0.157,0.003);
    let horn=length(temple-vec2f(-0.147,0.111));
    let curl=abs(horn-0.11)-0.041;
    let hair=oval(temple-vec2f(-0.131,0.113),vec2f(0.193,0.173));
    let peak=select(crest,hair,f>0.5);
    let bead=kelirPierce(temple-vec2f(-0.147,0.111),0.111,0.011,19.);
    let hat=max(min(peak,curl),-bead);
    let stone=length(head-vec2f(-0.093,-0.111))-0.047;
    let eye=turn(head-vec2f(0.109,0.017),0.17);
    let slit=oval(eye,vec2f(0.041,0.013));
    let iris=length(eye-vec2f(0.017,0.))-0.011;
    let skull=max(min(stone,min(hat,profile)),-max(slit,-iris));
    let d=min(min(min(stand,throat),leather),skull);
    let alpha=1.-smoothstep(-aa,aa,d);
    let inside=ruby*grain*(0.109+0.37*pin(skirt+0.057,0.019));
    let studs=pin(stone+0.019,0.007)+pin(peak+0.021,0.007)+0.61*lace;
    let gild=gold*studs*sq(grain)*(0.29+flash);
    var c=mix(light,ink,rear.x);
    c=mix(c,ink+inside+gild,alpha);
    c=mix(c,ink,lead.x)+gold*(lead.y+rear.y)*(0.47+flash);
    return c+gold*pin(d,0.003+aa)*(0.053+0.13*flash);
}

@fragment fn kelir(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,190u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let aa=fieldPixel();
    let t=s.orbit.x;
    let phase=kelirSwing();
    let pan=tanh(p.x);
    let radius=length(p);
    let kick=front(0u,vec4f(0.57*radius),0.31,0.43,pan);
    let high=front(4u,vec4f(0.37*abs(p.y)),0.27,0.23,pan);
    let flash=front(2u,vec4f(0.51*abs(p.x)),0.23,0.33,pan);
    let glow=height(127.*satur(0.61*radius),0);
    let ink=vec3f(0.027,0.007,0.019);
    let blue=vec3f(0.021,0.053,0.37);
    let red=vec3f(0.47,0.051,0.013);
    let honey=vec3f(1.27,0.51,0.073);
    let ivory=vec3f(1.37,1.17,0.71);
    let cloth=weaveCloud(71.71*p);
    let fold=weaveCloud(p*vec2f(9.71,1.31));
    let lamp=pin(length(p-vec2f(0.31*cos(phase),0.13*sin(phase))),0.63);
    let fabric=0.39+0.39*fold+0.21*cloth;
    let bright=0.53+0.39*glow+0.41*kick+0.23*flash;
    var c=ink+mix(blue,red,lamp)*fabric;
    c+=honey*sq(fabric)*pin(radius,1.319)*bright;
    c+=ivory*lamp*sq(fabric)*(0.47+0.049*sin(7.31*t)+0.29*s.lead.z);
    let mountains=weaveCloud(vec2f(4.37*p.x,0.31*t));
    let ridge=0.47*mountains-0.63+0.11*cos(4.31*p.x);
    c*=0.51+0.49*smoothstep(-0.073,0.093,p.y-ridge);
    let x=abs(p.x);
    let frame=abs(p.y-0.041)-0.79;
    let trim=pin(frame,0.007)+pin(frame+0.039,0.009);
    let print=pin(sin(29.31*p.x+phase),0.47)*pin(frame+0.019,0.039);
    c=mix(c,ink+red*sq(fold),smoothstep(-aa,aa,frame))+honey*(trim+print)*cloth*bright;
    c+=ivory*dust(p*13.71+vec2f(0.,-0.31*t),t)*lamp;
    if p.x<0.51 {c=kelirShadow(p,-1.,high,c,aa);}
    if p.x> -0.51 {c=kelirShadow(vec2f(-p.x,p.y),1.,high,c,aa);}
    return expose(q,c);
}
