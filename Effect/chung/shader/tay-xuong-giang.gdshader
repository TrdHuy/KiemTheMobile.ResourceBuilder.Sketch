shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Bàn tay xương viền lục từ trên cao chụp xuống kéo theo vệt sáng dọc, nện đất tung khói đen hoặc nứt đất nổ bụi lục.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float cao_tay : hint_range(30.0, 130.0, 1) = 70.0; // Tay cao
uniform float ban_kinh : hint_range(30.0, 110.0, 1) = 78.0; // Vùng nện rộng
uniform float roi_tu : hint_range(30.0, 120.0, 1) = 84.0; // Rơi từ độ cao
uniform float cham_dat : hint_range(10.0, 90.0, 1) = 52.0; // Chỗ chạm đất
uniform float do_sang_tay : hint_range(0.0, 1.0, 0.01) = 0.0; // Tay sáng lục
uniform float vet_doc : hint_range(0.0, 2.0, 0.01) = 1.0; // Vệt dọc
uniform float khoi_den : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói đen
uniform float nut_dat : hint_range(0.0, 2.0, 0.01) = 0.0; // Đất nứt
uniform float no_bui : hint_range(0.0, 2.0, 0.01) = 0.0; // Nổ bụi

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.01, 0.04, 0.01); // Màu đậm
uniform vec3 giua : source_color = vec3(0.06, 0.74, 0.10); // Màu chính
uniform vec3 sang : source_color = vec3(0.70, 1.0, 0.56); // Màu sáng
uniform vec3 mau_vet : source_color = vec3(0.66, 0.66, 0.12); // Màu vệt dọc
uniform vec3 mau_nut : source_color = vec3(0.24, 0.03, 0.02); // Màu vết nứt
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
	vec2 p=diem(UV),c=p-vec2(0.0,cham_dat),d=c/vec2(1.0,0.60);float r=length(d),k=ra((t-0.24)/0.5),ch=smoothstep(0.24,0.34,t),R=ban_kinh*mix(0.62,1.0,k),s=r/R,n=may(p/10.0+vec2(t*1.6,1.0)),n2=min_hat(p/3.0+4.0),tat=1.0-smoothstep(0.66,0.98,t),g=atan(d.y,d.x);vec4 o=vec4(0.0);
	// đất nứt: đĩa xám sẫm, vành ngoài, vết nứt đỏ đen
	if(nut_dat>0.0){o=vec4(0.20,0.18,0.17,0.66)*(1.0-smoothstep(0.96,1.0,s))*(0.42+0.42*smoothstep(0.6,1.0,s)+0.2*n)*ch*tat*nut_dat;o=tren(vec4(0.16,0.14,0.13,0.50)*exp(-pow((s-0.96)/0.035,2.0))*0.7*ch*tat*min(nut_dat,1.0),o);float e=chum_set(c,15.0,R*0.92,0.60,3.0+hat_giong);o=tren(vec4(mix(vec3(0.03,0.02,0.02),mau_nut,smoothstep(0.34,0.46,t)*(1.0-smoothstep(0.6,0.8,t))),0.95)*(1.0-smoothstep(0.2,1.5,e))*ch*tat*min(nut_dat,1.0),o);}
	// khói đen loang
	if(khoi_den>0.0){float x=(1.0-smoothstep(0.45,1.10,s+(0.5-n)*0.4))*(0.42+0.40*smoothstep(0.35,0.85,s)+0.5*smoothstep(0.40,0.80,n2*0.4+n*0.6));o=tren(vec4(mix(vec3(0.04,0.05,0.03),vec3(0.13,0.10,0.04),smoothstep(0.5,0.9,t)),0.94)*x*0.86*ch*(1.0-smoothstep(0.74,1.0,t))*min(khoi_den,1.0),o);
		float vl=0.0;for(float i=0.0;i<34.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong),z2=bam(i*4.7+3.0);float gg=i*2.39996;vec2 u=xoay(-gg+1.2*(z.x-0.5))*(d-vec2(cos(gg),sin(gg))*R*(0.50+0.42*z.y));vl+=1.0-smoothstep(0.5,1.2,length(u/vec2(1.2,2.0+5.0*z2.x)));}o=cong(o,vec4(giua,0.90)*min(vl,1.0)*smoothstep(0.26,0.34,t)*(1.0-smoothstep(0.42,0.60,t))*min(khoi_den,1.0));}
	// khí lục xoáy và bụi nổ
	if(no_bui>0.0){float b=0.5+0.5*sin(g*3.0-r*0.13+t*9.0);o=cong(o,vec4(mix(toi,giua,0.8),0.72)*exp(-pow((s-0.48)/0.24,2.0))*smoothstep(0.35,0.75,b*0.22+n*0.78)*0.86*ch*tat*min(no_bui,1.0));vec2 q=c+vec2(0.0,6.0+14.0*k);o=cong(o,vec4(mix(giua,sang,0.5),0.80)*exp(-dot(q,q)/(ban_kinh*ban_kinh*0.062))*ch*(1.0-smoothstep(0.42,0.66,t))*min(no_bui,1.0));
		float f=0.0;for(float i=0.0;i<170.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.1+4.0);float gg=i*2.39996;vec2 a=c-vec2(cos(gg),sin(gg)*0.82)*ban_kinh*0.46*sqrt(z.x)*mix(0.35,1.1,k)+vec2(0.0,mix(6.0,34.0,k)*(0.4+z.y));f+=dom(a,0.65+0.65*z2.x)*(0.3+0.7*abs(sin(t*9.0+z2.y*6.3)));}o=cong(o,vec4(mix(sang,vec3(1.0,1.0,0.86),0.4),0.94)*min(f,1.0)*ch*(1.0-smoothstep(0.62,0.92,t))*min(no_bui,1.0));}
	// phần khói ở trên là lớp mềm, không kẻ nét toon
	vec4 mem=o*((1.0-pow(1.0-min(o.a,0.995),2.2))/max(o.a,0.002));o=vec4(0.0);
	// bàn tay rơi
	float y=mix(cham_dat-roi_tu*1.55,cham_dat-cao_tay*0.24,smoothstep(0.02,0.26,t)),ht=smoothstep(-0.08,0.02,t)*(1.0-smoothstep(mix(0.46,0.32,min(no_bui,1.0)),mix(0.70,0.44,min(no_bui,1.0)),t));vec2 q=p-vec2(0.0,y),cv=vec2(cao_tay*0.737,cao_tay);vec3 v=vat_e(q,cv);
	float vx=0.0,hb=0.0;for(float i=0.0;i<6.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong);float x0=(i-2.5)*cv.x*0.17+(z.x-0.5)*3.0;vx+=exp(-pow((p.x-x0)/0.65,2.0))*smoothstep(y-roi_tu*(1.0+0.6*z.y),y-10.0,p.y)*(1.0-smoothstep(y-cv.y*0.32,y-cv.y*0.1,p.y));}for(float i=0.0;i<60.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong+7.0),z2=bam(i*4.1+1.0);hb+=dom((p-vec2((z.x-0.5)*cv.x*1.25,y-cv.y*0.2-roi_tu*0.95*z.y*(0.4+t)))*vec2(1.0,0.7),0.6+0.6*z2.x);}
	float hv=smoothstep(0.04,0.14,t)*(1.0-smoothstep(0.36,0.60,t))*vet_doc;o=cong(o,vec4(mau_vet,0.86)*min(vx,1.0)*hv);o=cong(o,vec4(giua,0.86)*min(hb,1.0)*0.90*hv);
	o=cong(o,vec4(giua,0.55)*exp(-pow(min(v.z,0.0)/3.2,2.0))*step(v.z,0.0)*step(-23.0,v.z)*0.66*ht);vec3 tay=mix(mix(vec3(0.015,0.03,0.015),toi*3.0,smoothstep(0.3,0.8,v.x)),mix(toi*2.0,mix(giua,sang,0.5*v.x),smoothstep(0.25,0.75,v.x)),do_sang_tay);tay=mix(tay,mix(giua,sang,0.45),(1.0-smoothstep(0.3,1.7,v.z))*0.92*(1.0-0.5*do_sang_tay)+smoothstep(0.88,1.0,v.x)*0.4);o=tren(vec4(tay,0.97)*v.y*ht,o);COLOR=cuoi(tren(net_chung(o,1.0,1.0,1.0),mem))*COLOR.a;
}
