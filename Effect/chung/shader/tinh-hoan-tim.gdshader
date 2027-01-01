shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Bụi sao bật ra từ tâm, hai quỹ đạo vệt sáng quay quanh nhân hồng, mây lam tím cuộn, vành lụa tím nan mảnh loang rộng rồi tắt.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 92.0, 1) = 88.0; // Vành rộng
uniform float vanh_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành lụa
uniform float quy_dao : hint_range(0.0, 2.0, 0.01) = 1.0; // Quỹ đạo sao
uniform float may_lam : hint_range(0.0, 2.0, 0.01) = 1.0; // Mây lam
uniform float nhan_hong : hint_range(0.0, 2.0, 0.01) = 1.0; // Nhân hồng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.20, 0.10, 0.72); // Màu đậm
uniform vec3 giua : source_color = vec3(0.40, 0.22, 0.96); // Màu chính
uniform vec3 sang : source_color = vec3(0.94, 0.95, 1.0); // Màu sáng
uniform vec3 mau_lam : source_color = vec3(0.16, 0.24, 0.94); // Màu mây
uniform vec3 mau_hong : source_color = vec3(1.0, 0.34, 0.92); // Màu nhân
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV),d=p/vec2(1.0,0.82);float r=length(d),a=atan(d.y,d.x),no=ra(t/0.62),tat=1.0-smoothstep(0.76,0.97,t),n=may(p/10.0+vec2(t,4.0));vec4 o=vec4(0.0);
	float R=ban_kinh*mix(0.45,0.94,no),na=min_hat(vec2(abs(a)*22.0+30.0,r/38.0)),v=exp(-pow((r-R)/(ban_kinh*(r<R?0.115:0.062)),2.0));o=vec4(mix(toi,giua,0.4+0.6*na),0.78)*v*(0.26+0.62*na)*smoothstep(0.18,0.50,t)*tat*vanh_lua;
	float ti=smoothstep(0.62,0.78,na)*smoothstep(R*1.0,R*0.55,r)*smoothstep(ban_kinh*0.12,ban_kinh*0.4,r);o=cong(o,vec4(giua,0.65)*ti*0.62*smoothstep(0.10,0.28,t)*tat*vanh_lua);
	vec2 q=xoay(t*1.9)*d;float m=0.0;for(float i=0.0;i<2.0;i+=1.0){vec2 c=vec2(cos(i*3.1416+1.0),sin(i*3.1416+1.0))*ban_kinh*0.30;m+=exp(-dot(q-c,q-c)/(ban_kinh*ban_kinh*0.052));}m=min(m+exp(-pow((r-ban_kinh*0.36)/(ban_kinh*0.12),2.0))*0.45,1.0);o=cong(o,vec4(mix(mau_lam,giua,smoothstep(0.3,0.7,t)+0.3*(n-0.5)),0.80)*m*smoothstep(0.34,0.74,n+0.10)*0.85*smoothstep(0.02,0.18,t)*tat*may_lam);o=cong(o,vec4(mau_hong,0.6)*m*smoothstep(0.58,0.76,n)*0.60*smoothstep(0.34,0.56,t)*tat*may_lam);
	float f=0.0;for(float i=0.0;i<3.0;i+=1.0){float Ro=ban_kinh*(0.27+0.15*i)*mix(0.10,1.0,ra(t/0.36)),sp=22.0+8.0*i,qa=a*(1.0)-t*(2.6-0.7*i),id=floor((qa/PI2+4.0)*sp),fr=fract((qa/PI2+4.0)*sp)-0.5;vec2 z=bam(id-sp*floor(id/sp)+i*40.0);float l=length(vec2(fr*PI2/sp*r,(r-Ro-(z.y-0.5)*5.0)));f+=exp(-l*l/(0.7+1.1*z.x))*step(0.30,z.x);}o=cong(o,vec4(sang,0.95)*min(f,1.0)*smoothstep(-0.03,0.05,t)*tat*quy_dao);
	float s=0.0;for(float i=0.0;i<26.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong),z2=bam(i*4.3+8.0);float g=i*2.39996,s2=ra(t/0.9);s+=dom(d-vec2(cos(g+t),sin(g+t))*ban_kinh*(0.10+0.95*z.x*s2),0.6+0.5*z.y)*(1.0-smoothstep(0.80+0.18*z2.x,0.86+0.14*z2.x,t));}o=cong(o,vec4(sang,0.92)*min(s,1.0)*quy_dao);
	o=cong(o,vec4(mau_hong,0.92)*(sao4(p,5.0,15.0)+0.55*exp(-dot(p,p)/170.0))*smoothstep(0.10,0.34,t)*tat*nhan_hong);o=cong(o,vec4(vec3(1.0,0.92,0.96),0.96)*exp(-dot(p,p)/14.0)*smoothstep(0.06,0.24,t)*tat*nhan_hong);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
