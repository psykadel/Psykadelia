// Three arms of nine radio antennas. Look east along one of the rails.
// The dishes share a pointing direction. Phase differences across the
// array become overlapping fans of light in the sky.
fn interferometerAim()->vec3f {
    let t=s.orbit.x;
    let yaw=0.951+0.479*sin(t*0.371+edition(217.));
    let el=0.711+0.311*sin(0.173*t+2.17*edition(217.))+0.091*s.gesture.z;
    return vec3f(cos(yaw)*cos(el),sin(el),sin(yaw)*cos(el));
}
fn interferometerFold(x:f32,z:f32,note:f32)->Fold {
    let arc=0.337*x*x+0.17*interferometerAim().x*x;
    let h=0.337+0.37*note+0.73*z+arc;
    return Fold(vec2f(1.87*x,h),0.57-0.31*z,2.17*x-2.31*z);
}
fn interferometerOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=0.51+2.13*u;
    let r=0.917+0.31*k+0.51*note+scatter;
    return vec2f(r*cos(a),r*sin(a)-0.11);
}

fn antennaLight(v:vec2f,aa:f32,side:f32)->vec3f {
    let low=vec3f(0.013,0.009,0.033);
    let violet=vec3f(0.137,0.091,0.251);
    let ice=vec3f(0.371,0.571,0.931);
    let x=v.x;
    let face=smoothstep(-0.17-aa,-0.17+aa,x);
    let stripe=pin(x+0.17,0.013+aa);
    let panel=0.69+0.31*cos(x*39.);
    let gap=pin(abs(v.y+0.71)-0.091,0.017);
    let shine=face*(panel-gap*0.57);
    let shadow=pin(v.y+0.57,0.051);
    let outline=pin(abs(x)-0.221,0.013+0.59*aa);
    let rung=abs(fract((v.y+1.)*19.)-0.5)/19.;
    let rail=pin(abs(x-0.073)-0.043,0.007+0.49*aa);
    let ladder=(pin(x-0.073,0.057)*pin(rung,0.011)+rail)*(1.-smoothstep(-0.73,-0.57,v.y));
    let window=max(abs(x+0.019)-0.173,abs(v.y+0.493)-0.057);
    let hull=low+violet*shine+ice*(stripe*0.43+0.73*outline+0.31*ladder+side*0.17);
    let panes=low+ice*(0.21+0.19*cos(x*57.))*(0.91+side);
    return mix(panes,hull*(1.-0.71*shadow),smoothstep(-aa,aa,window));
}

