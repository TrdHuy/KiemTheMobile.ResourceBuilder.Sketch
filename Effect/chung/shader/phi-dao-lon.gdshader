shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Năm phi đao lục bay thành chùm: một thanh lớn ở giữa, bốn thanh nhỏ hai bên, thanh nào cũng lộn vòng tới trước và kéo vệt cong theo mũi.
// Đao lộn trong mặt phẳng đứng chứa hướng bay, nên bay lên hay xuống thì chỉ thấy sống đao. Sau đao lớn là luồng khí sáng gợn sóng. Lặp được.
group_uniforms Hinh;
uniform float dai_dao : hint_range(16.0, 70.0, 1) = 37.0; // Đao lớn dài
uniform float dai_nho : hint_range(8.0, 40.0, 1) = 20.0; // Đao nhỏ dài
uniform float day_dao : hint_range(0.5, 2.5, 0.01) = 1.0; // Đao dày
uniform float gian : hint_range(0.5, 1.6, 0.01) = 1.0; // Đao nhỏ cách xa
uniform float vet_cong : hint_range(0.0, 2.0, 0.01) = 1.0; // Vệt cong theo mũi
uniform float luong_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Luồng khí giữa
uniform float vet_hat : hint_range(0.0, 2.0, 0.01) = 1.0; // Vệt hạt kéo sau
uniform float hao_quang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hào quang

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.10, 0.42, 0.03); // Màu đậm
uniform vec3 giua : source_color = vec3(0.22, 0.88, 0.07); // Màu chính
uniform vec3 sang : source_color = vec3(0.84, 1.0, 0.76); // Màu sáng
group_uniforms;

const float NEN=0.77; // mặt đất nhìn nghiêng
const float CAO=0.92; // chiều cao nhìn nghiêng
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
// một thanh đao: tam là chỗ đứng trên màn hình, b hướng bay, g góc lộn (0 là mũi chỉ tới trước, tăng thì mũi chúc xuống)
vec4 dao(vec2 p,vec2 tam,vec2 b,float g,float L,float w0,float ro){
	vec2 u=vec2(0.0,-CAO),v=b*cos(g)-u*sin(g),q=p-tam;float R=L*0.5;if(length(q)>R*1.6+8.0)return vec4(0.0);
	vec4 o=vec4(0.0);float ngang=smoothstep(0.10,0.55,abs(b.x));
	// vệt cong: mũi đao vừa quét qua, dày ở giữa, nhọn hai đầu
	float gan=99.0,x=0.0;vec2 a=v*R;for(float i=1.0;i<=12.0;i+=1.0){float h=i/12.0,gg=g-h*2.15;vec2 c=(b*cos(gg)-u*sin(gg))*R*(1.0+0.22*sin(h*3.1416)),s=c-a,e=q-a;float k=clamp(dot(e,s)/max(dot(s,s),0.01),0.0,1.0),l=length(e-s*k);if(l<gan){gan=l;x=(i-1.0+k)/12.0;}a=c;}
	float wc=w0*1.05*pow(max(sin(pow(x,0.8)*3.1416),0.0),0.8),vc=(1.0-smoothstep(wc*0.35,wc+0.55,gan))*(1.0-0.55*x)*ngang*vet_cong;
	o=vec4(mix(giua,sang,0.10),0.85)*min(vc,1.0)*0.80;o=cong(o,vec4(giua,0.5)*exp(-gan/2.6)*0.30*(1.0-x)*ngang*vet_cong);
	// thân đao: chuôi ngắn, lưỡi phình rồi nhọn ở mũi
	float dd=max(dot(v,v),0.0004),k=clamp(dot(q,v)/(dd*R),-1.0,1.0),l=length(q-v*R*k),m=k*0.5+0.5,w=w0*(m<0.26?0.52:mix(0.95,1.18,smoothstep(0.26,0.50,m))*(1.0-smoothstep(0.55,1.0,m)*0.92));
	float than=1.0-smoothstep(w*0.55,w+0.45,l),luoi=smoothstep(0.22,0.30,m);
	o=cong(o,vec4(giua,0.6)*exp(-max(l-w,0.0)/2.2)*0.55);
	return tren(vec4(mix(mix(giua,sang,0.15),mix(sang,vec3(1.0),0.35*(1.0-smoothstep(0.0,w,l))),luoi),0.97)*than,o)*ro;
}
void fragment(){
	vec2 p=diem(UV),b=vec2(cos(huong),sin(huong)*NEN),n=vec2(-sin(huong),cos(huong)*NEN),v=normalize(b),m=vec2(-v.y,v.x);float s=length(b),x=dot(p,v)/s,y=dot(p,m),k=t*PI2;vec4 o=vec4(0.0);
	// hào quang ôm cả chùm
	float hq=length(vec2((x+2.0)/56.0,y/40.0));o=vec4(mix(toi,giua,0.45),0.5)*(1.0-smoothstep(0.15,1.0,hq))*0.42*hao_quang;
	o=cong(o,vec4(giua,0.5)*exp(-pow(length(vec2((x+10.0)/30.0,y/14.0)),2.0)*1.4)*0.24*hao_quang);
	// hai vệt hạt của đôi đao ngoài cùng
	float f=0.0;for(float i=0.0;i<2.0;i+=1.0){vec2 c=n*(i*2.0-1.0)*32.0*gian;vec2 e=p-c;float ex=dot(e,v)/s,ey=dot(e,m),h=o_bam(floor(p*1.5)+vec2(floor(t*6.0)*37.0,i*50.0))*0.5+0.5*min_hat(vec2(ex/2.0+t*18.0,ey+i*20.0));f+=exp(-ey*ey/4.5)*smoothstep(-74.0,-46.0,ex)*(1.0-smoothstep(-20.0,-6.0,ex))*smoothstep(0.30,0.85,h);}
	o=cong(o,vec4(mix(toi,giua,0.75),0.7)*min(f,1.0)*0.80*vet_hat);
	// luồng khí sáng gợn sóng sau đao lớn
	float doc=smoothstep(-44.0,-30.0,x)*(1.0-smoothstep(4.0,17.0,x)),hat=0.5+0.5*min_hat(p/1.7+vec2(t*6.0,3.0)),nut=0.0;
	for(float i=0.0;i<6.0;i+=1.0){vec2 e=vec2(x+36.0-i*9.0,y-2.6*sin(i*2.6+k));nut+=exp(-dot(e,e)/15.0);}
	float nen=exp(-pow(y/6.0,2.0))*doc;
	o=cong(o,vec4(mix(giua,sang,0.80),0.75)*nen*0.50*hat*luong_khi);o=cong(o,vec4(mix(sang,vec3(1.0),0.5),0.8)*min(nut,1.0)*doc*0.58*luong_khi);
	// bốn đao nhỏ rồi đao lớn, mỗi thanh một nhịp lộn
	vec4 d=vec4(0.0);for(float i=0.0;i<4.0;i+=1.0){float be=i<2.0?-1.0:1.0,xa=mod(i,2.0)<0.5?32.0:21.0,doc=mod(i,2.0)<0.5?-9.0:9.0;vec2 c=n*be*xa*gian+b*(doc+(bam(i*3.1+2.0).x-0.5)*6.0);d=tren(dao(p,c,b,k+i*1.9+0.6,dai_nho,1.0*day_dao,0.95),d);}
	d=tren(dao(p,b*18.0,b,k-0.25,dai_dao,1.85*day_dao,1.0),d);
	o=tren(net_chung(d,1.0,1.0,1.0),o);COLOR=cuoi(o)*COLOR.a; // nét toon và viền chỉ ăn vào đao
}
