// Footlights, haze and a bank of narrow beams. A separate lamp samples
// each register. Stereo tilt steers the bank through the rising smoke.
fn limelightFan()->f32 {
    let t=s.orbit.x;
    return 0.57*cos(0.57*t+edition(159.)*2.39)+0.17*s.poise.z;
}
fn limelightAngle(u:f32)->f32 {
    let t=s.orbit.x;
    let focus=limelightFan();
    // The fast pan also shifts the lens. Give the longer beams a slow
    // steering component so their tips do not skip across pixels.
    let aim=0.39*sin(0.39*t+3.71*u)+0.031*s.stereo.x+0.27*s.pose.x;
    return -u*(0.47+focus)+aim+0.11*s.pose.x;
}
fn limelightFold(x:f32,z:f32,note:f32)->Fold {
    let origin=vec2f(1.37*x,-0.63);
    let ray=turn(vec2f(0.,z*1.61+0.27*note),-limelightAngle(x));
    return Fold(origin+ray,0.73-0.47*z,4.7*x+2.3*z);
}
fn limelightOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    let x=cos(a);
    let origin=vec2f(1.37*x,-0.63);
    let ray=turn(vec2f(0.,0.57+0.41*sin(a)+0.31*k+0.49*note+scatter),-limelightAngle(x));
    return origin+ray;
}

fn limelightLamp(p:vec2f,u:f32,haze:f32,aa:f32)->vec3f {
    let ray=turn(p-vec2f(1.37*u,0.),limelightAngle(u));
    let t=s.orbit.x;
    let band=height(63.5*(1.+u),0);
    let pulse=front(0u,vec4f(0.31*abs(u)),0.21,0.47,u);
    let fast=front(4u,abs(s.glint-vec4f(0.37*ray.y)),0.21,0.23,u);
    let lens=length(ray);
    let width=0.017+(0.041+0.053*s.poise.z+0.073*band)*max(0.,ray.y);
    let cone=1.-smoothstep(width*0.47,width+aa,abs(ray.x));
    let power=0.13+1.31*band+0.41*pulse;
    let spot=pin(lens,0.037);
    let focus=pin(lens,0.31);
    let gold=vec3f(1.57,0.57,0.049);
    let red=vec3f(1.41,0.019,0.13);
    let cyan=vec3f(0.013,1.31,1.07);
    let violet=vec3f(0.31,0.037,1.49);
    let dye=mix(mix(violet,cyan,0.5+0.5*sin(u*3.7+0.57*t)),
        mix(red,gold,0.5+0.5*cos(u*3.1-0.71*t)),sq(cos(u*4.7+0.29*t)));
    let x=ray.x-ray.y*0.079*sin(u*4.71+1.31*t);
    let laser=pin(x,0.003+0.39*aa);
    let twin=pin(abs(x)-0.13*ray.y,0.003+0.39*aa);
    let dust=pin(ray.x,width*3.1);
    let fade=smoothstep(-0.023,0.073,ray.y)*pin(lens,1.97);
    let mist=haze*fade*(0.41+power);
    let white=vec3f(1.47,1.17,1.31);
    var c=dye*mist*(0.51*cone+0.047*dust);
    c+=mix(dye,white,0.087)*mist*(laser+fast*twin)*1.37;
    c+=dye*(1.31*spot+0.13*focus)*power;
    return c+white*spot*(0.41+power);
}
@fragment fn limelight(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,154u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let aa=fieldPixel();
    let floor=q.p.y+0.63;
    let grid=q.p*vec2f(11.31,33.);
    let scatter=noise2(grid);
    let wet=1.-smoothstep(-0.13,0.,floor);
    let p=vec2f(q.p.x+0.039*wet*scatter,abs(floor));
    let wind=p*vec2f(3.71,2.31)-vec2f(0.19*t,0.39*t);
    let haze=weaveCloud(wind+2.19*weaveCloud(wind*0.71+0.31*t));
    let cloud=0.13+sq(haze)*1.47;
    var c=vec3f(0.019,0.003,0.073)*cloud;
    for(var n=-4;n<=4;n++) {
        c+=limelightLamp(p,0.25*f32(n),cloud,aa);
    }
    let beam=pin(floor,0.007);
    c+=vec3f(0.91,0.37,1.27)*beam*(0.31+0.71*q.band);
    c+=vec3f(1.13,0.57,0.91)*dust(wind*3.7,t)*(0.37+s.kit.z);
    c*=mix(1.,0.11+0.41*sq(scatter),wet);
    return expose(q,c/(1.+0.19*c));
}
