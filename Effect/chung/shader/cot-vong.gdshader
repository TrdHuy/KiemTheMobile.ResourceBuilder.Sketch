shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Cột vòng khí: nhiều vòng mảnh chồng lên nhau dâng quanh người, thân dưới là dải khí đặc hơn.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 120.0, 1) = 74.0; // Bán kính vòng
uniform float nghieng : hint_range(0.2, 0.9, 0.01) = 0.50; // Độ dẹt vòng
uniform float cao : hint_range(20.0, 160.0, 1) = 122.0; // Chiều cao cột
uniform float so_vong : hint_range(4.0, 24.0, 1) = 17.0; // Số vòng
uniform float net_vong : hint_range(0.3, 3.0, 0.05) = 0.9; // Nét vòng dày
uniform float dai_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Dải khí dưới
uniform float hat : hint_range(0.0, 2.0, 0.01) = 1.0; // Hạt sáng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.03, 0.55, 0.05); // Màu dải khí
uniform vec3 giua : source_color = vec3(0.62, 0.92, 0.22); // Màu vòng trên
uniform vec3 sang : source_color = vec3(0.96, 1.0, 0.88); // Màu sáng
group_uniforms;

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,38.0);float len_=ra(t/0.40),tat=1.0-smoothstep(0.62,0.96,t),hien=smoothstep(0.02,0.12,t);vec4 o=vec4(0.0);
	// dải khí đặc ở phần dưới: ba vòng dày, thô
	for(float i=0.0;i<3.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong);vec2 e=(p+vec2((z.x-0.5)*22.0,2.0+i*24.0*len_))/vec2(1.0,nghieng);float a=atan(e.y,e.x),n=texture(nhieu,vec2(a*0.4775+t*(0.5+0.3*z.y)+z.x,i*0.3)).r,R=ban_kinh*(0.88+0.10*z.y)*(0.80+0.20*len_),d=(length(e)-R)/(9.0+9.0*n),k=exp(-d*d)*(0.30+0.95*n);
		o=cong(o,vec4(mix(toi,giua,0.28*k),0.72)*min(k*0.62*dai_khi,1.0)*hien*tat);
		float v=(length(e)-R+3.0*sin(a*3.0+i*2.0+t*6.0))/1.6,s=exp(-v*v)*smoothstep(0.56,0.76,n)*0.8;o=cong(o,vec4(mix(giua,sang,0.75),0.85)*s*0.9*hien*tat*dai_khi);}
	// vòng mảnh xếp tầng: mỗi vòng sáng một cung, vòng trên cùng hiện sau
	float g=0.0,w=0.0;for(float i=0.0;i<so_vong;i+=1.0){vec2 z=bam(i*3.7+hat_giong);float u=(i+0.5)/so_vong,ho=smoothstep(u*0.34,u*0.34+0.10,t)*(1.0-smoothstep(0.52+0.30*z.x,0.72+0.28*z.x,t));if(ho<=0.0)continue;
		vec2 e=(p+vec2((z.y-0.5)*20.0,u*cao*len_))/vec2(1.0,nghieng);float a=atan(e.y,e.x),cu=0.5+0.5*sin(a+z.x*PI2+t*5.0*(z.y>0.5?1.0:-1.0)),d=(length(e)-ban_kinh*(0.86+0.18*z.x))/net_vong,k=exp(-d*d*0.6)*(0.18+0.82*cu*cu)*ho;g+=k;w+=k*(z.y>0.45?1.0:0.0);}
	g=min(g,1.0);w=min(w,1.0);o=cong(o,vec4(mix(giua,sang,w*0.9),0.72)*g*0.88);
	float f=0.0;for(float i=0.0;i<22.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong),z2=bam(i*4.7+3.0);float b=z.x*PI2+t*2.0;f+=dom(p-vec2(cos(b),sin(b)*nghieng)*ban_kinh*(0.9+0.25*z2.x)+vec2(0.0,z.y*cao*len_+t*16.0),0.5+0.7*z2.y)*step(0.3,fract(z2.x*7.0+t*3.0));}
	f=min(f*hat,1.0)*hien*(1.0-smoothstep(0.80,1.0,t));o=cong(o,vec4(sang*f,f*0.8));COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
