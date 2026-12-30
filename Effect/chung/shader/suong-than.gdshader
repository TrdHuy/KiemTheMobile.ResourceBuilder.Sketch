shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Màn sương mỏng ôm quanh người, có nét gió lượn và sao lấp lánh. Lặp được.

group_uniforms Hinh;
uniform float nua_rong : hint_range(20.0, 90.0, 1) = 42.0; // Nửa bề rộng
uniform float nua_cao : hint_range(30.0, 120.0, 1) = 68.0; // Nửa chiều cao
uniform float suong : hint_range(0.0, 2.0, 0.01) = 1.0; // Sương
uniform float net_gio : hint_range(0.0, 2.0, 0.01) = 1.0; // Nét gió
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao lấp lánh

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.46, 0.54, 0.62); // Màu đậm
uniform vec3 giua : source_color = vec3(0.78, 0.86, 0.92); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 1.0); // Màu sáng
group_uniforms;

void fragment(){
	vec2 p=diem(UV),q=p/vec2(nua_rong,nua_cao);vec4 o=vec4(0.0);
	float n=texture(nhieu,vec2(p.x*0.0085,p.y*0.0060+t)).r*0.6+texture(nhieu,vec2(p.x*0.017+0.4,p.y*0.012+t*2.0)).r*0.4,r=length(q)+(n-0.5)*0.55;
	float e=(1.0-smoothstep(0.55,1.0,r))*(0.25+0.85*n)*(0.55+0.45*smoothstep(0.1,0.8,length(q)));o=quang(e*suong*0.62,toi,giua,sang,0.46);
	for(float i=0.0;i<3.0;i+=1.0){float ng=(i-1.0)*0.55;vec2 u=xoay(-ng)*(p+vec2(0.0,nua_cao*(0.45-0.42*i)))/vec2(1.0,0.42);float R=nua_rong*(0.88-0.10*i),ru=length(u),gu=atan(u.y,u.x),s=fract(-gu/PI2+t+i*0.37),dd=smoothstep(0.55,0.88,s)*(1.0-smoothstep(0.88,1.0,s)),b=(ru-R)/(0.5+1.8*dd);
		o=tren(lop(exp(-b*b)*dd*1.05*net_gio,toi,giua,sang,0.92)*step(0.02,dd),o);}
	float s=0.0;for(float i=0.0;i<16.0;i+=1.0){vec2 z=bam(i*3.9+2.0),z2=bam(i*2.7+6.0);float gg=z.x*PI2;vec2 c=vec2(cos(gg)*nua_rong,sin(gg)*nua_cao)*sqrt(z.y)*0.85,e2=abs(p-c);float nh=pow(0.5+0.5*sin(PI2*(t+z2.x)),2.0);s+=(exp(-dot(e2,e2)*0.5)+0.85*exp(-e2.x*1.1-e2.y*0.20)+0.85*exp(-e2.y*1.1-e2.x*0.20))*nh*(0.45+0.6*z2.y);}
	s=min(s*sao,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.5)*s,s*0.8));
	COLOR=cuoi(o)*COLOR.a;
}
