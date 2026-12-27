// A folding panorama. Vertical cuts trade the same landscape between
// day and night. The lake reflects both versions and breaks up the seams
// with ripples. Every pane carries its own frequency and its own sunset.
fn parallaxBank()->f32 {
    return 0.17*cos(0.23*s.orbit.x+2.41*edition(149.))+0.057*s.pose.x;
}
fn parallaxSun()->vec2f {
    return vec2f(0.37*sin(0.31*s.orbit.x)+0.091*s.poise.x,0.23+0.13*s.poise.y);
}
fn parallaxRidge(x:f32)->f32 {
    let u=x-0.16*s.orbit.x;
    return 0.23*sin(2.71*u)+0.11*cos(7.13*u)+0.047*sin(17.71*u);
}
fn parallaxFold(x:f32,z:f32,note:f32)->Fold {
    let u=1.81*x;
    let y=parallaxRidge(u)+0.71*note-0.47*z+0.13*sin(3.*x+2.7*z);
    return Fold(turn(vec2f(u,y),parallaxBank()),0.69-0.31*z,3.9*x+z);
}
fn parallaxOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    let r=0.39+0.13*k+0.13*note+scatter;
    return turn(parallaxSun()+r*vec2f(cos(a),sin(a)),parallaxBank());
}
fn parallaxPane(p:vec2f,v:vec2f,index:f32,u:f32,span:f32,water:f32,foam:f32)->vec3f {
    let t=s.orbit.x;
    let h=p.y+0.29;
    let phi=1.47*index+1.17*t;
    let band=height(127.*(0.5+0.49*cos(0.91*index)),0);
    let shift=0.19+0.17*sin(0.39*t)+0.21*s.chord.w;
    let offset=vec2f(0.11*cos(phi),0.51*sin(phi)+0.23*band)*shift;
    let uv=v+offset+vec2f(u*span*shift,0.);
    let night=smoothstep(-0.31,0.53,sin(0.63*index+1.47*t+0.21*s.chord.x));
    let sun=parallaxSun();
    let ray=uv-sun;
    let r=length(ray);
    let a=atan2(ray.y,ray.x);
    let warm=vec3f(1.71,0.37,0.029);
    let gold=vec3f(1.63,1.11,0.29);
    let blue=vec3f(0.073,0.43,1.37);
    let sky=mix(vec3f(0.59,0.037,0.17),vec3f(0.047,0.037,0.21),night);
    let sunlit=mix(warm,blue,night);
    let pearl=mix(gold,vec3f(0.41,1.27,1.57),night);
    let amber=front(0u,vec4f(0.49*r),0.21,0.47,0.);
    let cloud=weaveCloud(uv*vec2f(1.7,7.1)-vec2f(0.23*t,0.));
    let beam=pin(sin(31.*a+0.17*t),0.31)*pin(r-0.47,0.13);
    var c=sky*sq(cloud)+sunlit*(0.49*pin(r,0.51)+0.29*beam);
    c+=pearl*dust(uv*21.,t)*night;
    let corona=pin(r-0.37,0.039);
    let disc=1.-smoothstep(0.37,0.377,r);
    let bar=pin(sin(67.*ray.y+1.71*cloud),0.39);
    c=mix(c,mix(sunlit,pearl,satur(0.51+ray.y*1.71))*(1.13-0.31*bar),disc);
    c+=pearl*corona*(0.29+0.43*amber);
    let n=vec2f(uv.x-0.16*t,uv.y);
    let crag=weaveCloud(n*vec2f(7.71,2.1));
    let summit=parallaxRidge(uv.x)+0.21*(crag-0.43);
    let d=uv.y-summit;
    let ice=weaveCloud(vec2f(n.x*29.+d*17.,d*7.71)+crag);
    let stone=mix(vec3f(0.023,0.011,0.097),vec3f(0.079,0.11,0.31),ice);
    let slope=pin(d,0.11)*smoothstep(0.37,0.66,ice+0.11*cloud);
    let ridge=stone+pearl*0.47*slope+sunlit*0.61*pin(d,0.009);
    c=mix(ridge,c,smoothstep(-0.004,0.004,d));
    let shelf=uv.y+0.27-0.21*sq(cloud)-0.071*cos(3.71*uv.x+0.71*t);
    c=mix(stone*0.39+blue*0.21*pin(shelf,0.013),c,smoothstep(-0.006,0.006,shelf));
    let facet=pin(abs(u)-0.497,0.019);
    let rim=front(2u,vec4f(abs(p.x)*0.39),0.17,0.41,0.);
    c*=0.83+0.31*u;
    c+=pearl*facet*(0.13+band+0.47*rim);
    c=mix(c,c*(0.29+sq(foam))+blue*0.17*sq(foam),water);
    c+=pearl*pin(h,0.006)*(0.21+sq(foam));
    return c;
}

@fragment fn parallax(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,144u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=turn(q.p,-parallaxBank());
    let h=p.y+0.29;
    let water=smoothstep(0.,0.31,-h);
    let foam=weaveCloud(p*vec2f(11.,131.)-vec2f(0.31*t,1.17*t));
    let v=vec2f(p.x,abs(h)-0.29)+water*(foam-0.5)*vec2f(0.19,0.11);
    let span=0.239+0.041*sin(0.29*t);
    let cut=(v.x+0.13*sin(2.1*v.y+0.29*t)-0.17*t)/span;
    let index=floor(cut);
    let u=fract(cut)-0.5;
    var c=parallaxPane(p,v,index,u,span,water,foam);
    // Integrate just the cut that falls inside this sample. The lake
    // stretches a pixel across more of the adjacent pane than the sky.
    let width=(1.21+4.71*water)*fieldPixel()/span;
    let edge=0.5-abs(u);
    if edge<width {
        let side=sign(u);
        let other=parallaxPane(p,v,index+side,u-side,span,water,foam);
        c=mix(other,c,smoothstep(-width,width,edge));
    }
    return expose(q,c);
}
