shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Chùm xúc tu lục trồi lên từ đất giữa khói, vươn cao dần rồi mờ đi, lá úa bay quanh.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float cao_vat : hint_range(40.0, 190.0, 1) = 150.0; // Xúc tu cao
uniform float khoi_dat : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói đất
uniform float khoi_sau : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói lục phía sau
uniform float la_bay : hint_range(0.0, 2.0, 0.01) = 1.0; // Lá bay

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.01, 0.30, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(0.08, 0.82, 0.05); // Màu chính
uniform vec3 sang : source_color = vec3(0.76, 1.0, 0.40); // Màu sáng
uniform vec3 mau_dat : source_color = vec3(0.58, 0.60, 0.42); // Màu khói đất
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// vật thể cỡ `co_` điểm ảnh đặt giữa gốc q; trả màu theo khối và viền sáng
vec4 ve_vat(vec2 q,vec2 co_){
	vec2 w=q/co_+0.5;if(w.x<0.0||w.x>1.0||w.y<0.0||w.y>1.0)return vec4(0.0);
	vec4 k=texture(vat,w);float d=(k.g-0.5)*48.0*co_.y/float(textureSize(vat,0).y),a=smoothstep(-0.6,0.7,d),ria=(1.0-smoothstep(0.3,2.0,d))*a;
	vec3 c=mix(mix(toi,giua,smoothstep(0.05,0.55,k.r)),sang,smoothstep(0.60,1.0,k.r)*0.75+ria*0.35);return vec4(c*a,a);
}

void fragment(){
	vec2 p=diem(UV);float tat=1.0-smoothstep(0.76,0.97,t),day_=cao_vat*0.42,n=may(p/9.0+vec2(0.0,t*2.0)),h=min_hat(p/2.0);vec4 o=vec4(0.0);
	vec2 k=p-vec2(0.0,-cao_vat*0.02);o=vec4(mix(toi,giua,0.28+0.25*n),0.62)*(1.0-smoothstep(0.40,1.0,length(k/vec2(0.60,1.0))/(cao_vat*0.52)+(0.5-may(p/13.0+vec2(4.0,t*2.5)))*0.7))*0.50*smoothstep(-0.05,0.10,t)*(1.0-smoothstep(0.55,0.95,t))*khoi_sau;
	vec2 d=(p-vec2(0.0,day_*0.74))/vec2(1.0,0.52);float r=length(d)/(cao_vat*0.62),kd=(1.0-smoothstep(0.62,1.0,r+(0.5-n)*0.42))*smoothstep(0.10,0.28,t)*tat;o=tren(vec4(mix(mau_dat*0.62,mau_dat*1.12,smoothstep(0.35,0.72,n*0.7+h*0.35)),0.80)*kd*0.80*khoi_dat,o);
	// xúc tu mọc: hai lớp, lớp sau cao gầy lật ngang, lớp trước hiện sớm; co theo chiều cao quanh chân
	vec2 ts=vec2(textureSize(vat,0));float cx=cao_vat*ts.x/ts.y;for(float i=0.0;i<2.0;i+=1.0){float m=ra((t-0.06-0.14*(1.0-i))/mix(0.62,0.36,i)),H=cao_vat*mix(0.92,0.62,i)*max(m,0.02),W=cx*mix(1.02,1.20,i)*(0.72+0.28*m);vec2 q=p-vec2(0.0,day_-H*0.5+(i<1.0?-6.0:4.0));float uon=2.4*sin(q.y*0.075+t*7.0+i*2.0)*smoothstep(H*0.4,-H*0.5,q.y);q.x=(q.x+uon)*(i<1.0?-1.0:1.0);vec4 v=ve_vat(q,vec2(W,H))*step(0.001,m);
		float dm=smoothstep(0.58,0.74,min_hat(vec2(q.x/1.5,q.y/1.5)+i*30.0))*v.a;v.rgb=mix(v.rgb,mix(giua,sang,0.75)*v.a,dm*0.62);v.rgb*=mix(0.80,1.0,i);o=tren(v*tat*0.97,o);}
	o=tren(vec4(mau_dat,0.7)*(1.0-smoothstep(0.55,1.0,length((p-vec2(0.0,day_+6.0))/vec2(1.0,0.26))/(cao_vat*0.50)+(0.5-n)*0.9))*0.46*smoothstep(0.12,0.3,t)*tat*khoi_dat,o);
	float f=0.0;for(float i=0.0;i<11.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong),z2=bam(i*5.3+3.0);float s=clamp((t-0.42*z2.x-0.04)/0.70,0.0,1.0);vec2 q=xoay(z2.x*6.0+t*6.0)*(p-vec2((z.x-0.5)*cao_vat*(0.7+0.3*s)+5.0*sin(t*8.0+i),mix(day_*0.6,-cao_vat*(0.15+0.45*z.y),s)));f+=(1.0-smoothstep(0.7,1.1,length(q/vec2(4.4,3.0))+0.4*(min_hat(q/1.3+i*5.0)-0.5)))*step(0.001,s)*(1.0-smoothstep(0.72,0.95,t));}o=tren(vec4(0.80,0.78,0.20,0.93)*min(f,1.0)*la_bay,o);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
