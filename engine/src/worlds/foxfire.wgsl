// A forest at the scale of one spore. Two staggered banks of bonnets
// frame a shared vanishing point. The current in the path runs towards us.
fn foxfireEye()->vec2f{
    let t=s.orbit.x;
    return vec2f(0.197*sin(0.233*t+1.71*edition(103.)) + 0.039*s.poise.x,
                 -0.149+0.073*cos(0.213*t)+0.061*s.poise.y);
}

fn alongFoxfire(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let eye=foxfireEye();
    let u=0.231+0.769*(1.-z)*(1.-0.571*z);
    let turn=0.371*sin(3.7*u-0.379*t+edition(103.))+0.069*s.poise.w;
    let w=0.519+u*0.739+0.197*sin(z*5.3-t*0.73);
    let h=0.143*sin(5.1*x-3.7*z+0.991*t)+0.123*cos(4.3*x+9.31*z+0.711*t);
    return eye+vec2f((x*w+turn*u)*u,(-0.643+0.269*x*x+h)*u+note*(0.473+0.637*u));
}
fn foxfireFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(alongFoxfire(x,z,note),1.019-0.571*z,1.93*x+4.973*z);
}
fn foxfireOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return alongFoxfire(2.*u-1.,0.009+0.671*k,0.327*note+scatter);
}

// Each new growth cycle changes the cap diameter, opening, angle of
// the neck, and which note lights the gills. All parts share one bend.
fn growFoxfire(input:Joint,key:vec3u,id:u32)->Joint{
    var j=input;
    let t=s.orbit.x;
    let side=select(1.,-1.,id%2u==0u);
    let step=(f32(id/2u)+0.239*side)/6.+0.024*t+0.113*edition(103.);
    let index=vec2f(f32(id),floor(step)+37.31*edition(103.));
    let u=fract(step);
    let tall=seedAt(index);
    let wide=seedAt(index+vec2f(13.7,19.91));
    let bend=seedAt(index+31.);
    let pitch=floor(12.*bend);
    let r=length(j.p.xz);
    let growth=smoothstep(-0.69,0.511,j.p.y);
    let wave=front(0u,vec4f(0.097+0.129*u+0.179*growth+0.339*r),0.241,0.591,side);
    let tone=pitchLight(pitch);
    let glint=front(4u,vec4f(0.117+0.531*r),0.311,0.439,side);
    j.glow=0.69*tone+0.713*wave;
    if key.x==2u {
        j.glow+=0.73*pitchLight(f32(key.y)+pitch)+0.391*glint;
    }else if key.x==3u {
        j.glow+=1.37*glint;
    }
    let span=0.531+0.539*wide+0.081*s.chord.w;
    let height=0.741+0.671*tall;
    let flare=0.413*wide+0.149*s.poise.y-0.197;
    let y=j.p.y+(height-1.)*growth+r*r*flare;
    j.p=vec3f(j.p.x*span,y,j.p.z*span);
    j.n=normalize(vec3f(j.n.x/span,j.n.y,j.n.z/span));
    let cant=side*(0.171+0.119*cos(0.619*t+17.1*bend))-0.291*(wide-0.53);
    let tilt=0.173-0.691*tall-0.147*s.poise.y+0.219*cos(t*0.419+23.*wide);
    j=rotateJoint(j,vec3f(0.,TAU*bend,0.));
    j=rotateJoint(j,vec3f(tilt,0.,cant));
    let scale=0.161*exp2(3.91*u);
    let lane=1.057+0.297*bend+1.871*smoothstep(0.741,1.,u);
    let sway=0.139*sin(0.29*t+3.1*u);
    let root=foxfireEye()+scale*vec2f(lane*side+sway,0.041+0.153*tall);
    let reach=scale*smoothstep(0.,0.113,u);
    let depth=-2.071+3.97*u+0.229*j.p.z;
    let plane=root+j.p.xy*reach;
    j.p=vec3f(plane*0.659*(1.-0.249*depth),depth);
    return j;
}

