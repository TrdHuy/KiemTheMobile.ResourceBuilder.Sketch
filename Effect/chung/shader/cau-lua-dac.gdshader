shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Quả cầu lửa đặc nổ ra: lõi vàng, vỏ trứng sáng, vầng khói lửa cuồn cuộn, dải lửa lượn quanh, mảnh vỡ văng, rồi vỡ thành khói.
group_uniforms Hinh;
uniform float rong : hint_range(15.0, 90.0, 1) = 45.0; // Nửa bề rộng cầu
uniform float cao : hint_range(15.0, 110.0, 1) = 64.0; // Nửa chiều cao cầu
uniform float loi : hint_range(0.0, 2.0, 0.01) = 1.0; // Lõi sáng
uniform float vo : hint_range(0.0, 2.0, 0.01) = 1.0; // Vỏ cầu
uniform float vang_khoi : hint_range(0.0, 2.0, 0.01) = 1.0; // Vầng khói lửa
uniform float rong_khoi : hint_range(1.0, 2.6, 0.01) = 2.15; // Vầng rộng
uniform float dai_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Dải lửa lượn
uniform float manh : hint_range(0.0, 2.0, 0.01) = 1.0; // Mảnh vỡ văng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.70, 0.24, 0.01); // Màu khói lửa
uniform vec3 giua : source_color = vec3(1.0, 0.52, 0.02); // Màu cầu
uniform vec3 sang : source_color = vec3(1.0, 0.92, 0.22); // Màu sáng
group_uniforms;

void fragment(){
	vec2 p=diem(UV);float no=0.52+0.48*ra(t/0.36),hien=smoothstep(-0.03,0.04,t),tan=smoothstep(0.70,0.90,t),het=1.0-smoothstep(0.88,1.0,t);vec4 o=vec4(0.0);
	vec2 tr=t*vec2(0.10,-0.16);float n1=texture(nhieu,p*0.0065+tr).r,n2=texture(nhieu,p*0.017-tr*1.4).r,n3=texture(nhieu,p*0.040+tr).r,nx=0.5+(n1*0.55+n2*0.30+n3*0.15-0.5)*0.8;
	vec2 e=p/(vec2(rong,cao)*no);float r=length(e),R=length(p)/(mix(rong,cao,0.62)*no);
	// vầng khói lửa: rìa cuộn như mây, đậm ở trong
	float k=R/rong_khoi+(0.5-nx)*0.42,m=1.0-smoothstep(0.55,1.0,k),dam_=mix(0.42,0.86,smoothstep(1.0,0.35,k))*mix(1.0,smoothstep(0.36,0.62,nx),tan);
	vec3 ck=mix(toi*0.85,giua,smoothstep(0.95,0.40,k+(0.5-n2)*0.22)*(1.0-tan*0.85));ck=mix(ck,vec3(0.42,0.36,0.27),tan*0.6);o=vec4(ck,0.80)*m*dam_*vang_khoi*(1.0-0.35*tan);
	// thân cầu: đốm sáng cháy bên trong, lõi vàng bung lúc đầu rồi dịu dần
	float a=(1.0-smoothstep(0.97,1.03,r))*(1.0-tan),nong=clamp((1.15-r)*0.75*mix(1.35,0.45,smoothstep(0.15,0.65,t))*loi+(nx-0.5)*1.1,0.0,1.0);
	vec3 c=mix(mix(giua,toi,0.25),mix(giua,sang,0.95),smoothstep(0.12,0.85,nong));c=mix(c,vec3(1.0,0.99,0.72),smoothstep(0.80,1.35,nong+0.45*(1.0-smoothstep(0.05,0.22,t))));o=tren(vec4(c,0.90)*a*0.86,o);
	float vien_=exp(-pow((r-0.97)*rong/2.2,2.0))+0.55*exp(-pow((r-0.80)*rong/1.5,2.0))*(1.0-smoothstep(0.25,0.55,t));vien_*=(1.0-tan)*vo;o=cong(o,vec4(mix(giua,sang,0.85)*vien_,vien_*0.8)*0.80);
	// dải lửa lượn quanh cầu, dày giữa mảnh hai đầu
	float d=0.0;for(float i=0.0;i<3.0;i+=1.0){vec2 z=bam(i*4.9+hat_giong+3.0);vec2 q=xoay((z.x-0.5)*1.3+i*0.42)*p/(vec2(1.36,0.40+0.46*z.y)*mix(rong,cao,0.5)*no);float g=atan(q.y,q.x),l=length(q),f=pow(max(0.5+0.5*cos(g-PI2*(t*0.9+z.y)),0.0),4.5);d+=exp(-pow((l-1.0)*24.0/(0.35+1.1*f),2.0))*f;}
	d=min(d*dai_lua,1.0)*(1.0-tan)*smoothstep(0.08,0.25,t);o=cong(o,vec4(mix(sang,vec3(1.0),0.35)*d,d*0.85));
	// mảnh vỡ: miếng dẹt sáng, văng ra và nhỏ dần
	float f=0.0;for(float i=0.0;i<30.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong),z2=bam(i*5.9+4.0);float g=z.x*PI2,b=(0.35+0.75*z.y)*cao*(0.55+1.35*ra(t*0.9));vec2 q=xoay(-(g+z2.x*3.0+t*2.0))*(p-vec2(cos(g),sin(g))*b);float co=mix(6.0,2.0,t)*(0.45+0.75*z2.y);f+=1.0-smoothstep(0.75,1.25,abs(q.x)/co+abs(q.y)/(co*0.5));}
	f=min(f,1.0)*manh;o=tren(vec4(mix(sang,vec3(1.0,1.0,0.86),1.0-smoothstep(0.1,0.6,t)),0.95)*f,o);
	COLOR=cuoi(net_chung(o*hien*het,1.0,1.0,1.0))*COLOR.a;
}
