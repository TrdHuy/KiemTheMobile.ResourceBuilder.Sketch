shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Bàn tay lửa dựng đứng đẩy tới, lửa vụn bay ngược hướng đánh. Khuôn lưới 8 hướng (hàng) x 1 dáng. Lặp được.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float co_tay : hint_range(0.5, 1.6, 0.01) = 1.0; // Cỡ bàn tay
uniform float tay_dac : hint_range(0.1, 1.0, 0.01) = 0.9; // Độ đặc của tay
uniform float khoi_noi : hint_range(0.0, 1.5, 0.01) = 1.0; // Nét ngón và khối tay
uniform float lua_liem : hint_range(0.0, 1.5, 0.01) = 0.6; // Lửa liếm trên tay
uniform float dai_lua : hint_range(0.0, 80.0, 1) = 48.0; // Lửa sau tay dài
uniform float lua_duoi : hint_range(0.0, 2.0, 0.01) = 1.0; // Lửa sau tay đậm
uniform float roi_lua : hint_range(0.0, 1.0, 0.01) = 0.6; // Độ vụn của lửa
uniform float quang_tay : hint_range(0.0, 2.0, 0.01) = 0.8; // Quầng quanh tay
uniform float tan_lua : hint_range(0.0, 2.0, 0.01) = 0.8; // Tàn lửa

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.72, 0.24, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.60, 0.12); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.90, 0.46); // Màu sáng
group_uniforms;

const vec2 LUOI=vec2(1.0,8.0);
vec3 khuon(vec2 p,float hang){
	vec2 c=vec2(textureSize(vat,0))/LUOI,w=(p+vec2(0.0,5.0))*1.5/(c*co_tay)-vec2(0.0,7.5)/c+0.5;
	if(w.x<0.01||w.x>0.99||w.y<0.004||w.y>0.996)return vec3(0.0);
	return texture(vat,(vec2(0.0,hang)+w)/LUOI).rgb;
}

void fragment(){
	vec2 p=diem(UV),v=vec2(cos(huong),sin(huong)*0.77),n=normalize(vec2(-v.y,v.x));
	float hang=mod(floor((huong-PI2*0.25)/(PI2*0.125)+0.5)+16.0,8.0);
	vec2 r=vec2(dot(p,normalize(v)),dot(p,n));   // dọc và ngang hướng bay
	float n1=texture(nhieu,r*vec2(0.014,0.024)+vec2(t,0.0)).r,n2=texture(nhieu,r*vec2(0.036,0.058)+vec2(t,0.31)).r,nx=n1*0.5+n2*0.5;
	vec3 m=khuon(p,hang);float d=m.g<0.002?-16.0:(m.g-0.5)*32.0*co_tay;vec4 o=vec4(0.0);
	// lửa sau tay: bóng bàn tay kéo ngược hướng đánh, xòe ra và thưa dần
	float e=0.0,xe=max(dai_lua,1.0);
	for(float i=1.0;i<9.0;i+=1.0){float s=i/8.0;vec2 q=p+vec2(v.x,v.y*(v.y>0.0?0.45:0.85))*s*xe;q-=n*dot(q-vec2(0.0,-5.0),n)*s*0.10;
		float g=khuon(q,hang).g;e+=smoothstep(0.12,0.80,g)*(1.0-s)*0.34;}
	e=min(e,1.0);
	float n3=texture(nhieu,r*vec2(0.060,0.085)+vec2(t,0.13)).r,hat=n1*0.30+n2*0.42+n3*0.28,x=e*mix(1.0,clamp(0.74+(hat-0.5)*1.7,0.15,1.2),roi_lua);x*=x*0.5+0.55;   // thưa dần thành vụn lửa, không có mép cắt
	o=vec4(mix(mix(toi,giua,smoothstep(0.0,0.30,x)),sang,smoothstep(0.50,1.15,x)),0.58)*min(x*1.15*lua_duoi,1.0);
	// quầng mềm bám viền tay
	float hq=exp(-max(-d,0.0)*0.22)*smoothstep(-15.0,-8.0,d);o=tren(quang(hq*(0.46+0.12*nx)*quang_tay,toi,giua,sang,0.46),o);
	// bàn tay: khối sáng tối theo ngón, lửa chạy trong lòng, viền rực thay nét đen
	float a=smoothstep(-0.8,0.9,d),k=mix(0.72,smoothstep(-0.12,0.92,m.r),min(khoi_noi,1.0));k+=(k-0.6)*max(khoi_noi-1.0,0.0);
	float h=k*0.66+0.20+(nx-0.5)*lua_liem*0.6;vec3 c=mix(mix(toi,giua,smoothstep(0.02,0.46,h)),sang,smoothstep(0.52,1.05,h));
	float ria=(1.0-smoothstep(0.0,3.0,d))*a;c=mix(c,mix(giua,sang,0.35),ria*0.45);
	float day=a*tay_dac*1.0;o=tren(vec4(c*day,day*0.94),o);
	// tàn lửa trôi ngược, mỗi vòng lặp đi hết một đường
	float l=0.0;for(float i=0.0;i<12.0;i+=1.0){vec2 z=bam(i*3.7+hat_giong),z2=bam(i*5.3+2.0);float s=fract(t+z2.x);
		vec2 q=p-vec2(0.0,-5.0)+v*(14.0+s*(xe+12.0))-n*(z.x-0.5)*64.0;l+=dom(q,0.6+0.7*z.y)*(1.0-s)*smoothstep(0.0,0.15,s);}
	l=min(l*tan_lua,1.0);o=cong(o,vec4(mix(giua,sang,0.6)*l,l*0.7));
	COLOR=cuoi(net_chung(o,1.0,1.0,0.0))*COLOR.a;
}
