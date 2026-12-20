// Oblique bands cohere into one sheet at their intersections, then part
// with the stereo field. The live frequency trace follows the central fold.
fn damaskSlope()->f32 {
    return 0.247*sin(0.229*s.orbit.x+edition(62.))+0.097*s.pose.x;
}
fn damaskWave(x:f32)->f32 {
    return 0.177*sin(3.31*x-0.461*s.orbit.x)+0.097*sin(5.91*x+0.307*s.orbit.x);
}
fn damaskLine(x:f32,z:f32,note:f32)->vec2f {
    let k=1.47*x;
    let dip=0.21*cos(2.89*x-1.93*z+0.83*s.orbit.x);
    let wave=damaskWave(k)-0.277+0.56*z+dip;
    return turn(vec2f(k,wave+note),damaskSlope());
}
fn damaskFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(damaskLine(x,z,note),0.627+0.214*sin(4.*x-z),3.719*x+1.317*z);
}
fn damaskOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    let a=u*TAU;
    return damaskLine(cos(a),0.34+0.26*sin(a),0.12*k+0.13*note+scatter);
}
@fragment fn damask(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,57u);
    if q.gain<=0.{return vec4f(0.);}
    let t=s.orbit.x;
    let e=edition(62.)*2.913;
    let p=turn(q.p,-damaskSlope());
    let y=p.y-damaskWave(p.x);
    let r=length(vec2f(0.831*p.x,y));
    let swell=0.71+0.083*sin(0.317*t+e)+0.131*s.chapter.w;
    let lens=0.29*pin(r,swell);
    let warp=0.129*sin(4.511*y-0.261*t)+0.077*sin(p.x*6.191+0.437*t);
    let curtain=vec2f(p.x+warp,y)*(1.+lens);
    let d=0.283+0.174*s.stereo.y+0.149*sin(0.391*t+e);
    let lead=s.lead.y*s.diction.y;
    let w=curtain.x;
    let h=curtain.y;
    let left=h+d*w+0.071*sin(4.11*w+2.91*h+0.317*t)-0.032*t;
    let right=h-d*w-0.071*cos(3.31*w-2.17*h-0.431*t)+0.047*t;
    let uv=vec2f(left,right)*2.24;
    let shuttle=TAU*uv+vec2f(0.31,-0.39)*(s.tone.y+lead);
    let g=cos(shuttle);
    let fold=sin(shuttle);
    let depth=0.51+0.489*sin(3.31*w+0.19*t+0.913*fold.y);
    let reverse=0.5+0.49*sin(shuttle.x-shuttle.y+sin(t*0.213)+1.33*s.chord.y);
    let color=vec3f(0.51)+0.49*cos(vec3f(1.17,3.59,5.91)+2.3*depth+1.31*fold.y+0.171*t+e);
    let ink=vec3f(0.004,0.011,0.039);
    let lapis=vec3f(0.069,0.283,0.736);
    let amber=vec3f(1.731,0.71,0.131);
    let cold=vec3f(0.051,1.26,0.976);
    let silk=mix(lapis,mix(cold,amber,depth),reverse);
    let scale=fieldPixel();
    let detail=1.-smoothstep(0.003,0.011,scale);
    let sheen=0.031+0.073*cos(14.*shuttle.x+2.17*g.y)+0.073*cos(13.*shuttle.y-2.191*g.x);
    let harmony=0.5+0.49*cos(shuttle.x+shuttle.y+0.237*t);
    let flare=pin(g.x-g.y,0.147);
    let threads=pin(fold.x,0.097)+pin(fold.y,0.087);
    let ground=0.039+0.411*sq(harmony)*reverse;
    let shine=pin(g.x+g.y-0.14,0.089)*sq(harmony);
    var f=ink+color*(ground+0.21*flare+0.063*threads);
    let lit=0.173+0.614*depth+0.917*q.band;
    f+=silk*(0.173+sheen*detail)*harmony*lit;
    f+=mix(amber,cold,reverse)*(0.33*shine+0.131*threads*harmony)*(0.57+0.65*s.lead.z);
    let pearl=pin(fold.x-0.77,0.087)*pin(fold.y+0.63,0.147);
    f+=vec3f(1.63,1.21,0.911)*pearl*(0.371+0.973*s.kit.z);
    let edge=pin(0.53*abs(y)-0.351-0.067*cos(3.4*w+0.61*t),0.157);
    return expose(q,max(ink,f)*(0.317+0.71*edge+0.217*lens));
}
