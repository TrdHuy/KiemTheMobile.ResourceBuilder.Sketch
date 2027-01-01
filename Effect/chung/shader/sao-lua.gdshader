shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Cầu lửa rơi từ trên xuống, đuôi lửa kéo lên trên rồi vỡ thành cụm khói. Gốc tọa độ là tâm cầu. Lặp được khi "Đuôi trôi nhanh" là số nguyên.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(6.0, 50.0, 1) = 17.0; // Bán kính cầu
uniform float dai_duoi : hint_range(20.0, 300.0, 1) = 170.0; // Đuôi dài
uniform float troi : hint_range(1.0, 4.0, 1) = 1.0; // Đuôi trôi nhanh
uniform float vo_da : hint_range(0.0, 1.0, 0.01) = 0.6; // Vỏ đá nứt
uniform float hao_quang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hào quang
uniform float tan_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Tàn lửa

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.72, 0.14, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.50, 0.08); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.92, 0.54); // Màu sáng
group_uniforms;

// ngọn lửa mềm: e là độ đặc, nong là độ nóng (0 đỏ sẫm, 1 trắng vàng)
vec4 lua_mem(float e,float nong,float duc){float a=smoothstep(0.02,0.62,e)*duc;vec3 c=mix(mix(toi,giua,smoothstep(0.08,0.46,nong)),sang,smoothstep(0.52,0.98,nong));return vec4(c*a,a*0.88);}
void fragment(){
	vec2 p=diem(UV);float R=ban_kinh,r=length(p),h=-p.y/dai_duoi;vec4 o=vec4(0.0);
	float n1=texture(nhieu,vec2(p.x*0.018+0.1,p.y*0.0090+t*troi)).r,n2=texture(nhieu,vec2(p.x*0.042+0.6,p.y*0.0240+t*troi*2.0)).r,n=n1*0.6+n2*0.4;
	// đuôi: liền ở gần cầu, vỡ dần thành cụm ở xa
	float hh=clamp(h,0.0,1.0),x=(p.x+(n1-0.5)*R*1.5*hh)/(R*mix(1.12,0.62,hh)),vo=smoothstep(mix(-0.1,0.42,hh),mix(0.40,0.62,hh),n);
	float e=(1.0-smoothstep(0.25,1.15,abs(x)))*smoothstep(-R*0.9/dai_duoi,0.02,h)*(1.0-smoothstep(0.55,1.0,h))*vo*(1.05-0.62*hh);o=lua_mem(e*1.05,(0.88-0.80*hh)+(n2-0.5)*1.4-0.30*x*x,0.88);
	float hq=exp(-pow(max(r-R*0.6,0.0)/(R*0.62),2.0))*hao_quang;o=tren(o,quang(hq*0.55,toi,giua,sang,0.55));
	// cầu: lõi nóng, vỏ đá nứt thành mảng sẫm
	float k=texture(nhieu,p/R*0.17+vec2(0.3,t)).r,than=1.0-smoothstep(R*0.90,R*1.06,r+(n2-0.5)*R*0.30),khoi=dot(p/R,vec2(0.10,0.55)),c=0.62+0.36*khoi+(k-0.5)*1.5*vo_da+0.18*(1.0-r/R);
	o=tren(vec4(tong(clamp(c,0.05,1.0),toi,giua,sang)*than,than*0.96),o);
	float vi=exp(-pow((r-R*0.98)/(1.0+R*0.05),2.0))*smoothstep(-0.3,0.8,p.y/R)*0.8;o=tren(vec4(sang*vi,vi*0.8),o);
	if(tan_lua>0.0){float s=0.0;for(float i=0.0;i<18.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong),z2=bam(i*4.1+3.0);float v=fract(z2.x+t);s+=dom(p-vec2((z.x-0.5)*R*(1.8+1.4*v),-dai_duoi*v*(0.45+0.5*z.y)),1.0+1.3*z2.y)*sin(v*3.1416);}
		s=min(s*tan_lua,1.0);o=cong(o,vec4(mix(giua,sang,0.6)*s,s*0.6));}
	COLOR=cuoi(net_chung(o,0.0,1.0,0.0))*COLOR.a;
}