// Solve for both intersections with a paraboloid. At grazing incidence
// the near side of the bowl hides the far rim. U and V measure offsets
// in the plane normal to the pointing axis.
fn antenna(pos:vec2f,aim:vec3f,aa:f32,signal:vec3f,sky:vec3f)->vec3f {
    let night=vec3f(0.011,0.007,0.037);
    let dark=vec3f(0.057,0.037,0.173);
    let steel=vec3f(0.211,0.241,0.439);
    let azure=vec3f(0.19,0.731,1.27);
    let frost=vec3f(1.17,1.37,1.71);
    let flame=vec3f(1.71,0.31,0.053);
    let flat=length(aim.xy);
    let axis=aim.xy/flat;
    let across=vec2f(axis.y,-axis.x);
    let p=vec2f(dot(across,pos),dot(axis,pos));
    let f=aim.z;
    let base=abs(pos.x)-0.231-0.097*pin(pos.y+0.491,0.151);
    let post=max(abs(pos.y+0.763)-0.377,base);
    let foot=max(abs(pos.y+1.147)-0.059,abs(pos.x)-0.419);
    let leg=taperedStroke(vec2f(abs(pos.x),pos.y),vec2f(0.31,-0.39),vec2f(0.057,0.047),0.043,0.057);
    let hub=length(pos)-0.127;
    let cradle=taperedStroke(p,vec2f(0.),vec2f(0.,0.37*flat),0.131,0.271);
    let yoke=min(hub,min(cradle,leg));
    let support=min(min(post,foot),yoke);
    let deck=antennaLight(pos,aa,signal.x);
    let seam=pin(yoke+0.017,0.017);
    let truss=mix(night,steel,0.31+0.27*cos(pos.x*59.))+azure*0.39*seam;
    let wheel=dark+azure*0.47*pin(hub+0.029,0.011+aa)+steel*pin(length(pos),0.057);
    let structure=select(mix(truss,wheel,1.-smoothstep(-aa,aa,hub)),deck,pos.y< -0.39);
    var c=mix(structure,sky,smoothstep(-aa,aa,support));
    c+=flame*pin(abs(pos.x)-0.239,0.019+aa)*pin(pos.y+0.437,0.039+aa)*(0.31+signal.z);

    let U=p.x;
    let k=0.37*flat;
    let det=f*f+4.*k*(p.y-0.18*flat-k*U*U);
    let root=sqrt(max(0.,det));
    let near=(-f-root)/(2.*k);
    let far=(-f+root)/(2.*k);
    let back=U*U+near*near<1.;
    let V=select(far,near,back);
    let r=length(vec2f(U,V));
    let local=vec2f(abs(U)-1.,abs(p.y-0.55*flat)-f*sqrt(max(0.,1.-U*U)));
    let rim=max(local.x,local.y);
    let bowl=max(r-1.,-det/(4.*k));
    if bowl<3.*aa || abs(rim)<2.*aa {
        let a=atan2(V,U);
        let tilt=atan2(across.y,across.x);
        let spoke=abs(fract(16.*(a-tilt)/PI+0.5)-0.5)*r*PI/16.;
        let seam=abs(fract(6.*r+0.5)-0.5)/6.;
        let cut=pin(min(seam,spoke),0.004+0.39*aa);
        let light=0.531+0.437*V+0.213*U;
        let facets=0.13*cos(32.*(a-tilt))+0.1*cos(37.71*r);
        let hue=0.21+0.21*signal.y+0.11*signal.x;
        let shade=mix(steel,azure,hue)*sq(light+facets+0.31);
        let reflect=pin(0.71*V+0.41*U-0.49,0.17);
        let panel=shade*(1.-0.71*cut)+frost*reflect*(0.11+0.31*signal.y);
        let ribs=dark+steel*pin(spoke,0.011+0.39*aa)*(0.47+0.39*signal.z);
        let color=select(mix(night,panel,smoothstep(0.119,0.17,r)),ribs,back);
        let blur=aa*(0.61+0.71/max(0.21,root));
        c=mix(c,color,1.-smoothstep(-blur,blur,bowl));
    }
    let focus=vec2f(0.,flat*0.873);
    let orientation=atan2(aim.x,aim.y);
    var strut=3.;
    for(var j=0;j<4;j++){
        let a=PI*(0.25+0.5*f32(j))+orientation;
        let point=0.691*vec2f(cos(a),f*sin(a));
        let root=point+vec2f(0.,flat*0.357);
        let apex=focus+0.093*point;
        strut=min(strut,taperedStroke(p,root,apex,0.013,0.009));
    }
    let shade=mix(night,steel,pin(p.x,0.171));
    c=mix(shade,c,smoothstep(-aa,aa,strut));
    c+=frost*pin(rim,0.009+0.37*aa)*(0.53+0.39*signal.y);
    let head=p-focus;
    let feed=max(abs(head.y)-0.091,abs(head.x)-0.097+0.39*head.y);
    let metal=dark+steel*pin(head.x+0.037,0.029);
    c=mix(metal,c,smoothstep(-aa,aa,feed));
    let lamp=length(head-vec2f(0.,0.093));
    c+=flame*pin(lamp,0.053+aa)*(0.53+signal.z)+frost*pin(lamp,0.021+aa)*signal.x;
    return c;
}

// Crossed fringes from a pair of distant emitters. The lower lobes
// wash through the same frequency bins lighting the antenna feeds.
fn radioSky(p:vec2f,aim:vec3f,beat:vec3f,level:f32)->vec3f {
    let t=s.orbit.x;
    let night=vec3f(0.004,0.009,0.053);
    let cobalt=vec3f(0.039,0.103,0.531);
    let violet=vec3f(0.391,0.049,0.571);
    let mint=vec3f(0.091,1.19,1.17);
    let amber=vec3f(1.73,0.41,0.051);
    let white=vec3f(1.57,1.31,1.73);
    let v=turn(p,0.61)+vec2f(0.093*t,-0.17);
    let cloud=weaveCloud(2.91*v);
    let drift=weaveCloud(4.71*v+1.37*cloud);
    let vapour=weaveCloud(v*vec2f(5.11,27.37)+2.57*drift);
    let gas=0.39*cloud+0.31*drift+0.3*vapour;
    let nebula=mix(violet,mint,smoothstep(0.51,0.87,gas))*sq(gas)*pin(v.y,0.47);
    let sun=vec2f(0.11,0.17)+0.79*aim.xy;
    let rel=p-sun;
    let rad=length(rel);
    let flare=pin(rel.y,0.009)*pin(rel.x,0.131);
    let sky=p*1.17-0.11*aim.xy;
    let stars=dust(17.13*sky,t)+0.71*dust(31.79*sky,t)+0.29*dust(57.31*sky,t);
    var c=night+cobalt*sq(drift)*0.57+nebula+white*stars;
    let q=turn(rel,0.57*sin(0.39*t));
    let a=length(q+vec2f(0.51,0.21));
    let b=length(q-vec2f(0.51,0.21));
    let phase=TAU*s.wheel.x/4.;
    let ring=sin(29.7*rad-phase);
    let difference=sin((a-b)*11.31+0.53*sin(phase));
    let wave=pin(difference,0.23);
    let lobe=pin(ring,0.151);
    let bright=0.29+0.47*level+0.31*beat.y;
    c+=mint*(0.11*wave+lobe)*sq(bright)*pin(rad,0.731)*(0.133+0.917*wave);
    c+=violet*pin(rad,0.21)+mint*pin(rad,0.051);
    c+=white*(pin(rad,0.017)+flare)*(0.71+level+beat.x);
    c+=amber*pin(p.y,0.057)*(0.61+0.53*gas+0.31*beat.z);
    return c;
}

