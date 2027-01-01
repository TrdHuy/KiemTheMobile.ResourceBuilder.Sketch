shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Lưỡi khí một phần tư vành dựng đứng, chém theo hướng bay (bay ngang thấy cả lưỡi, bay lên xuống chỉ thấy sống đao): mép sáng rực thuôn về mũi, thân loang hạt về sau, vệt đứt nét kéo đuôi. Lặp được.
group_uniforms Hinh;
uniform float mui : hint_range(20.0, 110.0, 1) = 56.0; // Mũi cách tâm
uniform float dai_luoi : hint_range(20.0, 130.0, 1) = 72.0; // Lưỡi dài
uniform float cao_luoi : hint_range(12.0, 90.0, 1) = 44.0; // Lưỡi cao
uniform float than_loang : hint_range(0.0, 2.0, 0.01) = 1.0; // Thân loang
uniform float day_dao : hint_range(0.04, 0.5, 0.01) = 0.14; // Sống đao dày
uniform float vet_duoi : hint_range(0.0, 2.0, 0.01) = 1.0; // Vệt đuôi

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.52, 0.46, 0.0); // Màu đậm
uniform vec3 giua : source_color = vec3(0.96, 0.84, 0.06); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 0.72); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// lưỡi khí nằm trong mặt phẳng dựng đứng chứa hướng bay: s đo dọc hướng bay, w đo xuống đất
vec4 luoi(vec2 p,vec2 b){
	float c=b.x<-0.001?-max(-b.x,day_dao):max(b.x,day_dao),s=p.x/c,w=p.y-s*b.y-6.0;vec4 o=vec4(0.0);
	// phần tư vành: tâm ở sau mũi, cung đi từ đỉnh xuống mũi
	vec2 q=vec2((s+dai_luoi)/dai_luoi,-w/cao_luoi);float r=length(q),g=atan(q.y,q.x),trong=smoothstep(-0.03,0.02,q.y)*step(-0.6,q.x),x=(1.0-r)*mix(dai_luoi,cao_luoi,smoothstep(0.2,1.3,g)),day=mix(9.0,3.5,smoothstep(0.0,1.6,g));
	float ha=min_hat(vec2(s+t*22.0,w)/1.2),e=smoothstep(-1.4,0.6,x)*trong*(1.0-smoothstep(1.35,2.05,g)),l=e*(1.0-smoothstep(day*0.4,day*1.5,x)),th=e*exp(-max(x,0.0)/(cao_luoi*0.42))*(1.0-smoothstep(0.55,1.0,x/cao_luoi));
	o=vec4(mix(toi,giua,th),0.75)*th*(0.62+0.38*smoothstep(0.30,0.62,ha+th*0.4))*0.92*than_loang;o=tren(vec4(mix(giua,mix(sang,vec3(1.0),0.5),l*(1.0-smoothstep(0.2,1.5,g)*0.75)),0.94)*l,o);
	o=cong(o,vec4(giua,0.45)*exp(-max(-x,0.0)/3.0)*step(x,0.0)*trong*(1.0-smoothstep(1.0,1.9,g))*0.45);
	return o;
}

void fragment(){
	vec2 b=vec2(cos(huong),sin(huong)*0.77),v=normalize(b),n=vec2(-v.y,v.x);if(v.x<-0.001)n=-n;vec2 p=diem(UV)-b*mui;float s=dot(p,v)/length(b),w=dot(p,n)-6.0;vec4 o=vec4(0.0);
	// lưỡi nhìn nghiêng rất mảnh nên lấy bốn mẫu ngang cho khỏi răng cưa
	for(float i=0.0;i<4.0;i+=1.0)o+=luoi(p+vec2((i-1.5)*0.25,0.0),b)*0.25;
	float f=0.0;for(float i=0.0;i<9.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong);float nn=(z.x-0.42)*0.42,ks=-s,y=w+0.0-nn*ks,L=dai_luoi*(0.7+0.75*z.y),u=fract(ks/17.0-t+z.y*3.0);f+=exp(-y*y*3.6)*smoothstep(4.0,16.0,ks)*(1.0-smoothstep(L*0.7,L,ks))*smoothstep(0.0,0.12,u)*(1.0-smoothstep(0.42,0.60,u));}
	f=min(f,1.0)*vet_duoi;o=cong(o,vec4(mix(giua,sang,0.2),0.8)*f*0.90);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
