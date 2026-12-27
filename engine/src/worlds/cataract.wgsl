// A moonbow grows in the spray. Water accelerates from the brink:
// equal intervals of the texture travel equal intervals of fall time,
// not equal distances down the face of the cliff.
fn cataractTop()->vec2f {
    return vec2f(0.31+0.17*cos(0.19*s.orbit.x+1.37*edition(179.)),0.61+0.039*s.poise.y);
}
fn cataractCurve(fall:f32)->f32 {
    let u=sqrt(max(0.,fall)+0.013);
    return -0.53*u+0.057*sin(3.11*fall+0.47*s.orbit.x)*fall;
}
fn cataractFold(x:f32,z:f32,note:f32)->Fold {
    let u=0.51+0.5*x;
    let h=1.33*u*u;
    let w=cataractCurve(h)-0.47*note+z*(0.39+0.37*u);
    let p=cataractTop()+vec2f(w,-h+0.13*z);
    return Fold(p,0.57-0.29*z,4.71*u-2.71*z);
}
fn cataractOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=u*PI;
    let r=0.81+0.31*k+0.13*note+scatter;
    return vec2f(-0.41,-0.79)+r*vec2f(cos(a),sin(a));
}

fn cataractSwifts(p:vec2f,t:f32,aa:f32)->f32 {
    var birds=0.;
    for(var i=0;i<5;i++) {
        let n=f32(i);
        let path=0.311*t-0.47*n;
        let centre=vec2f(-0.57+0.57*sin(path)+0.13*sin(4.71*n),0.31+0.17*cos(1.71*path)+0.073*n);
        let lean=0.57*sin(1.37*path);
        let q=turn(p-centre,lean);
        let x=abs(q.x);
        let w=0.071-0.009*n;
        let span=satur(x/w);
        let flap=cos(6.17*t+3.71*n);
        let rise=span*w*(0.57*flap+0.49-0.63*span);
        let d=length(vec2f(x-w*span,q.y-rise))-0.011*(1.-span);
        birds=max(birds,1.-smoothstep(-aa,aa,d));
    }
    return birds;
}

@fragment fn cataract(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,174u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let aa=fieldPixel();
    let top=cataractTop();
    let p=q.p;
    let ink=vec3f(0.009,0.011,0.049);
    let dusk=vec3f(0.31,0.039,0.43);
    let peach=vec3f(1.39,0.39,0.13);
    let moon=vec3f(1.53,1.23,0.73);
    let blue=vec3f(0.017,0.31,0.67);
    let foam=vec3f(0.51,1.19,1.47);
    let jade=vec3f(0.007,0.43,0.29);
    let d=p-top;
    let fall=max(-d.y,0.);
    let wind=0.11*t;
    let cirrus=weaveCloud(p*vec2f(2.91,9.73)+vec2f(wind,0.));
    let horizon=0.51+0.39*cos(p.y*3.73);
    let disk=length(p-vec2f(-0.67,0.51+0.053*sin(0.31*t)));
    let halo=pin(disk,0.37);
    var c=ink+dusk*(0.17+0.37*cirrus)+peach*sq(horizon)*cirrus;
    c+=moon*(0.41*halo+1.-smoothstep(0.269-aa,0.269+aa,disk))*(0.47+cirrus);
    c+=moon*dust(p*17.,t);
    let flare=front(4u,vec4f(0.53*fall),0.21,0.23,tanh(p.x));
    let drive=front(0u,vec4f(0.51*abs(fall-1.19)),0.21,0.49,tanh(p.x));
    let lead=height(127.*satur(fall*0.73),0);
    // Layers of basalt. A plateau feeding the fall occupies the right,
    // with two nearer walls cutting into the view from opposite edges.
    for(var i=0;i<4;i++) {
        let n=f32(i);
        let u=p.x+(0.013+0.031*n)*sin(0.21*t)+2.31*n;
        let ridge=weaveCloud(vec2f(3.31*u,17.3));
        let column=weaveCloud(vec2f(u*13.71,p.y*2.37));
        let bluff=weaveCloud(vec2f(u*21.13,p.y*31.31));
        var lip=0.73*ridge-0.11+0.13*cos(3.71*u);
        if i==1 {
            lip=top.y+0.11*(ridge-0.5)+0.21*max(0.,d.x)-0.91*(1.-smoothstep(-0.39,-0.081,d.x));
        }
        if i==2 {lip=-0.53+0.97*ridge-1.27*(p.x+1.17);}
        if i==3 {lip=-1.41+1.73*smoothstep(0.31,1.63,p.x)+0.49*ridge;}
        let cliff=p.y-lip-0.063*(bluff-0.47);
        let ledge=pin(fract(5.1*p.y+0.43*bluff+0.13*column)-0.5,0.079);
        let rim=pin(cliff,0.039);
        let rock=mix(dusk,blue,satur(0.17+0.23*n))*sq(column)*(0.39+bluff);
        let outcrop=ink+rock*(1.-0.17*n)+peach*rim*sq(bluff)*(0.57+flare);
        let moss=jade*sq(bluff)*(0.19+0.51*ledge)*sq(column);
        let haze=0.21*sq(max(0.,1.-n*0.47))*horizon;
        c=mix(outcrop+moss+peach*haze,c,smoothstep(-aa,aa,cliff));
    }
    let curve=cataractCurve(fall);
    let width=0.17+0.073*fall+0.019*lead;
    let flow=sqrt(0.013+fall);
    let x=(d.x-curve)/width;
    let path=vec2f(4.7*x,7.31*(flow-0.61*t));
    let stream=weaveCloud(path);
    let silk=weaveCloud(path*vec2f(3.11,1.39)+stream);
    let glass=pin(abs(x)-0.63,0.13);
    let lip=smoothstep(-0.017,0.039,-d.y);
    let curtain=(1.-smoothstep(0.67,1.19,abs(x)+0.61*(silk-0.5)))*lip;
    let threads=0.29+0.57*stream+0.47*silk+0.19*glass+0.39*flare;
    let cascade=blue*(0.39+lead)+foam*sq(threads)*(0.53+0.31*drive);
    c=mix(c,cascade,curtain);
    let jet=pin(abs(x)-1.31,0.057)*pin(fall-0.71,0.73);
    c+=foam*jet*sq(stream)*lip;
    let foot=p-vec2f(top.x-0.61,-0.67);
    let fog=weaveCloud(foot*vec2f(3.73,5.11)+vec2f(wind,-0.73*t));
    let mist=pin(foot.y-0.11*fog,0.27)*pin(foot.x,0.83);
    c+=foam*mist*sq(fog)*(0.79+0.71*drive);
    let arc=length(foot+vec2f(0.27,0.51))-0.893;
    let bands=0.51+0.49*cos(vec3f(-2.17,0.,2.17)+43.*arc+0.39*s.chord.x);
    c+=bands*pin(arc,0.059)*sq(fog)*(0.31+flare)*pin(foot.x,0.91);
    let river=p.y+0.71;
    let ripples=weaveCloud(vec2f(4.71*p.x+0.47*t,29.*river+1.31*t));
    let water=ink+mix(blue,foam,ripples)*sq(ripples)*pin(foot.x,0.51);
    c=mix(water,c,smoothstep(-0.11,0.061,river+0.073*ripples));
    c+=foam*dust(foot*17.+vec2f(0.71*t,-1.31*t),t)*mist*(0.71+1.71*drive);
    c=mix(c,ink,cataractSwifts(p,t,aa));
    return expose(q,c);
}
