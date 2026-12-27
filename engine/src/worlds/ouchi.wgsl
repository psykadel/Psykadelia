// Ouchi drift. Every check shares one continuous motion in image
// space. Only the orientations of the tiles change at the boundary.
fn ouchiFold(x:f32,z:f32,note:f32)->Fold {
    let t=s.orbit.x;
    let a=PI*(x+0.5);
    let r=0.91+0.41*z+0.19*note+0.11*cos(4.*a+0.271*t);
    return Fold(vec2f(1.31*cos(a),sin(a))*r,0.371+0.19*z,1.37*x-2.39*z);
}
fn ouchiOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=TAU*u;
    let r=0.73+0.31*k+0.23*note+scatter;
    return vec2f(cos(a),sin(a))*r;
}

// Integrate a square wave across the estimated pixel footprint using
// its continuous triangular antiderivative. Soften thin cells first.
fn ouchiCheck(v:vec2f,aa:f32)->f32 {
    let spacing=vec2f(8.71,36.3);
    let pos=v*spacing*0.5;
    let width=aa*spacing;
    let before=abs(fract(pos-0.5*width)-0.5);
    let after=abs(fract(pos+0.5*width)-0.5);
    let wave=(after-before)/width;
    return 0.5+0.5*wave.x*wave.y;
}

@fragment fn ouchi(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,222u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let aa=fieldPixel();
    let offset=vec2f(0.039*cos(1.13*t)+0.017*s.pose.x,0.047*sin(0.87*t)+0.021*s.pose.y);
    let tilt=0.141*sin(t*0.137)+0.173*edition(227.);
    let p=turn(q.p-offset,tilt);
    let pan=tanh(p.x);
    let rad=length(p);
    let kick=front(0u,vec4f(0.37*rad),0.27,0.41,pan);
    let snare=front(2u,vec4f(0.41*abs(p.x)),0.27,0.37,pan);
    let hat=front(4u,vec4f(0.31*abs(p.y)),0.27,0.371,pan);
    let key=height(127.*(0.5+0.47*pan),0);
    let ink=vec3f(0.004,0.003,0.019);
    let violet=vec3f(0.181,0.019,0.371);
    let jade=vec3f(0.019,0.811,0.59);
    let blue=vec3f(0.029,0.19,0.71);
    let red=vec3f(1.131,0.037,0.081);
    let amber=vec3f(1.37,0.619,0.073);
    let ivory=vec3f(1.51,1.311,1.19);

    let theta=atan2(p.y,p.x);
    let rake=0.231*edition(227.)+0.173;
    let grid=turn(p,rake);
    let warp=ouchiCheck(grid,aa*1.17);
    let weft=ouchiCheck(grid.yx,aa*1.17);
    let iris=rad-0.551;
    let x=abs(p.x);
    let y=abs(p.y);
    let lidY=0.661+0.061*sin(0.731*t)+0.057*s.lead.z;
    let lid=y+lidY*sq(x/1.317)-lidY;
    let inside=1.-smoothstep(-aa,aa,lid);
    let disc=1.-smoothstep(-aa,aa,iris);
    let cloth=mix(warp,weft,disc);
    let angle=0.5+0.5*cos(3.*theta-0.27*t);
    let color=mix(jade,amber,angle);
    let light=0.31+0.17*key+0.17*snare+0.19*kick;
    let outside=mix(violet,blue,0.5+0.47*cos(7.71*lid-0.43*t));
    let sclera=mix(blue,color,0.831);
    let arc=pin(lid-0.133,0.19);
    let tile=mix(outside*(0.13+0.51*arc),sclera,inside);
    var c=ink+tile*(0.039+light*cloth);
    // Use narrow inlaid arcs to frame the two fields. The dark pupil
    // widens with the bass. All the radial markings stop at its edge.
    let silk=0.5+0.5*sin(21.*theta+3.11*sin(7.*theta-0.47*t));
    let lash=pin(sin(33.*atan2(p.x,y+0.49)),0.19);
    let ray=smoothstep(0.073,0.13,lid)*(1.-smoothstep(0.17,0.37,lid));
    let rim=pin(lid,0.017)+0.43*pin(lid-0.061,0.009);
    c+=amber*rim*(0.39+light)+ivory*lash*ray*(0.23+0.49*hat);
    c+=red*pin(lid-0.107,0.021)*(0.39+0.53*hat);
    let radius=0.137+0.067*s.view.w+0.019*cos(0.71*t);
    let insideR=rad-radius;
    let spokes=sin(73.*theta+0.73*sin(37.*theta)+9.37*rad);
    let glass=pin(insideR-0.073,0.071);
    let star=mix(red,amber,silk)*(0.37+0.23*spokes);
    c+=star*glass*(0.39+0.61*key+0.31*kick);
    c=mix(ink,c,smoothstep(-aa,aa,insideR));
    c+=amber*pin(insideR-0.017,0.011)*(0.61+0.39*hat);
    c+=ivory*pin(insideR,0.004)*(0.21+0.31*kick);
    let glint=length(p-vec2f(-0.063,0.073));
    c+=ivory*pin(glint,0.031)*(0.47+0.71*hat);
    c+=jade*pin(glint,0.097)*0.23;
    let inlay=pin(abs(lid-0.47)-0.037,0.019);
    c+=mix(jade,red,angle)*inlay*(0.13+0.31*snare);
    return expose(q,c);
}
