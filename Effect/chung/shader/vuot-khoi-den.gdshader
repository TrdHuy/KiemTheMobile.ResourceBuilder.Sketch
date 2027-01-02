shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Móng vuốt quỷ vồ tới trước, cánh tay là dải khói đen thuôn nhọn về sau, viền khí lục xơ như lửa, mấy sợi tơ lục quấn xoắn quanh. Lặp được, dùng cho 16 hướng.
// Vật trong khuôn phải chỉ sang trái.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float dai_ca : hint_range(80.0, 220.0, 1) = 150.0; // Dài cả cánh tay
uniform float dai_vuot : hint_range(40.0, 140.0, 1) = 82.0; // Móng vuốt dài
uniform float khoi_den : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói đen
uniform float khi_luc : hint_range(0.0, 2.0, 0.01) = 1.0; // Khí lục
uniform float to_quan : hint_range(0.0, 2.0, 0.01) = 1.0; // Tơ quấn

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.00, 0.16, 0.01); // Màu đậm
uniform vec3 giua : source_color = vec3(0.03, 0.46, 0.05); // Màu chính
uniform vec3 sang : source_color = vec3(0.14, 0.78, 0.16); // Màu sáng
group_uniforms;

float nh_(vec2 v){return texture(nhieu,v).r;}
void fragment(){
	vec2 p=diem(UV),u=vec2(cos(huong),sin(huong)),n=vec2(-u.y,u.x);if(n.y<-0.0001||(abs(n.y)<0.001&&n.x<0.0))n=-n;
	float co=mix(1.0,0.90,abs(u.y));p-=u*vec2(18.0,24.0);vec2 q=vec2(dot(p,u),dot(p,n))/co;float L=dai_ca*0.5,x=q.x/L;vec4 mem=vec4(0.0);
	// thân khói: phình ở cổ tay, thuôn nhọn về sau; mép xơ thành lưỡi, trôi ngược về sau
	float doc=clamp((x+1.0)/1.45,0.0,1.0),w=mix(1.0,15.0,pow(sin(min(doc*1.18,1.0)*1.5708),1.6))*(1.0-smoothstep(0.86,1.0,doc)*0.55);
	float a=nh_(vec2(q.x*0.0055+t,q.y*0.017)),b=nh_(vec2(q.x*0.011+t*2.0+0.3,q.y*0.030+0.5)),m=a*0.55+b*0.45,y=abs(q.y+(b-0.5)*9.0*(1.0-doc))/w,dau=smoothstep(-1.02,-0.80,x)*(1.0-smoothstep(0.22,0.50,x));
	float lu=(1.0-smoothstep(0.55,1.75,y+(0.5-m)*1.9))*dau;mem=vec4(mix(toi*1.4,giua,smoothstep(0.35,0.70,m)),0.80)*lu*0.80*khi_luc;
	float de=(1.0-smoothstep(0.25,1.05,y+(0.5-m)*0.8))*dau;mem=tren(vec4(0.0,0.025,0.005,1.0)*de*0.96*min(khoi_den,1.04),mem);
	mem=mem*((1.0-pow(1.0-min(mem.a,0.995),3.0))/max(mem.a,0.002));
	// tơ lục quấn quanh cánh tay
	float to=0.0;for(float i=0.0;i<3.0;i+=1.0){float g=q.x*0.085+t*PI2+i*2.0944,yy=sin(g)*w*(0.95+0.12*i);to+=exp(-pow((q.y-yy)/0.75,2.0))*(0.25+0.75*smoothstep(-0.3,0.8,cos(g)));}
	vec4 o=vec4(mix(giua,sang,0.85),0.92)*min(to,1.0)*smoothstep(-0.62,-0.20,x)*(1.0-smoothstep(0.25,0.46,x))*0.90*to_quan;
	// móng vuốt: cổ tay tan vào khói
	vec2 ts=vec2(textureSize(vat,0)),cv=vec2(dai_vuot,dai_vuot*ts.y/ts.x),v=vec2(L-q.x,q.y)/cv+vec2(0.0,0.46);vec4 k=vec4(0.0);if(v.x>0.0&&v.x<1.0&&v.y>0.0&&v.y<1.0)k=texture(vat,v);
	float d=(k.g-0.5)*48.0*cv.y*co/ts.y,ta=smoothstep(-0.6,0.7,d)*(1.0-smoothstep(0.50,0.80,v.x+(0.5-m)*0.25)),e=k.r*(1.0-0.55*smoothstep(0.35,0.70,v.x));
	mem=tren(vec4(0.0,0.02,0.0,0.9)*smoothstep(-4.5,0.0,d)*(1.0-smoothstep(0.45,0.75,v.x))*0.75,mem);
	vec3 c=mix(mix(toi,giua,smoothstep(0.25,0.62,e)),sang,smoothstep(0.60,0.92,e));o=tren(vec4(c,1.0)*ta*0.98,o);
	COLOR=cuoi(tren(net_chung(o,1.0,1.0,1.0),mem))*COLOR.a;
}
