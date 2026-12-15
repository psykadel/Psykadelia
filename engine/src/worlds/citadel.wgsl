// Citadel • flight through an infinite sponge. One period passes every
// twelve beats. The vanishing point leads the camera, so looking up one
// of the side wells never takes the observer into a wall.
struct Vault { shift:vec2f, origin:vec3f, spin:f32, lens:f32, gate:f32 }
fn vault()->Vault{
    let t=s.orbit.x;
    let k=2.39996*edition(38.);
    let bar=TAU*fract(s.wheel.z/8.)+k;
    let turntable=TAU*fract(s.wheel.x/96.);
    let eye=vec2f(0.196*sin(bar)+0.047*s.stereo.x,0.197*cos(bar)+0.053*s.pose.z);
    let path=vec2f(0.193*sin(bar+0.69),0.187*cos(bar+0.71));
    let wind=vec2f(0.057*s.pose.x,0.083*s.melody.x);
    let tilt=turntable+0.141*sin(0.37*t)+k;
    let lens=1.103+0.071*s.poise.z-0.079*s.chapter.w;
    let gate=0.493+0.021*s.pose.z+0.013*s.chapter.w;
    return Vault(eye-path+wind,vec3f(eye,3.*fract(s.wheel.x/12.)),tilt,lens,gate);
}
fn vaultSeat(h:Vault,v:vec2f,z:f32)->vec2f{
    return turn(h.lens*(h.shift+(v-h.origin.xy)/z),h.spin);
}
fn vaultSquare(a:f32)->vec2f{
    let d=vec2f(cos(a),sin(a));
    return d/max(abs(d.x),abs(d.y));
}
fn citadelFold(x:f32,z:f32,note:f32)->Fold{
    let h=vault();
    let a=PI*(x-0.5);
    let face=vaultSquare(a);
    let side=min(abs(face.x),abs(face.y));
    let t=0.371*s.orbit.x;
    let mouth=1.-smoothstep(0.283,0.367,side);
    let r=h.gate+0.031*mouth+0.229*note;
    let depth=0.861+0.337*mouth+0.116*cos(4.*a+t)+2.677*z;
    let p=vaultSeat(h,face*r,depth);
    let dazzle=0.49+0.49*cos(4.*a+1.471*z+t);
    return Fold(p,0.45+0.431*dazzle,8.03*side+1.73*mouth+0.69*t-2.41*z);
}
fn citadelOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let h=vault();
    let r=h.gate+0.017*note+0.01*scatter;
    let depth=0.34+3.07*k*k;
    return vaultSeat(h,vaultSquare(TAU*(u-0.25))*r,depth);
}
fn vaultMedian(v:vec3f)->f32{
    return max(min(v.x,v.y),min(max(v.x,v.y),v.z));
}
// Intersect three perforated grids. Distances in a void are the distance
// to its closest exit, even where a smaller opening crosses a larger one.
fn cavity(p:vec3f,gate:f32)->f32{
    let a=abs(3.*fract(p/3.+0.5)-1.5);
    let b=abs(fract(p+0.5)-0.5);
    let c=abs(fract(3.*p+0.5)-0.5);
    let d=gate-vaultMedian(a);
    let e=0.175-vaultMedian(b);
    let f=(0.149-vaultMedian(c))/3.;
    return max(max(d,e),f);
}
fn vaultNormal(p:vec3f,gate:f32,step:f32)->vec3f{
    let a=vec3f(1.,-1.,-1.);
    let b=vec3f(-1.,1.,-1.);
    let c=vec3f(-1.,-1.,1.);
    let d=vec3f(1.);
    let normal=a*cavity(p+a*step,gate)+b*cavity(p+b*step,gate)
              +c*cavity(p+c*step,gate)+d*cavity(p+d*step,gate);
    return normalize(normal+vec3f(0.000001));
}
fn vaultSky(ray:vec3f,t:f32)->vec3f{
    let high=vec3f(0.041,0.71,1.069);
    let low=vec3f(1.79,0.341,0.061);
    let r=length(ray.xy);
    let key=mix(high,low,0.5+0.5*cos(6.7*ray.y-0.41*t));
    let halfLight=pin(r,0.083);
    return key*(0.089+0.649*halfLight)+vec3f(0.59)*sq(halfLight);
}
fn vaultTile(p:vec3f,dir:vec3f,h:Vault,depth:f32,px:f32,band:f32)->vec3f{
    let n=vaultNormal(p,h.gate,0.0071+0.519*px);
    let facing=abs(n);
    let face=facing/(facing.x+facing.y+facing.z);
    let tile=abs(fract(p*3.)-0.5)/3.;
    let uv=face.x*tile.yz+face.y*tile.xz+face.z*tile.xy;
    let edge=max(uv.x,uv.y);
    let cut=min(uv.x,uv.y);
    let t=s.orbit.x;
    let normal=n;
    let reflection=reflect(dir,normal);
    let sun=vec3f(0.23*sin(t*0.391),0.23*cos(t*0.391),0.931);
    let lamp=h.origin+sun-p;
    let light=normalize(lamp);
    let power=1./(0.39+0.847*dot(lamp,lamp));
    let relief=cavity(p+0.113*n,h.gate)*8.71;
    let space=cavity(p+0.359*n,h.gate)*2.711;
    let occlusion=(0.179+0.821*satur(relief))*(0.301+0.699*satur(space));
    let corner=1.-satur(cavity(p+0.052*n,h.gate)/0.049);
    let wall=1.-smoothstep(0.51,0.841,max(abs(p.x),abs(p.y)));
    let gleam=pow(1.-satur(-dot(dir,n)),3.);
    let surface=0.091+0.31*satur(-dot(n,dir))+0.55*power*satur(dot(n,light));
    let hue=cos(PI*p.x+0.57*p.y+TAU*p.z/3.+0.31*t);
    let colors=mix(vec3f(0.117,0.037,1.381),vec3f(0.009,1.231,0.797),0.5+0.48*hue);
    let filigree=mix(vec3f(2.17,0.673,0.069),vec3f(1.671,0.079,0.133),smoothstep(-0.521,0.731,p.x));
    let wave=0.5-0.49*cos(2.0943951*p.z+0.469*p.x-0.361*p.y);
    let strength=height(127.*wave,0);
    let transmitted=0.31+1.49*strength+0.39*band;
    let trace=streakAt(edge-0.097,0.0037,px);
    let groove=streakAt(edge-0.081,0.0021,px);
    let slot=streakAt(cut-0.061,0.0069,px);
    let grill=0.31*groove+trace*(0.51+0.49*slot)+0.263*slot;
    let beam=0.461*pin(edge-0.071,0.026)+0.119*pin(cut-0.093,0.017);
    let flash=sin(2.0943951*3.*p.z-TAU*fract(s.wheel.x/4.));
    let shine=0.31+0.69*smoothstep(0.58,1.,flash);
    let depthRamp=0.5+0.5*cos(2.0943951*p.z+TAU*fract(s.wheel.z/4.));
    let tileScale=smoothstep(0.012,0.019,px);
    let facets=0.49+0.5*cos(61.1*cut+1.29*exp(-81.*edge));
    let meander=sin(42.046*edge+TAU*cut+0.11*t);
    let rim=smoothstep(0.093,0.11,edge)-smoothstep(0.117,0.127,edge);
    let stoneVal=0.119+0.159*beam+0.091*gleam+0.131*facets;
    let veins=stoneVal*surface*(0.53+0.47*depthRamp)*(1.-0.77*rim);
    let sky=vaultSky(reflection,t);
    let sparks=pow(satur(dot(reflection,light)),31.);
    let pale=vec3f(1.431,1.09,0.791);
    let glint=pin(edge-0.111+0.014*meander,0.004)*facets;
    let gilding=filigree*(0.071+0.33*glint)*(0.13+0.63*depthRamp)*surface;
    let rock=mix(colors,vec3f(1.37,0.571,0.137),smoothstep(0.74,1.,depthRamp));
    let panel=abs(fract(p+0.5)-0.5);
    let large=face.x*panel.yz+face.y*panel.xz+face.z*panel.xy;
    let big=max(large.x,large.y);
    let small=min(large.x,large.y);
    let lip=abs(big-0.191);
    let boundary=streakAt(lip,0.0051,px)+0.41*streakAt(lip-0.017,0.0027,px);
    let inlet=streakAt(small-0.012,0.0047,px);
    let ridge=streakAt(big+0.711*small-0.591,0.0051,px);
    let shell=pin(sqrt(sq(large.x-0.333)+sq(large.y-0.333))-0.158,0.027);
    let scarab=streakAt(big-0.311+0.321*small,0.0067,px)*smoothstep(0.161,0.271,small);
    let plane=1.-smoothstep(0.091,0.159,abs(big-0.373));
    let frames=(0.63*boundary+0.31*ridge+0.15*inlet+0.49*scarab);
    let key=vec3f(1.831,0.971,0.183);
    let metals=key*frames*(0.31+0.73*strength+0.23*shine)*occlusion+rock*shell*beam*0.117;
    let crystal=rock*(veins+0.079*gleam)+sky*(0.097+0.283*gleam)+pale*sparks*0.63+gilding;
    let line=streakAt(abs(edge-0.051),0.0027,px);
    let current=filigree*(0.113*grill+0.041*trace*shine+0.21*line)*transmitted*(0.139+0.861*wall);
    let rail=colors*streakAt(cut-0.023,0.0041,px)*shine*(0.19+0.17*band);
    let bandLight=rock*corner*0.173*transmitted+filigree*gleam*corner*0.16;
    return (crystal*(0.471+0.529*plane)+(current+rail)*(1.-0.37*tileScale))*occlusion+bandLight+metals;
}
@fragment fn citadel(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,33u);
    if q.gain<=0.{return vec4f(0.);}
    let h=vault();
    let p=turn(q.p,-h.spin);
    let ray=normalize(vec3f(p/h.lens-h.shift,1.));
    let pixelSize=fieldPixel()/h.lens;
    let t=s.orbit.x;
    let sky=vaultSky(ray,t);
    var z=0.;
    var d=0.;
    var halo=0.;
    for(var i=0;i<39;i++){
        let at=h.origin+ray*z;
        d=cavity(at,h.gate);
        if d<0.00079+pixelSize*z*0.37 || z>6.1 {break;}
        halo+=0.00041/(0.013+d);
        z+=d;
    }
    let px=pixelSize*z;
    var color=sky;
    let coverage=1.-smoothstep(0.0011,0.011+px*0.91,d);
    if z<6.1 && coverage>0.{
        let stone=vaultTile(h.origin+ray*z,ray,h,z,px,q.band);
        let far=smoothstep(1.427,6.1,z);
        color=mix(sky,stone,coverage*(1.-far));
    }
    let haze=vec3f(0.051,0.091,0.291)*halo;
    return expose(q,color+haze);
}
