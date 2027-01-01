shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Hai cánh cổng cầu vồng ôm lấy cụm sáng trắng, khói xanh trải dưới đất, vòng vàng mảnh lượn quanh.
group_uniforms Hinh;
uniform float nua_rong : hint_range(15.0, 75.0, 1) = 40.0; // Cổng rộng
uniform float cao : hint_range(25.0, 100.0, 1) = 62.0; // Nửa chiều cao
uniform float cau_vong : hint_range(0.0, 2.0, 0.01) = 1.0; // Dải cầu vồng
uniform float hat_trang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hạt trắng
uniform float khoi_dat : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói đất
uniform float vong_vang : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng vàng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.04, 0.46, 0.20); // Màu đậm
uniform vec3 giua : source_color = vec3(0.10, 0.92, 0.26); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.94, 0.56); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);float mo=smoothstep(0.14,0.32,t)*(1.0-smoothstep(0.66,0.76,t)),s=ra((t-0.10)/0.50);vec4 o=vec4(0.0);
	// khói đất
	vec2 d=(p-vec2(0.0,cao*0.86))/vec2(1.0,0.42);float n=may(p/12.0+vec2(t*3.0,0.0)),r=length(d)/(cao*(0.95+0.45*s))+(0.5-n)*0.42,tk=smoothstep(0.26,0.42,t)*(1.0-smoothstep(0.78,0.93,t));o=vec4(mix(toi,giua,smoothstep(0.35,0.65,n)*(1.0-r*0.6)),0.72)*(1.0-smoothstep(0.35,1.0,r))*0.86*tk*khoi_dat;
	// cổng: các bầu dục lồng nhau, tách ở đỉnh và đáy
	float W=nua_rong*(0.42+0.68*s),H=cao*(0.52+0.55*s);vec2 q=(p+vec2(0.0,6.0))/vec2(W,H);float l=length(q),k=(l-0.62)/0.48,h=min_hat(p/1.1);float dv=smoothstep(0.0,0.10,k)*(1.0-smoothstep(0.86,1.02,k));vec3 c=clamp(vec3(0.5)+0.62*cos(PI2*(k*0.92+vec3(0.52,0.18,0.86))),0.0,1.0);
	c=mix(c,vec3(1.0),0.38*exp(-pow((k-0.20)/0.12,2.0))+0.30*exp(-pow((k-0.70)/0.10,2.0)));float ho=smoothstep(0.02,0.16,abs(p.x)/W);o=cong(o,vec4(c,0.86)*dv*mix(0.45,1.0,ho)*(0.72+0.40*h)*mo*cau_vong);
	o=cong(o,vec4(giua,0.7)*(1.0-smoothstep(0.55,0.72,l))*(0.45+0.55*smoothstep(0.25,0.55,l))*0.86*smoothstep(0.38,0.50,t)*(1.0-smoothstep(0.64,0.74,t)));for(float i=0.0;i<3.0;i+=1.0){float e=(l-0.22-0.16*i)*W/1.3;o=cong(o,vec4(mix(giua,sang,0.35),0.7)*exp(-e*e)*0.55*smoothstep(0.42,0.54,t)*(1.0-smoothstep(0.64,0.74,t)));}
	o=cong(o,vec4(mix(toi,vec3(0.7,0.8,0.75),0.5),0.45)*exp(-pow((l-1.22)/0.12,2.0))*0.45*mo*ho);
	// cụm hạt trắng nở ra
	float f=0.0,g=0.0;for(float i=0.0;i<40.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.1+4.0);float ag=i*2.39996,v=clamp((t-0.20)/0.62,0.0,1.0);vec2 x=p-vec2(cos(ag)*nua_rong,sin(ag)*cao*0.85)*sqrt(z.y)*(0.28+1.25*ra(v)*(0.6+0.6*z.x))-vec2(0.0,8.0*v*v);float co=mix(3.2,1.1,smoothstep(0.25,0.75,t))*(0.5+0.8*z2.x);f+=exp(-dot(x,x)/(co*co));g+=exp(-dot(x,x)/(co*co*5.0));}
	float th=smoothstep(0.18,0.28,t)*(1.0-smoothstep(0.76,0.92,t))*hat_trang;o=cong(o,vec4(vec3(0.90,1.0,0.94),0.6)*min(g*0.4,1.0)*0.55*th);o=tren(vec4(vec3(1.0),0.97)*min(f,1.0)*th,o);
	// vòng vàng
	float v=0.0;for(float i=0.0;i<2.0;i+=1.0){vec2 w=xoay(i*0.35-0.10)*(p+vec2(i*7.0-3.0,6.0))/vec2(1.0+0.35*sin(t*6.0+i*2.2),0.92);float R=cao*0.70,e=(length(w)-R),x=mod(atan(w.y,w.x)-1.57-(i==0.0?1.0:-1.0)*t*7.0,PI2)/PI2,b=pow(abs(x*2.0-1.0),2.0);v+=exp(-pow(e/(0.8+2.6*b*b),2.0))*(0.22+0.78*b);}
	o=cong(o,vec4(mix(vec3(0.94,0.78,0.36),vec3(1.0,1.0,0.86),smoothstep(0.55,1.0,v)),0.90)*min(v,1.0)*0.95*vong_vang*smoothstep(-0.05,0.04,t)*(1.0-smoothstep(0.92,1.0,t)));COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
