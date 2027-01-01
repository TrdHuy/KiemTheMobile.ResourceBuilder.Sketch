shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đôi cánh ánh sáng (bướm) khép lên rồi xòe xuống trên một vòng cánh hoa xoắn rỗng giữa, có phấn sao bay lên. Lặp được.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 120.0, 1) = 58.0; // Bán kính vòng hoa
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.72; // Độ nghiêng
uniform float so_canh : hint_range(8.0, 48.0, 1) = 34.0; // Số cánh hoa
uniform float do_xoan : hint_range(0.0, 2.0, 0.01) = 0.7; // Cánh hoa xoắn
uniform float vong_hoa : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng hoa
uniform float rong_vat : hint_range(20.0, 200.0, 1) = 92.0; // Bề rộng vật
uniform float vo_canh : hint_range(0.0, 1.0, 0.01) = 0.95; // Vỗ cánh
uniform float nang : hint_range(-60.0, 100.0, 1) = 0.0; // Nâng vật
uniform float nghieng_vat : hint_range(0.4, 1.0, 0.01) = 0.8; // Vật nghiêng
uniform float mem_canh : hint_range(0.0, 10.0, 0.1) = 3.5; // Cánh mềm
uniform float trong_canh : hint_range(0.0, 1.0, 0.01) = 0.35; // Cánh trong
uniform float phan_sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Phấn sao

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.54, 0.11, 0.61); // Màu đậm
uniform vec3 giua : source_color = vec3(1.00, 0.36, 0.93); // Màu chính
uniform vec3 sang : source_color = vec3(1.00, 0.80, 1.00); // Màu sáng
uniform vec3 mau_canh : source_color = vec3(0.60, 0.46, 1.00); // Màu cánh vật
group_uniforms;

// một mẫu của cánh: x là độ phủ, y là độ sáng của vân
vec2 mau_(vec2 w,float k){vec4 c=texture(vat,w);float b=step(0.0,w.x)*step(w.x,1.0)*step(0.0,w.y)*step(w.y,1.0);return vec2(smoothstep(-1.2,1.2,(c.g-0.5)*k),c.r)*b;}
// sao bốn cánh: lõi tròn và hai vệt chéo nhau
float sao4(vec2 e,float co){e=abs(e)/co;return exp(-dot(e,e)*0.55)+0.7*exp(-e.x*1.7-e.y*0.34)+0.7*exp(-e.y*1.7-e.x*0.34);}
void fragment(){
	vec2 p=diem(UV),q=p/vec2(1.0,nghieng);float R=ban_kinh,r=length(q),g=atan(q.y,q.x),x=r/R;vec4 o=vec4(0.0);
	if(vong_hoa>0.0){
		// hai nhánh xoáy sáng tối chạy quanh vòng, lòng vòng rỗng và sẫm
		float nhanh=0.5+0.5*cos(2.0*(g+1.5*x)-t*PI2),long_=1.0-smoothstep(0.05,0.44,x);
		o=vec4(toi*0.25,1.0)*long_*0.08*min(vong_hoa,1.0);
		o=tren(quang(exp(-pow((x-0.60)/0.24,2.0))*0.80*vong_hoa*(0.72+0.28*nhanh),toi,giua,sang,0.62),o);
		float gx=(g+do_xoan*x-t*PI2/so_canh)/PI2*so_canh,a=abs(fract(gx)-0.5)*2.0;
		float trong_=smoothstep(0.24,0.44,x+0.10*(1.0-nhanh))*(1.0-smoothstep(0.66,0.92+0.14*nhanh,x)),ngoai=smoothstep(0.50,0.70,x)*(1.0-smoothstep(0.80,1.42,x));
		float w=mix(0.92,0.34,smoothstep(0.35,0.95,x)),c=1.0-smoothstep(w*0.45,w+0.10,a);
		o=tren(lop(c*trong_*(0.58+0.44*nhanh)*vong_hoa,toi,giua,sang,0.70),o);
		float tia=(1.0-smoothstep(0.05,0.95,a))*ngoai*(0.16+0.16*nhanh)*vong_hoa;o+=vec4(giua*tia,tia*0.45)*(1.0-o.a);
	}
	// mỗi cánh xoay quanh thân: khép thì dựng lên và hẹp lại, xòe thì cụp đầu cánh xuống
	vec2 ts=vec2(textureSize(vat,0)),co_=vec2(rong_vat,rong_vat*ts.y/ts.x),v=p+vec2(0.0,nang);
	float goc=mix(0.0,0.20+0.95*cos(t*PI2),vo_canh),cs=max(cos(goc),0.30),sn=sin(goc),u=abs(v.x)/cs;
	vec2 w0=vec2(u*(v.x<0.0?-1.0:1.0),(v.y+u*sn*0.62)/nghieng_vat)/co_+0.5;
	float k=48.0*co_.y/ts.y;vec2 m=mau_(w0,k)*2.0,rong=mau_(w0,k)*0.0;float n=2.0;
	for(float i=0.0;i<12.0;i+=1.0){float gg=i*2.39996,d=sqrt((i+0.5)/12.0);vec2 e=vec2(cos(gg),sin(gg))*d;m+=mau_(w0+e*mem_canh/co_,k);n+=1.0;rong+=mau_(w0+e*(mem_canh*2.0+5.0)/co_,k);}
	m/=n;rong/=12.0;
	// thân bướm tan vào lòng vòng, chỉ còn hai cánh
	float than=smoothstep(0.02,0.19,length(vec2(u,(v.y-co_.y*0.06)*0.55))/co_.x),phu=m.x*than,loe=0.30*exp(-pow((u/co_.x*2.0-mix(-0.5,1.5,t))*2.6,2.0));
	float hq=rong.x*than*0.55;o=tren(vec4(mau_canh*hq*0.85,hq*0.35),o);
	float sg=clamp(smoothstep(0.30,0.85,m.y)*0.75+smoothstep(0.35,1.0,m.x)*0.35+loe,0.0,1.0);
	vec3 mc=mix(mau_canh,mix(sang,vec3(1.0),0.70),sg);float du=phu*(1.0-trong_canh*(1.0-0.6*sg));
	o=tren(vec4(mc*min(phu,du+0.10),du),o);
	if(phan_sao>0.0){float s=0.0;for(float i=0.0;i<11.0;i+=1.0){vec2 z=bam(i*3.7+hat_giong+1.0),z2=bam(i*2.3+6.0);float j=fract(z.x+t),gg=z2.x*PI2;s+=sao4(p-vec2(cos(gg)*R*(0.2+0.6*z.y),sin(gg)*R*nghieng*0.5-8.0-j*34.0),0.6+0.7*z2.y)*sin(j*3.1416);}
		s=min(s*phan_sao,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.5)*s,s*0.7));}
	COLOR=cuoi(o)*COLOR.a;
}
