// Across the air shaft. A slow move past a wall of tiny performances.
// A lamp in each room follows its own register, while the exterior
// fire escape takes the rhythm in a single diagonal from floor to floor.
fn tenementView()->vec2f {
    let u=0.19*s.orbit.x+2.31*edition(200.);
    return vec2f(0.71*cos(u),0.31*sin(1.37*u));
}
fn tenementFold(x:f32,z:f32,note:f32)->Fold {
    let u=1.91*x;
    let height=0.29-0.81*abs(fract(u*0.77+0.5)-0.5);
    let v=vec2f(u,height-0.39+0.41*note-0.71*z);
    return Fold(v-0.17*tenementView(),0.51-0.31*z,5.17*x+2.31*z);
}
fn tenementOrbit(u:f32,k:f32,note:f32,scatter:f32)->vec2f {
    let x=(u-0.5)*3.37;
    let y=0.67+0.071*cos(x*7.31)+0.21*k+0.31*note+scatter;
    return vec2f(x,y)-0.17*tenementView();
}
fn tenementFigure(p:vec2f,t:f32,id:f32)->f32 {
    let reading=id>0.79;
    let stance=0.57*sin(0.61*t+TAU*id);
    let x=p.x*select(1.,-1.,fract(id*11.37)>0.5);
    let v=vec2f(x,p.y)-select(vec2f(0.29*stance,-0.039),vec2f(-0.121,-0.079),reading);
    let lift=sin(1.37*t+31.*id);
    let neck=vec2f(0.039*lift+0.037,0.039);
    let shoulder=neck-vec2f(0.,0.093);
    let hand=select(vec2f(0.161,0.131*lift-0.103),vec2f(0.213,-0.131+0.031*lift),reading);
    let elbow=vec2f(0.131,-0.173+0.053*lift);
    let face=v-neck;
    let head=oval(face,vec2f(0.061,0.083));
    let nose=taperedStroke(face,vec2f(0.039,0.013),vec2f(0.081,-0.017),0.019,0.003);
    let bun=length(face-vec2f(-0.053,0.053))-0.041*step(0.71,id);
    let body=taperedStroke(v,vec2f(0.,-0.37),shoulder,0.117,0.067);
    let arm=taperedStroke(v,shoulder,elbow,0.041,0.019);
    let wrist=taperedStroke(v,elbow,hand,0.027,0.013);
    let page=turn(v-hand-vec2f(0.,0.029),0.37+0.073*lift);
    let book=max(abs(page.x)-0.071,abs(page.y)-0.049);
    let reader=min(min(body,min(arm,wrist)),min(bun,min(nose,head)));
    return select(reader,min(reader,book),reading);
}

fn tenementWindow(p:vec2f,id:f32,t:f32,lit:vec3f,aa:f32)->vec3f {
    let ink=vec3f(0.003,0.009,0.021);
    let x=abs(p.x);
    let curtain=sin(51.31*x+0.37*sin(3.71*p.y+t+id*37.));
    let fabric=0.31+0.19*curtain;
    let gust=0.017*cos(1.13*t+17.*id-7.31*p.y);
    let drape=x-0.213-gust+0.057*p.y;
    let shade=(1.-smoothstep(0.21,0.57,id))*(0.31+0.21*cos(0.47*t+7.31*id));
    let blind=p.y-0.31+shade;
    let fan=0.53+0.47*sin(p.y*91.);
    let lamp=vec2f(0.139*cos(71.*id)+0.031*cos(0.91*t+13.*id),0.171+0.067*sin(id*53.));
    let wire=max(abs(p.x-lamp.x)-0.003,lamp.y-p.y);
    let bulb=length(p-lamp);
    let hood=max(abs(p.x-lamp.x)-0.093+0.53*(p.y-lamp.y),abs(p.y-lamp.y)-0.043);
    let lean=0.061*sin(t+21.*id);
    let shelf=max(abs(p.x+0.091)-0.179,abs(p.y+0.251)-0.013);
    let pot=max(abs(p.x+0.113)-0.057,abs(p.y+0.189)-0.063);
    let plant=vec2f(p.x+0.113,p.y+0.13);
    let stem=taperedStroke(plant,vec2f(0.),vec2f(lean,0.219),0.009,0.003);
    let leaf=oval(turn(plant-vec2f(lean*0.71+0.039,0.171),0.71),vec2f(0.081,0.027));
    let other=oval(turn(plant-vec2f(lean*0.39-0.047,0.097),-0.71),vec2f(0.083,0.031));
    let garden=min(min(shelf,pot),min(stem,min(leaf,other)));
    let globe=bulb-0.057;
    var silhouette=min(wire,select(hood,globe,fract(id*9.37)>0.57));
    if id>0.63 {
        silhouette=min(silhouette,tenementFigure(p,t,id));
    }else if id>0.37 {
        silhouette=min(silhouette,garden);
    }
    let room=lit*(0.41+0.71*pin(bulb,0.31)+0.23*pin(p.y+0.31,0.21));
    var c=mix(ink,room,smoothstep(-aa,aa,silhouette));
    c+=lit*pin(length(p-lamp+vec2f(0.,0.043)),0.033);
    c=mix(c,lit*0.21*fan,smoothstep(-aa,aa,blind));
    c=mix(c,lit*fabric,smoothstep(-aa,aa,drape));
    let sash=min(abs(p.x)-0.013,abs(p.y-0.039)-0.017);
    return mix(ink,c,smoothstep(-aa,aa,sash));
}

