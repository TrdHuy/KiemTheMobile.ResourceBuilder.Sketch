shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vành sáng nan mảnh dưới đất, hai vành nữa nghiêng ngả bay lên, chuông vàng xoay quanh, cột sáng cam đằng sau, bụi ngọc giữa.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 100.0, 1) = 72.0; // Vành đất rộng
uniform float bay_len : hint_range(0.0, 110.0, 1) = 62.0; // Vành bay cao
uniform float vanh_nan : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành nan
uniform float cot_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Cột sáng
uniform float hat_vang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hạt vàng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.50, 0.40, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(0.94, 0.76, 0.06); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.98, 0.72); // Màu sáng
uniform vec3 mau_cot : source_color = vec3(0.62, 0.30, 0.02); // Màu cột
uniform vec3 mau_ngoc : source_color = vec3(0.50, 0.96, 0.90); // Màu bụi ngọc
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// vành có nan tỏa: trong thưa, mép ngoài sáng
float vanh_n(vec2 q,float R,float k){vec2 d=q/vec2(1.0,k);float r=length(d)/R,g=atan(d.x,d.y);if(r>1.06)return 0.0;float n=min_hat(vec2(abs(g)*20.0+R*0.0+9.0,r*2.0));return smoothstep(0.44,0.72,r)*(1.0-smoothstep(0.985,1.03,r))*(0.30+0.55*n)+exp(-pow((r-0.975)/0.020,2.0))*0.50;}
// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV),c=p-vec2(0.0,58.0);float k=ra(t/0.62),tat=1.0-smoothstep(0.28,0.72,t),hien=smoothstep(-0.05,0.05,t);vec4 o=vec4(0.0);
	float w=ban_kinh*mix(0.40,0.56,k),h=(16.0-c.y)/168.0;o=vec4(mau_cot,0.66)*smoothstep(1.0,0.94,abs(p.x)/w)*(0.55+0.45*smoothstep(0.6,1.0,abs(p.x)/w))*smoothstep(0.0,0.05,h)*(1.0-smoothstep(0.35,1.0,h))*0.80*smoothstep(0.05,0.16,t)*(1.0-smoothstep(0.42,0.66,t))*cot_sang;
	float R=ban_kinh*mix(0.46,1.02,k),v0=vanh_n(c,R,0.72);vec3 m0=mix(vec3(1.0),giua,smoothstep(0.02,0.18,t));o=cong(o,vec4(mix(toi,m0,min(v0*1.2,1.0)),0.84)*v0*hien*tat*vanh_nan);
	for(float i=0.0;i<2.0;i+=1.0){float s=ra((t-0.02)/0.55),Ri=ban_kinh*mix(0.28,0.74+0.06*i,s);vec2 q=xoay((i<1.0?0.22:-0.20)*(1.0-0.3*s)+0.12*sin(t*5.0))*(c+vec2(i<1.0?0.0:-6.0*s,mix(26.0,bay_len*(0.45+0.62*i),s)));float v=vanh_n(q,Ri,0.66);o=cong(o,vec4(mix(toi,mix(giua,sang,0.15),min(v*1.2,1.0)),0.84)*v*0.92*hien*tat*vanh_nan);}
	// vầng nan mờ còn lại sau cùng
	float r=length(p-vec2(0.0,22.0))/ban_kinh,g=atan(p.x,p.y-22.0);o=cong(o,vec4(mix(toi,giua,0.3),0.4)*smoothstep(0.48,0.72,r)*(1.0-smoothstep(0.9,1.15,r))*(0.5+0.5*min_hat(vec2(abs(g)*9.0,r*3.0)))*0.26*smoothstep(0.40,0.60,t)*(1.0-smoothstep(0.80,1.0,t))*vanh_nan);
	// chuông vàng nhỏ xoay quanh
	float s=0.0,s2=0.0;for(float i=0.0;i<6.0;i+=1.0){float gg=i*1.0472+t*3.2;vec2 e=c+vec2(0.0,mix(34.0,46.0,k))-vec2(cos(gg),sin(gg)*0.62)*ban_kinh*mix(0.56,0.70,k);float dd=max(length(e*vec2(1.0,0.86))-4.2,abs(e.x)+e.y*0.4-4.6);s+=1.0-smoothstep(-0.6,0.8,dd);s2+=exp(-dot(e-vec2(1.2,-1.4),e-vec2(1.2,-1.4))/3.0);}o=tren(vec4(mix(giua,mau_cot,0.35),0.94)*min(s,1.0)*hien*tat*hat_vang,o);o=cong(o,vec4(sang,0.95)*min(s2,1.0)*hien*tat*hat_vang);
	float f=0.0,f2=0.0;for(float i=0.0;i<64.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.1+5.0);float gg=i*2.39996+t*1.5;bool a=i<22.0;float Rh=a?ban_kinh*0.42*sqrt(z.x)*mix(0.6,1.4,t):ban_kinh*mix(0.45,0.84,k)*(0.85+0.2*z.x);vec2 e=c+vec2(0.0,a?36.0+20.0*k:mix(20.0,40.0*z.y,k))-vec2(cos(gg),sin(gg)*0.66)*Rh;float q=dom(e,0.8+0.7*z2.x)*(0.3+0.7*abs(sin(t*7.0+z2.y*6.3)));if(a)f+=q;else f2+=q;}
	o=cong(o,vec4(mau_ngoc,0.95)*min(f,1.0)*hien*(1.0-smoothstep(0.66,0.95,t))*hat_vang);o=cong(o,vec4(mix(giua,sang,0.4),0.92)*min(f2,1.0)*smoothstep(0.04,0.16,t)*tat*hat_vang);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
