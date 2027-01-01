shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Mặt đất nứt nóng rực, lửa phụt lên giữa, hai vòng sáng mảnh dâng quanh ngọn lửa.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 140.0, 1) = 98.0; // Mặt đất rộng
uniform float dat_nut : hint_range(0.0, 2.0, 0.01) = 1.0; // Mặt đất nứt
uniform float cao : hint_range(40.0, 220.0, 1) = 150.0; // Lửa cao
uniform float rong_lua : hint_range(10.0, 90.0, 1) = 38.0; // Lửa rộng
uniform float vong_dang : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng dâng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.88, 0.08, 0.08); // Màu lửa đậm
uniform vec3 giua : source_color = vec3(1.0, 0.36, 0.34); // Màu lửa
uniform vec3 sang : source_color = vec3(1.0, 0.95, 0.86); // Màu sáng
uniform vec3 mau_dat : source_color = vec3(0.92, 0.68, 0.54); // Màu mặt đất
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

vec2 nut(vec2 p){vec2 i=floor(p),f=p-i;float a=9.0,b=9.0;for(float y=-1.0;y<2.0;y+=1.0)for(float x=-1.0;x<2.0;x+=1.0){vec2 g=vec2(x,y),z=vec2(o_bam(i+g),o_bam(i+g+71.0));float d=length(g+z*0.86-f);if(d<a){b=a;a=d;}else b=min(b,d);}return vec2(b-a,a);}
void fragment(){
	vec2 p=diem(UV)-vec2(0.0,68.0),d=p/vec2(1.0,0.56);float hien=smoothstep(0.03,0.22,t),tat=1.0-smoothstep(0.70,0.99,t),r=length(d),R=ban_kinh*(0.55+0.45*ra(t/0.32)),n=may(d/9.0),n2=may(d/3.0+30.0);
	float x=r/R+(0.5-n)*0.34,m=1.0-smoothstep(0.86,0.98,x);vec2 v=nut(d/19.0+(n-0.5)*0.5);float k=1.0-smoothstep(0.03,0.16,v.x+0.10*(n2-0.5));
	vec3 c=mix(mau_dat*(0.55+0.75*n2),mix(toi,sang,0.45),exp(-pow((r/R-0.30)/0.24,2.0))*0.55);c=mix(c,vec3(0.16,0.10,0.10),k*0.85);vec4 o=vec4(c,1.0)*m*0.80*hien*tat*dat_nut;
	o=cong(o,vec4(toi,0.5)*exp(-pow((x-0.92)/0.10,2.0))*0.62*hien*tat*dat_nut);
	float vo=0.0;for(float i=0.0;i<2.0;i+=1.0){float s=clamp(t*1.5-0.22-i*0.28,0.0,1.0);vec2 q=(p+vec2(0.0,6.0+58.0*s))/vec2(1.0,0.56);float e=(length(q)-ban_kinh*(0.52+0.05*i))/1.3;vo+=exp(-e*e)*(0.25+0.75*smoothstep(-0.3,0.9,sin(atan(q.y,q.x)+i*2.4+t*5.0)))*smoothstep(0.0,0.15,s)*(1.0-smoothstep(0.7,1.0,s));}
	float g=smoothstep(0.06,0.30,t),h=ngon(p-vec2(0.0,6.0),rong_lua,cao*g,0.55,0.14,10.0)-smoothstep(0.62,1.0,t)*0.5,a=smoothstep(0.10,0.52,h)*tat*hien*(1.0-smoothstep(rong_lua*1.2,rong_lua*1.7,abs(p.x)));
	o=tren(vec4(mix(mix(toi,giua,smoothstep(0.25,0.60,h)),sang,smoothstep(0.56,1.0,h)),0.90)*a*0.92,o);o=cong(o,vec4(mix(giua,sang,0.6),0.7)*min(vo,1.0)*0.85*vong_dang*tat);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
