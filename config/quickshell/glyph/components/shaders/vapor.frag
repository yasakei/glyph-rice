#version 440
// Vapourglass: independently implemented flowing wallpaper material, inspired by
// the Vapor Glass pipeline in https://github.com/aunetx/blur-my-shell.
layout(location=0) in vec2 qt_TexCoord0;
layout(location=0) out vec4 fragColor;
layout(std140,binding=0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    vec2 viewport;
    vec2 offset;
    float scaleFactor;
    float cornerRadius;
    float hasImage;
    vec2 crop;
    float phase;
    float lightMode;
};
layout(binding=1) uniform sampler2D source;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 p) {
    vec2 i=floor(p), f=fract(p); f=f*f*(3.-2.*f);
    return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
float mist(vec2 p) {
    float v=0.; float a=.55;
    for(int i=0;i<3;i++) { v+=noise(p)*a; p=p*2.03+vec2(19.7,8.3); a*=.5; }
    return v;
}
vec3 sampleBackdrop(vec2 uv) {
    if(hasImage<.5) {
        vec3 a=mix(vec3(.25,.16,.42),vec3(.11,.37,.47),smoothstep(0.,1.,uv.x));
        return mix(a,vec3(.41,.28,.43),smoothstep(.2,1.,uv.y));
    }
    return texture(source,clamp((uv-.5)*crop+.5,vec2(.001),vec2(.999))).rgb;
}
void main() {
    vec2 p=qt_TexCoord0*size;
    float r=min(cornerRadius,min(size.x,size.y)*.5);
    vec2 q=abs(p-size*.5)-(size*.5-vec2(r));
    float edge=length(max(q,vec2(0)))+min(max(q.x,q.y),0.)-r;
    float mask=1.-smoothstep(-1.,0.,edge);
    vec2 world=(offset+p*scaleFactor)/max(viewport,vec2(1));
    vec2 drift=vec2(cos(phase),sin(phase));
    vec2 flow=vec2(mist(world*8.+drift),mist(world*8.+vec2(31.3,17.1)-drift))-.5;
    vec2 ripple=vec2(sin(world.y*24.+flow.y*7.+phase),cos(world.x*22.+flow.x*7.-phase));
    vec2 uv=world+(flow*19.+ripple*5.)/max(viewport,vec2(1));
    vec2 d=vec2(4.2)/max(viewport,vec2(1));
    vec3 c=sampleBackdrop(uv)*.28;
    c+=(sampleBackdrop(uv+d)+sampleBackdrop(uv-d)+sampleBackdrop(uv+vec2(d.x,-d.y))+sampleBackdrop(uv+vec2(-d.x,d.y)))*.12;
    c+=(sampleBackdrop(uv+vec2(d.x,0))+sampleBackdrop(uv-vec2(d.x,0))+sampleBackdrop(uv+vec2(0,d.y))+sampleBackdrop(uv-vec2(0,d.y)))*.06;
    // Light dispersion and grain; preserve the wallpaper's actual colors.
    c.r=mix(c.r,sampleBackdrop(uv+vec2(d.x,0)).r,.22);
    c.b=mix(c.b,sampleBackdrop(uv-vec2(d.x,0)).b,.22);
    float l=dot(c,vec3(.2126,.7152,.0722));
    c=mix(vec3(l),c,1.10);
    c*=mix(.76,1.05,lightMode);
    c=mix(c,vec3(.86,.93,1.),.035);
    c+=(hash(floor(p*scaleFactor))-.5)*.045;
    // Soft light scattering and a directional reflection at the rounded edge.
    vec2 normal=normalize(max(q,vec2(.001)))*sign(p-size*.5);
    float facing=max(0.,dot(normal,normalize(vec2(-.6,-1.))));
    c+=exp(-abs(edge)/7.)*(.012+.022*facing);
    c+=pow(1.-qt_TexCoord0.y,3.)*.024;
    // A fine rim, with no raised plastic bevel or heavy colored tint.
    c+=exp(-abs(edge+.7)/.75)*(.04+.11*facing);
    float a=mask*.91;
    fragColor=vec4(clamp(c,0.,1.)*a,a)*qt_Opacity;
}
