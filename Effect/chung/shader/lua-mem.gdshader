shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đám lửa mềm bốc lên: ruột vàng, thân cam, ngọn đỏ tan dần. Lặp được; lui_dan = 1 thì lụi dần.
group_uniforms Hinh;
uniform float nua_rong : hint_range(8.0, 90.0, 1) = 22.0; // Nửa bề rộng
uniform float cao : hint_range(30.0, 220.0, 1) = 88.0; // Chiều cao
uniform float thuon : hint_range(0.1, 1.6, 0.01) = 1.15; // Bề rộng ngọn
uniform float tam_nong : hint_range(0.0, 0.6, 0.01) = 0.1; // Tâm nóng ở độ cao
uniform float co_hat : hint_range(3.0, 30.0, 0.5) = 9.0; // Cỡ lưỡi lửa
uniform float lui_dan : hint_range(0.0, 1.0, 1) = 0.0; // Lụi dần

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.86, 0.14, 0.02); // Màu ngọn
uniform vec3 giua : source_color = vec3(1.0, 0.30, 0.04); // Màu thân
uniform vec3 sang : source_color = vec3(1.0, 0.93, 0.46); // Màu ruột
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

float ngon(vec2 p,float w,float c,float th,float y0,float s){   // độ nóng của ngọn lửa, gốc ở p = 0, cháy lên trên
	float y=-p.y/c,x=p.x;vec2 q=vec2(x/s,p.y/(s*1.7));float n=mix(may(q+vec2(0.0,t*5.0)+hat_giong),may(q+vec2(0.0,(t-1.0)*5.0)+hat_giong),t),n2=mix(may(q*2.3+vec2(9.0,t*9.0)),may(q*2.3+vec2(9.0,(t-1.0)*9.0)),t);
	float rong=w*mix(1.0,th,clamp(y,0.0,1.0)),e=(x+(n-0.5)*w*0.7*clamp(y+0.2,0.0,1.0))/rong,doc=y>y0?(y-y0)*1.25:(y0-y)*0.9;
	return (1.28-doc-e*e*0.85+(n-0.5)*1.15+(n2-0.5)*0.75)*smoothstep(-0.16,0.10,y+(n2-0.5)*0.30);
}

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,cao*0.5);float s=mix(1.0,1.0-0.62*t,lui_dan),h=ngon(p,nua_rong*mix(1.0,s,0.5),cao*s,thuon,tam_nong,co_hat)-lui_dan*0.45*t*t;
	float a=smoothstep(0.04,0.62,h)*(1.0-smoothstep(0.90,1.12,-p.y/cao))*(1.0-smoothstep(nua_rong*1.2,nua_rong*1.7,abs(p.x)));vec4 o=vec4(mix(mix(toi,giua,smoothstep(0.28,0.78,h)),sang,smoothstep(0.88,1.42,h)),0.86)*a*0.92;
	COLOR=cuoi(net_chung(o*mix(1.0,1.0-smoothstep(0.72,1.0,t),lui_dan),1.0,1.0,1.0))*COLOR.a;
}
