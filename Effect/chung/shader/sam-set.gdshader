shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Sét đánh từ trên trời xuống điểm đặt, có nhánh, chớp và vòng sóng trên mặt đất.

group_uniforms Hinh;
uniform float cao_set : hint_range(80.0, 500.0, 1) = 460.0; // Chiều cao tia sét
uniform float day_set : hint_range(0.6, 6.0, 0.1) = 2.2; // Bề dày
uniform float gay_khuc : hint_range(4.0, 80.0, 1) = 26.0; // Độ gãy khúc
uniform float so_tia : hint_range(1.0, 4.0, 1) = 1.0; // Số tia
uniform float xoe : hint_range(0.0, 120.0, 1) = 0.0; // Độ xòe chân
uniform float nhanh_phu : hint_range(0.0, 1.5, 0.01) = 1.0; // Nhánh phụ
uniform float chop_dat : hint_range(0.0, 2.0, 0.01) = 1.0; // Chớp mặt đất
uniform float vong_dat : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng sóng mặt đất
uniform float ban_kinh : hint_range(10.0, 90.0, 1) = 34.0; // Bán kính mặt đất
uniform float manh_vang : hint_range(0.0, 2.0, 0.01) = 1.0; // Mảnh văng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.16, 0.12, 0.72); // Màu đậm
uniform vec3 giua : source_color = vec3(0.36, 0.44, 1.0); // Màu chính
uniform vec3 sang : source_color = vec3(0.86, 0.92, 1.0); // Màu sáng
group_uniforms;

void fragment(){
	vec2 p=diem(UV),q=p/vec2(1.0,0.55);float r=length(q),R=ban_kinh,k=floor(t*7.0),f=fract(t*7.0);vec4 o=vec4(0.0);
	float song=1.0-muot(0.62,0.90,t),nhay=(0.62+0.38*(1.0-f))*muot(0.0,0.05,t)*song;
	float no=ra(t/0.55),a=(r-R*(0.35+0.65*no))/(R*0.085),n=texture(nhieu,vec2(atan(q.y,q.x)*0.4775,t*0.4)).r;
	o=lop(exp(-a*a)*(0.62+0.7*n)*vong_dat,toi,giua,sang,0.80)*(1.0-muot(0.50,0.92,t));
	float ch=min(exp(-r*r/(R*R*0.20))*1.1,1.0)*chop_dat*nhay;ch=min(ch,1.0);o=tren(vec4(mix(giua,vec3(1.0),0.75)*ch,ch*0.80),o);
	if(p.y>-cao_set-40.0){for(float j=0.0;j<4.0;j+=1.0){if(j>=so_tia)break;
		vec2 z=bam(j*3.7+k*2.9+hat_giong*7.0),b=vec2((j-(so_tia-1.0)*0.5)/max(so_tia-1.0,1.0)*xoe,(z.y-0.5)*xoe*0.15),a0=vec2((z.x-0.5)*40.0+b.x*0.35,-cao_set);
		float c=max(1.0,cao_set/190.0),d=tia_set_d(p/c,a0/c,b/c,k*5.0+j*11.0+hat_giong,gay_khuc/c)*c,len=1.0+0.25*(z.y-0.5);
		float qg=exp(-max(d,0.0)/(day_set*4.0+2.0))*0.40/so_tia;o=tren(vec4(giua*qg,qg*0.40)*nhay,o);
		if(nhanh_phu>0.0){float d2=99.0;for(float i=0.0;i<4.0;i+=1.0){vec2 y=bam(i*5.3+k*1.7+j*2.0+hat_giong);float h=0.15+0.20*i;vec2 m=mix(a0,b,h);d2=min(d2,tia_set_d(p/c,m/c,(m+vec2((y.x<0.5?-1.0:1.0)*(24.0+34.0*y.y),cao_set*(0.10+0.08*y.x)))/c,i*3.0+k*7.0+j,gay_khuc*0.55/c)*c);}
			o=tren(net_sang(d2,day_set*0.42,toi,giua,sang,1.0)*nhay*min(nhanh_phu,1.0)*0.85,o);}
		o=tren(net_sang(d,day_set*len,toi,giua,sang,1.0)*nhay,o);}}
	if(manh_vang>0.0){float s=0.0;for(float i=0.0;i<20.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong*3.0),z2=bam(i*4.1+2.0);float g=z.x*PI2,v=clamp((t-0.06-0.35*z2.x)/0.45,0.0,1.0);s+=dom(p-vec2(cos(g),sin(g)*0.55)*R*(0.2+0.95*z.y)*v+vec2(0.0,(v-v*v)*70.0*z2.y),1.1+1.4*z2.y)*step(0.001,v)*(1.0-v);}
		s=min(s*manh_vang,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.4)*s,s*0.7));}
	COLOR=cuoi(o)*COLOR.a;
}
