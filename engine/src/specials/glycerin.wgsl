// Glycerin. Two liquid light projectors. Vary the pressure between
// a pair of glass slides and let the oil break up into smaller lenses.
// The audio history supplies a moving displacement field for both layers.
const GL_SUN=vec3f(1.71,0.893,0.111);
const GL_RED=vec3f(1.43,0.051,0.017);
const GL_HOT=vec3f(1.93,1.51,0.83);
const GL_ICE=vec3f(0.013,1.473,1.537);
const GL_LEAF=vec3f(0.157,1.21,0.059);
const GL_INK=vec3f(0.029,0.009,0.141);
const GL_RUBY=vec3f(0.793,0.017,0.211);

struct GlLens {
    @builtin(position) pos:vec4f,
    @location(0) xy:vec2f,
    @location(1) light:vec4f,
    @location(2) fluid:vec4f,
    @location(3) roll:vec4f,
    @location(4) tap:vec3f,
}

fn glPressure(f:f32,age:f32)->f32 {
    return 0.251*(sampleHistory(f-0.023,age)+sampleHistory(f+0.023,age))
          +0.498*sampleHistory(f,age);
}

// Excite the cell from the position of each percussion strike.
// Keep all four travelling fronts as later blows arrive.
fn glFront(q:vec2f,lane:u32)->vec3f {
    let age=s.marks[2u*lane];
    let power=s.marks[2u*lane+1u];
    let live=power*(1.-smoothstep(vec4f(0.151),vec4f(0.651),age));
    let py=q.y+0.489*(1.-f32(lane));
    let px=q.x-0.839*s.side[lane];
    let h=sqrt(px*px+py*py+0.001);
    let d=(h-0.139-1.77*age)*9.137;
    let front=live/(1.+d*d);
    let bend=1.57*d*front/((1.+d*d)*h);
    let at=dot(front,vec4f(0.771));
    return vec3f(dot(px,bend),py*dot(bend,vec4f(1.)),at);
}

@vertex fn glSlide(@builtin(vertex_index) v:u32,@builtin(instance_index) i:u32)->GlLens {
    let t=s.special.y;
    let aspect=s.view.x/s.view.y;
    let f=f32(v/2u)/128.;
    let row=f32(i+v%2u)/48.;
    let x=f+0.157*f*(1.-f)*sin(4.13*row+0.591*t);
    let p=vec2f(x,row)*2.-1.;
    let xy=p*vec2f(max(aspect,0.831),1.)*min(1.419,max(0.837,1.617/aspect));
    let age=113.*(1.-row);
    let signal=sampleDetail(127.*f,0);
    let pan=signal.x*2.-1.;
    let hit=signal.z;
    let note=glPressure(f,0.);
    let light=vec4f(note,hit,pan*note,signal.y*note);
    let run=glPressure(f,age);
    let left=glPressure(f-0.047,age+7.);
    let right=glPressure(f+0.047,age+7.);
    let echo=glPressure(f,age+19.);
    let fluid=vec4f(run,left,right,echo);
    let pour=smoothstep(-1.31,8.57,t);
    let twist=smoothstep(5.93,17.71,t);
    let drain=smoothstep(15.91,25.71,t);
    let salt=s.special.z*0.177;
    let tap=glFront(xy,0u)+glFront(xy,1u)+glFront(xy,2u);
    return GlLens(vec4f(p,0.,1.),xy,light,fluid,vec4f(pour,twist,drain,salt),tap);
}

fn glStir(q:vec2f,center:vec2f,angle:f32,water:f32)->vec2f {
    let d=q-center;
    let reach=1.+dot(d,d)*water;
    return center+turn(d,angle/reach);
}

// Compact smooth kernels. Neighbouring drops merge just before their
// rims touch. No field contribution beyond the nine adjacent patches.
fn glOil(q:vec2f,time:f32,amount:f32)->vec3f {
    let place=floor(q);
    let at=fract(q)-0.5;
    var film=vec3f(0.);
    for(var j=-1;j<=1;j++) {
        for(var i=-1;i<=1;i++) {
            let step=vec2f(f32(i),f32(j));
            let u=seedAt(place+step);
            // Bound the whole excursion before evaluating the orbit.
            let width=(0.47+0.411*fract(13.171*u))*amount;
            let least=max(abs(at-step)-0.377,vec2f(0.));
            if dot(least,least)>=width*width {continue;}
            let spin=vec2f(17.731,11.193)*u+time*vec2f(0.717,-0.513);
            let offset=0.377*cos(spin);
            let d=at-step-offset;
            let s0=max(0.,1.-dot(d,d)/(width*width));
            film+=s0*s0*vec3f(s0,-6.*d/(width*width));
        }
    }
    return film;
}

struct GlFilm {
    scene:vec3f,
    plate:vec2f,
    hot:vec3f, cold:vec3f, dye:f32,
}

