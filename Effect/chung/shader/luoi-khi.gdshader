shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Lưỡi khí hình trăng khuyết bay theo hướng, kéo theo các lưỡi mờ và đuôi khí. Lặp được.

group_uniforms Hinh;
uniform float nua_cao : hint_range(10.0, 90.0, 1) = 40.0; // Nửa chiều cao lưỡi
uniform float day_luoi : hint_range(3.0, 50.0, 0.5) = 14.0; // Bề dày
uniform float do_cong : hint_range(0.0, 1.2, 0.01) = 0.6; // Độ cong
uniform float so_luoi : hint_range(1.0, 5.0, 1) = 1.0; // Số lưỡi
uniform float cach : hint_range(6.0, 50.0, 1) = 18.0; // Khoảng cách lưỡi
uniform float dai_duoi : hint_range(0.0, 160.0, 1) = 80.0; // Đuôi dài
uniform float duoi_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Đuôi khí
uniform float hao_quang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hào quang
uniform float chop_dau : hint_range(0.0, 2.0, 0.01) = 0.0; // Chớp ở đầu
uniform float tan_lua : hint_range(0.0, 2.0, 0.01) = 0.8; // Tàn lửa

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.78, 0.26, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.66, 0.14); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.97, 0.74); // Màu sáng
group_uniforms;

void fragment(){
	vec2 p=diem(UV),u=vec2(cos(huong),sin(huong)),n=vec2(-u.y,u.x),q=vec2(dot(p,u)-dai_duoi*0.25,dot(p,n));vec4 o=vec4(0.0);float H=nua_cao,hy=q.y/H,cg=do_cong*H*0.75*hy*hy;
	float n1=texture(nhieu,vec2(q.x*0.0045+t,q.y*0.015)).r*0.6+texture(nhieu,vec2(q.x*0.010+t*2.0,q.y*0.030+0.4)).r*0.4,x0=q.x+cg;
	// đuôi khí
	if(dai_duoi>0.0){float s=-x0/dai_duoi,b=hy/mix(0.92,0.55,clamp(s,0.0,1.0)),e=smoothstep(-0.02,0.06,s)*pow(max(1.0-s,0.0),1.3)*exp(-b*b*b*b*1.4)*(0.18+1.05*smoothstep(0.34,0.70,n1));o=tren(quang(e*duoi_khi,toi,giua,sang,0.74),o);}
	float hq=exp(-pow((x0+day_luoi*0.5)/(day_luoi*0.55*sqrt(max(1.0-hy*hy*0.75,0.05))+7.0),2.0))*exp(-pow(abs(hy)*0.98,6.0));o=tren(quang(hq*hao_quang*0.62,toi,giua,sang,0.52),o);
	for(float i=4.0;i>=0.0;i-=1.0){if(i>=so_luoi)continue;
		float co_=1.0-0.13*i,h=hy/co_,dh=max(1.0-h*h,0.0),xi=q.x+do_cong*H*0.75*h*h*co_+i*cach+sin(PI2*(t+i*0.3))*1.2*step(0.5,i),th=day_luoi*(1.0-0.14*i)*sqrt(dh),f=-xi/max(th,0.01);
		float d=min(-xi,xi+th),a=smoothstep(-0.7,0.9,d)*step(abs(h),1.0),e=(1.0-smoothstep(0.0,1.0,f))*0.85+0.22*n1,mo=pow(0.60,i);
		float bo=smoothstep(-2.0,-0.3,d)*step(abs(h),1.0)*dam()*0.55*mo;o=tren(vec4(toi*0.5*bo,bo),o);
		o=tren(vec4(mix(tong(e,toi,giua,sang),vec3(1.0),smoothstep(0.75,1.0,e)*0.6),1.0)*a*mix(1.0,0.35,smoothstep(0.35,1.0,f))*mo*0.95,o);}
	if(chop_dau>0.0){vec2 e=abs(q+vec2(day_luoi*0.5,0.0));float s=exp(-dot(e,e)/(H*H*0.05))+0.8*exp(-e.x*0.8-e.y*(2.6/H))+0.8*exp(-e.y*0.8-e.x*(2.6/H));s=min(s*chop_dau*(0.85+0.15*sin(PI2*t)),1.0);o=tren(vec4(mix(sang,vec3(1.0),0.6)*s,s*0.75),o);}
	if(tan_lua>0.0){float s=0.0;for(float i=0.0;i<16.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong),z2=bam(i*2.1+9.0);float k=fract(z.x+t);s+=dom(q-vec2(-k*(dai_duoi*1.05+20.0),(z.y-0.5)*H*1.7),1.0+1.3*z2.y)*sin(k*3.1416);}
		s=min(s*tan_lua,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.3)*s,s*0.7));}
	COLOR=cuoi(o)*COLOR.a;
}
