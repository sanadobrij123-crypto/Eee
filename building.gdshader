shader_type spatial;
uniform vec3 wall : source_color;
varying vec3 w;
varying vec3 n;
void vertex(){
	w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	n=NORMAL;
}
void fragment(){
	vec2 uv=vec2(abs(n.x)>0.5?w.z:w.x, w.y)/vec2(2.4,3.0);
	vec2 f=fract(uv);
	float win=step(0.2,f.x)*step(f.x,0.8)*step(0.25,f.y)*step(f.y,0.8)*step(abs(n.y),0.5)*step(3.0,w.y);
	float lit=step(0.65,fract(sin(dot(floor(uv),vec2(12.9,78.2)))*43758.5));
	float shop=step(w.y,2.6)*step(0.5,w.y)*step(0.1,f.x)*step(abs(n.y),0.5);
	ALBEDO=mix(wall,vec3(0.05,0.09,0.16),max(win,shop));
	ROUGHNESS=mix(0.9,0.1,max(win,shop));
	METALLIC=win*0.4;
	EMISSION=vec3(1.0,0.75,0.4)*(win*lit*1.2+shop*0.35);
}
