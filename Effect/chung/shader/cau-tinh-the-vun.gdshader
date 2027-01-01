shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đốm hồng phình thành cầu tinh thể trắng tua gai tím, vành khí trong bao quanh, cầu vỡ thành vụn lam trắng tung thành vòng rồi tan.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 90.0, 1) = 47.0; // Vụn tung rộng
uniform float cau_trang : hint_range(0.0, 2.0, 0.01) = 1.0; // Cầu trắng
uniform float gai_tim : hint_range(0.0, 2.0, 0.01) = 1.0; // Gai tím
uniform float vanh_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành khí
uniform float vun : hint_range(0.0, 2.0, 0.01) = 1.0; // Vụn tinh thể

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.26, 0.32, 0.86); // Màu đậm
uniform vec3 giua : source_color = vec3(0.48, 0.70, 0.98); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 1.0); // Màu sáng
uniform vec3 mau_tim : source_color = vec3(0.66, 0.14, 0.80); // Màu gai
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);float r=length(p),a=atan(p.y,p.x),k=ra(t/0.30),R=ban_kinh*mix(0.05,0.70,k),n=may(p/6.0+4.0),h=min_hat(p/1.8),vo=smoothstep(0.36,0.60,t);vec4 o=vec4(0.0);
	float f=0.0;for(float i=0.0;i<22.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong);float g=(i+z.x*0.8)/22.0*PI2,L=R*(1.15+0.62*z.y);vec2 u=vec2(cos(g),sin(g));float x=dot(p,u),w=abs(dot(p,vec2(-u.y,u.x)));f=max(f,(1.0-smoothstep(0.0,2.2*(1.0-x/L)+0.2,w))*step(0.0,x)*step(x,L));}o=vec4(mau_tim,0.86)*f*0.66*(1.0-smoothstep(0.32,0.48,t))*gai_tim;o=cong(o,vec4(mau_tim,0.6)*exp(-pow(r/(R*1.05),4.0))*0.30*(1.0-smoothstep(0.28,0.46,t))*gai_tim);
	// vành khí trong
	vec2 e=p/vec2(1.0,0.72);float Rv=ban_kinh*1.10*mix(0.7,1.0,ra((t-0.26)/0.2)),l=length(e)/Rv;o=cong(o,vec4(mix(vec3(0.62,0.66,0.64),vec3(0.60,0.42,0.62),smoothstep(0.52,0.62,t)),0.56)*(0.06+0.66*smoothstep(0.80,0.97,l))*(1.0-smoothstep(0.98,1.01,l))*0.88*smoothstep(0.30,0.42,t)*(1.0-smoothstep(0.62,0.74,t))*vanh_khi);
	// cầu tinh thể: ô khối sáng tối
	vec2 q=p/(R/40.0+0.01);float oq=mix(min_hat(q/1.7+3.0),min_hat(xoay(0.7)*q/3.1+9.0),0.45),m=1.0-smoothstep(0.80,1.02,r/R+(0.5-n)*0.34),ruot=mix(1.0,smoothstep(0.20,0.85,r/R+0.25*(oq-0.5)),vo);o=cong(o,vec4(mix(mix(toi,giua,smoothstep(0.15,0.55,oq)),sang,smoothstep(0.30,0.72,oq*0.6+0.62*(1.0-r/R)+0.30*(1.0-smoothstep(0.2,0.4,t)))),0.93)*m*ruot*(0.45+0.65*oq)*smoothstep(0.02,0.12,t)*(1.0-smoothstep(0.52,0.70,t))*cau_trang);o=cong(o,vec4(mix(mau_tim,sang,smoothstep(0.0,0.10,t)),0.92)*exp(-r*r/(R*R*0.16+4.0))*smoothstep(-0.05,0.04,t)*(1.0-smoothstep(0.38,0.58,t))*cau_trang);
	float v=0.0,vq=0.0,v2=0.0;for(float i=0.0;i<74.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.1+4.0);float g=i*2.39996,s=ra((t-0.24)/0.72);vec2 c=p-vec2(cos(g),sin(g)*0.94)*ban_kinh*mix(0.30+0.45*z.x,0.62+0.72*z.x,s);vec2 w=xoay(z2.x*6.0+t*3.0)*c;float co=0.8+1.7*z2.y*z2.y,nh=1.0-smoothstep(0.74+0.24*z2.x,0.84+0.16*z2.x,t),mv=(1.0-smoothstep(0.75,1.1,(abs(w.x)+abs(w.y)*1.5)/(co*1.5)))*nh;if(z.y<0.55)v+=mv;else v2+=mv;vq+=exp(-dot(c,c)/20.0)*step(0.78,z2.x)*nh;}
	float tv=smoothstep(0.28,0.42,t);o=cong(o,vec4(0.62,0.64,0.62,0.55)*min(vq,1.0)*0.50*tv*vun);o=tren(vec4(giua,0.93)*min(v,1.0)*tv*vun,o);o=tren(vec4(sang,0.95)*min(v2,1.0)*tv*vun,o);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
