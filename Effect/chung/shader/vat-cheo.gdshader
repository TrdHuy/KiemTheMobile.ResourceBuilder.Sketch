shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Hai vật bắt chéo có lửa cháy ở giữa và sao lóe ở đầu vật. Lặp được.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float dai_vat : hint_range(20.0, 160.0, 1) = 60.0; // Chiều dài vật
uniform float goc_cheo : hint_range(0.2, 1.4, 0.01) = 0.82; // Góc chéo
uniform float nhip : hint_range(0.0, 0.15, 0.01) = 0.05; // Nhịp phồng
uniform float lua_chay : hint_range(0.0, 2.0, 0.01) = 1.0; // Lửa ở giữa
uniform float hao_quang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hào quang
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao lóe

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.69, 0.35, 0.03); // Màu đậm
uniform vec3 giua : source_color = vec3(1.00, 0.78, 0.20); // Màu chính
uniform vec3 sang : source_color = vec3(1.00, 0.98, 0.82); // Màu sáng
uniform vec3 mau_lua : source_color = vec3(1.00, 0.35, 0.12); // Màu lửa
group_uniforms;

// vật thể cỡ `co_` điểm ảnh đặt giữa gốc q; loe là vệt sáng chạy qua
vec4 ve_vat(vec2 q,vec2 co_,float loe){
	vec2 w=q/co_+0.5;if(w.x<0.0||w.x>1.0||w.y<0.0||w.y>1.0)return vec4(0.0);
	vec4 k=texture(vat,w);float d=(k.g-0.5)*48.0*co_.y/float(textureSize(vat,0).y),a=smoothstep(-0.6,0.7,d),e=k.r;
	float bo=smoothstep(-2.0,-0.4,d)*dam()*0.75,ria=(1.0-smoothstep(0.4,2.4,d))*a;
	vec3 c=mix(tong(e*1.05,toi,giua,sang),vec3(1.0),clamp(smoothstep(0.80,1.0,e)*0.45+loe,0.0,1.0));c=mix(c,sang,ria*0.55);
	return tren(vec4(c*a,a*0.96),vec4(muc(toi)*bo,bo));
}

// sao bốn cánh: lõi tròn và hai vệt chéo nhau
float sao4(vec2 e,float co){e=abs(e)/co;return exp(-dot(e,e)*0.55)+0.85*exp(-e.x*1.5-e.y*0.20)+0.85*exp(-e.y*1.5-e.x*0.20);}
void fragment(){
	vec2 p=diem(UV)/(1.0+nhip*sin(t*PI2));vec2 ts=vec2(textureSize(vat,0)),co_=vec2(dai_vat,dai_vat*ts.y/ts.x);float r=length(p),L=dai_vat*0.5;vec4 o=vec4(0.0);
	o=quang(exp(-r*r/(L*L*0.62))*hao_quang*(0.72+0.10*sin(t*PI2)),toi,giua,sang,0.50);
	for(float i=0.0;i<2.0;i+=1.0){float d=i*2.0-1.0;vec2 e=xoay(d*goc_cheo)*vec2(p.x*d,p.y);float g=atan(tan(goc_cheo));vec2 u_=vec2(-cos(g),-sin(g)),w=vec2(-dot(vec2(p.x*d,p.y),u_),dot(vec2(p.x*d,p.y),vec2(-u_.y,u_.x)));
		o=tren(ve_vat(w,co_,0.35*exp(-pow((w.x/L-mix(-1.8,1.8,t))*3.0,2.0))),o);}
	if(lua_chay>0.0){vec2 f=p-vec2(0.0,L*0.22);float n=texture(nhieu,vec2(p.x*0.020,p.y*0.014+t)).r*0.6+texture(nhieu,vec2(p.x*0.045+0.3,p.y*0.030+t*2.0)).r*0.4,x=f.x/(L*0.46),y=f.y/(L*0.62);
		float e=exp(-x*x-y*y*(y<0.0?0.75:3.0))*(0.35+1.25*smoothstep(0.30,0.68,n))*lua_chay;o=tren(quang(e*0.80,mau_lua*0.7,mau_lua,mix(giua,mau_lua,0.3),0.62),o);}
	if(sao>0.0){float s=0.0;for(float i=0.0;i<4.0;i+=1.0){float k=max(sin(PI2*(t+i*0.25)),0.0);vec2 c=vec2((mod(i,2.0)*2.0-1.0)*cos(goc_cheo),(i<2.0?-1.0:1.0)*sin(goc_cheo))*L*0.86;s+=sao4(p-c,1.4)*k*k;}
		s=min(s*sao,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.6)*s,s*0.75));}
	COLOR=cuoi(o)*COLOR.a;
}
