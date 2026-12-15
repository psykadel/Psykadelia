// Mycelium • the cap opens like a loudspeaker. Each rib takes the
// brightness of a different note, then feeds it into the hanging silk.
struct Bonnet {
    centre:vec2f, span:f32, cant:f32, dome:f32, mouth:f32, seed:f32, temper:f32
}
fn bell(t:f32)->Bonnet {
    let swing=0.137*sin(0.41*t)+0.071*s.pose.x;
    let length=0.871+0.109*s.chapter.w+0.082*s.tone.x;
    let offset=sin(2.39996*edition(16.));
    let centre=vec2f(swing+0.24*offset,0.156+0.049*s.poise.y-0.026*cos(0.619*t));
    let mouth=0.246+0.068*s.feeling.w+0.037*s.lead.w;
    let dome=0.65-0.073*s.tone.x+0.051*sin(0.39*t);
    let temper=0.644+0.137*s.climate.x+0.126*cos(0.351*t)+0.091*s.lead.z;
    return Bonnet(centre,length,-0.139+0.136*sin(0.353*t)+0.061*s.pose.z,dome,mouth,1.,temper);
}
fn pleat(x:f32,t:f32)->f32 {
    return (0.025*sin(7.4*x+0.451*t)+0.013*cos(13.73*x-0.717*t))*sq(x);
}
fn myceliumFold(x:f32,z:f32,note:f32)->Fold{
    let t=s.orbit.x;
    let m=bell(t);
    let flare=sin(3.7*t*0.119+4.23*x-5.31*z);
    let a=PI*x+1.37*z;
    let fan=vec2f(sin(a),-m.mouth*cos(a));
    let vol=1.04-0.13*z+0.062*flare*z;
    let drag=pleat(fan.x,t)-0.53*z*z*(1.+0.51*flare);
    let push=vec2f(fan.x,-0.59*cos(a)+0.187*flare);
    let wake=0.076*z*sin(3.*a-0.29*t+6.7*z);
    let wave=fan*vol+vec2f(wake,drag)+push*note;
    let xy=m.centre+turn(wave,m.cant)*m.span;
    return Fold(xy,0.89-0.21*cos(a),1.4+3.1*x+3.14*z+flare);
}
fn myceliumOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let t=s.orbit.x;
    let m=bell(t);
    let a=u*TAU+2.1*k;
    let flute=sin(7.*a-t*0.56+k*2.);
    let r=(0.218+0.93*k+0.19*note)*(1.+0.048*flute)+0.34*scatter;
    let fan=r*vec2f(sin(a),-m.mouth*cos(a));
    let wave=fan+vec2f(0.,pleat(fan.x,t)-0.027+0.047*flute);
    return m.centre+turn(wave,m.cant)*m.span;
}

// A water drop surrounded by several thin, differently coloured arcs.
// Project the cell on an oblate dome before measuring the channels.
fn moonDrops(p:vec2f,t:f32,light:f32)->vec3f {
    let key=floor(p);
    let seed=seedAt(key+0.7);
    let cell=fract(p)-0.5+0.316*(fract(seed*vec2f(113.7,41.39))-0.5);
    let r=length(cell);
    let size=0.071+0.216*seed;
    let n=r/size;
    let glow=1.-smoothstep(0.71,1.1,n);
    let hue=0.53+0.46*cos(11.*seed+0.23*t);
    let light2=0.64+0.36*sin(t*1.5+seed*40.7+light);
    let vein=pin(n-1.,0.109)+0.32*pin(n-0.573,0.121);
    let shine=pin(length(cell+vec2f(0.32,-0.39)*size),0.249*size);
    let main=mix(vec3f(0.04,0.63,1.08),vec3f(1.47,0.24,0.131),hue);
    let gleam=mix(main,vec3f(0.881,2.41,1.11),satur(vein));
    let fleck=0.37*glow+0.47*vein+shine*glow;
    return gleam*fleck*light2*smoothstep(0.22,0.68,seed)*(0.61+0.75*light);
}

