shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Rồng vàng mảnh như dây xích lượn chéo quanh người: đầu sáng, thân đốt có gai nhỏ, đuôi thon, sao bốn cánh rải theo sau. Lặp được.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 110.0, 1) = 64.0; // Vòng lượn rộng
uniform float so_rong : hint_range(1.0, 3.0, 1) = 2.0; // Số rồng
uniform float dai_than : hint_range(0.2, 0.9, 0.01) = 0.62; // Thân dài
uniform float day_than : hint_range(0.8, 6.0, 0.1) = 1.8; // Thân dày
uniform float dot_gai : hint_range(0.0, 2.0, 0.01) = 1.0; // Đốt và gai
uniform float quang_than : hint_range(0.0, 2.0, 0.01) = 1.0; // Quầng quanh thân
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao lấp lánh

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.86, 0.48, 0.06); // Màu quầng
uniform vec3 giua : source_color = vec3(1.0, 0.86, 0.36); // Màu thân
uniform vec3 sang : source_color = vec3(1.0, 0.98, 0.76); // Màu sáng
uniform vec3 mau_sao : source_color = vec3(0.98, 0.90, 0.16); // Màu sao
group_uniforms;

vec2 duong(float g,float k){vec2 c=vec2(cos(g),sin(g)*(0.66+0.06*k))*ban_kinh*(1.0+0.05*sin(g*3.0+k*2.0));return xoay(k==0.0?0.74:(k==1.0?-0.74:1.57))*c;}
void fragment(){
	vec2 p=diem(UV);vec4 o=vec4(0.0);
	for(float k=0.0;k<so_rong;k+=1.0){float g0=t*PI2+k*PI2*0.42,L=dai_than*PI2,m=1e6,um=0.0;vec2 tr=duong(g0,k);
		// tìm điểm gần nhất trên thân, tính theo từng đoạn thẳng ngắn
		for(float i=1.0;i<=44.0;i+=1.0){float u=i/44.0;vec2 c=duong(g0-u*L,k),v=c-tr;float h=clamp(dot(p-tr,v)/dot(v,v),0.0,1.0),e=length(p-tr-v*h);if(e<m){m=e;um=u-(1.0-h)/44.0;}tr=c;}
		float dai_px=L*ban_kinh*0.86,x=um*dai_px,w=day_than*mix(1.0,0.12,smoothstep(0.25,1.0,um))*smoothstep(-0.01,0.03,um),dau=exp(-pow((x-6.0)/6.5,2.0)),gai=dot_gai*(0.5+0.5*cos(x*1.15))*1.0*(1.0-um*0.7);
		float day=w+dau*2.2+gai,b=1.0-smoothstep(day-0.7,day+0.7,m),q=exp(-m/(3.4+2.2*dau))*(1.0-0.70*um)*quang_than;o=cong(o,vec4(toi,0.50)*q*0.55);
		float dot_=0.62+0.38*cos(x*1.15+1.2);o=tren(vec4(mix(mix(toi,giua,0.55+0.45*dot_),sang,(1.0-smoothstep(0.0,day*0.72,m))*(0.40+0.40*dot_)+dau*0.35),0.95)*b*mix(1.0,0.62,um),o);
		// sừng và râu nhỏ sau đầu
		vec2 hd=duong(g0,k),hv=normalize(duong(g0+0.05,k)-hd),hn=vec2(-hv.y,hv.x);vec2 s=vec2(dot(p-hd,hv),dot(p-hd,hn));for(float j=-1.0;j<2.0;j+=2.0){float e=doan(s,vec2(-5.0,j*2.0),vec2(-14.0,j*6.5));o=tren(vec4(mix(giua,sang,0.4),0.9)*(1.0-smoothstep(0.35,1.3,e+(-5.0-s.x)*0.045)),o);}
		float mt=1.0-smoothstep(0.6,2.2,length((s-vec2(2.0,0.0))/vec2(2.3,1.0)));o=cong(o,vec4(sang,0.9)*mt);}
	// sao rải dọc đường lượn, mỗi sao lóe một lần trong vòng lặp
	float f=0.0;for(float i=0.0;i<58.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong),z2=bam(i*4.9+3.0);float k=mod(i,max(so_rong,1.0));vec2 q=p-duong(z.x*PI2,k)-(z2-0.5)*13.0;float s=fract(t-z.x+k*0.42+z.y*0.35),b=smoothstep(0.0,0.08,s)*(1.0-smoothstep(0.34,0.62,s)),co=0.75+0.85*z2.x;f+=(dom(q,1.1*co)+0.85*exp(-abs(q.x)*1.9-abs(q.y)*0.36/co)+0.85*exp(-abs(q.y)*1.9-abs(q.x)*0.36/co))*b;}
	f=min(f*sao,1.0);o=cong(o,vec4(mix(mau_sao,sang,f*0.6),0.85)*f);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
