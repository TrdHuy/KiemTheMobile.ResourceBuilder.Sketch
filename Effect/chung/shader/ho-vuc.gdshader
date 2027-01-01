shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Hố vực sâu toác trên mặt đất, nhìn chếch từ trên xuống thấy vách trong đầy cột đá nhọn; ánh lửa phập phồng dưới đáy, vết nứt và khói bụi trườn ra quanh miệng.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float rong_ho : hint_range(50.0, 190.0, 1) = 122.0; // Hố rộng
uniform float anh_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Ánh lửa trong lòng
uniform float vet_nut : hint_range(0.0, 2.0, 0.01) = 1.0; // Vết nứt
uniform float khoi_bui : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói bụi
uniform float tan_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Tàn lửa

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.07, 0.035, 0.01); // Màu đáy vực
uniform vec3 giua : source_color = vec3(0.80, 0.44, 0.06); // Màu vách
uniform vec3 sang : source_color = vec3(1.0, 0.93, 0.66); // Màu cạnh sáng
uniform vec3 mau_da : source_color = vec3(0.42, 0.34, 0.24); // Màu đá miệng hố
uniform vec3 mau_lua : source_color = vec3(1.0, 0.36, 0.03); // Màu lửa
uniform vec3 mau_khoi : source_color = vec3(0.74, 0.70, 0.54); // Màu khói
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// mây bụi nở dần ra ngoài theo pha k, kéo nhẹ theo hướng tỏa
float dam_khoi(vec2 d,float k,float s){vec2 q=d*(1.0-0.34*k)/9.0+s;vec2 u=d/9.0;return (may(q)+may(q-u*0.10)+may(q-u*0.20))/3.0;}
// lấy bốn điểm quanh tâm cho nét khi thu nhỏ; x: sáng tối, y: khoảng cách tới mép (dương là trong)
vec2 lay_ho(vec2 q,vec2 co_){
	vec2 w=q/co_+0.5;if(w.x<0.0||w.x>1.0||w.y<0.0||w.y>1.0)return vec2(0.0,-24.0);
	vec2 s=vec2(0.25)/co_;vec4 k=(texture(vat,w+s)+texture(vat,w-s)+texture(vat,w+vec2(s.x,-s.y))+texture(vat,w+vec2(-s.x,s.y)))*0.25;return vec2(k.r,(k.g-0.5)*48.0*co_.y/float(textureSize(vat,0).y));
}
void fragment(){
	vec2 p=diem(UV),ts=vec2(textureSize(vat,0)),co_=vec2(rong_ho,rong_ho*ts.y/ts.x);float R=rong_ho*0.38,det=0.60;vec2 d=(p-vec2(0.0,1.0))/vec2(1.0,det);float r=length(d),a=atan(d.y,d.x);vec4 o=vec4(0.0);
	// khói bụi trườn ra, thành từng dải
	float n=mix(dam_khoi(d,fract(t+0.5),40.0),dam_khoi(d,t,3.0),1.0-abs(2.0*t-1.0)),dai_=smoothstep(0.40,0.62,n),k=smoothstep(R*0.85,R*1.12,r)*(1.0-smoothstep(R*1.35,R*(1.75+0.75*n),r));
	// vết nứt tỏa trên đất
	float g=PI2/23.0,ii=floor(a/g+0.5),z=o_bam(vec2(mod(ii+23.0,23.0),5.0)),na=abs(a-ii*g+(z-0.5)*0.12+0.05*sin(r*0.35+z*9.0))*r,L=R*(1.32+0.42*z*z),v=(1.0-smoothstep(0.3,2.2*max(1.0-r/L,0.0)+0.5,na))*(1.0-smoothstep(L*0.88,L,r))*step(R*0.8,r);
	o=vec4(toi,0.7)*(1.0-smoothstep(R*1.0,R*1.42,r))*0.60*vet_nut;o=tren(vec4(toi,1.0)*v*0.88*vet_nut,o);o=tren(vec4(mau_khoi,0.62)*k*(0.10+0.72*dai_)*0.62*khoi_bui,o);
	// hố: đá miệng ngoài cùng, vách vàng cháy dần vào lòng, đáy tối
	vec2 h=lay_ho(p,co_);float m=smoothstep(-0.7,0.6,h.y),vm=1.0-smoothstep(0.80,0.98,length(d/vec2(1.0,1.02))/(R*1.03)),y=(p.y+R*det)/(2.0*R*det),nl=mix(may(vec2(p.x/4.0,p.y/11.0+t*4.0)),may(vec2(p.x/4.0,p.y/11.0+(t-1.0)*4.0)),t),e=clamp(h.x*1.12,0.0,1.0);
	vec3 da=mix(mix(toi*1.4,mau_da,smoothstep(0.10,0.62,e)),sang,smoothstep(0.70,1.0,e)*0.58),vach=mix(mix(toi,giua,smoothstep(0.05,0.44,e)),sang,smoothstep(0.50,0.92,e));
	// lửa hắt từ đáy lên: mạnh ở nửa dưới, chỗ khe tối ửng đỏ
	float hl=smoothstep(0.18,0.95,y)*(0.45+0.95*smoothstep(0.35,0.72,nl));vach+=mau_lua*hl*(0.24+0.85*smoothstep(0.08,0.40,e))*0.62*anh_lua;
	o=tren(vec4(toi*0.6,0.9)*smoothstep(-2.4,0.0,h.y)*0.8,o);o=tren(vec4(min(mix(da,vach,vm),vec3(1.0)),1.0)*m,o);
	// tàn lửa bay lên khỏi miệng hố
	float f=0.0;for(float i=0.0;i<16.0;i+=1.0){vec2 b=bam(i*3.1+hat_giong),b2=bam(i*4.7+2.0);float q=fract(b.x+t);vec2 u=p-vec2((b.y-0.5)*R*1.5+3.0*sin(q*6.0+b2.x*6.0),R*det*0.5-q*R*(1.0+0.6*b2.y));f+=exp(-dot(u,u)/(0.5+0.9*b2.x))*sin(q*3.1416);}o=cong(o,vec4(mix(mau_lua,sang,0.5),0.95)*min(f,1.0)*tan_lua);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