fn foxfireLight(x:CarvedCorner,rim:f32,r:vec3f)->vec3f{
    let t=s.orbit.x;
    let p=x.local;
    let radius=length(p.xz);
    let bright=smoothstep(-1.89,0.791,x.pos.z);
    let angle=atan2(p.z,p.x);
    let wash=0.5+0.5*sin(2.431*x.pos.z+0.419*t+3.781*x.pos.x+0.731*x.aura);
    let acid=vec3f(0.647,1.193,0.167);
    let teal=vec3f(0.011,0.737,0.911);
    let wine=vec3f(0.613,0.029,0.197);
    let violet=vec3f(0.27,0.071,0.691);
    let lit=mix(acid,teal,wash);
    let spot=pin(r.y-0.41,0.171);
    let deep=vec3f(0.053,0.073,0.191);
    var dye=vec3f(0.);
    if x.finish==6u {
        let silk=sin(9.*x.normal.x+4.7*p.y);
        let shaft=0.319+0.117*silk+0.417*spot+0.73*rim;
        let warmth=pin(p.y-0.531,0.171);
        dye=lit*shaft*(warmth+0.291+0.731*x.aura)+deep*0.341;
        if radius>0.39 {dye=lit*(0.819+1.791*x.aura);}
    }else if x.finish==7u {
        let stria=sin(40.*angle+0.479*sin(11.*angle+9.37*radius));
        let lip=pin(radius-0.691,0.039);
        let glaze=mix(violet,wine,wash)*(0.433+0.39*spot+0.211*stria+0.737*rim);
        let moss=pin(sin(23.*radius+0.371*stria+0.81*x.aura),0.217);
        dye=glaze+lit*(lip*(0.637+0.87*x.aura)+(0.239+0.417*x.aura)*moss*sq(stria)+0.131*spot);
        // The pattern lives in the fabric of the hood, so its luminous
        // flecks ride the growth, tilt and flex of each individual cap.
        let v=turn(p.xz,0.613*radius+0.13*sin(5.*angle)*radius)*7.39;
        let seed=seedAt(floor(v));
        let cell=fract(v)-0.5+0.31*(fract(vec2f(41.73,71.11)*seed)-0.5);
        let freckles=pin(length(cell),0.067+0.111*seed)*smoothstep(0.21,0.71,seed);
        let dusk=0.5+0.5*cos(23.11*radius+0.93*t+2.11*seed);
        dye+=mix(lit,vec3f(1.617,0.37,0.131),dusk)*freckles*(0.451+1.37*x.aura);
    }else{
        let ray=pin(radius-0.327-0.129*sin(0.733*t),0.219);
        let level=select(0.491,0.987,x.finish==3u);
        dye=lit*(0.691+1.41*x.aura+0.173*ray)*(0.319+0.587*rim+0.517*spot)*level;
        let thread=sin(41.31*radius+3.1*cos(3.*angle+0.139*t));
        let veins=pin(thread-0.371,0.173);
        dye+=mix(lit,wine,0.471)*veins*(0.139+0.497*x.aura);
    }
    let foot=smoothstep(-1.11,-0.619,p.y);
    return mix(deep*0.671,dye,foot*(0.279+0.721*bright));
}

@fragment fn foxfire(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,98u);
    if q.gain<=0. {return vec4f(0.);}
    let p=q.p;
    let t=s.orbit.x;
    let eye=foxfireEye();
    let d=p-eye;
    let dist=length(d);
    let a=atan2(d.y,d.x);
    let fog=weaveCloud(vec2f(2.7*d.x+0.119*t,4.37*d.y+edition(103.)));
    let green=vec3f(0.311,1.037,0.129);
    let blue=vec3f(0.137,0.141,0.771);
    let ice=vec3f(0.031,0.797,0.917);
    let opening=pin(dist,0.439);
    let straws=0.11+0.29*noise2(vec2f(31.*a,0.197*t));
    let light=fog*(0.41+straws);
    let dawn=ice*(0.59+0.411*s.lead.y)+green*0.217;
    var c=blue*light*0.61+dawn*light*opening*1.191;
    c=inlay(0.659*p,98u,c);
    let air=opening*(0.139+0.771*sq(fog));
    c+=dawn*air*(0.49+straws)+blue*fog*0.027;
    let motes=dust(6.1*p-vec2f(0.111,0.317)*t,t);
    let spores=dust(p*12.71+vec2f(0.19,-0.41)*t,t+5.7);
    c+=mix(ice,green,fog)*(1.439*motes+0.791*spores)*(1.+1.571*s.kit.z);
    return expose(q,c/(1.+0.23*c));
}