fn canopy(pos:vec2f,m:Bonnet,t:f32,base:vec3f)->vec3f{
    let p=turn(pos-m.centre,-m.cant)/m.span;
    let x=p.x;
    let b=abs(x);
    let y=p.y-pleat(x,t);
    if b>1.07 || y>m.dome+0.087 || y< -m.mouth-0.087{return base;}
    let lift=m.mouth;
    let top=sqrt(max(0.,1.-x*x));
    let throat=vec2f(x,y/lift);
    let r=length(throat);
    let phi=atan2(throat.y,throat.x);
    let shape=top*m.dome+0.045*top*cos(5.17*x-0.34*t+m.seed);
    let ceiling=shape-y;
    let distance=min(1.-b,min(y+lift*top,ceiling));
    let softness=fieldPixel()/m.span;
    let note=height(127.*satur(0.53+0.47*cos(2.*phi+0.262*t+m.seed)),0);
    let heat=m.temper;
    let nebula=vec3f(0.016,0.066,0.153);
    let turquoise=vec3f(0.019,0.794,0.91);
    let scarlet=vec3f(1.41,0.026,0.109);
    let iris=mix(vec3f(0.042,0.213,1.12),scarlet,heat);
    let nectar=mix(vec3f(0.083,1.21,0.611),vec3f(1.56,0.49,0.043),heat);
    let edgeLight=pin(distance,0.028)*smoothstep(-0.063,-0.012,distance)*(0.18+0.11*note);
    if distance< -0.016 {return base+edgeLight*iris;}
    var rgb=nebula;
    if r>0.967 && y>0. {
        let angle=atan2(x,top);
        let swell=y/max(0.06,shape);
        let warp=angle+0.067*sin(6.8*x+5.3*y+0.23*t);
        let uv=vec2f(warp,y+0.11*x*x);
        let pigment=weaveCloud(uv*7.91+vec2f(0.341*t,m.seed));
        let folds=sin(73.*warp+2.4*pigment+8.2*y);
        let lamp=0.63+0.34*cos(3.91*x+0.42*t);
        let red=mix(nebula,iris*(0.41+0.33*lamp),smoothstep(0.36,0.93,pigment));
        let seam=sq(satur(1.-(swell-0.476)*3.94));
        let pearl=pin(ceiling-0.044,0.0091)+0.62*pin(ceiling-0.016,0.0037);
        let glaze=iris*(0.089+0.211*sq(satur(folds)))*lamp;
        let bead=vec2f(angle*6.7+0.37*sin(13.2*y+3.14*x),(y+0.15*x*x)*10.17)+m.seed;
        let film=moonDrops(bead,t,note)*smoothstep(0.017,0.059,ceiling);
        let droplets=dust(bead*2.96,t)*vec3f(1.218,1.42,0.58);
        let floss=pin(abs(folds)-0.44,0.167)*pin(pigment-0.52,0.141);
        rgb=red+glaze+film+0.39*turquoise*pearl+0.31*nectar*seam+droplets;
        rgb+=floss*mix(turquoise,iris,0.39)*(0.029+0.42*note)*smoothstep(0.16,0.74,m.span);
        rgb+=vec3f(0.14,0.32,0.489)*pin(x+0.43,0.181)*pin(ceiling-0.109,0.073);
    }
    if r<1.025 {
        let spoke=phi+0.073*sin(6.7*r-3.*phi+0.42*t)+0.032*sin(11.*phi+0.23*t);
        let gill=51.*spoke+0.72*sin(11.*r-7.*phi)+0.38*t;
        let warp=sin(gill);
        // When two gills fall on the same pixel, keep their mean radiance
        // instead of aliasing between dark and light with every sway.
        let span=51.*softness*length(vec2f(sin(phi),cos(phi)/lift))/max(0.041,r);
        let rib=mix(sq(satur(0.49+0.499*warp)),0.365,smoothstep(1.21,2.72,span));
        let split=sin(2.*gill+0.59*warp);
        let fork=mix(sq(satur(0.3+0.731*split)),0.312,smoothstep(0.49,1.37,span))*smoothstep(0.45,0.86,r);
        let arch=cos(7.*phi+3.92*r+0.297*t);
        let cold=mix(nebula,turquoise,0.71+0.21*arch);
        let burn=0.52+0.26*cos(4.*phi-3.5*r+0.19*t)+0.27*arch;
        let glaze=mix(cold,nectar,satur(burn));
        let circle=cos(10.42*r+1.37*arch-0.86*t);
        let body=glaze*(0.38+0.71*note+0.094*circle)*(0.53+0.47*r);
        let shadow=vec3f(0.16,0.01,0.126)*(0.48+0.26*arch);
        let focus=pin(r-0.293,0.176)*vec3f(1.82,0.561,0.143);
        let veil=0.57+0.43*smoothstep(0.136,0.317,r);
        let ribs=body*(0.167+1.23*rib+0.72*fork)*veil;
        let sheet=shadow+ribs+focus*(0.32+0.34*rib);
        rgb=mix(sheet,rgb,smoothstep(0.983,1.01,r));
    }
    let amber=pin(r-0.96,0.01)+0.81*pin(r-0.991,0.009);
    let rim=iris*0.72*pin(distance,0.0053)+nectar*amber*(0.37+0.981*note);
    return mix(base,rgb+rim,smoothstep(-0.004/m.span,0.003/m.span,distance))+edgeLight*iris;
}
fn cord(pos:vec2f,m:Bonnet,t:f32,base:vec3f)->vec3f{
    let v=turn(pos-m.centre,-m.cant)/m.span;
    let h=-v.y-0.057*sq(clamp(3.94*v.x,-1.,1.));
    if h< -0.09 || h>2.31{return base;}
    let join=smoothstep(-0.079,0.197,h);
    let curl=0.161*sin(2.743*h+0.42*t+1.84*m.seed)*smoothstep(0.,0.78,h);
    let p=v.x-curl-m.cant*h;
    let width=0.103+0.174*(1.-join)+0.043*cos(h*4.7)+0.098*h*h;
    let d=width-abs(p);
    let x=p/width;
    let nectar=mix(vec3f(0.08,0.882,0.828),vec3f(1.12,0.47,0.079),m.temper);
    let glow=nectar*0.286*pin(d,0.126)*exp(-2.3*h);
    let fade=1.-smoothstep(1.54,2.21,h);
    if d< -0.018{return base+glow*join*fade;}
    let curve=asin(clamp(x,-1.,1.));
    let split=0.55*sin(4.92*h+0.49*t)+0.46*cos(1.7*h+0.25*t);
    let fibre=noise2(vec2f(7.92*curve-3.1*split,1.12*h));
    let a=17.*(curve-0.28*split)+2.55*fibre;
    let broad=smoothstep(0.17,0.77,m.span);
    let fold=0.5+(0.25+0.25*broad)*sin(a);
    let strand=pin(fold-0.77,0.091)*broad;
    let lift=exp(-1.79*max(h,0.));
    let hue=mix(vec3f(0.021,0.086,0.151),vec3f(0.16,0.749,1.04),fibre);
    let silk=0.151+0.442*fold+0.275*strand;
    let fibreLight=(hue*silk+nectar*0.74*lift)*(0.32+0.68*lift);
    let edge=pin(d,0.008)*nectar*(0.16+0.89*lift);
    let spec=vec3f(0.41,0.186,0.114)*pin(x+0.511,0.21);
    let thread=pin(sin(1.21*a+6.72*h+0.894*t)-0.41,0.18)*broad;
    let pulse=sin(7.73*h+1.1*cos(7.*curve+3.2*h)-1.523*t);
    let cascade=hue*thread*(0.176+0.24*s.kit.y)*sq(0.51+0.49*pulse);
    let colour=spec*lift+fibreLight+edge+cascade;
    let halo=glow*join*fade;
    return mix(base,colour,smoothstep(-0.006,0.006,d)*smoothstep(-0.062,0.018,h)*fade)+halo;
}
fn fungus(q:vec2f,m:Bonnet,t:f32,base:vec3f)->vec3f {
    let a=canopy(q,m,t,base);
    return cord(q,m,t,a);
}

