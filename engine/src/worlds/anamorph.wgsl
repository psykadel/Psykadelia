// A cylindrical mirror resolves a kingfisher in a fan of ink on paper.
// Both views use the same plate. The long blue wing and the russet
// throat unfurl across the table as the bird turns its head.
const MIRROR_R=0.517;
const MIRROR_H=0.991;
fn anamorphTilt()->f32 {
    return 0.419+0.051*cos(0.29*s.orbit.x+edition(203.));
}
fn anamorphCenter()->vec2f {
    return vec2f(0.091*sin(0.37*s.orbit.x)+0.061*s.pose.x,-0.119);
}
fn anamorphFold(x:f32,z:f32,note:f32)->Fold {
    let a=x*2.31;
    let r=1.03+0.37*note+0.91*z;
    let p=anamorphCenter()+vec2f(r*sin(a),-anamorphTilt()*r*cos(a)-0.177);
    return Fold(p,0.43-0.31*z,1.31*a+2.37*z);
}
fn anamorphOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    let r=MIRROR_R*(1.+0.21*k)+0.091*note+scatter;
    return anamorphCenter()+vec2f(r*cos(a),MIRROR_H+r*sin(a)*anamorphTilt());
}

// Solve for the normal that reflects a ray from the eye to the paper.
// For polar coordinates (r,phi) on the table the outgoing ray has
// azimuth 2a. Its offset from the cylinder axis is R sin(a).
fn anamorphNormal(r:f32,phi:f32)->f32 {
    let k=min(0.99999,MIRROR_R/max(0.001,r));
    var a=phi/(2.-k);
    for(var i=0;i<3;i++) {
        let y=k*sin(a);
        let slope=2.-k*cos(a)*inverseSqrt(max(0.00001,1.-y*y));
        a=clamp(a-(2.*a-asin(y)-phi)/slope,-0.5*PI,0.5*PI);
    }
    return a;
}

fn anamorphFeathers(p:vec2f,aa:f32)->vec2f {
    let w=p*vec2f(21.7,33.1);
    let u=fract(vec2f(w.x+floor(w.y)*0.5,w.y))-0.5;
    let arc=length((u-vec2f(0.,0.157))*vec2f(1.,0.91));
    let tip=pin(arc-0.449,0.053+7.*aa)*(1.-smoothstep(0.013,0.217,u.y));
    let dotlet=pin(length(u-vec2f(-0.091,0.071)),0.089+11.*aa);
    let fade=1.-smoothstep(0.011,0.027,aa);
    return vec2f(tip,dotlet)*fade;
}

