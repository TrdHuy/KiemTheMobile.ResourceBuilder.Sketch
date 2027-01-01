shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Bàn tay lửa đập trúng: cùng khuôn và cách tô với ban-tay-lua, lòng bàn tay nhìn thẳng, tia nổ quanh tay, lửa bốc lên rồi tan theo mảng.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float co_tay : hint_range(0.5, 1.6, 0.01) = 1.0; // Cỡ bàn tay
uniform float tay_dac : hint_range(0.1, 1.0, 0.01) = 0.9; // Độ đặc của tay
uniform float khoi_noi : hint_range(0.0, 1.5, 0.01) = 1.0; // Nét ngón và khối tay
uniform float lua_liem : hint_range(0.0, 1.5, 0.01) = 0.6; // Lửa liếm trên tay
uniform float lua_boc : hint_range(0.0, 3.0, 0.01) = 1.2; // Lửa bốc lên
uniform float chop_no : hint_range(0.0, 3.0, 0.01) = 1.2; // Tia lúc nổ
uniform float quang_tay : hint_range(0.0, 2.0, 0.01) = 0.8; // Quầng quanh tay
uniform float tan_lua : hint_range(0.0, 3.0, 0.01) = 1.0; // Tàn lửa

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.72, 0.24, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.60, 0.12); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.90, 0.46); // Màu sáng
group_uniforms;

const vec2 LUOI=vec2(1.0,8.0);
vec2 khuon(vec2 p){   // hàng 0 của khuôn: lòng bàn tay nhìn thẳng
	vec2 c=vec2(textureSize(vat,0))/LUOI,w=p*1.5/(c*co_tay)-vec2(0.0,7.5)/c+0.5;
	if(w.x<0.01||w.x>0.99||w.y<0.004||w.y>0.996)return vec2(0.0);
	return texture(vat,w/LUOI).rg;
}

void fragment(){
	vec2 p=diem(UV),q=p/(mix(1.42,1.18,ra(t/0.24))+t*0.05);   // đập to rồi thu về
	float r=length(p),a=atan(p.y,p.x);vec4 o=vec4(0.0);
	float n1=texture(nhieu,q*vec2(0.014,0.010)+vec2(0.0,t*0.9)).r,n2=texture(nhieu,q*vec2(0.036,0.026)+vec2(0.31,t*1.4)).r,nx=n1*0.5+n2*0.5;
	float tat=1.0-muot(0.72,1.0,t),ch=smoothstep(-0.16,0.14,n1*0.6+n2*0.4+0.12-muot(0.46,1.0,t)*1.0);   // tan theo mảng
	// quầng nền và tia nổ: hai nhiễu lặp 7 và 11 lần quanh vòng nên tia không đều nhau
	o=vec4(giua,0.35)*exp(-r*r/3000.0)*0.26*muot(0.0,0.06,t)*(1.0-muot(0.30,0.90,t))*quang_tay;
	float tia=clamp(texture(nhieu,vec2(a*1.11408,0.31)).r*texture(nhieu,vec2(a*1.75070,0.67)).r*2.6-0.12,0.0,1.0),R=mix(28.0,58.0,ra(t/0.45));
	float s=tia*exp(-pow((r-R*0.72)/(R*0.34),2.0))*(1.0-muot(0.14,0.52,t))*muot(0.0,0.06,t)*chop_no;o=cong(o,vec4(mix(giua,sang,0.45),0.45)*min(s*0.62,0.8));
	// lửa bốc lên từ bàn tay
	float l=0.0;for(float i=1.0;i<8.0;i+=1.0){float w=texture(nhieu,vec2(q.x*0.017,q.y*0.009+t*1.2+i*0.04)).r;l+=smoothstep(0.20,0.75,khuon(q+vec2((w-0.5)*13.0,i*5.0)).g)*smoothstep(0.34+i*0.035,0.78,w)*(1.0-i*0.12);}
	l=min(l*0.55*lua_boc,1.0)*muot(0.0,0.10,t)*(1.0-muot(0.50,0.92,t));o=tren(vec4(mix(mix(toi,giua,smoothstep(0.0,0.35,l)),sang,smoothstep(0.55,1.1,l)),0.62)*l,o);
	// bàn tay: cùng cách tô với lúc bay
	vec2 m=khuon(q+vec2(n1-0.5,n2-0.5)*7.0*muot(0.35,1.0,t));float d=m.g<0.002?-16.0:(m.g-0.5)*32.0*co_tay;
	float hq=exp(-max(-d,0.0)*0.22)*smoothstep(-15.0,-8.0,d)*ch*tat;o=tren(quang(hq*(0.46+0.12*nx)*quang_tay,toi,giua,sang,0.46),o);
	float b=smoothstep(-0.8,0.9,d),k=mix(0.72,smoothstep(-0.12,0.92,m.r),min(khoi_noi,1.0));k+=(k-0.6)*max(khoi_noi-1.0,0.0);
	float loe=1.0-muot(0.02,0.30,t),h=k*0.66+0.20+(nx-0.5)*lua_liem*0.6+loe*0.12-muot(0.45,0.95,t)*0.30;vec3 c=mix(mix(toi,giua,smoothstep(0.02,0.46,h)),sang,smoothstep(0.52,1.05,h));
	c=mix(c,vec3(1.0,0.97,0.82),loe*0.55*smoothstep(0.62,1.0,h));float ria=(1.0-smoothstep(0.0,3.0,d))*b;c=mix(c,mix(giua,sang,0.35),ria*0.45);
	float chay=(1.0-smoothstep(0.55,1.0,ch))*smoothstep(0.02,0.4,ch);c=mix(c,sang,chay*0.6);   // mép mảng đang cháy sáng lên
	float day=b*tay_dac*ch*tat;o=tren(vec4(c*day,day*0.94),o);
	// tàn lửa bay lên
	float f=0.0;for(float i=0.0;i<18.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong),z2=bam(i*5.7+2.0);float s0=0.08+z2.x*0.42,u=clamp((t-s0)/(1.0-s0),0.0,1.0);
		f+=step(s0,t)*sin(u*3.1416)*dom(p-vec2((z.x-0.5)*58.0+(z2.y-0.5)*40.0*u,(z.y-0.4)*58.0-46.0*u*(0.5+z2.x)),0.8+0.8*z.y);}
	f=min(f*tan_lua,1.0);o=cong(o,vec4(mix(giua,sang,0.6)*f,f*0.7));
	COLOR=cuoi(net_chung(o,1.0,1.0,0.0))*COLOR.a;
}
