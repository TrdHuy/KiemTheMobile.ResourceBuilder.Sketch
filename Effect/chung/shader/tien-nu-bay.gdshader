shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Tiên nữ băng cầm kiếm lao theo hướng bay, thân xoay theo hướng: bay xuống thấy mặt, bay ngang thấy nghiêng, bay lên thấy lưng; mũi kiếm luôn chỉ tới trước.
// Tà áo phất nhẹ, sương lạnh và bụi sao kéo phía sau. Khuôn là lưới 3 x 2: sang trái, chéo xuống trái, xuống; chéo lên trái, lên. Lặp được, dùng cho 16 hướng.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float cao_vat : hint_range(40.0, 160.0, 1) = 82.0; // Người cao
uniform float do_ro : hint_range(0.2, 1.0, 0.01) = 0.95; // Người rõ
uniform float ta_phat : hint_range(0.0, 2.0, 0.01) = 1.0; // Tà áo phất
uniform float hao_quang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hào quang
uniform float suong : hint_range(0.0, 2.0, 0.01) = 1.0; // Sương kéo sau
uniform float bui_sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi sao

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.00, 0.26, 0.94); // Màu đậm
uniform vec3 giua : source_color = vec3(0.02, 0.70, 1.0); // Màu chính
uniform vec3 sang : source_color = vec3(0.92, 1.0, 1.0); // Màu sáng
uniform vec3 mau_suong : source_color = vec3(0.50, 0.72, 0.80); // Màu sương
group_uniforms;

const float O = 261.6;      // cạnh một ô trong khuôn
const float CAO = 0.66;  // người cao bằng chừng này ô

// x là độ phủ, y là khối sáng tối, z là quầng mềm quanh người
vec3 mau_(vec2 q,vec2 tam,vec2 giua_o,float k){vec2 v=tam+q*O,l=(v-giua_o)/O;if(abs(l.x)>0.495||abs(l.y)>0.495)return vec3(0.0);vec4 c=texture(vat,v/vec2(textureSize(vat,0)));float d=(c.g-0.5)*48.0*k;return vec3(smoothstep(-0.7,0.7,d),c.r,smoothstep(-9.0,1.0,d)*smoothstep(0.495,0.44,max(abs(l.x),abs(l.y))));}
vec2 xoay_(vec2 v,float a){float c=cos(a),s=sin(a);return vec2(v.x*c-v.y*s,v.x*s+v.y*c);}

void fragment(){
	vec2 p=diem(UV),u=vec2(cos(huong),sin(huong)),n=vec2(-u.y,u.x);vec4 o=vec4(0.0);float H=cao_vat;
	// chọn góc nhìn theo hướng bay; goc là góc nghiêng thật của kiếm trong khuôn so với phương ngang
	float doc=asin(clamp(abs(u.y),0.0,1.0)),len=u.y<-0.001?1.0:0.0,lat=u.x>0.001?-1.0:1.0,goc=0.0;vec2 tam=vec2(156.8,105.8),go=vec2(142.0,121.6);
	if(doc>1.0){goc=1.5708;if(len>0.5){tam=vec2(402.1,374.0);go=vec2(403.6,383.2);}else{tam=vec2(664.2,100.7);go=vec2(665.2,121.6);}}
	else if(doc>0.2){goc=0.61;if(len>0.5){tam=vec2(145.1,371.5);go=vec2(142.0,383.2);}else{tam=vec2(409.7,105.8);go=vec2(403.6,121.6);}}
	// nghiêng thêm cho khớp hướng bay; hai hướng thẳng lên xuống và ngang giữ nguyên
	float them=(doc-goc)*(doc>1.0?0.75:1.0)*(len>0.5?1.0:-1.0);
	vec2 q=p*vec2(lat,1.0);q=xoay_(q,-them)/(H/CAO);vec2 um=xoay_(vec2(u.x*lat,u.y),-them);float sau=max(-dot(q,um)-0.02,0.0)+max(q.y-0.06,0.0)*0.5*(1.0-step(0.3,um.y));
	q+=vec2(-um.y,um.x)*sin(sau*17.0-t*PI2)*0.016*smoothstep(0.0,0.30,sau)*ta_phat;
	// sương lạnh kéo sau lưng, cuộn từng cụm
	vec2 s_=vec2(-dot(p,u),dot(p,n));float e=0.0;
	for(float i=0.0;i<15.0;i+=1.0){vec2 z=bam(i*3.7+hat_giong),z2=bam(i*5.1+11.0);float k=fract((i*7.0+z.x*0.3)/15.0+t),b=H*(0.13+0.13*z2.x)*(0.75+0.5*k);vec2 c=vec2(H*mix(0.10,0.74,k),(z.y-0.5)*H*0.66*(0.6+0.5*k))-s_;e+=exp(-dot(c,c)/(b*b))*sin(k*3.1416)*(0.5+0.5*z2.y);}
	float nh=texture(nhieu,p*0.012-u*0.0+vong(0.03)).r;e*=0.75+0.5*smoothstep(0.2,0.85,nh);
	o=vec4(mix(mau_suong*0.75,mix(mau_suong,vec3(1.0),0.25),clamp(e*0.6,0.0,1.0)),0.7)*smoothstep(0.02,1.25,e)*0.42*suong;
	// quầng lam ôm người
	float k_=H/CAO/O;vec3 m=vec3(0.0);float rong=0.0;
	for(float g=0.0;g<12.0;g+=1.0){float a=g*2.39996,d=sqrt((g+0.5)/12.0)*0.085;rong+=mau_(q+vec2(cos(a),sin(a))*d,tam,go,k_).z;}rong/=12.0;
	o=cong(o,vec4(mix(toi,giua,0.45),0.55)*rong*0.72*hao_quang);
	// người: áo lam trong, mép áo và da, kiếm sáng trắng, tóc đậm
	for(float g=0.0;g<4.0;g+=1.0){vec2 j=(vec2(mod(g,2.0),floor(g*0.5))-0.5)*0.5/(H/CAO);m+=mau_(q+j,tam,go,k_);}m*=0.25;
	float s=m.y/max(m.x,0.25);vec3 ao=mix(mix(toi,giua,smoothstep(0.20,0.56,s)),mix(giua,sang,0.30),smoothstep(0.56,0.80,s));ao=mix(ao,mix(sang,vec3(1.0),0.5),smoothstep(0.80,0.93,s));
	float ria=m.x*(1.0-smoothstep(0.55,0.98,rong));ao=mix(ao,mix(giua,sang,0.5),ria*0.35);
	float a_=m.x*do_ro*(0.80+0.20*smoothstep(0.5,0.8,s));o=tren(net_chung(vec4(ao*a_,a_),1.0,1.0,1.0),o);
	// bụi sao trôi lại phía sau
	float b_=0.0;for(float i=0.0;i<16.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong+30.0),z2=bam(i*4.3+41.0);float k=fract((i*7.0+z.x*0.3)/16.0+t);vec2 c=vec2(H*mix(0.1,0.90,k),(z.y-0.5)*H*0.95)-s_;b_+=(exp(-dot(c,c)/(0.8+2.6*z2.y*z2.y))+0.22*exp(-dot(c,c)/16.0))*sin(k*3.1416);}
	o=cong(o,vec4(mix(vec3(0.62,0.72,1.0),vec3(1.0),0.45),0.9)*min(b_,1.0)*bui_sao);
	COLOR=cuoi(o)*COLOR.a;
}
