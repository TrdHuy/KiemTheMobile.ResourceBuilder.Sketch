shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Thiên thạch từ trời lao thẳng xuống: đá cháy đen nứt lửa vừa rơi vừa lăn, lửa bị gió xé ngược thành đuôi dài, vệt gió và tàn lửa vút qua hai bên.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float dau : hint_range(20.0, 80.0, 1) = 46.0; // Cỡ đá
uniform float quang_roi : hint_range(0.0, 90.0, 1) = 44.0; // Quãng rơi trong hình
uniform float vet_gio : hint_range(0.0, 2.0, 0.01) = 1.0; // Vệt gió
uniform float duoi_khoi : hint_range(0.0, 2.0, 0.01) = 1.0; // Đuôi khói lửa
uniform float tan_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Tàn lửa

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.70, 0.13, 0.01); // Màu lửa đậm
uniform vec3 giua : source_color = vec3(1.0, 0.47, 0.04); // Màu lửa
uniform vec3 sang : source_color = vec3(1.0, 0.88, 0.34); // Màu sáng
uniform vec3 mau_than : source_color = vec3(0.10, 0.03, 0.02); // Màu đá cháy
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// thiên thạch: p tính từ tâm đá, đuôi về phía y âm; rong là bề ngang đầu; dang 0..3 là dáng lăn; troi là quãng gió đã thổi qua
vec4 da_chay(vec2 p,float rong,float dang,float troi){
	const float T=0.52620;float co=250.0/rong;vec2 q=p*co;if(abs(q.x)>150.0||q.y>150.0||q.y<-800.0)return vec4(0.0);
	float cx=dang<0.5?197.0:(dang<1.5?572.0:(dang<2.5?957.0:1342.0));vec2 w=0.5+(vec2(cx,792.0)+q-vec2(769.5,479.0))*T/vec2(768.0,512.0),s=vec2(0.25*co*T)/vec2(768.0,512.0);
	vec4 k=(texture(vat,w+s)+texture(vat,w-s)+texture(vat,w+vec2(s.x,-s.y))+texture(vat,w+vec2(-s.x,s.y)))*0.25;float d=(k.g-0.5)*48.0/(co*T),e=k.r;
	float da=1.0-smoothstep(0.86,1.06,length(q/vec2(104.0,138.0))),cao_=clamp(-q.y/780.0,0.0,1.0),soc=min_hat(vec2(p.x/1.7+dang*9.0,(p.y+troi)/26.0))*0.6+min_hat(vec2(p.x/3.6+4.0,(p.y+troi*0.8)/14.0))*0.4;
	// lửa ở đuôi bị gió xé thành sọc dọc, càng xa đá càng rách
	float nong=e*1.12+(soc-0.5)*mix(0.30,0.75,cao_)-cao_*0.22,a=smoothstep(-0.6,0.5,d)*max(da,smoothstep(0.10,0.34,nong+0.05));
	vec3 lua_=mix(mix(toi*0.8,giua,smoothstep(0.12,0.46,nong)),sang,smoothstep(0.55,0.98,nong));
	vec3 than=mix(mau_than,mix(mau_than,toi,0.55),smoothstep(0.08,0.42,e));than=mix(than,mix(toi*0.9,giua,smoothstep(0.10,0.55,e+(soc-0.5)*0.7)),0.0*(1.0-smoothstep(10.0,95.0,q.y)));
	vec3 m=mix(lua_,than,da*(1.0-smoothstep(0.40,0.60,e)));
	// mũi lao phía trước cháy đen, chỉ còn quầng đỏ quanh mép
	float mui=smoothstep(40.0,122.0,q.y+abs(q.x)*0.18);m=mix(m,mix(mau_than,toi,smoothstep(0.45,1.0,e)*0.80),mui*0.92);
	return vec4(m,1.0)*a;
}

void fragment(){
	float y0=92.0-quang_roi*(1.0-t)*(1.0-0.35*t);vec2 p=diem(UV)-vec2(0.0,y0);float troi=t*520.0;vec4 o=vec4(0.0);
	// khói lửa rách sau đuôi: dải hẹp dần, sọc kéo dọc theo hướng rơi
	float c=clamp(-p.y/(dau*4.6),0.0,1.0),be=dau*mix(0.44,0.20,c),n=may(vec2(p.x/6.5,(p.y+troi)/19.0)),n2=min_hat(vec2(p.x/2.4+7.0,(p.y+troi*1.1)/13.0)),x=(p.x+(n-0.5)*dau*0.55*c)/be;
	float m=(1.0-smoothstep(0.55,1.15,abs(x)+(0.5-n2)*0.8))*smoothstep(0.0,-dau*0.5,p.y)*(1.0-smoothstep(0.72,1.0,c))*smoothstep(mix(0.18,0.50,c),mix(0.42,0.66,c),n*0.6+n2*0.4),h=(1.0-c)*0.85+(n2-0.5)*0.7;
	o=vec4(mix(mix(mau_than*1.7,toi,smoothstep(0.05,0.35,h)),giua,smoothstep(0.35,0.80,h)),1.0)*m*mix(0.85,0.40,c)*min(duoi_khoi,1.0);
	// quầng nóng quanh đá, dồn về phía sau
	vec2 qh=vec2(p.x,p.y<0.0?p.y*0.42:p.y*1.15);o=cong(o,vec4(mix(toi,giua,0.6),0.45)*exp(-dot(qh,qh)/(dau*dau*0.42))*0.42);
	// vệt gió: nét dọc mảnh, vút ngược lên hai bên
	float g=0.0;for(float i=0.0;i<11.0;i+=1.0){vec2 z=bam(i*3.9+hat_giong),z2=bam(i*6.1+2.0);float ben=i<5.5?-1.0:1.0,k=fract(z.y+t*2.6),L=dau*(0.55+0.95*z2.x),xx=ben*dau*(0.40+0.42*z.x)*(1.0-0.35*k),yy=dau*0.7-k*dau*4.0,u=(p.y-yy)/L;g+=exp(-pow((p.x-xx)/(0.55+0.5*z2.y),2.0))*smoothstep(0.0,0.18,u)*(1.0-smoothstep(0.25,1.0,u))*sin(k*3.1416);}
	o=cong(o,vec4(mix(giua,sang,0.55),0.7)*min(g,1.0)*0.62*vet_gio);
	o=tren(da_chay(p,dau*1.10,mod(floor(t*11.5),4.0),troi),o);
	float f=0.0;for(float i=0.0;i<16.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong+5.0),z2=bam(i*4.3+1.0);float k=fract(z.x+t*2.0);vec2 u=p-vec2((z.y-0.5)*dau*(0.75+0.75*k),dau*0.25-k*dau*3.6);f+=exp(-(u.x*u.x+u.y*u.y*0.07)/(0.55+0.8*z2.x))*(1.0-k)*smoothstep(0.0,0.1,k);}
	o=cong(o,vec4(sang,0.9)*min(f,1.0)*0.95*tan_lua);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