fn anamorphPlate(p:vec2f,aa:f32,lights:vec3f,t:f32)->vec3f {
    let ink=vec3f(0.007,0.011,0.039);
    let sea=vec3f(0.041,0.091,0.271);
    let lapis=vec3f(0.009,0.191,0.73);
    let turquoise=vec3f(0.009,0.97,1.37);
    let vermilion=vec3f(1.19,0.119,0.007);
    let gold=vec3f(1.71,0.59,0.011);
    let paper=vec3f(1.41,1.19,0.73);
    let pearl=vec3f(1.79,1.71,1.31);
    let stamp=weaveCloud(p*49.71);
    let shape=weaveCloud(p*vec2f(7.31,11.71));
    let wash=sq(0.51+0.49*stamp);
    let stain=sq(shape);
    let sun=length(p-vec2f(0.207,0.149));
    let disc=1.-smoothstep(0.217-aa,0.217+aa,sun);
    let river=p.y+0.217-0.031*sin(6.71*p.x+0.31*t);
    let ripple=pin(sin(119.*river+0.37*shape+1.31*t),0.153+31.*aa);
    let pool=mix(sea,turquoise,0.13+0.37*shape);
    var c=mix(paper,vermilion,disc)*(0.31+0.41*shape)*wash;
    c=mix(pool*(0.39+ripple*lights.x)*wash,c,smoothstep(-aa,aa,river));
    c+=gold*pin(sun-0.217,0.004)*(0.47+lights.z);
    let twig=p.y+0.321-0.171*p.x-0.017*sin(13.31*p.x);
    let branch=abs(twig)-0.031+0.017*p.x;
    c=mix(ink+vermilion*stain*0.21,c,smoothstep(-aa,aa,branch));
    c+=paper*pin(twig-0.023,0.003)*wash*0.47;

    for(var j=0;j<2;j++) {
        let x=0.001+f32(j)*0.081;
        let foot=p-vec2f(x,-0.321+0.171*x+0.017*sin(13.31*x));
        let shank=taperedStroke(foot,vec2f(-0.031,0.131),vec2f(0.,0.033),0.013,0.009);
        let toe=length(foot-vec2f(0.009,0.007));
        let claw=max(abs(toe-0.027)-0.003,-foot.y-0.009);
        let grip=taperedStroke(foot,vec2f(0.,0.031),vec2f(0.027,0.003),0.011,0.005);
        c=mix(vermilion+gold*wash,c,smoothstep(-aa,aa,min(shank,min(claw,grip))));
    }
    let back=turn(p-vec2f(-0.061,-0.041),0.439);
    let body=oval(back,vec2f(0.191,0.253));
    let rump=turn(p-vec2f(-0.243,-0.231),0.73);
    let tail=max(abs(rump.x)-0.067+0.13*rump.y,abs(rump.y)-0.141+1.43*sq(rump.x));
    let flight=pin(sin(143.*rump.x),0.319+31.*aa);
    c=mix(sea+lapis*flight,c,smoothstep(-aa,aa,tail));
    let wing=turn(p-vec2f(-0.157,-0.047),0.531);
    let blanket=oval(wing,vec2f(0.107+0.19*wing.y,0.211));
    let feather=anamorphFeathers(wing,aa);
    let sheen=pin(wing.x+0.051,0.049);
    let primaries=pin(sin(143.*wing.x-4.*wing.y+21.*wing.x*wing.y),0.21+31.*aa);
    let mantle=smoothstep(-0.083,0.011,wing.y+0.37*wing.x);
    let coverts=sea*0.47+lapis*(0.11+0.41*sheen+0.37*feather.x);
    let pattern=mix(0.21*primaries+0.13*sheen,feather.y+0.43*sheen,mantle);
    let quills=turquoise*pattern*(0.61+lights.y);
    let bib=smoothstep(-0.091,-0.071,back.x+0.017*shape);
    let down=pin(sin(141.*back.x+17.*back.y+3.71*stamp),0.29+31.*aa);
    let belly=mix(sea,vermilion+gold*stain,bib)*(0.31+0.19*down+0.79*wash);
    c=mix(belly,c,smoothstep(-aa,aa,body));
    c=mix(coverts+quills,c,smoothstep(-aa,aa,blanket));
    c+=paper*pin(blanket,0.004)*wash*0.37;
    let tilt=0.161+0.139*sin(0.67*t)+0.17*s.pose.y;
    let v=turn(p-vec2f(0.017,0.183),tilt);
    let cheek=oval(v,vec2f(0.193,0.149));
    let jaw=oval(turn(v-vec2f(0.061,-0.089),-0.67),vec2f(0.093,0.119));
    let crest=roundJoin(cheek,jaw,0.033);
    let mask=oval(turn(v-vec2f(-0.023,-0.033),-0.27),vec2f(0.107,0.041));
    let seam=oval(turn(v-vec2f(-0.129,-0.071),-0.47),vec2f(0.059,0.029));
    let bibEdge=oval(turn(v-vec2f(0.109,-0.093),-0.71),vec2f(0.043,0.089));
    let cap=anamorphFeathers(v,aa);
    let crown=lapis*(0.23+cap.x+stain)+turquoise*(0.11+cap.y)*(0.73+lights.z);
    let stripe=pin(v.y-0.019-0.57*v.x*v.x,0.013);
    let face=mix(vermilion+gold*wash,crown,smoothstep(-aa,aa,mask));
    let chin=mix(pearl*(0.23+0.61*wash),face,smoothstep(-aa,aa,min(bibEdge,seam)+0.013*(stamp-0.5)));
    c=mix(chin+turquoise*stripe*0.47,c,smoothstep(-aa,aa,crest));
    let bill=turn(v-vec2f(0.131,0.017),0.047);
    let beak=max(abs(bill.y)+0.121*bill.x-0.041,abs(bill.x-0.161)-0.163);
    let line=pin(bill.y,0.003);
    let horn=ink+turquoise*line*0.43+vermilion*step(bill.y,0.)*0.29;
    c=mix(horn,c,smoothstep(-aa,aa,beak));
    let eye=v-vec2f(0.081,0.017);
    let radius=length(eye);
    c=mix(ink,c,smoothstep(0.033-aa,0.033+aa,radius));
    c+=gold*pin(radius-0.039,0.004)*0.61;
    c+=pearl*pin(length(eye-vec2f(0.009,0.013)),0.004)*(0.57+0.51*lights.z);
    let contour=min(min(body,crest),min(blanket,min(beak,tail)));
    return c*(1.-0.67*pin(contour,0.003+0.31*aa));
}

