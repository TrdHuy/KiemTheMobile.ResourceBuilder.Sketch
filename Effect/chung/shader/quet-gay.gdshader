shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Quét gậy quanh người: gậy quay như kim, để lại dải khí vàng nhiều lớp, rồi vòng khí bùng thành vành lửa xé ra ngoài.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 170.0, 1) = 112.0; // Bán kính
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.64; // Độ nghiêng
uniform float dai_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Dải khí quét
uniform float vanh_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành lửa xé
uniform float gay_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Gậy quay
uniform float vong_quay : hint_range(0.5, 3.0, 0.05) = 1.4; // Số vòng quay

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.60, 0.33, 0.12); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.72, 0.36); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.96, 0.84); // Màu sáng
uniform vec3 mau_dai : source_color = vec3(0.90, 0.72, 0.26); // Màu dải khí
group_uniforms;

void fragment(){
	vec2 p=diem(UV),e=p/vec2(1.0,nghieng);float r=length(e)/ban_kinh,a=atan(e.y,e.x),q=0.6+PI2*vong_quay*t,sau=mod(q-a,PI2)/PI2;vec4 o=vec4(0.0);   // sau: 0 ngay tại gậy, 1 là hết một vòng
	float n1=texture(nhieu,vec2(a*0.6366,r*0.35-t*0.5)).r,n2=texture(nhieu,vec2(a*0.6366,r*0.16-t*0.35)).r,n3=texture(nhieu,vec2(a*0.31831-t*0.4,r*1.1)).r;
	// dải khí nhiều lớp theo vòng quét
	float dk=smoothstep(0.02,0.16,t)*(1.0-smoothstep(0.42,0.66,t)),b=smoothstep(0.30,0.55,r)*(1.0-smoothstep(1.00,1.22,r+(n1-0.5)*0.12)),l=b*(0.30+0.85*n3)*(1.0-smoothstep(0.35,0.98,sau))*dk*dai_khi;o=vec4(mix(mau_dai*0.85,mau_dai*1.1,n3),0.72)*l*0.80;
	// lưỡi sáng mảnh chạy trên ba vòng
	float s=0.0;for(float i=0.0;i<4.0;i+=1.0){vec2 z=bam(i*3.7+hat_giong);float R=0.36+0.19*i,u=mod(q+z.x*PI2-a,PI2)/PI2,d=(r-R)*ban_kinh/(1.9*(1.0-u)+0.35);s+=exp(-d*d)*smoothstep(0.62,0.05,u)*smoothstep(0.0,0.02,u);}
	s=min(s,1.0)*smoothstep(0.0,0.08,t)*(1.0-smoothstep(0.62,0.82,t))*dai_khi;o=cong(o,vec4(mix(giua,sang,0.6)*s,s*0.8));
	// vành lửa: lưỡi lửa xé ra ngoài theo tia
	float vl=smoothstep(0.30,0.46,t),mat=smoothstep(0.66,0.93,t),dai_=0.98+0.62*pow(n2,1.5)*vl,m=smoothstep(0.56,0.78,r)*(1.0-smoothstep(dai_*0.80,dai_,r)),x=m*vl*mix(1.0,smoothstep(0.50,0.66,n2),mat)*(1.0-smoothstep(0.86,1.0,t))*vanh_lua;
	float nong=clamp(1.05-abs(r-0.78)*2.6+(n1-0.5)*1.1,0.0,1.0)*(1.0-mat*0.8);o=tren(vec4(mix(mix(toi,giua,smoothstep(0.0,0.55,nong)),sang,smoothstep(0.80,1.25,nong)),0.88)*x*(0.45+0.5*nong),o);
	// gậy và ba bóng mờ
	for(float i=0.0;i<4.0;i+=1.0){float g=q-i*0.42;vec2 v=vec2(cos(g),sin(g)*nghieng);float d=doan(p,v*4.0,v*ban_kinh*0.62),k=exp(-d*d*(i==0.0?0.55:1.5))*(i==0.0?1.0:0.42-0.08*i)*smoothstep(0.0,0.06,t)*(1.0-smoothstep(0.82,0.98,t));o=cong(o,vec4(mix(giua,sang,i==0.0?1.0:0.4),0.85)*min(k*gay_sang,1.0));}
	COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
