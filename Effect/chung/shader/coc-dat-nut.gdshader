shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Con cóc độc lục phục trên mặt đất nứt toác, vết nứt đen viền lục tỏa ra bốn phía, khí độc âm ỉ dưới chân.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float dai_coc : hint_range(30.0, 140.0, 1) = 78.0; // Cóc dài
uniform float ban_kinh : hint_range(40.0, 110.0, 1) = 94.0; // Vết nứt rộng
uniform float vet_nut : hint_range(0.0, 2.0, 0.01) = 1.0; // Vết nứt
uniform float khi_doc : hint_range(0.0, 2.0, 0.01) = 1.0; // Khí độc

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.05, 0.12, 0.01); // Màu đậm
uniform vec3 giua : source_color = vec3(0.30, 0.52, 0.03); // Màu chính
uniform vec3 sang : source_color = vec3(0.76, 0.86, 0.26); // Màu sáng
uniform vec3 mau_bung : source_color = vec3(0.32, 0.09, 0.03); // Màu bụng
uniform vec3 mau_mat : source_color = vec3(1.0, 0.36, 0.06); // Màu mắt
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// chùm tia sét từ gốc ra n hướng, mỗi tia có một nhánh con; dẹt theo k
float chum_set(vec2 p,float n,float R,float k,float hat){float f=99.0;for(float i=0.0;i<n;i+=1.0){vec2 z=bam(i*3.3+hat);float g=(i+z.x*0.7)/n*PI2,L=R*(0.55+0.45*z.y);vec2 u=vec2(cos(g),sin(g)*k),a=u*L*0.45,c=a+vec2(cos(g+0.7*(z.x<0.5?-1.0:1.0)),sin(g+0.7*(z.x<0.5?-1.0:1.0))*k)*L*0.42;f=min(f,min(tia_set_d(p,vec2(0.0),u*L,i+hat,4.0),tia_set_d(p,a,c,i+hat+40.0,3.0)+0.35));}return f;}
// khuôn cỡ `co_` đặt giữa gốc q: trả về sáng tối, độ phủ, khoảng cách tới mép (dương là bên trong)
vec3 vat_e(vec2 q,vec2 co_){
	vec2 w=q/co_+0.5;if(w.x<0.0||w.x>1.0||w.y<0.0||w.y>1.0)return vec3(0.0,0.0,-24.0);
	vec4 k=texture(vat,w);float d=(k.g-0.5)*48.0*co_.y/float(textureSize(vat,0).y);return vec3(k.r,smoothstep(-0.6,0.7,d),d);
}

void fragment(){
	vec2 p=diem(UV),c=p-vec2(0.0,2.0),d=c/vec2(1.0,0.70);float r=length(d),hien=smoothstep(-0.06,0.06,t),tat=1.0-smoothstep(0.86,1.0,t),n=may(p/9.0+vec2(t*2.0,1.0)),nh=0.5+0.5*sin(t*PI2*2.0);vec4 o=vec4(0.0);
	o=vec4(0.03,0.05,0.02,0.9)*(1.0-smoothstep(0.10,0.72,r/ban_kinh))*0.66*hien*tat*vet_nut;
	float f=99.0;for(float i=0.0;i<22.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong);float g=(i+z.x*0.6)/22.0*PI2,L=ban_kinh*(0.66+0.36*z.y);vec2 u=vec2(cos(g),sin(g)*0.70),a=u*L*0.55;f=min(f,tia_set_d(c,u*ban_kinh*0.18,u*L,i+3.0,5.0)-1.5*(1.0-smoothstep(0.2,0.9,r/L)));f=min(f,tia_set_d(c,a,a+vec2(cos(g+0.8*(z.x<0.5?-1.0:1.0)),sin(g+0.8*(z.x<0.5?-1.0:1.0))*0.7)*L*0.26,i+50.0,3.0));}
	o=tren(vec4(mix(toi,giua,0.45),0.70)*exp(-max(f,0.0)*max(f,0.0)/7.0)*0.62*hien*tat*vet_nut,o);o=tren(vec4(0.015,0.03,0.01,0.96)*(1.0-smoothstep(0.1,1.2,f))*hien*tat*vet_nut,o);
	float kd=exp(-pow((r/ban_kinh-0.46)/0.10,2.0))*smoothstep(0.42,0.66,n);o=cong(o,vec4(giua,0.6)*kd*(0.35+0.35*nh)*hien*tat*khi_doc);
	vec2 q=p-vec2(2.0,-5.0-1.0*nh),cv=vec2(dai_coc,dai_coc*0.8)*vec2(1.0,1.0+0.03*nh);vec3 v=vat_e(q,cv);o=tren(vec4(0.01,0.02,0.01,0.85)*(1.0-smoothstep(0.6,1.0,length((q-vec2(0.0,cv.y*0.34))/(cv*vec2(0.52,0.18)))))*hien*tat,o);o=tren(vec4(0.01,0.03,0.01,0.95)*smoothstep(-2.2,-0.4,v.z)*hien*tat,o);
	float bg=smoothstep(0.05,0.30,q.y/cv.y)*(1.0-smoothstep(0.55,0.8,v.x));o=tren(vec4(mix(tong(v.x*1.0-0.06,toi,giua,sang),mau_bung,bg*0.8),0.98)*v.y*hien*tat,o);
	vec2 m=q-cv*vec2(0.185,-0.145);o=tren(vec4(mau_mat,0.95)*exp(-dot(m,m)/7.0)*(0.7+0.3*nh)*hien*tat,o);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
