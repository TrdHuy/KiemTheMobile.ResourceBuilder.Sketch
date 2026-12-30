shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Hào quang ngọn lửa mềm ôm quanh người, chân có vòng cánh nhọn trên đất. Lặp được.

group_uniforms Hinh;
uniform float nua_rong : hint_range(15.0, 80.0, 1) = 32.0; // Nửa bề rộng
uniform float cao : hint_range(50.0, 240.0, 1) = 170.0; // Chiều cao
uniform float khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Khí
uniform float vien_khi : hint_range(0.0, 2.0, 0.01) = 0.6; // Viền khí
uniform float ban_kinh : hint_range(15.0, 90.0, 1) = 38.0; // Bán kính vòng chân
uniform float nghieng : hint_range(0.25, 1.0, 0.01) = 0.55; // Độ nghiêng
uniform float so_canh : hint_range(6.0, 30.0, 1) = 16.0; // Số cánh
uniform float vong_chan : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng chân
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 0.8; // Bụi sáng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.48, 0.11, 0.61); // Màu đậm
uniform vec3 giua : source_color = vec3(0.85, 0.41, 0.91); // Màu chính
uniform vec3 sang : source_color = vec3(1.00, 0.94, 1.00); // Màu sáng
group_uniforms;

void fragment(){
	// điểm đặt của hình là tâm vòng chân
	vec2 p=diem(UV);vec4 o=vec4(0.0);float h=(ban_kinh*nghieng*0.35-p.y)/cao,n=texture(nhieu,vec2(p.x*0.0095,p.y*0.0048+t)).r*0.6+texture(nhieu,vec2(p.x*0.021+0.4,p.y*0.0098+t*2.0)).r*0.4;
	float hinh=nua_rong*pow(max(sin(3.1416*pow(clamp(h,0.0,1.0),0.62)),0.0),0.75)*(1.0-0.35*clamp(h,0.0,1.0)),x=(p.x+(n-0.5)*9.0*clamp(h,0.0,1.0))/max(hinh,0.5),than=exp(-x*x*1.25)*smoothstep(0.0,0.10,h)*(1.0-smoothstep(0.35,1.0,h+(0.5-n)*0.16));
	o=quang(than*(0.58+0.42*n)*khi,toi,giua,sang,0.56);float b=(abs(x)-0.95)/0.22;o=tren(quang(exp(-b*b)*smoothstep(0.03,0.2,h)*(1.0-smoothstep(0.45,0.9,h))*(0.35+0.8*n)*vien_khi*0.8,toi,giua,sang,0.55),o);
	if(vong_chan>0.0){vec2 q=p/vec2(1.0,nghieng);float r=length(q)/ban_kinh,g=atan(q.y,q.x)-t*PI2/so_canh,a=abs(fract(g/PI2*so_canh)-0.5)*2.0,k=clamp((r-0.68)/0.44,0.0,1.0),w=0.70*sin(3.1416*pow(k,0.55)),e=(1.0-smoothstep(w-0.22,w+0.05,a))*step(0.68,r)*step(r,1.12);
		o=tren(quang(exp(-pow((r-0.72)/0.20,2.0))*0.7*vong_chan,toi,giua,sang,0.5),o);o=tren(lop(e*vong_chan,toi,giua,sang,0.85),o);o=tren(net_sang(abs(r-0.64)*ban_kinh*0.8,0.6,toi,giua,sang,0.8)*min(vong_chan,1.0),o);}
	if(bui_sang>0.0){float s=0.0;for(float i=0.0;i<20.0;i+=1.0){vec2 z=bam(i*3.1+7.0+hat_giong),z2=bam(i*4.3+3.0);float k=fract(z2.x+t);s+=dom(p-vec2((z.x-0.5)*nua_rong*2.0+sin(k*5.0+i)*3.0,ban_kinh*nghieng*0.5-k*cao*(0.5+0.4*z.y)),1.1+1.5*z2.y)*sin(k*3.1416);}
		s=min(s*bui_sang,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.4)*s,s*0.7));}
	COLOR=cuoi(o)*COLOR.a;
}
