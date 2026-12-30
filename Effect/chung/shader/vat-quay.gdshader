shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vật thể quay tròn quanh chuôi trên mặt đất, để lại vệt mờ và khí ở đầu vật. Vật trong khuôn nằm ngang, đầu quay sang trái. Lặp được.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float dai_vat : hint_range(20.0, 160.0, 1) = 46.0; // Chiều dài vật
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.72; // Độ nghiêng
uniform float so_vong : hint_range(1.0, 3.0, 1) = 1.0; // Số vòng quay
uniform float bong_mo : hint_range(0.0, 1.0, 0.01) = 0.6; // Bóng mờ phía sau
uniform float vong_vet : hint_range(0.0, 1.5, 0.01) = 1.0; // Vệt vòng
uniform float khi_dau : hint_range(0.0, 2.0, 0.01) = 1.0; // Khí ở đầu vật
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 0.8; // Bụi sáng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.16, 0.44, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(0.60, 0.94, 0.12); // Màu chính
uniform vec3 sang : source_color = vec3(0.98, 1.0, 0.70); // Màu sáng
group_uniforms;

vec4 ve_vat(vec2 q,vec2 co_,float loe){
	vec2 w=q/co_+0.5;if(w.x<0.0||w.x>1.0||w.y<0.0||w.y>1.0)return vec4(0.0);
	vec4 k=texture(vat,w);float d=(k.g-0.5)*48.0*co_.y/float(textureSize(vat,0).y),a=smoothstep(-0.6,0.7,d),e=k.r;
	float bo=smoothstep(-2.0,-0.4,d)*dam()*0.75,ria=(1.0-smoothstep(0.4,2.4,d))*a;
	vec3 c=mix(tong(e*1.05,toi,giua,sang),vec3(1.0),clamp(smoothstep(0.80,1.0,e)*0.45+loe,0.0,1.0));c=mix(c,sang,ria*0.55);
	return tren(vec4(c*a,a*0.96),vec4(muc(toi)*bo,bo));
}
void fragment(){
	vec2 p=diem(UV),q=p/vec2(1.0,nghieng);float r=length(q),g=atan(q.y,q.x),L=dai_vat,G=t*PI2*so_vong;vec2 ts=vec2(textureSize(vat,0)),co_=vec2(L,L*ts.y/ts.x);vec4 o=vec4(0.0);
	float s=fract((G-g)/PI2);float n=texture(nhieu,vec2(g*0.4775,r*0.012)+vong(0.05)).r;   // s = 0 ở đầu vật, tăng về phía đã quét
	if(vong_vet>0.0){float v=pow(1.0-s,1.6),b=(r-L*0.82)/(L*0.20),b2=(r-L*1.06)/(1.0+1.6*v),qv=smoothstep(L*0.10,L*0.7,r)*(1.0-smoothstep(L*0.95,L*1.06,r))*v*0.40;o=quang((exp(-b*b)*v*0.75+qv)*(0.45+0.9*n)*vong_vet,toi,giua,sang,0.70);o=tren(lop(exp(-b2*b2)*(0.22+0.85*v),toi,giua,sang,0.85)*min(vong_vet,1.0),o);}
	for(float i=2.0;i>=0.0;i-=1.0){float gi=G-0.34*i;vec2 e=xoay(3.1416-gi)*q;vec4 v=ve_vat(e+vec2(L*0.5,0.0),co_,0.0);o=tren(v*(i<0.5?1.0:bong_mo*(0.60-0.18*i)),o);}
	if(khi_dau>0.0){for(float i=4.0;i>=0.0;i-=1.0){float gi=G-0.20*i;vec2 e=q-vec2(cos(gi),sin(gi))*L*0.84;float nk=texture(nhieu,q*0.024+vong(0.06)+i*0.13).r,co=L*(0.30-0.022*i);o=tren(quang(exp(-dot(e,e)/(co*co))*(0.35+0.95*nk)*(1.0-0.16*i)*khi_dau*0.85,toi,giua,sang,0.52),o);}}
	if(bui_sang>0.0){float b=0.0;for(float i=0.0;i<14.0;i+=1.0){vec2 z=bam(i*3.1+7.0),z2=bam(i*4.3+3.0);float gg=z.x*PI2+G;b+=dom(p-vec2(cos(gg),sin(gg)*nghieng)*L*(0.7+0.5*z.y),1.1+1.2*z2.y)*(0.5+0.5*sin(PI2*(t+z2.x)));}b=min(b*bui_sang,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.4)*b,b*0.6));}
	COLOR=cuoi(o)*COLOR.a;
}
