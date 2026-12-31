shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Các cột lửa lần lượt phụt lên quanh người, có vòng lửa mảnh quấn theo nhiều mặt nghiêng.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 130.0, 1) = 84.0; // Bán kính vòng
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.62; // Độ nghiêng
uniform float so_cot : hint_range(1.0, 6.0, 1) = 4.0; // Số cột lửa
uniform float cao_cot : hint_range(30.0, 200.0, 1) = 120.0; // Chiều cao cột
uniform float rong_cot : hint_range(5.0, 30.0, 0.5) = 13.0; // Nửa bề rộng cột
uniform float so_vong : hint_range(0.0, 7.0, 1) = 5.0; // Số vòng quấn
uniform float lech_mat : hint_range(0.0, 1.2, 0.01) = 0.4; // Lệch mặt phẳng
uniform float tan_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Tàn lửa

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.76, 0.20, 0.03); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.54, 0.14); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.93, 0.66); // Màu sáng
group_uniforms;

// ngọn lửa mềm: e là độ đặc, nong là độ nóng (0 đỏ sẫm, 1 trắng vàng)
vec4 lua_mem(float e,float nong,float duc){float a=smoothstep(0.02,0.62,e)*duc;vec3 c=mix(mix(toi,giua,smoothstep(0.08,0.46,nong)),sang,smoothstep(0.52,0.98,nong));return vec4(c*a,a*0.88);}
void fragment(){
	vec2 p=diem(UV);float R=ban_kinh*(0.45+0.55*ra(t/0.42)),env=1.0-muot(0.82,1.0,t),ev=bien(0.12,0.55);vec4 o=vec4(0.0),truoc=vec4(0.0);
	for(float i=0.0;i<7.0;i+=1.0){if(i>=so_vong)break;vec2 z=bam(i*4.3+hat_giong+1.0);vec2 u=xoay((i-(so_vong-1.0)*0.5)*lech_mat)*(p+vec2(0.0,R*0.16*(z.y-0.3)*2.0))/vec2(1.0,nghieng*(0.85+0.4*z.x));float Ri=R*(0.70+0.34*fract(i*0.618)),ru=length(u),s=fract(-atan(u.y,u.x)/PI2+t*1.3+i*0.31),dd=0.25+0.75*smoothstep(0.10,0.85,s)*(1.0-smoothstep(0.90,1.0,s)),b=(ru-Ri)/(1.1+2.0*dd),b2=(ru-Ri*0.955)/1.1;
		vec4 v=lop(min(exp(-b*b)*dd*1.15+exp(-b2*b2)*dd*0.55,1.0),toi,giua,sang,0.86)*ev;if(u.y<0.0)o=tren(v*0.65,o);else truoc=tren(v,truoc);}
	for(float i=0.0;i<6.0;i+=1.0){if(i>=so_cot)break;vec2 z=bam(i*3.1+hat_giong*3.0+5.0);float s0=0.50*i/so_cot,k=clamp((t-s0)/0.48,0.0,1.0);if(k<=0.0||k>=1.0)continue;float g=(0.36+i*0.382)*PI2;vec2 c=vec2(cos(g),sin(g)*nghieng)*ban_kinh*0.62,u=p-c;float H=cao_cot*(0.72+0.5*z.x)*ra(k/0.45),h=-u.y/max(H,1.0),mo=muot(0.0,0.10,k)*(1.0-muot(0.55,1.0,k)),W=rong_cot*(1.0-0.35*muot(0.5,1.0,k));
		float n=texture(nhieu,vec2(p.x*0.030+z.y,p.y*0.0040+t*1.3)).r,x=u.x/W,ngon=1.0-smoothstep(0.45,1.02,h+(0.5-n)*0.55+x*x*0.12),e=exp(-x*x*1.5)*ngon*smoothstep(-0.05,0.05,h)*(0.60+0.65*n);
		vec4 cot=lua_mem(e*1.05,e*1.15-0.28*h,0.86);vec2 d=u/vec2(1.0,0.42);float ch=exp(-dot(d,d)/(W*W*2.6))*(0.6+0.7*texture(nhieu,u*0.02+vec2(0.0,t)).r);cot=tren(cot,quang(ch*0.85,toi,giua,sang,0.70));cot*=mo;if(sin(g)>0.0)truoc=tren(cot,truoc);else o=tren(cot,o);}
	o=tren(truoc,o);
	if(tan_lua>0.0){float s=0.0;for(float i=0.0;i<20.0;i+=1.0){vec2 z=bam(i*2.7+3.0),z2=bam(i*4.9+1.0);float k=clamp((t-0.35*z2.x)/0.6,0.0,1.0);s+=dom(p-vec2((z.x-0.5)*R*1.8+sin(k*6.0+i)*4.0,R*0.45*(z.y*2.0-0.8)-k*70.0),1.1+1.3*z2.y)*sin(k*3.1416);}
		s=min(s*tan_lua,1.0);o=cong(o,vec4(mix(giua,sang,0.6)*s,s*0.6));}
	COLOR=cuoi(o*env)*COLOR.a;
}
