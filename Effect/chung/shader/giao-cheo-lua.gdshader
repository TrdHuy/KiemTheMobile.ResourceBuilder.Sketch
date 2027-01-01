shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Hai ngọn giáo vàng bắt chéo, lưỡi cam chĩa lên, lửa vàng bùng quanh, lửa đỏ cháy ở chỗ giao nhau; ánh thép chạy lên lóe ở mũi. Lặp được.
group_uniforms Hinh;
uniform float nua_rong : hint_range(6.0, 50.0, 0.5) = 14.0; // Nửa rộng dấu chéo
uniform float nua_cao : hint_range(6.0, 60.0, 0.5) = 18.0; // Nửa cao dấu chéo
uniform float day_luoi : hint_range(1.0, 12.0, 0.1) = 3.5; // Lưỡi giáo rộng
uniform float giao : hint_range(0.0, 2.0, 0.01) = 1.0; // Giáo
uniform float lua_vang : hint_range(0.0, 2.0, 0.01) = 1.0; // Lửa vàng
uniform float lua_do : hint_range(0.0, 2.0, 0.01) = 1.0; // Lửa đỏ
uniform float anh_thep : hint_range(0.0, 2.0, 0.01) = 1.0; // Ánh thép

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.66, 0.24, 0.01); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.72, 0.08); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.98, 0.70); // Màu sáng
uniform vec3 mau_do : source_color = vec3(0.98, 0.20, 0.02); // Màu lửa đỏ
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

float lap_(vec2 q){return mix(may(q+vec2(0.0,t*2.6)),may(q+vec2(0.0,(t-1.0)*2.6)),t);}
// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV);float K=nua_cao/18.0,n=lap_(p/(5.0*K)),n2=lap_(p/(2.6*K)+9.0),r=length(p/vec2(1.0,1.05))/(nua_cao*1.34);vec4 o=vec4(0.0);
	o=vec4(mix(toi,giua,0.85),0.72)*pow(1.0-smoothstep(0.10,1.0,r+(0.5-n)*0.36),1.25)*0.80*lua_vang;o=tren(vec4(mix(giua,vec3(1.0,0.90,0.16),n),0.92)*(1.0-smoothstep(0.30,0.72,r+(0.5-n)*0.85))*(0.5+0.6*n2)*0.86*lua_vang,o);
	float gl=0.0;for(float i=-1.0;i<2.0;i+=2.0){vec2 a=vec2(-i*nua_rong,nua_cao),b=vec2(i*nua_rong,-nua_cao),u=normalize(b-a);float L=length(b-a),s=dot(p-a,u)/L,y=dot(p-a,vec2(-u.y,u.x))*i;
		// cán thuôn, lưỡi hình lá hai mặt sáng tối
		float w=s<0.60?day_luoi*0.42:day_luoi*(s<0.68?mix(0.42,1.0,(s-0.60)/0.08):pow(max(1.0-(s-0.68)/0.32,0.0),0.85)),e=(1.0-smoothstep(w-0.35,w+0.35,abs(y)))*smoothstep(0.0,0.10,s)*step(s,1.0),luoi=smoothstep(0.60,0.64,s);
		vec3 m=mix(mix(toi*1.3,giua,clamp(0.62-0.5*y/max(w,0.2),0.0,1.0)),mix(vec3(0.86,0.44,0.02),vec3(1.0,0.66,0.06),step(y,0.0)),luoi);m=mix(m,sang,luoi*smoothstep(w-1.0,w-0.2,abs(y))*0.62);o=tren(vec4(toi*0.7,0.7)*(1.0-smoothstep(w,w+1.3,abs(y)))*smoothstep(0.0,0.10,s)*step(s,1.0)*0.55*giao,o);o=tren(vec4(m,0.98)*e*giao,o);
		float k=t*1.5-0.15,h=exp(-pow((s-min(k,1.0))/0.075,2.0))*e*luoi;o=cong(o,vec4(sang,0.95)*h*smoothstep(0.0,0.2,t)*(1.0-smoothstep(0.80,1.0,t))*anh_thep);gl+=sao4(p-b,0.7*K,3.4*K)*exp(-pow((t-0.76)/0.12,2.0));gl+=0.8*exp(-dot(p-b,p-b)/(1.6*K*K))*exp(-pow((t-0.76)/0.14,2.0));}
	// lửa đỏ ôm hai cán ngay dưới chỗ giao
	vec2 q=vec2(abs(p.x)-max(p.y,0.0)*nua_rong/nua_cao,p.y-nua_cao*0.26);float fr=1.0-smoothstep(0.30,1.0,length(q/vec2(nua_rong*0.46,nua_cao*0.40))+(0.5-n2)*0.75);o=tren(vec4(mix(mau_do,vec3(1.0,0.42,0.03),smoothstep(0.48,0.72,n)),0.94)*fr*0.92*lua_do,o);
	o=cong(o,vec4(1.0,1.0,0.90,0.95)*min(gl,1.0)*anh_thep);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
