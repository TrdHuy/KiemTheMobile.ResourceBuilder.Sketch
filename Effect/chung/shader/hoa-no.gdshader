shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Tụ rồi nổ: quầng sáng trên đất co lại thành vành, lửa mảnh bốc lên từ vành, sau đó bừng thành một khối sáng tỏa tia. Gốc tọa độ là tâm mặt đất.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 140.0, 1) = 84.0; // Bán kính lúc nổ
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.62; // Độ nghiêng
uniform float cao_lua : hint_range(30.0, 200.0, 1) = 116.0; // Chiều cao lửa
uniform float luc_no : hint_range(0.3, 0.8, 0.01) = 0.52; // Lúc nổ
uniform float loi_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Lõi sáng
uniform float tia_ria : hint_range(0.0, 2.0, 0.01) = 1.0; // Tia ở rìa
uniform float manh_vang : hint_range(0.0, 2.0, 0.01) = 1.0; // Mảnh văng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.64, 0.34, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.76, 0.14); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.99, 0.66); // Màu sáng
group_uniforms;

void fragment(){
	vec2 p=diem(UV),q=p/vec2(1.0,nghieng);float r=length(q),g=atan(q.y,q.x),k1=clamp(t/luc_no,0.0,1.0),k2=clamp((t-luc_no)/(1.0-luc_no),0.0,1.0),R1=ban_kinh*mix(0.85,0.44,muot(0.0,0.35,k1)),tr=1.0-muot(0.0,0.22,k2);vec4 o=vec4(0.0);
	float qs=exp(-r*r/(R1*R1*0.65));o=quang(qs*mix(0.75,0.40,muot(0.2,0.6,k1))*muot(0.0,0.10,t)*tr,toi,giua,sang,0.62);
	float vi=muot(0.18,0.42,k1)*tr,n=texture(nhieu,vec2(g*0.4775+t,0.3)).r;
	float rang=abs(fract(g/PI2*30.0+t*3.0)-0.5)*2.0,e=exp(-pow((r-R1)/(R1*0.10),2.0))*(0.35+0.75*rang)*(0.75+0.5*n);o=tren(quang(e,toi,giua,sang,0.92)*vi,o);o=tren(net_sang(abs(r-R1*0.86),0.8,toi,giua,sang,0.9)*vi,o);
	// lửa mảnh bốc từ trong vành, thắt dần về ngọn
	float H=cao_lua*muot(0.22,0.95,k1),h=(R1*nghieng*0.55-p.y)/max(H,12.0),hh=clamp(h,0.0,1.0),W=R1*mix(0.92,0.16,pow(hh,0.7)),n1=texture(nhieu,vec2(p.x*0.012+0.1,p.y*0.0070+t*1.2)).r,n2=texture(nhieu,vec2(p.x*0.030+n1*0.25,p.y*0.0150+t*2.2)).r,x=(p.x+(n1-0.5)*W*0.8)/W;
	float soi=1.0-smoothstep(0.02,0.13,abs(n2-0.5)),f=(1.0-smoothstep(0.55,1.05,abs(x)))*smoothstep(-0.05,0.06,h)*(1.0-smoothstep(0.55,1.02,h));o=tren(quang(f*(0.20+0.90*soi)*(1.05-0.35*hh),toi,giua,sang,0.86)*vi,o);
	// nổ: khối sáng có rìa tơi thành tia
	if(k2>0.0){float no=ra(k2/0.45),R2=ban_kinh*(0.35+0.70*no),tat=1.0-muot(0.45,1.0,k2),m1=texture(nhieu,vec2(g*0.4775*4.0,r*0.0030-k2*0.12)).r,m2=texture(nhieu,vec2(g*0.4775*9.0+0.3,r*0.0060-k2*0.35)).r,xa=R2*(0.62+0.62*m1*tia_ria),b=clamp(1.0-r/xa,0.0,1.0);
		o=tren(quang(min(sqrt(b)*(0.50+0.30*texture(nhieu,q*0.018+vec2(0.0,k2*0.3)).r+0.42*m2*tia_ria),1.0),toi,giua,sang,0.88)*tat,o);float l=min(exp(-r*r/(R2*R2*0.17))*1.2*loi_sang,1.0)*(1.0-muot(0.15,0.85,k2));o=tren(vec4(mix(giua,mix(sang,vec3(1.0),0.45),l)*l,l*0.85),o);
		float bv=(r-R2*1.10)/(R2*0.05);o=tren(quang(exp(-bv*bv)*(0.05+0.75*m1),toi,giua,sang,0.66)*tat,o);}
	if(manh_vang>0.0){float s=0.0;for(float i=0.0;i<26.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong),z2=bam(i*4.3+6.0);float gg=i*2.39996;s+=dom(p-vec2(cos(gg),sin(gg)*nghieng)*ban_kinh*(0.35+0.90*z.y)*ra(k2)+vec2(0.0,22.0*k2*z.x),1.2+1.5*z2.x)*step(0.001,k2)*(1.0-muot(0.45+0.4*z2.y,1.0,k2));}s=min(s*manh_vang,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.3)*s,s*0.7));}
	COLOR=cuoi(o)*COLOR.a;
}
