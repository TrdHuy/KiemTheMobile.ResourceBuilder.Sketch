shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Dải ngân hà nằm trên đất: nhiều cánh tơ mảnh cong quanh lõi khí sáng, viền chấm và chữ mờ, màu ngả tím rồi lam. Lặp được.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 110.0, 1) = 49.0; // Bán kính
uniform float so_canh : hint_range(4.0, 16.0, 1) = 9.0; // Số cánh
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.68; // Độ nghiêng
uniform float canh : hint_range(0.0, 2.0, 0.01) = 1.0; // Cánh tơ
uniform float loi_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Lõi khí
uniform float vien_cham : hint_range(0.0, 2.0, 0.01) = 1.0; // Viền chấm

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.14, 0.08, 0.76); // Màu đậm
uniform vec3 giua : source_color = vec3(0.42, 0.28, 0.98); // Màu chính
uniform vec3 sang : source_color = vec3(0.94, 0.88, 1.0); // Màu sáng
uniform vec3 mau_doi : source_color = vec3(0.66, 0.20, 0.94); // Màu đổi
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV),d=p/vec2(1.0,nghieng);float r=length(d),a=atan(d.y,d.x),y=r/ban_kinh,k=0.5+0.5*cos(t*PI2);vec4 o=vec4(0.0);vec3 cm=mix(giua,mau_doi,k*0.75),ct=mix(toi,mau_doi*0.55,k*0.6);
	o=vec4(ct,0.72)*exp(-pow(y,3.0)*1.15)*0.78*(1.0-smoothstep(1.0,1.35,y));
	float gg=PI2/so_canh,xo=1.9*pow(y,0.8),f=0.0;for(float j=0.0;j<3.0;j+=1.0){float b=mod(a+xo+t*gg+j*gg*0.21+gg*0.5,gg)-gg*0.5,id=mod(floor((a+xo+t*gg+j*gg*0.21+gg*0.5)/gg),so_canh),e=b*r/(0.9+2.1*(1.0-abs(y*2.0-1.1)));f+=exp(-e*e)*smoothstep(0.30,0.48,y)*(1.0-smoothstep(0.76-0.08*j,0.96-0.10*j,y))*(1.0-0.25*j);}
	o=cong(o,vec4(mix(cm,sang,0.55*min(f,1.0)),0.86)*min(f,1.0)*0.74*canh);
	// lõi: mây sáng trộn hai pha cho liền vòng
	vec2 q=xoay(y*2.4)*d;float n1=may(q/8.0+vec2(t*3.0,0.0)),n2=may(q/8.0+vec2((t-1.0)*3.0,0.0)),n=mix(n1,n2,t),h=min_hat(q/2.1+40.0),l=exp(-y*y*4.6);o=cong(o,vec4(mix(cm,sang,smoothstep(0.50,0.68,n)),0.88)*l*smoothstep(0.36,0.62,n)*(0.65+0.5*h)*0.95*loi_khi);o=cong(o,vec4(sang,0.9)*smoothstep(0.80,0.90,h)*l*0.75*loi_khi);
	float N=54.0,u=abs(fract((a/PI2+0.5)*N+t)-0.5),v=exp(-pow((y-0.985)*ban_kinh/0.8,2.0))*smoothstep(0.38,0.24,u)+0.5*exp(-pow((y-1.06)*ban_kinh/0.7,2.0))*smoothstep(0.24,0.36,u);vec2 c=vec2((a/PI2+0.5)*30.0,(y-0.88)*ban_kinh/3.0),oc=floor(c*2.0);float chu=step(0.56,o_bam(vec2(mod(oc.x,60.0)+10.0,oc.y+20.0)))*(1.0-smoothstep(0.045,0.075,abs(y-0.88)));o=cong(o,vec4(mix(cm,sang,0.2),0.8)*(v+chu*0.55)*mix(0.75,0.35,k)*vien_cham);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
