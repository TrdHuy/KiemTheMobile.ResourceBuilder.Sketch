shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vành chữ khắc nằm trên đất, hở phía trên, quay chậm; giữa vành là đôi ngựa đá quay lưng vào nhau. Lặp được.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 120.0, 1) = 66.0; // Bán kính vành
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.72; // Độ nghiêng
uniform float cao_ngua : hint_range(10.0, 80.0, 1) = 46.0; // Ngựa cao
uniform float chu_khac : hint_range(0.0, 2.0, 0.01) = 1.0; // Chữ khắc
uniform float vet_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Vệt sáng
uniform float ho_tren : hint_range(0.0, 2.0, 0.01) = 1.0; // Hở phía trên

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.0, 0.36, 0.24); // Màu đậm
uniform vec3 giua : source_color = vec3(0.05, 0.84, 0.54); // Màu chính
uniform vec3 sang : source_color = vec3(0.86, 1.0, 0.95); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// vật thể cỡ `co_` điểm ảnh đặt giữa gốc q; trả màu theo khối và viền sáng
vec4 ve_vat(vec2 q,vec2 co_){
	vec2 w=q/co_+0.5;if(w.x<0.0||w.x>1.0||w.y<0.0||w.y>1.0)return vec4(0.0);
	vec4 k=texture(vat,w);float d=(k.g-0.5)*48.0*co_.y/float(textureSize(vat,0).y),a=smoothstep(-0.6,0.7,d),ria=(1.0-smoothstep(0.3,2.0,d))*a;
	vec3 c=mix(mix(toi,giua,smoothstep(0.05,0.55,k.r)),sang,smoothstep(0.60,1.0,k.r)*0.75+ria*0.35);return vec4(c*a,a);
}

void fragment(){
	vec2 p=diem(UV),d=p/vec2(1.0,nghieng);float r=length(d),a=atan(d.y,d.x),R=ban_kinh,y=r/R;vec4 o=vec4(0.0);float ho=mix(1.0,smoothstep(0.34,0.86,abs(mod(a+1.5708+3.1416,PI2)-3.1416)),ho_tren);
	o=vec4(mix(toi,giua,0.35),0.66)*smoothstep(0.50,0.60,y)*(1.0-smoothstep(0.96,1.02,y))*0.72*ho;o=cong(o,vec4(giua,0.4)*exp(-pow((y-0.78)/0.24,2.0))*0.30*ho);
	// ba dải chữ khắc: nét gãy trong từng ô, quay đúng một số nguyên ô để nối vòng
	float f=0.0;for(float i=0.0;i<3.0;i+=1.0){float N=34.0-7.0*i,rr=0.91-0.135*i,h=0.052,u=(a/PI2+0.5)*N+(i==1.0?-1.0:1.0)*t*2.0,o_=mod(floor(u),N);vec2 c=vec2(fract(u)*2.0-1.0,(y-rr)/h);float in_=step(abs(c.y),1.0)*step(abs(c.x),0.92);vec2 s=vec2(floor((c.x+1.0)*2.5),floor((c.y+1.0)*2.5));float b=o_bam(vec2(o_*7.0+s.x+10.0+i*300.0,s.y+3.0)),b2=o_bam(vec2(o_*7.0+s.x+400.0+i*300.0,s.y+9.0));vec2 l=fract((c+1.0)*2.5)-0.5;f+=in_*max(step(0.42,b)*(1.0-smoothstep(0.16,0.34,abs(l.y))),step(0.50,b2)*(1.0-smoothstep(0.14,0.32,abs(l.x))));}
	o=cong(o,vec4(mix(giua,sang,0.62),0.88)*min(f,1.0)*ho*0.90*chu_khac);
	// các vòng mảnh
	float v=0.0;for(float i=0.0;i<5.0;i+=1.0){float e=(r-R*(i==0.0?0.99:(i==1.0?0.845:(i==2.0?0.705:(i==3.0?0.565:0.52)))))/(i==3.0?1.3:0.7);v+=exp(-e*e)*(0.45+0.55*smoothstep(-0.2,0.8,sin(a*2.0+t*PI2+i*1.7)));}o=cong(o,vec4(mix(giua,sang,0.55),0.85)*min(v,1.0)*ho*0.88);
	float vs=0.0;for(float i=0.0;i<4.0;i+=1.0){float g=mod(a-1.5708-i*1.5708-t*1.5708+3.1416,PI2)-3.1416,w=g*r;vs+=exp(-w*w/4.0)*smoothstep(0.50,0.60,y)*(1.0-smoothstep(1.02,1.14,y))+0.5*exp(-w*w/40.0-pow((y-0.86)/0.10,2.0));}o=cong(o,vec4(mix(giua,sang,0.25),0.85)*min(vs,1.0)*0.85*ho*vet_sang);
	vec2 ts=vec2(textureSize(vat,0));vec4 n=ve_vat(p+vec2(0.0,4.0),vec2(cao_ngua*ts.x/ts.y,cao_ngua)*1.12);float l=length((p+vec2(0.0,4.0))/vec2(1.3,1.0));o=cong(o,vec4(giua,0.6)*exp(-l*l/(cao_ngua*cao_ngua*0.32))*(0.38+0.08*sin(t*PI2)));o=tren(n*0.96,o);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
