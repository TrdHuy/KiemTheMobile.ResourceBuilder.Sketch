shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vành sáng mềm: chớp trắng nhiều tia, hai vành khí gợn nan lồng nhau nở ra, sao bốn cánh lấp lánh quanh.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 110.0, 1) = 58.0; // Bán kính cuối
uniform float vanh : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành khí
uniform float so_nan : hint_range(6.0, 48.0, 1) = 26.0; // Số nan
uniform float chop : hint_range(0.0, 2.0, 0.01) = 1.0; // Chớp trắng
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao bốn cánh

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.02, 0.45, 0.04); // Màu đậm
uniform vec3 giua : source_color = vec3(0.10, 0.84, 0.14); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 0.94); // Màu sáng
group_uniforms;

vec4 ve_vanh(vec2 p,float R,float dam_){float r=length(p)/max(R,1.0),a=atan(p.y,p.x),n=0.5+0.5*cos(a*so_nan+sin(a*3.0)*1.3),n2=0.5+0.5*cos(a*so_nan*0.5+1.0+sin(a*2.0));
	float x=exp(-pow((r-0.56)/0.085,2.0))*(0.55+0.45*n),y=smoothstep(0.52,0.70,r)*(1.0-smoothstep(0.80,1.04,r))*(0.34+0.30*n2);return vec4(mix(mix(toi,giua,0.55+0.45*x),mix(giua,sang,0.25),x*x*0.7),0.68)*min((x*0.92+y)*dam_,1.0);}
float sao4(vec2 q,float co){return dom(q,0.9*co)+0.75*exp(-abs(q.x)*2.0-abs(q.y)*0.34/co)+0.75*exp(-abs(q.y)*2.0-abs(q.x)*0.34/co);}
float bung(vec2 q,float R,float k){float a=atan(q.y,q.x)+k,s=clamp(texture(nhieu,vec2(a*1.11408,0.31)).r*texture(nhieu,vec2(a*1.75070,0.67)).r*2.4,0.0,1.0);float r=length(q);return min(exp(-r/(R*(0.16+0.85*s*s)))*1.9,1.0)*(1.0-smoothstep(R*0.9,R*1.7,r));}
void fragment(){
	vec2 p=diem(UV),b1=vec2(1.0,10.0),b2=vec2(-9.0,-8.0);float tat=1.0-smoothstep(0.66,0.98,t);vec4 o=vec4(0.0);
	float s1=clamp((t-0.08)/0.60,0.0,1.0),s2=clamp((t-0.34)/0.50,0.0,1.0);
	o=ve_vanh(p-b1*(1.0-s1),ban_kinh*(0.42+0.58*ra(s1)),vanh*smoothstep(0.0,0.12,s1)*tat);
	vec4 v=ve_vanh(p-b2*(1.0-s2)*0.8,ban_kinh*(0.34+0.54*ra(s2)),vanh*0.75*smoothstep(0.0,0.14,s2)*(1.0-smoothstep(0.45,0.85,s2)));o=cong(o,v);
	float c=bung(p,20.0,0.0)*(1.0-smoothstep(0.08,0.17,t))*smoothstep(0.0,0.03,t)+bung(p-b1,17.0,1.3)*smoothstep(0.13,0.18,t)*(1.0-smoothstep(0.28,0.36,t))+bung(p-b2,17.0,2.7)*smoothstep(0.34,0.39,t)*(1.0-smoothstep(0.46,0.54,t))+bung(p,20.0,4.1)*smoothstep(0.50,0.55,t)*(1.0-smoothstep(0.62,0.70,t));
	c=min(c*chop,1.0);o=cong(o,vec4(sang,0.95)*c);
	float w=0.0;for(float i=0.0;i<15.0;i+=1.0){vec2 z=bam(i*3.7+hat_giong),z2=bam(i*5.9+4.0);float g=z.x*PI2,s0=0.16+0.40*z2.x;w+=sao4(p-vec2(cos(g),sin(g))*ban_kinh*(0.45+0.70*sqrt(z.y))*(0.6+0.4*ra(t)),0.45+0.75*z2.y)*smoothstep(s0,s0+0.08,t)*(1.0-smoothstep(0.78+0.1*z2.y,0.98,t));}
	w=min(w*sao,1.0);o=cong(o,vec4(sang*w,w*0.85));COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
