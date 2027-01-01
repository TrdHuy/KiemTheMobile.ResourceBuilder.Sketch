shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Gậy ánh sáng bay: một vệt thẳng mảnh, đầu đậm, đuôi tan, hạt sáng hoặc sợi khí ôm quanh. Lặp được.
group_uniforms Hinh;
uniform float mui : hint_range(20.0, 120.0, 1) = 62.0; // Đầu gậy cách tâm
uniform float nang : hint_range(-20.0, 50.0, 1) = 18.0; // Nâng lên
uniform float dai_gay : hint_range(20.0, 120.0, 1) = 70.0; // Gậy dài
uniform float day_gay : hint_range(0.5, 6.0, 0.1) = 2.2; // Gậy dày
uniform float dai_duoi : hint_range(30.0, 230.0, 1) = 142.0; // Đuôi dài
uniform float quang_rong : hint_range(3.0, 30.0, 0.5) = 17.0; // Quầng rộng
uniform float quang_dam : hint_range(0.0, 2.0, 0.01) = 1.0; // Quầng đậm
uniform float hat : hint_range(0.0, 2.0, 0.01) = 1.0; // Hạt sáng
uniform float soi : hint_range(0.0, 2.0, 0.01) = 0.0; // Sợi khí ôm gậy

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.70, 0.40, 0.06); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.76, 0.24); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.98, 0.70); // Màu sáng
uniform vec3 mau_duoi : source_color = vec3(0.80, 0.55, 0.14); // Màu đuôi
group_uniforms;

void fragment(){
	vec2 b=vec2(cos(huong),sin(huong)*0.77),v=normalize(b),n=vec2(-v.y,v.x),p=diem(UV)+vec2(0.0,nang)-b*mui;
	float s=-dot(p,v)/length(b),w=dot(p,n),h=clamp(s/dai_duoi,0.0,1.0),nx=texture(nhieu,vec2(s*0.011-t,w*0.02)).r;vec4 o=vec4(0.0);
	// quầng thuôn: tròn ở đầu, nhọn dần về đuôi
	float r=quang_rong*sqrt(max(1.0-h,0.0)),q=length(vec2(min(s-6.0,0.0),w))/max(r,0.6),e=exp(-q*q*1.5)*(1.0-smoothstep(0.35,1.0,h));
	o=vec4(mix(mau_duoi,mix(toi,giua,0.75),smoothstep(0.55,0.15,h)),0.55)*e*(0.40+0.26*nx)*quang_dam;
	// đuôi mảnh kéo sau gậy
	float dm=exp(-w*w/(day_gay*day_gay*0.7))*(1.0-smoothstep(0.30,1.0,h))*smoothstep(-1.0,2.0,s);o=cong(o,vec4(mix(mau_duoi,giua,smoothstep(0.7,0.3,h))*dm,dm*0.7)*0.75);
	// sợi khí phình hai bên rồi chụm về đầu gậy
	float g=0.0;for(float i=0.0;i<6.0;i+=1.0){vec2 z=bam(i*3.7+hat_giong);float x=clamp(s/(dai_gay*(0.7+0.5*z.x)),0.0,1.0),y=(i<3.0?1.0:-1.0)*quang_rong*(0.35+0.5*z.y)*sin(x*3.1416)*(0.8+0.2*sin(PI2*(t+z.x)));float k=w-y;g+=exp(-k*k*2.4)*step(0.0,s)*sin(x*3.1416)*(0.5+0.5*sin(PI2*(s/40.0-t+z.y)));}
	g=min(g*soi*0.8,1.0);o=cong(o,vec4(mix(giua,sang,0.6)*g,g*0.6));
	// gậy: thanh thẳng, lõi trắng
	float d=abs(w)-day_gay,a=(1.0-smoothstep(-0.6,0.8,d))*smoothstep(-0.8,0.6,s)*(1.0-smoothstep(dai_gay*0.55,dai_gay,s)),l=1.0-smoothstep(0.0,day_gay*0.8,abs(w));
	o=tren(vec4(mix(giua,sang,0.35+0.65*l),0.95)*a,o);
	// hạt sáng trôi ngược, dày ở gần đầu
	float f=0.0;if(hat>0.0){for(float i=0.0;i<46.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong),z2=bam(i*4.3+5.0);float c=fract(t+z2.x),x=2.0+z.x*z.x*dai_duoi*0.62+c*16.0,y=(z.y-0.5)*quang_rong*1.25*(1.0-x/dai_duoi);f+=dom(vec2(s-x,w-y),0.55+0.75*z2.y)*sin(c*3.1416);}f=min(f*hat,1.0);}
	o=cong(o,vec4(mix(giua,sang,0.7)*f,f*0.75));COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
