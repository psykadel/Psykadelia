// Over the dune sea. The windward slope carries smaller fans of sand,
// while the lee falls abruptly into shadow. The wire is the main crest.
fn siroccoBank()->f32{
    return 0.369+0.311*sin(0.163*s.orbit.x+2.11*edition(109.))+0.091*s.pose.y;
}
fn siroccoTop(x:f32)->f32{
    let t=s.orbit.x;
    let a=2.913*x-0.433*t+1.731*edition(109.);
    let b=1.79*x+0.289*t;
    return 0.261*sin(a+0.71*cos(b))+0.111*sin(b+0.81)+0.023*cos(2.119*a+0.53*b)
        +0.081*s.poise.y+0.039*s.poise.x*x;
}
fn siroccoPlume(x:f32,z:f32,note:f32)->vec2f{
    let t=s.orbit.x;
    let gust=sin(3.71*x-0.79*t-4.73*z);
    let span=1.579+0.079*sin(0.317*t)+0.189*z;
    let u=x*span-0.11*note+0.219*z*gust;
    let y=siroccoTop(u)+(0.863+0.21*gust)*note+(0.521+0.179*gust)*z;
    return turn(vec2f(u,y),siroccoBank());
}
fn siroccoFold(x:f32,z:f32,note:f32)->Fold{
    return Fold(siroccoPlume(x,z,note),0.911-0.247*z,x*6.331-z);
}
fn siroccoOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f{
    return siroccoPlume(2.*u-1.,k*0.379,0.313*note+scatter);
}

@fragment fn sirocco(pixel:Pixel)->@location(0) vec4f{
    let q=domain(pixel,104u);
    if q.gain<=0. {return vec4f(0.);}
    let seed=2.447*edition(109.);
    let t=s.orbit.x;
    let p=turn(q.p,-siroccoBank());
    let along=p.x-0.193*t;
    let dist=p.y-siroccoTop(p.x);
    let x=along+0.419*dist;
    let storm=weaveCloud(vec2f(x*1.21+seed,dist*1.769));
    // Preserve the central contour when the smaller ridges split.
    let shallow=1.-pin(dist,0.461);
    let tide=0.211*sin(2.711*along+seed+0.27*t);
    let air=sin(3.311*x+1.11*p.y+0.319*t+seed);
    let fan=0.741*cos(5.3*along+1.7*dist+seed)+0.259*cos(11.1*x+3.71*storm);
    let h=dist*(1.181+tide)+shallow*(0.417*air+0.519*(storm-0.5)+0.123*fan);
    let f=fract(h+0.5)-0.5;
    let unit=fract(h);
    let sun=1.-smoothstep(-0.009,0.009,f);
    let heat=smoothstep(0.31+0.149*air,0.971,unit)*(1.-smoothstep(0.986,1.,unit));
    let large=cos(TAU*h);
    let wash=front(0u,vec4f(0.031+0.471*abs(dist)),0.229,0.673,0.);
    let lift=front(2u,vec4f(0.079+0.461*abs(x-along)),0.179,0.421,0.);
    let wall=pin(f,0.011);
    let fire=pin(f,0.097)*(1.-smoothstep(0.37,0.49,abs(f)));
    let gust=noise2(vec2f(3.173*x,9.731*p.y+storm));
    let sand=vec2f(4.31*along+1.7*p.y,2.171*h+0.37*air);
    let lee=sin(4.97*sand.x+2.39*gust-3.71*large+0.417*t);
    let rill=sin(161.*h+3.17*gust+0.811*lee+2.71*t);
    let slip=149.71*x+59.131*h+6.1*gust+17.73*air-1.97*t;
    let small=sin(slip+0.71*sin(slip));
    let grains=smoothstep(-0.29,0.73,sin(4.831*sand.x+1.331*lee+0.711*large));
    let fleck=noise2(vec2f(189.*x,231.*p.y+0.11*t))-0.5;
    let flank=0.451+0.293*storm+0.317*gust+0.117*lee+0.027*rill+(0.17+0.117*grains)*small;
    let light=heat*flank;
    let iron=vec3f(0.021,0.017,0.083);
    let indigo=vec3f(0.111,0.091,0.419);
    let rust=vec3f(0.671,0.051,0.039);
    let bright=vec3f(1.531,0.571,0.147);
    let sunbeam=vec3f(1.891,1.277,0.53);
    let valley=mix(iron,indigo,0.71*storm+0.28*gust);
    var c=mix(valley,rust,0.91*satur(3.173*light));
    c+=bright*light*(0.139+0.871*light+0.273*s.chord.w);
    c=mix(c,valley,1.-smoothstep(-0.031,0.011,abs(f)));
    c=mix(c,valley*(0.461+0.179*lee),fire*(1.-sun));
    c+=sunbeam*(wall+fire*sun*(0.13+0.591*flank+0.43*wash));
    // Wind scours scallops into the short, dark side of a dune.
    let shadow=unit-(0.177+0.091*fan+0.061*air);
    let cut=pin(shadow,0.019);
    c+=indigo*(1.13+0.69*lift)*cut*(0.39+0.51*lee);
    c+=bright*0.17*pin(shadow-0.089,0.053)*grains*sq(gust);
    let tick=pin(lee+0.411,0.231);
    c+=bright*tick*fire*(0.13+0.461*lift);
    c*=0.951+0.281*fleck;
    let wind=vec2f(x*2.711,h-0.53*t);
    let cloud=weaveCloud(wind*vec2f(3.71,0.81)+1.931*storm+vec2f(0.,-0.913*t));
    let blown=pin(f-0.097*cloud,0.077+0.071*s.diction.z)*sq(cloud);
    c+=sunbeam*blown*(0.213+0.68*wash+0.711*s.lead.z);
    let grit=wind*vec2f(19.3,12.711)+vec2f(0.067*t,0.51*storm);
    let glints=dust(wind*7.391,t)+0.51*dust(grit,t);
    c+=sunbeam*glints*(0.71+1.311*lift+0.593*s.kit.z);
    return expose(q,c/(1.+0.233*c));
}
