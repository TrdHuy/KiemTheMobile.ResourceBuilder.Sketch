shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Chuỗi sóng chưởng: lưỡi khí cong đi đầu, các lớp sóng mờ dần nối sau, lõi chớp và vệt gió dọc. Lặp được.
group_uniforms Hinh;
uniform float mui : hint_range(10.0, 100.0, 1) = 56.0; // Lưỡi đầu cách tâm
uniform float nang : hint_range(-20.0, 50.0, 1) = 17.0; // Nâng lên
uniform float nua_cao : hint_range(12.0, 70.0, 1) = 34.0; // Nửa chiều cao lưỡi
uniform float cong_ : hint_range(0.05, 0.9, 0.01) = 0.42; // Độ cong
uniform float so_lop : hint_range(1.0, 6.0, 1) = 5.0; // Số lớp sóng
uniform float cach : hint_range(8.0, 34.0, 0.5) = 20.0; // Khoảng cách lớp
uniform float loi_chop : hint_range(0.0, 2.0, 0.01) = 1.0; // Lõi chớp
uniform float vet_gio : hint_range(0.0, 2.0, 0.01) = 1.0; // Vệt gió
uniform float quang_ngoai : hint_range(0.0, 2.0, 0.01) = 1.0; // Quầng cam

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.80, 0.22, 0.0); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.62, 0.04); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.96, 0.56); // Màu sáng
group_uniforms;

void fragment(){
	vec2 b=vec2(cos(huong),sin(huong)*0.77),v=normalize(b),n=vec2(-v.y,v.x),p=diem(UV)+vec2(0.0,nang)-b*mui;float s=-dot(p,v)/length(b),w=dot(p,n)/mix(1.0,0.88,abs(v.y));
	float nx=texture(nhieu,vec2(s*0.013-t,w*0.016)).r,h=clamp(s/(cach*so_lop),0.0,1.0),y=w/nua_cao,bao=1.0-smoothstep(0.55,1.08,abs(y));vec4 o=vec4(0.0);
	float hq=exp(-pow(length(vec2(min(s+2.0,0.0)*2.7,w))/(nua_cao*(1.02-0.35*h)),2.0)*1.3)*(1.0-smoothstep(0.25,1.0,h));o=vec4(mix(toi,giua,0.30*hq),0.55)*hq*(0.45+0.5*nx)*quang_ngoai;
	float vg=0.0;for(float i=0.0;i<9.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong);float k=w-(z.x-0.5)*nua_cao*1.75;vg+=exp(-k*k*2.6)*smoothstep(4.0,20.0,s)*(1.0-smoothstep(0.5,1.15,s/(cach*so_lop*(0.8+0.5*z.y))))*(0.4+0.6*sin(PI2*(s/60.0-t+z.y))*0.5+0.3);}
	vg=min(vg*vet_gio*0.55,1.0);o=cong(o,vec4(giua*vg,vg*0.5));
	// lớp sóng trôi lùi về sau, một vòng lặp đi đúng một khoảng cách
	for(float i=0.0;i<so_lop+1.0;i+=1.0){float u=i==0.0?0.0:(i-1.0+t)*cach+cach*0.30,m=u/(cach*so_lop),co=nua_cao*(1.0-0.30*m),e=w/co,x=s-u-cong_*co*(1.0-sqrt(max(1.0-e*e,0.0)))*1.15;if(abs(e)>1.0)continue;
		float day=mix(9.0,5.0,m)*(1.0-e*e)+0.4,a=smoothstep(-1.4,0.2,x)*(1.0-smoothstep(0.0,day*2.1,x))*sqrt(1.0-e*e)*(i==0.0?1.0:(1.0-m)*0.95*smoothstep(0.0,0.12,m)),l=(1.0-smoothstep(0.0,day*0.9,x))*(1.0-m);
		o=cong(o,vec4(mix(mix(toi,giua,smoothstep(0.0,0.5,a)),mix(sang,vec3(1.0),0.4*(1.0-m)),l*smoothstep(0.35,1.0,a)),0.85)*a);}
	// lõi chớp sau lưỡi đầu và tia sáng ngang thân
	vec2 q=vec2(s-15.0,w);float c=exp(-dot(q,q)/(70.0+22.0*sin(PI2*t)))+0.40*exp(-abs(q.x)*1.1-abs(q.y)*0.055)*exp(-q.y*q.y/900.0);c=min(c*loi_chop,1.0);o=cong(o,vec4(mix(giua,mix(sang,vec3(1.0),0.6),c),0.9)*c);
	float f=0.0;for(float i=0.0;i<30.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong),z2=bam(i*5.1+3.0);float k=fract(t+z2.x);f+=dom(vec2(s-6.0-z.x*cach*so_lop*0.7-k*14.0,w-(z.y-0.5)*nua_cao*1.5),0.55+0.6*z2.y)*sin(k*3.1416);}
	f=min(f,1.0);o=cong(o,vec4(sang*f,f*0.7));COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
