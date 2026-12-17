shader_type spatial;
void vertex(){
	vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	float a=w.x*0.25+TIME*1.3, b=w.z*0.35+TIME;
	VERTEX.y+=(sin(a)+cos(b))*0.15;
	NORMAL=normalize(vec3(-cos(a)*0.12,1.0,sin(b)*0.14));
}
void fragment(){
	float f=pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.0);
	ALBEDO=mix(vec3(0.02,0.18,0.28),vec3(0.35,0.65,0.8),f);
	ROUGHNESS=0.08;
	METALLIC=0.3;
}
