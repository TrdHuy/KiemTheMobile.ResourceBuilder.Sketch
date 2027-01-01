shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Ba mũi lao vàng từ trên lao chụm vào tâm rồi nổ thành quầng vàng nhiều vòng, kim trắng và sao chéo tỏa ra.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 90.0, 1) = 74.0; // Quầng rộng
uniform float dai_lao : hint_range(20.0, 90.0, 1) = 72.0; // Lao dài
uniform float mui_lao : hint_range(0.0, 2.0, 0.01) = 1.0; // Mũi lao
uniform float quang_no : hint_range(0.0, 2.0, 0.01) = 1.0; // Quầng nổ
uniform float kim_trang : hint_range(0.0, 2.0, 0.01) = 1.0; // Kim trắng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.42, 0.40, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(0.86, 0.84, 0.04); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 0.74); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// sao bốn cánh dài, thêm hai cánh chéo mờ
float sao4(vec2 c,float co,float dai){vec2 b=abs(c);return min(exp(-dot(c,c)/(co*co))+exp(-b.x*1.25-b.y/dai)+exp(-b.y*1.25-b.x/dai)+0.45*(exp(-abs(c.x+c.y)*1.0-length(c)*1.4/dai)+exp(-abs(c.x-c.y)*1.0-length(c)*1.4/dai)),1.0);}

void fragment(){
	vec2 p=diem(UV),c=p-vec2(0.0,10.0);float r=length(c),g=atan(c.x,c.y);vec4 o=vec4(0.0);
	// lao: cán gờ, đầu mũi thoi; ba mũi lệch nhịp
	for(float i=0.0;i<3.0;i+=1.0){float gg=i<1.0?-2.45:(i<2.0?-1.80:-0.72),s=(t+0.06-0.055*i)/0.24;if(s<=0.0||s>=1.0)continue;vec2 u=vec2(cos(gg),sin(gg));float cach=mix(74.0,-4.0,s*s),x=dot(c,u)-cach,y=dot(c,vec2(-u.y,u.x)),a=abs(y),dau=x<16.0?x/16.0*4.2:(22.0-x)/6.0*4.2,kh=0.0;kh=(1.0-smoothstep(dau-0.5,dau+0.6,a))*step(0.0,x)*step(x,22.0);kh=max(kh,(1.0-smoothstep(0.7,1.7,a-0.9*step(0.0,sin(x*0.9))*smoothstep(34.0,24.0,x)))*step(20.0,x)*(1.0-smoothstep(dai_lao*0.55,dai_lao,x)));
		o=cong(o,vec4(giua,0.6)*exp(-a*a/20.0)*smoothstep(-4.0,6.0,x)*(1.0-smoothstep(dai_lao*0.5,dai_lao*1.1,x))*0.52*smoothstep(0.0,0.1,s)*mui_lao);o=tren(vec4(mix(toi,mix(giua,sang,0.6),smoothstep(-2.5,1.5,y)),0.96)*kh*smoothstep(0.0,0.1,s)*mui_lao,o);}
	// quầng nổ: nhiều vòng đậm nhạt
	float k=ra((t-0.24)/0.66),R=ban_kinh*mix(0.50,1.12,k),s=r/R,hn=smoothstep(0.22,0.32,t)*(1.0-smoothstep(0.66,1.0,t)),n=may(p/10.0+4.0),to=min_hat(vec2(abs(g)*5.0+7.0,r/40.0)),mk=1.0-smoothstep(0.74,1.0,s+(0.5-to)*0.14+(0.5-n)*0.10),vg=0.72+0.28*cos(s*17.0-1.2);
	o=cong(o,vec4(mix(toi,giua,mix(1.0,0.35,smoothstep(0.40,0.70,t))),0.76)*mk*(0.44+0.42*mix(1.0,vg,smoothstep(0.35,0.55,t))+0.2*to)*hn*quang_no);o=cong(o,vec4(sang,0.90)*exp(-r*r/(ban_kinh*ban_kinh*0.045))*hn*(1.0-smoothstep(0.40,0.60,t))*quang_no);
	// kim trắng bắn ra, sao chéo ở đầu kim
	float f=0.0,q=0.0;for(float i=0.0;i<18.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong),z2=bam(i*4.3+3.0);float gg=(i+z.x*0.8)/18.0*PI2,s0=ban_kinh*mix(0.05,0.18+0.70*z.y,k),L=ban_kinh*(0.16+0.30*z2.x);vec2 u=vec2(cos(gg),sin(gg));float x=(dot(c,u)-s0)/L,y=dot(c,vec2(-u.y,u.x));f+=exp(-y*y/(0.25+0.8*max(x,0.0)))*step(0.0,x)*(1.0-smoothstep(0.85,1.0,x));if(mod(i,2.0)<1.0)q+=sao4(xoay(0.7854)*(c-u*(s0+L)),1.0,6.5)*(0.3+0.7*z2.y);}
	o=cong(o,vec4(1.0,1.0,0.88,0.90)*min(f,1.0)*0.84*hn*kim_trang);o=cong(o,vec4(1.0,1.0,0.90,0.96)*min(q,1.0)*hn*(1.0-smoothstep(0.62,0.80,t))*kim_trang);COLOR=cuoi(net_chung(o,0.0,1.0,1.0))*COLOR.a;
}
