shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Nhiều dải lụa vàng cam rộng bản lồng nhau quay quanh người, nét đao trắng cong vút qua giữa rồi tan.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(40.0, 120.0, 1) = 100.0; // Vòng ngoài rộng
uniform float be_rong : hint_range(8.0, 60.0, 1) = 36.0; // Dải rộng bản
uniform float dai_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Dải lụa
uniform float net_dao : hint_range(0.0, 2.0, 0.01) = 1.0; // Nét đao

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.62, 0.28, 0.0); // Màu đậm
uniform vec3 giua : source_color = vec3(0.96, 0.62, 0.04); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.97, 0.74); // Màu sáng
uniform vec3 mau_chanh : source_color = vec3(0.74, 0.74, 0.06); // Màu vệt sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// dải lụa đứng quanh vòng bán kính R, dẹt k, cao h; mat_ 1 là nửa trước, -1 là nửa sau
float dai_b(vec2 q,float R,float k,float h,float mat_){float x=q.x/R;if(abs(x)>=1.0)return 0.0;float s=sqrt(1.0-x*x),z=(mat_*k*R*s-q.y)/h;return smoothstep(0.0,0.10,z)*(1.0-smoothstep(0.90,1.0,z))*(0.34+0.66*min_hat(vec2(asin(x)*1.6+R,z*h/1.7)))*(0.62+0.38*smoothstep(0.55,1.0,z));}

void fragment(){
	vec2 p=diem(UV);float hien=smoothstep(0.02,0.20,t),tat=1.0-smoothstep(0.62,0.92,t);vec4 o=vec4(0.0),truoc=vec4(0.0);
	for(float i=0.0;i<5.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong);float R=ban_kinh*(i<1.0?0.98:(0.80-0.125*(i-1.0)))*mix(0.78,1.0,ra(t/0.6)),k=0.74+0.12*z.x,h=be_rong*(i<1.0?0.62:0.75+0.6*z.y)*(1.0-0.08*i);vec2 q=xoay(0.22*sin(i*2.3+t*2.2))*(p-vec2((z.x-0.5)*12.0,8.0-i*1.5+h*0.35));
		float g=atan(q.y/k,q.x),m=0.42+0.58*smoothstep(-0.55,0.45,cos(g-t*5.0*(i<1.0?1.0:0.8)-i*1.9)),ch=exp(-pow(sin((g-t*4.0-i)*0.5)/0.32,2.0));
		float f=dai_b(q,R,k,h,1.0)*m,s=dai_b(q,R,k,h,-1.0)*m;vec4 c=vec4(mix(mix(toi,giua,0.35+0.65*min(f+s,1.0)),mau_chanh,ch*0.42),0.86);o=tren(c*s*0.92,o);truoc=tren(c*f*1.05,truoc);}
	float d=0.0;for(float i=0.0;i<9.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong+6.0);float n=i<6.0?1.0:-1.0,s=clamp((t-0.10)/0.5,0.0,1.0);vec2 q=xoay(-0.62*n+0.10*(z.x-0.5)+0.5*(s-0.5))*(p-vec2(n*18.0,-14.0+(z.y-0.5)*26.0));float L=ban_kinh*(0.52+0.22*z.x),x=q.x/L,y=q.y-9.0*n*(1.0-x*x)-(i-3.0)*1.6;d+=exp(-pow(y/(0.4+0.9*max(1.0-x*x,0.0)),2.0))*smoothstep(1.0,0.4,abs(x))*(0.4+0.6*z.y);}
	o=tren(truoc,o);o=o*hien*tat*dai_lua;o=cong(o,vec4(mix(giua,sang,min(d,1.0)),0.92)*min(d,1.0)*smoothstep(0.08,0.32,t)*(1.0-smoothstep(0.50,0.80,t))*net_dao);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
