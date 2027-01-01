shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đầu lâu cháy: các cụm lửa xanh bốc từ sau sọ lên, tách thành mảng nhỏ rồi tan. Lặp được.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float cao_vat : hint_range(14.0, 50.0, 1) = 23.0; // Đầu lâu cao
uniform float do_ro : hint_range(0.0, 1.0, 0.01) = 0.96; // Độ rõ của đầu lâu
uniform float lua_cao : hint_range(10.0, 80.0, 1) = 40.0; // Lửa bốc cao
uniform float lua_day : hint_range(0.0, 2.0, 0.01) = 1.0; // Lửa dày
uniform float hao_quang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hào quang
uniform float dap_denh : hint_range(0.0, 4.0, 0.1) = 1.0; // Dập dềnh

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.16, 0.42, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(0.58, 0.88, 0.05); // Màu chính
uniform vec3 sang : source_color = vec3(0.92, 1.0, 0.42); // Màu sáng
uniform vec3 mau_lua : source_color = vec3(0.10, 0.72, 0.12); // Màu lửa
group_uniforms;

float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.60+min_hat(p*2.1+17.0)*0.40;}
// khối sáng và độ phủ của vật cao co_ điểm ảnh, lấy bốn mẫu cho mịn
vec2 lay_vat(vec2 q,float co_){vec2 r=vec2(0.0);float tl=float(textureSize(vat,0).y)/co_;vec2 ts=vec2(textureSize(vat,0));
	for(int i=0;i<9;i++){vec2 w=((q+(vec2(float(i%3),float(i/3))-1.0)*0.22)*tl)/ts+0.5;if(w.x>0.0&&w.x<1.0&&w.y>0.0&&w.y<1.0){vec4 k=texture(vat,w);float a=smoothstep(-0.5,0.5,(k.g-0.5)*48.0/tl);r+=vec2(k.r*a,a)/9.0;}}
	return vec2(r.x/max(r.y,0.01),r.y);}
void fragment(){
	vec2 p=diem(UV)-vec2(0.0,sin(t*PI2)*dap_denh);float H=cao_vat;vec4 o=vec4(0.0);float r=length(p/vec2(0.85,1.0));
	o=vec4(mix(mau_lua,giua,0.45),0.55)*exp(-pow(r/(H*0.62),2.0))*0.75*hao_quang;
	// lửa: từng cụm sinh ra quanh sọ, trôi lên, nhỏ dần
	float e=0.0;for(float i=0.0;i<22.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong),z2=bam(i*5.3+9.0);float k=fract(t+z.x),x=(z.y-0.5)*H*mix(0.95,1.35,k)+sin(k*5.0+z2.x*6.28)*2.4,y=H*(0.34-0.62*z2.y)-k*lua_cao*(0.45+0.55*z2.x);vec2 w=p-vec2(x,y);w=xoay((z2.y-0.5)*1.6)*w;float s=H*(0.085+0.075*z2.x)*(1.0-0.45*k);e+=exp(-dot(w*vec2(1.25,0.72),w*vec2(1.25,0.72))/(s*s))*smoothstep(0.0,0.15,k)*(1.0-smoothstep(0.55,1.0,k));}
	e*=0.25+1.5*min_hat(p/2.4+vec2(0.0,floor(t*10.0)*1.7));float a=smoothstep(0.22,0.75,e)*lua_day;o=cong(o,vec4(mix(mau_lua,giua,smoothstep(0.8,1.8,e)*0.45),0.80)*min(a,1.0)*0.74);
	vec2 m=lay_vat(p,H);vec3 c=mix(mix(toi,giua,smoothstep(0.08,0.46,m.x)),sang,smoothstep(0.52,0.95,m.x));
	o=tren(net_chung(vec4(c,0.97)*m.y*do_ro,1.0,1.0,1.0),o); // nét toon và viền chỉ ăn vào đầu lâu
	// vài lưỡi lửa liếm trước sọ
	o=cong(o,vec4(mau_lua,0.5)*min(a,1.0)*0.28*m.y);COLOR=cuoi(o)*COLOR.a;
}
