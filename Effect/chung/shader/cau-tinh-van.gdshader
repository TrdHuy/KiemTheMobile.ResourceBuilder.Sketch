shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Quả cầu pha lê chứa tinh vân tím lam, hạt sáng tuôn thành hai dòng, vệt bạc xoay trên vỏ cầu.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 95.0, 1) = 84.0; // Bán kính cầu
uniform float tinh_van : hint_range(0.0, 2.0, 0.01) = 1.0; // Tinh vân
uniform float vo_cau : hint_range(0.0, 2.0, 0.01) = 1.0; // Vỏ cầu
uniform float hat_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hạt sáng
uniform float vet_bac : hint_range(0.0, 2.0, 0.01) = 1.0; // Vệt bạc

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.12, 0.04, 0.58); // Màu đậm
uniform vec3 giua : source_color = vec3(0.42, 0.16, 0.96); // Màu chính
uniform vec3 sang : source_color = vec3(0.94, 0.88, 1.0); // Màu sáng
uniform vec3 mau_hong : source_color = vec3(0.86, 0.22, 0.94); // Màu đốm
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);float R=ban_kinh*(0.95+0.06*t),r=length(p),y=r/R,hien=smoothstep(0.0,0.18,t),tat=1.0-smoothstep(0.66,0.96,t),tr=1.0-smoothstep(0.985,1.005,y);vec4 o=vec4(0.0);vec2 q=p*(1.0+0.35*y*y);
	float n=may(q/13.0+vec2(t*0.8,-t*0.6)),n2=may(q/5.5+vec2(-t,t*0.7)),h=min_hat(q/2.0),m=smoothstep(0.32,0.56,n*0.6+n2*0.4),dai=exp(-pow((p.y-4.0)/(R*0.56),2.0))*(0.35+0.65*smoothstep(0.10,0.55,length(p/vec2(1.0,0.75))/R));
	o=vec4(toi*0.8,0.60)*tr*(0.16+0.30*y*y)*hien*tat;o=cong(o,vec4(mix(toi*1.3,giua,smoothstep(0.44,0.70,n2)),0.85)*m*dai*tr*(0.62+0.55*h)*hien*tat*tinh_van);o=cong(o,vec4(mau_hong,0.8)*smoothstep(0.50,0.68,n2)*m*dai*tr*0.75*hien*tat*tinh_van);
	float v=exp(-pow((y-0.985)*R/1.4,2.0)),vm=smoothstep(0.80,1.0,y)*tr;o=cong(o,vec4(mix(giua,sang,0.30),0.8)*(v*0.85+vm*0.30)*(0.60+0.40*h)*hien*tat*vo_cau);
	// quầng trắng trên chỏm và hai đường vĩ tuyến
	float ch=smoothstep(-R*0.55,-R*0.98,p.y+0.15*abs(p.x))*tr;o=cong(o,vec4(sang,0.6)*ch*0.62*(0.6+0.5*h)*smoothstep(0.18,0.36,t)*tat*vo_cau);vec2 e=vec2(p.x/R,(p.y+R*0.38)/(R*0.30));float vt=0.0;for(float i=0.0;i<2.0;i+=1.0){float l=(length(e+vec2(0.0,i*0.16))-0.92)*R*0.45/1.2;vt+=exp(-l*l)*step(e.y,0.0);}o=cong(o,vec4(mau_hong,0.75)*vt*0.62*tr*hien*tat*vo_cau);
	// vệt bạc: đại vòng xoay
	float b=0.0;for(float i=0.0;i<3.0;i+=1.0){vec2 u=xoay(-0.62+t*1.1)*p/R;float w=mix(0.55,0.86,t)+0.045*i,l=(length(vec2(u.x/w,u.y))-0.97)*R*w/1.1;b+=exp(-l*l)*smoothstep(-0.2,0.5,i<2.0?u.x:-u.x)*smoothstep(1.02,0.7,abs(u.y));}o=cong(o,vec4(mix(giua,sang,0.75),0.85)*min(b,1.0)*0.70*tr*smoothstep(0.14,0.30,t)*tat*vet_bac);
	float f=0.0;for(float i=0.0;i<54.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.1+4.0);float s=fract(z.x+t*1.3),d=mod(i,2.0)*2.0-1.0;vec2 c=vec2(d*R*(0.42-0.16*s+0.10*(z.y-0.5)*2.0),mix(-R*0.60,R*0.30,s)+(z2.y-0.5)*9.0);f+=dom(p-c,0.6+0.5*z2.x)*sin(s*3.1416);}o=cong(o,vec4(sang,0.92)*min(f,1.0)*tr*smoothstep(0.18,0.34,t)*tat*hat_sang);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
