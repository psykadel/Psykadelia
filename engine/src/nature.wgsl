// Reusable surface detail in object space. The hash is evaluated at fixed
// lattice points so even a paused note leaves the same grain from frame to frame.
fn seedAt(p:vec2f)->f32 {
    let q=fract(p.xyx*vec3f(0.11369,0.13787,0.10987));
    let h=q+dot(q,q.yzx+19.19);
    return fract((h.x+h.y)*h.z);
}
@group(0) @binding(8) var grainGrid:texture_2d<f32>;
@group(0) @binding(9) var tileGrid:sampler;
fn noise2(p:vec2f)->f32{
    let a=floor(p);
    let r=fract(p);
    let k=r*r*(3.-2.*r);
    return textureSampleLevel(grainGrid,tileGrid,(a+k+0.5)/256.,0.).r;
}
fn noise3(p:vec3f)->f32{
    let a=floor(p);
    let r=fract(p);
    let k=r*r*(3.-2.*r);
    let uv=a.xy+vec2f(37.,17.)*a.z+k.xy+0.5;
    let v=textureSampleLevel(grainGrid,tileGrid,uv/256.,0.).rg;
    return mix(v.x,v.y,k.z);
}
fn weaveCloud(p:vec2f)->f32{
    let basis=mat2x2f(1.62,1.23,-1.23,1.62);
    let v=basis*p+vec2f(11.13,13.72);
    let w=basis*v+vec2f(27.13,1.05);
    return 0.538*noise2(p)+0.264*noise2(v)+0.133*noise2(w)+0.065*noise2(basis*w);
}
fn dust(p:vec2f,t:f32)->f32{
    let cell=floor(p);
    let id=seedAt(cell);
    let d=fract(p)-0.5;
    let edge=1.-smoothstep(0.36,0.494,max(abs(d.x),abs(d.y)));
    let e=d+0.69*(fract(vec2f(207.7,93.17)*id)-0.5);
    let brightness=0.553+0.447*cos(id*51.+1.38*t);
    let r=dot(e,e);
    return edge*smoothstep(0.79,1.,id)*brightness*(0.071*exp(-r*16.)+0.72*exp(-r*584.));
}
// Two versions of an object can share geometry without sharing a pose.
// Select the matching performance number even in the middle of a transition.
fn edition(id:f32)->f32 {return select(s.variant.y,s.variant.x,s.form.x==id);}
fn stroke(d:f32,width:f32,soft:f32)->f32{
    return 1.-smoothstep(width,width+soft,abs(d));
}
// The illuminated field is sampled on a smaller grid than the wires.
// Estimate the size of a texel in object space even inside cropped shapes
// where neighbouring fragments need not be executing the same branch.
fn fieldPixel()->f32{
    let scale=min(1.,sqrt(1075000./(s.view.x*s.view.y)));
    return 2./(scale*s.view.y*lensScale());
}

// Shared distances for hand-drawn silhouettes. A negative result is inside.
fn oval(q:vec2f,axes:vec2f)->f32 {
    return (length(q/axes)-1.)*min(axes.x,axes.y);
}
fn roundJoin(a:f32,b:f32,k:f32)->f32 {
    let h=satur(0.5+0.5*(b-a)/k);
    return mix(b,a,h)-k*h*(1.-h);
}
fn taperedStroke(p:vec2f,a:vec2f,b:vec2f,width:f32,endWidth:f32)->f32{
    let x=p-a;
    let y=b-a;
    let u=satur(dot(x,y)/max(0.000001,dot(y,y)));
    return length(x-y*u)-mix(width,endWidth,u);
}

fn bezierTrail(p:vec2f,a:vec2f,b:vec2f,q:vec2f,u:f32)->vec2f{
    let v=1.-u;
    return p*v*v*v+3.*v*u*(v*a+u*b)+q*u*u*u;
}

fn radialWake(x:f32)->f32 {
    let dt=vec4f(abs(x))-s.rings*2.61;
    let strength=s.weights*(vec4f(1.)-smoothstep(vec4f(0.21),vec4f(0.497),s.rings));
    return dot(strength,vec4f(1.)/(1.+118.*dt*dt));
}
