shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vật có cánh (bướm) vỗ cánh trên một vòng cánh hoa xoay, có phấn sao bay lên. Lặp được.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 120.0, 1) = 58.0; // Bán kính vòng hoa
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.72; // Độ nghiêng
uniform float so_canh : hint_range(8.0, 40.0, 1) = 26.0; // Số cánh hoa
uniform float do_xoan : hint_range(0.0, 2.0, 0.01) = 0.7; // Cánh hoa xoắn
uniform float vong_hoa : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng hoa
uniform float rong_vat : hint_range(20.0, 200.0, 1) = 92.0; // Bề rộng vật
uniform float vo_canh : hint_range(0.0, 0.9, 0.01) = 0.5; // Vỗ cánh
uniform float nang : hint_range(-60.0, 100.0, 1) = 0.0; // Nâng vật
uniform float nghieng_vat : hint_range(0.4, 1.0, 0.01) = 0.85; // Vật nghiêng
uniform float phan_sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Phấn sao

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.54, 0.11, 0.61); // Màu đậm
uniform vec3 giua : source_color = vec3(0.94, 0.38, 0.91); // Màu chính
uniform vec3 sang : source_color = vec3(1.00, 0.89, 1.00); // Màu sáng
uniform vec3 mau_canh : source_color = vec3(0.66, 0.47, 1.00); // Màu cánh vật
group_uniforms;

// vật thể cỡ `co_` điểm ảnh đặt giữa gốc q; loe là vệt sáng chạy qua
vec4 ve_vat(vec2 q,vec2 co_,float loe,vec3 gm){
	vec2 w=q/co_+0.5;if(w.x<0.0||w.x>1.0||w.y<0.0||w.y>1.0)return vec4(0.0);
	vec4 k=texture(vat,w);float d=(k.g-0.5)*48.0*co_.y/float(textureSize(vat,0).y),a=smoothstep(-0.6,0.7,d),e=k.r;
	float bo=smoothstep(-2.0,-0.4,d)*dam()*0.75,ria=(1.0-smoothstep(0.4,2.4,d))*a;
	vec3 c=mix(tong(e*1.05,toi,gm,sang),vec3(1.0),clamp(smoothstep(0.80,1.0,e)*0.45+loe,0.0,1.0));c=mix(c,sang,ria*0.55);
	return tren(vec4(c*a,a*0.96),vec4(muc(toi)*bo,bo));
}

// sao bốn cánh: lõi tròn và hai vệt chéo nhau
float sao4(vec2 e,float co){e=abs(e)/co;return exp(-dot(e,e)*0.55)+0.85*exp(-e.x*1.5-e.y*0.20)+0.85*exp(-e.y*1.5-e.x*0.20);}
void fragment(){
	vec2 p=diem(UV),q=p/vec2(1.0,nghieng);float R=ban_kinh,r=length(q),g=atan(q.y,q.x),x=r/R;vec4 o=vec4(0.0);
	o=quang(exp(-pow((x-0.66)/0.34,2.0))*0.62*vong_hoa,toi,giua,sang,0.5);
	if(vong_hoa>0.0)for(float j=0.0;j<2.0;j+=1.0){float gx=(g+(j<0.5?1.0:-1.0)*do_xoan*x+(j<0.5?-1.0:1.0)*t*PI2/so_canh)/PI2*so_canh,a=abs(fract(gx)-0.5)*2.0,r0=j<0.5?0.44:0.30,r1=j<0.5?1.02:0.58,k=clamp((x-r0)/(r1-r0),0.0,1.0),w=0.80*pow(sin(3.1416*pow(k,0.7)),0.8);
		float e=(1.0-smoothstep(w*0.55-0.12,w+0.05,a))*step(r0,x)*step(x,r1)*(0.62+0.5*(1.0-k));o=tren(lop(e*vong_hoa,toi,giua,sang,0.66),o);}
	vec2 v=p+vec2(0.0,nang);float vo=1.0-vo_canh*(0.5+0.5*sin(t*PI2));vec2 ts=vec2(textureSize(vat,0)),co_=vec2(rong_vat,rong_vat*ts.y/ts.x);float hq=exp(-dot(v/co_,v/co_)*7.0)*0.5;o=tren(vec4(mau_canh*hq*0.6,hq*0.3),o);
	o=tren(ve_vat(vec2(v.x/vo,(v.y+abs(v.x)*0.16*(1.0-vo))/nghieng_vat),co_,0.35*exp(-pow((abs(v.x)/co_.x*2.0-mix(-0.6,1.6,t))*3.0,2.0)),mau_canh),o);
	if(phan_sao>0.0){float s=0.0;for(float i=0.0;i<18.0;i+=1.0){vec2 z=bam(i*3.7+hat_giong+1.0),z2=bam(i*2.3+6.0);float k=fract(z.x+t),gg=z2.x*PI2;s+=sao4(p-vec2(cos(gg)*R*(0.3+0.75*z.y),sin(gg)*R*nghieng*0.75-k*34.0),0.6+0.9*z2.y)*sin(k*3.1416);}
		s=min(s*phan_sao,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.6)*s,s*0.75));}
	COLOR=cuoi(o)*COLOR.a;
}
