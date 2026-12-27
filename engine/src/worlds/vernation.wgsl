// Circinate vernation. Use angle as the length coordinate of a curled
// frond, and log-radius as distance from the rachis. The leaflets and
// native spectral edge unroll with the same spiral.
fn vernationEye()->vec2f {
    let t=s.orbit.x;
    return vec2f(-0.23+0.14*sin(0.29*t+2.39*edition(154.)),0.071*s.poise.y-0.071);
}
fn vernationTilt()->f32 {
    return 0.41+0.17*sin(0.31*s.orbit.x)+0.093*s.pose.x;
}
fn vernationPitch()->f32 {
    return 0.27+0.061*cos(0.39*s.orbit.x)+0.037*s.poise.z;
}
fn vernationSpine(a:f32,h:f32)->vec2f {
    let r=0.739*exp(-a*vernationPitch());
    let p=r*vec2f(cos(a),sin(a))*(1.+h);
    return vernationEye()+turn(p,vernationTilt());
}
fn vernationFold(x:f32,z:f32,note:f32)->Fold {
    let a=3.71+4.71*x+0.51*z;
    let h=0.21+0.93*note+0.41*z+0.11*cos(23.*a-2.71*z);
    return Fold(vernationSpine(a,h),0.57-0.27*z,3.71*x+2.31*z);
}
fn vernationOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=3.71+4.71*cos(TAU*u);
    return vernationSpine(a,(0.13+0.19*k+0.21*note)*sin(TAU*u)+scatter);
}

fn vernationLeaf(p:vec2f,t:f32,rate:f32,aa:f32)->vec4f {
    let r=max(0.001,length(p));
    let phi=atan2(p.y,p.x);
    let scroll=log(r/0.739);
    let a=phi-TAU*round((scroll+rate*phi)/(TAU*rate));
    let h=scroll+rate*a;
    if abs(h)>0.61 || a< -1.97 || a>9.81 {return vec4f(0.);}
    let side=sign(h);
    let v=abs(h);
    let u=a-v*0.51+0.017*sin(21.*v+t*0.67)+0.039*side;
    let branch=round(u*6.);
    let seed=seedAt(vec2f(branch,side));
    let peak=height(127.*fract(7.13*seed),0);
    let span=(0.31+0.19*seed+0.071*peak)*smoothstep(0.,1.17,9.71-a);
    let b=u-branch/6.;
    let local=v/max(0.01,span);
    let width=0.079*sqrt(satur(1.-sq(local*1.71-0.71)));
    let leaf=abs(b)-width;
    let rib=sin(119.*v-67.*abs(b));
    let edge=max(leaf+0.011*sq(rib),v-span);
    let w=aa/r;
    let stem=0.023+0.013*sin(2.71*a+0.27*t);
    let d=min(edge,v-stem);
    let mask=(1.-smoothstep(-w,w,d))*smoothstep(-1.91,-1.47,a)*(1.-smoothstep(9.31,9.71,a));
    let green=vec3f(0.017,0.63,0.19);
    let cyan=vec3f(0.037,0.71,0.93);
    let gold=vec3f(1.43,0.79,0.057);
    let gum=vec3f(0.29,1.13,0.17);
    let vein=pin(b,0.004+w*0.47);
    let relief=0.27+0.29*smoothstep(-0.011,0.003,b)+0.19*rib;
    let color=mix(green,cyan,seed)*relief;
    let rind=pin(d,0.007+w);
    let detail=1.-smoothstep(0.013,0.057,w);
    let light=front(2u,vec4f(0.31+0.27*cos(a)),0.19,0.47,0.);
    let branchLight=(0.37+peak+light)*detail;
    let gloss=gold*(0.37*vein+0.71*rind)*branchLight;
    let line=mix(gum,gold,0.5+0.49*sin(3.*a-t))*(0.39+0.31*pin(h,0.009));
    let face=mix(color,line,1.-smoothstep(stem-w,stem+w,v));
    let bead=pin(length(vec2f(b,v-span*0.91)),0.011);
    let dew=vec3f(1.17,1.41,0.71)*bead*branchLight;
    return vec4f(face+gloss+dew,mask);
}
@fragment fn vernation(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,149u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let aa=fieldPixel();
    let p=turn(q.p-vernationEye(),-vernationTilt());
    let field=weaveCloud(q.p*2.11+vec2f(0.17*t,-0.071*t));
    let motes=dust(q.p*11.-vec2f(0.11,0.37)*t,t);
    let glow=vec3f(0.37,0.87,0.13);
    var c=vec3f(0.009,0.027,0.071)+vec3f(0.041,0.31,0.19)*sq(field);
    let under=vernationLeaf(1.57*vec2f(1.61-p.x,p.y+0.13),t,0.29,0.019);
    c=mix(c,under.rgb*0.21,under.w);
    let frond=vernationLeaf(p,t,vernationPitch(),aa);
    c=mix(c,frond.rgb,frond.w);
    c+=glow*(0.23+q.band)*pin(length(p),0.139);
    c+=vec3f(1.71,1.37,0.47)*motes*(0.49+s.kit.z);
    return expose(q,c);
}
