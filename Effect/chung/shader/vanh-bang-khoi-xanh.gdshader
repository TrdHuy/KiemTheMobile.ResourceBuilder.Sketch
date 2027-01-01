shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vành khói xanh thẫm viền gai băng trắng ngọc tỏa ra ngoài, dây xoắn hồng lam cuộn bên trong, bụi hồng và tinh thể lấp lánh. Lặp được.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(25.0, 72.0, 1) = 44.0; // Vành rộng
uniform float so_gai : hint_range(6.0, 20.0, 1) = 13.0; // Số gai băng
uniform float khoi_xanh : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói xanh
uniform float gai_bang : hint_range(0.0, 2.0, 0.01) = 1.0; // Gai băng
uniform float day_xoan : hint_range(0.0, 2.0, 0.01) = 1.0; // Dây xoắn
uniform float bui_hong : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi hồng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.12, 0.10, 0.92); // Màu đậm
uniform vec3 giua : source_color = vec3(0.36, 0.70, 0.96); // Màu chính
uniform vec3 sang : source_color = vec3(0.90, 1.0, 1.0); // Màu sáng
uniform vec3 mau_hong : source_color = vec3(0.80, 0.26, 0.86); // Màu hồng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV);float r=length(p),a=atan(p.y,p.x),R=ban_kinh;vec4 o=vec4(0.0);vec2 u=vec2(cos(a),sin(a));
	// khói: hai pha trộn để nối vòng
	float n=mix(may(p/8.0+vec2(t*2.0,3.0)),may(p/8.0+vec2(t*2.0-2.0,3.0)),t),h=min_hat(p/1.5),y=(r-R*1.32)/(R*0.44);o=vec4(toi,0.86)*(1.0-smoothstep(0.52,1.0,abs(y)+(0.5-n)*1.7))*(0.50+0.5*h)*0.88*khoi_xanh;o=cong(o,vec4(0.58,0.62,0.82,0.6)*exp(-pow((r-R*1.08)/(R*0.13),2.0))*(0.25+0.8*n)*0.90*khoi_xanh);
	// gai băng
	float g=PI2/so_gai,xo=t*g;for(float j=-1.0;j<2.0;j+=1.0){float id=floor((a-xo)/g+0.5)+j,im=id-so_gai*floor(id/so_gai);float ph=0.5+0.5*cos((im+t)/so_gai*PI2*4.0+t*PI2),b=a-xo-id*g,L=R*(0.42+0.34*ph),x=(r*cos(b)-R*1.0)/L,w=(r*sin(b)),W=R*0.082*(1.0-x);float m=(1.0-smoothstep(W-0.7,W+0.5,abs(w)))*step(0.0,x)*step(x,1.0);o=tren(vec4(mix(mix(giua,sang,1.0-smoothstep(0.0,0.62,x)),mix(giua,sang,0.8),step(0.0,w)*0.5),0.94)*m*mix(1.0,0.55,x)*gai_bang,o);o=cong(o,vec4(sang,0.85)*exp(-(x*x*40.0+w*w/(R*0.55)))*0.55*gai_bang);}
	// dây xoắn: hai vòng méo lệch pha quấn nhau
	float f=0.0,f2=0.0;for(float i=0.0;i<5.0;i+=1.0){float R1=R*(0.84+0.10*sin(a*2.0+t*PI2+i*0.5)+0.025*i),R2=R*(0.84-0.10*sin(a*2.0+t*PI2+i*0.4)-0.02*i);f+=exp(-pow((r-R1)/0.75,2.0))*(0.35+0.65*smoothstep(-0.6,0.8,sin(a-t*PI2+i)));f2+=exp(-pow((r-R2)/0.75,2.0))*(0.35+0.65*smoothstep(-0.6,0.8,sin(a+2.0-t*PI2+i)));}o=cong(o,vec4(mau_hong,0.86)*min(f,1.0)*0.82*day_xoan);o=cong(o,vec4(mix(giua,sang,0.25),0.88)*min(f2,1.0)*0.86*day_xoan);
	float s=0.0,sq=0.0,k=0.0;for(float i=0.0;i<80.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.1+4.0);float ga=i*2.39996+(z.y-0.5)*0.4,nh=0.5+0.5*sin(t*PI2+z2.x*6.3);vec2 c=p-vec2(cos(ga),sin(ga))*R*(0.62+0.80*z.x*z.x+0.06*sin(t*PI2+i));if(z2.y>0.72){vec2 q=abs(xoay(z.y*6.0)*c);k+=(1.0-smoothstep(0.7,1.1,(q.x/2.6+q.y/1.7)))*(0.5+0.5*nh);}else{s+=dom(c,0.8+0.7*z2.x)*nh;sq+=exp(-dot(c,c)/9.0)*nh;}}o=cong(o,vec4(mau_hong,0.7)*min(sq,1.0)*0.66*bui_hong);o=cong(o,vec4(mix(mau_hong,vec3(1.0),0.72),0.95)*min(s,1.0)*bui_hong);o=tren(vec4(mix(giua,sang,0.6),0.92)*min(k,1.0)*bui_hong,o);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