@fragment fn tenement(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,195u);
    if q.gain<=0. {return vec4f(0.);}
    let t=s.orbit.x;
    let aa=fieldPixel()*1.79;
    let p=q.p+tenementView();
    let uv=vec2f(p.x*(1.79+0.11*p.y),1.57*p.y+0.053*p.x);
    let wall=uv+vec2f(0.5);
    let index=floor(wall);
    let v=fract(wall)-0.5;
    let id=seedAt(index+edition(200.)*31.);
    let ink=vec3f(0.003,0.007,0.019);
    let navy=vec3f(0.013,0.057,0.19);
    let blue=vec3f(0.017,0.53,0.97);
    let rose=vec3f(0.89,0.057,0.091);
    let brick=vec3f(0.27,0.057,0.011);
    let gold=vec3f(1.71,0.83,0.19);
    let pan=tanh(q.p.x);
    let heat=front(0u,vec4f(0.39*abs(q.p.y)),0.29,0.47,pan);
    let hit=front(2u,vec4f(0.39*abs(q.p.x)),0.23,0.31,pan);
    let shine=front(4u,vec4f(0.41*abs(v.y)),0.29,0.23,pan);
    let rowTone=pitchLight(31.+index.x+3.*index.y);
    let note=height(127.*id,0);
    let glow=0.53+0.71*note+0.41*rowTone+0.31*heat+0.53*shine;
    let light=0.5+0.47*sin(0.39*t+71.*id);
    let pigment=mix(blue,mix(rose,gold,light),smoothstep(0.31,0.53,id));
    let lit=pigment*glow*smoothstep(0.079,0.31,id);
    let grain=weaveCloud(49.71*uv);
    let block=vec2f(6.71*uv.x+0.5*floor(13.31*uv.y),13.31*uv.y);
    let joint=abs(fract(block)-0.5);
    let stone=pin(0.5-max(joint.x,joint.y),0.071);
    let lamps=pin(v.y+0.37,0.093)*pin(v.x,0.29);
    let arch=max(abs(v.x)-0.269,abs(v.y)-0.331);
    let brickwork=mix(brick,navy,0.47+0.41*sin(1.73*uv.x+0.31*t));
    var c=ink+brickwork*sq(grain)*(1.-0.61*stone);
    c+=lit*(0.41*lamps+0.29*pin(arch,0.057))*grain;
    if arch<aa {
        c=mix(tenementWindow(v,id,t,lit,aa),c,smoothstep(-aa,aa,arch));
    }
    let cornice=max(abs(v.x)-0.321,abs(v.y-0.393)-0.029);
    let sill=max(abs(v.x)-0.33,abs(v.y+0.367)-0.017);
    let trim=min(cornice,sill);
    c=mix(ink,c,smoothstep(-aa,aa,trim))+blue*pin(trim,0.005)*sq(grain)*0.41;
    // A zigzag stair spans the two middle windows on each storey.
    let axis=uv.x-0.5;
    let width=abs(axis)-0.97;
    let rise=fract(uv.y+0.391);
    let side=select(1.,-1.,fract((uv.y+0.391)*0.5)>0.5);
    let across=axis*side+0.57;
    let run=rise-0.83*across;
    let posts=max(abs(fract(axis*13.11)-0.5)*0.071-0.004,rise-0.29);
    let stair=max(abs(run)-0.043,0.053-pin(fract(rise*19.)-0.5,0.17));
    let rail=min(abs(run-0.251)-0.009,abs(run)-0.017);
    let floorLine=min(abs(rise-0.29)-0.011,abs(rise-0.031)-0.021);
    let grate=max(min(min(posts,stair),min(rail,floorLine)),width);
    c=mix(ink,c,smoothstep(-aa,aa,grate));
    let edge=min(grate,max(width,min(abs(rise-0.051),abs(run-0.023))));
    c+=blue*pin(edge,0.005+aa*0.43)*(0.21+grain)*(0.41+0.67*hit);
    c+=gold*pin(grate-0.011,0.005)*pin(rise-0.29,0.061)*lit;
    c+=gold*dust(p*17.+vec2f(0.31*t,-0.131*t),t)*0.27;
    return expose(q,c);
}
