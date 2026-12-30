shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vật thể (bàn tay, chưởng ấn…) cháy lửa: đập to rồi thu về, lửa chảy bên trong và liếm lên, tan theo mảng.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float than_vat : hint_range(0.0, 2.0, 0.01) = 1.0; // Thân vật
uniform float mep_vat : hint_range(0.0, 3.0, 0.01) = 1.0; // Mép vật
uniform float lua_boc : hint_range(0.0, 3.0, 0.01) = 1.0; // Lửa bốc lên
uniform float chop_no : hint_range(0.0, 3.0, 0.01) = 1.0; // Tia lúc nổ
uniform float tan_lua : hint_range(0.0, 3.0, 0.01) = 1.0; // Tàn lửa

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.86, 0.22, 0.0); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.50, 0.06); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.94, 0.70); // Màu sáng
group_uniforms;

vec2 doc(vec2 p){vec2 u=p*2.0/vec2(textureSize(vat,0))+0.5;if(u.x<0.0||u.y<0.0||u.x>1.0||u.y>1.0)return vec2(0.0);return texture(vat,u).rg;}
void fragment(){
	vec2 p=diem(UV);
	float co=mix(1.08,0.86,ra(t/0.24))+t*0.05; vec2 q=p/co;   // cỡ theo bản cũ: đập to rồi thu về
	float w0=texture(nhieu,q*0.0060+vec2(hat_giong,t*0.7)).r-0.5, w1=texture(nhieu,q*0.0060+vec2(0.4,t*0.7+hat_giong)).g-0.5;
	vec2 h=doc(q+vec2(w0,w1)*(1.2+6.5*t));
	float n=texture(nhieu,q*0.0060+vec2(hat_giong,0.2-t*0.25)).r;
	float ch=1.0-smoothstep(-0.16,0.16,muot(0.42,1.0,t)*1.22-0.10-n);   // tan mềm theo mảng
	ch=mix(ch,smoothstep(0.44,0.56,ch),toon); float hinh=smoothstep(mix(0.40,0.47,toon),mix(0.62,0.53,toon),h.g)*ch;
	float mep=mix(exp(-pow((h.g-0.55)/0.075,2.0)),smoothstep(0.47,0.51,h.g)*(1.0-smoothstep(0.585,0.62,h.g)),toon)*ch;                        // mép bàn tay sáng, lòng trong
	float nguoi=1.0-muot(0.10,0.80,t)*0.45;
	// lửa chảy ngược lên bên trong bàn tay; nếp gấp và mặt khuất của khối giữ màu sẫm nên vẫn đọc ra bàn tay
	float chay_=texture(nhieu,vec2(q.x*0.0105+hat_giong,q.y*0.0052+t*0.95)).r*0.62+texture(nhieu,vec2(q.x*0.021-0.3,q.y*0.0105+t*1.5)).r*0.38;
	float e=(0.10+smoothstep(0.08,0.92,h.r)*0.52+(chay_-0.44)*0.95+0.10*smoothstep(10.0,60.0,q.y)+mep*0.40*mep_vat)*nguoi;
	float a=hinh*(0.44+0.26*h.r)*than_vat+mep*0.40*mep_vat; a=min(a,1.0); a=mix(a,hinh*clamp(0.66+0.08*smoothstep(0.44,0.50,e)+0.18*smoothstep(0.65,0.71,e),0.0,0.9)*min(than_vat+0.25,1.15),toon); a*=1.0-muot(0.70,1.0,t);
	vec4 tay=vec4(tong(e,toi,giua,sang)*a,a*mix(0.80,1.0,toon)); float vt=smoothstep(0.37,0.42,h.g)*(1.0-smoothstep(0.47,0.51,h.g))*ch*dam()*(1.0-muot(0.70,1.0,t))*0.85; tay=tren(tay,vec4(muc(toi)*vt,vt));
	// lửa liếm lên, mờ dần
	float lf=0.0; for(float i=1.0;i<6.0;i+=1.0){float w=texture(nhieu,vec2(q.x*0.0085+hat_giong,q.y*0.0045+t*0.95+i*0.05)).r;
		lf+=smoothstep(0.22,0.70,doc(q+vec2((w-0.5)*15.0,i*7.0)).g)*smoothstep(0.30+i*0.05,0.85,w)*(1.0-i*0.15);}
	lf*=0.52*lua_boc*muot(0.0,0.08,t)*(1.0-muot(0.45,0.95,t));
	vec4 o=quang(lf,toi,giua,sang,0.55); o=mix(o,tren(vec4(giua,1.0)*smoothstep(0.30,0.36,lf)*0.34+vec4(sang*0.30*smoothstep(0.52,0.58,lf),0.10*smoothstep(0.52,0.58,lf)),o*0.6),toon);
	o=tren(tay,o);
	float r=length(p), g=atan(p.y,p.x);
	float sg=texture(nhieu,vec2(g*0.4775+hat_giong,0.31)).g, R=mix(20.0,62.0,ra(t/0.5));
	float song=chop_no*pow(sg,1.8)*1.3*exp(-pow((r-R*0.75)/(R*0.36),2.0))*(1.0-muot(0.10,0.52,t))*muot(0.0,0.08,t);
	o+=vec4(mix(giua,sang,0.35)*song*0.36,song*0.10)*(1.0-o.a);
	o+=vec4(giua*exp(-r*r/3300.0)*0.24*muot(0.0,0.06,t)*(1.0-muot(0.3,0.92,t)),0.0);
	float th=0.0; for(float i=0.0;i<14.0;i+=1.0){vec2 b=bam(i*3.1+hat_giong*31.0),b2=bam(i*5.7+2.0+hat_giong*11.0);float s0=0.10+b2.x*0.40,s=clamp((t-s0)/(1.0-s0),0.0,1.0);
		th+=step(s0,t)*sin(s*3.1416)*dom(p-vec2((b.x-0.5)*54.0+(b2.y-0.5)*44.0*s+sin(s*5.0+i)*4.0,(b.y-0.4)*58.0-60.0*s*(0.5+b2.x)),1.3+b.y);}
	th*=tan_lua; o+=vec4(mix(giua,sang,0.48)*th*0.9,th*0.35);
	COLOR=cuoi(o)*COLOR.a;
}