@fragment fn interferometer(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,212u);
    if q.gain<=0. {return vec4f(0.);}
    let aa=fieldPixel();
    let t=s.orbit.x;
    let p=q.p+vec2f(0.,0.143);
    let pan=tanh(p.x);
    let level=height(127.*(0.5+0.47*pan),0);
    let kick=front(0u,vec4f(0.53*abs(p.y)),0.31,0.41,pan);
    let snare=front(2u,vec4f(0.41*abs(p.x)),0.27,0.37,pan);
    let hat=front(4u,vec4f(0.53*abs(0.71-p.y)),0.29,0.31,pan);
    let beat=vec3f(kick,snare,hat);
    let aim=interferometerAim();
    let night=vec3f(0.009,0.007,0.033);
    let wine=vec3f(0.179,0.037,0.091);
    let blue=vec3f(0.079,0.21,0.53);
    let dusk=vec3f(1.19,0.17,0.059);
    let gold=vec3f(1.51,0.61,0.137);
    var c=night;
    if p.y>-aa {
        c=radioSky(p,aim,beat,level);
        let land=weaveCloud(vec2f(p.x*3.91,7.13));
        let height=0.041+0.273*sq(land)+0.047*cos(3.17*p.x-1.47);
        let slope=weaveCloud(p*vec2f(17.31,5.71)+17.1*land);
        let rock=night+blue*sq(slope)*0.31+wine*sq(land);
        let edge=pin(p.y-height,0.007);
        c=mix(rock,c,smoothstep(-aa,aa,p.y-height))+dusk*edge*sq(slope);
    }
    let hub=vec2f(7.37,28.67);
    let spacing=vec2f(0.311,0.951)*3.;
    if p.y<aa {
        let z=1.79*1.71/max(-p.y,aa);
        let plain=vec2f(z*p.x/1.71,z);
        let h=plain-hub;
        let line=abs(h.x*0.951-h.y*0.311);
        let limit=smoothstep(0.061,0.31,-p.y);
        let soil=mix(0.47,weaveCloud(plain*vec2f(0.93,3.71)),limit);
        let parched=mix(0.39,weaveCloud(plain*vec2f(3.71,9.31)+1.71*soil),sq(limit));
        let rail=pin(line-0.391,0.037+aa*z);
        let strip=pin(line,0.319);
        let sky=max(0.,0.73-0.391*abs(p.x));
        let dirt=wine*(0.31*sky+0.47*soil)+blue*0.11*parched;
        let pulse=pin(cos(0.691*z-TAU*s.wheel.z/4.),0.29);
        let beam=strip*pulse*(0.29+kick+0.53*level);
        let ballast=pin(cos(z*9.71),0.31)*pin(line,0.59)*limit;
        let floor=night+dirt*sq(0.51+parched)*(1.-ballast);
        let red=wine*pin(p.y,0.057)*(0.43+0.113*snare);
        let sand=floor+red+(gold*rail*0.43+dusk*beam)*smoothstep(0.,0.041,-p.y);
        c=mix(c,sand,smoothstep(-aa,aa,-p.y));
    }
    if p.y<0.43 {
        for(var i=26;i>=0;i--) {
            let branch=i/9;
            let station=9-i%9;
            let line=select(turn(spacing,select(-TAU/3.,TAU/3.,branch==2)),spacing,branch==0);
            let center=hub-f32(station)*line;
            let radius=1.71/center.y;
            let point=vec2f(center.x,-0.591)*radius;
            let local=(p-point)/radius;
            if max(abs(local.x),abs(local.y))>1.39 {continue;}
            let note=height(127.*f32(i)/26.,0);
            let code=1.-smoothstep(0.039,0.43,abs(fract(f32(i)/9.-s.wheel.y/4.+0.5)-0.5));
            let signal=beat+vec3f(note,0.71*level+0.49*note,1.137*code);
            let shade=pin(abs(local.y+1.21),0.093)*pin(local.x,0.79);
            let mist=0.37*(1.-smoothstep(0.041,0.21,radius));
            let dish=antenna(local,aim,aa/radius,signal,c*(1.-0.87*shade));
            c=mix(dish,c,mist);
        }
    }
    return expose(q,c);
}
