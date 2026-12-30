shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Vật thể dài (rồng) uốn quanh người theo vòng, có đĩa sáng dưới đất. Vật trong khuôn phải quay đầu sang trái. Tắt "Hiện rồi tắt" để lặp.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float so_rong : hint_range(1.0, 3.0, 1) = 2.0; // Số con
uniform float ban_kinh : hint_range(25.0, 110.0, 1) = 60.0; // Bán kính vòng
uniform float nghieng : hint_range(0.2, 1.0, 0.01) = 0.5; // Độ nghiêng
uniform float cung : hint_range(0.2, 0.95, 0.01) = 0.62; // Độ dài thân (phần vòng tròn)
uniform float day_than : hint_range(0.5, 3.0, 0.01) = 1.3; // Thân dày
uniform float nga : hint_range(0.0, 1.0, 0.01) = 0.35; // Vòng ngả nghiêng
uniform float bay_len : hint_range(0.0, 120.0, 1) = 30.0; // Bay lên
uniform float so_vong : hint_range(1.0, 3.0, 1) = 1.0; // Số vòng quay
uniform float dia_sang : hint_range(0.0, 2.0, 0.01) = 0.8; // Đĩa sáng
uniform float chop_giua : hint_range(0.0, 2.0, 0.01) = 0.0; // Chớp giữa
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi sáng
uniform float vao_ra : hint_range(0.0, 1.0, 1) = 1.0; // Hiện rồi tắt

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.78, 0.26, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.66, 0.14); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.97, 0.74); // Màu sáng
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
	vec2 p=diem(UV);float env=mix(1.0,bien(0.12,0.74),vao_ra),len=bay_len*mix(0.5,ra(t),vao_ra);vec4 o=vec4(0.0),truoc=vec4(0.0);
	vec2 d=p/vec2(1.0,nghieng);float rd=length(d),gd=atan(d.y,d.x),Rd=ban_kinh*mix(0.95,0.55+0.65*ra(t/0.7),vao_ra);
	if(dia_sang>0.0){float n=texture(nhieu,vec2(gd*0.4775+t,rd*0.010)).r,tr=1.0-smoothstep(Rd-3.0,Rd+3.0,rd),e=tr*(0.20+0.55*pow(rd/Rd,3.0)+0.35*n)*dia_sang;o=tren(quang(e,toi,giua,sang,0.62),o);
		o=tren(net_sang(abs(rd-Rd),1.2,toi,giua,sang,0.95)*min(dia_sang,1.0),o);float b=(rd-Rd*0.70)/(Rd*0.05);o=tren(lop(exp(-b*b)*(0.4+0.6*n)*dia_sang,toi,giua,sang,0.7),o);}
	float ch=min(exp(-rd*rd/(Rd*Rd*0.14))*chop_giua*mix(0.8,1.0-muot(0.30,0.65,t),vao_ra),1.0);o=tren(vec4(mix(sang,vec3(1.0),0.7)*ch,ch*0.8),o);
	vec2 ts=vec2(textureSize(vat,0));
	for(float i=0.0;i<3.0;i+=1.0){if(i>=so_rong)break;
		float ng=(so_rong>1.5?(mod(i,2.0)*2.0-1.0):1.0)*nga,R=ban_kinh*(1.0-0.06*i);vec2 w=xoay(-ng)*(p+vec2(0.0,len))/vec2(1.0,nghieng);
		float r=length(w),g=atan(w.y,w.x),s=fract((t*so_vong+i/so_rong)-g/PI2),L=cung*PI2*R,be=L*ts.y/ts.x*day_than;
		float x=s/cung,lech=sin(x*9.0-t*PI2*2.0)*be*0.10;vec2 e=vec2((x-0.5)*L,-(r-R)*mix(nghieng,1.0,abs(cos(g)))+lech);
		if(x<1.0){vec4 v=ve_vat(e,vec2(L,be),0.35*exp(-pow((x-fract(t*2.0))*6.0,2.0)));if(w.y<0.0)o=tren(v*vec4(0.72,0.72,0.72,0.9),o);else truoc=tren(v,truoc);}
		float du=exp(-pow((r-R)/(be*0.55),2.0))*smoothstep(1.35,0.6,x)*smoothstep(0.0,0.10,x)*0.42;o=tren(quang(du,toi,giua,sang,0.6),o);}
	o=tren(truoc,o);
	if(bui_sang>0.0){float s=0.0;for(float i=0.0;i<22.0;i+=1.0){vec2 z=bam(i*3.1+7.0),z2=bam(i*4.3+3.0);float k=fract(z2.x+t),gg=z.x*PI2+k*2.0;s+=dom(p-vec2(cos(gg),sin(gg)*nghieng)*ban_kinh*(0.5+0.7*z.y)+vec2(0.0,k*(40.0+len)),1.1+1.5*z2.y)*sin(k*3.1416);}
		s=min(s*bui_sang,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.3)*s,s*0.65));}
	COLOR=cuoi(o*env)*COLOR.a;
}
