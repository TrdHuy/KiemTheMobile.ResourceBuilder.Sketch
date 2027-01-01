shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đoàn tượng bằng ánh sáng nối nhau bay theo hướng, tượng xoay mặt theo hướng bay, các tượng sau nhỏ dần rồi trôi nhập vào tượng đầu,
// khói quấn dưới chân. Khuôn là lưới 3 x 2: nghiêng trái, chéo xuống trái, chính diện, chéo lên phải, chính diện ngẩng đầu. Lặp được, dùng cho 16 hướng.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float cao_vat : hint_range(24.0, 180.0, 1) = 106.0; // Chiều cao tượng đầu
uniform float so_vat : hint_range(1.0, 6.0, 1) = 4.0; // Số tượng
uniform float cach : hint_range(8.0, 80.0, 1) = 43.0; // Khoảng cách
uniform float nho_dan : hint_range(0.4, 1.0, 0.01) = 0.76; // Nhỏ dần
uniform float mo_dan : hint_range(0.3, 1.0, 0.01) = 0.74; // Mờ dần
uniform float do_ro : hint_range(0.2, 1.0, 0.01) = 0.85; // Độ rõ
uniform float mem_tuong : hint_range(0.0, 8.0, 0.1) = 1.6; // Tượng mềm
uniform float hao_quang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hào quang
uniform float khi_chan : hint_range(0.0, 2.0, 0.01) = 1.0; // Khí dưới chân
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 0.8; // Bụi sáng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.34, 0.04, 0.62); // Màu đậm
uniform vec3 giua : source_color = vec3(0.90, 0.36, 0.98); // Màu chính
uniform vec3 sang : source_color = vec3(1.00, 0.90, 1.00); // Màu sáng
uniform vec3 mau_khoi : source_color = vec3(0.45, 0.38, 0.90); // Màu khói
group_uniforms;

const float O = 256.0;
const float CAO = 0.82;   // tượng cao bằng chừng này ô khuôn

// x là độ phủ, y là khối sáng tối; q tính theo ô khuôn
vec2 mau_(vec2 q,vec2 tam,float k){if(abs(q.x)>0.48||abs(q.y)>0.48)return vec2(0.0);vec4 c=texture(vat,(tam+q*O)/vec2(textureSize(vat,0)));return vec2(smoothstep(-1.1,1.1,(c.g-0.5)*48.0*k),c.r);}

void fragment(){
	vec2 p=diem(UV),u_=vec2(cos(huong),sin(huong));float H=cao_vat,n=so_vat;vec4 o=vec4(0.0);
	// góc nhìn theo hướng bay
	float doc=asin(clamp(abs(u_.y),0.0,1.0)),len=u_.y<0.0?1.0:0.0,cot=0.0,hang_=0.0,lat=u_.x>0.001?-1.0:1.0;
	if(doc>1.36){cot=len>0.5?1.0:2.0;hang_=len;lat=1.0;}else if(doc>0.58){cot=len>0.5?0.0:1.0;hang_=len;if(len>0.5)lat=-lat;}
	vec2 tam=vec2(123.3,130.3)+vec2(255.5,255.5)*vec2(cot,hang_),buoc=u_*vec2(1.0,0.86)*cach,dau=u_*vec2(0.47,0.43)*H+vec2(0.0,-0.10*H);
	// khói quấn dưới chân, dày ở tượng đầu
	if(khi_chan>0.0){float e=0.0;for(float i=0.0;i<6.0;i+=1.0){if(i>=n)break;float k=pow(nho_dan,i);vec2 c=dau-buoc*i*(1.0-0.05*i)+vec2(0.0,H*0.36*k),d=(p-c)/(vec2(0.64,0.27)*H*k);e+=exp(-dot(d,d)*1.25)*pow(mo_dan,i);}
		vec2 w=vong(0.045);float a=texture(nhieu,p*0.0105+w).r,b=texture(nhieu,p*vec2(0.021,0.028)-w*1.6).r,m=min(e,1.15)*(0.25+0.95*smoothstep(0.15,0.95,a*0.5+b*0.6));
		o=vec4(mix(mau_khoi*0.7,mix(mau_khoi,vec3(1.0),0.45),clamp(m,0.0,1.0)),0.8)*smoothstep(0.05,1.1,m)*0.60*min(khi_chan,1.6);}
	// tượng sau trôi dần lên nhập vào tượng đầu, tượng cuối hiện dần nên vòng lặp nối liền
	for(float j=0.0;j<6.0;j+=1.0){if(j>=n)break;float i=len>0.5?j:n-1.0-j,x=i<0.5?0.0:i-t,k=pow(nho_dan,x);
		float mo=pow(mo_dan,x)*(i<0.5?1.0:smoothstep(0.0,0.45,x)*(1.0-smoothstep(n-1.9,n-1.0,x)*0.999));if(mo<0.004)continue;
		vec2 c=dau-buoc*x*(1.0-0.05*x)+vec2(0.0,H*0.5*(1.0-k)*0.55),q=(p-c)/(H*k/CAO);q.x*=lat;float s=H*k/CAO/O,r_=mem_tuong/(H*k/CAO);
		vec2 m=mau_(q,tam,s)*2.0;float w=2.0,rong=0.0;
		for(float g=0.0;g<8.0;g+=1.0){float gg=g*2.39996,d=sqrt((g+0.5)/8.0);vec2 e=vec2(cos(gg),sin(gg))*d;m+=mau_(q+e*r_,tam,s);w+=1.0;rong+=mau_(q+e*(r_*2.0+0.055),tam,s).x;}
		m/=w;rong/=8.0;
		float hq=rong*hao_quang*mo*0.55;o=tren(vec4(giua*hq*0.75,hq*0.30),o);
		// chân tượng tan vào khói, rìa sáng hơn lòng như hình bằng ánh sáng
		float chan=1.0-smoothstep(0.32,0.43,q.y)*0.45,ria=m.x*(1.0-smoothstep(0.55,1.0,rong)),loe=0.08*exp(-pow((q.y+0.5-mix(-0.3,1.3,fract(t+i*0.2)))*4.0,2.0));
		float e=clamp((m.y/max(m.x,0.2)-0.24)*1.42+ria*0.50+loe,0.0,1.15),a=m.x*chan*mo*do_ro*(0.40+0.60*smoothstep(0.05,0.80,e));
		vec3 mau=mix(mix(toi,giua,smoothstep(0.06,0.60,e)),sang,smoothstep(0.55,1.0,e));
		o=tren(vec4(mau*min(a*1.08,1.0),a),o);}
	if(bui_sang>0.0){float s=0.0;for(float i=0.0;i<20.0;i+=1.0){vec2 z=bam(i*3.1+7.0+hat_giong),z2=bam(i*4.3+3.0);float k=fract(z2.x+t),xa=k*(n-1.0)*0.8;s+=dom(p-(dau-buoc*xa+vec2((z.x-0.5)*0.8,0.12+(z.y-0.5)*0.55)*H*pow(nho_dan,xa)),0.9+1.1*z2.y)*sin(k*3.1416);}
		s=min(s*bui_sang,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.4)*s,s*0.7));}
	COLOR=cuoi(net_chung(o,1.0,1.0,0.0))*COLOR.a;
}
