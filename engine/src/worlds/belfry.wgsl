// Looking up into a ringing tower. The bell swings on its headstock.
// The clapper reaches the sound bow just after the reversal and
// rebounds several times, each contact smaller than the last.
fn belfryClock()->f32 {
    return TAU*s.wheel.x/4.+PI*floor(edition(204.)%2.);
}
fn belfryTilt()->f32 {
    return 0.51*cos(belfryClock()-0.219)+0.071*s.pose.x;
}
fn belfryAxis()->vec2f {
    return vec2f(0.,0.687);
}
fn belfryFold(x:f32,z:f32,note:f32)->Fold {
    let a=PI*x+0.23;
    let r=0.57+0.31*note+0.87*z;
    let local=vec2f(r*cos(a),-1.111+0.31*r*sin(a)-0.51*z);
    let p=belfryAxis()+turn(local,belfryTilt());
    return Fold(p,0.51+0.19*sin(a)-0.37*z,1.91*a-1.71*z);
}
fn belfryOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let a=PI*u;
    let r=0.831+0.219*k+0.237*note+scatter;
    return vec2f(cos(a),sin(a))*r+vec2f(0.,-0.11);
}

fn belfryCarving(p:vec2f,t:f32,aa:f32)->f32 {
    let radius=length(p);
    let theta=atan2(p.y,p.x);
    let leaves=cos(8.*theta+0.13)*0.019+0.073;
    let rose=pin(radius-leaves,0.006);
    let crown=pin(radius-0.119,0.003+0.43*aa);
    let core=pin(radius-0.023,0.004);
    let arabesque=pin(p.y-0.051*sin(23.71*p.x),0.004);
    let shine=0.73+0.27*cos(7.*theta+1.13*t);
    return (rose+crown+core+arabesque*smoothstep(0.113,0.173,radius))*shine;
}
fn belfryStone(p:vec2f,t:f32,chime:f32,aa:f32)->vec3f {
    let ink=vec3f(0.007,0.013,0.041);
    let blue=vec3f(0.041,0.153,0.47);
    let dusk=vec3f(0.391,0.091,0.39);
    let gold=vec3f(1.37,0.43,0.013);
    let light=vec3f(1.57,1.29,0.81);
    let stone=weaveCloud(29.7*p);
    let cloud=weaveCloud(vec2f(3.1*p.x-0.071*t,11.71*p.y));
    let haze=0.61+0.39*cloud;
    let dawn=pin(p.y+0.37,0.57);
    var c=ink+mix(blue,dusk,dawn)*haze+gold*sq(dawn*cloud);
    c+=light*pin(length(p-vec2f(0.61,-0.29)),0.113)*(0.53+chime);
    // Three receding rows of gables and glimmers through the arch.
    for(var i=0;i<3;i++) {
        let n=f32(i);
        let count=7.31-1.73*n;
        let lane=p.x*count+0.43*n+0.073*cos(0.13*t)*n;
        let id=seedAt(vec2f(floor(lane),n));
        let peak=-0.79-0.12*n+0.19*id+0.13*p.x;
        let facet=fract(lane)-0.5;
        let roof=p.y-peak+0.21*abs(facet);
        let loft=max((abs(facet+0.23)-0.051)/count,p.y-peak+0.011);
        let pillar=abs(facet)-0.091;
        let spike=max(pillar/count,p.y-peak-0.17*id+1.11*abs(facet));
        let skyline=min(min(roof,loft),spike);
        let block=ink+mix(dusk,blue,id)*sq(0.73-0.31*n)*haze;
        let sash=pin(abs(facet)-0.217,0.071)*pin(p.y-peak+0.147,0.011);
        let lit=gold*sash*id*(0.51+chime);
        c=mix(block+lit,c,smoothstep(-aa,aa,skyline));
    }
    let u=vec2f(p.x,max(0.,p.y+0.13));
    let r=length(u);
    let a=atan2(u.y,u.x);
    let block=select(p.y*5.71+0.741,a*19./PI,p.y> -0.13);
    let joint=pin(fract(block+0.5)-0.5,0.037);
    let pillars=pin(sin(r*31.71),0.19);
    let outer=pin(r-1.061,0.013)+pin(r-1.213,0.007);
    let reveal=pin(r-0.97,0.037);
    let ruin=(blue*0.53+dusk*0.31)*stone*(0.47+0.53*pillars);
    let wall=ink+ruin*(1.-0.91*joint)+gold*reveal*sq(stone)*(0.41+chime);
    let arch=wall+gold*outer*stone*0.31;
    c=mix(c,arch,smoothstep(0.91-aa,0.91+aa,r));
    let bar=abs(p.y-0.687)-0.073;
    let grain=weaveCloud(p*vec2f(4.71,113.));
    let timber=ink+gold*sq(grain)*0.19;
    c=mix(timber,c,smoothstep(-aa,aa,bar));
    return c+light*pin(bar,0.007)*sq(grain)*0.41;
}

