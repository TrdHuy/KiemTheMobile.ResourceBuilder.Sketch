shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vòm nước vỡ ra thành vòng sóng: bọt sáng ở giữa, mép sóng gợn nở dần, màn khí hai màu phía trên.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(25.0, 120.0, 1) = 76.0; // Bán kính
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.6; // Độ nghiêng
uniform float vom : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòm nước
uniform float bot : hint_range(0.0, 2.0, 0.01) = 1.0; // Bọt sáng
uniform float mep_song : hint_range(0.0, 2.0, 0.01) = 1.0; // Mép sóng
uniform float man_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Màn khí
uniform float giot : hint_range(0.0, 2.0, 0.01) = 1.0; // Giọt bắn

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.04, 0.30, 0.62); // Màu đậm
uniform vec3 giua : source_color = vec3(0.16, 0.78, 0.90); // Màu chính
uniform vec3 sang : source_color = vec3(0.86, 1.0, 1.0); // Màu sáng
group_uniforms;

uniform vec3 mau_khi : source_color = vec3(0.62, 0.36, 0.94); // Màu màn khí
void fragment(){
	vec2 p=diem(UV),d=p/vec2(1.0,nghieng);float env=bien(0.10,0.76),R=ban_kinh*(0.45+0.62*ra(t/0.75)),r=length(d),g=atan(d.y,d.x),tan=muot(0.38,0.72,t);vec4 o=vec4(0.0),truoc=vec4(0.0);
	float n=texture(nhieu,d*0.009+vec2(0.0,t*0.35)).r*0.6+texture(nhieu,d*0.021-vec2(t*0.3,0.0)).r*0.4;
	// vòm: nửa cầu trên, mỏng ở giữa
	vec2 v=(p+vec2(0.0,R*0.16))/vec2(R*1.02,R*0.92);float rv=length(v),nua=1.0-smoothstep(0.96,1.0,rv),ev=nua*(0.16+0.70*pow(rv,3.5))*vom*(1.0-tan);
	vec3 mk=mix(giua,mau_khi,smoothstep(0.1,-0.7,v.y));float nk=smoothstep(0.38,0.70,texture(nhieu,vec2(p.x*0.008+t*0.4,p.y*0.012)).r);
	o=tren(quang(ev,mix(toi,mau_khi*0.5,0.4),mk,sang,0.62),o);o=tren(quang(nua*nk*smoothstep(0.15,-0.45,v.y)*man_khi*0.75*(1.0-tan),mau_khi*0.4,mau_khi,mix(mau_khi,vec3(1.0),0.6),0.60),o);
	o=tren(net_sang(abs(rv-0.985)*R,0.9,toi,mk,sang,0.85)*min(vom,1.0)*(1.0-tan)*smoothstep(0.35,-0.1,v.y),o);
	float b=exp(-r*r/(R*R*0.42))*(0.35+1.0*n)*bot*(1.0-muot(0.30,0.62,t));o=tren(quang(min(b*1.25,1.15),toi,giua,vec3(1.0),0.86),o);
	// ba mép sóng gợn, nét sáng gãy nhẹ
	for(float i=0.0;i<3.0;i+=1.0){float w=(texture(nhieu,vec2(g*0.4775+i*0.31,t*0.35+i*0.2)).r-0.5)*R*0.20+(texture(nhieu,vec2(g*1.4324,t*0.6+i*0.4)).r-0.5)*R*0.10,Ri=R*(1.0-0.13*i),e=abs(r-Ri-w);
		vec4 s=tren(net_sang(e*0.8,1.3-0.25*i,toi,giua,sang,1.0),quang(exp(-pow(e/(R*0.085),2.0))*0.75,toi,giua,sang,0.6))*min(mep_song,1.0)*(1.0-0.28*i)*(1.0-tan*step(0.5,i)*0.7);if(d.y<0.0)o=tren(s*0.8,o);else truoc=tren(s,truoc);}
	o=tren(truoc,o);
	if(giot>0.0){float s=0.0;for(float i=0.0;i<24.0;i+=1.0){vec2 z=bam(i*7.3+hat_giong),z2=bam(i*4.1+2.0);float k=clamp((t-0.25*z2.x)/0.6,0.0,1.0),gg=i*2.39996;s+=dom(p-vec2(cos(gg),sin(gg)*nghieng)*R*(0.5+0.6*z.y)+vec2(0.0,(k-k*k)*ban_kinh*(0.9+1.3*z.x)),1.2+1.7*z2.y)*sin(k*3.1416);}
		s=min(s*giot,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.5)*s,s*0.75));}
	COLOR=cuoi(o*env)*COLOR.a;
}
