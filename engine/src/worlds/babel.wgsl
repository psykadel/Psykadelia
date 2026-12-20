// A spiral library with no first or last shelf. A full turn adds
// eleven bays and two floors. Number a bay by 2*x-11*y so the same
// book, pitch and brass fittings meet across the cut of atan2.
fn babelEye()->vec2f{
    let t=s.orbit.x;
    let w=0.237*t+1.41*edition(107.);
    return vec2f(0.193*sin(w)+0.051*s.poise.x,0.111*cos(1.431*w)+0.047*s.poise.y);
}
fn babelSpin()->f32{
    return 0.339*s.orbit.x+1.19*edition(107.)+0.073*s.pose.z;
}
fn babelBook(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let roll=-5.97*x+0.783*z;
    let curl=0.047*sin(4.319*x+0.719*t+3.31*z);
    let arc=babelSpin()+roll;
    let r=exp((-4.19-2.*roll)/11.-0.317*z)+curl;
    let prime=vec2f(r+note*(0.591+0.321*r),note*0.147);
    return babelEye()+turn(prime,arc);
}
fn babelFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(babelBook(x,z,note),0.821+0.167*x-0.137*z,4.71*x+0.42*z);
}
fn babelOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return babelBook(2.*u-1.,k*0.459,note*0.273+scatter);
}

fn babelBookcase(cell:vec2f,id:f32,px:f32,glow:f32)->vec3f{
    let t=s.orbit.x;
    let x=cell.x;
    let y=cell.y;
    let timber=vec3f(0.227,0.041,0.031);
    let onyx=vec3f(0.013,0.011,0.031);
    let brass=vec3f(1.431,0.531,0.097);
    let azure=vec3f(0.041,0.311,0.741);
    let emerald=vec3f(0.023,0.379,0.211);
    let flame=vec3f(1.573,0.791,0.267);
    let pick=seedAt(vec2f(id,0.41));
    let key=floor(pick*12.);
    let tone=pitchLight(key);
    let back=0.5+0.5*cos(t*0.397+7.31*pick);
    let illum=0.27+0.91*tone+0.391*back+0.473*glow;
    let barrel=length(vec2f(x,max(0.,y-0.621)));
    let alcove=max(barrel-0.371,0.101-y);
    let stone=pin(barrel-0.419,px+0.017);
    let arch=pin(barrel-0.381,px+0.007);
    let trim=pin(abs(x)-0.443,px+0.011);
    let edge=abs(x)-0.49;
    let pillar=1.-smoothstep(0.047,0.091,abs(x)-0.371);
    let stripe=pin(sin(77.*x+1.7*y),0.29+7.1*px);
    let timberWork=timber*(0.291+0.231*stripe+0.591*trim);
    let molding=pin(y-0.063,0.013+px)+pin(y-0.119,0.011+px);
    let fittings=0.371*stone+0.173*arch+0.391*trim+0.317*molding;
    var c=mix(onyx,timberWork,pillar)+brass*fittings*illum;
    c*=smoothstep(-0.003,0.021,-edge);
    let opening=smoothstep(-px,px,-alcove);
    let bay=vec2f(x,y-0.137);
    let level=floor(bay.y*3.59);
    let h=fract(bay.y*3.59);
    let pearl=length(vec2f(x,y-0.793));
    let a=atan2(x,y-0.793);
    let dial=pin(sin(6.*a+t*0.31)*pearl,px+0.011);
    let roses=pin(pearl-0.114,px+0.009)+pin(pearl-0.163,px+0.009);
    let lantern=brass*(roses*0.471+0.119*dial)+flame*pin(pearl,0.063)*(0.431+tone);
    let top=mix(azure,emerald,pick)*sq(dial)*0.73+lantern;
    let fade=1.-smoothstep(0.021,0.061,px);
    var inset=onyx+0.07*timber;
    if level>=0. && level<2. {
        let count=select(8.,10.,level<1.);
        let col=bay.x*count+0.111*(h-0.1)*sin(id);
        let book=floor(col);
        let offset=fract(col)-0.5;
        let seed=seedAt(vec2f(book,id*2.+level));
        let music=pitchLight(key+book+12.);
        let height=0.561+0.251*fract(21.*seed)+0.139*music;
        let stroke=px*count;
        let jacket=(1.-smoothstep(0.371-stroke,0.471+stroke,abs(offset)))*
            (1.-smoothstep(height-3.6*px,height+3.6*px,h));
        let title=pin(h-height*0.71,0.061+1.31*px)*pin(offset,0.27);
        let rail=pin(h-0.191,0.013+1.91*px)+pin(h-height+0.067,0.019+1.61*px);
        let spine=mix(mix(azure,emerald,fract(seed*41.)),timber,seed);
        let label=brass*(0.591*rail+0.413*title)*fade;
        let gem=pin(h-0.349,0.047+stroke*0.13)*pin(offset,0.139+stroke);
        let light=0.247+0.513*seed+1.139*music+0.571*glow;
        let leather=spine*(1.-0.73*sq(2.*offset))+label+gem*(0.19+0.891*music)*flame;
        let seam=1.-smoothstep(0.39,0.5,abs(offset));
        let foot=smoothstep(0.079,0.159+px,h)*(1.-smoothstep(0.911,1.,h));
        inset+=light*leather*jacket*seam*foot;
    }
    let shelf=pin(fract(h+0.439)-0.5,0.047+2.7*px);
    let stacks=inset+brass*0.271*illum*shelf;
    let panes=mix(stacks,top*illum,smoothstep(0.671-px,0.704+px,y));
    return mix(c,panes,opening);
}

