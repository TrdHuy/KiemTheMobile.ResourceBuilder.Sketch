shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Ấn chạm nổi nằm trên mặt đất, có vệt sáng chạy quanh và bụi sáng bốc lên. Tắt "Hiện rồi tắt" để lặp.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 120.0, 1) = 64.0; // Bán kính
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.7; // Độ nghiêng
uniform float so_vong : hint_range(0.0, 2.0, 1) = 0.0; // Số vòng quay
uniform float do_ro : hint_range(0.0, 1.0, 0.01) = 0.85; // Độ rõ hình chạm
uniform float vet_chay : hint_range(0.0, 2.0, 0.01) = 1.0; // Vệt sáng chạy quanh
uniform float hao_quang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hào quang
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 0.8; // Bụi sáng
uniform float vao_ra : hint_range(0.0, 1.0, 1) = 0.0; // Hiện rồi tắt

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
	vec2 p=diem(UV),q=p/vec2(1.0,nghieng);float env=mix(1.0,bien(0.15,0.70),vao_ra),R=ban_kinh*mix(1.0,0.45+0.55*ra(t/0.4),vao_ra),r=length(q),g=atan(q.y,q.x);vec4 o=vec4(0.0);
	float hq=exp(-pow(max(r-R*0.90,0.0)/(R*0.16),2.0))*hao_quang*0.45;o=vec4(giua*hq*0.8,hq*0.42)*smoothstep(0.0,R*0.9,r);
	vec2 e=xoay(-t*PI2*so_vong)*q;vec4 v=ve_vat(e,vec2(R*2.21),0.0);float s=fract(t-g/PI2),ve=(smoothstep(0.55,0.98,1.0-s)+0.7*smoothstep(0.75,0.98,1.0-fract(s+0.5)))*smoothstep(R*0.42,R*0.95,r);
	o=tren(v*do_ro,o);o.rgb+=mix(sang,vec3(1.0),0.3)*ve*vet_chay*0.42*v.a;
	if(bui_sang>0.0){float b=0.0;for(float i=0.0;i<18.0;i+=1.0){vec2 z=bam(i*3.1+7.0),z2=bam(i*4.3+3.0);float k=fract(z2.x+t),gg=z.x*PI2;b+=dom(p-vec2(cos(gg),sin(gg)*nghieng)*R*(0.4+0.6*z.y)+vec2(0.0,k*38.0),1.1+1.4*z2.y)*sin(k*3.1416);}
		b=min(b*bui_sang,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.3)*b,b*0.65));}
	COLOR=cuoi(net_chung(o*env,0.0,0.0,1.0))*COLOR.a;
}
