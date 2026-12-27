// A swimming drawing on fired clay. In the spirit of the Marine Style
// flask from Palaikastro, the arms fill even the spaces between waves.
// An arched stem turns into a logarithmic curl at its narrow end.
fn thalassaTilt()->f32 {
    return 0.31+0.31*sin(0.29*s.orbit.x+1.71*edition(173.))+0.11*s.poise.x;
}
fn thalassaDrift()->vec2f {
    return vec2f(0.13*cos(0.41*s.orbit.x),0.079*sin(0.53*s.orbit.x)+0.057*s.poise.y);
}
fn thalassaFold(x:f32,z:f32,note:f32)->Fold {
    let angle=PI*x;
    let a=angle+0.17*sin(4.*angle+0.39*s.orbit.x+1.71*z);
    let n=0.079*cos(8.*angle-0.71*s.orbit.x+0.71*z);
    let r=0.91+n+0.43*z+note*0.43;
    let p=r*vec2f(1.47*sin(a),-0.91*cos(a));
    return Fold(thalassaDrift()+p*0.79,0.47-0.21*z,4.31*x+1.37*z);
}
fn thalassaOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    let r=0.57+0.27*k+scatter+0.17*note;
    return thalassaDrift()+turn(vec2f(cos(a),0.67*sin(a))*r,thalassaTilt());
}

struct ThalassaBrush { ink:f32, cups:f32, line:f32 }
fn thalassaArm(p:vec2f,angle:f32,len:f32,r:f32,swing:f32,flip:f32)->ThalassaBrush {
    let v=turn(p,-angle)*vec2f(1.,flip);
    let u=satur(v.x/len);
    let bend=u*(1.-u);
    let y=v.y-bend*(len*0.31+4.*swing*sin(PI*u));
    let w=0.081-0.043*u;
    let stem=length(vec2f(v.x-u*len,y))-w;
    let spots=length(vec2f(fract(13.*v.x)-0.5,13.*(y+w*0.39)));
    var brush=ThalassaBrush(stem,pin(spots-0.21,0.079),pin(y-w*0.43,0.007));
    // Match the tangent at the socket. The second whorl is narrower
    // and carries proportionally smaller suckers than the first.
    let cap=v-vec2f(len,-r);
    if dot(cap,cap)>sq(r+0.061) {return brush;}
    let a=atan2(cap.x,cap.y);
    let rho=length(cap);
    for(var i=0;i<2;i++) {
        let az=a+select(0.,TAU,a<0.)+TAU*f32(i);
        let fall=exp(-0.31*az);
        let d=rho-r*fall;
        let width=0.037*sqrt(fall);
        let edge=abs(d)-width;
        let strip=fract(3.71*az)-0.5;
        let cup=length(vec2f(strip,0.69*d/width+0.23));
        if edge<brush.ink {
            brush=ThalassaBrush(edge,pin(cup-0.21,0.079),pin(d-0.47*width,0.19*width));
        }
    }
    return brush;
}

@fragment fn thalassa(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,168u);
    if q.gain<=0. {return vec4f(0.);}
    let p=turn(q.p-thalassaDrift(),-thalassaTilt());
    let t=s.orbit.x;
    let aa=fieldPixel();
    let soot=vec3f(0.023,0.007,0.043);
    let clay=vec3f(0.93,0.19,0.037);
    let copper=vec3f(1.43,0.63,0.13);
    let sand=vec3f(1.49,1.13,0.57);
    let blue=vec3f(0.011,0.23,0.27);
    let foam=vec3f(0.11,1.13,0.93);
    let rough=weaveCloud(q.p*4.97);
    let grain=noise2(137.*q.p);
    let salt=weaveCloud(q.p*27.7+rough);
    let wave=sin(6.13*q.p.x+0.47*t+q.p.y);
    let border=abs(q.p.y+0.057*wave);
    let r=length(p);
    let wash=front(0u,vec4f(0.53*r),0.27,0.47,tanh(p.x));
    let ground=mix(copper,sand,rough)*sq(0.47+0.57*salt);
    let water=blue*(0.41+0.53*rough)+foam*0.23*sq(salt);
    let band=smoothstep(0.831-aa,0.831+aa,border);
    let row=pin(border-0.891,0.013)+pin(border-0.947,0.007);
    var c=mix(ground,water,band)+copper*row;
    let swirl=pin(sin(border*37.+1.93*wave-0.37*t),0.29);
    c+=sand*0.21*swirl*band;
    c+=clay*pin(salt-0.51,0.063)*(0.17+0.37*wash);
    let side=sign(p.x);
    let v=vec2f(abs(p.x),p.y);
    let angle=0.27*sin(0.49*t+0.67*side);
    let fin=0.041*sin(0.81*t+side);
    let note=height(127.*satur(r*0.67),0);
    for(var i=0;i<4;i++) {
        let n=f32(i);
        let a=0.89-0.71*n+angle*(0.37+0.23*cos(2.71*n));
        let pivot=vec2f(0.061+0.093*sin(0.83*n),0.097-0.041*n);
        let len=0.691+0.47*sin(1.13*n)+fin+0.053*cos(t*0.47+n);
        let size=0.207+0.039*cos(n*3.17+0.41*t)+0.031*s.poise.z;
        let skew=0.17*sin(0.53*t+1.71*n+side*0.67);
        let dir=select(1.,-1.,i==0 || i==2);
        let reach=select(a,max(-1.27,a),i==3);
        let b=thalassaArm(v-pivot,reach,len,size,skew,dir);
        let ink=soot+blue*0.39*rough;
        let spot=mix(clay,foam,note)*(0.37+wash);
        let paint=ink+spot*b.cups+sand*0.31*b.line;
        c=mix(paint,c,smoothstep(-aa,aa,b.ink));
        c+=copper*pin(b.ink,0.006)*(0.41+0.57*note);
    }
    let breath=0.21+0.027*sin(0.71*t)+0.019*s.lead.z;
    let mantle=oval(p-vec2f(0.,0.33),vec2f(breath,0.319));
    let head=oval(p-vec2f(0.,0.097),vec2f(0.239,0.131));
    let d=roundJoin(head,mantle,0.053);
    let eye=turn(v-vec2f(0.173,0.133),-0.13);
    let rim=length(eye);
    let slit=oval(eye,vec2f(0.057,0.027));
    let seed=vec2f(v.x+0.037*sin(11.*p.y+0.51*t),p.y);
    let dots=length(fract(seed*vec2f(13.,11.))-0.5);
    let hood=smoothstep(0.17,0.29,p.y);
    let skin=soot+blue*sq(rough)+clay*0.51*pin(dots-0.27,0.073)*hood;
    let stripe=pin(d+0.047,0.009)*hood;
    let mask=smoothstep(0.049,0.063,rim);
    let iris=mix(clay,copper,rough)*(0.63+0.37*wash);
    let pupil=mix(soot,iris,smoothstep(-aa,aa,slit));
    let dye=foam*0.43*pin(rim-0.071,0.004)+clay*pin(rim-0.081,0.006);
    let face=mix(pupil,skin+clay*stripe,mask)+dye;
    c=mix(face,c,smoothstep(-aa,aa,d))+copper*pin(d,0.007)*hood;
    return expose(q,c*(0.71+0.27*grain));
}