@fragment fn belfry(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,199u);
    if q.gain<=0. {return vec4f(0.);}
    let p=turn(q.p-belfryAxis(),-belfryTilt());
    let t=s.orbit.x;
    let aa=fieldPixel();
    let x=abs(p.x);
    let h=-p.y;
    let pan=tanh(q.p.x);
    let ink=vec3f(0.007,0.011,0.031);
    let blue=vec3f(0.041,0.137,0.33);
    let teal=vec3f(0.031,0.37,0.39);
    let bronze=vec3f(0.53,0.151,0.013);
    let gold=vec3f(1.63,0.671,0.093);
    let silver=vec3f(1.69,1.53,1.31);
    let now=belfryClock()/PI-0.11;
    let halfSwing=fract(now);
    let side=select(1.,-1.,fract(0.5*now)>=0.5);
    let bounce=exp(-halfSwing*6.71)*abs(sin(13.*PI*halfSwing));
    let impact=smoothstep(0.,0.033,halfSwing);
    let clang=0.439*impact*exp(-3.71*halfSwing)*(1.-smoothstep(0.37,1.,halfSwing));
    let swing=(1.-2.*smoothstep(0.391,1.,halfSwing))*(1.-0.23*bounce);
    let bob=vec2f(0.,-0.139)+turn(vec2f(0.,-1.037),side*0.41*swing);
    let norm=length(p-bob);
    let kick=front(0u,vec4f(0.63*norm),0.27,0.47,pan);
    let strike=front(2u,vec4f(0.47*abs(p.x-bob.x)),0.23,0.33,pan);
    let chime=front(4u,vec4f(0.67*abs(h-1.11)),0.23,0.27,pan);
    let note=height(127.*satur(h-0.137),0);
    let patina=weaveCloud(17.71*p);
    let brass=weaveCloud(p*vec2f(27.71,131.));
    let castMark=0.33+0.57*brass+0.31*patina;
    var c=belfryStone(q.p,t,0.39*kick+0.23*chime,aa);
    let canopy=max(abs(h)-0.061,x-0.47);
    let spindle=abs(length(p)-0.071)-0.023;
    let riser=abs(length(vec2f(x-0.093,h-0.109))-0.073)-0.023;
    let crown=min(min(canopy,riser),spindle);
    c=mix(ink+bronze*sq(patina),c,smoothstep(-aa,aa,crown));
    c+=gold*pin(crown,0.006)*patina;
    // Turned profile. The sound bow flares at the mouth, and the
    // engraving follows the projected curvature of the waist.
    let waist=smoothstep(0.41,1.13,h);
    let width=0.279+0.031*h+0.259*sq(waist)*waist;
    let rho=p.x/max(width,0.17);
    let face=sqrt(satur(1.-rho*rho));
    let height=h-0.079*face;
    let shoulder=length(vec2f(p.x,max(0.,0.387-h)*1.31))-0.291;
    let outside=max(x-width,select(shoulder,-1.,h>0.381));
    let shell=max(outside,h-1.111);
    let belt=abs(height-0.531)-0.191;
    let rim=pin(belt,0.009)+0.41*pin(belt+0.039,0.003);
    let bevel=pin(height-0.251,0.013)+pin(height-0.911,0.017);
    let carven=belfryCarving(vec2f(0.31*asin(clamp(rho,-1.,1.)),height-0.531),t,aa);
    let carve=carven*(1.-smoothstep(-0.037,0.,belt));
    let ray=pin(rho+0.57-0.13*sin(belfryClock()),0.153);
    let rimLight=pin(rho-0.79,0.113);
    let mirror=ray+rimLight*0.67+0.19*face;
    let rust=mix(bronze,teal,smoothstep(0.41,0.73,patina));
    let bead=pin(rho+0.49-0.13*sin(belfryClock()),0.039);
    let glint=silver*bead*(0.23+0.31*note)*sq(brass);
    let body=ink+glint+(rust*0.67+gold*sq(mirror))*sq(castMark)*(0.39+0.37*note+0.31*kick);
    let finish=gold*(rim+bevel+carve)*(0.21+0.53*mirror+0.39*strike)*castMark;
    c=mix(body+finish,c,smoothstep(-aa,aa,shell));
    let mouth=vec2f(p.x,h-1.111);
    let lip=oval(mouth,vec2f(0.571,0.183));
    let opening=oval(mouth,vec2f(0.501,0.141));
    let shine=silver*pin(rho-0.31,0.13);
    let band=(bronze+gold*mirror+shine)*castMark;
    let under=ink+blue*sq(patina)*pin(opening,0.039)+bronze*pin(norm,0.131);
    c=mix(band,c,smoothstep(-aa,aa,lip));
    c=mix(under,c,smoothstep(-aa,aa,opening));
    c+=gold*pin(lip,0.009)*(0.31+chime+clang)*brass;
    let rod=turn(vec2f(0.,-0.159),side*0.41*swing);
    let arm=taperedStroke(p,vec2f(0.,-0.131),bob+rod,0.027,0.019);
    let peg=taperedStroke(p,bob+0.31*rod,bob+rod,0.013,0.029);
    let clapper=min(peg,max(arm,opening));
    let ball=norm-0.079;
    let dotLight=pin(length(p-bob-vec2f(-0.039,0.021)),0.023);
    let striker=min(clapper,ball);
    let iron=ink+teal*sq(brass)*0.39+gold*dotLight;
    c=mix(iron,c,smoothstep(-aa,aa,striker));
    c+=silver*pin(striker,0.004)*patina*(0.21+strike);
    let ripple=pin(norm-0.59*halfSwing,0.013+0.023*halfSwing);
    c+=gold*(pin(norm,0.139)+0.39*ripple)*clang*(0.71+chime+kick);
    c+=silver*dust(11.31*q.p-vec2f(0.031*t,0.11*t),t)*(0.47+strike);
    return expose(q,c);
}
