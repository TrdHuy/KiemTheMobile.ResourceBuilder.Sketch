shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Cây chùy xoay tít quanh chỗ nắm ngay sau đầu chùy: đầu to rực sáng một bên, cán và khoen bên kia, phía sau kéo bóng mờ.
// Vật trong khuôn nằm ngang, đầu quay sang trái. Xoay trên mặt phẳng nghiêng, ngược chiều kim đồng hồ. Lặp được.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float dai_vat : hint_range(30.0, 160.0, 1) = 74.0; // Chiều dài vật
uniform float beo : hint_range(0.7, 1.8, 0.01) = 1.20; // Vật béo
uniform float truc : hint_range(0.0, 1.0, 0.01) = 0.43; // Chỗ nắm
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.74; // Độ nghiêng
uniform float so_vong : hint_range(1.0, 3.0, 1) = 1.0; // Số vòng quay
uniform float bong_mo : hint_range(0.0, 1.0, 0.01) = 0.62; // Bóng mờ phía sau
uniform float vong_vet : hint_range(0.0, 1.5, 0.01) = 0.8; // Vệt vòng
uniform float rang_dau : hint_range(0.0, 2.0, 0.01) = 1.0; // Đầu rực sáng
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 0.7; // Bụi sáng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.20, 0.46, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(0.58, 0.94, 0.08); // Màu chính
uniform vec3 sang : source_color = vec3(0.99, 1.0, 0.72); // Màu sáng
uniform vec3 mau_bong : source_color = vec3(0.72, 0.68, 0.10); // Màu bóng mờ
group_uniforms;

// vật ở góc quay g: x là độ phủ, y là khối sáng tối, z là độ gần tâm đầu chùy
vec3 mau_(vec2 q,float g,vec2 co_){
	vec2 e=xoay(3.1416-g)*q,w=vec2(e.x/co_.x+truc,e.y/co_.y+0.5),dau=vec2(e.x+(truc-0.25)*co_.x,e.y)/(co_.x*0.21);float z=exp(-dot(dau,dau));
	if(w.x<0.0||w.x>1.0||w.y<0.0||w.y>1.0)return vec3(0.0,0.0,z);
	vec4 k=texture(vat,w);return vec3(smoothstep(-0.7,0.8,(k.g-0.5)*48.0*co_.x/float(textureSize(vat,0).x)),k.r,z);
}

void fragment(){
	vec2 p=diem(UV),q=p/vec2(1.0,nghieng),ts=vec2(textureSize(vat,0)),co_=vec2(dai_vat,dai_vat*ts.y/ts.x*beo);
	float r=length(q),g=atan(q.y,q.x),G=-t*PI2*so_vong+1.9,Rn=dai_vat*truc,s=fract((g-G)/PI2);vec4 o=vec4(0.0);   // s = 0 ở đầu chùy, tăng dần về phía vừa quét qua
	// hai vệt tròn mảnh, sáng ngay sau đầu chùy rồi tắt dần
	if(vong_vet>0.0){float v=pow(1.0-s,1.5)*smoothstep(0.0,0.10,s),b=r-Rn*1.10,b2=r-Rn*1.32,b3=r-Rn*0.82;
		o=quang((exp(-b3*b3/(Rn*Rn*0.05))*v*v*0.42)*vong_vet,toi,giua,sang,0.34);
		o=cong(o,vec4(mix(giua,mau_bong,0.5),0.55)*min((exp(-b*b/1.5)*(0.10+0.72*v)+exp(-b2*b2/1.1)*(0.04+0.34*v*v))*vong_vet,1.0));}
	// bóng mờ: các thế vừa quét qua, xa dần thì mờ và ngả vàng đất
	for(float i=3.0;i>0.0;i-=1.0){vec3 m=mau_(q,G+0.42*i,co_);float a=m.x*bong_mo*(0.95-0.20*i);o=tren(vec4(mix(mau_bong*0.60,mix(mau_bong,sang,0.25),smoothstep(0.1,0.8,m.y))*a,a*0.9),o);}
	// cây chùy, mỗi khung trộn ba thế sát nhau cho có độ nhòe khi xoay
	vec3 m=mau_(q,G,co_);float ro=texture(nhieu,q*0.02+vong(0.06)).r;
	o=cong(o,vec4(mix(giua,sang,0.25),0.45)*m.z*(0.30+0.35*ro)*rang_dau);
	float e=clamp(m.y*0.95+m.z*0.42*rang_dau,0.0,1.2);vec3 mau=mix(mix(toi,giua,smoothstep(0.08,0.50,e)),sang,smoothstep(0.55,1.0,e));
	o=tren(vec4(mau*m.x,m.x*0.95),o);
	vec2 tam=q-vec2(cos(G),sin(G))*dai_vat*(truc-0.25);float l=length(tam)/(dai_vat*0.13);
	o=cong(o,vec4(mix(sang,vec3(1.0),0.5),0.80)*exp(-l*l)*0.55*rang_dau);
	// tia sáng nhỏ bắn theo đường tròn
	if(bui_sang>0.0){float b=0.0;for(float i=0.0;i<14.0;i+=1.0){vec2 z=bam(i*3.1+7.0),z2=bam(i*4.3+3.0);float gg=G+z.x*3.4,rr=Rn*(0.9+0.55*z.y);b+=dom(p-vec2(cos(gg),sin(gg)*nghieng)*rr,0.8+1.1*z2.y)*(1.0-z.x)*(0.5+0.5*sin(PI2*(t*2.0+z2.x)));}b=min(b*bui_sang,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.4)*b,b*0.6));}
	COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
