shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vật dài dựng đứng lơ lửng (kiếm) có hai dải khí lượn quanh và đốm sáng. Lặp được. Vật trong khuôn phải quay đầu sang trái.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float cao_vat : hint_range(16.0, 160.0, 1) = 60.0; // Chiều cao vật
uniform float chuc_xuong : hint_range(0.0, 1.0, 1) = 1.0; // Mũi chúc xuống
uniform float dap_denh : hint_range(0.0, 8.0, 0.1) = 2.0; // Dập dềnh
uniform float ban_kinh : hint_range(6.0, 80.0, 1) = 20.0; // Bán kính dải khí
uniform float nghieng : hint_range(0.15, 0.8, 0.01) = 0.36; // Độ nghiêng dải khí
uniform float day_dai : hint_range(0.4, 8.0, 0.1) = 3.0; // Dải khí dày
uniform float hao_quang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hào quang
uniform float dom_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Đốm sáng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.05, 0.36, 0.50); // Màu đậm
uniform vec3 giua : source_color = vec3(0.28, 0.82, 0.88); // Màu chính
uniform vec3 sang : source_color = vec3(0.93, 1.00, 1.00); // Màu sáng
group_uniforms;

// vật thể cỡ `co_` điểm ảnh đặt giữa gốc q; loe là vệt sáng chạy qua
vec4 ve_vat(vec2 q,vec2 co_,float loe){
	vec2 w=q/co_+0.5;if(w.x<0.0||w.x>1.0||w.y<0.0||w.y>1.0)return vec4(0.0);
	vec4 k=texture(vat,w);float d=(k.g-0.5)*48.0*co_.y/float(textureSize(vat,0).y),a=smoothstep(-0.6,0.7,d),e=k.r;
	float bo=smoothstep(-2.0,-0.4,d)*dam()*0.75,ria=(1.0-smoothstep(0.4,2.4,d))*a;
	vec3 c=mix(tong(e*1.05,toi,giua,sang),vec3(1.0),clamp(smoothstep(0.80,1.0,e)*0.45+loe,0.0,1.0));c=mix(c,sang,ria*0.55);
	return tren(vec4(c*a,a*0.96),vec4(muc(toi)*bo,bo));
}

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,sin(t*PI2)*dap_denh);vec2 ts=vec2(textureSize(vat,0)),co_=vec2(cao_vat,cao_vat*ts.y/ts.x);vec4 o=vec4(0.0),truoc=vec4(0.0);float R=ban_kinh;
	o=quang(exp(-dot(p/vec2(R*0.9,cao_vat*0.5),p/vec2(R*0.9,cao_vat*0.5))*1.4)*hao_quang*0.55,toi,giua,sang,0.48);
	for(float i=0.0;i<2.0;i+=1.0){vec2 w=xoay((i-0.5)*0.30)*(p-vec2(0.0,(i-0.5)*cao_vat*0.46))/vec2(1.0,nghieng);float rw=length(w),s=fract(-atan(w.y,w.x)/PI2+(i<0.5?t:t+0.5)),dd=smoothstep(0.15,0.80,s)*(1.0-smoothstep(0.86,1.0,s)),b=(rw-R)/(day_dai*(0.25+0.9*dd));vec4 v=lop(exp(-b*b)*(0.10+1.0*dd),toi,giua,sang,0.90);float qg=exp(-abs(rw-R)/5.0)*dd*0.30;v=tren(v,vec4(giua*qg,qg*0.4));if(w.y<0.0)o=tren(v*0.65,o);else truoc=tren(v,truoc);}
	float d=chuc_xuong>0.5?1.0:-1.0;o=tren(ve_vat(vec2(-p.y*d,p.x*d),co_,0.45*exp(-pow((p.y/cao_vat-mix(-0.9,0.9,t))*5.0,2.0))),o);o=tren(truoc,o);
	if(dom_sang>0.0){float s=0.0;for(float i=0.0;i<14.0;i+=1.0){vec2 z=bam(i*3.1+7.0+hat_giong),z2=bam(i*4.3+3.0);float k=fract(z2.x+t),gg=z.x*PI2+t*PI2;s+=dom(p-vec2(cos(gg)*R*(0.8+0.5*z.y),(z.y-0.5)*cao_vat+sin(gg)*R*nghieng),1.0+1.6*z2.y)*sin(k*3.1416);}
		s=min(s*dom_sang,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.5)*s,s*0.75));}
	COLOR=cuoi(o)*COLOR.a;
}
