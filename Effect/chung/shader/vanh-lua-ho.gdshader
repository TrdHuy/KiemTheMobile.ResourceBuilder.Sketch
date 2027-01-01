shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vành lửa hở phía sau: nửa trước dày rực, mép ngoài tua rua, hai bên lửa quất ngược lên, vòng gợn lan dần. Lặp được.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 90.0, 1) = 50.0; // Bán kính vành
uniform float det : hint_range(0.35, 1.0, 0.01) = 0.74; // Độ dẹt
uniform float lua_quat : hint_range(0.0, 2.0, 0.01) = 1.0; // Lửa quất lên
uniform float cao_lua : hint_range(20.0, 120.0, 1) = 60.0; // Lửa cao
uniform float tua_rua : hint_range(0.0, 2.0, 0.01) = 1.0; // Mép tua rua
uniform float vong_lan : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng gợn lan

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.55, 0.20, 0.08); // Màu đậm
uniform vec3 giua : source_color = vec3(0.96, 0.84, 0.10); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 0.46); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

float vong_r(vec2 a,float k){return mix(may(a*6.0+vec2(k*2.0,3.0)),may(a*6.0+vec2((k-1.0)*2.0,3.0)),k);}
void fragment(){
	vec2 p=diem(UV)-vec2(0.0,4.0),d=p/vec2(1.0,det);float r=length(d),a=atan(d.y,d.x);vec2 hv=d/max(r,0.01);float n=vong_r(hv*1.6,t),n2=mix(may(d/4.0-hv*t*2.0),may(d/4.0-hv*(t-1.0)*2.0),t),mo=smoothstep(-0.86,-0.25,hv.y);vec4 o=vec4(0.0);
	// vòng gợn lan ra ngoài rồi tan
	float Rl=ban_kinh*(1.0+0.62*t),e=(r-Rl)/(7.0+5.0*t);o=vec4(mix(toi,giua,0.75),0.6)*exp(-e*e)*(0.45+0.8*n2)*sin(t*3.1416)*mo*0.72*vong_lan;
	// mép tua rua
	float x=(r-ban_kinh)/(ban_kinh*0.62),tu=smoothstep(0.0,0.12,x)*(1.0-smoothstep(0.25,1.0,x+(0.5-n)*0.9)),mg=1.0-smoothstep(0.05,0.17,abs(n2-0.5));o=cong(o,vec4(mix(giua,sang,0.25),0.72)*tu*mg*mo*0.95*tua_rua);
	// lửa quất lên ở hai bên
	float ax=abs(p.x)/ban_kinh,yy=(-p.y+ban_kinh*det*sqrt(max(1.0-ax*ax*0.72,0.0))*-0.35)/cao_lua,nx=p.x-sign(p.x)*yy*16.0,s=mix(may(vec2(nx/4.2,p.y/30.0+t*4.0)),may(vec2(nx/4.2,p.y/30.0+(t-1.0)*4.0)),t),fl=smoothstep(0.28,0.55,ax)*(1.0-smoothstep(1.05,1.36,ax-yy*0.30))*smoothstep(-0.45,0.05,yy)*(1.0-smoothstep(0.35,1.0,yy+(0.5-s)*1.1))*smoothstep(0.36,0.62,s);
	o=tren(vec4(mix(toi,mix(giua,sang,0.3),smoothstep(0.42,0.66,s)),0.80)*fl*0.88*lua_quat,o);
	// vành chính
	float w=mix(4.0,11.0,smoothstep(-0.5,0.9,hv.y)),v=exp(-pow((r-ban_kinh+(n2-0.5)*7.0)/w,2.0))*mo;o=tren(vec4(mix(mix(toi,giua,smoothstep(0.1,0.45,v)),sang,smoothstep(0.55,1.0,v*(0.7+0.6*n2))),0.92)*smoothstep(0.05,0.62,v)*0.94,o);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
