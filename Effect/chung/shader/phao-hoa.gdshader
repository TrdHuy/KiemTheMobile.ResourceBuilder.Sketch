shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Pháo hoa: các chùm nổ lần lượt ở nhiều chỗ, mỗi chùm nhiều tia nhỏ có đốm sáng ở đầu.

group_uniforms Hinh;
uniform float ban_kinh : hint_range(16.0, 110.0, 1) = 52.0; // Bán kính một chùm
uniform float so_chum : hint_range(1.0, 9.0, 1) = 7.0; // Số chùm
uniform float tam_ngang : hint_range(0.0, 120.0, 1) = 44.0; // Tản ngang
uniform float tam_doc : hint_range(0.0, 120.0, 1) = 44.0; // Tản dọc
uniform float so_tia : hint_range(8.0, 36.0, 1) = 24.0; // Số tia
uniform float nhieu_mau : hint_range(0.0, 1.0, 0.01) = 1.0; // Nhiều màu
uniform float phong_len : hint_range(0.0, 1.5, 0.01) = 1.0; // Tia phóng lên lúc đầu
uniform float chop : hint_range(0.0, 1.5, 0.01) = 0.8; // Chớp ở tâm
uniform float giu_cuoi : hint_range(0.0, 1.0, 0.01) = 0.0; // Giữ khung cuối

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.66, 0.26, 0.04); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.76, 0.26); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.98, 0.80); // Màu sáng
group_uniforms;

vec3 sac(float i){float k=mod(i,5.0);return k<0.5?vec3(1.0,0.80,0.24):k<1.5?vec3(0.98,0.36,0.86):k<2.5?vec3(1.0,0.40,0.24):k<3.5?vec3(1.0,0.66,0.44):vec3(0.72,0.44,1.0);}
void fragment(){
	vec2 p=diem(UV);vec4 o=vec4(0.0);
	if(phong_len>0.0){float k=clamp(t/0.20,0.0,1.0),y=mix(tam_doc+ban_kinh*0.9,0.0,ra(k)),d=length(vec2(p.x+sin(p.y*0.05)*2.0,max(max(y-p.y,p.y-y-ban_kinh*0.9),0.0))),h=clamp(1.0-(p.y-y)/(ban_kinh*0.9),0.0,1.0);o=tren(net_sang(d,0.9,toi,giua,sang,1.0)*h*sin(k*3.1416)*min(phong_len,1.0),o);}
	for(float i=0.0;i<9.0;i+=1.0){if(i>=so_chum)break;vec2 z=bam(i*5.3+hat_giong*7.0+1.0),z2=bam(i*3.1+hat_giong+4.0);float cuoi_=step(so_chum-1.5,i)*giu_cuoi,s0=(so_chum<1.5?0.0:0.08+0.56*i/(so_chum-1.0)),k=clamp((t-s0)/(so_chum<1.5?1.0:0.36),0.0,1.0);if(k<=0.0||k>=1.0)continue;
		float gg=i*2.39996+z.x;vec2 c=vec2(cos(gg)*tam_ngang,sin(gg)*tam_doc)*(so_chum<1.5?0.0:0.55+0.45*z.y),e=p-c-vec2(0.0,k*k*10.0);float R=ban_kinh*(0.72+0.40*z2.x),r=length(e),g=atan(e.y,e.x);if(r>R*1.35)continue;
		vec3 mc=mix(giua,sac(i+hat_giong),nhieu_mau),ms=mix(sang,mix(mc,vec3(1.0),0.70),nhieu_mau),mt=mix(toi,mc*0.42,nhieu_mau);float mo=1.0-(1.0-cuoi_)*muot(0.50,1.0,k),no=ra(k/0.75),e0=0.0,sg=0.0;
		for(float j=0.0;j<3.0;j+=1.0){float N=max(floor(so_tia*(1.0-0.22*j)),5.0),o_=floor((g/PI2+0.5+j*0.021)*N),zg=bam(o_*3.7+j*17.0+i*5.0).x;float gt=((o_+0.5+(zg-0.5)*0.5)/N-0.5-j*0.021)*PI2,xa=R*no*(1.0-0.30*j)*(0.86+0.20*zg);vec2 u=vec2(cos(gt),sin(gt));float x=dot(e,u),y=dot(e,vec2(-u.y,u.x)),h=clamp((x-xa*mix(0.05,0.72,k))/max(xa*(1.0-mix(0.05,0.72,k)),1.0),0.0,1.0),tr=smoothstep(-1.0,0.0,x-xa*mix(0.05,0.72,k))*(1.0-smoothstep(0.0,1.2,x-xa));
			e0+=exp(-y*y/(0.6+0.9*h))*tr*h*h*(0.95-0.22*j);float d=length(vec2(x-xa,y));sg+=(exp(-d*d*0.42)+0.22*exp(-d*0.42))*(1.0-0.2*j);}
		float a=min(e0,1.0)*mo;o=tren(vec4(mix(mc,ms,0.25)*a,a*0.85),o);float b=min(sg,1.0)*mo;o=tren(vec4(ms*b,b*0.92),o);
		float hq=exp(-r*r/(R*R*0.42))*0.16*mo;o=tren(o,vec4(mix(mt,mc,0.7)*hq,hq*0.70));float ch=min(exp(-r*r/(R*R*0.030))*1.2,1.0)*chop*(1.0-muot(0.10,0.45,k));ch=min(ch,1.0);o=tren(vec4(mix(ms,vec3(1.0),0.6)*ch,ch*0.9),o);}
	COLOR=cuoi(net_chung(o,0.0,0.0,1.0))*COLOR.a;
}