// A few leaves drift out of the open bays. Indexing them in the
// same plane gives each one a long flight without an object pool.
fn babelPages(a:f32,h:f32,px:f32)->vec3f{
    let t=s.orbit.x;
    let polar=vec2f(a*12./TAU-0.417*h-0.377*t,3.719*h-0.737*t);
    let cell=floor(polar);
    let seed=seedAt(vec2f(cell.x-12.*floor(cell.x/12.),cell.y));
    let fold=seed*41.+t*1.061;
    let offset=fract(polar)-0.5;
    let paper=turn(offset+vec2f(0.173*cos(fold),0.197*sin(fold)),fold*0.57);
    let y=paper.y+0.043*sin(23.*paper.x+1.17*fold);
    let width=0.071*abs(sin(fold));
    let d=max(abs(paper.x)-0.11,abs(y)-width);
    let coverage=1.-smoothstep(-1.67*px,1.67*px,d);
    let edge=smoothstep(0.73,0.971,seed)*(1.-smoothstep(0.029,0.113,px));
    let light=0.371+0.317*sin(21.*paper.x+fold)+0.531*s.kit.z;
    return vec3f(1.493,0.893,0.47)*light*coverage*edge;
}

@fragment fn babel(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,102u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let p=q.p-babelEye();
    let r=max(0.0001,length(p));
    let a=atan2(p.y,p.x);
    let h=log(r);
    let u=11.*a-2.*h+0.913*t;
    let v=11.*h+2.*a-2.*babelSpin();
    let map=vec2f(u,v)/TAU;
    let bin=floor(map);
    let id=2.*bin.x-11.*bin.y;
    let px=fieldPixel()*1.779/r;
    let wake=radialWake(r);
    let glare=pin(sin(2.*a+1.19*h+0.31*t),0.241);
    let spotlight=glare*(0.271+0.49*s.lead.z)+0.591*wake;
    let wall=babelBookcase(fract(map)-vec2f(0.5,0.),id,px,spotlight);
    let dusting=weaveCloud(3.31*p+vec2f(0.079*t,1.37*edition(107.)));
    let mist=vec3f(0.039,0.091,0.231)*sq(dusting);
    let lamp=vec3f(0.197,0.571,1.37)*pin(r,0.071)*(1.1+0.73*s.chord.w);
    let distant=1.-smoothstep(0.039,0.113,px);
    var c=lamp+mist+wall*distant*(0.471+0.481*dusting);
    c+=vec3f(0.911,0.379,0.131)*dust(17.7*p+vec2f(t*0.341,0.),t);
    c+=babelPages(a,h,px);
    return expose(q,c/(1.+0.291*c));
}
