shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Cột sáng vàng giáng xuống xuyên các vòng khí, nện đất bung đĩa trắng vệt tỏa, đá nâu văng, đất nứt sáng vàng, khói bay lên.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 94.0, 1) = 76.0; // Đĩa rộng
uniform float cot_vang : hint_range(0.0, 2.0, 0.01) = 1.0; // Cột vàng
uniform float vong_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng khí
uniform float dia_trang : hint_range(0.0, 2.0, 0.01) = 1.0; // Đĩa trắng
uniform float nut_dat : hint_range(0.0, 2.0, 0.01) = 1.0; // Đất nứt
uniform float da_nau : hint_range(0.0, 2.0, 0.01) = 1.0; // Đá nâu

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.42, 0.38, 0.06); // Màu đậm
uniform vec3 giua : source_color = vec3(0.82, 0.78, 0.12); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 0.60); // Màu sáng
uniform vec3 mau_trang : source_color = vec3(0.92, 0.93, 0.84); // Màu khí trắng
uniform vec3 mau_da : source_color = vec3(0.36, 0.12, 0.03); // Màu đá
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// chùm tia sét từ gốc ra n hướng, mỗi tia có một nhánh con; dẹt theo k
float chum_set(vec2 p,float n,float R,float k,float hat){float f=99.0;for(float i=0.0;i<n;i+=1.0){vec2 z=bam(i*3.3+hat);float g=(i+z.x*0.7)/n*PI2,L=R*(0.55+0.45*z.y);vec2 u=vec2(cos(g),sin(g)*k),a=u*L*0.45,c=a+vec2(cos(g+0.7*(z.x<0.5?-1.0:1.0)),sin(g+0.7*(z.x<0.5?-1.0:1.0))*k)*L*0.42;f=min(f,min(tia_set_d(p,vec2(0.0),u*L,i+hat,4.0),tia_set_d(p,a,c,i+hat+40.0,3.0)+0.35));}return f;}

void fragment(){
	vec2 p=diem(UV),c=p-vec2(0.0,32.0),d=c/vec2(1.0,0.62);float r=length(d),g=atan(d.x,d.y),n=may(p/9.0+vec2(0.0,t*2.5)),h=min_hat(p/1.4),k=ra((t-0.24)/0.5),R=ban_kinh*mix(0.40,1.0,k),nd=smoothstep(0.22,0.32,t),tat=1.0-smoothstep(0.62,0.86,t);vec4 o=vec4(0.0);
	// cột giáng: đáy đi từ trên xuống
	float y1=mix(-46.0,0.0,smoothstep(0.0,0.20,t)),x=abs(p.x),co=(1.0-smoothstep(-2.0,2.0,c.y-y1))*smoothstep(-128.0+40.0*smoothstep(0.1,0.3,t),-70.0,c.y);o=vec4(mix(toi,giua,0.8),0.74)*co*(exp(-pow(x/9.0,4.0))*0.80+exp(-pow((x-13.0)/3.0,2.0))*0.38+exp(-pow((x-9.0)/1.4,2.0))*0.5)*smoothstep(-0.06,0.02,t)*(1.0-smoothstep(0.22,0.38,t))*cot_vang;
	// vòng khí xuyên cột, nở và bay lên
	for(float i=0.0;i<3.0;i+=1.0){float s=clamp((t-0.05*i)/0.40,0.0,1.0),Rv=ban_kinh*mix(0.26,0.86-0.12*i,ra(s));vec2 q=(c-vec2(0.0,mix(-46.0,-62.0+30.0*i,s)))/vec2(1.0,0.56);float l=length(q)/Rv;o=cong(o,vec4(mau_trang,0.60)*(exp(-pow((l-0.96)/0.035,2.0))*0.45+0.30*smoothstep(0.55,0.95,l)*(1.0-smoothstep(0.96,1.0,l)))*0.70*smoothstep(0.0,0.08,s+0.05)*(1.0-smoothstep(0.62,1.0,s))*vong_khi);}
	// đĩa trắng vệt tỏa
	float to=min_hat(vec2(abs(g)*19.0+5.0,r/30.0)),s=r/R,nh=1.0-0.62*smoothstep(0.42,0.62,t);o=cong(o,vec4(mix(mix(toi,mau_trang,0.72),mau_trang,smoothstep(0.7,1.0,s)),0.78)*(1.0-smoothstep(0.97,1.01,s))*(0.24+0.40*to+0.40*smoothstep(0.72,0.98,s)+0.5*exp(-s*s*8.0))*0.8*nh*nd*tat*dia_trang);
	o=cong(o,vec4(1.0,1.0,0.92,0.92)*exp(-s*s*9.0)*nd*(1.0-smoothstep(0.32,0.56,t))*dia_trang);
	// khói bay lên
	vec2 q=c+vec2(0.0,mix(14.0,34.0,k));float kh=1.0-smoothstep(0.35,1.0,length(q/vec2(1.25,0.80))/(ban_kinh*0.60)+(0.5-n)*1.3);o=cong(o,vec4(mix(mau_trang*0.75,mix(toi,giua,0.55),smoothstep(0.40,0.70,t)),0.62)*kh*(0.35+0.75*n)*0.80*nd*(1.0-smoothstep(0.74,0.98,t))*vong_khi);
	float e=chum_set(c,12.0,R*0.80,0.55,3.0+hat_giong),hn=smoothstep(0.30,0.46,t)*(1.0-smoothstep(0.80,1.0,t))*nut_dat;o=cong(o,vec4(giua,0.6)*exp(-e*e/14.0)*0.34*hn);o=cong(o,vec4(sang,0.96)*(1.0-smoothstep(0.1,1.0,e))*hn);o=cong(o,vec4(sang,0.9)*exp(-dot(d,d)/60.0)*hn);
	float b=0.0;for(float i=0.0;i<80.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong+3.0),z2=bam(i*4.1+4.0);float gg=i*2.39996;b+=dom(c-vec2(cos(gg),sin(gg)*0.62-0.25*z.y*(1.0-t))*ban_kinh*(0.10+0.95*z.x)*mix(0.4,1.08,k),0.6+0.5*z2.x)*(0.3+0.7*abs(sin(t*8.0+z2.y*6.3)));}o=cong(o,vec4(mix(giua,sang,0.3),0.92)*min(b,1.0)*nd*(1.0-smoothstep(0.80,1.0,t))*nut_dat);
	float a=0.0,a2=0.0;for(float i=0.0;i<22.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong+8.0),z2=bam(i*4.7+3.0);float gg=i*2.39996,s1=ra((t-0.20)/0.55);vec2 e2=c-vec2(cos(gg),sin(gg)*0.62)*ban_kinh*(0.45+0.62*z.x)*s1+vec2(0.0,46.0*z.y*sin(clamp((t-0.2)/0.6,0.0,1.0)*3.14));e2=xoay(z2.x*6.0+t*5.0)*e2;float co=1.4+2.4*z2.y,l=max(abs(e2.x)*0.9+abs(e2.y)*0.5,abs(e2.y))-co;a=max(a,1.0-smoothstep(-0.6,0.6,l));a2=max(a2,1.0-smoothstep(0.0,co,length(e2-vec2(co*0.3,-co*0.4))));}o=tren(vec4(mix(mau_da,vec3(0.92,0.52,0.14),a2),0.95)*a*smoothstep(0.20,0.28,t)*(1.0-smoothstep(0.68,0.80,t))*da_nau,o);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
