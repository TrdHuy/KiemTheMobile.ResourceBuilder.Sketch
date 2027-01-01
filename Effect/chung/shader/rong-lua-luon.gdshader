shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Hai con rồng lửa đuổi nhau lượn theo hình số tám dựng đứng quanh người: gai lưng quay ra ngoài, khúc vòng ra sau thì mờ đi,
// thân tỏa tia lửa, khói cam mỏng bốc quanh, sao lửa lấp lánh. Lặp được.
// Khuôn là rồng thân thẳng, shader uốn thân theo đường lượn, riêng đầu giữ nguyên hình để không méo.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 60.0, 1) = 37.0; // Vòng lượn rộng
uniform float cao_vong : hint_range(30.0, 80.0, 1) = 51.0; // Vòng lượn cao
uniform float dai_than : hint_range(80.0, 200.0, 1) = 158.0; // Rồng dài
uniform float do_ro : hint_range(0.0, 1.0, 0.01) = 0.88; // Độ rõ của rồng
uniform float khuc_sau : hint_range(0.0, 1.0, 0.01) = 0.50; // Khúc phía sau rõ
uniform float tia_than : hint_range(0.0, 2.0, 0.01) = 1.0; // Tia lửa quanh thân
uniform float khoi_do : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói cam
uniform float sao_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao lửa

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.70, 0.22, 0.03); // Màu đậm
uniform vec3 giua : source_color = vec3(0.96, 0.56, 0.13); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.90, 0.46); // Màu sáng
uniform vec3 mau_khoi : source_color = vec3(0.78, 0.33, 0.12); // Màu khói
group_uniforms;

float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

const float DAU=0.215;   // phần chiều dài là đầu
const vec2 TRUC=vec2(8.0,83.0); // mõm và trục thân trong khuôn 512x128
// z.x đo từ mõm về đuôi, z.y đo từ trục thân lên lưng, đều theo điểm ảnh. Trả về khối sáng và độ phủ.
vec2 mau_rong(vec2 z){
	float tl=496.0/dai_than;vec2 r=vec2(0.0);
	for(int i=0;i<4;i++){vec2 w=(TRUC+vec2(z.x,-z.y)*tl+(vec2(float(i%2),float(i/2))-0.5)*tl*0.5)/vec2(512.0,128.0);
		if(w.x>0.0&&w.x<1.0&&w.y>0.0&&w.y<1.0){vec4 k=texture(vat,w);float a=smoothstep(-0.5,0.5,(k.g-0.5)*48.0/tl);r+=vec2(k.r*a,a)*0.25;}}
	return vec2(r.x/max(r.y,0.01),r.y);
}
vec2 duong(float u){float g=u*PI2;return vec2(sin(g*2.0)*ban_kinh*(cos(g)>0.0?1.0:0.92),-cos(g)*cao_vong+13.0*sin(g)*sin(g));}
void fragment(){
	vec2 p=diem(UV);float n=mix(may(p/12.0+vec2(3.0,t*3.0)),may(p/12.0+vec2(3.0,(t-1.0)*3.0)),t),l=length((p-vec2(0.0,4.0))/vec2(ban_kinh*1.42,cao_vong*1.36));
	float vanh=(1.0-smoothstep(0.60,1.0,l+(0.5-n)*0.6))*(0.35+0.65*smoothstep(0.10,0.75,l));
	vec4 o=vec4(mau_khoi,0.72)*vanh*(0.45+0.8*n)*0.52*khoi_do,lop_sau=vec4(0.0),lop_truoc=vec4(0.0);float anh=0.0;
	for(float k=0.0;k<2.0;k+=1.0){
		float u0=t*0.5+k*0.5,di=0.0,gan=999.0,sm=0.0,um=0.0,cach=0.0,uc=u0;vec2 a=duong(u0),mom=a,co=a;
		for(float i=1.0;i<=80.0;i+=1.0){float u=u0-i*0.0075;vec2 b=duong(u),v=b-a;float L=length(v);if(di>dai_than)break;
			if(di<dai_than*DAU){co=b;uc=u;}
			float h=clamp(dot(p-a,v)/max(dot(v,v),0.001),0.0,1.0);vec2 e=p-a-v*h;float d=length(e);
			if(d<gan){gan=d;sm=di+L*h;um=u;vec2 T=-v/max(L,0.001);cach=dot(e,vec2(T.y,-T.x));}
			di+=L;a=b;}
		anh+=exp(-gan/6.5)*(1.0-smoothstep(dai_than*0.9,dai_than*1.02,sm));
		// thân uốn theo đường lượn, gai quay ra ngoài vòng
		vec2 m=mau_rong(vec2(sm,cach*(cos(um*PI2)>0.0?1.0:-1.0)))*step(dai_than*DAU*0.80,sm)*max(step(dai_than*DAU,sm),step(abs(cach),6.5))*(1.0-smoothstep(0.6,1.6,gan-abs(cach)));float sau=0.5+0.5*sin(um*PI2);
		// đầu: đặt thẳng theo hướng từ cổ tới mõm
		vec2 T=normalize(mom-co),q=p-co;vec2 md=mau_rong(vec2(dai_than*DAU-dot(q,T),dot(q,vec2(T.y,-T.x))*(cos(uc*PI2)>0.0?1.0:-1.0)))*smoothstep(-8.0,-5.0,dot(q,T));
		if(md.y>m.y){m=md;sau=mix(0.5+0.5*sin(uc*PI2),1.0,0.45);}
		float e=m.x;vec3 c=mix(mix(toi,giua,smoothstep(0.05,0.50,e)),sang,smoothstep(0.50,0.95,e));
		vec4 r=vec4(c,0.95)*m.y*do_ro*mix(khuc_sau,1.0,smoothstep(0.1,0.7,sau));
		if(sau>0.5)lop_truoc=tren(r,lop_truoc);else lop_sau=tren(r,lop_sau);}
	// tia lửa tỏa từ thân ra ngoài
	vec2 tam=p-vec2(0.0,2.0);float goc=atan(tam.y,tam.x)/PI2,tia=min_hat(vec2(fract(goc+0.5)*90.0,floor(t*5.0)*3.0));
	o=cong(o,vec4(mix(toi,giua,0.55)*1.05,0.55)*min(anh,1.0)*(0.56+0.75*smoothstep(0.45,0.85,tia)*smoothstep(0.35,0.9,l))*tia_than);
	vec4 rong=net_chung(tren(lop_truoc,lop_sau),1.0,1.0,1.0);o=tren(rong,o); // nét toon và viền chỉ ăn vào rồng, khói luôn mềm
	float f=0.0;for(float i=0.0;i<16.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong),z2=bam(i*4.1+3.0);float q=sin(fract(z2.x+t)*3.1416);vec2 c=abs(p-duong(z.x)-(z-0.5)*14.0);float co_=(3.0+5.0*z2.y)*q;
		f+=q*(exp(-dot(c,c)/1.4)+0.75*(exp(-c.y*c.y/0.35)*(1.0-smoothstep(0.0,co_+0.01,c.x))+exp(-c.x*c.x/0.35)*(1.0-smoothstep(0.0,co_+0.01,c.y))));}
	o=cong(o,vec4(mix(sang,vec3(1.0),0.3),0.9)*min(f,1.0)*sao_lua);COLOR=cuoi(o)*COLOR.a;
}
