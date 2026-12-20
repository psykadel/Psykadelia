// Opposing streams share one outline. Slow changes in the apparent
// curvature trade positive and negative space without blinking the field.
fn fugueTilt()->f32 {
    let angle=select(0.,1.131,u32(edition(70.))%2u==1u);
    return angle+0.216*s.pose.x+0.47*sin(0.237*s.orbit.x+edition(70.)*2.17);
}
fn fugueSeam(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let h=0.207*sin(7.93*x-0.491*t+2.07*z)+0.163*sin(4.13*x+0.673*t);
    let swell=0.127*cos(12.93*x+3.47*z-0.49*t)+0.317*s.poise.y;
    let xy=vec2f(1.47*x-0.137*z*sin(7.*x),h+swell+0.591*z+note-0.37);
    return turn(xy,fugueTilt());
}
fn reversibleFold(x:f32,z:f32,note:f32)->Fold {
    return Fold(fugueSeam(x,z,note),0.411+0.219*cos(7.71*x),3.17*x+0.91*z);
}
fn reversibleOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return fugueSeam(2.*u-1.,0.277+0.223*cos(6.29*k),0.143*note+scatter);
}
fn fugueEtch(v:vec2f,signum:f32,front:f32,px:f32)->vec3f {
    let t=s.orbit.x;
    let u=clamp(v.x,-1.,1.);
    let depth=0.093+0.891*sqrt(satur(1.-sq(u)));
    let angular=mix(u,asin(0.997*u),front);
    let flow=0.613*t+signum*0.317*sin(0.371*t+0.87*signum);
    let a=angular+signum*flow;
    let b=v.y+0.317*sin(1.47*v.y+0.261*t)+0.061*signum*t;
    let f=sin(5.7*a+2.71*b+0.85*sin(5.*b+2.41*a));
    let g=cos(5.93*b-3.71*a+0.73*sin(2.91*b));
    let cells=pin(f+0.691*g,0.111+0.91*px);
    let light=pin(f-g,0.147);
    let filigree=pin(f+g-0.74,0.053);
    let eyelet=pin(f,0.117)*pin(g,0.131);
    let reflection=pin(u-0.317-0.171*cos(3.61*b+0.331*t),0.227);
    let facing=select(s.stereo.x,-s.stereo.x,signum<0.);
    let chance=0.63+0.29*facing;
    let metal=vec3f(1.361,0.841,0.334);
    let gold=vec3f(1.173,0.297,0.071);
    let blue=vec3f(0.071,0.56,0.713);
    let black=vec3f(0.014,0.004,0.067);
    let base=mix(gold,blue,0.5+0.5*signum);
    let ground=black+base*(0.173+0.173*g*g);
    let matte=0.147+front*(0.873*depth+0.157*reflection);
    let shine=0.23+0.51*front+0.217*s.tone.z;
    let etched=metal*(0.471*cells+0.317*filigree+0.117*light);
    let gem=mix(blue,gold,0.5+0.5*signum);
    let pinhole=gem*eyelet*(0.61+1.791*s.kit.z);
    let pattern=vec2f(0.639*a+0.11*sin(2.91*b),1.71*b+0.091*cos(a*2.81));
    let tile=fract(pattern+vec2f(0.5*floor(pattern.y),0.))-0.5;
    let theta=atan2(tile.y,tile.x);
    let r=length(tile);
    let offset=0.043*cos(7.*theta+1.071*t+11.*r);
    let ring=pin(r-0.29-offset,0.037)*smoothstep(0.07,0.19,r);
    let facingRing=pin(r-0.147,0.031)+0.691*pin(r-0.076-offset*0.391,0.029);
    let pinhead=pin(r,0.063);
    let facet=(0.711*ring+0.89*facingRing)*(0.43+0.57*sq(cos(11.*theta+0.31*t)));
    let ornament=(gem*facet+metal*pinhead)*(0.411+0.867*front+0.471*s.kit.z);
    let cover=1.-smoothstep(0.37,0.497,r);
    let shadow=1.-0.83*cover*pin(r,0.271);
    return (ground+etched*shine+pinhole)*matte*chance*shadow+metal*(0.171*reflection*sq(front))+ornament*depth*cover;
}
@fragment fn reversible(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,65u);
    if q.gain<=0.{return vec4f(0.);}
    let t=s.orbit.x;
    let p=turn(q.p,-fugueTilt());
    let px=fieldPixel();
    let e=1.731*edition(70.);
    let bend=sin(2.761*p.y+0.419*t+e)+0.67*cos(5.71*p.y-0.31*t);
    let shear=0.17*sin(2.391*p.x+0.577*t);
    let warp=p.x+0.097*bend+0.084*s.stereo.x;
    let focus=pin(length(p),0.517+0.371*s.pose.w);
    let x=warp*(1.183-0.426*focus);
    let y=p.y+shear;
    let v=3.613*y+0.413*t+e;
    let f=0.433*sin(v)+0.311*sin(2.719*v-0.917*t)+0.211*cos(4.*v+0.71*t+e);
    let width=0.491+0.349*f+0.061*s.poise.z;
    let exchange=smoothstep(-0.61,0.61,sin(0.619*t+0.317*bend+1.13*s.chord.y+e));
    let a=2.*fract(x+0.5)-1.;
    let b=2.*fract(x)-1.;
    let u=abs(a)-width;
    let edge=0.013+2.71*px;
    let left=fugueEtch(vec2f(a/width,y),1.,exchange,px);
    let right=fugueEtch(vec2f(b/(1.-width),y),-1.,1.-exchange,px);
    let selectA=1.-smoothstep(-edge,edge,u);
    var rgb=mix(right,left,selectA);
    let light=pin(u,edge)*vec3f(1.17,0.837,0.671);
    let glaze=0.19+0.31*sq(sin(v+1.17*t))+0.39*s.rhythm.x;
    rgb+=light*glaze;
    rgb*=0.491+0.519*pin(p.y,1.19);
    let seam=p.y+0.283-0.207*sin(5.397*p.x-0.491*t)-0.163*sin(2.81*p.x+0.673*t);
    rgb*=1.-0.423*s.feeling.z*pin(seam,0.347);
    return expose(q,rgb);
}
