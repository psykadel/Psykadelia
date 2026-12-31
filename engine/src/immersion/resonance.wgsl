// Shared by the room and the mesh pipeline. All coordinates are in the
// recentered OpenXR space, independent of the viewer's current gaze.
struct Resonance {
    section:vec4f, low:vec4f, high:vec4f,
    ages:vec4f, weights:vec4f, sound:vec4f,
}
fn concertColour(field:Resonance, hue:f32)->vec3f {
    return mix(field.low.rgb,field.high.rgb,.5-.5*cos(hue*6.2831853));
}
// Light from the last four drum attacks reaches the sculpture first.
// A broad, bounded crest can light the rim, tunnel and motes at the same
// point in space without brightening the entire field of view at once.
fn concertWave(field:Resonance, p:vec3f)->f32 {
    let path=abs(p.z+4.2)+.23*length(p.xy);
    let delta=(path-field.ages*7.)*.79;
    let falloff=max(vec4f(0.),1.-field.ages*.59);
    return min(1.,dot(field.weights*falloff,1./(1.+delta*delta)));
}
fn concertLight(field:Resonance, p:vec3f)->vec3f {
    let wave=concertWave(field,p);
    let below=clamp(.5-.22*p.y,0.,1.);
    let sound=field.sound;
    let tint=concertColour(field,.24+.24*sin(p.x*.68+p.z*.32+sound.w));
    return tint*(.09+.58*wave+.17*sound.z)
        +field.low.rgb*(.24*below*sound.x)+field.high.rgb*(.21*(1.-below)*sound.y);
}

// Both pipelines share an 8 cm near plane and a 100 m far plane.
fn concertDepth(z:f32)->f32 {
    return (z-.08)*(100./99.92);
}
