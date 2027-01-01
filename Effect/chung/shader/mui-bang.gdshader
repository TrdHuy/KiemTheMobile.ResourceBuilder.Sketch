shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Mũi băng thon dài bay theo hướng, có vệt lạnh kéo sau, vòng khí quấn quanh thân và các vạch sáng dựng ngang. Lặp được, dùng cho 16 hướng.

group_uniforms Hinh;
uniform float dai_mui : hint_range(40.0, 200.0, 1) = 110.0; // Chiều dài
uniform float day_mui : hint_range(2.0, 24.0, 0.5) = 7.0; // Bề dày
uniform float duoi_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Vệt lạnh
uniform float vong_quan : hint_range(0.0, 2.0, 0.01) = 0.0; // Vòng khí quấn
uniform float ban_kinh_vong : hint_range(5.0, 40.0, 1) = 13.0; // Vòng khí to
uniform float vach_ngang : hint_range(0.0, 2.0, 0.01) = 0.0; // Vạch sáng ngang
uniform float cao_vach : hint_range(5.0, 40.0, 1) = 16.0; // Vạch sáng cao
uniform float hao_quang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hào quang
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 0.8; // Bụi sáng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.11, 0.30, 0.75); // Màu đậm
uniform vec3 giua : source_color = vec3(0.35, 0.77, 0.98); // Màu chính
uniform vec3 sang : source_color = vec3(0.92, 0.98, 1.00); // Màu sáng
group_uniforms;

void fragment(){
	vec2 p=diem(UV),u_=vec2(cos(huong),sin(huong)),q=vec2(dot(p,u_),dot(p,vec2(-u_.y,u_.x)));float L=dai_mui*0.5,x=q.x/L;vec4 o=vec4(0.0),truoc=vec4(0.0);   // x = 1 là đầu mũi
	float n=texture(nhieu,vec2(q.x*0.0048+t,q.y*0.020)).r*0.6+texture(nhieu,vec2(q.x*0.011+t*2.0,q.y*0.040+0.4)).r*0.4;
	float be=day_mui*(1.5+0.5*x)*mix(1.0,0.30,smoothstep(0.05,1.0,x)),y=(q.y+(n-0.5)*day_mui*1.4*(1.0-smoothstep(-0.9,0.4,x)))/be,doc_=smoothstep(-1.15,0.35,x)*(1.0-smoothstep(0.60,1.08,x));
	o=quang(exp(-y*y*0.55)*doc_*(0.35+0.85*n)*hao_quang*0.85,toi,giua,sang,0.56);o=tren(lop(exp(-y*y*2.4)*doc_*(1.0-smoothstep(0.2,0.8,x))*smoothstep(0.32,0.62,n)*duoi_khi*1.1,toi,giua,sang,0.78),o);
	// vòng vuông góc hướng bay: bay ngang thì thấy thành vạch, bay dọc thì thấy thành vòng dẹt
	if(vach_ngang>0.0){vec2 N=vec2(-u_.y,u_.x*0.92);for(float i=0.0;i<5.0;i+=1.0){vec2 z=bam(i*3.7+hat_giong+1.0);float k=fract(i/5.0-t+0.08*z.x),X=mix(-0.95,0.62,k),Rv=cao_vach*(0.62+0.45*z.y)*(0.6+0.4*k);vec2 c=u_*X*L;if(length(p-c)>Rv*1.2+16.0)continue;float d=99.0,sau=0.0;vec2 a0=c+N*Rv;for(float m=1.0;m<15.0;m+=1.0){float f=m/14.0*PI2;vec2 b0=c+Rv*(cos(f)*N+sin(f)*vec2(0.0,0.40));d=min(d,doan(p,a0,b0));a0=b0;}
		o=tren(net_sang(d,0.7,toi,giua,sang,1.0)*sin(k*3.1416)*min(vach_ngang,1.0)*0.9,o);}}
	if(vong_quan>0.0)for(float i=0.0;i<3.0;i+=1.0){float k=fract(i/3.0+1.0-t),X=mix(-0.55,0.55,k),Rv=ban_kinh_vong*(1.0-0.45*k);vec2 e=vec2(q.x-X*L,q.y)/vec2(0.42,1.0);float d=abs(length(e)-Rv)*0.7;vec4 v=net_sang(d,0.7,toi,giua,sang,1.0)*min(vong_quan,1.0)*sin(k*3.1416);if(e.x<0.0)o=tren(v*0.6,o);else truoc=tren(v,truoc);}
	// thân mũi: nhọn hai đầu, sống giữa sáng
	float h=clamp((x+0.55)/1.55,0.0,1.0),w=day_mui*0.5*pow(sin(3.1416*pow(h,1.7)),0.8)*step(-0.55,x)*step(x,1.0),dn=abs(q.y)-w,a=(1.0-smoothstep(-0.6,0.7,dn))*step(0.15,w),bo=(1.0-smoothstep(0.6,2.0,dn))*step(0.15,w)*dam()*0.4;
	o=tren(vec4(toi*0.6*bo,bo),o);float loe=exp(-pow((x-mix(-0.8,1.2,t))*4.0,2.0));vec3 c=mix(mix(giua,sang,0.45),vec3(1.0),clamp((q.y*(u_.x<0.0?1.0:-1.0)>0.0?0.75:0.30)+loe*0.3,0.0,1.0));o=tren(vec4(c*a,a*0.95),o);o=tren(truoc,o);
	if(bui_sang>0.0){float s=0.0;for(float i=0.0;i<14.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong),z2=bam(i*2.1+9.0);float k=fract(z.x+t);s+=dom(q-vec2(mix(0.6,-1.05,k)*L,(z.y-0.5)*day_mui*(1.2+2.2*k)),0.9+1.2*z2.y)*sin(k*3.1416);}
		s=min(s*bui_sang,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.4)*s,s*0.7));}
	COLOR=cuoi(o)*COLOR.a;
}
