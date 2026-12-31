shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Xoáy nước hình thiên hà: các cánh xoắn tụ vào tâm, hạt sáng chạy theo cánh, có tinh thể bay quanh. Tắt "Hiện rồi tắt" để lặp.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 120.0, 1) = 72.0; // Bán kính
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.8; // Độ nghiêng
uniform float so_canh : hint_range(2.0, 6.0, 1) = 4.0; // Số cánh
uniform float do_xoan : hint_range(0.5, 6.0, 0.1) = 3.0; // Độ xoắn
uniform float canh_day : hint_range(0.0, 2.0, 0.01) = 1.0; // Cánh dày
uniform float suong : hint_range(0.0, 2.0, 0.01) = 1.0; // Sương nền
uniform float hat_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hạt sáng trên cánh
uniform float loi_sang : hint_range(0.0, 2.0, 0.01) = 0.8; // Lõi sáng
uniform float tinh_the : hint_range(0.0, 8.0, 1) = 0.0; // Tinh thể bay quanh
uniform float cot_sang : hint_range(0.0, 2.0, 0.01) = 0.0; // Cột sáng giữa
uniform float vao_ra : hint_range(0.0, 1.0, 1) = 1.0; // Hiện rồi tắt

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.10, 0.22, 0.74); // Màu đậm
uniform vec3 giua : source_color = vec3(0.22, 0.60, 1.0); // Màu chính
uniform vec3 sang : source_color = vec3(0.80, 0.96, 1.0); // Màu sáng
group_uniforms;

void fragment(){
	vec2 p=diem(UV),q=p/vec2(1.0,nghieng);float env=mix(1.0,bien(0.16,0.66),vao_ra),R=ban_kinh*mix(1.0,0.72+0.34*ra(t),vao_ra),r=length(q),g=atan(q.y,q.x),x=r/R;vec4 o=vec4(0.0);
	float n=texture(nhieu,xoay(t*PI2)*q*0.0075+0.3).r*0.6+texture(nhieu,xoay(-t*PI2)*q*0.016+0.6).r*0.4,mep=1.0-smoothstep(0.55,1.12,x+(n-0.5)*0.55);
	o=quang(mep*(0.22+0.75*n)*suong,toi,giua,sang,0.62);
	float pha=g*so_canh/PI2+do_xoan*so_canh/PI2*log(x+0.18)-t*so_canh,c=abs(fract(pha)-0.5)*2.0,rong=mix(0.16,0.42,x);
	float e=(1.0-smoothstep(0.0,rong,c))*smoothstep(0.06,0.22,x)*(1.0-smoothstep(0.80,1.05,x))*(0.55+0.7*n);o=tren(lop(e*canh_day,toi,giua,sang,0.80),o);
	if(hat_sang>0.0){float s=0.0;for(float i=0.0;i<42.0;i+=1.0){vec2 z=bam(i*7.3+hat_giong),z2=bam(i*4.7+3.0);float k=fract(z.y-t),xr=mix(0.10,1.05,k),ch=floor(z.x*so_canh),gg=(ch+0.5)/so_canh*PI2-do_xoan*log(xr+0.18)+(z2.x-0.5)*0.30;gg+=t*PI2;
			s+=dom(p-vec2(cos(gg),sin(gg)*nghieng)*xr*R,1.2+1.9*z2.y)*sin(k*3.1416);}
		s=min(s*hat_sang,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.3)*s,s*0.75));}
	float l=min(exp(-x*x*16.0)*loi_sang,1.0);o=tren(vec4(mix(sang,vec3(1.0),0.5)*l,l*0.75),o);
	if(cot_sang>0.0){float h=clamp(-p.y/(ban_kinh*1.6),0.0,1.0),b=p.x/(ban_kinh*0.13),m=(exp(-b*b)+0.5*exp(-pow(abs(p.x)-ban_kinh*0.22,2.0)*0.5))*step(p.y,2.0)*pow(1.0-h,1.4)*(0.7+0.5*n);o=tren(quang(min(m,1.1)*cot_sang,toi,giua,sang,0.70),o);}
	for(float i=0.0;i<8.0;i+=1.0){if(i>=tinh_the)break;
		float gg=i/tinh_the*PI2+t*PI2*0.5*vao_ra+t*PI2*(1.0-vao_ra);vec2 z=bam(i*3.9+1.0),k=p-vec2(cos(gg),sin(gg)*nghieng)*R*(0.98+0.10*z.x)+vec2(0.0,10.0+12.0*z.y);k=xoay(gg+z.x*3.0)*k;
		float d=max(abs(k.x)*0.95+abs(k.y)*0.55,abs(k.y))-8.5,a=1.0-smoothstep(-0.6,0.7,d),e2=clamp(0.45+k.x*0.075+0.25*step(0.0,k.y*0.5+k.x),0.0,1.0),qg=exp(-max(d,0.0)/5.0)*0.35;
		o=tren(vec4(giua*qg,qg*0.4),o);o=tren(vec4(mix(tong(e2,toi,giua,sang),vec3(1.0),(1.0-smoothstep(0.0,1.6,abs(d+1.2)))*0.6)*a,a*0.92),o);}
	COLOR=cuoi(o*env)*COLOR.a;
}
