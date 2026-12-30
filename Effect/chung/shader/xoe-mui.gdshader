shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Mũi nhọn (tên, kiếm, gai) bắn xòe theo hình quạt trên mặt đất rồi vỡ vụn, có chớp sao ở phía trên. Vật trong khuôn phải quay đầu sang trái.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 140.0, 1) = 66.0; // Tầm xòe
uniform float nghieng : hint_range(0.4, 1.0, 0.01) = 0.85; // Độ nghiêng
uniform float so_mui : hint_range(2.0, 16.0, 1) = 7.0; // Số mũi
uniform float goc_xoe : hint_range(0.5, 6.28, 0.01) = 2.6; // Góc xòe
uniform float dai_mui : hint_range(16.0, 110.0, 1) = 48.0; // Độ dài mũi
uniform float chop_sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Chớp sao
uniform float nang_sao : hint_range(0.0, 120.0, 1) = 30.0; // Nâng chớp sao
uniform float so_tia : hint_range(4.0, 24.0, 1) = 14.0; // Số tia chớp
uniform float vun : hint_range(0.0, 2.0, 0.01) = 1.0; // Vụn sáng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.66, 0.42, 0.03); // Màu đậm
uniform vec3 giua : source_color = vec3(1.00, 0.82, 0.24); // Màu chính
uniform vec3 sang : source_color = vec3(1.00, 0.98, 0.82); // Màu sáng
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
	vec2 p=diem(UV);vec4 o=vec4(0.0);vec2 ts=vec2(textureSize(vat,0)),co_=vec2(dai_mui,dai_mui*ts.y/ts.x);
	vec2 c=p+vec2(0.0,nang_sao);float rc=length(c),gc=atan(c.y,c.x),R=ban_kinh,no=ra((t-0.10)/0.40);
	if(chop_sao>0.0){float hq=exp(-rc*rc/(R*R*0.22))*muot(0.06,0.22,t)*(1.0-muot(0.45,0.85,t));o=quang(hq*0.85*chop_sao,toi,giua,sang,0.52);float vg=exp(-pow((rc-R*0.75*no)/(R*0.06),2.0))*(1.0-muot(0.35,0.75,t))*muot(0.08,0.18,t);o=tren(quang(vg*0.7*chop_sao,toi,giua,sang,0.6),o);
		float d=0.0;for(float k=-1.0;k<2.0;k+=1.0){float j=mod(floor((gc/PI2+0.5)*so_tia)+k+so_tia,so_tia);vec2 z=bam(j*4.7+hat_giong+1.0);float gg=((j+0.2+0.6*z.x)/so_tia-0.5)*PI2;vec2 u_=vec2(cos(gg),sin(gg));float x=dot(c,u_),y=abs(dot(c,vec2(-u_.y,u_.x))),den=R*(0.45+0.65*z.y)*no,tu=den*mix(0.0,0.9,muot(0.22,0.75,t)),h=clamp((x-tu)/max(den-tu,1.0),0.0,1.0),day=1.7*sin(3.1416*pow(h,0.5))*step(tu,x)*step(x,den);d=max(d,(1.0-smoothstep(day-0.6,day+0.6,y))*step(0.01,day));}
		d*=(1.0-muot(0.5,0.85,t))*muot(0.08,0.14,t)*min(chop_sao,1.0);o=tren(vec4(mix(sang,vec3(1.0),0.4)*d,d*0.9),o);
		float ch=min(exp(-rc*rc/(R*R*0.022))*1.3,1.0)*muot(0.08,0.18,t)*(1.0-muot(0.30,0.55,t))*min(chop_sao,1.0);o=tren(vec4(ch,ch,ch,ch*0.9),o);}
	for(float i=0.0;i<16.0;i+=1.0){if(i>=so_mui)break;vec2 z=bam(i*2.7+hat_giong);float g=1.5708+((i+0.5)/so_mui-0.5)*goc_xoe,s=clamp((t-0.02-0.05*z.x)/0.50,0.0,1.0);vec2 v=vec2(cos(g),sin(g)*nghieng);vec2 m=v*R*mix(0.25,0.72,ra(s));float L=length(v);v/=L;vec2 e=p-m,w=vec2(-dot(e,v),dot(e,vec2(-v.y,v.x)));
		float vo=muot(0.48,0.92,t),nt=texture(nhieu,e*0.022+z).r,con=vo>0.0?smoothstep(vo-0.10,vo+0.02,nt+0.08):1.0,hien=muot(0.0,0.15,s);
		float ve=exp(-pow(w.y/(dai_mui*0.08),2.0))*smoothstep(dai_mui*1.2,dai_mui*0.2,w.x)*smoothstep(-dai_mui*0.3,0.0,w.x)*(1.0-muot(0.35,0.6,t));o=tren(quang(ve*0.8,toi,giua,sang,0.6)*hien,o);
		o=tren(ve_vat(w,co_*(0.7+0.3*L),0.3*(1.0-s))*hien*con,o);}
	if(vun>0.0){float s=0.0;for(float i=0.0;i<30.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong),z2=bam(i*4.3+6.0);float k=clamp((t-0.35-0.2*z2.x)/0.45,0.0,1.0),g=1.5708+(z.x-0.5)*goc_xoe*1.1;s+=dom(p-vec2(cos(g),sin(g)*nghieng)*R*(0.3+0.65*z.y)*(0.9+0.2*k)-vec2(0.0,k*8.0),1.2+1.6*z2.y)*sin(k*3.1416);}
		s=min(s*vun,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.3)*s,s*0.7));}
	COLOR=cuoi(o*muot(-0.05,0.04,t)*(1.0-muot(0.84,1.0,t)))*COLOR.a;
}