@fragment fn anamorph(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,198u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let aa=fieldPixel();
    let tilt=anamorphTilt();
    let p=q.p-anamorphCenter();
    let pan=tanh(p.x);
    let margin=abs(p.x)-MIRROR_R;
    let depth=sqrt(max(0.,MIRROR_R*MIRROR_R-p.x*p.x));
    let h=p.y+tilt*depth;
    let side=max(margin,max(-h,h-MIRROR_H));
    let cap=vec2f(p.x,(p.y-MIRROR_H)/tilt);
    let rim=(length(cap)-MIRROR_R)*tilt;
    let brass=vec3f(1.47,0.53,0.053);
    let nickel=vec3f(0.21,0.51,0.71);
    let silver=vec3f(1.43,1.61,1.67);
    let ink=vec3f(0.003,0.013,0.039);
    let floorPoint=vec2f(p.x,p.y/tilt);
    let r=length(floorPoint);
    let phi=atan2(floorPoint.x,-floorPoint.y);
    let grain=weaveCloud(p*41.71);
    let bass=front(0u,vec4f(0.29*r),0.23,0.43,pan);
    let snare=front(2u,vec4f(0.53*abs(p.y)),0.27,0.33,pan);
    let glint=front(4u,vec4f(0.71*abs(p.x)),0.29,0.33,pan);
    let note=height(127.*satur(0.5+0.27*p.x),0);
    let yaw=0.21*sin(0.31*t+0.93*edition(203.))+0.051*s.pose.x;
    // Trace either a direct view of the table or a reflected ray.
    var mark=floorPoint;
    if side<0. {
        let normal=vec2f(p.x,-depth)/MIRROR_R;
        let outgoing=vec2f(-2.*normal.x*normal.y,1.-2.*normal.y*normal.y);
        mark=MIRROR_R*normal+(h/tilt)*outgoing;
    }
    let d=length(mark);
    let table=turn(mark,-yaw);
    let angle=atan2(table.x,-table.y);
    let a=anamorphNormal(d,angle);
    let run=d*cos(angle-2.*a)-MIRROR_R*cos(a);
    let projected=tilt*run;
    let image=vec2f(MIRROR_R*sin(a),projected-tilt*MIRROR_R*cos(a)-0.277);
    let plate=anamorphPlate(image,aa,vec3f(bass,snare,glint),t);
    let border=max(abs(projected-0.493)-0.463,0.71*(abs(a)-1.39));
    let rule=pin(border,0.009)+0.53*pin(border+0.023,0.003);
    let chart=pin(sin(53.*d),0.137)+pin(sin(36.*phi),0.119);
    let base=ink+nickel*sq(grain)*0.31+brass*chart*grain*0.19;
    let picture=mix(plate,base,smoothstep(-aa,aa,border))+brass*rule*(0.37+note);
    let shadow=0.79-0.71*pin(r-MIRROR_R,0.239);
    let etch=pin(sin(131.*d),0.193);
    var c=picture*shadow*(0.73+0.53*grain)+brass*etch*0.057;
    let sweep=p.x+0.131*sin(0.37*t);
    let column=pin(sweep+0.351,0.037)+0.41*pin(sweep-0.371,0.013);
    let castLight=0.41+0.57*(depth/MIRROR_R);
    let flutes=pin(sin(177.*margin),0.27+43.*aa)*pin(margin,0.039);
    let gloss=silver*column*(0.11+0.19*glint)+nickel*pin(margin+0.039,0.021)+brass*flutes;
    let metal=picture*castLight+gloss+silver*pin(side,0.009)*(0.31+0.31*snare);
    c=mix(metal,c,smoothstep(-aa,aa,side));
    let ball=pin(length(cap)-0.071,0.009);
    let center=ink+nickel*grain*sq(0.53+0.47*sin(11.31*cap.x+0.31*t));
    c=mix(center+brass*ball,c,smoothstep(-aa,aa,rim));
    c+=silver*pin(rim,0.007)*(0.37+0.23*note+0.41*glint);
    c+=brass*pin(rim+0.013,0.005)*(0.43+snare);
    c+=silver*dust(17.71*p,t)*(0.27+glint);
    return expose(q,c);
}