fn glFilm(p:GlLens)->GlFilm {
    let t=s.special.y;
    let v=p.roll.w;
    let pour=p.roll.x;
    let twist=p.roll.y;
    let drain=p.roll.z;
    let run=twist*(1.-drain);
    let level=p.light.x;
    let hit=p.light.y;
    let pan=p.light.z;
    let violet=p.light.w;
    let old=p.fluid;
    let push=0.026*(old.x-old.w)+0.019*level+0.017*hit;
    let curl=0.023*(old.y-old.z)+0.037*pan;
    let q=p.xy+0.063*p.tap.xy+vec2f(curl,push)+vec2f(0.013*s.stereo.x,0.);
    let a=sin(t*0.319+v);
    let b=sin(t*0.421-0.073*v);
    // Three finite-radius turns. Each sends a different area of the
    // projector through focus without moving the whole room.
    let under=glStir(q,vec2f(-0.479+0.217*b,0.271*a),1.337*a+3.471*run,1.71);
    let over=glStir(under,vec2f(0.451*a,0.397*b),-1.177*b-2.397*drain,1.913);
    let stir=glStir(over,vec2f(-0.233*b,-0.493*a),1.173*pour+1.791*run,2.73);
    let flow=vec2f(0.131*t,0.281*v);
    let viscosity=0.537+0.51*pour+0.751*drain;
    let relief=vec2f(noise2(stir*1.93+flow),noise2(stir*1.37-flow.yx))-0.5;
    let sheet=stir*viscosity+0.289*relief;
    let amber=sheet*vec2f(1.07,1.27)+vec2f(v+0.093*t,0.137*t);
    let azure=turn(sheet,-0.117*t)*1.721+vec2f(-0.09*t,v+3.1);
    let oil=glOil(amber,t*0.913,1.037+0.057*a);
    let drops=glOil(azure,1.079*t,0.893+0.163*b);
    let film=0.217+0.013*b-0.079*level-0.093*hit;
    let pools=oil-vec3f(film-0.047*old.z,0.,0.);
    let lake=drops-vec3f(0.207-0.073*old.x-0.107*violet,0.,0.);
    let pigment=noise2(sheet*2.13+flow.yx)*0.73+0.113*a+0.171*old.w;
    return GlFilm(vec3f(level,hit,pan),sheet,pools,lake,pigment);
}

// The steep part of a meniscus concentrates one side of the light.
// Use analytic normals in the plate and screen derivatives for coverage.
fn glMeniscus(h:vec3f,dye:vec3f,glow:vec3f,light:vec2f)->vec3f {
    let y=h.x;
    let slope=fwidth(y);
    let n=dot(h.yz,light)*inverseSqrt(0.113+dot(h.yz,h.yz));
    let aa=clamp(slope*0.573,0.002,0.081);
    let cover=smoothstep(-aa,aa,y);
    let focus=pin(y-0.037*n,0.009+aa);
    let ring=pin(y-0.083,0.037+aa);
    let thick=0.091+0.713*pin(y-0.179,0.137);
    let shine=focus*sq(0.511+0.471*n);
    let border=pin(y-0.131*n,0.011+aa)*satur(-n);
    let edge=glow*(1.537*shine+0.173*ring)+dye*border*0.713;
    let surface=pin(y-0.053,aa+0.071);
    let membrane=0.5+0.5*cos(vec3f(0.,2.091,4.193)+(31.7*y+3.17*n));
    return dye*cover*thick+edge+surface*membrane*0.217;
}

// Hold tiny air bubbles in suspension. Their bright side is always
// opposite the source. Fade detail once it is smaller than a pixel.
fn glFizz(q:vec2f,light:vec2f,pressure:f32,heat:f32)->vec3f {
    let cell=floor(q);
    let u=seedAt(cell);
    let off=0.51*(fract(vec2f(21.17,43.13)*u)-0.5);
    let seed=fract(31.713*u);
    let d=fract(q)-0.5-off;
    let r=length(d);
    let sz=0.047+0.157*seed*seed;
    let air=r-sz;
    let edge=clamp(fwidth(r)*0.461,0.007,0.177);
    let pupil=1.-smoothstep(-edge,edge,air);
    let turn=dot(d,light)/max(r,0.017);
    let rim=pin(air,0.019+edge)*sq(0.51-0.47*turn);
    let spot=pin(length(d-light*(sz*0.597)),0.027+edge)*pupil;
    let color=mix(GL_ICE,GL_HOT,heat);
    let amount=smoothstep(0.507,0.943,u)*smoothstep(0.017,0.169,sz-0.81*edge);
    return (color*rim+GL_HOT*spot)*(0.211+pressure)*amount;
}

@fragment fn glProjection(p:GlLens)->@location(0) vec4f {
    let film=glFilm(p);
    let pressure=satur(p.tap.z);
    let heat=satur(film.dye+pressure*0.411);
    let body=mix(GL_RED,GL_RUBY*1.97,p.roll.z);
    let amber=mix(body,GL_SUN,smoothstep(0.151,0.879,heat));
    let acid=mix(GL_LEAF,vec3f(0.121,0.071,1.691),p.roll.x*(1.-p.roll.z));
    let azure=mix(acid,GL_ICE,smoothstep(0.17,0.783,1.-heat));
    let t=s.special.y;
    let lamp=vec2f(cos(0.491*t),sin(0.491*t));
    let warm=glMeniscus(film.hot,amber,GL_HOT,lamp);
    let cool=glMeniscus(film.cold,azure,GL_ICE,-lamp.yx);
    let volume=film.scene;
    let light=0.693+volume.x*0.391+volume.y*0.413+0.473*pressure;
    let spread=pin(length(p.xy),2.13);
    let bed=mix(GL_INK,GL_RUBY,0.233*film.dye);
    let juice=bed+(1.-0.471*volume.z)*warm+(1.+0.471*volume.z)*cool;
    let carry=turn(p.xy,0.093*t)*6.73+film.plate*0.913;
    let fizz=glFizz(carry,lamp,pressure+volume.y+0.39*p.fluid.w,heat);
    return vec4f((juice*light+fizz)*spread,1.);
}