fn glade(p:vec2f,t:f32)->vec3f {
    let space=p+vec2f(0.138*sin(t*0.29),0.036*sin(t*0.51));
    let w=space+vec2f(0.137*p.y*p.y+0.14*p.y,0.);
    let rain=weaveCloud(w*vec2f(7.17,0.776));
    let pine=noise2(w*vec2f(37.6,1.93));
    let distance=0.489*rain+0.111*pine;
    let mist=mix(vec3f(0.012,0.011,0.056),vec3f(0.063,0.281,0.286),rain);
    let gate=exp(-dot(space,space)*0.72);
    let veil=0.3+0.7*sq(0.47+0.38*cos(21.7*w.x+3.4*pine+0.14*t));
    let colour=mist*veil*(0.71+0.43*p.y)+vec3f(0.083,0.631,0.393)*sq(distance)*gate;
    let glow=vec3f(0.241,0.711,0.147)*pin(p.y+0.49,0.081)*sq(rain)*0.49;
    let cap=seedAt(vec2f(floor(space.x*3.41),11.6));
    let spot=vec2f(fract(space.x*3.41)-0.5,(p.y+0.257+0.13*cos(21.*cap))*8.7);
    let small=length(spot);
    let g=pin(small-0.37,0.084)*smoothstep(-0.15,0.19,spot.y)*(1.-smoothstep(0.37,0.49,small));
    return colour+glow+vec3f(0.018,0.673,0.867)*g*(0.064+0.291*cap);
}
fn spore(p:vec2f,t:f32,f:f32)->vec3f {
    let pos=vec2f(p.x-0.167*cos(2.2*p.y+0.17*t),p.y-0.061*t);
    let cell=pos*f;
    let id=seedAt(floor(cell));
    let center=0.239*cos(vec2f(147.1,79.67)*id+vec2f(0.79,0.37)*t);
    let v=fract(cell)-0.5;
    let d=length(v-center);
    let lamp=0.669+0.331*sin(id*151.1+t*2.21+0.99*p.y);
    let fade=1.-smoothstep(0.29,0.48,max(abs(v.x),abs(v.y)));
    let flash=(pin(d,0.039)+0.162*pin(d,0.101))*fade;
    let tint=mix(vec3f(0.327,1.83,0.549),vec3f(1.97,1.041,0.243),lamp);
    return tint*flash*lamp*smoothstep(0.68,0.96,id)*(0.84+0.74*s.kit.z);
}
fn filaments(p:vec2f,t:f32)->vec3f {
    if p.y> -0.413 {return vec3f(0.);}
    let side=abs(p.x);
    let clump=exp(-11.46*sq(side-0.73));
    let root=p.y+0.926-0.077*clump;
    let noise=noise3(vec3f(p.x*4.41,p.y*4.82,t*0.16));
    let filigree=noise2(vec2f(17.6*p.x,9.37*root+noise*2.78));
    let range=root+0.162*(noise-0.42)+0.053*sin(6.81*p.x+0.73*t);
    let garden=0.88*range+0.031*(filigree-0.43);
    let roots=vec2f(9.61*p.x+1.71*noise,11.32*garden);
    let value=weaveCloud(roots+vec2f(0.017*t,0.29*filigree));
    let tendril=pin(value-0.44-0.21*garden,0.029);
    let knots=pin(value+0.19*filigree-0.723,0.023);
    let level=height(satur(side*0.67)*127.,0);
    let rush=0.31+0.68*sin(5.37*side-1.49*t+4.31*noise);
    let flux=(0.167+tendril*1.27+0.73*knots)*pin(garden,0.097);
    let glow=0.144+0.683*level+0.411*sq(rush)+0.27*s.kit.y;
    let hue=mix(vec3f(0.019,0.239,0.419),vec3f(0.237,0.51,0.148),filigree);
    let border=1.-smoothstep(0.11,0.284,abs(root));
    return flux*glow*hue*border;
}
@fragment fn mycelium(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,11u);
    if q.gain<=0.{return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let a=glade(p,t);
    let distant=a+spore(p,t,13.5)*0.435;
    let m=bell(t);
    let eye=fungus(p,m,t,distant);
    let side=sign(p.x);
    let chance=0.5+0.5*side;
    let drift=0.073*sin(0.39*t+2.91*side);
    let duet=0.031*side*s.melody.x+0.029*s.pose.y;
    let b=Bonnet(vec2f(side*(1.165+drift),-0.304+0.115*side+drift+duet),0.462+0.084*chance,
        0.37*side+drift-0.27*duet,0.73-0.21*chance,0.21+0.063*chance,4.82+3.8*chance,0.114+0.18*chance);
    let twin=fungus(p,b,t,eye);
    let small=Bonnet(vec2f(side*(0.694+0.67*drift),-0.636-0.069*side+drift),0.254+0.051*side,
        side*0.21-0.091,0.71+0.09*side,0.243,3.71+1.8*side,1.-chance);
    let group=fungus(p,small,t,twin);
    let mist=weaveCloud(p*vec2f(2.76,5.1)+vec2f(0.074*t,0.));
    let damp=smoothstep(0.68,1.03,-p.y+0.23*mist);
    let moss=mix(vec3f(0.006,0.018,0.041),vec3f(0.017,0.166,0.129),mist);
    let bed=mix(group,moss,damp*0.73);
    let light=dust(p*19.-vec2f(t*0.11,t*0.89),t)*vec3f(0.83,1.12,0.436);
    return expose(q,bed+spore(p,t,5.41)+light+filaments(p,t));
}
