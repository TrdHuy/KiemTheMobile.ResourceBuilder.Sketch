shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đoàn tượng đứng thẳng nối nhau bay theo hướng, tượng đầu to và rõ, các tượng sau nhỏ và mờ dần, chân có khí. Lặp được, dùng cho 16 hướng.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float cao_vat : hint_range(24.0, 160.0, 1) = 74.0; // Chiều cao tượng đầu
uniform float so_vat : hint_range(1.0, 6.0, 1) = 4.0; // Số tượng
uniform float cach : hint_range(8.0, 70.0, 1) = 30.0; // Khoảng cách
uniform float nho_dan : hint_range(0.4, 1.0, 0.01) = 0.8; // Nhỏ dần
uniform float mo_dan : hint_range(0.3, 1.0, 0.01) = 0.74; // Mờ dần
uniform float do_ro : hint_range(0.2, 1.0, 0.01) = 0.92; // Độ rõ
uniform float hao_quang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hào quang
uniform float khi_chan : hint_range(0.0, 2.0, 0.01) = 1.0; // Khí dưới chân
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 0.8; // Bụi sáng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.49, 0.11, 0.61); // Màu đậm
uniform vec3 giua : source_color = vec3(0.88, 0.41, 0.93); // Màu chính
uniform vec3 sang : source_color = vec3(1.00, 0.90, 1.00); // Màu sáng
group_uniforms;

// vật thể cỡ `co_` điểm ảnh đặt giữa gốc q; loe là vệt sáng chạy qua
vec4 ve_vat(vec2 q,vec2 co_,float loe){
	vec2 w=q/co_+0.5;if(w.x<0.0||w.x>1.0||w.y<0.0||w.y>1.0)return vec4(0.0);
	vec4 k=texture(vat,w);float d=(k.g-0.5)*48.0*co_.y/float(textureSize(vat,0).y),a=smoothstep(-0.6,0.7,d),e=k.r;
	float bo=smoothstep(-2.0,-0.4,d)*dam()*0.75,ria=(1.0-smoothstep(0.4,2.4,d))*a;
	vec3 c=mix(tong(e*1.05,toi,giua,sang),vec3(1.0),clamp(smoothstep(0.80,1.0,e)*0.45+loe,0.0,1.0));c=mix(c,sang,ria*0.55);
	return tren(vec4(c*a,a*0.96),vec4(muc(toi)*bo,bo));
}

void fragment(){
	vec2 p=diem(UV),u_=vec2(cos(huong),sin(huong)*0.80);vec2 ts=vec2(textureSize(vat,0));vec4 o=vec4(0.0);float tong_=(so_vat-1.0)*cach,H=cao_vat;
	// đưa cả đoàn về giữa hình
	vec2 g0=p-u_*tong_*0.42;
	if(khi_chan>0.0){float e=0.0;for(float i=0.0;i<6.0;i+=1.0){if(i>=so_vat)break;float k=pow(nho_dan,i);vec2 c=-u_*cach*i+vec2(0.0,H*0.40*k),d=(g0-c)/(vec2(0.62,0.30)*H*k);e+=exp(-dot(d,d)*1.3)*pow(mo_dan,i);}
		float n=texture(nhieu,vec2(p.x*0.012,p.y*0.012)+vec2(t,0.0)).r;o=quang(min(e,1.1)*(0.30+0.95*n)*khi_chan,toi,giua,sang,0.60);}
	float len=u_.y<-0.001?1.0:0.0;   // bay lên thì tượng đầu ở xa hơn, vẽ trước
	for(float j=0.0;j<6.0;j+=1.0){if(j>=so_vat)break;float i=len>0.5?j:so_vat-1.0-j,k=pow(nho_dan,i),mo=pow(mo_dan,i);vec2 q=g0+u_*cach*i-vec2(0.0,H*0.5*(1.0-k)*0.7),co_=vec2(ts.x/ts.y,1.0)*H*k;
		float hq=exp(-dot(q/co_,q/co_)*4.5)*hao_quang*0.55*mo;o=tren(vec4(giua*hq*0.55,hq*0.34),o);
		o=tren(ve_vat(vec2(u_.x>0.001?-q.x:q.x,q.y),co_,0.40*exp(-pow((q.y/co_.y-mix(-1.1,1.1,fract(t+i*0.2)))*3.5,2.0)))*do_ro*mo,o);}
	if(bui_sang>0.0){float s=0.0;for(float i=0.0;i<16.0;i+=1.0){vec2 z=bam(i*3.1+7.0+hat_giong),z2=bam(i*4.3+3.0);float k=fract(z2.x+t);s+=dom(g0+u_*tong_*k-vec2((z.x-0.5)*H*0.7,(z.y-0.5)*H*0.8),1.0+1.4*z2.y)*sin(k*3.1416);}
		s=min(s*bui_sang,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.4)*s,s*0.7));}
	COLOR=cuoi(o)*COLOR.a;
}
