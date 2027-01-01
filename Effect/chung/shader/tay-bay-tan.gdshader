shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Bàn tay bay theo hướng, cổ tay áo tan dần thành khói, có đuôi khí và hào quang. Lặp được.
// Khuôn là lưới 3 x 2: nghiêng trái, chéo thấy lòng bàn tay, chính diện lòng bàn tay, chéo thấy mu bàn tay, chính diện mu bàn tay.
// Bay xuống thấy lòng bàn tay, bay lên thấy mu bàn tay; ngón tay luôn hướng lên.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float dai_vat : hint_range(30.0, 240.0, 1) = 96.0; // Chiều cao vật
uniform float nang : hint_range(0.0, 120.0, 1) = 0.0; // Nâng lên
uniform float uon : hint_range(0.0, 12.0, 0.1) = 0.0; // Uốn lượn
uniform float hao_quang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hào quang
uniform float duoi_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Đuôi khí
uniform float dai_duoi : hint_range(0.4, 2.5, 0.01) = 1.1; // Đuôi dài
uniform float rong_duoi : hint_range(0.05, 0.6, 0.01) = 0.2; // Đuôi rộng
uniform float bong_mo : hint_range(0.0, 1.0, 0.01) = 0.0; // Bóng mờ phía sau
uniform float tan_goc : hint_range(0.0, 0.8, 0.01) = 0.38; // Gốc tan dần
uniform float tan_lua : hint_range(0.0, 2.0, 0.01) = 0.8; // Tàn lửa

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.78, 0.26, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.66, 0.14); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.97, 0.74); // Màu sáng
group_uniforms;

const float O = 256.0;
const float CAO = 0.87;   // bàn tay cao bằng chừng này ô khuôn

// bàn tay ở ô có tâm `tam`, cạnh ô `co_` điểm ảnh, đặt giữa gốc q; loe là vệt sáng chạy qua
vec4 ve_vat(vec2 q,vec2 tam,float co_,float loe){
	vec2 w=q/co_;if(abs(w.x)>0.47||abs(w.y)>0.47)return vec4(0.0);
	vec4 k=texture(vat,(tam+w*O)/vec2(textureSize(vat,0)));w=w/vec2(CAO)*0.9+0.5;float d=(k.g-0.5)*48.0*co_/O,a=smoothstep(-0.6,0.7,d),e=k.r;
	float bo=smoothstep(-2.0,-0.4,d)*dam()*0.75,ria=(1.0-smoothstep(0.4,2.4,d))*a;
	vec3 c=mix(tong(e*1.05,toi,giua,sang),vec3(1.0),clamp(smoothstep(0.80,1.0,e)*0.45+loe,0.0,1.0));c=mix(c,sang,ria*0.55);
	// gốc vật (mép dưới khuôn) tan dần, mép tan gợn theo nhiễu và chạy liền vòng lặp
	float xe=texture(nhieu,w*vec2(0.55,0.35)+vong(0.05)+0.2).r-0.5,con=1.0-smoothstep(1.0-tan_goc,1.0-tan_goc*0.12,w.y+xe*tan_goc*0.9);if(tan_goc<=0.0)con=1.0;
	return tren(vec4(c*a,a*0.96),vec4(muc(toi)*bo,bo))*con;
}

void fragment(){
	vec2 p=diem(UV)+vec2(0.0,nang),u=vec2(cos(huong),sin(huong)),n=vec2(-u.y,u.x);if(n.y<-0.0001)n=-n;
	// góc nhìn theo hướng bay; ô nghiêng và ô chéo vẽ quay sang trái, bay sang phải thì lật
	float doc=asin(clamp(abs(u.y),0.0,1.0)),lat=u.x>0.001?-1.0:1.0;bool len=u.y<0.0;vec2 tam=vec2(140.0,128.5);
	if(doc>1.36){tam=len?vec2(394.5,383.0):vec2(658.5,131.0);lat=1.0;}else if(doc>0.58)tam=len?vec2(145.0,384.5):vec2(393.5,128.0);
	vec2 q=vec2(dot(p,u),dot(p,n));float co_=dai_vat/CAO,L=dai_vat*0.5,x=q.x/L,Rd=dai_vat*rong_duoi;vec4 o=vec4(0.0);
	float n1=texture(nhieu,vec2(q.x*0.0042+t,q.y*0.013)).r,n2=texture(nhieu,vec2(q.x*0.009+t*2.0+0.3,q.y*0.024+0.5)).r,nx=n1*0.6+n2*0.4;
	// đuôi: nở ở thân vật, thuôn dần về sau, bị nhiễu xé thành lưỡi lửa
	float doc_=smoothstep(-1.0-dai_duoi,-0.55,x)*(1.0-smoothstep(0.45,1.05,x)),be=Rd*mix(0.35,1.0,smoothstep(-1.0-dai_duoi,0.1,x)),y=(q.y+(n2-0.5)*Rd*0.9*(1.0-smoothstep(-0.9,0.4,x)))/be;
	float e=exp(-y*y)*doc_*(0.30+1.15*smoothstep(0.28,0.72,nx));o=tren(quang(e*hao_quang*0.75,toi,giua,sang,0.50),o);
	float l=exp(-y*y*3.2)*doc_*(1.0-smoothstep(-0.15,0.55,x))*smoothstep(0.36,0.66,nx);o=tren(lop(l*duoi_khi*1.15,toi,giua,sang,0.82),o);
	float song=sin(x*4.2+t*PI2)*uon*smoothstep(-1.0,0.6,-x);vec2 v=p-n*song;
	if(bong_mo>0.0)for(float i=2.0;i>0.0;i-=1.0){vec2 b=v+u*dai_vat*0.13*i;b.x*=lat;o=tren(ve_vat(b,tam,co_,0.0)*bong_mo*(0.42-0.13*i),o);}
	float loe=exp(-pow((x-mix(-1.4,1.4,t))*4.5,2.0));v.x*=lat;o=tren(ve_vat(v,tam,co_,loe*0.45),o);
	if(tan_lua>0.0){float s=0.0;for(float i=0.0;i<16.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong),z2=bam(i*2.1+9.0);float k=fract(z.x+t);s+=dom(q-vec2(mix(0.4,-0.9-dai_duoi*0.8,k)*L,(z.y-0.5)*Rd*(1.6+2.0*k)),1.0+1.3*z2.y)*sin(k*3.1416);}
		s=min(s*tan_lua,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.3)*s,s*0.7));}
	COLOR=cuoi(o)*COLOR.a;
}
