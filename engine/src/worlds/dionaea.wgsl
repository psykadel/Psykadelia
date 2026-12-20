// Two close bass impacts trigger the closing gesture. A single impact
// illuminates the tissue. Let each pair have its own slow recovery.
fn trapFlex()->f32{
    let t=s.orbit.x;
    let age=s.marks[0];
    let hit=s.marks[1];
    let spacing=age.yzw-age.xyz;
    let interval=1.-smoothstep(vec3f(0.39),vec3f(0.739),spacing);
    let impact=smoothstep(vec3f(0.319),vec3f(0.721),min(hit.xyz,hit.yzw));
    let fold=smoothstep(vec3f(0.011),vec3f(0.203),age.xyz);
    let recover=1.-smoothstep(vec3f(0.211),vec3f(0.677),age.xyz);
    let pair=fold*recover*impact*interval;
    let closing=max(max(pair.x,pair.y),pair.z)*s.transport.w;
    let rest=0.287+0.191*sin(0.731*t+1.93*edition(120.))+0.14*s.lead.y;
    return satur(mix(rest,1.,satur(closing)));
}

fn stirDionaea(input:Joint,key:vec3u)->Joint{
    var j=input;
    let t=s.orbit.x;
    let phase=0.193*t+0.79*edition(120.);
    if key.x==1u {
        let d=select(-1.,1.,key.y==1u);
        let k=trapFlex();
        let mid=vec3f(0.,0.019*d,0.);
        j.p-=mid;
        let hinge=vec2f(j.p.y*d,j.p.z);
        let open=turn(hinge,-0.493);
        let width=0.537*sqrt(max(0.001,1.-sq(j.p.x/0.791)));
        let extent=satur(open.x/width);
        let bow=0.311*k*open.x*(1.-extent);
        let angle=0.769*k-0.101;
        let center=turn(vec2f(open.x,open.y+bow),0.493+angle);
        j.p=mid+vec3f(j.p.x,d*center.x,center.y);
        j.n=vec3f(j.n.x,turn(j.n.yz,d*(angle+0.273*k*(1.-2.*extent))));
        let splay=satur(0.5+0.593*input.p.x);
        let note=sampleHistory(splay,19.*extent);
        let fire=front(0u,vec4f(extent*0.761),0.191,0.451,d);
        let dew=front(4u,vec4f(splay*0.81),0.217,0.351,d);
        j.glow=0.051+0.519*note+0.77*fire+0.39*dew;
    }else{
        j.glow=0.051+0.311*s.lead.z;
    }
    let rise=0.139+0.417*sin(1.711*phase)+0.113*s.poise.y;
    let lean=-1.093+0.449*cos(1.173*phase)+0.119*s.poise.x;
    let roll=0.479+0.257*cos(1.41*phase)+0.139*s.poise.w;
    j=rotateJoint(j,vec3f(rise,lean,roll));
    j.p*=0.837+0.047*sin(2.311*phase);
    return j;
}

