#version 440
layout(location=0) in vec2 qt_TexCoord0;
layout(location=0) out vec4 fragColor;
layout(std140,binding=0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    float cornerRadius;
    float lightMode;
};
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
void main() {
    vec2 p=qt_TexCoord0*size;
    float radius=min(cornerRadius,min(size.x,size.y)*.5);
    vec2 q=abs(p-size*.5)-(size*.5-vec2(radius));
    float edge=length(max(q,vec2(0)))+min(max(q.x,q.y),0.)-radius;
    float mask=1.-smoothstep(-1.,0.,edge);
    vec2 normal=normalize(max(q,vec2(.001)))*sign(p-size*.5);
    float facing=max(0.,dot(normal,normalize(vec2(-.6,-1.))));
    float grain=hash(floor(p));
    float rim=exp(-abs(edge+.7)/.75)*(.025+.12*facing);
    float sheen=pow(1.-qt_TexCoord0.y,3.)*.025;
    float a=(.022+rim+sheen)*mask;
    vec3 c=mix(vec3(.04,.06,.09),vec3(.94,.97,1.),step(.5,grain));
    c=mix(c,vec3(1.),clamp(rim*5.+sheen*4.,0.,1.));
    fragColor=vec4(c*a,a)*qt_Opacity;
}
