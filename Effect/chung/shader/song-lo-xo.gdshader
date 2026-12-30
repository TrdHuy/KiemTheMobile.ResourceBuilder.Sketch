shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Dòng khí cuộn lò xo bay theo hướng: biên độ to dần về đầu, mặt trước sáng hơn mặt sau, có đuôi khí. Lặp được, dùng cho 16 hướng.

group_uniforms Hinh;
uniform float dai_song : hint_range(40.0, 200.0, 1) = 110.0; // Chiều dài
uniform float bien_do : hint_range(6.0, 60.0, 1) = 32.0; // Biên độ
uniform float so_vong : hint_range(2.0, 10.0, 1) = 5.0; // Số vòng cuộn
uniform float day_net : hint_range(0.5, 8.0, 0.1) = 2.6; // Nét dày
uniform float hao_quang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hào quang
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 0.8; // Bụi sáng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.08, 0.25, 0.72); // Màu đậm
uniform vec3 giua : source_color = vec3(0.24, 0.61, 0.96); // Màu chính
uniform vec3 sang : source_color = vec3(0.89, 0.96, 1.00); // Màu sáng
group_uniforms;

void fragment(){
	vec2 p=diem(UV),u_=vec2(cos(huong),sin(huong)),q=vec2(dot(p,u_),dot(p,vec2(-u_.y,u_.x)));float L=dai_song*0.5,x=q.x/L;vec4 o=vec4(0.0),truoc=vec4(0.0);
	float bao=smoothstep(-1.05,0.45,x)*(1.0-smoothstep(0.72,1.08,x)),A=bien_do*(0.12+0.88*smoothstep(-1.0,0.55,x)),n=texture(nhieu,vec2(q.x*0.006+t,q.y*0.016)).r;
	float b0=q.y/max(A,1.0);o=quang(exp(-b0*b0*1.3)*bao*(0.25+0.75*n)*hao_quang*0.75,toi,giua,sang,0.46);
	// lò xo: y = A sin(pha), nghiêng thêm theo cos(pha) để thấy mặt trước, mặt sau
	float buoc=PI2*so_vong/2.0;
	for(float j=-3.0;j<4.0;j+=1.0){float d=99.0,sg=0.0,tr=0.0;vec2 a=vec2(0.0);float pg=(floor((x+1.0)*so_vong*0.5)+j)*PI2;
		for(float i=0.0;i<17.0;i+=1.0){float f=pg+i/16.0*PI2,xx=(f/PI2-fract(t))/(so_vong*0.5)-1.0;float Ai=bien_do*(0.12+0.88*smoothstep(-1.0,0.55,xx));vec2 c=u_*xx*L+Ai*(cos(f)*vec2(-u_.y,u_.x*0.92)+sin(f)*vec2(0.0,0.40));if(i>0.0){float dd=doan(p,a,c);if(dd<d){d=dd;sg=smoothstep(-1.02,-0.3,xx)*(1.0-smoothstep(0.80,1.02,xx));tr=0.5+0.5*sin(f);}}a=c;}
		if(d<16.0&&sg>0.01){vec4 v=net_sang(max(d-day_net*0.5*tr,0.0),day_net*0.32,toi,giua,sang,1.0)*sg*(0.42+0.58*tr);if(tr>0.5)truoc=tren(v,truoc);else o=tren(v,o);}}
	o=tren(truoc,o);
	if(bui_sang>0.0){float s=0.0;for(float i=0.0;i<14.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong),z2=bam(i*2.1+9.0);float k=fract(z.x+t);s+=dom(q-vec2(mix(0.7,-1.0,k)*L,(z.y-0.5)*bien_do*1.7*(1.0-0.5*k)),0.9+1.3*z2.y)*sin(k*3.1416);}
		s=min(s*bui_sang,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.4)*s,s*0.7));}
	COLOR=cuoi(o)*COLOR.a;
}