fn flytrapDye(x:CarvedCorner,rim:f32,r:vec3f)->vec3f{
    let p=x.local;
    let t=s.orbit.x;
    let edge=pin(dot(r,vec3f(0.71,0.51,0.43))-0.191,0.113);
    let flash=pin(r.y+0.191*r.x-0.39,0.049);
    let wash=0.147+0.371*edge+0.311*rim;
    let sun=vec3f(1.441,1.741,0.519);
    let lime=vec3f(0.317,1.137,0.029);
    let green=vec3f(0.013,0.479,0.167);
    let pink=vec3f(1.317,0.023,0.171);
    let ruby=vec3f(0.479,0.003,0.077);
    let blue=vec3f(0.039,0.517,1.317);
    let life=x.aura;
    let fine=sin(31.41*p.x-5.73*abs(p.y)+0.731*sin(13.7*p.z));
    let dotting=sin(63.1*p.y+19.31*p.z+2.17*fine);
    let sweat=pin(dotting+0.491*fine,0.171);
    if x.finish==7u {
        let line=pin(fine,0.171);
        let inner=smoothstep(0.041,0.291,abs(p.y));
        let veins=0.311*line+0.119*sweat;
        let height=0.451*sqrt(max(0.011,1.-sq(p.x/0.791)));
        let pigment=smoothstep(0.,0.57,p.z)*(1.-smoothstep(0.681,0.979,abs(p.y)/height));
        let skin=mix(green,lime,0.41+0.379*fine);
        let base=mix(skin,mix(ruby,pink,0.193+0.591*inner),pigment);
        let gold=vec3f(1.83,0.371,0.031);
        let pulse=life*(0.211+0.713*veins);
        let oil=0.19*flash+0.49*sq(edge)*sweat;
        let gem=0.5+0.5*cos(19.7*p.x+3.1*r.x+0.73*t);
        return base*(wash+veins+0.237)+gold*pulse+sun*oil+blue*gem*(0.137*rim+0.111*veins);
    }
    if x.finish==3u {
        let sky=pin(r.x+0.731*r.y-0.39,0.191);
        return blue*(0.391+0.591*rim)+sun*(0.37+1.791*sky+1.17*flash+life);
    }
    if x.finish==4u {return ruby*0.511+pink*(0.239+0.91*life)+sun*(edge*0.171+life*0.271);}
    if x.finish==8u {return ruby*wash+pink*sq(life);}
    if x.finish==2u && abs(p.y)<0.073 && abs(p.z)<0.071 && abs(p.x)<0.81 {
        return mix(ruby,green,0.47)*(0.23+wash)+sun*(0.051*flash+0.063*rim);
    }
    let tooth=x.finish==1u;
    let tint=mix(green,lime,0.417+0.393*fine);
    let vein=select(0.27+0.37*dotting*dotting,0.539+0.33*fine,tooth);
    let flare=0.119+0.791*life+0.31*rim+0.49*flash;
    return tint*(wash+vein+life)+sun*flare*select(0.317,0.89,tooth);
}
fn dionaeaPool(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let swirl=sin(3.93*x+0.39*t-2.931*z);
    let line=-0.653+0.193*x*x+0.073*swirl+0.139*z;
    return vec2f(1.371*x*(1.-0.251*z),line-0.711*note);
}
fn dionaeaFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(dionaeaPool(x,z,note),0.879-0.291*z+0.07*x,1.71*x+2.71*z);
}
fn dionaeaOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return dionaeaPool(2.*u-1.,0.731*k,0.391*note+scatter);
}
@fragment fn dionaea(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,115u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let v=0.39*t+1.73*edition(120.);
    let drift=vec2f(-0.107+0.089*cos(v),0.149+0.061*sin(v));
    let ray=turn(p-drift,0.29+0.077*sin(0.317*t));
    let cells=weaveCloud(ray*vec2f(4.9,1.79)+0.317*v);
    let stain=weaveCloud(ray*vec2f(6.73,3.97)+2.117*cells-0.119*v);
    let light=pin(ray.x+0.17*cells-0.497,0.437)*sq(stain+0.211);
    let green=vec3f(0.021,0.517,0.219);
    let amber=vec3f(1.371,0.717,0.139);
    let lapis=vec3f(0.041,0.031,0.141);
    let pond=vec3f(0.007,0.031,0.079);
    let moss=mix(lapis,green,satur(0.27+0.71*cells));
    let shaft=noise2(vec2f(9.11*ray.x+0.317*cells,0.913*v));
    let beams=pin(sin(11.71*ray.x+2.79*stain+0.21*t),0.331);
    let damp=0.311*light+0.39*stain*cells+0.171*shaft*beams;
    let reach=length(p-drift);
    var c=pond+moss*damp+amber*light*shaft*(0.113+0.217*s.chord.w);
    c+=green*sq(cells)*pin(reach-0.417,0.213)*(0.21+0.13*stain);
    let nectar=0.071+0.211*stain;
    let halo=pin(reach-0.63+0.311*cells,0.317);
    c+=vec3f(0.391,0.317,0.033)*nectar*beams*halo;
    c+=dust(9.13*ray+vec2f(v,0.317*t),t)*amber;
    c=inlay((p-drift)*0.971,115u,c);
    let pool=noise2(p*vec2f(7.71,33.3)+vec2f(0.417*t,0.191*v));
    let ground=1.-smoothstep(-0.801,-0.531,p.y+0.093*pool);
    let ripple=pin(sin(37.3*reach-3.117*t+2.797*pool),0.23);
    let surface=moss*pool*pool*0.41+green*ripple*(0.13+radialWake(reach));
    c=mix(c,pond+surface,ground);
    c+=amber*dust(5.73*p+vec2f(0.31*v,-0.431*t),t)*(0.71+0.779*s.kit.z);
    return expose(q,c/(1.+0.27*c));
}
